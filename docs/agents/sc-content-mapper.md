# sc-content-mapper

Generic map owner — builds and maintains a project's content-map and dependency-map.

## When to use

To initialise the maps after a skeleton exists, and to reconcile them during/after a build. Owns the glossary, the single-ownership claims registry, per-unit contracts, the forward dependency graph, the reverse-dependency (blast-radius) index, and the external-reference register. Also detects contradiction, scope overlap, terminology drift, and coverage gaps across units.

## Tools

Read, Write, Edit, Glob, Grep

## Model

inherit

## Reads

The resolved paths the orchestrating skill hands over: `content_map_path`, `dependency_map_path`, `skeleton_path`, `project_descriptor`, templates, the `consistency_policy` doc, the id schema, and the generation/validation commands.

## Returns

Writes/updates the content map and dependency map. Producer agent — primary owner of Checkpoint A (plan-stage consistency); maintains the registry/glossary/cross-reference index that Checkpoint B verifies against.

## Invoked by

`sc-book-new`, `sc-book-build`, `sc-chapter-write`.

## Key rules / guardrails

- Single ownership of every claim; reference-never-duplicate; terminology discipline.
- Schema discipline is validator-enforced — claim ids match `claim_id_regex`, machine-parsed columns hold only bare ids.
- Regenerate machine-derivable sections with the manifest's `gen_cmd`; hand-author the judgement-bearing sections.
- Fix the map first (ownership, scope, canonical wording), then let the prose follow.

Source: ../../agents/sc-content-mapper.md
