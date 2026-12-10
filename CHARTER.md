# Charter

What this repository is for, stated as goals we can be held to. Every goal carries a status:

- **Enforced** - machinery exists and gates. Breaking it fails a check.
- **Partial** - machinery exists but does not yet gate, or does not yet work off this machine.
- **Planned** - agreed and specified, not yet built.

A goal is never marked Enforced because it ought to be. The status column is what stops a
charter becoming aspirational fiction, so it is maintained as honestly as the code.

Decisions that shaped these goals are in [docs/decisions/log.md](docs/decisions/log.md).

---

## 1. Single source of truth and portability

**G1. One canonical home for the principles, rules and automations.** Stated once, referred to
everywhere, never restated. *Enforced.*

**G2. It replaces, it does not duplicate.** `mac_dot_files/claude/` becomes a consumer. There is
never a moment where two repositories define the same rule. *Enforced: the cutover happened,
and `scripts/check-boundary.sh` holds it, the overlay's 16 tracked files share no path with this
repository, and every one is declared in `instance-manifest.yaml`. Both halves are checked, so
the claim can fail rather than merely be believed.*

**G3. Portable off this machine.** Usable in a repository unrelated to these dotfiles, on
another machine, in CI owned by someone else. *Enforced: the gates run in `book-builder`'s CI on
a GitHub runner, from the vendored copy, with none of the author's local configuration.*

**G4. Zero personal, client or NDA data, ever, including in history.** So publishing stays a
one-step human decision. *Enforced: `scripts/check-public-ready.sh`.*

**G5. Versioned and pinned; upgrades explicit.** A consuming repository records exactly which
version it runs, and an upgrade is a reviewable diff. *Enforced: lockfile plus `sct vendor`.*

**G6. The fleet stays current without anyone remembering.** Scheduled sweep, one pull request per
repository. *Enforced: a weekly cron runs `sct sweep`, which reports coverage and
what is behind the newest release. It prepares nothing and pushes nothing: the operator runs the
adoption when the report says something is behind, so autonomy stays in the noticing.*

**G7. Principles ship with their enforcement.** Every rule names the hook, script or agent that
enforces it, or is explicitly labelled advisory. *Enforced: this status column and
`docs/conventions.md`.*

**G8. It governs itself.** Held to its own public tier from the first commit. *Enforced.*

**G9. Presentable to a third party.** A licence, a README that orients in a minute, no
dependence on knowing its author's history. *Enforced.*

**G10. The cutover breaks nothing.** Sessions keep working throughout; ordered preconditions and
a backup precede it. *Enforced: the cutover happened. `~/.claude` is the merge-point layout, each
skill and agent a link into this repository, and sessions have run on it since without
interruption. The tag simply outlived the work it described.*

## 2. Documentation

**G11. The docs standard is this repository's own law, and it is the first fully compliant
citizen.** *Enforced: `config/docs/standard.md` plus `config/docs/check-docs.py`.*

**G12. Documentation cannot drift, because drift fails the build.** The docs gate runs on every
pull request, not when someone remembers. *Enforced: CI.*

**G13. Machine-enforced parity between what exists and what is documented.** Every skill and
agent has a page; every page has a live source; each reference index lists the exact current
set. *Enforced.*

**G14. Freshness is recorded by git, not by hand.** No "last updated" stamps. Behaviour changes
update their docs in the same pull request. Outside-world claims carry "as of <month year>".
*Enforced: the stamp ban is
checked, and `scripts/check-doc-sync.sh` holds the same-PR half against the parity mapping the
docs standard already declares. It blocks when a source's name or description changed without its
reference doc, because those cannot disagree and both be right, and warns when the body changed
substantively, because there a gate cannot tell a behaviour change from a rewritten example.*

**G15. Docs describe, source defines.** When they disagree the docs are wrong. *Enforced:
`scripts/check-docs.sh` resolves links between documents; `scripts/check-doc-claims.sh` holds the
claims documents make about the repository, so a path that moved, a subcommand that was renamed or
a file that was deleted cannot keep being asserted. It judges only spans that unambiguously claim
something, because a gate with false positives gets disabled. It found two on its first run, in
this file and in SECURITY.md.*

