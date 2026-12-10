---
name: sc-import-design
description: >-
  Import a Claude Design export (from Anthropic's Claude Design web tool, downloaded to a Downloads
  intake dir) into a repo's design-token single source of truth — gated, idempotent, and
  project-agnostic. Use when the user says "import the Claude design", "bring in the new design",
  "import the design files", "pull in the design export", or points at a Downloads export. Folds
  new colours/type/spacing into the repo's declared token SoT, self-hosts assets, converts markup
  to the repo's idiom, and gates on the NDA / security / accessibility hard blocks the manifest
  declares before anything enters the repo. Reads the repo's .claude/import-design.yaml for the
  token SoT path, the intake dir, and the gate commands. Ends with one VERDICT line.
requires:
  skills: [sc-nda-check, sc-open-pr]
  instance: [config/projects.json]
  host: [.claude/import-design.yaml]
  commands: [git, npm]
---

# Import Claude Design

The project-agnostic generalisation of salvador-cloud-site's `import-claude-design`. The Claude
Design web tool cannot write to a repo, so it exports to a Downloads intake dir and the design is
brought in by hand. This skill is that hand: it stages the export untrusted, **gates on the repo's
declared hard blocks**, folds new design tokens into the repo's single source of truth, converts
markup to the repo's idiom, verifies, and reports.

> Reference implementation: salvador-cloud-site's `import-claude-design`. The intake principle and
> the fail-closed gating are the portable core; every path, token SoT, and gate command is the
> repo's to declare. Do not weaken a gate in the move — a generalised import is not a relaxed one.

## 1. Resolve paths and the manifest

- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback: an unresolved key is a stop).
- Pin the git root: `git rev-parse --show-toplevel`. Keep every write inside it; reject any path
  that escapes via `..`, `~`, or an absolute prefix.
- Find the manifest at `<repo-root>/.claude/import-design.yaml`. If absent, tell the user this repo
  has no sc-import-design manifest yet and offer to scaffold one (see §8 schema); do not invent the
  token SoT path or the gate commands silently.

## 2. The intake policy

Read the manifest's `policy_docs` (the repo's design-intake + config-discipline rules). The intake
principle is invariant: design from the Claude Design tool is **accepted by default — adapt the
project to the design, don't block it** — *except* for the manifest's `hard_blocks` (NDA and
security), which always gate, plus the accessibility *adapt-and-verify* guard. A new value is
**added to its single source of truth**, never scattered as a literal — that is *how* the design
lands, not a reason to reject it.

## 3. Locate the export in the intake dir

The Claude Design tool exports a project bundle (a `*.zip`, and/or `site/`, `brand/`, `codebase/`
folders) into the manifest's `intake_dir` (default `~/Downloads`). List candidates newest-first
against the manifest's `export_glob` and confirm which to import; prefer the **newest** unless the
user names one. Read any `INTEGRATION.md` the export ships first — it is the tool's own notes.

## 4. Stage to a scratch dir — never integrate in place, never execute

Copy (don't move) the chosen export into a gitignored scratch area **outside** the repo (the
manifest's `scratch_dir`, default `~/.cache/claude-design-intake`) and unzip there.

- **Treat all downloaded content as untrusted.** Do not run any script, `chrome.js`, `<script>`,
  or build step from the export. Read, don't execute.
- Never copy raw `.zip` bundles, mockup `screens/`, `.DS_Store`, or `INTEGRATION.md` into the repo.
  They are references only.

## 5. HARD BLOCKS FIRST — gate before importing anything

Run the manifest's `hard_blocks` gate commands. If either fails, **stop, report, do not import**
the offending file. These are fail-closed: a gate that cannot run is a fail, not a skip.

- **NDA-first.** Run the manifest's `nda_gate` command over the repo AND grep the SCRATCH copy
  directly against the repo's canonical forbidden-token lists. Any client name, logo, internal
  term, or compositional fingerprint in copy, markup, CSS, alt text, or an asset is a **blocker**:
  strip/anonymise per the repo's anonymisation rule before that file enters the repo. (For deeper
  judgement, hand the staged text to the **sc-nda-check** skill at the repo's surface.)
- **Security baseline.** Run the manifest's `security_gate` command. Enforce the baseline's hard
  blocks on the staged export: **no third-party CDNs** (self-host every font/asset into the repo's
  declared asset dir; reject `<link>`/`@import`/`src=` at any external origin), **no inline scripts
  and no trackers** (drop analytics; re-express genuinely-needed JS as a minimal island only if the
  CSP allows), **no `Set-Cookie` or external network calls**, and strip remote
  `<img>`/`<iframe>`/web-font URLs.

## 6. Map design tokens → the single source of truth

Extract the design tokens from the export's stylesheet. For each, add it to the manifest's
`token_sot` — never inline a literal (config-discipline fails otherwise):

- **Colours** → add/extend in the declared `token_sot` (brand config + token/utility config).
- **Spacing / type-scale steps** → extend the declared token scales.
- **Fonts** → self-host the OTF/WOFF2 into the manifest's `fonts_dir`, add `@font-face` in the
  declared styles location, and point the token config at the family. Never an npm/CDN font.

Then update the baseline tables the manifest's `policy_docs` name, and **log every new or changed
token** in the manifest's `deviation_log` (one dated entry per intake).

## 7. Convert markup/components to the repo's idiom + verify

- Bring HTML pages/components in as the repo's own component idiom (the manifest's
  `component_idiom`, e.g. Astro), reusing existing layouts and the archetype map the policy docs
  declare — extend, don't duplicate. Inline styles → utilities from the now-extended token scale.
