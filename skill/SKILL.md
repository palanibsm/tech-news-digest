---
name: tech-news-digest
description: A daily Tech News Digest skill — fetch the latest stories from TechCrunch, The Verge, and Wired plus recent posts from top tech CEOs (Jensen Huang, Sam Altman, Sundar Pichai, Satya Nadella, Elon Musk, Mark Zuckerberg), score and rank them, deduplicate against a Supabase history, render a clean HTML digest, log it, and email it. Use this skill whenever the user says "run my tech digest", "daily tech digest", "tech news digest", "send me today's tech briefing", "fire my morning tech brief", or any phrase that asks for a curated roll-up of the latest tech news and CEO posts — even if they don't name the skill explicitly.
---

# Tech News Digest

This skill produces a daily tech news digest. It pulls the latest stories from three news sites plus recent posts from six tech CEOs, ranks them, strips anything already sent, renders an HTML email, logs it in Supabase, and delivers it to the configured inbox(es).

## Output at a glance

- **Recipients:** configured in the user's copy of this skill (keep the list out of the public version)
- **Subject:** `Tech Digest — YYYY-MM-DD`
- **Body:** HTML digest with two sections — *Top 7 News* and *Top 3 CEO Posts*
- **Logged in:** Supabase `news_digests` table

Work through the pipeline in order. Each step has a clear entry and exit condition so you can pick up mid-run if something fails.

## Pipeline

### 1. Confirm Supabase is ready

Before doing anything else, make sure the `news_digests` table exists in the user's Supabase project. The table schema lives in `references/supabase_schema.sql`.

Use the Supabase MCP tools:

1. `list_projects` → find the user's project (ask if there's more than one).
2. `list_tables` on the `public` schema — check for `news_digests`.
3. If missing, apply the migration from `references/supabase_schema.sql` via `apply_migration` (name it `create_news_digests`).

Confirm the table is there before moving on. If Supabase is unreachable, tell the user and stop — the dedup and history logging steps depend on it.

### 2. Fetch news from the three sites

Run web searches targeting each source directly so results stay on-domain. Keep each search narrow — recency is what matters.

Use WebSearch with queries like:

- `site:techcrunch.com` with a time filter for the last 48 hours
- `site:theverge.com` with the same filter
- `site:wired.com` with the same filter

Aim for ~10 candidate stories per site. Capture for each: title, URL, published date, one-line summary, source.

Use today's date (check `env` or run `date` if unsure) to bound "last 24–48 hours." Stories older than 48 hours should be dropped unless they're genuinely major and nothing more recent exists on the topic.

### 3. Fetch CEO posts

For each of the six CEOs, search for their recent public posts. X/Twitter is the main surface; Instagram and LinkedIn public posts are Google-indexed and can be surfaced via search too.

CEOs to cover:

- Jensen Huang (NVIDIA)
- Sam Altman (OpenAI)
- Sundar Pichai (Google)
- Satya Nadella (Microsoft)
- Elon Musk (X / Tesla)
- Mark Zuckerberg (Meta)

Capture author, post URL, rough timestamp, and a one-line gist. If a CEO has nothing meaningful in the window, skip them — do not pad.

### 4. Score and rank

Pick the **top 7 news stories** and **top 3 CEO posts**. Score on three dimensions, then pick the highest combined signal:

- **Recency** — newer is better; anything over 48 hours is penalised heavily.
- **Impact** — product launches, earnings, regulation, major model releases, M&A, leadership changes count most.
- **Novelty** — if multiple sources cover the same story, pick one and drop the duplicates.

### 5. Deduplicate against Supabase

Compute a stable hash of each canonical URL (SHA-256 of the normalised URL — lowercase host, strip tracking params, drop trailing slash). Query `news_digests` for matching hashes and drop anything already seen. Promote backups to fill gaps; don't reach for stale stuff.

### 6. Render the HTML digest

Build the HTML inline using `references/email_template.html` as your starting point.

Design principles:

- Single-column, max ~640px wide, system font stack.
- Section headers for *Top News* and *From the CEOs*.
- Each item: bold headline → one-line summary → source + relative date → link.
- No external CSS, no JS, no tracking pixels. Inline styles only so it renders in Gmail.
- Keep it under ~40KB so Gmail doesn't clip it.

### 7. Log to Supabase

Insert one row into `news_digests` **per story** included in the digest (news + CEO posts). Store the full rendered HTML on every row so each row is self-contained and the table doubles as a searchable history log.

### 8. Send via Gmail

Use the Gmail connector.

**CRITICAL — the rendered HTML goes into `htmlBody`, not `body`.** The `create_draft` tool takes two separate parameters:

- `htmlBody` — full rendered digest HTML. Gmail renders this.
- `body` — plain-text fallback (no HTML tags). One line per item: `Headline — URL`.

If you put HTML into `body`, Gmail shows it as raw text. Always split the two.

The Gmail connector currently exposes `create_draft` only. Create the draft and tell the user to open Gmail → Drafts → Send.

### 9. Report back

After sending, reply with a short summary: number of items included, anything skipped via dedup, any CEO dropped for no fresh posts, timestamp of the send.

## Failure handling

- **Supabase down:** stop before sending. Better to miss a day than to send duplicates tomorrow.
- **Web search returns thin results:** note it in the recap and send whatever you have; don't fabricate.
- **Gmail send fails:** leave the Supabase rows in place — the next run will still dedup against them.
- **A CEO has nothing in 48h:** skip them silently.

## References

- `references/supabase_schema.sql` — table DDL for `news_digests`
- `references/email_template.html` — starter HTML for the digest body
