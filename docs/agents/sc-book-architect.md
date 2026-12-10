# sc-book-architect

Generic project-agnostic structure designer — turns an intake brief into a buildable skeleton.

## When to use

When scaffolding a new structured multi-unit project (a book, doc set, course) or restructuring an existing one. Designs the unit hierarchy, per-unit descriptions and guardrails, dependencies, claim-ownership hooks, and the navigation layer. Designs structure; does not write content.

## Tools

Read, Write, Edit, Glob, Grep, WebSearch, WebFetch

## Model

inherit

## Reads

The resolved paths the orchestrating skill hands over from `book-new.yaml`: the audience/style context, the `navigation_baseline`, the `skeleton_template`, the intake brief, and the `project_descriptor`.

## Returns

Writes the skeleton file at the manifest's `skeleton_path` (conforming to the template), then returns a concise summary (unit list, total units, scope boundaries, open structural questions). Producer agent — it writes structure files, not a review verdict.

## Invoked by

`sc-book-new`.

## Key rules / guardrails

- Single ownership — each major topic/claim has exactly one home unit; split via scope-in/scope-out and `must_avoid`.
- No gaps, no overlap — walk the arc end-to-end against the descriptor's scope.
- Audience-true and right-sized (realistic `target_words` per unit).
- Produces navigation deliverables (How-to-read unit, appendix plan, track set) only when a navigation baseline is declared.

Source: ../../agents/sc-book-architect.md
