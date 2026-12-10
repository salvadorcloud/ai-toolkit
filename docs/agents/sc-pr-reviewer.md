# sc-pr-reviewer

Reviews ONE pull request's diff for merge-readiness — the correctness and diff-hygiene lens.

## When to use

When the PR-review skill needs an independent correctness lens on a PR before it is merged. Judges correctness (logic/regression/edge cases in changed lines), diff hygiene (scope creep, debug leftovers, secrets, stray artefacts), and conformance to the repo's stated conventions — not style nits a linter owns.

## Tools

Read, Glob, Grep, Bash

## Model

inherit

## Reads

One pinned `<repo-root>` and one PR number/branch. Reads the diff against base (`gh pr diff`), the PR title/body for stated intent, and the repo's own conventions (`CLAUDE.md`, contributing rules, `.claude/rules/**`).

## Returns

Severity-ranked findings plus a machine-parseable `VERDICT:` line the calling skill aggregates. Read-only — it never edits, pushes, comments, or merges.

## Invoked by

`sc-pr-review` (which owns the tier/checks/CODEOWNERS gate and the NDA lens).

## Key rules / guardrails

- A finding you cannot ground in the diff is not a finding — quote the exact changed lines; never invent a bug to look thorough.
- Judge against THIS repo's declared conventions, not your defaults.
- Don't re-litigate the machine gate (lint/format/typecheck/test/signed-commit/required-check).
- Don't block on taste; defer NDA/client-disclosure semantics to the sc-nda-check lens.

Source: ../../agents/sc-pr-reviewer.md
