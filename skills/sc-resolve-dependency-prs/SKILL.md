---
name: sc-resolve-dependency-prs
description: >-
  Triage, fix, and merge the open Dependabot/dependency-update PR backlog on the current repo,
  efficiently and with safe parallelization, the project-agnostic way. Use when the user says
  "fix all the dependency PRs", "deal with the Dependabot PRs", "merge the dependency updates",
  "get the dep PRs green", or "clear the Dependabot backlog". Encodes the universal strategy
  (diagnose the SHARED root-cause CI failures first, land one consolidated fix, then rebase and
  merge the rest in a safe order) and the hard lesson that lockfile-bearing PRs serialize on the
  single lockfile and that CI, not a fan-out of agents, is where the real parallelism lives.
  Reads the repo's .claude/resolve-dependency-prs.yaml for the ecosystem and commands; defers
  PR creation to the sc-open-pr skill. Ends with one VERDICT line.
requires:
  skills: [sc-open-pr]
  agents: [sc-dependency-researcher]
  instance: [config/gitops-tiers.json, config/projects.json]
  host: [.claude/resolve-dependency-prs.yaml]
  commands: [git, gh, jq]
  mentions_only: [sc-gitops-audit, sc-split-to-prs]
---

# sc-resolve-dependency-prs

Clear a dependency-update PR backlog efficiently. This skill owns the **universal strategy**; the
**ecosystem** (pnpm / npm / yarn / bundler / pip / cargo / go) and the exact commands come from the
repo's `.claude/resolve-dependency-prs.yaml` manifest, and any hard-won project specifics live in
the `lessons_doc` the manifest points to. The skill stays generic, like [`sc-open-pr`](../sc-open-pr/SKILL.md)
and [`sc-gitops-audit`](../sc-gitops-audit/SKILL.md).

## 0. Pin the root and resolve config

- `git rev-parse --show-toplevel` → `<repo-root>` (never fall back to a parent). Resolve `${...}`
  via `~/.claude/config/projects.json` only to confirm the project.
- Read `.claude/resolve-dependency-prs.yaml` (schema in §5). If missing, offer to scaffold it; do
  not guess the package manager or the check command.
- Read `git config gitops.repocheck` — the canonical full-gate command when the manifest does not
  name its own `full_check`.
- **Read the manifest's `lessons_doc` in full** before touching any branch. That is where the
  project records its recurring shared-failure patterns and ecosystem gotchas.

## 1. Core mental model (universal — internalise before acting)

1. **Shared root cause beats per-PR fixes.** If a PR that changes one line, committed *today*,
   still fails the same governance/audit/build check as a months-old PR, the failure lives on the
   **default branch**, not in the PR. Diagnose 1–2 representative PRs; classify each failing check
   as **shared** (affects all) or **per-PR** (genuine to that bump).
2. **A single lockfile serialises merges.** Every PR that touches the lockfile (`lockfile` in the
   manifest) makes every other lockfile-bearing PR stale once one merges — they need a rebase
   before they can merge. You **cannot** merge them in parallel. Plan a serial merge train with
   rebases between. (Ecosystems without one shared lockfile do not have this constraint.)
3. **CI is the real parallelism, not agents.** Once you trigger a rebase across the batch, the
   forge runs all their CI concurrently, server-side, for free. Do **not** fan out one local agent
   per PR to build/verify — it duplicates what CI already parallelises and gets you rate-limited.
4. **Prefer version floors / overrides to framework majors** for transitive-vuln fixes. A
   high-severity advisory on a deep transitive is usually fixable by raising a floor (the manifest's
   `overrides` mechanism) + a lockfile-only regen, staying on the current major. Don't take a
   framework major just to clear an audit.
5. **Respect the gates.** The repo's pre-push / pre-PR checks and any PR-creation hook are
   guardrails. **Never `--no-verify`**; make the gate pass honestly.

## 2. Phase 0 — Inventory (one batched pass, no agents)

```bash
gh pr list --state open --limit 50 --json number,title,headRefName,createdAt \
  --jq '.[] | select(.headRefName|startswith("dependabot/")) | "\(.number)\t\(.title)"'
for pr in <numbers>; do
  gh pr view $pr --json number,mergeable,mergeStateStatus,title \
    --jq '{n:.number,m:.mergeable,s:.mergeStateStatus,t:.title}'
done
```

Bucket the PRs — this drives everything downstream:

- **CI/forge-action bumps** (touch only workflow files) — independent files, **no lockfile
  conflict**, safe to merge freely once green. Assess in seconds, inline.
- **Patch/minor package bumps** — low risk, but serialise on the lockfile.
- **Group bumps and majors** — the only ones worth real changelog research.
- **Likely-superseded** — anything bumping the exact packages your shared-root fix already patches,
  or duplicate framework-major PRs.

## 3. Phase 1 — Diagnose the shared failures

```bash
gh pr checks <representative-pr>                     # which jobs fail
gh run view --job <job-id> --log-failed | tail -60   # why
```

