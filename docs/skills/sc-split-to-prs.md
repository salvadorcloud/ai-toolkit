# sc-split-to-prs

Split a large diff or oversized feature branch into multiple small, reviewable pull requests — independent or stacked.

## When to use / trigger

"split this into PRs", "break this branch up", "stack these changes", "make smaller PRs from this diff", "this PR is too big", "carve this up for review", or when a branch/working tree touches so many concerns that one PR would be unreviewable.

## Reads

- The source diff/branch (`git diff --stat`, `git status`, commit list) and enough of each changed file to know what it does.
- Repo conventions: `CLAUDE.md`, `CONTRIBUTING.md`, `.github/`, and any in-repo PR workflow/skill.

## Writes

- New group branches and PRs (via the repo's own PR workflow where one exists), plus a backup ref of any uncommitted work. Never modifies/rebases/deletes the source branch.

## Calls / called by

- Opens each split PR via the repo's own PR workflow — e.g. the **sc-open-pr** skill — when present.
- Sibling to **sc-resolve-dependency-prs** (which owns dependency updates, not arbitrary splits).

## Key rules / guardrails

- Plan first, mutate second: no branches/commits/PRs before the user approves the grouping plan.
- The source is sacred; stage by name (never `git add -A`).
- Conservation of diff: the union of all group branches must reproduce the original diff exactly, or every dropped line is listed and acknowledged.
- Each split PR must build in isolation; stack only when a group genuinely depends on an earlier one (merge bottom-up).

## Invocation

`/sc-split-to-prs`

Source: ../../skills/sc-split-to-prs/SKILL.md
