# sc-docs-auditor

Audits ONE repository's documentation against the fleet docs standard and its docs-sync manifest, and returns severity-ranked findings plus a machine-parseable repo-key verdict — the per-repo judge the docs fleet audit fans out.

## When to use

When the `sc-docs-sync` skill fans out across the repo registry in fleet mode (one auditor per repo, in parallel), or when a single repo needs a read-only docs-quality judgment pass. The skill aggregates and owns the semantic NDA pass; the agent judges exactly one pinned repo and nothing else.

## Tools

Read, Glob, Grep, Bash

## Model

inherit

## Reads

One pinned `<repo-root>` (local path). Reads the repo's `.claude/docs-sync.yaml` (or the skill §12 defaults), its README and docs trees (enumerated via `git ls-files`, never into submodules), the standard at `~/.claude/config/docs/standard.md` (severity map §10 is canonical), the tier from git config / `~/.claude/config/gitops-tiers.json`, and the token scanner resolved from the registry's `defaults.forbidden_token_scanner`.

## Returns

Concise prose grouped by lens — the deterministic gate result (the repo's `parity_check` or the shipped checker, covering skills/agents/rules parity and per-directory indexes), structure/anatomy, accuracy (CONFIRMED/WRONG with `file:line`), currency, consistency, conventions-conformance (does the repo follow its own stated naming/project conventions), and the token scan — each finding severity-mapped, then a final machine-parseable `VERDICT: <repo-key> …` line (`PASS` / `ISSUES — …` / `N-A — …` / `EXEMPT — …`). Read-only — it reports gaps, it never fixes them.

## Invoked by

`sc-docs-sync` (`audit` single-repo, and §11 fleet mode `audit --all`, which enumerates the registry, fans out one auditor per local-path repo, and aggregates the verdict lines).

## Key rules / guardrails

- Report only what you verified; a false PASS on accuracy or sensitive data is worse than an uncertain FAIL. Indeterminable = `N-A — could not verify (<why>)`, never PASS.
- Deterministic token scan on every tier, fail closed (exit 2 or missing scanner = blocker). States explicitly that the semantic `sc-nda-check` pass is skill-level and was NOT run.
- Git-date staleness is a prioritisation signal; confirmed content drift = major, staleness alone = minor. Never demands "last updated" stamps.
- A required-page role satisfied under a different name yields a suggested manifest mapping, never a rename demand. A missing conventions page is a minor advisory until the repo opts in; rules are judged only where a rules directory exists.
- Docs lane only: gitops hygiene is `sc-gitops-auditor`'s lane. One pinned repo; never writes.

Source: ../../agents/sc-docs-auditor.md
