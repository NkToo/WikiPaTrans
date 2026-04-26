---
name: wikipedia-finalize
description: Validate and finalize a translated Wikipedia article in the WikiPaTrans project. Use when Codex is working with `edit.wiki`, `translation.wiki`, or QA artifacts, when the human review pass is complete, and when the task is to catch unresolved placeholders, marker drift, or broken wiki markup before final output.
---

# Wikipedia Finalize

Validate the reviewed draft and produce `translation.wiki`.
Optimize for catching project-specific failure modes before the final artifact is emitted.

## Use This Skill

Apply this skill when the active work is any of:

- validating `edit.wiki` before finalization
- checking QA artifacts and unresolved placeholders
- producing or reviewing `translation.wiki`

Do not use this skill as a substitute for drafting or glossary resolution.

## Working Rules

1. Read [references/finalize-contract.md](references/finalize-contract.md) before final QA.
2. Prefer the project scripts:
   `scripts/Test-TranslationWorkspace.ps1`
   `scripts/Finalize-Translation.ps1`
3. Treat finalization as a gate, not a rewrite pass.
4. Stop and report if placeholders, marker drift, or broken wiki markup remain.
5. Preserve human edits from `edit.wiki`; do not normalize away intentional editorial choices.

## Output Standard

- `translation.wiki` should be clean, marker-free, and publishable as a project artifact.
- Remaining risks should be explicit and small.
- If finalization cannot be trusted, fail rather than paper over the problem.

## References

- [references/finalize-contract.md](references/finalize-contract.md): QA checklist, failure modes, and finalization policy
