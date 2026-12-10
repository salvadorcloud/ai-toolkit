# sc-efficiency-review

Analyse how an agent run actually spent its effort and draft proposals to make the next run leaner — fewer tokens, rounds, and rework — without ever trading away a quality invariant.

## When to use / trigger

"run the efficiency optimizer", "efficiency review", "where did we waste tokens / rounds", "why was that run so expensive", "make the next run leaner", "optimise this run", "review-loop is burning rounds", or after a long/expensive build. Modes: `observe` (default) and `watch`.

## Reads

- `.claude/efficiency-optimizer.yaml` manifest (`invariants_doc`, `output_path`, `work_unit`, review-loop cap + reviewer types, optional structure doc/context).
- The run material (per-call trace, per-agent totals, transcripts, retried calls).

## Writes

- Append-only proposals to the manifest's `output_path` tracker (default `.claude/efficiency/proposals.md`), inside the repo only. Edits nothing else.

## Calls / called by

- Delegates the analysis to the **sc-efficiency-optimizer** agent (proposal-only).
- Invoked as a non-blocking observer by **sc-book-build** during builds.

## Key rules / guardrails

- Proposal-only; never edits content, contracts, skills, or agents.
- Efficiency never buys itself with quality: any proposal weakening a reviewer, grounding step, guardrail, or review-loop exit condition is out of scope.
- Non-blocking in `watch` mode; never gates the run.
- Don't invent metrics; single-repo, single append-only tracker.

## Invocation

`/sc-efficiency-review`

Source: ../../skills/sc-efficiency-review/SKILL.md
