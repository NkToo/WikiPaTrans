---
name: wikipedia-refine
description: Apply optional post-translation improvements in the WikiPaTrans project. Use when Codex is working with `refinement_review.md`, `refined_edit.wiki`, or `refined_translation.wiki`, after `translation.wiki` already exists and the task is to apply human-approved improvements without changing the faithful translation-stage artifact.
---

# Wikipedia Refine

Refine a finished translation without overwriting `translation.wiki`.
Keep this phase optional, reviewable, and constrained.

## Use This Skill

Apply this skill when the active work is any of:

- generating `refinement_review.md`
- editing `refined_edit.wiki`
- producing `refined_translation.wiki`

Do not use this skill to skip glossary review, draft review, or core finalization.

## Working Rules

1. Read [references/refine-contract.md](references/refine-contract.md) before editing refinement files.
2. Prefer the project scripts:
   `scripts/Start-RefinementWorkflow.ps1`
   `scripts/Approve-RefinementReview.ps1`
   `scripts/Test-RefinementWorkspace.ps1`
   `scripts/Finalize-Refinement.ps1`
3. Keep `translation.wiki` unchanged.
4. Treat refinement as human-approved improvement work, not as a license to rewrite the article from scratch.

## Output Standard

- `refinement_review.md` should state proposed improvements clearly.
- `refined_edit.wiki` should be the editable refinement surface.
- `refined_translation.wiki` should be cleaner or more publishable than `translation.wiki` while staying faithful to the source.
