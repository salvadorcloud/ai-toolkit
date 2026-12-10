---
name: sc-open-pr
description: >-
  Open a pull request for the current repo on a properly-named feature branch, the
  project-agnostic way. Use whenever the user asks to "create/open/raise/ship/make/send a PR",
  "PR this", "push and PR", or otherwise wants changes turned into a pull request. Pins the git
  root, reads the repo's optional .claude/open-pr.yaml manifest plus its gitops tier/check
  config, branches off the default branch, commits with a conventional message, runs the repo's
  own pre-PR gate (and any project gate doc it declares, e.g. an NDA attestation), calls
  gh pr create so the repo's PreToolUse hook can re-gate, then returns the checkout to default.
  All project specifics live in the manifest; this skill stays generic. With --land, invokes
  sc-land-pr at the end to merge the new PR. Ends with one VERDICT line.
argument-hint: "[<branch or summary>] [--land]"
requires:
  # The pre-steps it runs are whatever the HOST manifest declares. --land invokes sc-land-pr.
  skills: [sc-land-pr]
  instance: [config/gitops-tiers.json, config/projects.json]
  host: [.claude/open-pr.yaml]
  commands: [git, gh]
  mentions_only: [sc-docs-sync, sc-efficiency-review, sc-gitops-audit, sc-resolve-dependency-prs, sc-split-to-prs]
---

# sc-open-pr

Open one pull request on a feature branch in **the checkout this session is rooted at**. This
skill is the generic orchestrator; **every project-specific detail** (the pre-PR check command,
any attestation gate, the PR template, the commit trailer, the parallel-clone model) lives in the
repo's `.claude/open-pr.yaml` manifest or its git config. The skill reads them; it never hardcodes
one project's rules. This is the same project-agnostic pattern as [`sc-gitops-audit`](../sc-gitops-audit/SKILL.md)
and [`sc-efficiency-review`](../sc-efficiency-review/SKILL.md).

> **The one rule this skill must never undermine:** if the manifest declares a `gate.doc`, that
> document is the repo's canonical PR gate and **outranks this skill's generic prose**. Read it in
> full and follow it. Never bypass the repo's PreToolUse hook, never `--no-verify`, never craft a
> command to dodge the gate. A gate exists for a reason you may not see from inside this skill.

## 1. Pin the git root and resolve config

- **Resolve the git root first.** `git rev-parse --show-toplevel` from the working directory is
  `<repo-root>` for the whole run (== `$CLAUDE_PROJECT_DIR` for a session rooted here). If it
  fails (not a git repo), stop and tell the user. Never fall back to `$HOME` or a parent.
- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback: an unresolved key is a stop)
  only to confirm `<repo-root>` is the intended project, never to redirect work elsewhere.
- **Exempt check.** Exemption is **the registry's `exempt` array only** — a recorded decision,
  never a location. If `~/.claude/config/gitops-tiers.json` lists `<repo-root>` in `exempt` (or a
  glob matching it, as `sct exempt` writes), the universal PR-only rule does not bind; tell the
  user it is exempt and proceed only if they confirm they still want a PR. **A path under
  `~/projects/personal/*` is not exempt by location.** That blanket rule was removed on
  2026-08-27 precisely because it exempted whatever was placed there afterwards with no decision
  taken, and the repos living there include private-tier ones holding commercially sensitive
  material.
- **Read the gitops config already standardised per repo:**
  - `git config gitops.tier` (public | private) and `git config gitops.repocheck` (the canonical
    per-repo validation command, set by `~/.claude/gitops/setup-gitops.sh` from the tier registry).
    `gitops.repocheck` is the **default** pre-PR check when the manifest does not name its own.
- **Read the manifest** at `<repo-root>/.claude/open-pr.yaml` if present (schema in §6). It is
  optional: a repo with no manifest and no special gate runs the universal flow below using
  `gitops.repocheck` (or no check if unset) and conventional defaults. If the manifest is missing
  and the repo clearly needs project rules (an NDA gate, a bespoke template), offer to scaffold one
  (§6) rather than guessing.

