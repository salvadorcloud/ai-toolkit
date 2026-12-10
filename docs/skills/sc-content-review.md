# sc-content-review

Review any content (CV, article, case study, pitch, web page, document) multi-lens, severity-ranked, looped and gated — the project-agnostic generalisation of book-builder's chapter review.

## When to use / trigger

"review this", "review the CV / this article / this page", "content review", "review like the book", "run the review", "is this good to ship". Two modes: `audit` (default, report only) and `build` (revise-and-loop).

## Reads

- `.claude/content-review.yaml` manifest (content types with their match glob, surface, voice, persona, scaffold, lenses, machine checks, consistency-with, fact source, length band).
- The target file(s) and the manifest context each lens needs.

## Writes

- Nothing in `audit` mode (reports findings); revises the draft in `build` mode. The editor lens applies minors.

## Calls / called by

- Runs the **sc-review-loop** engine, fanning out lens sub-agents (**sc-domain-accuracy**, **sc-citation**, **sc-ip**, **sc-audience-reader**, **sc-editor**, **sc-consistency**, **sc-scaffold**, **sc-titles**, **sc-ats-safety**, **sc-technical**, **sc-regulatory**, **sc-security-posture**, **sc-brand-design**).
- Delegates the `nda` lens to **sc-nda-check** and `plain-language` to **sc-plain-language**.
- Called by **sc-cv-build** for substantive changes.

## Key rules / guardrails

- Never weaken a gate to pass; a lens or machine check that could not run is a fail.
- Warn on an applicable-but-unselected lens (silently ungated content).
- Machine checks run first as fast deterministic gates; cap 3 rounds then escalate.
- `nda` is non-negotiable on any content naming a client/engagement.

## Invocation

`/sc-content-review`

Source: ../../skills/sc-content-review/SKILL.md
