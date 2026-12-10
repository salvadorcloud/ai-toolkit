---
name: sc-chapter-write
description: >-
  Write or rewrite a single unit (a chapter / section / module) of a structured multi-unit
  project through the full pipeline — write → cite → fact-fix → review → edit — honouring the
  content-map contract slice, the per-unit guardrails, and the dependency map's blast radius,
  the project-agnostic way. Use when the user says "write this chapter", "chapter-write",
  "draft this section", "rewrite this unit", "author one chapter", "revise this section against
  the review", or wants one unit authored/revised with the same rigour as a full build but
  scoped to that unit. Reads the repo's .claude/chapter-write.yaml manifest for the unit paths,
  vocabulary, lens map, and scripts; drives the sc-chapter-writer / sc-citation / sc-content-mapper
  agents and the sc-review-loop engine. Ends with one VERDICT line.
requires:
  skills: [sc-nda-check, sc-review-loop]
  agents: [sc-chapter-writer, sc-citation, sc-content-mapper, sc-consistency, sc-editor, sc-audience-reader, sc-ip, sc-technical, sc-titles]
  instance: [config/projects.json]
  host: [.claude/chapter-write.yaml]
  commands: [git, python3]
  mentions_only: [sc-book-build]
---

# sc-chapter-write

The project-agnostic single-unit write-to-contract pipeline: the generic analogue of
book-builder's `chapter-write`. It authors or revises **one unit** (the project's word for a
chapter / section / module — the manifest declares it; this skill says "unit") with the same
rigour as a full build, but scoped to one unit, driving everything from the **current repo's
manifest** so the pipeline lives in one place and each repo only declares what it produces.

> Reference implementation: book-builder's `chapter-write`. Do not diverge from the slice
> contract, the single-ownership / reference-never-duplicate invariants, the sc-review-loop
> severity ladder / VERDICT format / 3-round cap, or the blast-radius cascade.

## 1. Resolve paths and the manifest

- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop).
- Pin the git root: `git rev-parse --show-toplevel`. Every read/write stays inside it; reject
  any path that escapes via `..`, `~`, or an absolute prefix.
- Find the repo's manifest at `<repo-root>/.claude/chapter-write.yaml`. If absent, tell the
  user this repo has no sc-chapter-write manifest yet and offer to scaffold one (see §6 schema);
  do not invent paths or vocabulary silently.

## 2. Load context, check the dependency map, build the slice (before changing anything)

- Read the project context the manifest names **once** at the orchestrator level: the writing
  guides (`audience_doc`, `style_guide`), the `project_descriptor`, the `skeleton_path`, and
  the `content_map_path`. (Downstream slice-fed agents do **not** re-read the full map.)
- **Read the dependency map first** (`dependency_map_path`) — its reverse-dependency index
  tells you the blast radius of this edit, and its reference register tells you which sources
  the affected claims rely on. Plan the change to accommodate every dependent.
- Resolve the target unit and load its contract, skeleton entry, and the glossary + claims
  slices it owns/uses. If revising, load the existing unit file.

### 2a. Extract the contract slice once, then hand it down (don't make every agent re-read the map)

The orchestrator reads the full maps once (above). The downstream slice-fed agents —
**sc-chapter-writer**, **sc-citation**, the gate lenses, and **sc-editor** — must **not**
re-open the full content map; instead build a **fresh contract slice** for the target unit and
pass it inline in their prompts.

The slice is a **byte-for-byte mechanical extract** (never paraphrased, never cached across
runs) containing only what those agents need:

- the unit's **contract block** — purpose, scope-in/out, key messages, guardrails,
  cross-references;
- the **claims-registry rows** for every claim the unit owns or uses — verbatim canonical
  wording;
- the **glossary rows** for every term the unit defines or relies on, including the "synonyms
  to avoid" notes;
- the relevant **reference-register rows** for claims being grounded — and, when this unit is
  grounded **in parallel** with others, its **pre-allocated reference-id range** so concurrent
  citation agents can't collide on the next free id (verify the range is free; FLAG if
  exhausted — the live register governs);
