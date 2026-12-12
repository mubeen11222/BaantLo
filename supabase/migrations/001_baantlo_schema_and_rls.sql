-- ============================================================================
-- BaantLo Non-Destructive Schema, Triggers, Indexes, Storage & RLS Migration
-- Run in Supabase Dashboard -> SQL Editor
-- ============================================================================

-- 1. Schema Grants
GRANT USAGE ON SCHEMA public TO anon, authenticated;

-- 2. Tables (idempotent)
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL DEFAULT 'BaantLo User',
  email text,
  phone text DEFAULT '',
  sector text DEFAULT 'F-9, Islamabad',
  avatar_url text,
  rating numeric(3,2) DEFAULT 5.0,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS full_name text NOT NULL DEFAULT 'BaantLo User';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS email text;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS phone text DEFAULT '';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS sector text DEFAULT 'F-9, Islamabad';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS avatar_url text;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS rating numeric(3,2) DEFAULT 5.0;

CREATE TABLE IF NOT EXISTS public.items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text DEFAULT '',
  category text NOT NULL,
  price integer NOT NULL CHECK (price > 0),
  price_unit text NOT NULL DEFAULT 'day',
  location text NOT NULL DEFAULT 'Islamabad',
  image_urls text[] NOT NULL DEFAULT '{}',
  is_available boolean NOT NULL DEFAULT true,
  condition text DEFAULT 'Like New',
  emoji text DEFAULT '📦',
  distance numeric(5,2) DEFAULT 0.8,
  rating numeric(3,2) DEFAULT 4.8,
  map_x numeric(5,2) DEFAULT 50.0,
  map_y numeric(5,2) DEFAULT 50.0,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.items ADD COLUMN IF NOT EXISTS price_unit text NOT NULL DEFAULT 'day';
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS image_urls text[] NOT NULL DEFAULT '{}';
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS is_available boolean NOT NULL DEFAULT true;
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS condition text DEFAULT 'Like New';
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS emoji text DEFAULT '📦';
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS map_x numeric(5,2) DEFAULT 50.0;
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS map_y numeric(5,2) DEFAULT 50.0;

CREATE TABLE IF NOT EXISTS public.bookings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  item_id uuid NOT NULL REFERENCES public.items(id) ON DELETE CASCADE,
  renter_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  owner_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  start_date date NOT NULL,
  end_date date NOT NULL,
  total_price integer NOT NULL CHECK (total_price >= 0),
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'accepted', 'rejected', 'cancelled', 'completed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (end_date >= start_date)
);

CREATE TABLE IF NOT EXISTS public.chats (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  item_id uuid NOT NULL REFERENCES public.items(id) ON DELETE CASCADE,
  renter_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  owner_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  last_message text DEFAULT '',
  last_message_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (item_id, renter_id, owner_id)
);

CREATE TABLE IF NOT EXISTS public.messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  chat_id uuid NOT NULL REFERENCES public.chats(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  content text NOT NULL CHECK (char_length(trim(content)) > 0),
  is_read boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 3. Indexes
CREATE INDEX IF NOT EXISTS idx_items_category_available ON public.items(category, is_available);
CREATE INDEX IF NOT EXISTS idx_items_owner ON public.items(owner_id);
CREATE INDEX IF NOT EXISTS idx_bookings_item_status_dates ON public.bookings(item_id, status, start_date, end_date);
CREATE INDEX IF NOT EXISTS idx_bookings_renter ON public.bookings(renter_id);
CREATE INDEX IF NOT EXISTS idx_bookings_owner ON public.bookings(owner_id);
CREATE INDEX IF NOT EXISTS idx_chats_participants ON public.chats(renter_id, owner_id);
CREATE INDEX IF NOT EXISTS idx_messages_chat_created ON public.messages(chat_id, created_at);

-- 4. Table Privileges (RLS still enforces row-level access)
GRANT SELECT ON public.items, public.profiles TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.profiles, public.items, public.bookings, public.chats, public.messages TO authenticated;

-- 5. Safe Profile Creation Trigger (no duplicates)
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, email)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', 'BaantLo User'),
    NEW.email
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 6. Authoritative Booking Validation & Pricing Trigger
CREATE OR REPLACE FUNCTION public.validate_and_price_booking()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_item_price integer;
  v_item_owner uuid;
  v_days integer;
  v_conflict_count integer;
