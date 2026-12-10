# sc-plan-reviewer

Per-lens plan reviewer — judges exactly ONE lens of a plan/proposal document before adoption, verifying the plan's claims against the real repository (CONFIRMED/WRONG with `path:line`) instead of trusting its prose.

## When to use

When the **sc-plan-review** skill fans lenses out — one agent invocation per selected lens (cascade/accuracy, process/locked-decisions, nda/source-discipline, completeness, sequencing/execution-risk, conditional domain lenses). Not for finished content and not for a PR diff.

## Tools

Read, Glob, Grep

## Model

sonnet

## Reads

The lens id, plan path, and that lens's `role` + `grounds_in` from the repo's `.claude/plan-review.yaml` (passed in by the skill), plus the manifest's constitution and rule-library paths — then every repo file the plan's claims name.

## Returns

Prose findings for its lens only (each with `path:line` evidence and CONFIRMED/WRONG where a claim was verified, plus the exact plan amendment), a "Claims checked" list, ending in one `VERDICT: PASS` or `VERDICT: CHANGES REQUIRED` line. Read-only — it never edits the plan or any file.

## Invoked by

`sc-plan-review` (one invocation per lens, in parallel).

## Key rules / guardrails

- Verify, do not trust: open the files/scripts/schemas/enums/routes/CI gates the plan names; re-run the plan's own greps. A WRONG repo claim is a blocker; a missed dependency is a major.
- The constitution and NDA/source-discipline rules outrank the plan.
- A finding without file evidence is an opinion — downgrade or drop it.
- Stay in lens; out-of-lens observations get one unscored note.

Source: ../../agents/sc-plan-reviewer.md
