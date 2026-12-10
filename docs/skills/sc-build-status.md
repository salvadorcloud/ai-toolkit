# sc-build-status

Read-only diagnostic that reports the build and review state of any structured multi-unit project — per-unit status, lens pass/fail, claims/ledger health, coverage gaps, and open flags.

## When to use / trigger

"build status", "sc-build-status", "where does this stand", "status report", "show me the per-chapter / per-unit state", "what's left to do", "which units are blocked".

## Reads

- `.claude/build-status.yaml` manifest (units glob, status/review/flags fields, optional ledger, coverage source, next-action tool names).
- The per-unit status sources, optional project file, ledger, and coverage outline.

## Writes

- Nothing. It is purely diagnostic and never edits, never reconciles stale bookkeeping (it reports the discrepancy instead).

## Calls / called by

- Spawns no agents. Its "next actions" hints point at the manifest's declared follow-on tools (e.g. **sc-book-build**, **sc-chapter-write**, **sc-content-review**).

## Key rules / guardrails

- Purely diagnostic — makes no edits, ever; surfaces stale bookkeeping as a finding.
- Single-repo, pinned to one git root; reads only inside it.
- Manifest-driven, not book-shaped: uses the declared field names and unit word.
- No invented sources: omit ledger/coverage sections the repo does not declare.

## Invocation

`/sc-build-status`

Source: ../../skills/sc-build-status/SKILL.md
