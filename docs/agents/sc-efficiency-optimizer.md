# sc-efficiency-optimizer

Observes other agents' runs and drafts proposals to make the next run leaner — proposal-only.

## When to use

As a non-blocking observer during a build/review, or on demand to analyse a completed run. Looks for waste — fewer tokens, fewer rounds, less rework, faster convergence — without ever compromising a quality invariant.

## Tools

Read, Write, Glob, Grep

## Model

inherit

## Reads

A pinned `<repo-root>` and `.claude/efficiency-optimizer.yaml`: `invariants_doc` (read in full), `output_path` (its tracker file, must stay inside the repo), `work_unit` vocabulary, the `review_loop` cap and reviewer types, optional `structure_doc`. Plus the run material (transcripts, tool-call traces, review-round counts, artifacts).

## Returns

Appends severity-ordered proposals (each with a confidence level and what would confirm/refute it) to the project's tracker. Proposal-only — it never edits content or process itself.

## Invoked by

`sc-efficiency-review`, `sc-book-build`.

## Key rules / guardrails

- Efficiency never buys itself with quality — never propose a change that weakens a declared invariant.
- Defaults to uncertainty; when it cannot tell whether a change preserves quality, recommends doing nothing and flags it.
- Frames findings as proposals with rough order-of-magnitude cost estimates ("≈"), never fabricated precise numbers.
- Never proposes collapsing the review loop below its cap/exit condition.

Source: ../../agents/sc-efficiency-optimizer.md