Classify shared vs per-PR. Common shared culprits (the manifest's `lessons_doc` lists the
project-specific ones): a generated artefact that drifts on every PR not committed the same day; an
audit advisory failing on the default branch (a scheduled security run failing is the tell); stale
lockfiles on old PRs (cured by a rebase, not by hand).

## 4. Phase 2 — Land ONE consolidated root fix

Do this **in-place on a `fix/deps-root` branch off the default branch** in this session's checkout
(`git stash -u` first only if there is WIP to protect; restore at the end). Apply the shared fix:
raise transitive-vuln floors via the manifest's `overrides` mechanism, make any brittle generated
check deterministic and regenerate its artefact, then verify the **full gate with the project's own
target** (`full_check` / `gitops.repocheck`) — do not hand-roll the container command; confirm it
actually ran (grep the log), don't trust a wrapper's exit code. Then **open the root-fix PR via the
[`sc-open-pr`](../sc-open-pr/SKILL.md) skill** (it carries the repo's commit trailer, pre-PR gate, and any
attestation). Merge it. The default branch is now green.

> Regenerate lockfiles **lockfile-only**, and prefer the **host** package manager only iff its
> version matches the repo's pin (the manifest's `version_pin`); a version match means no
> lockfile-format drift. Use the project's container/`make` targets for full builds and the gate.

## 5. Phase 3 — Rebase the rest onto the green default (server-side, parallel)

```bash
for pr in <remaining-prs>; do gh pr comment $pr --body "@dependabot rebase"; done
```

The bot regenerates each branch against the new default and **the forge runs all their CI in
parallel** — this is your parallelism. Poll with `gh pr checks <pr>`; do not rebuild locally. Close
anything superseded with a reason.

## 6. Phase 4 — Merge in a safe order

1. **Forge-action PRs first** — independent files, merge as they go green. No lockfile contention.
2. **Package PRs as a serial train.** Merge one green PR → others go stale → rebase them → merge the
   next. Letting the bot group several into one PR cuts the train length.
3. **Majors — merge iff their CI is green** (unless the project's policy says otherwise). A
   framework major that goes red needs code migration first; surface it, don't force it. Keep
   exactly one vehicle per framework major; close duplicates.
4. **Report** any PR still red after rebase with the specific failing check and a one-line cause.

End with one line:

`VERDICT: <n> merged, <n> rebased-pending, <n> closed-superseded, <n> blocked — root fix <#>`

## 7. Parallelization rules (the part that bites — universal)

- **Do NOT spawn one agent per PR.** A large `Agent` fan-out gets rate-limited and most returns come
  back empty. Net negative.
- **Most PRs need no agent.** Patch/minor and action SHA bumps are knowable from the title +
  `gh pr diff --name-only`. Handle inline.
- **Spawn the `sc-dependency-researcher` agent only for genuine research** — framework majors and
  group bumps where a changelog/breaking-change read adds value. Use the read-only
  `sc-dependency-researcher` subagent (subagent_type `sc-dependency-researcher`): it reads the changelog
  + this repo's actual usage of the package and returns a `VERDICT: <pkg> MERGE|HOLD|CLOSE` line.
  Typically 2–5, not twenty.
- **Cap concurrency.** If you fan out, keep ~4–6 concurrent with several PRs each, or use the
  **Workflow tool** (built-in cap, queues rather than stampedes) instead of raw `Agent` calls.
- **Agents assess; they do not merge or push.** Mutating git/`gh` state from many agents races on
  the shared repo and the serial lockfile. Collect verdicts in parallel, then **you** run the merge
  train serially.
- **The honest pitch:** "assessment and CI parallelize; merges serialise on the single lockfile."

## 8. The manifest — `.claude/resolve-dependency-prs.yaml`

Scaffold (only when asked):

```yaml
# sc-resolve-dependency-prs manifest. Read by the user-level skill. Ecosystem + commands only;
# the universal strategy lives in the skill, the project's hard-won specifics in lessons_doc.

package_manager: pnpm                       # pnpm | npm | yarn | bundler | pip | poetry | cargo | go
lockfile: pnpm-lock.yaml                    # the single shared lockfile that serialises merges (or null)
lockfile_only_install: pnpm install --lockfile-only
full_check: make check                      # full gate; defaults to `git config gitops.repocheck`
audit_cmd: pnpm audit --audit-level=high    # how this repo surfaces transitive vulns (optional)
overrides:                                  # how transitive-vuln floors are raised (optional)
  mechanism: pnpm.overrides
  file: package.json
version_pin: versions.env                   # where the package-manager version is pinned (optional)
pr_creation_skill: sc-open-pr                  # the root-fix PR is raised through this skill
lessons_doc: .claude/rules/resolve-dependency-prs-lessons.md   # project-specific shared-failure patterns
```

Fill the ecosystem and commands from what the repo actually uses; ask for anything you cannot
derive. Then proceed from §1.

## Cross-references

- [`sc-open-pr`](../sc-open-pr/SKILL.md) — the PR-creation wrapper this skill defers to for the root fix.
- [`sc-split-to-prs`](../sc-split-to-prs/SKILL.md) — for splitting an oversized change, not dep updates.
- `~/.claude/config/gitops-tiers.json` — tier registry (`gitops.repocheck` source).
