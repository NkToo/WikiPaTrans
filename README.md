# WikiPaTrans

`WikiPaTrans` is a Codex/GPT-5.4-native rebuild of the original `Wikipedia Translation` project.

The project keeps the original strengths:

- article work is isolated under `articles/`
- source text is frozen before translation
- glossary work happens before prose translation
- the human remains the final authority on ambiguous naming and editorial judgment

The project replaces the original weak points:

- workflow progress is enforced by structured files, not only prose instructions
- glossary coverage is machine-checkable
- human review packets are explicit artifacts
- translation review uses dedicated intermediate files instead of mixing draft and final output

## Core Principles

1. The source article must be frozen before work starts.
2. `original.wiki` is never edited.
3. Translation cannot start until glossary coverage is complete.
4. The agent must record its decisions, not just their outputs.
5. The human only reviews high-value judgment calls, not missing homework.
6. Glossary work decides link targets, not prose-facing labels.
7. `translation.wiki` is the faithful reviewed translation artifact; interpretive upgrades belong to refinement.

## Project Layout

```text
WikiPaTrans/
|- AGENTS.md
|- README.md
|- articles/
|- workflows/
|- scripts/
|- templates/
`- resources/
```

## Browser GUI

This project now includes a local browser GUI that sits on top of the existing script gates.
It does not replace the article-state workflow. It exposes the same state-driven steps in a browser and uses the local `codex` CLI for AI judgment tasks.

Start it with:

```powershell
scripts/Start-WebGui.ps1 -OpenBrowser
```

Default URL:

```text
http://127.0.0.1:8765
```

The GUI provides:

- article creation via `Start-GlossaryWorkflow.ps1`
- workflow buttons for glossary, translation, and refinement stage scripts
- browser-based viewing and editing of article artifacts
- a job console for PowerShell and Codex runs
- Codex-backed actions for glossary resolution, draft creation, final QA preparation, and refinement work

The GUI keeps `source/original.wiki` read-only and continues to rely on script-level and metadata-level gating.

Each article lives under its own directory:

```text
articles/<slug>/
|- metadata.json
|- source/
|  |- original.wiki
|  `- original_lined.wiki
|- glossary/
|  |- glossary_inventory.csv
|  |- glossary.md
|  `- glossary_review.md
|- translation/
|  |- draft.wiki
|  |- draft_alerts.md
|  |- edit.wiki
|  |- translation.wiki
|  `- qa_checklist.md
`- refinement/
   |- refinement_review.md
   |- refined_edit.wiki
   `- refined_translation.wiki
```

## What Actually Controls Codex

`workflows/` is not a special Codex control surface.
It is operator documentation only.

The parts that actually constrain behavior are:

- `AGENTS.md`
- script-level gates and validation failures in `scripts/`
- the article state recorded in `metadata.json`

If a rule matters operationally, it should not live only in `workflows/`.

The scripts are intentionally article-dir-oriented and state-based so a future GUI can call them without reverse-engineering terminal behavior.
Each phase should be readable from `metadata.json` and reproducible from files inside one article directory.

## Codex Skills

This project also ships Codex-native skills under `.codex/skills/`.
Use them to compress repeated judgment patterns, not to replace script gates.

- `$wikipedia-glossary`: glossary target resolution and review-packet shaping
- `$wikipedia-draft`: line-aware drafting and review workflow
- `$wikipedia-finalize`: final QA and output validation
- `$wikipedia-refine`: post-translation refinement after human approval

Recommended split:

- `AGENTS.md`: project invariants
- `.codex/skills/`: repeated phase-specific reasoning
- `scripts/`: enforced sequencing and validation
- `metadata.json`: workflow state

## Human-Agent Checkpoints

There are only five places where a human should normally intervene:

1. Intake: confirm the target article if the title or scope is unclear.
2. Glossary review: approve or correct only the unresolved or high-risk link targets listed in `glossary/glossary_review.md`.
3. Draft review: edit `translation/edit.wiki` while diffing against `source/original_lined.wiki`.
4. Translation approval: approve `translation/edit.wiki` after review and before `translation.wiki` is created.
5. Refinement review: approve optional post-translation improvements in `refinement/refinement_review.md` before `refined_translation.wiki` is created.

