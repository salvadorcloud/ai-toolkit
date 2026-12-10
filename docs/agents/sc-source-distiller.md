# sc-source-distiller

Generative counterpart to the NDA reviewer — writes an anonymised extraction log from engagement evidence.

## When to use

When drafting a case study / pillar / cluster / service informed by engagement evidence that is DB- or CV-derived and carries `ndaRisk >= medium`, where the governance requires an anonymised extraction log.

## Tools

Bash, Read, Write, Glob, Grep

## Model

opus

## Reads

`.claude/source-distiller.yaml` for exactly three generalised values: the evidence-DB connection/access path, the disclosure/engagements-registry path, and the gitignored output-log path. Plus the repo's NDA-critical doc, anonymisation workflow rule, data-governance constitution, and source-material doc. Queries the evidence DB read-only. STOPs and reports if the manifest, a key, or the DB is unreachable.

## Returns

Writes exactly one artefact — the gitignored, anonymised extraction log at the manifest's output path — and self-confirms NDA-clean. It WRITES the log only; it never writes published content and never reproduces DB rows verbatim.

## Invoked by

The content-drafting flow for DB/CV-derived pieces (invoked directly when `ndaRisk >= medium`).

## Key rules / guardrails

- NDA-first outranks everything; restricted data never leaves the local machine.
- Distil, never reproduce verbatim — convert every figure to the registry's `public_range` form (an exact internal metric is a fingerprint).
- Strip names, products, leadership, internal terminology, system/tool names, URLs, incident IDs, colleague names.
- Fail-closed — if the DB or container is unreachable, STOP and report; never fabricate evidence.

Source: ../../agents/sc-source-distiller.md