- the unit's **reverse-dependency list**;
- a **shared-source-fact card** for every source this unit cites that is **also cited by
  another unit**: one canonical card per source — exact title, edition/version string, and the
  single canonical date *with its nature stated* — built once and handed identically into every
  citing unit's slice (verbatim mirror, not a second owner). This stops two units that cite the
  same source from independently re-deriving its date and drifting apart;
- a **shared-snippet scaffold card** for any *recurring required note* the unit's contract
  mandates that other units must also carry (the manifest declares the standing cases): emit the
  fixed scaffold once and hand it identically into every unit whose contract requires it; the
  writer fills in **only** the unit-specific layer, never the boilerplate.

Every slice-fed prompt MUST carry the guardrail: **"this slice is copied verbatim from the
content map, which remains the source of truth — do NOT re-read the full map; if anything here
is internally inconsistent or you need a term/claim the slice lacks, do NOT guess or silently
coin it, write a `> FLAG:` note instead."** The slice is generated fresh from the live map (so
it cannot be stale within a run), mechanical (so wording stays canonical), and defers to the
map on any disagreement; the consistency lens (below) is the full-map backstop that catches any
drift. The brief wrapping the slice is a **thin pointer + the task**, not a re-statement of the
contract the slice already carries.

## 3. Run the per-unit review loop (sc-review-loop engine)

Run the exact loop from `~/.claude/skills/sc-review-loop/SKILL.md` on this unit:

- **write** — **sc-chapter-writer** with the **contract slice from 2a** inline (not the full
  map). For a rewrite, tell it what to change (a review finding, a user instruction, or a
  content-map update) and preserve what's still valid.
  - **Hand the target band + expansion levers at round 0.** Give the writer the unit's
    `target_words` (from the skeleton) as a **floor–ceiling band** plus a short,
    contract-derived list of in-scope expansion levers — the legitimate places length lives
    *without* restating owned material. Keep the escape hatch verbatim: reach the band by
    developing the narrative, NEVER by padding/restating/inventing — if you can't reach it
    without padding, FLAG it (flag-don't-pad).
  - **Ceiling direction for scope-capped units** (comparison-only / distillation-only /
    reference, detected from the guardrails): `target_words` is a **soft, coverage-driven
    ceiling, NOT a floor** — cover every in-scope item once, then stop; under-shooting at full
    coverage is correct, not a defect, and do NOT order an expansion round for it.
  - **Hand the deliverable SHAPE at round 0 for tabular units.** When a unit's contract
    scope-in names a **tabular deliverable** (the words *table*, *crosswalk*, *matrix*,
    *obligation index*, *map (X → …)*), the round-0 brief carries an explicit shape cue: render
    the mapping as an actual Markdown table with the columns the contract implies. Same
    flag-don't-fake hatch: if the mapping genuinely cannot be tabulated, the writer FLAGS it.
- **cite/ground** — **sc-citation** with the slice (claims + reference-register rows) inline:
  resolve `[NEEDS-SOURCE]`, verify and cite claims, write/append the research file the manifest
  names; apply any factual corrections via the writer. Keep grounding independent — the citation
  lens and the legal/compliance lens each verify primary sources themselves.
- **pre-review gate** — if the manifest declares a `validate_cmd`, run it and clear the
  declared-vs-cited advisory for this unit: every claim id cited in its prose/footnotes must be
  declared in `uses_claims`/`owns_claims` (fix content-map first, then front-matter) before the
  review round — don't spend a review round on a mechanical declaration gap.
- **auto-select lenses** for this unit via the manifest's `lens_select` rubric (the lens map is
  in §6; intra-unit consistency always; honour a contract `reviewers` override). The gate lenses
  get the **slice** inline (not the full map). **Invoke lenses via direct calls returning prose +
  a final `VERDICT:` line**; do not call structured-output schemas on the lens agents. An
  unparseable verdict → re-open/escalate.
  - The **sc-consistency lens is the designated full-map backstop**: it (and only it, among the
    gate lenses) reads the full content map + dependency map + the **written** neighbour units,
    and is told to flag any drift the slice could have caused (tag `[SLICE-DRIFT]`). This is
    **Checkpoint B** (post-edit verification) from the manifest's `consistency_policy`: confirm
    any overlap is a cross-reference (not duplicated), no contradiction/redundancy/ambiguity was
    introduced, and cross-references resolve.
  - **Scope its cross-unit pass to the *written* dependent set.** Compute the target's
    reverse-dependents from the dependency map and intersect with what is actually written
    (`status` ≠ `planned`). If that set is empty, run only the intra-unit check plus a check
    against the written upstream it depends on, and record that the cross-unit set was empty — do
    not diff against unwritten siblings. The full cross-unit sweep happens at the build barrier
    (sc-book-build) when those dependents exist.
  - **NDA gate (universal):** for any unit whose content references real client engagements,
    run the **sc-nda-check** skill (surface from the manifest, default `book`) alongside the
    selected lenses. A FAIL is a **blocker**: no client naming (use registry descriptors),
    metrics in `public_range` forms only, exact internal figures are blockers regardless of
    attribution. A unit touching real engagements is never marked `final` without an
    sc-nda-check pass.