**G16. The docs are safe to publish before the repository is.** No internal hostnames, account
identifiers, client information, and never a real secret even as an example. *Enforced.*

## 3. Config, secrets and environment

**G17. Every repeated or meaningful value has exactly one source of truth.** A rename touches one
file. *Enforced: `check-single-source.sh` for the repository's own facts, which blocks when a
skill manifest contradicts the profile that owns them, and `check-hardcoding.sh` for paths and
secrets, with the qualification G18 carries.*

**G18. No hardcoded paths anywhere in tooling.** A location resolves at runtime from the path
registry or a declared environment variable. One that does not resolve is never guessed: the tool
stops and names what it needed, or degrades and says so where the dependency is optional.
*Partial: `gitops/lib/check-hardcoding.sh` blocks in this repository's CI, over every file. In the
shared pre-push hook it runs on every push and reports, refusing only where a repository has
opted in, until the promotion TK-120 announces. It was marked Enforced while the hook never called
it (TK-119), and the rule it enforced blessed a guessed path (TK-121).*

**G19. Secrets have one entry point and never touch git.** `sc-secret` is the only reader and
writer; the registry holds names, never values. *Enforced.*

**G20. Placement and content stay separate concerns.** The linter owns placement; gitleaks owns
entropy. Neither re-implements the other. *Enforced.*

**G21. Two-way parity between gitignored local layers and committed `.example` templates.**
*Enforced: `scripts/check-parity.sh` gates both directions, a template with no ignore rule and a
declared local-only path with no template.*

**G22. Environment variables are declared, typed, and read through one accessor.** Declared in
`.claude/env.yaml` before use; resolution is process environment, then `.env`, then the declared
default. *Enforced: `scripts/sc-env`.*

**G23. The gates run with no `~/.claude` present.** Degrading cleanly to the environment layer
rather than erroring. *Enforced: proven by the same CI run, which has no `~/.claude` at all.*

**G24. The instance contract is explicit and validated.** Every instance file ships a schema and
a template; a validator confirms an overlay satisfies it. *Enforced: `instance-manifest.yaml`
plus `sct validate --instance`.*

## 4. Structure, liveness and multi-session working

**G25. Multi-session working is a shipped capability with two selectable models.** Worktree per
session (default) and shared working directory (opt-in). *Partial: the worktree model ships as
`sct session start|list|end`, and a repository declaring the shared model is refused rather than
silently mishandled. The shared model's hooks (content-hash stale-read detection, edit leases,
scope claims, branch guard, composed pull request) are queued with their trigger.*

**G26. Advisory signals are rare by construction.** A guard that always speaks is a guard nobody
reads. *Enforced: guards are silent when clean.*

**G27. Guards fail closed to "ask", never to "allow", and say what to do next.** *Enforced.*

**G28. One canonical evidence and provenance vocabulary.** `[INTERNAL] [PUBLIC] [ASSUMPTION]
[UNVERIFIED]` plus `[NEEDS-SOURCE]`, with per-repo profiles selecting the subset. *Enforced:
TK-012, `config/evidence-vocabulary.md`.*

**G29. Liveness is part of the documentation doctrine.** Documents are created, reviewed, amended
and deleted in the same work that changes reality. Deletion is normal; supersession carries a
pointer; ageing claims are dated rather than removed. *Partial: register placement has a gate,
`scripts/check-registers.sh`, advisory until its outstanding count reaches zero (TK-130); the rest
of the doctrine is followed rather than gated.*

**G30. A governed-document profile exists, opt-in, never fleet-wide.** Front matter identity and
lifecycle fields, generated indexes, cross-reference graph, `--check` gate. *Planned: the register
part, an id and a status per entry, generated indexes and a check mode, ships under TK-130; front
matter and the cross-reference graph stay queued.*

