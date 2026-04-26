---
name: wikipedia-draft
description: Draft and revise Japanese Wikipedia article text for the WikiPaTrans project. Use when Codex is working with `original_lined.wiki`, `draft.wiki`, or `edit.wiki`, when glossary approval has already been recorded, and when the task is to translate line-aware source text into editable Japanese prose while preserving reviewability in VS Code.
---

# Wikipedia Draft

Draft line-aware Japanese article text after glossary approval.
Optimize for human comparison in VS Code, not for hidden one-shot output.

## Use This Skill

Apply this skill when the active work is any of:

- preparing `draft.wiki` from `original_lined.wiki`
- editing or checking `edit.wiki`
- preserving reviewable alignment between source and translation

Do not use this skill before glossary approval is recorded in `metadata.json`.

## Working Rules

1. Read [references/draft-contract.md](references/draft-contract.md) before drafting.
2. Prefer the project scripts:
   `scripts/Prepare-TranslationWorkspace.ps1`
   `scripts/Open-TranslationReview.ps1`
   `scripts/Test-TranslationWorkspace.ps1`
3. Treat glossary targets as fixed unless a clear drafting-time contradiction appears.
4. Decide visible labels, wording, and sentence shape here, but keep `translation/*` faithful to what the source actually says.
5. Preserve line markers and diffability so the human can compare source and translation side by side in VS Code.

## Output Standard

- `draft.wiki` should be a usable first-pass Japanese article.
- `edit.wiki` should remain the human-editable review surface.
- If an unresolved issue or a tempting interpretive improvement appears during drafting, record it explicitly instead of silently changing glossary decisions or source meaning.

## References

- [references/draft-contract.md](references/draft-contract.md): drafting rules, label policy, and VS Code review expectations
