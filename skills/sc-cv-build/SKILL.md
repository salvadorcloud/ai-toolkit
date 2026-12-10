---
name: sc-cv-build
description: >-
  Build, edit, review, or export a candidate's job-application package from a structured source —
  ATS CV, executive CV, references, cover letter, or whatever document set the repo declares.
  Use this whenever the user wants to change, rebuild, regenerate, review, export, or ATS-check
  any document in an application package: edit a section, add or reword a role or skill, fix a
  date, adjust the summary, tailor the cover letter for a company, produce a .docx or .pdf, or
  sanity-check ATS-readiness — even if they don't name this skill or say "cv-build". The engine
  (build/edit/review/export a defensible application package from a structured source) is generic;
  the candidate identity, document set, source layout, build commands, and editorial rules all
  come from the repo's .claude/cv-build.yaml manifest. Ends with one VERDICT line.
requires:
  skills: [sc-content-review, sc-nda-check]
  instance: [config/facts/engagements.yaml, config/projects.json]
  host: [.claude/cv-build.yaml, .claude/content-review.yaml]
  commands: [git]
---

# CV Build

The project-agnostic **sc-cv-build** orchestrator: build, edit, review, and export a defensible
job-application package from a structured source. The *engine* is generic — keep a machine
document (ATS-safe) and a human document set (executive CV plus its companions) consistent,
parser-correct, and defensible, generated from source and never hand-edited. Everything
project-specific — the candidate, the document set, the source layout, the build/export commands,
the editorial rules, the verification gates — is declared in the repo's
`.claude/cv-build.yaml` manifest.

> Reference implementation: career_builder's original `cv-build` skill. This generalises it; the
> career_builder manifest (`.claude/cv-build.yaml`) reproduces the original behaviour exactly
> (candidate, document set and build pipeline all named by that manifest: the ATS + Executive + References + Cover Letter set, the
> `npm run …` pipeline). Do not diverge from the sc-content-review / sc-nda-check gates it calls.

## The one invariant that survives every move

**Every claim must survive an interview. Never fabricate.** No invented credential, role, metric,
date, or relationship — not to fill an ATS hard-filter, not to strengthen a bullet, not ever. A
gap (a missing certification, an absent qualification) is flagged honestly, never papered over.
This holds regardless of what the manifest says; the manifest configures *what* is built, never
*whether* claims must be true.

## 1. Resolve paths and the manifest

- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop). Never paste a resolved path into another file.
- Pin the git root: `git rev-parse --show-toplevel`. All source edits and build outputs stay
  inside it; reject any path that escapes via `..`, `~`, or an absolute prefix.
- Find the manifest at `<repo-root>/.claude/cv-build.yaml`. If absent, tell the user this repo has
  no sc-cv-build manifest yet and offer to scaffold one (see §8 schema). Never invent the
  candidate, document set, or commands silently.
- From the manifest read: the `candidate` identity, the `documents` set (each with its source,
  output name, length, audience, and build step), the `commands` map, the `versioning` scheme,
  the `editorial` rules, and the `verification` gates.

## 2. Identify the document and the action

- Take the target document(s) and the action (edit / rebuild / review / export / ATS-check) from
  the user. Match the target against each `documents.<id>` entry's source path or its declared
  aliases. If the user says "the CV" without qualifying, follow the manifest's `default_document`
  rule (e.g. the executive package for a person, the ATS document for a portal); if none is
  declared, ask which.
- Never edit a generated output (the `export/` dir or whatever `output_dir` names) — it is
  regenerated. Edit only the declared `source` of a document.

## 3. Edit at the source, keep the document set in agreement

