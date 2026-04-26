# Workflow 04: Finalize and QA

## Goal

Convert the reviewed draft into a publishable final file and make remaining risks visible.

Use `$wikipedia-finalize` for this phase.

## Process

1. Confirm human translation approval has been recorded.
2. Finalize `edit.wiki` into `translation.wiki`.
3. Run marker and structure checks.
4. Review refs and categories.
5. Record open risks in `qa_checklist.md`.

## Minimal QA Questions

- Were all line markers removed from `translation.wiki`?
- Were categories intentionally handled?
- Are there unresolved glossary placeholders left?
- Are there broken refs or template closures?
- Is the article still traceable to the frozen source revision in `metadata.json`?

`translation.wiki` is the faithful translation-stage artifact.
If optional post-translation improvements are wanted, move to the refinement phase instead of mutating the meaning of this stage.
