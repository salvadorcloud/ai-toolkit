---
name: sc-security-dossier
description: >-
  Master orchestrator for a repository's complete security picture: runs every owning security
  tool (code audit, data-flow map, repository governance, config and secrets hygiene,
  infrastructure posture) and aggregates their verdicts into one risk register and one published
  canvas. Use when the user says "full security audit", "complete security assessment", "security
  dossier", "audit everything", "security review of this repo", "whole-repo security", "give me
  the security picture", "one report for all the security checks", or wants every security domain covered in a
  single deliverable rather than run piecemeal. Aggregates; it never re-derives a finding an
  owning tool already produces. Reads the repo's optional .claude/security-dossier.yaml. Ends
  with one VERDICT line.
requires:
  skills: [sc-security-audit, sc-data-flow-map, sc-gitops-audit, sc-config-audit, sc-nda-check, sc-open-pr]
  agents: [sc-refuter, sc-security-posture]
  toolkit:
    - config/verification-doctrine.md
  instance:
    - config/gitops-tiers.json
    - config/projects.json
  host:
    - .claude/security-dossier.yaml
  commands: [git, gh, jq]
---

# sc-security-dossier

One command, the whole security picture, one canvas. This skill **orchestrates and aggregates**.
Every finding is produced by the tool that owns that domain, and this skill never re-derives one:
duplicated detection logic drifts, and two tools disagreeing about the same repo is worse than one
tool saying nothing.

## 0. Pin the target, resolve posture and domains

Confirm a git repo and record the commit SHA that every domain is pinned to. **Every domain runs
against the same SHA**, or the aggregate is a composite of different repositories and the register
is fiction. If the tree changes mid-run, restart rather than blend.

Resolve `posture` exactly as [`sc-security-audit`](../sc-security-audit/SKILL.md) §0 does, then
read `.claude/full-security-audit.yaml` for the domain set, the canvas surface and any baseline
paths. The `surface` key is required, for the §4 reason.

**Posture gates the domain set.** In **third-party** posture, governance and config hygiene are
not applicable: auditing whether someone else's repo signs its commits or places its secrets
correctly tells you nothing about whether it is safe for you to depend on. Report those domains
`N-A (third-party: not our repository to govern)` rather than running them and reporting noise.

## 1. Domains and their owning tools

| Domain | Owner | In-house | Third-party |
|---|---|---|---|
| Data assets, classification, sources and sinks | [`sc-data-flow-map`](../sc-data-flow-map/SKILL.md) | yes | yes |
| Code: practice, exploitability, exfiltration, dependencies | [`sc-security-audit`](../sc-security-audit/SKILL.md) | yes | yes |
| Repository governance (hooks, signing, PR-only, branch protection, secret scanning) | [`sc-gitops-audit`](../sc-gitops-audit/SKILL.md) | yes | N-A |
| Config and secrets hygiene | [`sc-config-audit`](../sc-config-audit/SKILL.md) | yes | N-A |
| Infrastructure posture against a locked baseline | `sc-security-posture` agent | when a baseline is declared | N-A |

A domain with no owning tool available is reported `N-A (owner unavailable)` and counted as
**unrun**, never as passing. The coverage line in §3 exists so that distinction survives into the
canvas.

## 2. Run order

Order is a dependency, not a preference.

1. **`sc-data-flow-map` first.** `sc-security-audit` §3.3 consumes its register, so running it
   second would make the exfiltration lane rebuild a throwaway inventory and the two would then
   disagree.
2. **`sc-security-audit` second**, reading that register.
3. **`sc-gitops-audit` and `sc-config-audit` in parallel** (in-house only). They are independent of
   each other and of the two above.
4. **`sc-security-posture`** last, only where the manifest declares a baseline. Without one it has
   nothing to detect a weakening from, so report `N-A (no baseline declared)` rather than inventing
   a comparison.

Honour each tool's own VERDICT. A domain that returns BLOCKED stops that domain, not the run: the
aggregate reports what was covered and what was not.

## 3. Aggregate

**Take the findings as given.** Do not re-rate, re-word or re-judge another tool's severity: it was
assigned by the lens that understands that domain. Aggregation is composition, not review.

Two jobs that are genuinely this skill's own, because no single-domain tool can do them:

- **Deduplicate across domains.** The same defect legitimately surfaces twice, a hardcoded
  credential is a config-hygiene finding and a secrets finding and possibly a data-flow blocker.
  Merge them into one register entry listing every domain that saw it, and keep the highest
  severity. Report the merge count, so a reader can see it happened.
- **Correlate into compound risk.** Individually-major findings can compound into a blocker: an
  unauthenticated entry point plus a `pii` sink reachable from it plus no egress control is one
  exploitable chain, not three separate majors. Correlation is the only place this skill raises a
  severity, and it must show the chain that justifies it.

**Correlation refutes before it promotes.** A chain assembled from separately-plausible steps is
precisely the shape most likely to be wrong, so every correlation goes to the `sc-refuter` agent
before it raises a severity, per `config/verification-doctrine.md` §4. Steps that are individually
true frequently do not compose: a caller that never passes that argument, a branch unreachable with
that state, two conditions mutually exclusive by construction. `UNPROVEN` blocks the promotion; the
component findings still ship at their own severities.

Produce one register, worst first: id, severity, domain(s), title, evidence (`file:line`), the
verification status of its load-bearing claim, and the owning tool's verdict line. Where this
dossier revises an earlier one, carry a **retraction register**: every previously-shipped claim
since withdrawn, with the refuting evidence and one line on why the original reasoning was
persuasive, per `config/verification-doctrine.md` §5. Plus a **coverage line**: domains run, domains N-A with the reason,
and the toolchain gap `sc-security-audit` reported. Unrun is never rendered as clean.

## 4. The canvas

One published Artifact, the single deliverable this skill exists to produce. Load the
`artifact-design` skill before writing it, and `artifact-diagramming` for the data-flow diagram.

Structure: header (repo, SHA, posture, date, coverage), an executive summary a non-engineer can
act on, the compound-risk chains, the full register worst-first, the data-flow diagram and
classification table, and the per-domain verdicts with what each covered.

**The publish gate is fail-closed, and it binds harder here than anywhere else in the fleet.** This
one page carries the code findings, the infrastructure posture, the secret locations and the map of
exactly where the personal data sits. It is the most complete attack plan the toolkit can generate
about a system.

So: **write the local file first, always. Publish only after
[`sc-nda-check`](../sc-nda-check/SKILL.md) returns PASS for the manifest's declared surface.**
Undeclared surface means `public`, the most restrictive. No pass, no publish, and say plainly that
the canvas was withheld and why. Never waive this for convenience, and never publish a canvas
whose contents you have not read in full.

## 5. Verdict

```
VERDICT: <repo-key> <b> blocker, <m> major, <n> minor (<d>/<t> domains run, canvas <published|withheld|local>)
```

## 6. Boundaries

- **Aggregates, never re-derives.** Every finding traces to an owning tool. A finding this skill
  cannot attribute is a bug in this skill.
- **Raises severity only through correlation**, and only with the chain shown. It never lowers one.
- **No remediation here.** Fixes belong to the owning tool, and land through
  [`sc-open-pr`](../sc-open-pr/SKILL.md).
- **No dynamic testing.** Nothing in this chain touches a running system. Dynamic testing needs its
  own recorded authorisation, scope and target environment, which this skill does not grant.
