# sc-resolve-dependency-prs

Triage, fix, and merge the open Dependabot/dependency-update PR backlog on the current repo, efficiently and with safe parallelisation.

## When to use / trigger

"fix all the dependency PRs", "deal with the Dependabot PRs", "merge the dependency updates", "get the dep PRs green", "clear the Dependabot backlog".

## Reads

- `.claude/resolve-dependency-prs.yaml` manifest (package manager, lockfile, lockfile-only install, full-check, audit/overrides mechanism, version pin, lessons doc).
- `git config gitops.repocheck`, the `lessons_doc` (in full, before touching any branch), and PR state via `gh`.

## Writes

- A consolidated `fix/deps-root` branch and root-fix PR (via sc-open-pr), then rebases and merges the rest in a safe serial order.

## Calls / called by

- Defers root-fix PR creation to the **sc-open-pr** skill.
- Spawns the read-only **sc-dependency-researcher** agent only for genuine research (framework majors / group bumps), 2-5 typically.

## Key rules / guardrails

- Diagnose shared root-cause CI failures first and land one consolidated fix; a single lockfile serialises merges.
- CI is the real parallelism, not agents — do NOT spawn one agent per PR (rate-limits, empty returns).
- Agents assess; they never merge or push (the merge train runs serially in the main session).
- Respect the gates: never `--no-verify`; prefer version floors/overrides to framework majors.

## Invocation

`/sc-resolve-dependency-prs`

Source: ../../skills/sc-resolve-dependency-prs/SKILL.md
