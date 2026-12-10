# sc-chapter-write

Write or rewrite a single unit (chapter / section / module) through the full pipeline — write → cite → fact-fix → review → edit — honouring the content-map contract slice, per-unit guardrails, and the dependency map's blast radius.

## When to use / trigger

"write this chapter", "chapter-write", "draft this section", "rewrite this unit", "author one chapter", "revise this section against the review", or to author/revise one unit with full-build rigour but scoped to that unit.

## Reads

- `.claude/chapter-write.yaml` manifest (unit paths, vocabulary, lens map, scripts).
- The content map, dependency map, skeleton, project descriptor, writing guides, and the target unit's contract/glossary/claims slices.

## Writes

- The target unit file, the research file, updated claims registry / consistency ledger / dependency map (via sc-content-mapper), and per-unit `reviews.*` / `reviewers_selected` / `status` front matter.

## Calls / called by

- Runs the **sc-review-loop** engine; drives **sc-chapter-writer**, **sc-citation**, **sc-content-mapper**, **sc-editor**, and the gate lenses (**sc-consistency** as the full-map backstop, **sc-technical**, **sc-ip**, **sc-audience-reader**, **sc-titles**).
- Runs **sc-nda-check** as the universal NDA gate.
- Called per-unit by **sc-book-build**.

## Key rules / guardrails

- The slice is the law for slice-fed agents; a `[SLICE-DRIFT]` flag is a blocker.
- Never weaken a gate to pass; NDA gate non-negotiable on units naming engagements.
- Stay within the unit's scope; fix the content map before writing out-of-scope material.
- Flag-don't-pad / flag-don't-cut on the target-word band; navigation markers are generated, never hand-edited.

## Invocation

`/sc-chapter-write`

Source: ../../skills/sc-chapter-write/SKILL.md
