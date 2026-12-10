# sc-land-pr

Merge one open pull request safely and close out its branch — the mutating bookend to sc-open-pr.

## When to use / trigger

"merge this PR", "land it", "merge and clean up", "squash and merge", "ship it now", or whenever an already-open PR should be merged once it is green.

## Reads

- `git config gitops.tier` and the optional `.claude/open-pr.yaml` (default branch, parallel-clone convention, gate doc, merge strategy).
- PR state via `gh pr view` / `gh pr checks` (mergeable, checks, signing, CODEOWNERS/approvals).
- When GitHub refused to start the jobs: `gh run view` for the refusal, the operator's explicit override for that PR, and the `sct ci --local` record under `<git-common-dir>/sct-ci-local/<sha>.txt`.

## Writes

- Merges the PR (squash by default), deletes the remote branch, returns the local checkout to the default branch, and optionally removes a sanctioned parallel clone.

## Calls / called by

- Bookend to **sc-open-pr** (creates) and **sc-pr-review** (judges before landing).
- Invoked at the end of **sc-open-pr** when `--land` is passed.
- Defers dependency merge-trains to **sc-resolve-dependency-prs**.

## Key rules / guardrails

- Never force a gate: no `--admin`, `--no-verify`, required-check disable, or self-approval.
- If a required check is red, an approval missing, or a gate would block — stop and report, do not force.
- A check GitHub refused to start (a budget or billing refusal, no steps run) is not a verdict: then, and only then, and only with the operator's explicit override for that PR, a passing `sct ci --local` record for the exact head stands in for it, and the merge commit body carries the override and the record (section 2a, TK-131, TK-132). A check that started and failed never qualifies.
- Mutating and in-session; never delegate the merge to a subagent.
- Merges exactly one PR; does not own dependency merge trains.

## Invocation

`/sc-land-pr`

Source: ../../skills/sc-land-pr/SKILL.md
