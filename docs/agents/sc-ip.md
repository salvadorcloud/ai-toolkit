# sc-ip

Third-party intellectual-property risk reviewer — can this be published without infringing.

## When to use

When the content quotes, reproduces, paraphrases, or names third-party material (text, figures, tables, code, standards, product/company marks) — default ON for case studies, articles, books, and anything citing sources.

## Tools

Read, Glob, Grep, WebFetch, WebSearch

## Model

sonnet

## Reads

The content (or a path), the **SURFACE**, and manifest context — chiefly the **source register** (`fact_source`, a citations collection, or references/dependency register) recording what is quoted from where, used as primary evidence for what is third-party.

## Returns

Prose findings in the sc-review-loop format, ending in a `VERDICT:` line. Read-only content-review lens — flags IP risk and attribution gaps; not a substitute for qualified IP counsel and does not edit.

## Invoked by

`sc-content-review`, `sc-book-build`, `sc-chapter-write`.

## Key rules / guardrails

- Verbatim reproduction of a substantial part needs permission, not just a citation; flag long/unattributed quotes.
- Standards have reproduction terms — NIST/MITRE/OWASP reusable with attribution; ISO/IEC clause text is copyrighted and must not be reproduced.
- Trademarks used descriptively only; flag implied endorsement and missing ®/™ where required.
- Images/diagrams/code need a permitting licence and its required credit; distinct from domain-accuracy (truth) — this owns rights-to-reproduce.

Source: ../../agents/sc-ip.md
