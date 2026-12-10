# sc-ats-safety

ATS-parser safety reviewer for CV content destined for an applicant tracking system.

## When to use

When the content on the `cv` surface is the ATS-targeted version and you need to catch constructs that break or degrade automated resume parsing (Workday, Taleo, Greenhouse, iCIMS, Lever, older Oracle/SAP stacks).

## Tools

Read, Glob, Grep

## Model

sonnet

## Reads

The content (or a path), the surface (runs only on `cv` ATS content), and manifest context (scaffold, fact_source). Reviews the ATS source as written.

## Returns

Prose findings in the sc-review-loop format (severity; verbatim quote; why it costs parse quality; concrete fix), ending in a machine-parseable `VERDICT:` line. Read-only — flags and proposes fixes, never edits.

## Invoked by

`sc-content-review` (as the ATS lens, selected for `cv` ATS content).

## Key rules / guardrails

- Judges ATS parse-safety only — not voice, accuracy, or NDA (other lenses own those).
- Double-quoted text and prose-clause parentheses are flagged; acronym-definition parentheses (e.g. `CISO`, `FAIR`) are a deliberate ATS-positive and kept.
- Title-line fields must stay clean (no parentheses/quotes/slashes); a parenthetical in a title is at least a major.
- Every finding pins a verbatim quote and gives the exact replacement wording.

Source: ../../agents/sc-ats-safety.md