## 2. Universal hard rules (every repo)

These hold regardless of manifest, per the global GitOps policy (`~/.claude/CLAUDE.md`):

- **PR-only.** Never commit to `main`/`master`. Branch, commit, PR, merge.
- **Signed commits** (configured globally; do not disable).
- **Never bypass a gate.** No `--no-verify`, no `gh api` hand-roll to dodge a `SCT_VIA=sc-open-pr gh pr create` hook,
  no relocating the gate. Make it pass honestly. Bypassing a security control is forbidden.
- **No reviewer/author spoofing.** Do not pass `--reviewer` when the repo uses CODEOWNERS
  auto-routing, and never pass `--head` to impersonate a bot.
- **Protect the user's WIP.** If the checkout has uncommitted work or is on another branch, surface
  it and confirm before switching or stashing.
- **Conventional branch names.** Use the manifest's `branch_prefixes` or the default conventional
  set: `feat fix chore docs refactor test style perf build ci revert`.

## 3. Branch, commit

**Pre-steps (manifest `pre_steps`) run first — before branching.** If the manifest declares
`pre_steps`, invoke each (via the Skill tool) now, in declared order, with `<repo-root>` already
pinned. These are project-declared skills that must run ahead of a PR — e.g. syncing derived
reference docs to their source of truth so the PR ships them together. Treat their behaviour as
part of this change, not surprise WIP: their working-tree edits carry across the branch `switch`
below and are staged into this PR's commit. Honour each pre-step's own VERDICT — if one returns a
blocker it cannot resolve, surface it and **stop**; do not open a PR on a known-bad state. A
pre-step that no-ops (nothing to sync) is normal and expected. Evaluate any `when:` condition an
entry carries; skip the step (and say so) when it does not hold.

```bash
cd "<repo-root>"
git status --short              # surface WIP first; confirm with the user if non-empty
git fetch origin <default_branch>
git switch -c <type>/<short> origin/<default_branch>
```

Untracked/modified files authored before this step carry across the `switch` cleanly as long as
they do not collide with tracked files on the new branch.

- Stage the change. If the manifest declares `artifact_regen` steps (e.g. regenerate a structure
  doc), run and stage them now so the in-repo artefact matches.
- Commit with a **conventional-commit** message. Append the manifest's `commit_trailer` if set
  (e.g. a `Co-Authored-By` line); otherwise the global default trailer.

## 4. Run the pre-PR gate

In order:

1. **Repo check.** Run the manifest's `pre_pr_checks` if present, else `gitops.repocheck` if set.
   This is the project's own validation (lint/build/test/source-discipline). If it exits non-zero,
   STOP, read the output, fix every reported cause, re-run until clean. Never suppress a finding.
2. **Project gate doc.** If the manifest declares `gate.doc`, **read it in full now** and perform
   every step it lists. This is where a repo puts an NDA attestation, a compliance checklist, or
   any bespoke pre-PR discipline. If `gate.attestation_required` is true, the PR body must carry the
   doc's attestation lines verbatim, and you tick each box **only after** truthfully performing the
   underlying check. If you cannot truthfully tick a box, fix the cause first.

## 5. Push, create the PR, return to default

```bash
git push -u origin <branch>
SCT_VIA=sc-open-pr gh pr create --base <default_branch> --title "<conventional title>" --body-file <file>
```

- Write the body to a file and use `--body-file` (cleaner than a heredoc; many gate hooks read
  `--body-file` directly). If the manifest names a `pr_template`, fill it verbatim and keep any
  attestation lines exactly as written.
- The repo's `PreToolUse` hook (if any, e.g. the manifest's `gate.hook`) re-runs the gate rooted at
  `<repo-root>` and is fail-closed. If it denies, read the reason, fix the **cause** (never reword
  the body to dodge it), retry. Surface any handoff line the gate doc specifies.
- After the PR is open, unless the user wants to keep iterating locally, return the checkout:
  `git switch <default_branch>`. The feature branch persists on the remote for the PR.

Without `--land`, end with one line:

`VERDICT: PR opened — <url> (branch <type>/<short>, gate <passed|n-a>)`

## 5a. `--land`: hand over to sc-land-pr

If the arguments include `--land`, finish by invoking [`sc-land-pr`](../sc-land-pr/SKILL.md)
through the Skill tool with the new PR's number. It owns everything from here: readiness, the
merge, the tidy-up and the final verdict. Its VERDICT line ends the run in place of the one above.

## 6. The manifest — `.claude/open-pr.yaml`

Optional. Absent ⇒ universal flow with conventional defaults and `gitops.repocheck`. Present ⇒ it
supplies all project specifics. Scaffold (only when asked):

```yaml
# sc-open-pr manifest. Read by the user-level sc-open-pr skill. The skill stays generic; ALL
# project specifics live here or in the repo's git config (gitops.tier / gitops.repocheck).

default_branch: main
branch_prefixes: [feat, fix, chore, docs, refactor, test, style, perf, build, ci, revert]

pre_steps:                 # optional: skills to invoke (Skill tool) BEFORE branching, in order.
  - skill: sc-docs-sync    # Their working-tree edits carry onto the feature branch and are
    when: always           #   committed into this PR. `when` is `always` or a short condition the
    note: keep derived reference docs in lockstep with their source before every PR.   # agent evaluates (e.g. ".claude/ changed"). A pre-step blocker stops the PR.

commit_trailer: |          # appended to every commit message on this repo. Optional.
  Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>

pre_pr_checks:             # commands run before `SCT_VIA=sc-open-pr gh pr create`. Optional; defaults to
  - make check-source      # `git config gitops.repocheck`. Must pass clean; never suppressed.

artifact_regen:            # optional: regenerate-then-stage steps for derived artefacts.
  - when: structural change
    run: make docs-structure

pr_template: .github/pull_request_template.md   # optional: filled verbatim, attestation kept exact.

gate:                      # optional: a project gate layered on top of the universal flow.
  doc: .claude/rules/workflow-open-pr.md   # READ IN FULL before gh pr create; it outranks this skill.
  attestation_required: true               # PR body carries the doc's attestation lines, all ticked truthfully.
  hook: .claude/hooks/nda-pr-gate.sh       # the fail-closed PreToolUse re-gate (informational; never bypass).

parallel_clones:           # optional: sanctioned clone-per-session model for parallel agents.
  enabled: false           # one session per clone; a single session never PRs for another dir.
  dir_prefix: <clones-dir>/<slug>-        # clones live where the project's build mount reaches them.
  note: "see the project's PR rule for why this is honest (the gate travels with the clone)."
```

## 7. Boundaries

- **Generic only.** This skill encodes no single project's gate. If a repo needs bespoke
  discipline, that lives in its manifest + the gate doc the manifest points to.
- **Never weaken a gate for speed.** A project's `gate.doc`, its `pre_pr_checks`, and its
  PreToolUse hook are non-negotiable. This skill orchestrates them; it never routes around them.
- **One session, one checkout.** A single session opens its PR from its own `<repo-root>`. Parallel
  PRs come from multiple sessions (one per clone), never from one session `cd`-ing between dirs —
  a fail-closed PreToolUse hook always roots at the session's own `$CLAUDE_PROJECT_DIR`.

## Cross-references

- [`sc-land-pr`](../sc-land-pr/SKILL.md) — merges the PR and tidies up; invoked at the end by `--land` (§5a).
- [`sc-split-to-prs`](../sc-split-to-prs/SKILL.md) — split a large diff into several PRs; each PR it
  raises can use this skill to ship.
- [`sc-resolve-dependency-prs`](../sc-resolve-dependency-prs/SKILL.md) — dependency-backlog driver;
  defers PR creation here.
- [`sc-gitops-audit`](../sc-gitops-audit/SKILL.md) — audits the tier config this skill reads.
- `~/.claude/config/gitops-tiers.json`, `~/.claude/config/projects.json` — canonical tier + path
  registries. `~/.claude/gitops/setup-gitops.sh` sets `gitops.tier` / `gitops.repocheck`.