If the agent asks the human to do raw extraction, bulk glossary filling, or initial evidence gathering, it is violating the intended operating model.
Refinement quality suggestions are agent-authored judgments. Scripts should anchor them to current lines and excerpts, not pretend that narrow detection rules are the review itself.
When a refinement note concerns a proper noun, the agent should also record whether that expression ought to become a Wikipedia link target.
Translation review must not quietly absorb refinement work. If the agent wants to resolve `the king` into a named person, or a place mention into a named battle, that belongs in refinement unless the source already says it.

## Recommended Flow

1. Run `scripts/Start-GlossaryWorkflow.ps1 -Title "<article>"`
2. Agent uses `$wikipedia-glossary` to resolve and update `glossary/glossary_inventory.csv`
3. Run `scripts/Complete-GlossaryWorkflow.ps1 -ArticleDir "articles/<slug>"`
4. Human reviews `glossary/glossary_review.md`
5. Run `scripts/Approve-GlossaryReview.ps1`
6. Run `scripts/Start-TranslationWorkflow.ps1 -ArticleDir "articles/<slug>"`
7. Agent uses `$wikipedia-draft` to translate into `translation/draft.wiki` and `translation/edit.wiki`
8. Run `scripts/Build-DraftAlerts.ps1 -ArticleDir "articles/<slug>"` to surface untranslated terms and source-faithfulness watchpoints
9. Run `scripts/Test-TranslationWorkspace.ps1`
   This also fails if standard section headings such as `References` remain in English.
10. Run `scripts/Approve-TranslationReview.ps1 -ArticleDir "articles/<slug>"`
11. Agent uses `$wikipedia-finalize` before `scripts/Finalize-Translation.ps1`
12. Run `scripts/Start-RefinementWorkflow.ps1 -ArticleDir "articles/<slug>"`
13. Human reviews `refinement/refinement_review.md`
14. Run `scripts/Approve-RefinementReview.ps1 -ArticleDir "articles/<slug>"`
15. Edit `refinement/refined_edit.wiki` if approved improvements should be applied
16. Run `scripts/Test-RefinementWorkspace.ps1 -ArticleDir "articles/<slug>"`
17. Run `scripts/Finalize-Refinement.ps1 -ArticleDir "articles/<slug>"`

For routine use, prefer these orchestration scripts over manually sequencing low-level scripts.
The low-level scripts remain available for debugging and advanced use.

`Complete-GlossaryWorkflow.ps1` prepares `glossary/glossary_review.md`, `glossary/glossary.md`, and `glossary/glossary_inventory.csv` for review.
Use those files to review title choice only. Visible link labels and sentence wording belong to `translation/draft.wiki` / `translation/edit.wiki`.

## Review Surface

This project assumes review happens in VS Code.
The workflow only guarantees that the review files are generated in the article directory.

## Approval Gate

Glossary completion and glossary approval are different states.

- `glossary_ready`: the agent finished extraction and first-pass resolution
- `glossary_review_completed`: a human reviewed the glossary packet and approved moving on

`Prepare-TranslationWorkspace.ps1` now refuses to proceed until both are true.

Translation workspace completion and translation approval are also different states.

- `translation_ready`: the editable translation workspace exists
- `translation_review_completed`: a human reviewed `translation/edit.wiki` and approved finalization

`Finalize-Translation.ps1` now refuses to proceed until translation approval is recorded.
When it succeeds, it also generates `translation/publish_summary.txt` for attribution-edit-summary use.

Refinement completion and refinement approval are also different states.

- `refinement_ready`: the optional post-translation refinement workspace exists
- `refinement_review_completed`: a human approved entering the refinement stage

## Parallelism Policy

Use parallel work only inside clearly independent zones.

Safe to parallelize:

- glossary candidate research for multiple unresolved rows after `glossary_inventory.csv` exists
- reference reading in `resources/` while glossary research is ongoing
- translation-style note collection while the human is reviewing the glossary
- post-draft QA checks that do not mutate the same file

Do not parallelize:

- `Initialize-Article.ps1` and `Build-GlossaryInventory.ps1`
- any step that reads a file another step is still creating
- glossary approval and translation preparation
- multiple writers editing the same article file at once

Read the workflow documents in `workflows/` before operating on a new article.
