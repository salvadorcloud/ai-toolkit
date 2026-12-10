# sc-domain-accuracy

Domain fact-checker — are the technical, factual, statistical, and domain claims correct and current.

## When to use

When the content makes any technical, factual, statistical, or domain (cybersecurity, cloud, regulatory) claim (default ON unless the piece is pure opinion or narrative). Verifies against the fact source and recorded evidence; has web tools to verify public claims live.

## Tools

Read, Glob, Grep, WebFetch, WebSearch

## Model

sonnet

## Reads

The content (or a path), the **SURFACE**, and manifest context: voice profile, scaffold, persona, and **fact_source**. Also cross-checks `~/.claude/config/facts/claims-evidence.yaml`.

## Returns

Prose findings in the sc-review-loop format, naming the source checked for each web-verified claim, ending in a `VERDICT:` line. Read-only content-review lens — critiques, never edits.

## Invoked by

`sc-content-review` (and, via the lens map, the book pipelines).

## Key rules / guardrails

- A claim contradicting recorded evidence is a blocker; a load-bearing claim with no evidence entry is at least a major.
- Currency — stale standards/threat figures are majors; time-sensitive claims need "as of <date>".
- Domain specifics must be exactly right (control names, framework clauses, version numbers, CVSS, crypto, cloud behaviour).
- Surface raises the bar; never web-verify Giovanni's private track record (that lives in the fact_source). NDA is sc-nda-check's lane.

Source: ../../agents/sc-domain-accuracy.md
