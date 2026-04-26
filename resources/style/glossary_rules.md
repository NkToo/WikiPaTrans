# Glossary Rules

## Priority Order

1. Existing Japanese Wikipedia article with concept match
2. Existing Japanese redirect with concept match
3. Provisional Japanese title with explicit markup and notes
4. Human review

## Minimum Quality Bar

For each row, the agent must determine:

- what the English link refers to
- whether a Japanese article exists
- whether the Japanese article is the same concept
- whether the chosen markup is safe for translation

## Evidence Expectations

Good evidence notes are short but specific:

- `langlink matched directly`
- `redirect resolved en:French First Republic -> en:French Republic; ja article exists`
- `no JA article found; provisional title based on person transcription`
- `possible same-name mismatch; needs human review`

Bad evidence notes:

- `checked`
- `seems fine`
- `probably`
