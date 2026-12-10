# sc-open-pr

Open a pull request for the current repo on a properly-named feature branch, the project-agnostic way.

## When to use / trigger

"create/open/raise/ship/make/send a PR", "PR this", "push and PR", or whenever changes should be turned into a pull request. Add `--land` to have it invoke sc-land-pr at the end.

## Reads

- Optional `.claude/open-pr.yaml` manifest (default branch, branch prefixes, commit trailer, pre-PR checks, artifact-regen steps, PR template, gate doc/hook, parallel-clone model).
- `git config gitops.tier` and `gitops.repocheck`; `gitops-tiers.json` and `projects.json`.

## Writes

- A feature branch and conventional commit, then opens the PR via `gh pr create`; returns the checkout to the default branch afterwards.

## Calls / called by

- Reads the gate doc the manifest points at (e.g. an NDA attestation); its PreToolUse hook re-gates.
- Called by **sc-split-to-prs**, **sc-resolve-dependency-prs**, **sc-gitops-audit**, and **sc-import-design** to ship changes.
- Bookended by **sc-land-pr** (merge) and **sc-pr-review** (judge). With `--land` it invokes **sc-land-pr** at the end.

## Key rules / guardrails

- PR-only, signed commits; never commit to `main`/`master`.
- Never bypass a gate: no `--no-verify`, no `gh api` hand-roll, no reviewer/author spoofing.
- A declared `gate.doc` outranks the skill's generic prose; tick attestation boxes only after truthfully performing each check.
- One session, one checkout; never `cd` between dirs to open parallel PRs.

## Invocation

`/sc-open-pr [<branch or summary>] [--land]`

Source: ../../skills/sc-open-pr/SKILL.md
