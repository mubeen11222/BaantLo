-- ============================================================================
-- BaantLo All-in-One Fix: Permissions (42501), RLS, Storage & Sample Ads Seed
-- Execute in: Supabase Dashboard -> SQL Editor -> New Query -> Run
-- Safe to run multiple times (idempotent & non-destructive).
-- ============================================================================

-- 1. Schema & Sequence Grants
GRANT USAGE ON SCHEMA public TO anon, authenticated;

-- 2. Ensure core tables & latest columns exist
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

CREATE TABLE IF NOT EXISTS public.items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text DEFAULT '',
  category text NOT NULL,
  price integer NOT NULL CHECK (price > 0),
  price_unit text NOT NULL DEFAULT 'day',
  location text NOT NULL DEFAULT 'F-9, Islamabad',
  image_urls text[] NOT NULL DEFAULT '{}',
  is_available boolean NOT NULL DEFAULT true,
  condition text DEFAULT 'Like New',
  emoji text DEFAULT '📦',
  distance numeric(5,2) DEFAULT 0.8,
  rating numeric(3,2) DEFAULT 4.8,
  map_x numeric(5,2) DEFAULT 50.0,
  map_y numeric(5,2) DEFAULT 50.0,
  latitude double precision,
  longitude double precision,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.items ADD COLUMN IF NOT EXISTS price_unit text NOT NULL DEFAULT 'day';
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS image_urls text[] NOT NULL DEFAULT '{}';
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS is_available boolean NOT NULL DEFAULT true;
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS condition text DEFAULT 'Like New';
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS emoji text DEFAULT '📦';
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS distance numeric(5,2) DEFAULT 0.8;
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS rating numeric(3,2) DEFAULT 4.8;
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS map_x numeric(5,2) DEFAULT 50.0;
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS map_y numeric(5,2) DEFAULT 50.0;
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS latitude double precision;
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS longitude double precision;

-- 3. Table & Sequence Privileges (fixes Postgres 42501 permission denied!)
GRANT SELECT ON TABLE public.items TO anon, authenticated;
GRANT SELECT ON TABLE public.profiles TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.items TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.profiles TO authenticated;

DO $$
BEGIN
  IF to_regclass('public.bookings') IS NOT NULL THEN
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.bookings TO authenticated;
  END IF;
  IF to_regclass('public.chats') IS NOT NULL THEN
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.chats TO authenticated;
  END IF;
  IF to_regclass('public.messages') IS NOT NULL THEN
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.messages TO authenticated;
  END IF;
END $$;

GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated;

-- 4. Backfill missing profiles for ALL existing auth users
INSERT INTO public.profiles (id, full_name, email, sector)
SELECT
  u.id,
  COALESCE(NULLIF(trim(u.raw_user_meta_data->>'full_name'), ''), 'BaantLo Member'),
  u.email,
  'F-9, Islamabad'
FROM auth.users u
WHERE NOT EXISTS (
  SELECT 1 FROM public.profiles p WHERE p.id = u.id
);

-- Keep trigger active for future signups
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
    COALESCE(NULLIF(trim(NEW.raw_user_meta_data->>'full_name'), ''), 'BaantLo Member'),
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

-- 5. Enable RLS & Reset clean policies on profiles and items
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.items ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Profiles are viewable by everyone" ON public.profiles;
CREATE POLICY "Profiles are viewable by everyone"
  ON public.profiles FOR SELECT
  TO anon, authenticated
  USING (true);

DROP POLICY IF EXISTS "Users can insert own profile" ON public.profiles;
CREATE POLICY "Users can insert own profile"
  ON public.profiles FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
CREATE POLICY "Users can update own profile"
  ON public.profiles FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "Available items are viewable by everyone" ON public.items;
CREATE POLICY "Available items are viewable by everyone"
  ON public.items FOR SELECT
  TO anon, authenticated
  USING (is_available = true OR auth.uid() = owner_id);

DROP POLICY IF EXISTS "Users can create own items" ON public.items;
CREATE POLICY "Users can create own items"
  ON public.items FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = owner_id);

DROP POLICY IF EXISTS "Owners can update own items" ON public.items;
CREATE POLICY "Owners can update own items"
  ON public.items FOR UPDATE
  TO authenticated
  USING (auth.uid() = owner_id)
  WITH CHECK (auth.uid() = owner_id);

DROP POLICY IF EXISTS "Owners can delete own items" ON public.items;
CREATE POLICY "Owners can delete own items"
  ON public.items FOR DELETE
  TO authenticated
  USING (auth.uid() = owner_id);

-- 6. Storage bucket & RLS for listing images
INSERT INTO storage.buckets (id, name, public)
VALUES ('listing-images', 'listing-images', true)
ON CONFLICT (id) DO UPDATE SET public = true;

DROP POLICY IF EXISTS "Public read listing images" ON storage.objects;
CREATE POLICY "Public read listing images"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'listing-images');

DROP POLICY IF EXISTS "Users upload to own folder" ON storage.objects;
CREATE POLICY "Users upload to own folder"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'listing-images'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

