# Tech News Digest

A small agentic skill for [Claude Cowork](https://www.anthropic.com/) that produces a daily curated tech news digest and drops it into my inbox as a clean HTML email.

Every run:

1. Pulls the freshest stories from TechCrunch, The Verge, and Wired (last ~48 hours).
2. Pulls recent public posts from six tech CEOs — Jensen Huang, Sam Altman, Sundar Pichai, Satya Nadella, Elon Musk, Mark Zuckerberg.
3. Scores, ranks, and picks the top 7 news items + top 3 CEO posts.
4. Deduplicates against a Supabase history log so nothing repeats across days.
5. Renders a single-column HTML email (inline styles, Gmail-safe, ~10KB).
6. Logs every included story to Supabase.
7. Creates a Gmail draft ready to send.

## Why

I wanted a lightweight, personally-curated alternative to scrolling three news sites and six X profiles every morning. The skill takes the recurring, low-judgement parts of that routine and automates them, while keeping the final send under my control.

## How it's built

- **Agent runtime:** Claude Cowork skills (Markdown prompts + structured pipeline).
- **Search:** built-in WebSearch tool — no scraping, no auth.
- **Storage:** Supabase (`news_digests` table — one row per story, unique URL hash for dedup).
- **Email:** Gmail connector via MCP — `create_draft` with both `htmlBody` and a plain-text fallback.

## Repo contents

```
skill/
  SKILL.md                        # the skill prompt & pipeline
  references/
    supabase_schema.sql           # the news_digests table DDL
    email_template.html           # starter HTML for the digest body
samples/
  sample-digest.html              # a rendered example (Apr 15, 2026)
```

## Installing

Drop the `skill/` folder into your Claude Cowork skills directory, apply `skill/references/supabase_schema.sql` to a Supabase project you own, and tell Claude "run my tech digest." The skill's description handles the trigger matching.

Add your own recipient addresses where the SKILL.md currently says *"configured in the user's copy of this skill."* Keep your address out of the public repo.

## License

MIT. See `LICENSE`.
