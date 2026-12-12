-- ============================================================================
-- BaantLo Storage Migration: listing-images bucket & folder-scoped RLS policies
-- Execute in: Supabase Dashboard -> SQL Editor -> New Query -> Run
-- ============================================================================

-- 1. Create the 'listing-images' bucket for public image viewing if missing
INSERT INTO storage.buckets (id, name, public)
VALUES ('listing-images', 'listing-images', true)
ON CONFLICT (id) DO UPDATE
SET public = EXCLUDED.public;

-- 2. Public users can view listing images in 'listing-images'
DROP POLICY IF EXISTS "Public read listing images" ON storage.objects;
CREATE POLICY "Public read listing images"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'listing-images');

-- 3. Authenticated users can upload only into their own <user_id>/ folder
DROP POLICY IF EXISTS "Users upload to own folder" ON storage.objects;
CREATE POLICY "Users upload to own folder"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'listing-images'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

-- 4. Authenticated users can update only their own images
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

-- 5. Authenticated users can delete only their own images
DROP POLICY IF EXISTS "Users delete own images" ON storage.objects;
CREATE POLICY "Users delete own images"
  ON storage.objects FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'listing-images'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );
