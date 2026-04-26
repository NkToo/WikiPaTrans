# Workflow 03: Translation

## Goal

Produce a draft that is easy for a human to review against the source.

## Required Files

- `source/original_lined.wiki`
- `translation/draft.wiki`
- `translation/draft_alerts.md`
- `translation/edit.wiki`

## Process

1. Confirm glossary approval has been recorded in `metadata.json`.
2. Prepare `source/original_lined.wiki` from `source/original.wiki`.
3. Keep markers stable across `source/original_lined.wiki`, `translation/draft.wiki`, and `translation/edit.wiki`.
4. Translate into `translation/draft.wiki`.
5. Build `translation/draft_alerts.md` to surface untranslated terms, generic referents, and source-faithfulness watchpoints.
6. Keep `translation/*` faithful to the source; if a more interpretive rewrite looks desirable, capture it as a later refinement candidate instead of applying it here.
7. Copy to `translation/edit.wiki` for human review.
8. Review in VS Code with side-by-side diff or split editors.
9. Record human translation approval.
10. Validate marker alignment and unresolved placeholders.
11. Finalize from `translation/edit.wiki` into `translation/translation.wiki`.

Use `$wikipedia-draft` for this phase.

## Translation Rules

- keep wiki structure intact
- remove `{{Short description|...}}`
- remove `{{Authority control}}`
- do not translate categories during drafting
- use the glossary-approved Japanese article title for the main subject; do not leave the source title untranslated by omission
- translate headings, infobox values, captions, and body prose
- preserve refs and templates structurally
- move military rank titles after personal names in Japanese prose
- surface untranslated or doubtful source terms in `translation/draft_alerts.md`
- do not resolve generic source referents into specific names unless the source already names them
- do not upgrade place mentions into named events unless the source already does so
- do not add contrast or causality markers absent from the source unless Japanese grammar requires them

## Human Interaction

The human reviews prose in `translation/edit.wiki`, not the raw source and not the final output artifact.
This keeps the collaboration point precise.
Finalization should happen only after that review has been explicitly approved.

## VS Code Review Pattern

Because Codex is already running in VS Code, the default review surface is also VS Code.

- compare source and edited translation with `source/original_lined.wiki` on the left and `translation/edit.wiki` on the right
- compare draft and edited translation with `translation/draft.wiki` on the left and `translation/edit.wiki` on the right when reviewing user changes
- the workflow guarantees file generation, not editor automation

## Safe Parallel Tasks During Translation

While the human is reviewing `translation/edit.wiki`, the agent may in parallel:

- gather candidate category mappings
- prepare citation-format observations
- note likely style-guide updates from earlier edits

The agent must not in parallel:

- rewrite `translation/edit.wiki`
- finalize `translation/translation.wiki`
- alter glossary state for the same article without telling the human