BEGIN
  SELECT price, owner_id INTO v_item_price, v_item_owner
  FROM public.items
  WHERE id = NEW.item_id;

  IF v_item_price IS NULL THEN
    RAISE EXCEPTION 'Listing not found';
  END IF;

  IF TG_OP = 'INSERT' THEN
    IF NEW.renter_id = v_item_owner THEN
      RAISE EXCEPTION 'Owners cannot book their own listings';
    END IF;
    IF NEW.start_date < CURRENT_DATE THEN
      RAISE EXCEPTION 'Start date cannot be in the past';
    END IF;
    IF NEW.end_date < NEW.start_date THEN
      RAISE EXCEPTION 'End date must be on or after start date';
    END IF;

    -- Check overlapping active bookings
    SELECT COUNT(*) INTO v_conflict_count
    FROM public.bookings
    WHERE item_id = NEW.item_id
      AND status IN ('pending', 'accepted')
      AND start_date <= NEW.end_date
      AND end_date >= NEW.start_date;

    IF v_conflict_count > 0 THEN
      RAISE EXCEPTION 'Selected dates overlap with an existing booking';
    END IF;

    -- Force authoritative server-side values
    NEW.owner_id := v_item_owner;
    NEW.status := 'pending';
    v_days := (NEW.end_date - NEW.start_date) + 1;
    NEW.total_price := v_item_price * v_days;
  ELSIF TG_OP = 'UPDATE' THEN
    -- Prevent tampering with immutable fields
    IF NEW.item_id <> OLD.item_id OR NEW.renter_id <> OLD.renter_id
       OR NEW.owner_id <> OLD.owner_id OR NEW.total_price <> OLD.total_price
       OR NEW.start_date <> OLD.start_date OR NEW.end_date <> OLD.end_date THEN
      RAISE EXCEPTION 'Booking details cannot be modified after creation';
    END IF;

    -- Enforce role-based status transitions
    IF auth.uid() = OLD.renter_id THEN
      IF NEW.status <> 'cancelled' THEN
        RAISE EXCEPTION 'Renters can only cancel their bookings';
      END IF;
    ELSIF auth.uid() = OLD.owner_id THEN
      IF NEW.status NOT IN ('accepted', 'rejected', 'completed') THEN
        RAISE EXCEPTION 'Invalid owner status transition';
      END IF;
    ELSE
      RAISE EXCEPTION 'Not authorized to update this booking';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_booking ON public.bookings;
CREATE TRIGGER trg_validate_booking
  BEFORE INSERT OR UPDATE ON public.bookings
  FOR EACH ROW EXECUTE FUNCTION public.validate_and_price_booking();

-- 7. Enable RLS on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;

-- Profiles RLS
DROP POLICY IF EXISTS "Profiles are viewable by everyone" ON public.profiles;
CREATE POLICY "Profiles are viewable by everyone"
  ON public.profiles FOR SELECT USING (true);

DROP POLICY IF EXISTS "Users can insert own profile" ON public.profiles;
CREATE POLICY "Users can insert own profile"
  ON public.profiles FOR INSERT WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
CREATE POLICY "Users can update own profile"
  ON public.profiles FOR UPDATE USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

-- Items RLS
DROP POLICY IF EXISTS "Available items are viewable by everyone" ON public.items;
CREATE POLICY "Available items are viewable by everyone"
  ON public.items FOR SELECT USING (is_available = true OR auth.uid() = owner_id);

DROP POLICY IF EXISTS "Users can create own items" ON public.items;
CREATE POLICY "Users can create own items"
  ON public.items FOR INSERT WITH CHECK (auth.uid() = owner_id);

