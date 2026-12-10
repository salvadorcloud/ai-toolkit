# sc-book-new

Scaffold a new structured multi-unit project — intake interview, project folder, skeleton (structure + unit descriptions + guardrails), and initial content map + dependency map.

## When to use / trigger

"start a new book", "book-new", "scaffold a new book/project/doc-set/course", "set up a new structured project", "create the skeleton and content map", or to begin a structured authoring project before any content is written.

## Reads

- `.claude/book-new.yaml` manifest (folder layout, templates, schema defaults, navigation baseline).
- The intake brief, plus the manifest's audience doc, style guide, and consistency policy.

## Writes

- The project folder and subfolders, the filled descriptor, the skeleton, the content map, the dependency map, a plan-consistency report, and (optionally) a seeded tracks file (commented draft only).

## Calls / called by

- Drives the **sc-book-architect** agent (skeleton) then the **sc-content-mapper** agent (maps).
- Runs an **sc-consistency** pass for Checkpoint A.
- Hands off to **sc-book-build** once the plan passes.

## Key rules / guardrails

- Do NOT write unit content here — only structure, descriptions, guardrails, and the maps.
- Never weaken the plan gate; single ownership of every claim is non-negotiable.
- Navigation tracks are seeded as a commented draft, never activated here.
- Don't commit on the user's behalf (PR-only).

## Invocation

`/sc-book-new`

Source: ../../skills/sc-book-new/SKILL.md
