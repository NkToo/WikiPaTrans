# Finalize Contract

## Goal

Turn the reviewed draft into `translation.wiki` only if the workspace passes project QA.

## Required Checks

Confirm all of these before trusting the output:

- human translation approval has been explicitly recorded
- marker alignment is intact
- unresolved placeholders are absent or explicitly called out
- wiki markup is not obviously broken
- human edits in `edit.wiki` are preserved
- `translation.wiki` has not drifted beyond the reviewed faithful translation into refinement-level interpretation
- `{{DEFAULTSORT:...}}` is adapted for Japanese Wikipedia
- categories are replaced with Japanese categories only when a Japanese counterpart is confirmed to exist
- standard section headings are in Japanese and use spaced heading markup such as `== 参考文献 ==`
- a publication summary string for history attribution is generated

Prefer running the project validators before making manual judgments.

## Fail Rather Than Blur

Do not hide these failures:

- marker drift
- missing lines
- unfinished provisional placeholders
- broken links or templates created during editing

If the output is not trustworthy, stop and report the exact failure.

## Final Artifact

`translation.wiki` should be:

- marker-free
- consistent with reviewed `edit.wiki`
- suitable as the project output artifact

## Category And Sort Rules

In Japanese output:

- use a Japanese `DEFAULTSORT`
- for people, put the family name first and the rest after it
- write the sort key in hiragana
- replace long vowels with the underlying vowel

Replace an English category with a Japanese category only when a Japanese counterpart is confirmed to exist.
If no Japanese category is confirmed, leave the category line in English for later human cleanup.
