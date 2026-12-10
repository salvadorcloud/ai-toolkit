---
name: sc-regulatory-check
description: >-
  Validate the regulatory and legal-compliance claims in any draft (book chapter, web article,
  case study, pitch, policy, README) against primary sources — the local regulatory mirror first,
  then official portals — and maintain that mirror. Use when the user says "regulatory check",
  "check the regulatory claims", "validate against the regulation / GDPR / DORA / the AI Act",
  "is this regulatorily accurate", "regulatory review", "legal-compliance review", "refresh the
  regulatory sources", "update the regulatory mirror", "verify the regulatory mirror", or "add a
  regime to the mirror". Project-agnostic: reads the optional per-repo
  .claude/regulatory-check.yaml for scope and conventions, spawns the sc-regulatory lens agent,
  and ends with one VERDICT line. Flags risk; it is not legal advice.
requires:
  skills: [sc-nda-check, sc-review-loop]
  agents: [sc-regulatory]
  toolkit: [config/regulatory]
  instance: [config/projects.json]
  host: [.claude/regulatory-check.yaml]
  commands: [git, python3]
  mentions_only: [sc-book-build, sc-content-review, sc-promote-tool]
---

# Regulatory Check

The project-agnostic regulatory-validation entry point: the standalone counterpart of the
`sc-regulatory` reviewer lens, plus the maintenance interface for the shared mirror of primary
regulatory texts at `~/.claude/config/regulatory/`. Use it to check a draft's regulatory claims
before they ship, or to keep the mirror fresh. Inside an orchestrated review (sc-content-review,
sc-book-build) the lens runs automatically; this skill is the direct, any-content path.

> Reference implementation: book-builder's regulatory stack (`regulatory-sources/` mirror,
> `shared/regulatory-reference.md`, `book-legal-compliance-reviewer`), promoted via
> sc-promote-tool. Do not diverge from the sc-review-loop severity ladder, VERDICT line format,
> or the source-priority hierarchy in `~/.claude/config/regulatory/reference.md`.

## 1. Resolve paths, the mirror, and the manifest

- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop).
- The shared policy and mirror live at `~/.claude/config/regulatory/`: `reference.md` (regime
  map, source-priority hierarchy, reviewer obligations), `manifest.yaml` (the mirror index), and
  `update-regulatory-sources.py` (the updater).
- If working inside a git repo, pin its root (`git rev-parse --show-toplevel`) and look for the
  optional per-repo manifest at `<repo-root>/.claude/regulatory-check.yaml` (§5 schema). **Zero
  config must work:** if the manifest is absent, proceed with the defaults (global mirror, full
  regime scope, findings reported inline) and mention that a manifest can narrow scope — offer
  to scaffold one only if the user wants repo-specific conventions. Never invent manifest values
  silently.
- The effective mirror is the manifest's `mirror:` (resolved relative to the repo root) or the
  global one. Reject any manifest path that escapes the repo root via `..`, `~`, or an absolute
  prefix — except the literal default `~/.claude/config/regulatory`.

## 2. Pick the mode

- **check** (default) — validate the regulatory claims in the given content.
- **refresh | verify | stamp** — mirror maintenance, mapped to the updater's modes (§4).
- **add-regime** — extend the mirror with a new primary text (§4).

Take the mode from the user's wording ("refresh the sources" vs "check this chapter").

## 3. The check (default mode)

1. Take the target content (file path(s) or pasted draft) from the user. Note the declared
   disclosure surface if one is stated; regulatory checking is surface-independent, but remind
   the user that anything leaving the machine still needs `sc-nda-check` for its surface.
2. Run the mirror's offline gate first: `python3 <mirror>/update-regulatory-sources.py --check`.
   A stale or broken mirror does not block the review — the lens falls back to official online
   sources — but report it and suggest a refresh.
3. Spawn the **sc-regulatory** agent with: the content (or paths), the effective mirror path,
   and the manifest context (regimes/jurisdictions scope, `extra_reference_dirs`,
   `reference_register`, `disclaimer` override). One agent per document; independent documents
   in parallel.
4. Collect the agent's findings (sc-review-loop format: severity, location quote, description,
   correct position with source and "as of" date, concrete fix) and its `VERDICT:` line.
5. This skill is **audit-mode by default**: report findings, do not rewrite. If the user asks
   for fixes ("fix them", build mode), apply ONLY what the findings call for — corrected
   citations with their sources, softened advice-like wording, disclaimer insertions — then
   re-run the lens focused on the changed passages. Cap at 3 rounds, then escalate with the open
   findings verbatim (sc-review-loop rules).