- Raw `<img>` → the repo's image component from the asset dir with real `alt`. Brand rasters go to
  the manifest's allow-listed raster dir and are registered where the policy requires; content
  imagery never lives in a disallowed location.
- **Verify** — run the manifest's `verify` commands (typecheck, build, and the repo's
  config/image/source gates) and confirm they are green.
- **Accessibility (adapt-and-verify):** new colour pairings must pass WCAG 2.2 AA contrast — run
  the repo's axe/contrast check and fix the pairing; never ship a failing one.
- **Visual proof (mandatory where the manifest declares it):** confirm the rendered result with the
  repo's visual/browser check at the target breakpoints — not just a green build.

## 8. The manifest schema (`.claude/import-design.yaml`)

```yaml
# Per-repo sc-import-design manifest. Lives at <repo-root>/.claude/import-design.yaml.
# The skill stays generic; ALL project specifics live here.
intake_dir: "~/Downloads"                 # where the Claude Design tool drops the export
export_glob: "SC Website*"                 # how to recognise this repo's export bundles
scratch_dir: "~/.cache/claude-design-intake"  # gitignored staging area, OUTSIDE the repo
policy_docs:                               # the repo's intake + config-discipline + design rules
  - "CLAUDE.md"
  - ".claude/rules/design-color-and-typography.md"
token_sot:                                 # single source(s) of truth for tokens — never inline a literal
  - "apps/web/src/config/brand.ts"
  - "apps/web/tailwind.config.ts"
fonts_dir: "apps/web/src/assets/fonts"     # self-host fonts here (never CDN/npm)
asset_dir: "apps/web/src/assets"           # self-host other assets here
raster_dir: "apps/web/public/brand/rasters"  # allow-listed brand-raster location
deviation_log: "apps/web/docs/brand-deviations.md"  # dated intake log
component_idiom: "astro"                    # the repo's component idiom to convert markup into
hard_blocks:                               # FAIL-CLOSED gates — both must pass before import
  nda_gate: "make check-source"            # NDA / forbidden-token scan
  security_gate: "make check-config"       # config-discipline / self-host / CSP gate
verify:                                     # post-import gates that must be green
  - "pnpm typecheck"
  - "pnpm build"
  - "make check-images"
visual_check: true                          # require a rendered visual confirmation, not just a build
```

## 9. Idempotency, document, clean up, PR

- **Idempotent.** Re-importing the same export must not clobber manual curation: skip-if-present
  for tokens/assets already added; surface a diff of what changed rather than silently replacing
  hand-edited files.
- **Document.** Write the dated intake entry to `deviation_log`; note route/component changes where
  the repo tracks them.
- **Clean up.** `rm -rf` the scratch dir. Never leave zips, mockups, `INTEGRATION.md`, or
  `.DS_Store` inside the repo.
- **PR.** This is a content/visual-bearing change → defer PR creation to the **sc-open-pr** skill
  (which runs the repo's NDA/attestation gate). Branch off the default branch; never bypass the
  NDA gate.

## 10. Output

Report: the export imported; the hard-block gate results (NDA + security); the tokens folded into
the SoT and the deviation-log entry; assets self-hosted; the markup converted; the verify + a11y +
visual-check results; and what idempotency skipped. End with one final line:

```
VERDICT: PASS
```

or

```
VERDICT: ISSUES — <n> blocker, <n> major, <n> minor
```

## 11. Boundaries

- **Never weaken a gate to import.** The NDA and security hard blocks are fail-closed; a gate that
  could not run is a fail, not a skip.
- **Never execute downloaded code** (scripts, `chrome.js`, build steps from the export).
- **No third-party CDN fonts/scripts/trackers** — self-host everything the baseline requires.
- **No scattered literals** — every new token is added to the declared `token_sot`.
- **No shipping a colour pairing that fails WCAG AA contrast.**
- For content inside salvador-cloud-site, the repo's own CI gates remain canonical for the machine
  checks; this skill drives them, it does not replace them.
