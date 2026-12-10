---
name: sc-book-new
description: >-
  Scaffold a new structured multi-unit project — run an intake interview, create the project
  folder, and generate its skeleton (structure + detailed unit descriptions + per-unit
  guardrails) and initial content map + dependency map — the project-agnostic way. Use when the
  user says "start a new book", "book-new", "scaffold a new book/project/doc-set/course", "set
  up a new structured project", "create the skeleton and content map", or wants to begin a new
  structured authoring project before any content is written. Reads the repo's .claude/book-new.yaml
  manifest for the folder layout, templates, schema defaults, and the navigation baseline; drives
  the sc-book-architect and sc-content-mapper agents. Ends with one VERDICT line.
requires:
  agents: [sc-book-architect, sc-content-mapper]
  instance: [config/projects.json]
  host: [.claude/book-new.yaml]
  commands: [git, python3]
  mentions_only: [sc-book-build, sc-consistency]
---

# sc-book-new

The project-agnostic project scaffolder: the generic analogue of book-builder's `book-new`. It
runs an intake interview, creates the project skeleton folder, and produces the skeleton +
content map + dependency map — driving the folder layout, templates, schema defaults, and the
navigation baseline entirely from the **current repo's manifest** so the scaffolding logic lives
in one place and each repo only declares what it produces.

> Reference implementation: book-builder's `book-new`. Do not diverge from the single-ownership
> seeding, the architect→content-mapper sequence, or the plan-stage consistency gate.

## 1. Resolve paths and the manifest

- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop).
- Pin the git root: `git rev-parse --show-toplevel`. Every write stays inside it; reject any
  path that escapes via `..`, `~`, or an absolute prefix.
- Find the repo's manifest at `<repo-root>/.claude/book-new.yaml`. If absent, tell the user this
  repo has no sc-book-new manifest yet and offer to scaffold one (see §6 schema); do not invent
  the folder layout or templates silently.

## 2. Intake

Gather the brief. If the user hasn't supplied these, ask (batch the questions). The manifest's
`intake_fields` declares the project's question set; the defaults are:

- **Title / subtitle** and a **one-line positioning** (the sentence that sells it).
- **Promise:** what can the reader/learner do after finishing?
- **Scope in / out:** what it covers and explicit non-goals.
- **Differentiators:** why this over existing work.
- **Audience emphasis:** the manifest's `default_audience`; confirm or adjust.
- **Rough size / shape:** approximate number of parts/units, any must-have topics.

If the user gave a complete brief up front, skip the interview and proceed.

## 3. Scaffold the folder

- Derive a unique `slug` (check it doesn't already exist under the manifest's `project_root`
  parent).
- Create the project folder with the manifest's `subfolders` (e.g. units dir, research,
  reviews, references).
- Copy the manifest's `descriptor_template` → the project descriptor and fill it from the intake
  (set created/updated to today, `status: planned`).
- If the manifest declares a `navigation_baseline`, copy its `tracks_template` → the project
  tracks file as-is (the empty placeholder is valid until tracks are authored; it is seeded from
  the architect's proposal in step 4 and activated at build time).

## 4. Design the skeleton

Delegate to the **sc-book-architect** agent. Give it the filled descriptor, the intake brief,
and the resolved paths to the manifest's `audience_doc`, `style_guide`, and (if present)
`navigation_baseline`. It produces the skeleton at the manifest's `skeleton_path`: the
part/unit structure, a detailed description of every unit, and explicit per-unit guardrails
(must-include, must-avoid, required disclaimers, citation requirements, depends-on, owns/uses
claims).

If the manifest declares a navigation baseline, the brief additionally REQUIRES: a **"How to
read this" unit** owning the lifecycle spine and the role-based reading paths plus a pointer to
the track-maps appendix; an **appendix plan** ending with the track-maps appendix as the LAST
appendix; and a **proposed track set** derived from the skeleton (the baseline's candidate
count, default 3 to 9 named topic tracks; small projects may defer tracks — note the deferral
explicitly).

## 5. Initialise the content map and dependency map, then gate

Delegate to the **sc-content-mapper** agent. From the skeleton it generates the content map at
the manifest's `content_map_path` (seeded glossary; a claims registry with single ownership of
every key claim; a unit contract per unit with scope-out drawing the boundaries that prevent
overlap) and the dependency map at `dependency_map_path` (forward graph, reverse-dependency
index, external reference register). If the manifest declares a navigation baseline, also have
it register the navigation layer (mint the track-ownership and spine/paths claims, register the
reading-track glossary term) and seed the tracks file from the architect's proposed track set as
a commented draft, keeping the live placeholder empty until the build authors them.