6. If the manifest names a `findings_dir`, write the findings file there using its
   `findings_pattern`; otherwise report inline only.

## 4. Mirror maintenance modes

Run from the mirror directory (the script resolves its own location; PyYAML required):

| Mode | Command | Notes |
|---|---|---|
| refresh | `python3 update-regulatory-sources.py` | Headless re-download where possible; report `needs_browser_refresh` items (EUR-Lex WAF) with the connected-browser steps from the mirror README, and `manual` items to refresh by hand. |
| verify | `… --verify` | Offline integrity (files present, sha256 match). CI-safe. |
| check | `… --check` | Integrity + staleness vs `max_age_days`. |
| stamp | `… --stamp` | Recompute hashes/pages after hand-placing a file. |

**add-regime:** create `<mirror>/<slug>/`, place the official PDF, add the `documents:` entry to
`manifest.yaml` (slug, title, jurisdiction, `official_page`, artifacts with `kind`/`path`/
`method`/`celex`-or-`url`/`as_of`/`preferred`), then run `--stamp`. Only official/primary texts
enter the mirror — never secondary analysis. The manifest is the committed source of truth; the
PDFs are a gitignored, rebuildable cache (see the mirror README).

## 5. The manifest schema (`.claude/regulatory-check.yaml`)

```yaml
# Per-repo sc-regulatory-check manifest. OPTIONAL — all keys have defaults; the skill and the
# sc-regulatory lens work zero-config against the global mirror. Lives at
# <repo-root>/.claude/regulatory-check.yaml. Orchestrators (sc-content-review, sc-book-build)
# pass these values to the sc-regulatory lens as manifest context.

mirror: ~/.claude/config/regulatory   # mirror dir containing manifest.yaml. Default: the global
                                      # mirror. A repo carrying its own primary texts points here
                                      # (e.g. book-builder: regulatory-sources).
jurisdictions: [UK, EU]               # default scope; claims outside it are still checked but
                                      # flagged as outside the maintained scope.
regimes: []                           # optional narrowing to named regimes (mirror slugs or
                                      # reference.md names). Empty = all regimes in scope.
extra_reference_dirs: []              # repo-local primary texts to consult after the mirror
                                      # (e.g. "books/{slug}/references").
reference_register: ~                 # file where source tiers and open source-gaps are logged
                                      # (e.g. a dependency map). Default: none — gaps are
                                      # reported in findings only.
findings_dir: ~                       # where to persist findings files. Default: inline only.
findings_pattern: "regulatory-{unit}.md"  # filename convention inside findings_dir.
disclaimer: ~                         # override of the standard disclaimer text in
                                      # reference.md. Default: use the standard one.
```

## 6. Output

Report: the mode; the effective mirror and its freshness-gate result; the scope applied
(manifest or defaults); per-document findings with severities and sources; what was fixed per
round (build mode) or the full findings list (audit mode); and any `[NEEDS OFFICIAL SOURCE]`
items routed to the user. End with exactly one machine-parseable line — for check mode the
lens verdict over all documents:

`VERDICT: PASS` or `VERDICT: ISSUES — <n> blocker, <n> major, <n> minor`

For maintenance modes: `VERDICT: PASS` (mirror fresh/intact, or refresh completed with no
errors) or `VERDICT: ISSUES — <summary>` (integrity failures, stale documents, browser-refresh
items outstanding).

## 7. Boundaries

- **Not legal advice.** This skill checks the accuracy, currency, and framing of regulatory
  claims; it never advises what the user (or their reader) must do. The standard disclaimer
  survives generalisation unchanged.
- **Never weaken the sourcing rule.** Official-primary or official-guidance only; mirror first;
  a regulatory claim that cannot be verified is a finding, never a silent pass. Generic web is
  never a basis.
- **Don't guess at regimes or versions.** Uncertain version/jurisdiction ⇒ ask for the document
  and mark `[NEEDS OFFICIAL SOURCE — requested from user]`.
- **The mirror only grows with primary texts.** No secondary analysis, no copies of project
  content. Grow it via add-regime so the next project benefits.
- **Disclosure is a separate gate.** Content leaving the machine still passes `sc-nda-check`
  for its surface; this skill never substitutes for it.
- **Repo writes stay inside the repo.** Findings files and manifest scaffolds are written only
  under the pinned repo root; the only writes outside it are mirror maintenance inside the
  mirror directory itself.
