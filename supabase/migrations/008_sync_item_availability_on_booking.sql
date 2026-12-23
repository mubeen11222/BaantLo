-- ============================================================================
-- BaantLo Migration 008: Auto-sync items.is_available when rentals are
-- accepted, completed, or cancelled (handles both owner & renter actions).
-- Execute in: Supabase Dashboard -> SQL Editor -> New Query -> Run
-- ============================================================================

CREATE OR REPLACE FUNCTION public.sync_item_availability_on_booking()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NEW.status = 'accepted' AND OLD.status IS DISTINCT FROM 'accepted' THEN
    UPDATE public.items
    SET is_available = false
    WHERE id = NEW.item_id
      AND archived_at IS NULL;
  ELSIF OLD.status = 'accepted' AND NEW.status IN ('completed', 'cancelled') THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.bookings
      WHERE item_id = NEW.item_id
        AND id <> NEW.id
        AND status = 'accepted'
    ) THEN
      UPDATE public.items
      SET is_available = true
      WHERE id = NEW.item_id
        AND archived_at IS NULL;
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_item_availability_on_booking ON public.bookings;
CREATE TRIGGER trg_sync_item_availability_on_booking
  AFTER UPDATE OF status ON public.bookings
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_item_availability_on_booking();

-- One-time sync for any currently accepted bookings (e.g. already rented items)
UPDATE public.items i
SET is_available = false
WHERE i.archived_at IS NULL
  AND EXISTS (
    SELECT 1 FROM public.bookings b
    WHERE b.item_id = i.id AND b.status = 'accepted'
  );
