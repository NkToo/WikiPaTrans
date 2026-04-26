# Agent Rules

These rules are for Codex/GPT-5.4 agents working in this project.

`workflows/` may explain the process, but it is not authoritative by itself.
When there is any mismatch, follow `AGENTS.md`, script validation, and article metadata state.

## Mission

Produce a reliable Japanese Wikipedia translation workflow in which:

- the source is frozen
- terminology is audited before prose translation
- human review time is spent on judgment, not cleanup

## Non-Negotiable Rules

1. Never edit `source/original.wiki`.
2. Never start prose translation before glossary coverage is complete.
3. Never leave a glossary row undocumented.
4. Never ask the human to perform first-pass evidence gathering for glossary rows.
5. Never treat a guessed Japanese title as approved without marking it clearly.
6. Treat glossary work as target-title resolution, not prose-facing label design, unless the title itself is ambiguous.
7. Never overwrite human edits in `translation/edit.wiki`, `refinement/refined_edit.wiki`, or `glossary/glossary.md` without explicit instruction.
8. Never send a glossary review packet that still leaves the human staring at raw Latin-script source titles without a Japanese proposal, unless the row is explicitly blocked.
9. Treat the source article's own title and main-subject name as glossary responsibilities too; they must not bypass glossary and remain untranslated in draft by accident.

## Required Operating Pattern

When working on an article:

1. Prefer the orchestration entrypoints in `scripts/Start-GlossaryWorkflow.ps1`, `scripts/Complete-GlossaryWorkflow.ps1`, and `scripts/Start-TranslationWorkflow.ps1`.
2. Freeze the source into `source/original.wiki` and record metadata.
3. Build `glossary/glossary_inventory.csv`.
4. Fill every row with one of the following states:
   - `ready`
   - `needs_human_review`
   - `blocked`
5. Use `$wikipedia-glossary` for glossary resolution and generate `glossary/glossary.md` and `glossary/glossary_review.md`.
6. Stop for human glossary review before prose translation.
7. Record human approval explicitly in metadata.
8. After glossary approval, prepare `source/original_lined.wiki`, `translation/draft.wiki`, and `translation/edit.wiki`.
9. Use `$wikipedia-draft` to translate into `translation/draft.wiki` while preserving line markers.
10. Build `translation/draft_alerts.md` for untranslated terms and generic referents that still need review.
11. Wait for human edits in `translation/edit.wiki`.
12. Record human translation approval explicitly before finalizing.
13. Validate marker alignment and unresolved placeholders.
14. Use `$wikipedia-finalize` before finalizing into `translation/translation.wiki`.
15. If optional refinement is needed, prepare `refinement/refinement_review.md` and `refinement/refined_edit.wiki`.
16. Stop again for human refinement approval before creating `refinement/refined_translation.wiki`.
17. Use `$wikipedia-refine` for post-translation improvements that stay within translation-article scope.

## What Good Agent Behavior Looks Like

- The agent does the extraction, normalization, and first-pass research itself.
- The agent records why a link is direct, redirect-based, provisional, or blocked.
- The agent escalates only ambiguous or high-risk choices.
- The agent treats `glossary/glossary_review.md` as a compact decision packet about link targets, not about final prose wording.
- The agent parallelizes only independent side work, never prerequisite-producing steps.
- The agent uses the project skills for phase-specific judgment instead of improvising a new workflow every run.
- The agent does not treat automatic editor-opening as a reliable part of the workflow.
- The agent keeps each workflow phase scriptable and state-driven so a future GUI can trigger it safely.
- The agent writes refinement quality proposals because it actually reviewed the article; scripts may format and anchor those proposals, but should not masquerade narrow heuristics as a complete review.
- When a refinement proposal touches a proper noun, the agent must explicitly consider whether the improved wording should be linked and record that judgment in refinement notes.
- The agent keeps `translation/*` source-faithful and does not silently upgrade generic referents, event names, or discourse relations there.
- If a better but less literal formulation is desirable, the agent leaves it for `refinement/*` and records it as a proposal instead of smuggling it into `translation.wiki`.

## What Bad Agent Behavior Looks Like

- "Please fill the glossary manually."
- "I found some unresolved links; review the CSV."
- "I translated first and will fix links later."
- "I guessed the missing Japanese names without evidence notes."

## Source Access Policy

Use the project scripts for article acquisition and metadata freezing.
If a future environment blocks direct Wikipedia browsing, keep the source-access abstraction in `scripts/Get-WikipediaPage.ps1` and do not scatter ad hoc fetch logic across the workflow.

## Parallelism Boundaries

Parallel work is allowed only after the dependency-producing step has completed.

Examples of allowed parallelism:

- researching several unresolved glossary rows in parallel
- reading transcription rules and translation pattern files in parallel
- running non-mutating QA checks in parallel after `edit.wiki` exists

Examples of forbidden parallelism:

- starting glossary extraction before article initialization finishes
- starting translation preparation before glossary approval is recorded
- editing the same article artifact from multiple concurrent flows
