-- ============================================================================
-- BaantLo Migration 007: Guarantee Chat Read Receipts (`messages.is_read`)
-- Execute in: Supabase Dashboard -> SQL Editor -> New Query -> Run
-- Idempotent & safe to run multiple times.
-- ============================================================================

-- 1. Ensure `content` and `is_read` columns exist on public.messages
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'messages' AND column_name = 'content'
  ) THEN
    IF EXISTS (
      SELECT 1 FROM information_schema.columns
      WHERE table_schema = 'public' AND table_name = 'messages' AND column_name = 'body'
    ) THEN
      ALTER TABLE public.messages RENAME COLUMN body TO content;
    ELSIF EXISTS (
      SELECT 1 FROM information_schema.columns
      WHERE table_schema = 'public' AND table_name = 'messages' AND column_name = 'message'
    ) THEN
      ALTER TABLE public.messages RENAME COLUMN message TO content;
    ELSE
      ALTER TABLE public.messages ADD COLUMN content text NOT NULL DEFAULT '';
    END IF;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'messages' AND column_name = 'is_read'
  ) THEN
    ALTER TABLE public.messages ADD COLUMN is_read boolean NOT NULL DEFAULT false;
  END IF;
END $$;

-- 2. Ensure authenticated users have SELECT, INSERT, UPDATE privileges on chats & messages
GRANT SELECT, INSERT, UPDATE ON TABLE public.chats, public.messages TO authenticated;

-- 3. Ensure RLS UPDATE policy on public.messages has both USING and WITH CHECK
--    so chat participants can permanently mark incoming messages as read.
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Chat participants can mark messages read" ON public.messages;
CREATE POLICY "Chat participants can mark messages read"
  ON public.messages FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.chats c
      WHERE c.id = messages.chat_id
        AND (c.renter_id = auth.uid() OR c.owner_id = auth.uid())
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.chats c
      WHERE c.id = messages.chat_id
        AND (c.renter_id = auth.uid() OR c.owner_id = auth.uid())
    )
  );

-- 4. Refresh PostgREST schema cache
NOTIFY pgrst, 'reload schema';
