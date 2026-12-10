---
name: sc-pr-review
description: >-
  Review an open pull request for merge-readiness against its gitops tier — the project-agnostic
  way. Use when the user says "review this PR", "is this PR ready to merge", "check PR #N", "review
  before I merge", or wants a PR judged before landing. Runs the deterministic tier gate (required
  checks green, signed, CODEOWNERS, mergeable, branch hygiene), fans out a read-only sc-pr-reviewer
  agent for the correctness/diff-hygiene lens, and on public-tier repos runs the sc-nda-check skill for
  the disclosure lens. Aggregates into severity-ranked findings and a single merge-readiness verdict.
  Read-only: it judges and reports, it does not merge (that is sc-land-pr). Ends with one VERDICT line.
requires:
  skills: [sc-nda-check]
  agents: [sc-pr-reviewer]
  instance: [config/projects.json]
  host: [.claude/open-pr.yaml]
  commands: [git, gh]
  mentions_only: [sc-content-review, sc-land-pr, sc-open-pr]
---

# sc-pr-review

Judge whether one open PR is ready to merge, against its repo's gitops tier. This is the **review**
step between [`sc-open-pr`](../sc-open-pr/SKILL.md) (create) and [`sc-land-pr`](../sc-land-pr/SKILL.md) (merge).
It is read-only — it never edits or merges. It orchestrates three lenses and aggregates them; the
project specifics come from `git config gitops.tier` and the repo's `.claude/open-pr.yaml`. This is
the multi-lens pattern of [`sc-content-review`](../sc-content-review/SKILL.md), applied to a PR.

> **The one rule:** this skill never weakens or skips a lens to reach a PASS, and it never merges.
> A PASS here is a recommendation a human (or `sc-land-pr`) acts on; the deterministic gate, the
> correctness lens, and the NDA lens (public tier) are all required inputs to it.

## 1. Pin the repo and the PR
- `git rev-parse --show-toplevel` → `<repo-root>`. Read `git config gitops.tier`/`gitops.repocheck`
  and the optional `<repo-root>/.claude/open-pr.yaml` (gate doc, default branch, attestation).
  Resolve `${...}` via `~/.claude/config/projects.json`.
- Identify the PR (current branch's PR, or the number given). Read its title/body and the diff
  (`gh pr diff <n>`, `gh pr view <n> --json …`).

## 2. Lens A — the deterministic tier gate (this skill, in-line)
The machine-checkable half. Report each PASS/FAIL with the evidence:

- **Required checks** green (`gh pr checks <n>`); on free/private repos where protection is not
  API-enforced, treat CI as the real gate.
- **Mergeable** (no conflict; not `BEHIND`/`DIRTY`).
- **Signed** commits where the tier requires; **branch** name conventional and not `main`.
- **CODEOWNERS / approvals** satisfied if the tier requires them; no reviewer/author spoofing.
- **Scope** matches the body — files changed are consistent with what the PR says it does.
- **Gate doc** (if `.claude/open-pr.yaml` names one): its CI manifestation (attestation/governance
  check) is green. The literal/NDA token gate stays canonical in CI — this skill never second-guesses
  a green token scan, only confirms it ran.

## 3. Lens B — correctness + diff hygiene (sc-pr-reviewer agent)
Spawn the read-only `sc-pr-reviewer` subagent (subagent_type `sc-pr-reviewer`), passing `<repo-root>` and
the PR number. It judges logic/regression/edge-cases in the changed lines, diff hygiene (scope creep,
debug leftovers, stray secrets/artefacts), test coverage of the change, and conformance to the repo's
stated conventions — the things a linter cannot. It returns severity-ranked findings + a `VERDICT`.
It does not duplicate Lens A's deterministic checks.

## 4. Lens C — NDA disclosure (public-tier repos only)
If `gitops.tier` is `public` (or the diff touches public-surface prose / the manifest declares a
`gate.doc`), run the [`sc-nda-check`](../sc-nda-check/SKILL.md) skill on the diff at the appropriate
surface (`public`/`site`). This is the **semantic** disclosure layer — identification-by-description
and compositional fingerprinting — that the literal token scanner cannot see; it complements, never
replaces, the canonical CI token gate. Private-tier internal repos skip this lens.

> Use the existing `sc-nda-check` skill here — do **not** re-implement NDA judgment. Single ownership:
> the disclosure logic lives in `sc-nda-check` and the engagements registry, and this skill calls it.

## 5. Aggregate and verdict
Merge the three lenses into one severity-ranked report, worst-first, deduplicated (if Lens A and
Lens B both flag the same thing, state it once). Map to blocker / major / minor. Be explicit about
what is **machine-confirmed** vs **judgment**.

- **blocker** (any lens) ⇒ not ready; name the exact fix and stop short of recommending merge.
- **major** ⇒ ready only with the author's sign-off on each; list them.
- **minor only / none** ⇒ ready to merge.

End with one line:

`VERDICT: PR <#> READY` (no blocker/major) — hand off to [`sc-land-pr`](../sc-land-pr/SKILL.md) to merge,

or

`VERDICT: PR <#> NOT READY — <n> blocker, <n> major, <n> minor`

## 6. Boundaries
- **Read-only.** Never edit, push, approve, or merge. Merging is `sc-land-pr`; fixing is the author's
  or a separate skill's job.
- **Never weaken a lens for a PASS.** All three lenses are required inputs; a green verdict means all
  three were actually run and clean, not that one was skipped.
- **Don't duplicate owned logic.** Deterministic checks belong to Lens A / CI; NDA judgment belongs
  to `sc-nda-check`; correctness belongs to the `sc-pr-reviewer` agent. This skill composes them.

## Cross-references
- [`sc-pr-reviewer`](../../agents/sc-pr-reviewer.md) — the correctness/diff-hygiene agent (Lens B).
- [`sc-nda-check`](../sc-nda-check/SKILL.md) — the disclosure lens (Lens C, public tier).
- [`sc-open-pr`](../sc-open-pr/SKILL.md) / [`sc-land-pr`](../sc-land-pr/SKILL.md) — create / merge bookends.
