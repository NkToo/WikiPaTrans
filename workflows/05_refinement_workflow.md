# Workflow 05: Refinement

## Goal

Produce an optional improved translation artifact without overwriting the faithful `translation.wiki`.

Use `$wikipedia-refine` for this phase.

## Required Files

- `translation/translation.wiki`
- `refinement/refinement_review.md`
- `refinement/refined_edit.wiki`
- `refinement/refined_translation.wiki`

## Process

1. Confirm `translation/translation.wiki` has already been finalized.
2. Create `refinement/refinement_notes.md` with agent-authored improvement proposals.
3. Generate `refinement/refinement_review.md` from `refinement/refinement_notes.md`, `translation/draft_alerts.md`, and remaining known issues.
4. Copy `translation/translation.wiki` into `refinement/refined_edit.wiki`.
5. Stop for human approval before applying optional improvements.
6. Edit `refinement/refined_edit.wiki` only within translation-article scope.
7. Validate `refinement/refined_edit.wiki`.
8. Finalize into `refinement/refined_translation.wiki`.

## Rules

- Keep `translation/translation.wiki` unchanged.
- Do not add unsupported facts or unsourced expansions.
- Prefer clarifications, de-ambiguation, natural phrasing, and category cleanup.
- Prefer clarifications, de-ambiguation, natural phrasing, category cleanup, and source-faithful rewrite suggestions when a more natural Japanese sentence can be proposed.
- Record phase state in `metadata.json` so an external GUI can reason about progress.
- `refinement/refinement_review.md` must reference the current `refinement/refined_edit.wiki` line numbers, not stale draft-stage line numbers.
- Each refinement note should include enough local context to review quickly: current translation, source wording when relevant, confidence, and rationale.
- If an English category is left in place, include an unverified Japanese example instead of listing the English category alone.
- `refinement/refinement_notes.md` is where the agent records article-specific quality suggestions after actually reading the article; scripts only package those notes for human review.
- If a refinement note involves a proper noun, `refinement/refinement_notes.md` should also record whether a Wikipedia link target should be added, preserved, or left plain.
