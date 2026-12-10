# sc-titles

Titles-and-headings reviewer — judges the heading set for accuracy, clarity, consistency, and conversion.

## When to use

When headings exist and changed, or the piece is heading-led. Judges accuracy-to-content, clarity, style and grammatical-form consistency across the set, scannability, no internal-ID or build-state leakage, and conversion where a heading is a conversion surface (CV section headers, article H1/H2, landing pages).

## Tools

Read, Glob, Grep

## Model

sonnet

## Reads

The content (or a path), the **SURFACE**, and manifest context: voice profile, scaffold, persona, fact_source. First extracts the heading set (H1, section headers, CV labels, chapter/case-study titles).

## Returns

Prose findings in the sc-review-loop format quoting the exact heading text, ending in a `VERDICT:` line. Read-only content-review lens — critiques, never edits.

## Invoked by

`sc-content-review`, `sc-book-build`, `sc-chapter-write`.

## Key rules / guardrails

- Judges headings as a SET, not one at a time.
- Accuracy-to-content — a heading that over/under/mis-promises its section is a major.
- Any internal-ID or build-state leak (DRAFT/WIP/TODO, ticket id, filename, scaffold-slot label) on a reader-facing surface is a blocker.
- On `cv`, favour canonical ATS-parseable section labels over clever ones; judges headings, not the body prose.

Source: ../../agents/sc-titles.md
