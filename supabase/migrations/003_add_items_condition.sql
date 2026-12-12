-- ============================================================================
-- BaantLo Schema Migration: Add 'condition' column to public.items
-- Execute in: Supabase Dashboard -> SQL Editor -> New Query -> Run
-- ============================================================================

ALTER TABLE public.items
ADD COLUMN IF NOT EXISTS condition text NOT NULL DEFAULT 'Good';

-- Refresh PostgREST schema cache so the new column is immediately visible
NOTIFY pgrst, 'reload schema';