Then the **plan-stage consistency gate**:

- **Schema pre-gate (deterministic — run FIRST).** If the manifest declares a `validate_cmd`,
  run it and fix every finding until it reports clean. This is cheap and catches schema defects
  (claim-id format, single ownership, dependency-map ↔ skeleton sync, cross-reference
  resolution, anchor/track-mirror discipline) in seconds — far cheaper than discovering them
  after the LLM review. The validator checks *schema*; the reviewer checks *semantics*. Make any
  large schema fix (e.g. a mass id rename) here so the LLM gate runs once on a schema-clean plan.
- **Checkpoint A (LLM gate).** Once the plan is schema-clean, run **Checkpoint A** from the
  manifest's `consistency_policy` on the skeleton + content map (sc-content-mapper + an
  sc-consistency pass). It verifies the plan is non-overlapping, unambiguous, non-redundant, and
  contradiction-free at the design stage: disjoint unit scopes with single ownership of every
  topic, one owner per claim (no paraphrase duplicates, no orphan `uses_claims`), a clean
  glossary, unambiguous scope boundaries. Write the plan-consistency report to the manifest's
  declared reviews path.

If it finds issues, fix the plan (tighten scope-in/out, assign single owners, merge paraphrased
claims/terms) and re-check. Do not hand off a plan that hasn't passed — a clean plan is what
makes "reference, never duplicate" enforceable during the build.

## 6. The manifest schema (`.claude/book-new.yaml`)

```yaml
# Per-repo sc-book-new manifest. Lives at <repo-root>/.claude/book-new.yaml.
# Declares the project folder layout, the templates, the schema defaults, and the navigation
# baseline. The scaffolder and the sc-* agents stay generic; ALL specifics live here.
unit_noun: chapter                       # the project's word for a unit
project_root: "books/{slug}"             # {slug} derived from the title at scaffold time
subfolders: [chapters, research, reviews, references]

# Templates copied/used at scaffold time.
descriptor_template: templates/book.yaml
skeleton_template: templates/skeleton.yaml
content_map_template: templates/content-map.md
dependency_map_template: templates/dependency-map.md

# Output paths.
skeleton_path: "books/{slug}/skeleton.yaml"
content_map_path: "books/{slug}/content-map.md"
dependency_map_path: "books/{slug}/dependency-map.md"
plan_review_path: "books/{slug}/reviews/plan-consistency.md"

# Intake + audience.
default_audience: "enterprise CISO + startup CTO"
intake_fields: [title, subtitle, positioning, promise, scope_in, scope_out, differentiators, audience, size]
audience_doc: shared/audience-persona.md
style_guide: shared/style-guide.md
consistency_policy: shared/consistency-policy.md

# Claim id schema (validator-enforced).
claim_id_regex: "^[A-Za-z]{1,5}-?\\d{1,4}$"

# Deterministic schema gate (optional).
validate_cmd: "python3 scripts/validate-book.py {slug}"

# Navigation layer (optional; omit the whole block if the project has no reading-tracks layer).
navigation_baseline: shared/navigation-baseline.md
tracks_template: templates/tracks.yaml
tracks_path: "books/{slug}/tracks.yaml"
track_candidate_range: [3, 9]
```

## 7. Report

Show the user: the unit outline; the key scope boundaries the architect drew (who owns what;
what each unit references); the glossary/claims seeded; the plan-consistency result; any open
structural questions to resolve before building. Tell them to review/edit the skeleton and
content map, then run **sc-book-build**. End with one final `VERDICT:` line (`PASS` only if the
plan passed the schema gate and Checkpoint A; else `ISSUES — <n> blocker, <n> major, <n> minor`).

## 8. Boundaries

- Do NOT write unit content here — only structure, descriptions, guardrails, and the maps.
  Content is generated by **sc-book-build**.
- **Never weaken the plan gate to pass.** A plan that hasn't passed Checkpoint A (and the schema
  gate where declared) is not handed off; single ownership of every claim is non-negotiable.
- **Navigation tracks are seeded as a commented draft, never activated here** — the units and
  their headings/anchors don't exist yet, so activating stops now would fail the generator's
  fail-closed checks. The build authors and generates them.
- **Don't commit on the user's behalf.** Scaffolding writes files; committing is PR-only and
  explicit under the GitOps rules.
