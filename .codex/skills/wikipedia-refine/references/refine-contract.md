# Refine Contract

## Goal

Improve a completed translation while preserving the original finalized translation artifact.

## Allowed Improvements

- resolve remaining untranslated terms
- replace generic referents with explicit names when context is certain
- smooth phrasing that is still traceable to the source
- improve category and sort handling
- present proposals with enough context that a human can judge them without reopening the source by default
- surface translation-quality improvement opportunities and suggest more natural, source-faithful alternatives when the source supports them

## Forbidden Moves

- add new facts not supported by the source
- expand beyond translation-article scope
- silently replace `translation.wiki`

## Approval Model

Refinement starts only after a human approves `refinement_review.md`.
Keep state transitions in `metadata.json` so the phase can be driven by scripts or a future GUI.
`refinement_review.md` should show the current line, the source wording when it matters, the proposal confidence, and why the item is being raised.
Article-specific improvement proposals should be recorded in `refinement/refinement_notes.md` by the agent after reading the article. The script layer may anchor those proposals to line numbers and excerpts, but should not reduce the review to narrow pattern detectors.
When the proposal concerns a proper noun, `refinement/refinement_notes.md` should also record the intended link target judgment, not just the wording change.
