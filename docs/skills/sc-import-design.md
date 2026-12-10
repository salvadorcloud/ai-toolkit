# sc-import-design

Import a Claude Design export from a Downloads intake dir into a repo's design-token single source of truth — gated, idempotent, and project-agnostic.

## When to use / trigger

"import the Claude design", "bring in the new design", "import the design files", "pull in the design export", or when the user points at a Downloads export bundle.

## Reads

- `.claude/import-design.yaml` manifest (token SoT, intake/scratch dirs, export glob, policy docs, fonts/asset/raster dirs, component idiom, hard-block + verify gate commands).
- The export bundle (staged untrusted to a scratch dir outside the repo) and the repo's policy docs.

## Writes

- New design tokens folded into the declared `token_sot`, self-hosted fonts/assets, converted components, a dated `deviation_log` entry. Defers the PR to sc-open-pr.

## Calls / called by

- Runs the manifest's `nda_gate` and `security_gate` (fail-closed hard blocks); may hand staged text to **sc-nda-check**.
- Defers PR creation to the **sc-open-pr** skill.

## Key rules / guardrails

- Never weaken a gate to import; NDA and security hard blocks are fail-closed.
- Never execute downloaded code (scripts, chrome.js, build steps from the export).
- No third-party CDN fonts/scripts/trackers — self-host everything; no scattered literals (every token to the SoT).
- No shipping a colour pairing that fails WCAG 2.2 AA contrast; idempotent re-import must not clobber manual curation.

## Invocation

`/sc-import-design`

Source: ../../skills/sc-import-design/SKILL.md