**G31. Generators enumerate through `git ls-files`, never a filesystem walk.** *Enforced:
convention plus check.*

**G32. Every repository declares its boundary: what it holds, and what deliberately lives
elsewhere.** *Enforced: repo profile `boundaries`.*

**G33. Namespacing between fleet tools and project tools is a rule, not a habit.** *Enforced.*

**G34. A markdown-first source may publish to a system of record without becoming one.** Publish
paths are one-way and regenerable. *Planned.*

## 5. What a repository must declare

**G35. Every skill declares its required inputs as a machine-readable schema.** The keystone: it
makes onboarding, validation, failure, drift detection and coverage one implementation rather
than thirty. *Enforced: 27 schemas cover every fleet manifest read by a skill or an agent,
and `sct validate` names any that has none.*

**G36. One repo profile is the single declaration point; skill manifests hold only what is
skill-specific.** *Enforced: `schemas/repo-profile.schema.json`.*

**G37. The context the skills reason with travels with the repository, through a declared
precedence chain, recording which layer answered.** *Enforced: `sct resolve <key>` prints the
value and the layer that answered, so "which layer" is checkable rather than claimed.*

**G38. Repository identity and policy are machine-readable, not only prose.** *Enforced.*

**G39. Durable skill state has a declared home, generated kept apart from authored.** *Enforced:
the profile declares each, and `check-generated-state.sh` requires a generated file to say so, so
nobody hand-edits one and loses the edit to the next regeneration.*

**G40. One command onboards a repository and says what it could not infer.** *Enforced:
`sct init`.*

**G41. No skill improvises.** Scaffold and proceed where a safe default exists; halt where a
required field has none, naming the field and the file. *Enforced: TK-011, `sct validate`.*

**G42. Drift between a repository and its declarations is detected, not discovered.** *Enforced:
`sct audit` fails on a declared path that no longer resolves, and on tier disagreement between
the profile and git config.*

**G43. Fleet coverage is reported by the scheduled sweep.** *Enforced: the same weekly cron
reports which repositories are covered, which are behind a release, and, when the toolkit checkout
is on a feature branch, that the report reflects unmerged code.*

## 6. Self-sufficiency and best practice

**G44. It runs on its own contents plus a declared, minimal dependency contract.** Optional
dependencies degrade cleanly and say so. *Enforced: `sct doctor`.*

**G45. Core gates work offline, on another machine, under another account.** *Enforced:
`scripts/check-offline.sh` asserts statically that no gate invokes a network client, and the
gates already run in a host's CI under another account. The identity guard is the declared
exception and degrades rather than blocking.*

**G46. Every guard ships with a test proving both directions:** that it denies what it must, and
allows what it must. *Enforced: `tests/`.*

**G47. Versioning, changelog and deprecation are policy.** An autonomous version sweep is unsafe
without describable upgrades. *Enforced: `VERSION`, `CHANGELOG.md`, and `docs/deprecation.md`, which also governs promoting a
gate from advisory to blocking.*

## 7. Validation

**G48. Nothing is read unvalidated.** Manifests, profiles, lockfiles and registries are validated
against their schema at the boundary. *Enforced: `sct validate` checks every `.claude/*.yaml`
against its schema; every real manifest across the fleet validates clean.*

**G49. Generation and verification are the same code path.** Every generated artefact has a
`--check` mode that fails if a rebuild would change anything. *Enforced: the documentation
checker works this way, and `sct vendor --check` re-vendors to a temporary directory and
compares, so a hand-edited vendored file is caught rather than silently behaving differently
from the version its lockfile names.*

**G50. Verify against the repository; do not trust what a document claims about it.** Assertions
carry `file:line` evidence or they are findings. *Partial.*

**G51. Coverage is itself validated; an unvalidated surface is a finding.** *Enforced:
`scripts/check-coverage.sh` reports any tracked surface type that no gate claims.*

## 8. Re-assessment during execution

