# Workflow 01: Article Intake

## Goal

Create a clean, reproducible workspace for one English Wikipedia article.

## Steps

1. Extract the title from a URL or accept a plain title.
2. Create `articles/<slug>/`.
3. Fetch the English source into `original.wiki`.
4. Record `title`, `slug`, `source_url`, `revision_id`, `fetched_at`, and `status` in `metadata.json`.
5. Create `qa_checklist.md`.

## Human Interaction

Ask the human only if:

- the requested title is ambiguous
- the article is missing
- the intended scope is not obvious from the title

Do not ask the human to paste the source text unless source acquisition is genuinely blocked.