DROP POLICY IF EXISTS "Users update own images" ON storage.objects;
CREATE POLICY "Users update own images"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'listing-images'
    AND auth.uid()::text = (storage.foldername(name))[1]
  )
  WITH CHECK (
    bucket_id = 'listing-images'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

DROP POLICY IF EXISTS "Users delete own images" ON storage.objects;
CREATE POLICY "Users delete own images"
  ON storage.objects FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'listing-images'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

-- 7. Seed 12 realistic rental listings across all 6 categories & Twin Cities
DO $$
DECLARE
  v_owner_id uuid;
BEGIN
  SELECT id INTO v_owner_id
  FROM public.profiles
  ORDER BY created_at ASC
  LIMIT 1;

  IF v_owner_id IS NULL THEN
    RAISE NOTICE 'No user profile found yet. Sign up once in BaantLo app, then re-run this script to seed sample ads.';
    RETURN;
  END IF;

  INSERT INTO public.items (
    owner_id, title, description, category, price, price_unit, location,
    image_urls, is_available, condition, emoji, distance, rating,
    map_x, map_y, latitude, longitude
  )
  SELECT v_owner_id, s.title, s.description, s.category, s.price, 'day', s.location,
         s.image_urls, true, s.condition, s.emoji, s.distance, s.rating,
         s.map_x, s.map_y, s.lat, s.lng
  FROM (VALUES
    ('Honda City 2022 Automatic', 'Clean family sedan, well maintained, AC chilled. Available for Islamabad & Murree trips.', 'cars', 6500, 'F-10, Islamabad', ARRAY['assets/citycar.jpeg'], 'Excellent', '🚗', 1.4, 4.9, 34.0, 25.0, 33.6938, 73.0124),
    ('Honda CG 125 Bike', 'Smooth engine, helmet included. Ideal for daily commute or quick city errands.', 'cars', 1500, 'Saddar, Rawalpindi', ARRAY[]::text[], 'Good', '🏍️', 8.2, 4.7, 45.0, 62.0, 33.5973, 73.0528),
    ('Bosch Cordless Drill Kit', '18V heavy-duty hammer drill with 2 batteries, charger, and full bit set.', 'tools', 850, 'F-8, Islamabad', ARRAY['assets/drill.jpeg'], 'Like New', '🛠️', 1.1, 4.9, 43.0, 18.0, 33.7118, 73.0389),
    ('High-Pressure Car Washer', '1600W compact pressure washer with foam cannon. Great for cars, driveways & roofs.', 'tools', 1200, 'G-11, Islamabad', ARRAY[]::text[], 'Mint Condition', '💦', 3.4, 4.8, 29.0, 35.0, 33.6689, 72.9990),
    ('Canon EOS DSLR + 50mm Lens', '24MP DSLR camera with memory card, spare battery, strap & carry bag.', 'devices', 2800, 'F-7, Islamabad', ARRAY['assets/dig.jpg'], 'Like New', '📷', 2.6, 5.0, 48.0, 15.0, 33.7215, 73.0561),
    ('GoPro Hero 11 Action Cam', 'Waterproof 5.3K action camera with chest mount, selfie stick & 2 batteries.', 'devices', 2200, 'Blue Area, Islamabad', ARRAY[]::text[], 'Mint Condition', '🎥', 3.1, 4.8, 51.0, 17.0, 33.7145, 73.0648),
    ('Sony WH-1000XM5 Headphones', 'Active noise-cancelling wireless headphones, ideal for travel, editing & gaming.', 'audio', 900, 'I-8, Islamabad', ARRAY['assets/headphones.jpg'], 'Like New', '🎧', 4.5, 4.9, 54.0, 35.0, 33.6680, 73.0736),
    ('Epson Full HD Projector', '3500 lumens bright projector with HDMI cable — perfect for cricket nights & presentations.', 'audio', 2500, 'Satellite Town, Rawalpindi', ARRAY[]::text[], 'Excellent', '📽️', 6.8, 4.7, 52.0, 48.0, 33.6352, 73.0699),
    ('4-Person Waterproof Tent', 'Easy pop-up camping tent for Northern areas (Swat, Naran, Hunza) with rainfly & pegs.', 'camping', 1400, 'E-7, Islamabad', ARRAY[]::text[], 'Good', '⛺', 2.2, 4.8, 45.0, 11.0, 33.7322, 73.0470),
    ('Mountain Bike (21-Speed)', 'Aluminum frame MTB with front suspension and disc brakes. Helmet included.', 'camping', 1100, 'Bahria Town Islamabad', ARRAY[]::text[], 'Excellent', '🚲', 14.5, 4.6, 65.0, 88.0, 33.5284, 73.1128),
    ('12ft Aluminum Extension Ladder', 'Lightweight yet sturdy folding ladder, safe for painting, lights & ceiling work.', 'ladders', 700, 'G-9, Islamabad', ARRAY['assets/ladder.jpeg'], 'Good', '🪜', 1.3, 4.8, 40.0, 27.0, 33.6881, 73.0322),
    ('Carpet Steam Cleaner', 'Deep-cleaning upholstery & carpet vacuum for sofas, rugs, and car interiors.', 'ladders', 1600, 'DHA Islamabad', ARRAY[]::text[], 'Like New', '🧹', 15.2, 4.9, 75.0, 90.0, 33.5240, 73.1536)
  ) AS s(title, description, category, price, location, image_urls, condition, emoji, distance, rating, map_x, map_y, lat, lng)
  WHERE NOT EXISTS (
    SELECT 1 FROM public.items i WHERE i.title = s.title
  );

  RAISE NOTICE 'BaantLo permissions fixed and sample listings seeded for owner %!', v_owner_id;
END $$;

-- 8. Reload PostgREST schema cache
NOTIFY pgrst, 'reload schema';