**G52. Plans re-verify their premises mid-flight, not only at design time.** *Partial: normative
in `config/execution-doctrine.md` section 1. Behavioural, so it is followed rather than gated.*

**G53. A bounded loop can exit sideways.** A finding surviving two rounds triggers a change of
approach, and escalation carries a proposed alternative rather than only a stop. *Partial: normative in `config/execution-doctrine.md`
section 2.*

**G54. Decisions, pivots and adopted proposals are append-only, identified, and survive the
session.** The log is append-only as a pair: an entry moves once, verbatim, between the live file
and its archive, and superseded decisions are marked with their reasoning, never deleted (TK-130).
*Enforced: `docs/decisions/log.md`, with a duplicate id blocked by `scripts/check-decision-ids.sh`
until `scripts/check-registers.sh`, whose C3 and C5 judge ids across the pair, takes over at its
flip.*

**G55. A pivot re-runs the blast radius.** *Partial: normative in `config/execution-doctrine.md`
section 3.*

## 9. Efficiency, ambiguity and redundancy

**G56. Deterministic first; model tokens only where judgement is genuinely required.** A script
costs no tokens, so anything mechanically checkable is a script and reviewer agents are reserved
for judgement. This is what makes "validate everything" and "spend less" compatible rather than
opposed. *Enforced: design rule, applied throughout.*

**G57. Efficiency observation is standing above a size threshold, and never buys itself with
quality.** A proposal that weakens a reviewer, drops a grounding step or collapses a loop's exit
condition is out of scope, not a trade-off. *Enforced: `sct record append` emits the engagement
signal at `efficiency.observer_threshold_tool_calls`, so observation is standing rather than
remembered. Proposals are structured (`schemas/efficiency-proposal.schema.json`) so
`scripts/check-proposal.sh` can hold them to the rule: a proposal declaring its own quality cost
cannot be recommended for adoption, and the three out-of-scope shapes are reported where the
change text and the verdict disagree. Recording a rejected idea stays allowed; recommending one
does not.*

**G58. Runs emit a cost record, so optimisation is evidence-based.** *Enforced: `sct record
append` validates a record against its schema and appends it; `sct record summary` reports what
the records show and names the patterns worth acting on. A run below the declared threshold is
refused rather than filtered.*

**G59. Single ownership applies to the instructions themselves.** Every skill, agent and rule
file is checked for contradicting a fleet rule and for restating what another file owns. It pays
twice: correctness, and tokens, because these files are read on every run. *Enforced:
`scripts/check-instructions.sh` blocks here, where the restated rules are owned, and stays
advisory in a host until that repository opts in. It distinguishes using a term from restating
its rule, so its findings mean something.*

**G60. Context economy is a design constraint on every tool.** Load on demand by surface, pass a
slice not the whole map, return validated structures rather than prose to re-parse. *Enforced:
`scripts/check-context-budget.sh` measures every skill and agent against a per-file budget. An
honest proxy: a large file is not automatically wasteful, but it reliably catches the one that
doubled while nobody was looking, and that cost is paid on every run that loads it.*

## 10. Provenance and identity

**G61. Extraction is demand-driven.** Extract on the second project's need, never speculatively;
delete the project copy in the same change. *Enforced: TK-016, policy in `docs/conventions.md`.*

**G62. Git identity is declared per repository, not inherited by luck.** Account, email, signing
key, SSH alias and remote come from the repo profile. *Enforced: profile schema.*

**G63. No identity-bearing operation runs without verification, and a mismatch blocks.** Checked
before any commit, push, pull request or `gh` call, including the case where a concurrent session
has switched the globally shared active account underneath. *Enforced:
`hooks/identity-guard.sh` binds the active account to the repository being operated in, and
`scripts/forge-visibility.sh` covers the cross-repository case it cannot see: a `gh` command run
in one repository naming another. The forge answers "you cannot see this" and "this does not
exist" with the same 404, so the second gate resolves which by asking the other authenticated
accounts, without switching the active one. `sct forge` exposes it.*
