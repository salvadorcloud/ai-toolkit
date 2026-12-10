# sc-pr-review

Review an open pull request for merge-readiness against its gitops tier — the read-only judge between sc-open-pr (create) and sc-land-pr (merge).

## When to use / trigger

"review this PR", "is this PR ready to merge", "check PR #N", "review before I merge", or whenever a PR should be judged before landing.

## Reads

- `git config gitops.tier` / `gitops.repocheck` and the optional `.claude/open-pr.yaml` (gate doc, default branch, attestation).
- The PR's title, body, diff, and check state via `gh`.

## Writes

- Nothing. Read-only: aggregates the lenses into a severity-ranked report and a single merge-readiness verdict; it never edits, approves, or merges.

## Calls / called by

- Runs Lens A (the deterministic tier gate) in-line, spawns the read-only **sc-pr-reviewer** agent for Lens B (correctness/diff hygiene), and runs the **sc-nda-check** skill for Lens C (disclosure, public tier only).
- Hands off a READY verdict to **sc-land-pr**.

## Key rules / guardrails

- Read-only; never edit, push, approve, or merge.
- Never weaken or skip a lens to reach a PASS; all three are required inputs.
- Don't duplicate owned logic: deterministic checks belong to CI, NDA judgement to sc-nda-check, correctness to the agent.
- Be explicit about machine-confirmed vs judgement findings.

## Invocation

`/sc-pr-review`

Source: ../../skills/sc-pr-review/SKILL.md
