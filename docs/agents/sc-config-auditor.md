# sc-config-auditor

Audits ONE repository's config and secrets hygiene against the universal project-agnostic tooling rule, and returns a structured, machine-parseable verdict — the per-repo judge the config fleet audit fans out.

## When to use

When the `sc-config-audit` skill fans out across the repo registry in fleet mode (one auditor per repo, in parallel), or when a single repo needs a config-hygiene read. The skill aggregates; the agent judges exactly one pinned repo.

## Tools

Read, Glob, Grep, Bash

## Model

inherit

## Reads

One pinned `<repo-root>` (local path). Runs the shared linter `~/.claude/gitops/lib/check-hardcoding.sh` via Bash, and reads the repo's `.claude/` manifests + gitignore, `~/.claude/config/secrets-registry.yaml`, and `~/.claude/config/projects.json`. Tier from git config / `gitops-tiers.json`. Never reads a secret value (placement, not content).

## Returns

Concise prose grouped by check (hardcoding + secret placement, manifest coverage, gitignore/`.example` parity, no guessed fallback, projects.json integrity, registry parity), each finding severity-mapped with `file:line` evidence, then a final machine-parseable `VERDICT: <repo-key> …` line (`PASS` / `ISSUES — …` / `N-A — …` / `EXEMPT — …`). Read-only — it reports gaps, it never fixes them.

## Invoked by

`sc-config-audit` (§4 fleet mode `--all`, which enumerates the registry, fans out one auditor per local-path repo, and aggregates the verdict lines).

## Key rules / guardrails

- Report only what you verified; a false PASS on secret placement is worse than an uncertain FAIL. Indeterminable = `N-A — could not verify (<why>)`, never PASS.
- A tracked or mis-placed secret is a blocker; secret-content entropy stays with gitleaks.
- Config/secrets lane only: gitops hygiene is `sc-gitops-auditor`'s lane, docs parity `sc-docs-auditor`'s.
- One pinned repo; never writes, rotates, or rewrites history; never reads a secret value.

Source: ../../agents/sc-config-auditor.md
