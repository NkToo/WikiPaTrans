# Glossary Contract

## Scope

Use glossary work to decide link targets before prose drafting.
Do not use glossary work to optimize sentence wording or visible labels inside prose.
The article's own title and main-subject name are part of glossary scope even if they are not present as `[[...]]` links in the source body.

## Row Standard

Each row in `glossary_inventory.csv` must end in one of these states:

- `ready`: target decision is good enough for drafting
- `needs_human_review`: first pass is done, but a human should confirm the target
- `blocked`: safe drafting should stop until the row is resolved

Always fill:

- `JaTitle`
- `JaMarkup`
- `Status`
- `Evidence`

For `ready` and `needs_human_review` rows that do not come from a direct Japanese langlink, `JaTitle` must still be a reviewable Japanese proposal.
Leaving the source title in Latin script and asking the human to infer the Japanese target is not enough.

Use `Issue` only for the specific doubt that should reach the human.

## Deterministic Naming Rules

When no Japanese article exists and the title falls into a stable, formulaic pattern, prefer the project naming rule over an arbitrary literal coinage.

- `Siege of X` -> `X包囲戦`
- `Battle of X` -> `Xの戦い`

If a real Japanese article exists, its actual title wins.
If no Japanese article exists, these deterministic patterns may be marked `ready` with evidence explaining the rule that was applied.

## Escalate To Human

Escalate when any of these are true:

- multiple Japanese targets are plausible
- the English page redirects in a way that changes interpretation
- the proposed Japanese title is clearly provisional and central to the article
- a wrong choice would distort historical identity, office, battle, or place

Do not escalate just because the article uses a different display label.

## Human Packet

`glossary_review.md` should stay short.
Include only rows that are unresolved, risky, redirect-sensitive, or provisional enough to matter.

Preferred reading model:

- `glossary_review.md`: decision packet
- `glossary.md`: full list
- `glossary_inventory.csv`: audit trail