- **review in parallel → revise → re-review** until **no blocker/major** findings, then
  **sc-editor** polishes (and applies minors). **Cap: 3 rounds**, then mark the unit `flagged`
  and escalate the open findings.
  - **Brought-in drafts: normalise to house style in the editor pass.** If this unit is a
    pre-existing draft (not freshly emitted from the template), the editor additionally diffs its
    heading + cross-reference style against the already-final units and normalises to house
    style. These are **minor** edits the editor applies — presentation only, never re-targeting a
    reference or touching claim wording.
  - **Give the editor the target floor.** Pass the unit's `target_words` floor; the editor may
    tighten for voice/flow and apply minors but **must NOT cut below the floor** — if tightening
    would drop it below, stop; if already below, FLAG under-length rather than cut further
    (flag-don't-cut). It does not *add* content (that's the writer's job).

Update the claims registry / consistency ledger via **sc-content-mapper** if claims or terms
changed. Record `review_round`, `reviewers_selected` (the **full** auto-selected set, canonical
tokens, each verdict in `reviews.<token>`), `owns/uses_claims`, and `status` on the
front-matter, plus the manifest's bookkeeping file — since the `final`-gate only enforces lenses
listed in `reviewers_selected`, a selected-but-unlisted lens ships ungated.

## 4. Impact analysis & cascade

Run the change-impact analysis from the manifest's `change_impact` doc. Classify what changed
(an owned claim, a glossary term, scope/ownership, or prose-only) and, via **sc-content-mapper**,
compute the **dependent units** from the dependency map (reverse index). **Re-verify** each
dependent against the new state, then **update the dependency map** (graph + reference register).

- Auto-fix only mechanical breakages this edit caused in dependents (a now-stale referenced
  figure, a reference that no longer resolves).
- **Do not silently rewrite unrelated units.** For anything beyond a mechanical fix, report the
  impacted set and recommend a targeted sc-book-build over them (or ask).
- Update the content map (*Referenced by*, cross-reference index, ledger).

## 5. Report

Summarise: what changed, claims affected (verified/disputed), the **impact report** (dependent
units by edge type and their re-verify result), any new ledger items, and any open flags needing
a human decision. End with one final `VERDICT:` line (`PASS` only if the unit passed every gating
lens, machine check, and the cascade re-verified clean; else `ISSUES — <n> blocker, <n> major,
<n> minor`, or escalate at the cap).

## 6. The manifest schema (`.claude/chapter-write.yaml`)

```yaml
# Per-repo sc-chapter-write manifest. Lives at <repo-root>/.claude/chapter-write.yaml.
# Declares where the units/maps live, the unit vocabulary, the lens map, and the scripts.
# The orchestrator and the sc-* agents stay generic; ALL project specifics live here.
unit_noun: chapter                       # the project's word for a unit (chapter|section|module)
unit_path: "books/{slug}/chapters/{nn}-{slug}.md"   # write target template
unit_template: templates/chapter.md      # template for a new unit
front_matter_schema: templates/chapter.md           # the list-typed front-matter contract
citation_marker: "[^id]"                 # placeholder form the writer inserts for the cite lens

# Maps + plan (paths relative to repo root, or ${...} for cross-repo).
content_map_path: "books/{slug}/content-map.md"
dependency_map_path: "books/{slug}/dependency-map.md"
skeleton_path: "books/{slug}/skeleton.yaml"
project_descriptor: "books/{slug}/book.yaml"
research_path: "books/{slug}/research/{nn}-{slug}.md"

# Writing context handed (resolved) to the writer/editor.
audience_doc: shared/audience-persona.md
style_guide: shared/style-guide.md
consistency_policy: shared/consistency-policy.md
change_impact: shared/change-impact.md

# Claim/reference id schema (validator-enforced).
claim_id_regex: "^[A-Za-z]{1,5}-?\\d{1,4}$"
ref_id_prefix: "R-"

# Scripts (optional; if absent, gates run by hand and the skill says so).
validate_cmd: "python3 scripts/validate-book.py {slug}"
gen_cmd: "python3 scripts/gen-dependency-map.py {slug} --write"

# The review loop: which lens token runs as which global tool. Local reviewer names map to
# global lenses; legal-compliance has no global lens yet — keep it manifest-declared.
review_loop:
  cap: 3
  lenses:                                # token -> how it runs
    consistency:  sc-consistency          # the full-map backstop (always on)
    technical:    sc-technical            # domain/technical correctness (promoted separately)
    citation:     sc-citation             # grounding/traceability; also the grounding step
    ip:           sc-ip                   # third-party IP/copyright/licensing
    editor:       sc-editor               # voice/flow + applies minors (final polish)
    audience:     sc-audience-reader      # reads as the target persona (ciso/reader)
    titles:       sc-titles               # headings/title set
    legal-compliance: { agent: legal-compliance-reviewer }  # no global lens; repo-local agent
  nda:
    skill: sc-nda-check                   # universal NDA gate; runs as a skill, not a lens
    surface: book                         # the disclosure surface to scan against
  lens_select:                            # rubric: when each lens is auto-selected
    consistency: always
    technical: "content makes technical/domain claims"
    citation: "content makes any sourced claim"
    ip: "content quotes/reproduces/names third-party material"
    legal-compliance: "content describes regulation/compliance"
    audience: "reader-facing prose"
    titles: "headings changed or the unit is heading-led"

# Navigation layer (optional; omit if the project has no reading-tracks layer).
navigation_baseline: shared/navigation-baseline.md
tracks_path: "books/{slug}/tracks.yaml"
tracks_gen_cmd: "python3 scripts/gen-reading-tracks.py {slug} --check"
```

## 7. Boundaries

- **Never weaken a gate to pass.** A lens, machine check, or NDA scan that could not run is a
  fail, not a skip. The NDA gate is non-negotiable on any unit naming a client/engagement.
- **The slice is the law for slice-fed agents.** If the consistency backstop ever reports
  `[SLICE-DRIFT]`, treat it as a blocker, fix the slice-extraction, and re-run — do not weaken
  the backstop.
- **Stay within the unit's scope.** Push out-of-scope material to its owner via cross-reference.
  If the change implies a content-map change (new claim owner, moved scope), update the map
  first, then write.
- **Navigation markers are generated, not hand-edited.** Never edit text between the tracks
  generator's markers; to change it, edit the tracks file and regenerate. Preserve unit anchors
  on rewrite (they are a stable API; a rename needs a repo-wide ref sweep in the same change).
- **Front-matter list discipline.** `open_flags` and the claim lists are YAML lists (`[]` when
  none), never the scalar `0`.
