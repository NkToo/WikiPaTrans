# Draft Contract

## Preconditions

Draft only after:

- `glossary_ready` is true
- `glossary_review_completed` is true
- `scripts/Prepare-TranslationWorkspace.ps1` has created the draft files

## Drafting Policy

Use glossary targets as the link backbone.
Make prose decisions here:

- visible labels
- sentence order
- Japanese phrasing
- whether a link should stay visible in context

The article title and main-subject name must already be resolved through glossary.
Do not leave the source-language title in lead prose just because it was not extracted as a normal wiki link.

If drafting reveals a real target-title problem, surface it explicitly instead of silently changing glossary decisions.
If drafting suggests a better but more interpretive rewrite, keep `translation/*` faithful to the source wording and surface the improvement separately for refinement.

Apply these house rules by default:

- remove `{{Use dmy dates|...}}` from Japanese drafts
- translate standard English section headings such as `References`, `Notes`, `Bibliography`, `See also`, and `External links` into Japanese
- write headings with one ASCII space between the `=` markers and the heading text, e.g. `== 参考文献 ==`
- do not leave alphabetic text with surrounding spaces inside Japanese body prose
- use one ASCII space after list markers such as `*`, `**`, `#`, and `;`
- place footnote refs before Japanese punctuation by default
- only keep refs after punctuation when the source applies to a whole quotation
- do not resolve generic source referents like `the king` into proper names unless the source itself does so
- do not promote a place mention into a named event unless the source itself names that event
- do not add discourse markers or causal/contrast wording that is not already warranted by the source

## Reviewability

Preserve the line-aware workflow.
The human should be able to compare files in VS Code with:

- `original_lined.wiki` vs `edit.wiki`
- `draft.wiki` vs `edit.wiki`

Do not collapse the process into a hidden one-shot translation.
After review, the human approval must be recorded before `translation.wiki` is finalized.

## Failure Modes To Avoid

- moving back into glossary work without saying so
- changing established link targets casually
- producing Japanese prose that is hard to diff against source structure
- inserting unresolved placeholders without calling them out
- letting `translation.wiki` drift from faithful translation into refinement-level editorial improvement
