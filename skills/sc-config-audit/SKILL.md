---
name: sc-config-audit
description: >-
  Audit a repository's config and secrets hygiene against the universal project-agnostic
  tooling rule (claude/CLAUDE.md), and report or fix gaps. Use when the user says "config
  audit", "check config hygiene", "audit secrets placement", "are secrets in the right place",
  "any hardcoded paths", "config-audit", or after adding tooling that reads config or secrets.
  Checks hardcoded paths, tracked/mis-placed secrets, manifest coverage and schema validity,
  gitignore and .example parity, guessed fallbacks, projects.json integrity, and registry
  parity. Also audits the whole fleet ("audit all repos' config", "config fleet audit", `--all`)
  by fanning out one read-only sc-config-auditor agent per registry repo. Ends with one VERDICT
  line.
requires:
  skills: [sc-open-pr]
  agents: [sc-config-auditor]
  toolkit: [scripts/sc-secret]
  instance: [config/gitops-tiers.json, config/projects.json, config/secrets-registry.yaml]
  commands: [git, gitleaks]
  mentions_only: [sc-gitops-audit]
---

# sc-config-audit

Audit a repo against the universal config/secrets rule. Report-only by default; scaffold and
repair on `--fix`. This is the config-hygiene sibling of
[`sc-gitops-audit`](../sc-gitops-audit/SKILL.md): same dispatch shape, same fleet fan-out, same
VERDICT discipline. The hardcoding/secret-placement engine is the shared linter
`~/.claude/gitops/lib/check-hardcoding.sh`; the secret store is reached only through
`~/.claude/scripts/sc-secret`.

**Dispatch.** Default is **single-repo** (the current/named repo) — run §0–§2 inline. `--fix`
applies §3 repairs. `--all` ("audit all repos' config", "config fleet audit") runs **§4 fleet
mode**: fan out one read-only `sc-config-auditor` agent per registry repo and aggregate.

## 0. Resolve tier and config
- Pin the git root (`git rev-parse --show-toplevel`); operate only inside it. Resolve `${...}`
  via `~/.claude/config/projects.json` (no fallback: an unresolved key is a stop). Only a repo listed in
  (or matched by a glob in) the `exempt` array of `~/.claude/config/gitops-tiers.json` → EXEMPT,
  stop. `~/projects/personal/*` is not exempt by location.
- Read `git config gitops.tier` (public | private). The tier sets path-finding severity (§1 C1).

## 1. Checks
Run the shared linter once and map its output, then the structural checks:

- **C1 hardcoding** — `bash ~/.claude/gitops/lib/check-hardcoding.sh --root <root>`
  (paths WARN, secrets-placement BLOCK; `--paths-block` once the repo is clean). A macOS home
  path or a home-relative project path at any depth is a finding unless allowlisted in
  `<root>/.claude/hardcoding-allow`. On public tier an inherited home path is also a
  disclosure: report it as a **major** there, a **minor** on private tier. Report the pre-push
  mode as well (`git config gitops.hardcoding`: `warn`, `block` or `block-all`; unset is the
  default, see TK-120).
- **C2 secrets placement** — no tracked secret-shaped file (`.env`, `*.key`, `*.tfvars`,
  `id_*`, a file named `secret`, `secrets`, `token` or `client_secret*`, or one with any of the
  first three as its extension) and no literal secret assignment in a tracked shell source
  (the linter's shell-secret check). A hit is a **blocker**: the value belongs in `sc-secret`.
- **C3 manifest coverage** — every global skill the repo uses has its `.claude/<tool>.yaml`
  (or documented zero-config), and each parses against the skill's schema/template.
- **C4 gitignore coverage** — the local layers (`*.local.yaml`, `.env`, `secrets.local.yaml`,
  the global store) are gitignored.
- **C5 `.example` parity** — every gitignored local-layer file has a committed `.example`.
- **C6 no guessed fallback**: a location resolves from the registry or a declared variable. A
  home-relative project path offered as a fallback is a finding at any depth; an unresolved
  key is a stop.
- **C7 projects.json integrity** — every entry resolves; no resolved deep path is duplicated
  into another tool (it lives once under `paths.*`).
- **C8 registry parity** — every secret on disk (`~/.claude/secrets/**`) is named in
  `~/.claude/config/secrets-registry.yaml`, and the registry holds names only, never values.

## 2. Report
Group findings by check; map severity per the rule: tracked/mis-placed secret = **blocker**;
missing manifest/`.example`, an un-allowlisted hardcoded path on a clean-required repo,
registry drift = **major**; advisory path WARN, cosmetic = **minor**. End with the exact line:
`VERDICT: PASS` or `VERDICT: ISSUES — <n> blocker, <n> major, <n> minor`.

## 3. Fix (only on `--fix`)
- Scaffold a missing `<repo>/.claude/<tool>.yaml` from the skill's `manifest.template.yaml`
  (commented defaults), proceed on defaults, report.
- Append missing gitignore patterns; create missing `.example` templates from the live keys
  (names only).
- A secret found in a tracked file or wrong layer: move it via `sc-secret set`, replace the
  in-file value with an `sc-secret get` lookup, gitignore the old location, and report. **Never
  rotate or rewrite history autonomously** — recommend both in the report; they are user
  decisions (the value is already in git history until rotated).
- Route every change to a **versioned** file through [`sc-open-pr`](../sc-open-pr/SKILL.md);
  never commit to `main`. Changes to gitignored local files are direct writes, itemised in the
  report.
- Re-run the audit; report the new VERDICT.

## 4. Fleet mode (`--all`)
1. **Enumerate** every `repos` key in `~/.claude/config/gitops-tiers.json`, minus anything
   matched by `exempt`; resolve `${...}` via `projects.json`. Do not exclude
   `~/projects/personal/*` by location. Slug-only keys with no local
   checkout → `VERDICT: <slug> N-A — no local checkout mapped`.
2. **Fan out one read-only `sc-config-auditor` per repo, in parallel** (multiple Agent calls in
   one message). Each judges only its pinned repo and returns a `VERDICT: <repo-key> …` line.
3. **Aggregate, do not re-derive.** One fleet table: repo | tier | blocker | major | minor |
   headline, worst-first. Call out drift. Fixes stay per-repo and opt-in (offer `--fix` per
   repo, each through its own `sc-open-pr`).

End fleet mode with: `VERDICT: FLEET — <n> repos, <p> pass, <i> with issues (<b> blocker
total), <x> n-a/exempt`.

## 5. Boundaries
- **Placement and hardcoding only.** Secret-content entropy detection stays with gitleaks (the
  pre-push hook); this skill never re-implements it.
- **Never autonomously rotate or rewrite history.** Untracking is reversible and may be done on
  `--fix`; rotation and history purge are recommended in the report for the user to perform.
- **Secrets are touched only via `sc-secret`.** Never read or write a secret store directly.
- **PR-only for versioned files.** All fixes to tracked files land through `sc-open-pr`.
