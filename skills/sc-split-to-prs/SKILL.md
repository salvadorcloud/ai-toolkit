---
name: sc-split-to-prs
description: >-
  Split a large diff or oversized feature branch into multiple small,
  reviewable pull requests — independent or stacked. Use when the user says
  "split this into PRs", "break this branch up", "stack these changes",
  "make smaller PRs from this diff", "this PR is too big", "carve this up
  for review", or when a branch/working tree touches so many concerns that
  one PR would be unreviewable.
requires:
  commands: [git, gh]
  # Named as an EXAMPLE of an in-repo PR workflow to look for, not called.
  mentions_only: [sc-open-pr]
---

# Split to PRs

Decompose one oversized change set into several focused PRs, each with clean
commits, without losing a single line of the original work.

## Ground rules

- **Plan first, mutate second.** No branches, commits, pushes, or PRs before
  the user approves the grouping plan.
- **The source is sacred.** Never modify, rebase, or delete the branch (or
  dirty working tree) being split. If work is uncommitted, snapshot it first:
  `git stash create` + `git update-ref refs/backup/split-<timestamp> <sha>`.
- **Stage by name.** Add explicit paths (or hunks via `git add -p` equivalents);
  never `git add -A`.
- **Conservation of diff.** At the end, the union of all group branches must
  reproduce the original diff exactly — or every dropped line is listed and
  acknowledged.

## Phase 1 — Analyze

1. Identify the source and base:
   - Dirty tree / unpushed commits → source is current state; base is the
     default branch (`git symbolic-ref refs/remotes/origin/HEAD`).
   - Feature branch → `git diff $(git merge-base origin/main HEAD)..HEAD` plus
     any uncommitted changes on top.
2. Inventory the surface: `git diff --stat`, `git status --porcelain`, and
   commit list if commits exist. Read enough of each changed file to know what
   it does, not just its name.
3. Sort changes into candidate groups along these axes:
   - **Feature/concern** — unrelated features always separate.
   - **Layer** — schema/API/backend vs UI when they can land independently.
   - **Mechanical vs behavioural** — pure refactors, renames, and formatting
     go in their own PR, ahead of the behaviour change that motivated them.
   - **Generated with generator** — lockfiles, codegen output, snapshots stay
     with the change that regenerates them, never split apart.
   - **Tests with subject** — test-only additions ride with the code they
     test; standalone test improvements get their own PR.
4. Map dependencies between groups (compile-time imports, shared symbols,
   migration ordering). This decides independent vs stacked.
5. Check repo conventions before proposing: `CLAUDE.md`, `CONTRIBUTING.md`,
   `.github/`, and any project skills. Note branch-naming schemes, commit
   message format, and especially any in-repo PR workflow (e.g. an `sc-open-pr`
   skill, NDA/compliance gates, required `make check` targets).

## Phase 2 — Propose

Present the plan and stop. For each proposed PR:

- **Title** (in the repo's commit/PR convention)
- **Files/hunks** included
- **Rationale** — why this is one coherent review unit
- **Dependency** — independent, or stacked on PR #n and why

State the topology explicitly: "3 independent PRs" or "stack of 3, merge
bottom-up". Default to independent PRs off the default branch; stack only when
a later group genuinely cannot build or make sense without an earlier one.
Flag any file that spans groups and say which PR gets it (rule: earliest PR
in the dependency order, noted in both PR bodies). Wait for confirmation;
incorporate edits to the plan before executing.

## Phase 3 — Execute: independent PRs

For each approved group:

1. `git checkout -b <branch> origin/<default>` (fresh from up-to-date base).
2. Bring in only that group's changes:
   - From a source branch: `git checkout <source-branch> -- <paths…>` (or
     `git restore --source=<source> -- <paths…>`).
   - From a stash snapshot: `git checkout <backup-ref> -- <paths…>`.
   - If the source commits are already clean one-concern commits, prefer
     `git cherry-pick <sha…>` to keep authorship and messages.
   - For files split at hunk level, apply a filtered patch:
     `git diff <base>..<source> -- <path> | git apply` then stage selectively.
3. Commit with a conventional, scoped message describing this group alone.
4. Run quick checks (Phase 5), then push and open the PR — via the repo's own
   PR workflow/skill if one exists, otherwise
   `gh pr create --base <default> --title … --body …`.
5. Return to a clean state before starting the next group.

## Phase 3b — Execute: stacked PRs

1. Create PR 1's branch from the default branch; each subsequent branch from
   the previous one: `git checkout -b <branch-2> <branch-1>`.
2. Apply each group's changes as above; later branches naturally contain
   earlier ones.
3. Open PRs with chained bases:
   `gh pr create --base <branch-1> --head <branch-2> …`.
4. In every PR body, document the stack: position (e.g. "PR 2/3"), full
   ordered list with links, and the merge rule.
5. Warn the user explicitly:
   - Merge **bottom-up only** (PR 1 first).
   - After each merge, retarget the next PR's base to the default branch and
     rebase the remaining branches (`git rebase --onto`).
   - Squash-merges make the rebase noisier; mention it if the repo squashes.

## Phase 4 — Verify nothing was lost

After all branches exist, before declaring success:

```bash
git checkout -b split-union-check origin/<default>
git merge --no-ff --no-edit <branch-1> <branch-2> …   # or octopus per pair
git diff split-union-check <source-ref>                # must be empty
```

(For a stack, the topmost branch alone is the union — diff it against the
source directly.) If the diff is non-empty, either pull the missing hunks into
the right group or list every omitted change to the user and get an explicit
"yes, drop it". Delete the throwaway check branch afterwards. Leave the source
branch and backup refs intact.

## Phase 5 — Per-branch checks

Before opening each PR, run the repo's cheap verification on that branch:
whatever `CLAUDE.md`/CI defines as the fast path (lint, typecheck, targeted
tests, `make check`). Skip only expensive suites, and say so in the PR body.
A split PR that doesn't build alone defeats the purpose — if a group fails in
isolation, it has a hidden dependency: fold it into its dependency's PR or
restack, then re-verify.

## Report

Finish with: each PR's title + URL, the topology (independent/stack order),
the union-diff verification result, and anything intentionally left behind on
the source branch or working tree.
