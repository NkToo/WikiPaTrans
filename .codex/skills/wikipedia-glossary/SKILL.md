---
name: wikipedia-glossary
description: Resolve glossary link targets for the WikiPaTrans project. Use when Codex is working with `glossary_inventory.csv`, `glossary.md`, or `glossary_review.md`, when it must map English wiki links to Japanese article titles, decide whether a row is direct, redirect-based, provisional, or blocked, and prepare a compact human review packet before drafting starts.
---

# Wikipedia Glossary

Resolve rows in `glossary_inventory.csv` without drifting into prose drafting.
Treat glossary work as pre-draft target-title resolution only.

## Use This Skill

Apply this skill when the active work is any of:

- filling or correcting `glossary_inventory.csv`
- generating or reviewing `glossary.md`
- generating or reviewing `glossary_review.md`
- deciding whether a row should stay `ready`, `needs_human_review`, or `blocked`

Do not use this skill to decide visible labels inside article sentences unless title disambiguation itself is the problem.

## Working Rules

1. Read [references/glossary-contract.md](references/glossary-contract.md) before editing glossary files.
2. Prefer the project scripts:
   `scripts/Build-GlossaryInventory.ps1`
   `scripts/Generate-GlossaryFiles.ps1`
   `scripts/Test-GlossaryCoverage.ps1`
3. Fill every row. Never leave a source link undocumented.
4. Keep `Evidence` and `Notes` in `glossary_inventory.csv`, but keep human-facing review output compact.
5. Escalate only rows that are risky enough to block confident drafting.
6. When there is no Japanese article, use deterministic project naming rules for stable military-event titles before inventing an ad hoc wording.

## Output Standard

- `glossary.md` is the complete target-title list.
- `glossary_review.md` is the short human decision packet.
- Human review should focus on uncertain targets, redirects with real ambiguity, and provisional titles.

## References

- [references/glossary-contract.md](references/glossary-contract.md): column meaning, escalation threshold, and review packet policy
