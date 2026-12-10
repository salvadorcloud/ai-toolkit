# sc-consistency

Coherence reviewer — judges internal and cross-document consistency.

## When to use

Always runs as a light check. Judges terminology consistency, self-contradiction, redundancy, cross-references that resolve, and — when a `consistency_with` sibling document is named — whether facts, titles, dates, and claims AGREE across the two.

## Tools

Read, Glob, Grep

## Model

sonnet

## Reads

The content (or a path), the **SURFACE**, and manifest context: voice profile, scaffold, persona, fact_source, and optionally a **`consistency_with`** sibling document (e.g. the ATS CV paired with the Executive CV).

## Returns

Prose findings in the sc-review-loop format (for cross-document findings, quoting both conflicting passages), ending in a `VERDICT:` line. Read-only content-review lens — critiques, never edits.

## Invoked by

`sc-content-review`, `sc-book-new`, `sc-book-build`, `sc-chapter-write`.

## Key rules / guardrails

- Internal: same thing named the same way; no self-contradiction; no redundancy; cross-references must resolve.
- Cross-document: a job title, date, metric, or claim that disagrees across siblings is at least a major — quote both versions.
- Allowed sibling differences are detail and framing, not the underlying facts.
- Judges coherence, not correctness (domain-accuracy) or voice (editor).

Source: ../../agents/sc-consistency.md
