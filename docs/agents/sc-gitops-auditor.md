# sc-gitops-auditor

Audits ONE git repository against its gitops tier and returns a structured, machine-parseable verdict — the per-repo judge the fleet audit fans out.

## When to use

When the `sc-gitops-audit` skill fans out across the repo registry (one auditor per repo, in parallel), or when a single repo needs a tier-compliance read. The skill aggregates; the agent judges exactly one pinned repo and nothing else.

## Tools

Read, Glob, Grep, Bash

## Model

inherit

## Reads

One pinned `<repo-root>` (local path) or GitHub `<slug>`. Reads the repo's git config (hooks, signing, tier), its working tree (`.github/`, `.gitignore`, repo files, workflows), `gitleaks` output, and server-side state via `gh` (branch protection/rulesets; on public, also secret scanning). The tier registry is `~/.claude/config/gitops-tiers.json`; paths resolve via `~/.claude/config/projects.json`.

## Returns

Concise prose grouped by tier section — PASS/FAIL/N-A per check with a one-line reason and severity — and a final machine-parseable `VERDICT: <repo-key> …` line the calling skill aggregates. Read-only — it reports gaps, it never fixes them.

## Invoked by

`sc-gitops-audit` (§6 fleet mode), which enumerates the registry, fans out one auditor per repo, and aggregates the verdicts.

## Key rules / guardrails

- Report only what you can verify; never PASS a security control you have not observed. When a check is indeterminable from where you stand, say `N-A — could not verify (<why>)`, never PASS.
- A false PASS on signing, secret scanning, branch protection, or the NDA token scan is worse than an unsure FAIL.
- Signing is checked as an artefact as well as a setting: `commit.gpgsign` and `tag.gpgSign` say what *would* be signed, `git tag -v` on the newest release tag says what *is*. Older non-verifying tags are a counted backlog, never a failure, because re-signing a published tag is a release decision about consumers who already pin it.
- Audit exactly the one pinned repo; never wander into another. Exempt repos are those listed in the registry `exempt` array, not everything under `~/projects/personal/*`.
- Quote the exact config value or file path observed (e.g. `core.hooksPath=…`, `%G? = N`). Don't propose multi-step fixes — that is the skill's job.

Source: ../../agents/sc-gitops-auditor.md
