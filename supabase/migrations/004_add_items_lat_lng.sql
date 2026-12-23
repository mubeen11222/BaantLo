-- ============================================================================
-- BaantLo Schema Migration: Add real GPS coordinates to public.items
-- Execute in: Supabase Dashboard -> SQL Editor -> New Query -> Run
-- ============================================================================

ALTER TABLE public.items
  ADD COLUMN IF NOT EXISTS latitude double precision,
  ADD COLUMN IF NOT EXISTS longitude double precision;

-- Backfill existing rows? Optional: app automatically resolves sector names
-- (e.g. "F-9, Islamabad") to real coordinates when latitude/longitude are NULL.

-- Refresh PostgREST schema cache so the new columns are immediately visible
NOTIFY pgrst, 'reload schema';

