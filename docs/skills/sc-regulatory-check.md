# sc-regulatory-check

Validate the regulatory and legal-compliance claims in any draft against primary sources — the shared local mirror of primary texts first, then official portals — and maintain that mirror. Flags risk; it is not legal advice.

## When to use / trigger

"regulatory check", "check the regulatory claims", "validate against the regulation / GDPR / DORA / the AI Act", "regulatory review", "legal-compliance review", "refresh the regulatory sources", "update / verify the regulatory mirror", "add a regime to the mirror". Modes: `check` (default, audit), `refresh` / `verify` / `stamp` (mirror maintenance), `add-regime`.

## Reads

- `~/.claude/config/regulatory/` — the shared policy (`reference.md`), mirror index (`manifest.yaml`), and updater (`update-regulatory-sources.py`).
- Optional per-repo `.claude/regulatory-check.yaml` (mirror override, jurisdictions/regimes scope, extra reference dirs, reference register, findings dir/pattern, disclaimer). Zero-config works against the global mirror.
- The target content.

## Writes

- Nothing in audit mode (findings inline; optionally a findings file when the manifest names `findings_dir`). In build mode ("fix them"): only what findings call for. Maintenance modes write inside the mirror directory only.

## Calls / called by

- Spawns the **sc-regulatory** lens agent (one per document, parallel across documents) on the **sc-review-loop** conventions.
- The same lens runs inside **sc-content-review** (lens token `regulatory`) and book-builder's build/review loops; this skill is the standalone, any-content entry point.
- Reminds that shipping content still needs **sc-nda-check** for its surface.

## Key rules / guardrails

- Never weaken the sourcing rule: official-primary/guidance only, mirror first; an unverifiable regulatory claim is a finding, never a silent pass; generic web is never a basis.
- Uncertain version/jurisdiction ⇒ ask for the document and mark `[NEEDS OFFICIAL SOURCE — requested from user]`.
- The mirror only grows with primary texts; the manifest is committed state, the PDFs a rebuildable gitignored cache.
- Not legal advice; the standard disclaimer survives unchanged. Disclosure is a separate gate (sc-nda-check).

## Invocation

`/sc-regulatory-check`

Source: ../../skills/sc-regulatory-check/SKILL.md
