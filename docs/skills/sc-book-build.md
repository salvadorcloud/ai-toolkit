# sc-book-build

Master orchestrator that builds a structured multi-unit project (book, doc set, course) end to end, the project-agnostic way.

## When to use / trigger

"build the book", "build the project", "sc-book-build", "regenerate the chapters", "run the build", "build chapters N to M", or whenever a whole structured project (or a unit range) should be generated/regenerated with single-ownership and contract discipline enforced.

## Reads

- `.claude/book-build.yaml` manifest (unit paths, vocabulary, reviewer-lens set, scripts, preflights).
- The project skeleton, content map, dependency map, consistency policy, change-impact and shared writing guides the manifest points at.
- `~/.claude/config/projects.json` for `${...}` path resolution.

## Writes

- The unit content files (via the per-unit pipeline), updated claims registry / consistency ledger, dependency map, per-unit `reviews.*` and `open_flags` front matter, and (if declared) the tracks file.

## Calls / called by

- Drives **sc-chapter-write** per unit; spawns the agent team: **sc-chapter-writer**, **sc-citation**, **sc-content-mapper**, **sc-consistency**, **sc-editor**, and the lens agents (**sc-technical**, **sc-ip**, **sc-audience-reader**, **sc-titles**).
- Runs **sc-nda-check** as the NDA gate; defers per-unit looping to **sc-review-loop**; hands run material to **sc-efficiency-optimizer** (advisory).
- Precondition: **sc-book-new** must have produced the plan first.

## Key rules / guardrails

- Never build past a broken plan: Checkpoint A consistency gate must hold (disjoint scopes, single claim ownership, acyclic deps).
- Never weaken a gate to pass; a gate that could not run is a fail. NDA gate non-negotiable on any unit naming an engagement.
- sc-efficiency-review observes only, never blocks or applies.
- Never commit on the user's behalf (PR-only).

## Invocation

`/sc-book-build`

Source: ../../skills/sc-book-build/SKILL.md
