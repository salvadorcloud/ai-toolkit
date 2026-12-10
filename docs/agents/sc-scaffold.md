# sc-scaffold

Structure-conformance reviewer — are the required scaffold sections present, ordered, filled, unique.

## When to use

When the content type declares a scaffold. Checks the piece against its required scaffold: all declared sections present, correctly ordered, non-empty, and not duplicated.

## Tools

Read, Glob, Grep

## Model

sonnet

## Reads

The content (or a path), the **SURFACE**, and manifest context: voice profile, **scaffold** (the ordered list of required sections for this content type), persona, fact_source. Passes if no scaffold is declared.

## Returns

Prose findings in the sc-review-loop format, ending in a `VERDICT:` line. Read-only content-review lens — critiques, never edits.

## Invoked by

`sc-content-review`.

## Key rules / guardrails

- Presence — a missing required section is a major.
- Order — wrong order is minor-to-major by impact (a CTA before the argument is a major).
- Non-empty / no duplication — an empty load-bearing section or a duplicated required section is a major.
- Judges structure only, not whether a section's content is good, true, or on-voice (other lenses own those).

Source: ../../agents/sc-scaffold.md
