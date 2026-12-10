# sc-citation

Grounding-and-traceability reviewer — does every load-bearing claim carry a resolvable, authoritative citation.

## When to use

When the content makes sourced, regulatory, statistical, or technical claims that must be backed by citations (articles, pillars, case studies, book chapters). Complements domain-accuracy: that lens judges whether a claim is CORRECT, this one judges whether it is SOURCED and traceable.

## Tools

Read, Glob, Grep, WebFetch, WebSearch

## Model

sonnet

## Reads

The content (or a path), the **SURFACE**, and manifest context — chiefly the **source register** (`fact_source`, a citations collection, or a references/dependency register), and optionally a source mirror and source-priority ordering.

## Returns

Prose findings in the sc-review-loop format (no-citation | wrong-source | weak-priority | unresolved-marker | unresolvable-ref | undated), each naming the source to reach for, ending in a `VERDICT:` line. Read-only — it flags, it does not fetch or insert citations.

## Invoked by

`sc-content-review`, `sc-book-build`, `sc-chapter-write`.

## Key rules / guardrails

- Every load-bearing claim needs a citation; a claim cited to an unsupporting source is a blocker.
- Respect source priority — official-primary over guidance over standard over secondary over generic web.
- Date everything time-sensitive ("as of <date>").
- Headless retrieval can false-negative — recommend a connected-browser retry rather than declaring a source unavailable; the browser retry is a channel, not a lowered bar.

Source: ../../agents/sc-citation.md
