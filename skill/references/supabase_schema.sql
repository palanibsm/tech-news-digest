-- Migration: create_news_digests
-- Stores one row per story included in a Tech News Digest run.
-- Used by the tech-news-digest skill for dedup and history.

CREATE TABLE IF NOT EXISTS public.news_digests (
    id               bigserial PRIMARY KEY,
    run_date         date        NOT NULL,
    story_urls_hash  text        NOT NULL,
    digest_html      text        NOT NULL,
    sent_at          timestamptz NOT NULL DEFAULT NOW(),
    created_at       timestamptz NOT NULL DEFAULT NOW()
);

-- Fast lookup for dedup checks.
CREATE UNIQUE INDEX IF NOT EXISTS news_digests_story_hash_idx
    ON public.news_digests (story_urls_hash);

-- Helpful for querying history by date.
CREATE INDEX IF NOT EXISTS news_digests_run_date_idx
    ON public.news_digests (run_date DESC);

-- RLS: restrict to owner by default. Adjust to taste.
ALTER TABLE public.news_digests ENABLE ROW LEVEL SECURITY;

-- Allow service_role full access (used by the skill via the Supabase MCP).
DROP POLICY IF EXISTS "service_role full access" ON public.news_digests;
CREATE POLICY "service_role full access"
    ON public.news_digests
    FOR ALL
    TO service_role
    USING (true)
    WITH CHECK (true);
