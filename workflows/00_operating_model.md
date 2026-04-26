# Operating Model

This project assumes a strong agent and a selective human reviewer.

## Division of Labor

The agent is responsible for:

- article setup
- source freezing
- glossary extraction
- first-pass concept matching
- structured logging of decisions
- draft translation
- mechanical QA

The human is responsible for:

- adjudicating unresolved or risky naming choices
- editing prose quality in `edit.wiki`
- making final editorial judgment

## Why This Split Exists

The original workflow had to defend against agents skipping careful glossary work.
This rebuild addresses that by making incompleteness visible:

- every source link becomes a row in `glossary_inventory.csv`
- every row must have a state
- unresolved rows are surfaced in `glossary_review.md`
- translation readiness is validated by script

## States

The workflow uses these row-level states:

- `ready`: safe to use in translation
- `needs_human_review`: the agent has done the work but wants a judgment call
- `blocked`: not ready, cannot be translated safely yet

An article is glossary-ready only when no rows remain in `needs_human_review` or `blocked`.
That still does not authorize translation by itself.
Translation starts only after the human approves the glossary review packet.
