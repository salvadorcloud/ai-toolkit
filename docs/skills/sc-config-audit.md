# sc-config-audit

Audit a repository's config and secrets hygiene against the universal project-agnostic tooling rule, and report or fix the gaps — the config-hygiene sibling of sc-gitops-audit.

## When to use / trigger

"config audit", "check config hygiene", "audit secrets placement", "are secrets in the right place", "any hardcoded paths", "config-audit", "audit all repos' config", `--all`, or after adding tooling that reads config or secrets.

## Reads

- The shared linter `~/.claude/gitops/lib/check-hardcoding.sh` (hardcoded paths + secret placement), the per-repo `.claude/hardcoding-allow`, `~/.claude/config/secrets-registry.yaml`, `~/.claude/config/projects.json`, and the repo's `.claude/<tool>.yaml` manifests + gitignore.
- The gitops tier (`git config gitops.tier` / `gitops-tiers.json`) — sets path-finding severity.

## Writes

- Nothing by default (report-only). On `--fix`: scaffolds missing manifests from templates, appends gitignore patterns, creates `.example` templates, and moves a mis-placed secret via `sc-secret` (replacing the in-file value with a lookup). Versioned-file changes land via **sc-open-pr**; never commits to `main`. Never rotates or rewrites history (recommends both in the report).

## Calls / called by

- Spawns **sc-config-auditor** (single-repo judgment; one per registry repo in fleet mode `--all`).
- Runs `check-hardcoding.sh`; reaches secrets only through `sc-secret`; lands fixes through **sc-open-pr**.

## Key rules / guardrails

- Checks C1-C8: hardcoding, secrets placement, manifest coverage, gitignore + `.example` parity, no guessed fallback, projects.json integrity, registry parity.
- A tracked or mis-placed secret is a blocker; secret-content entropy stays with gitleaks (no overlap).
- Never autonomously rotate or rewrite history; untracking is reversible and may be done on `--fix`.
- Secrets are touched only via `sc-secret`; PR-only for versioned files.

## Invocation

`/sc-config-audit` (audit, default) · `/sc-config-audit --fix` · `/sc-config-audit --all` (fleet)

Source: ../../skills/sc-config-audit/SKILL.md
