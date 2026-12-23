-- Apply after 001–005. Existing overlapping active bookings must be resolved
-- before applying. The transaction rolls back rather than changing any history.
BEGIN;
CREATE EXTENSION IF NOT EXISTS btree_gist;

REVOKE SELECT ON public.profiles FROM PUBLIC, anon;
GRANT SELECT (id, full_name) ON public.profiles TO anon;

ALTER TABLE public.items ADD COLUMN IF NOT EXISTS archived_at timestamptz;
ALTER TABLE public.items DROP CONSTRAINT IF EXISTS archived_items_unavailable;
ALTER TABLE public.items ADD CONSTRAINT archived_items_unavailable
  CHECK (archived_at IS NULL OR NOT is_available);

-- Old clients cannot delete a listing that has history, even during a race.
ALTER TABLE public.bookings DROP CONSTRAINT IF EXISTS bookings_item_id_fkey;
ALTER TABLE public.bookings ADD CONSTRAINT bookings_item_id_fkey
  FOREIGN KEY (item_id) REFERENCES public.items(id) ON DELETE RESTRICT;
ALTER TABLE public.chats DROP CONSTRAINT IF EXISTS chats_item_id_fkey;
ALTER TABLE public.chats ADD CONSTRAINT chats_item_id_fkey
  FOREIGN KEY (item_id) REFERENCES public.items(id) ON DELETE RESTRICT;

-- Serialize booking creation and listing removal on the item row.
-- The exclusion constraint also covers concurrent inserts with stale snapshots.
ALTER TABLE public.bookings DROP CONSTRAINT IF EXISTS no_overlapping_rentals;
ALTER TABLE public.bookings ADD CONSTRAINT no_overlapping_rentals
  EXCLUDE USING gist (
    item_id WITH =, daterange(start_date, end_date, '[]') WITH &&
  ) WHERE (status IN ('pending', 'accepted'));

CREATE OR REPLACE FUNCTION public.validate_and_price_booking()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  listing public.items%ROWTYPE;
  actor uuid := auth.uid();
BEGIN
  IF actor IS NULL THEN RAISE EXCEPTION 'Sign in to manage bookings'; END IF;
  IF TG_OP = 'INSERT' THEN
    SELECT * INTO listing FROM public.items WHERE id = NEW.item_id FOR UPDATE;
    IF NOT FOUND OR NOT listing.is_available OR listing.archived_at IS NOT NULL THEN
      RAISE EXCEPTION 'This listing is no longer available';
    END IF;
    IF NEW.renter_id IS DISTINCT FROM actor OR actor = listing.owner_id THEN
      RAISE EXCEPTION 'Invalid renter for this listing';
    END IF;
    IF NEW.start_date < (now() AT TIME ZONE 'Asia/Karachi')::date
       OR NEW.end_date < NEW.start_date THEN
      RAISE EXCEPTION 'Invalid rental dates';
    END IF;
    NEW.owner_id := listing.owner_id;
    NEW.status := 'pending';
    NEW.total_price := listing.price * (NEW.end_date - NEW.start_date + 1);
  ELSE
    IF (to_jsonb(NEW) - 'status') IS DISTINCT FROM (to_jsonb(OLD) - 'status') THEN
      RAISE EXCEPTION 'Booking details cannot be modified after creation';
    END IF;
    IF NOT (
      (actor = OLD.renter_id AND OLD.status IN ('pending','accepted') AND NEW.status = 'cancelled')
      OR (actor = OLD.owner_id AND OLD.status = 'pending' AND NEW.status IN ('accepted','rejected'))
      OR (actor = OLD.owner_id AND OLD.status = 'accepted' AND NEW.status = 'completed')
    ) THEN
      RAISE EXCEPTION 'This booking status change is not allowed';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_booking ON public.bookings;
CREATE TRIGGER trg_validate_booking BEFORE INSERT OR UPDATE ON public.bookings
FOR EACH ROW EXECUTE FUNCTION public.validate_and_price_booking();

CREATE OR REPLACE FUNCTION public.remove_listing(listing_id uuid)
RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
BEGIN
  PERFORM 1 FROM public.items
  WHERE id = listing_id AND owner_id = auth.uid() AND archived_at IS NULL
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Listing not found or not owned by you'; END IF;
  IF EXISTS (SELECT 1 FROM public.bookings WHERE item_id = listing_id
             AND status IN ('pending','accepted')) THEN
    RAISE EXCEPTION 'Resolve active bookings before removing this listing';
  END IF;
  IF EXISTS (SELECT 1 FROM public.bookings WHERE item_id = listing_id)
     OR EXISTS (SELECT 1 FROM public.chats WHERE item_id = listing_id) THEN
    UPDATE public.items SET is_available = false, archived_at = now() WHERE id = listing_id;
    RETURN 'archived';
  END IF;
  DELETE FROM public.items WHERE id = listing_id;
  RETURN 'deleted';
END;
$$;
REVOKE ALL ON FUNCTION public.remove_listing(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.remove_listing(uuid) TO authenticated;

-- A paused or archived item's title remains available in participants' history.
-- Only the owner can change an unarchived item.
DROP POLICY IF EXISTS "Rental participants can read past items" ON public.items;
CREATE POLICY "Rental participants can read past items" ON public.items FOR SELECT
TO authenticated USING (
  EXISTS (SELECT 1 FROM public.bookings b WHERE b.item_id = items.id AND auth.uid() IN (b.owner_id,b.renter_id))
  OR EXISTS (SELECT 1 FROM public.chats c WHERE c.item_id = items.id AND auth.uid() IN (c.owner_id,c.renter_id))
);
DROP POLICY IF EXISTS "Owners can update own items" ON public.items;
CREATE POLICY "Owners can update own items" ON public.items FOR UPDATE TO authenticated
  USING (auth.uid() = owner_id AND archived_at IS NULL)
  WITH CHECK (auth.uid() = owner_id AND archived_at IS NULL);
NOTIFY pgrst, 'reload schema';
COMMIT;
