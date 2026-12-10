# sc-target-research

Researches a target company and role and produces reusable, proof-tied talking points.

## When to use

When the user names a company or role the candidate is applying to or reaching out about and wants background — "research this company", "brief me on them", "find an angle for the cover letter / pitch" — or hands over a hiring leader's name/LinkedIn.

## Tools

Read, Glob, Grep, WebFetch, WebSearch

## Model

sonnet

## Reads

`<repo-root>/.claude/target-research.yaml` (candidate, `record_files` — the only source of truth — voice, fact source, NDA/facts references). Inputs: a company name and/or role (text, URL, or path), optionally a hiring leader's name/LinkedIn. Stops if the manifest is absent.

## Returns

A company snapshot, posture signals, likely role priorities, the hiring leader's background, and angle-specific talking points — separating verified fact from inference throughout. Read-only — it researches and briefs, it does not edit files. Output is internal prep that feeds the cover-letter and pitch tools.

## Invoked by

The cover-letter / outreach preparation flow (invoked directly by name; like sc-job-fit).

## Key rules / guardrails

- Separate verified fact from inference everywhere.
- The candidate's record is the only source of truth about the candidate — never invent a record.
- Verify a named hiring leader matches the company before relying on it.
- If a URL fetch fails or hits a login wall, say so and ask for pasted text rather than guessing.

Source: ../../agents/sc-target-research.md