DROP POLICY IF EXISTS "Owners can update own items" ON public.items;
CREATE POLICY "Owners can update own items"
  ON public.items FOR UPDATE USING (auth.uid() = owner_id) WITH CHECK (auth.uid() = owner_id);

DROP POLICY IF EXISTS "Owners can delete own items" ON public.items;
CREATE POLICY "Owners can delete own items"
  ON public.items FOR DELETE USING (auth.uid() = owner_id);

-- Bookings RLS
DROP POLICY IF EXISTS "Participants can view bookings" ON public.bookings;
CREATE POLICY "Participants can view bookings"
  ON public.bookings FOR SELECT USING (auth.uid() = renter_id OR auth.uid() = owner_id);

DROP POLICY IF EXISTS "Renters can create bookings" ON public.bookings;
CREATE POLICY "Renters can create bookings"
  ON public.bookings FOR INSERT WITH CHECK (auth.uid() = renter_id);

DROP POLICY IF EXISTS "Participants can update bookings" ON public.bookings;
CREATE POLICY "Participants can update bookings"
  ON public.bookings FOR UPDATE
  USING (auth.uid() = renter_id OR auth.uid() = owner_id)
  WITH CHECK (auth.uid() = renter_id OR auth.uid() = owner_id);

-- Chats RLS
DROP POLICY IF EXISTS "Participants can view chats" ON public.chats;
CREATE POLICY "Participants can view chats"
  ON public.chats FOR SELECT USING (auth.uid() = renter_id OR auth.uid() = owner_id);

DROP POLICY IF EXISTS "Renters can create chats" ON public.chats;
CREATE POLICY "Renters can create chats"
  ON public.chats FOR INSERT WITH CHECK (auth.uid() = renter_id);

DROP POLICY IF EXISTS "Participants can update chats" ON public.chats;
CREATE POLICY "Participants can update chats"
  ON public.chats FOR UPDATE
  USING (auth.uid() = renter_id OR auth.uid() = owner_id);

-- Messages RLS
DROP POLICY IF EXISTS "Chat participants can view messages" ON public.messages;
CREATE POLICY "Chat participants can view messages"
  ON public.messages FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.chats c
      WHERE c.id = messages.chat_id
        AND (c.renter_id = auth.uid() OR c.owner_id = auth.uid())
    )
  );

DROP POLICY IF EXISTS "Chat participants can send messages" ON public.messages;
CREATE POLICY "Chat participants can send messages"
  ON public.messages FOR INSERT WITH CHECK (
    auth.uid() = sender_id AND
    EXISTS (
      SELECT 1 FROM public.chats c
      WHERE c.id = messages.chat_id
        AND (c.renter_id = auth.uid() OR c.owner_id = auth.uid())
    )
  );

DROP POLICY IF EXISTS "Chat participants can mark messages read" ON public.messages;
CREATE POLICY "Chat participants can mark messages read"
  ON public.messages FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM public.chats c
      WHERE c.id = messages.chat_id
        AND (c.renter_id = auth.uid() OR c.owner_id = auth.uid())
    )
  );

-- 8. Storage Bucket & Scoped Policies
INSERT INTO storage.buckets (id, name, public)
VALUES ('listing-images', 'listing-images', true)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Public read listing images" ON storage.objects;
CREATE POLICY "Public read listing images"
  ON storage.objects FOR SELECT USING (bucket_id = 'listing-images');

DROP POLICY IF EXISTS "Users upload to own folder" ON storage.objects;
CREATE POLICY "Users upload to own folder"
  ON storage.objects FOR INSERT WITH CHECK (
    bucket_id = 'listing-images'
    AND auth.role() = 'authenticated'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

DROP POLICY IF EXISTS "Users delete own images" ON storage.objects;
CREATE POLICY "Users delete own images"
  ON storage.objects FOR DELETE USING (
    bucket_id = 'listing-images'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

-- 9. Enable Realtime for messages
DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.messages;
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;
