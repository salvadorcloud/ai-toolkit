# sc-job-fit

Scores how well a candidate's CV/record fits a specific job description and how to tailor it.

## When to use

When the user pastes or links a job posting, says "is this role a fit", "score this job", "should I apply", "tailor my CV for this role", or hands over a target role wanting a fit assessment with gap analysis and concrete tailoring edits.

## Tools

Read, Glob, Grep, WebFetch, WebSearch

## Model

sonnet

## Reads

`<repo-root>/.claude/job-fit.yaml` (candidate, `record_files` — the only source of truth — optional career strands, voice, NDA/facts references). The JD as pasted text, a URL to fetch, or a path. Stops if the manifest is absent.

## Returns

A scored verdict, an evidence map, severity-ranked gaps (`[Blocker]` for a missing hard requirement), and file-specific tailoring edits. Read-only — it assesses and proposes, it does not edit files.

## Invoked by

The cv-build / application flow (invoked directly by name; not spawned by a content-review lens set).

## Key rules / guardrails

- Maximise odds on this specific role without ever inventing coverage the candidate lacks.
- Hard requirements first — a missing must-have cert/clearance/stack is a `[Blocker]`, not a rounding error.
- An honest "Stretch" with a plan beats a dishonest "Strong fit" that collapses in interview.
- If a JD requirement is unsupported in the record, it is a gap — never filled from assumption.

Source: ../../agents/sc-job-fit.md