- Edit the relevant `documents.<id>.source` file, honouring its format rule from the manifest
  (e.g. ATS tuple lines `**Label:** value`, single-line date ranges, strand grouping — whatever
  the manifest's `editorial` block declares). Do not pad a section that does not genuinely exist.
- **Cross-document agreement is mandatory.** When a fact (a figure, date, title, claim) appears in
  more than one document, make the matching edit everywhere it appears. The manifest's
  `consistency` block names the shared load-bearing figures and their pairs; the two documents
  must never disagree.
- Derived or inferred claims (work implied by a role but not in the source) go in **only after
  the candidate confirms them** — never auto-asserted.

## 4. Build / export

Run the manifest's `commands`, never an ad-hoc invocation:

- A `build` / `export` runs the manifest's bump step once (if `versioning.auto_bump`) then renders
  the declared documents. Per-document low-level steps (`build:<id>`) render one document without
  bumping. Respect the manifest's split between "bump-then-build" aggregate commands and
  no-bump single-document steps.
- Output filenames carry the shared package version per `versioning` (e.g. `_v<MAJOR>.<MINOR>`,
  single shared version across the set, +scheme per build). Do not hand-edit the version file
  except to reset the scheme.
- Honour declared external dependencies (e.g. LibreOffice for PDF, poppler for page images) —
  if a renderer is missing, say so rather than silently skipping a format.

## 5. Verify (run the manifest's gates after every build)

Run the manifest's `verification` gates in order; never tell the user a version is ready before
they pass:

- **Validation / clean build** — the build exits cleanly and each output is structurally valid.
- **Length gates** — page/word counts match the manifest's declared targets per document; a
  surprise jump signals a spacing or content regression.
- **Machine lints** — any declared lint commands (ATS-parse checks, cross-document figure
  consistency, leftover-placeholder send-gate for a template document) run and must pass
  non-zero-on-failure. These are the cheap deterministic gates; never skip them.
- **NDA check** — run the **sc-nda-check** skill (`~/.claude/skills/sc-nda-check/SKILL.md`) over
  any changed content, passing the manifest's `surface` (default `cv`). `alwaysForbidden` tokens
  are blockers anywhere; entity-derived internal metrics must use the ranged/generified
  `public_range` forms from `~/.claude/config/facts/engagements.yaml`. Proceed only on
  `VERDICT: PASS`.

## 6. Full review (before sending)

For any substantive change — a reworded role, a new claim, a tailored cover letter — run the
project-agnostic **sc-content-review** skill (`~/.claude/skills/sc-content-review/SKILL.md`) in
addition to the fast gates above. It reads this repo's `.claude/content-review.yaml` manifest and
runs the relevant reviewer lenses through the review loop (blocker/major/minor, 3-round cap).
Proceed to send only when its summary line is `VERDICT: PASS` (or you have consciously accepted
the open minors). The §5 gates are the fast machine checks; sc-content-review is the multi-lens
pass that catches accuracy, consistency, and audience problems a build cannot.

## 7. Common tasks (resolved against the manifest)

- **"Add a new role"** → add it to the ATS-document source (full block) and, if recent/relevant,
  to the executive-document source (curated). Rebuild both; verify length gates.
- **"Update a metric/date"** → change it in every source where it appears; rebuild; run the
  consistency lint, updating its declared pair in lockstep if it is a shared load-bearing figure.
- **"Tailor the cover letter for company X"** → fill the template document's placeholders
  (company, hiring manager, role, the "why this company" line); adjust emphasis to the JD;
  re-export the human package; verify no placeholders remain (the send-gate lint).
- **"Update a testimonial / reference"** → edit the references source (and the matching ATS entry
  if it also appears there); rebuild. Reference texts are verbatim — the editor lens never
  touches them.
- **"Make a tailored CV for company X"** → copy the executive content, adjust emphasis to the JD's
  keywords, build to a clearly-named output. Facts stay unchanged.
- **"Export everything / either"** → run the manifest's aggregate or per-document export command.
- **"Is it ATS-ready?"** → run the full §5 verification and report.

## 8. The manifest schema (`.claude/cv-build.yaml`)

```yaml
# Per-repo sc-cv-build manifest. Lives at <repo-root>/.claude/cv-build.yaml.
# Declares the candidate, the document set, the source layout, the build/export
# commands, the versioning scheme, the editorial rules, and the verification gates.
# The engine is generic; ALL project specifics live here.

candidate:
  name: "<Full Name>"
  goal: "<what the package is for, e.g. secure next CISO / vCISO role>"

source_root: "src"            # where document sources live (relative to repo root)
output_dir: "export"          # generated, git-ignored; NEVER hand-edited
default_document: executive   # what "the CV" means when unqualified (id, or a rule note)
surface: cv                   # disclosure surface for sc-nda-check

versioning:
  scheme: "_v<MAJOR>.<MINOR>" # filename suffix; single shared version across the set
  file: "version.json"        # committed source of truth for the version
  auto_bump: true             # aggregate build/export bumps once before rendering
  bump_step: "<scheme note>"  # e.g. "+0.1 per build; minor 9→0 rolls major +1; started 14.0"

documents:
  <id>:                       # e.g. ats | executive | references | cover_letter
    source: "<path under source_root>"   # source of truth; what gets edited
    output: "<Output_Name_v*.{docx,pdf}>"
    length: "<page/word target>"         # checked by the length gate
    audience: "<who it is for>"
    build_step: "<command id>"           # the no-bump single-document command
    format_rules: "<idiom note>"         # e.g. ATS tuple lines, verbatim references, template
    template: false                      # true => carries placeholders until tailored (send-gate)

commands:                     # run these, never ad-hoc invocations
  install: "npm install"
  export: "npm run export"            # bump + build all + pdf
  export_subset: { <id>: "<cmd>" }    # e.g. export:exec
  build_all: "npm run build"          # bump + docx only
  bump: "npm run bump"
  pdf: "npm run pdf"
  clean: "npm run clean"

editorial:                    # the locked rules the engine must hold when editing
  rules: |
    <free-text block of the repo's editorial law — strand grouping, softened
    claims, ranged internal metrics, ATS skills-block size, keyword spell-outs,
    "keep everything" decisions, etc. The engine applies these verbatim.>

consistency:                  # shared load-bearing figures that must agree across documents
  shared_figures: ["<fig A (form1 / form2)>", "..."]
  lint: "<command that asserts both forms present, fails on drift>"

verification:                 # gates run after every build, in order
  - "<clean-build assertion>"
  - "<length/page-count assertion>"
  - "<ATS-parse / lint command>"
  - "<cross-document consistency lint>"
  - "<template placeholder send-gate>"
  # sc-nda-check (surface above) and sc-content-review are always run on changed
  # content regardless of this list; do not omit them.

external_deps:                # optional; named so a missing renderer is reported, not skipped
  pdf: "LibreOffice (brew install --cask libreoffice)"
  page_images: "poppler / pdftoppm (brew install poppler)"
```

## 9. Boundaries

- **Never fabricate, never weaken the survive-an-interview invariant.** This is the reason the
  tool exists; no manifest setting overrides it. A real gap (a missing CISSP, a credential in
  progress) is flagged honestly — never invented.
- **Never hand-edit generated outputs.** Edit only the declared sources; the `output_dir` is
  regenerated and git-ignored.
- **Never let the document set disagree.** A fact in two documents is edited in both; the
  consistency lint is a gate, not a suggestion.
- **NDA is non-negotiable.** sc-nda-check runs and must pass before any content ships, regardless
  of the other gates; entity-derived internal metrics use `public_range` forms, `alwaysForbidden`
  tokens are blockers everywhere including the CV.
- **Promotion is configuration, not new behaviour.** This skill does in every repo what the
  origin cv-build did in career_builder — driven by the manifest, not by hardcoding.

End with a single line:

`VERDICT: PASS — <documents built/reviewed>, gates green` or
`VERDICT: BLOCKED — <failed gate or open finding>`
