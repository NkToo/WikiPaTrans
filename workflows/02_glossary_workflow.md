# Workflow 02: Glossary

## Goal

Transform raw wiki links into a reviewable, complete target-title inventory before translation begins.

## Required Files

- `glossary_inventory.csv`
- `glossary.md`
- `glossary_review.md`

## Process

1. Extract every unique `[[...]]` article link from `original.wiki`.
2. Add the source article's own title / main-subject name as a glossary row even if it is not linked in the body.
3. Resolve redirects where possible.
4. Detect a Japanese article when available.
5. Fill structured columns for every row.
6. Record evidence and notes.
7. Generate:
   - `glossary.md`: full target-title table
   - `glossary_review.md`: only unresolved or risky target-title rows

Use `$wikipedia-glossary` for this phase.

## Required Columns

`glossary_inventory.csv` must contain:

- `Source`
- `Label`
- `EnTitle`
- `JaTitle`
- `JaMarkup`
- `Status`
- `NeedsHumanReview`
- `Issue`
- `Evidence`
- `Notes`

## Rules

- `JaMarkup` must always be filled, even if it is a placeholder.
- `Evidence` must describe why the row is in its current state.
- `NeedsHumanReview` is `yes` only when the agent has already done the first pass and still needs judgment.
- `blocked` is reserved for cases that truly prevent safe translation.
- Visible labels and sentence-level wording are not decided here; they belong to the drafting stage unless title disambiguation itself requires review.

## Stop Condition

Do not begin translation until `scripts/Test-GlossaryCoverage.ps1 -RequireReady` passes.
After that, stop again for human review and record approval before translation.
