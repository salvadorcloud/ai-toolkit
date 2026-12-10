# sc-chapter-writer

Generic write-to-contract worker — writes one unit of a structured project to its contract.

## When to use

For the per-unit fan-out during a build, and for on-demand single-unit writing. Writes or rewrites a single unit (chapter/section/part) exactly to its content-map contract and per-unit guardrails, for the audience the manifest names.

## Tools

Read, Write, Edit, Glob, Grep

## Model

inherit

## Reads

A **contract slice** (a verbatim mechanical extract, never the whole map): the unit contract, skeleton entry, the claims-registry and glossary rows it owns/uses, any shared-source-fact and shared-snippet cards, and the audience/voice/style context plus the path/template. Read-only of the maps; stays inside its slice.

## Returns

Writes only its own unit file. Producer agent — emits the unit and `> FLAG:` notes for anything ambiguous or missing from the slice; it does not end with a review verdict.

## Invoked by

`sc-book-build` (per-unit fan-out), `sc-chapter-write` (single unit).

## Key rules / guardrails

- Deliver the contract's SHAPE, not just content — render named tabular deliverables as actual Markdown tables.
- Flag-don't-pad — stay lean and FLAG rather than pad to reach a target band; treat scope-capped targets as a ceiling.
- One owner per claim; use glossary terms verbatim; never coin a term silently.
- Ground every claim with a citation placeholder + `[NEEDS-SOURCE]`; never invent figures, dates, CVEs, or clause numbers.

Source: ../../agents/sc-chapter-writer.md
