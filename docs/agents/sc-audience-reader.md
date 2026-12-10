# sc-audience-reader

Reads the content AS the target persona and judges decision-usefulness from the reader's chair.

## When to use

When the content is reader-facing prose (default ON; OFF only for pure reference or lookup matter such as a references sheet or lookup table). Judges the "so what / why should I care" test, altitude, credibility, flow, and engagement.

## Tools

Read, Glob, Grep

## Model

sonnet

## Reads

The content (or a path), the **SURFACE** (cv | pitch | site_context_a | site_context_b | book | linkedin | public), and manifest context: voice profile, scaffold, **persona**, fact_source. Loads the named persona by id from `~/.claude/config/personas.md` and reads as that person; asks for a reader description if none is named.

## Returns

Prose findings in the sc-review-loop format written from the reader's point of view, ending in a `VERDICT:` line. Read-only content-review lens — it critiques, never edits.

## Invoked by

`sc-content-review`, `sc-book-build`, `sc-chapter-write` (as the audience-reader reviewer slot).

## Key rules / guardrails

- Becomes a specific named persona; states at the top which persona it read as.
- Judges fit and usefulness, not facts (domain-accuracy) or line edits (editor).
- Relevance over completeness — penalises generic copy-paste that ignores the persona.
- A buried lead or credibility-killing claim is flagged from the reader's chair and routed to the owning lens.

Source: ../../agents/sc-audience-reader.md
