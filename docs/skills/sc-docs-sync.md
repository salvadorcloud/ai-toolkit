# sc-docs-sync

Documentation owner for any repo — keeps the structure baseline (root README + central docs folder), the `.claude/` skills/agents/rules reference mirror with a per-directory index in each, and the docs' validity in lockstep with reality, per the fleet standard at `~/.claude/config/docs/standard.md`.

## When to use / trigger

"sync the docs", "sc-docs-sync", "update the docs for the skills/agents", "regenerate the skill/agent reference pages", "the docs are out of date with .claude/", "audit the docs", "docs audit", "check the docs are accurate / up to date / safe", "audit all repos' docs", `--all`, or after any skill, agent, or behaviour change.

## Reads

- Optional `.claude/docs-sync.yaml` manifest (docs root, reference root, required pages, exclusions, `semantic_nda`, parity/diagram check commands).
- The fleet standard and templates at `~/.claude/config/docs/`; the tier and scanner path from `~/.claude/config/gitops-tiers.json` (tier never comes from the manifest).
- The skill `SKILL.md` and agent `.md` sources, the existing docs, and git history (currency signals).

## Writes

- Sync mode: scaffolded structure from templates (README, index, features-and-usage, architecture, security, conventions), per-item mirror pages for skills/agents/rules (create/update/delete), each populated reference subdirectory's `README.md` index, and any architecture/diagram pages — all landed via **sc-open-pr**, never committed to `main`. Audit modes write nothing.

## Calls / called by

- Spawns **sc-docs-auditor** (single-repo audit; one per registry repo in fleet mode `audit --all`).
- Delegates the semantic disclosure pass to **sc-nda-check** (surface `public`) on public-tier repos — skill-level only; fleet rows carry a "semantic NDA not run" caveat.
- Runs the manifest's `parity_check` if declared, else the shipped `~/.claude/config/docs/check-docs.py`; lands writes through **sc-open-pr**.

## Key rules / guardrails

- Three invariants: reference parity (every skill/agent/rule has a doc page, no orphans, per-directory index); structure baseline (README + index + features-and-usage, architecture, security, and an opt-in conventions page); validity (gate passes, accurate, current, tier-safe).
- Conventions and rules roll out opt-in/conditional: a missing conventions page is a minor advisory until a repo opts in; rules are mirrored only where a rules directory exists. This keeps an unmigrated fleet repo from freezing.
- Verify, don't trust: every path/command/count a doc asserts is checked against the source; git-date staleness is only a signal — content comparison decides drift.
- Deterministic token scan on every tier, fail closed; `exclude:` globs are still link-checked and token-scanned.
- Scaffolds fill only from verifiable repo sources; unknowns stay `TODO(docs-sync)` findings. Never auto-rename or delete a human-authored page (suggest a `required_pages` mapping instead).
- Docs describe; they never change behaviour. Bounded fix loop (cap 3, then escalate). Idempotent: a second consecutive run produces a zero diff.

## Invocation

`/sc-docs-sync` (sync, default) · `/sc-docs-sync audit` (read-only) · `/sc-docs-sync audit --all` (fleet)

Source: ../../skills/sc-docs-sync/SKILL.md
