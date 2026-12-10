---
name: sc-book-build
description: >-
  Master orchestrator — build a structured multi-unit project (a book, a doc set, a course)
  end to end, the project-agnostic way. Validates the skeleton and content map, writes the
  units in parallel via sc-chapter-write, auto-selects and runs the reviewer lenses per unit,
  runs the cross-unit consistency barrier and the blast-radius cascade, and loops until clean.
  Use when the user says "build the book", "build the project", "sc-book-build", "regenerate
  the chapters", "run the build", "build chapters N to M", or wants a whole structured project
  (or a unit range) generated/regenerated with single-ownership and contract discipline
  enforced. Reads the repo's .claude/book-build.yaml manifest for the unit paths, vocabulary,
  reviewer-lens set, scripts, and preflights; all project specifics live there. Ends with one
  VERDICT line.
requires:
  skills: [sc-chapter-write, sc-nda-check, sc-review-loop, sc-efficiency-review]
  agents: [sc-chapter-writer, sc-citation, sc-consistency, sc-content-mapper, sc-editor, sc-audience-reader, sc-ip, sc-technical, sc-titles, sc-efficiency-optimizer]
  instance: [config/projects.json]
  host: [.claude/book-build.yaml, .claude/efficiency-optimizer.yaml]
  commands: [git, python3]
  mentions_only: [sc-book-new, sc-content-review]
---

# sc-book-build

The project-agnostic master orchestrator: the generic analogue of book-builder's `book-build`.
It coordinates the agent team to build a structured multi-unit project (the manifest's word for
a unit is "chapter" / "section" / "module"; this skill says "unit") while enforcing the content
map and every unit's guardrails, never letting an unverified or contradictory draft become
final. It drives the reviewer set, the unit paths, the scripts, and the preflights entirely
from the **current repo's manifest**.

> Reference implementation: book-builder's `book-build`. Do not diverge from the single-ownership
> plan gate, the per-unit sc-review-loop (severity ladder, VERDICT format, 3-round cap,
> escalation), the cross-unit barrier, or the blast-radius cascade.

## 1. Resolve paths and the manifest

- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop).
- Pin the git root: `git rev-parse --show-toplevel`. Every read/write stays inside it; reject
  any path that escapes via `..`, `~`, or an absolute prefix.
- Find the repo's manifest at `<repo-root>/.claude/book-build.yaml`. If absent, tell the user
  this repo has no sc-book-build manifest yet and offer to scaffold one (see §8 schema); do not
  invent paths, vocabulary, or the reviewer set silently.
- Take the **target id** (e.g. the book slug) and an optional unit-range argument from the user.

## 2. Preconditions

- Confirm the project root the manifest points to exists with its `skeleton_path` and
  `content_map_path`. If not, tell the user to run **sc-book-new** first.
- Load the manifest's writing/policy context: `project_descriptor`, `skeleton_path`,
  `content_map_path`, `dependency_map_path`, `consistency_policy`, `change_impact`, and the
  shared writing guides.
- **Run the manifest's `preflights`** (a list of shell commands) before any research/grounding
  work — e.g. a regulatory-sources mirror refresh. Each preflight may report items needing an
  out-of-band fetch (a connected-browser refresh); satisfy those dependencies first so a
  grounding fan-out runs once to completion rather than launch-then-discover-then-fetch. If a
  preflight cannot run (offline), continue and note the mirror may be stale. If the manifest
  declares no preflights, skip this step.

## 3. Validate — plan-stage consistency gate (do not build past a broken plan)

Run **Checkpoint A** from the manifest's `consistency_policy` on the skeleton + content map (the
plan may have been hand-edited since sc-book-new). Confirm the invariants hold at the plan level:

- Every unit has a contract; unit `scope-in` sets are **disjoint** with single ownership of
  every topic (shared topics pushed via `scope-out` + cross-reference).
- Every `uses_claims` resolves to a claim some unit `owns`; **no claim has two owners**; no two
  claims are paraphrase duplicates; the glossary has no duplicate/synonym terms.
- No two units are redundant (same purpose/key-messages); no ambiguous scope boundary.
- `depends_on` is acyclic; every planned cross-reference targets a real unit.

If the manifest declares a `validate_cmd`, run it first (a deterministic schema pre-gate) and
fix every finding before the LLM pass. If validation fails, report the specific issues and
**stop** (or have **sc-content-mapper** fix the plan first, then re-check). Also refresh and
confirm the dependency map is current and agrees with the skeleton + content map.

## 4. Plan the fan-out

- Resolve the unit list (respect an optional unit-range argument).
- Topologically order by `depends_on`; units with no unmet dependency run in parallel. Tell the
  user the scope (units, rough size) before fanning out.
- **Irreversible project-wide pass? Re-confirm authority BEFORE fanning out.** For any
  irreversible, project-wide mutation (a contextual punctuation sweep, an anchor/cross-ref
  sweep, file renames), re-check the **current** authorisation against the repo's latest
  recorded decision (the manifest's `decision_log`, if any), not a kickoff line — one cheap
  confirm gate before spawning N editors.

### Cost & scope — estimate before a full fan-out (state this to the user first)

A full build is agent-heavy. Rough order of magnitude (not a quote): per unit per round ≈ writer
1 + cite 1 + auto-selected lenses 2–3 + editor 1 ≈ **5–7 agent calls**; the per-unit loop caps
at the manifest's `review_loop.cap` rounds (most units settle in 1–2 → ~6–12 calls/unit
typical). Add the cross-unit **barrier** once per pass plus **cascade** re-verification of
dependents when claims/scope change. Guidance: **pilot a unit-range first** to calibrate quality
and cost before building the whole project. If a token budget was set for the turn, scale the
range to it and say so. Before launching a wave, compare the estimated agent count × a rough
per-agent token cost to the turn's remaining quota; if it would not fit, **split into
quota-sized sub-waves** rather than hitting the limit mid-run.

## 5. Run the build — parallel fan-out

Run units concurrently; later-dependency units start once their inputs exist.

Before the fan-out, build the **shared cards once for the whole project** and hand the
identical card into each citing unit's slice (the sc-chapter-write §2a mechanism — sc-book-build
computes them once at the project level so chapters don't re-derive a shared date and drift):

- a **shared-source-fact card** for every source cited by **more than one** unit (canonical
  title, edition/version, the single canonical date with its nature stated);
- any **shared-snippet scaffold card** for a *recurring required note* mandated across multiple
  unit contracts (the manifest's `shared_snippets`);
- when ≥2 units are **grounded in parallel**, a **pre-allocated disjoint reference-id range per
  citation agent** (the reference register is one global id sequence; parallel grounders that
  each reach for "the next free id" collide). Derive the current max once and hand each unit's
  slice a non-overlapping block sized to its expected new-source count plus headroom; carry the
  file-governs guardrail (confirm none already exists; FLAG if the block is exhausted). This
  changes only id *allocation*, never what is cited.

Each unit then runs the **per-unit pipeline from sc-chapter-write** (`~/.claude/skills/sc-chapter-write/SKILL.md`):
write (**sc-chapter-writer**, given ONLY its contract + content-map slice) → cite/ground
(**sc-citation**) → pre-review gate (the `validate_cmd` declared-vs-cited advisory) →
auto-select the relevant gate lenses for this unit (the manifest's `lens_select` rubric; the
**NDA gate** via **sc-nda-check** for any unit naming real engagements; intra-unit
**sc-consistency** always) → review in parallel → revise via **sc-chapter-writer** and re-review
the changed parts → loop until no blocker/major, keeping the unit's **full** lens set on every
re-review → **sc-editor** polish (applies minors).

Invoke lenses via direct calls returning prose + a final `VERDICT:` line; do not call
structured-output schemas on the lens agents (it does not reliably emit and crashed a whole
review wave). **Persist each lens's full prose**, not just the parsed verdict, keyed by
unit+lens, so a later round/barrier that needs the detail of a major has it. Treat an
unparseable verdict as re-open/escalate, never pass.

Stop condition and cap: **satisfied = no blocker/major from any selected lens** (minors are
applied, not looped on); **cap = `review_loop.cap` rounds**, then mark the unit `flagged` and
escalate with the open findings. Record the **full** auto-selected lens set in
`reviewers_selected` (including audience/ip/titles when selected, not just technical/legal/
consistency) with each verdict in `reviews.<token>` — the `final`-gate only enforces lenses
listed there, so any selected lens left off ships **ungated**.

### Observe the run — hand off to sc-efficiency-review (advisory, non-blocking)

As each unit's loop closes (satisfied **or** flagged), hand its **run material** (agent
summaries/transcripts, the per-call tool-trace, the `review_round` / `reviewers_selected`
counts, which findings recurred) to the **sc-efficiency-optimizer** agent
(`~/.claude/agents/sc-efficiency-optimizer.md`), passing the target id so it resolves its
manifest path. Spawn it **concurrently** so it never sits on the critical path: it reads-only,
applies nothing, appends proposals to the path its manifest declares. If it errors or stalls,
continue the build and note it; its absence must not block finalisation.

## 6. Barrier + reconcile (cross-unit + cascade, also looped)

Then a **barrier** (needs all drafts together) — **Checkpoint B** (post-edit verification) from
the manifest's `consistency_policy`:

- **consistency sweep** — **sc-content-mapper** + **sc-consistency** over the whole project,
  verifying the invariants on every edited unit: overlaps appear as cross-references (not
  duplicated text), no contradictions, no redundancy, no local redefinitions, every
  cross-reference resolves. Findings are blocker/major.

Reconcile:

- **Run the manifest's `gen_cmd` + `validate_cmd` as an UNCONDITIONAL post-reconcile step.** A
  content-mapper agent in a parallel workflow has no shell, so it can only *declare* map edits;
  the moment any reconcile agent returns, the orchestrator runs the gen+validate itself. Make
  this a fixed stage, not a per-agent ask.
- Treat each barrier finding as a **blocker/major that re-opens the owning unit's loop** (same
  cap): resolve ownership/contradiction via **sc-content-mapper** (decide the single owner;
  update contracts), then re-run the owning **sc-chapter-writer** and its selected lenses on the
  affected units only.
- **Batch the mechanical declared-vs-cited reconcile once per wave.** A *pure* declared-vs-cited
  gap (a claim id cited in prose but missing from `uses_claims`, with no wording-mismatch /
  ownership / contradiction) is **not** a unit-re-opening major: collect all such notes for the
  wave and run **one** sc-content-mapper reconcile, then **one** gen+validate, after the units'
  substantive loops settle. The binding fence: the moment a pass finds anything substantive — or
  there is any doubt — it is a real major that re-opens the owning unit immediately, never
  batched. Seed the reconcile from the validator's deterministic cite-table where the manifest
  exposes one, so the content-mapper doesn't re-read whole units to find the cite-sites.
- **Cascade after every revision** (including barrier-driven fixes): run the change-impact
  analysis from the manifest's `change_impact` doc. **Check the dependency map first** — read
  its reverse-dependency index to scope the change — then re-verify the dependents, re-open any
  that broke, recurse transitively bounded by the cap, and **update the dependency map**.
- Re-run the barrier whenever a unit changed; repeat until clean or the remaining issues are
  escalated. Update the claims registry statuses and the consistency ledger as you go. Anything
  unresolved at the cap is **escalated** to the user as a clear, structured flag — never
  silently finalised.
- **Before escalating a `[NEEDS OFFICIAL SOURCE]` gap to the user, run the connected-browser
  retrieval fallback** where the manifest declares one (`source_fallback`): when sc-citation
  reports a load-bearing source as unsourceable (often a headless fetch false negative from
  bot/WAF/JS gating), drive a connected browser to retry the specific lookup using the target
  site's native full-text search first. Only when the browser pass *also* comes up empty is the
  gap a genuine user ask. It is a retrieval channel, not a lowered bar.
- **Hand the barrier/cascade run material to sc-efficiency-review too** (same non-blocking,
  concurrent, applies-nothing terms as §5).

## 7. Navigation post-pass, finalise, report

If the manifest declares a `navigation_baseline`, run the navigation post-pass once all in-scope
units have reached `final` (or their flagged end-state) and before sign-off: author/refresh the
tracks file from the architect's proposed track set, run the manifest's `tracks_gen_cmd`
(`--write`), then `validate_cmd` (anchor/track-mirror gates must be green). The tracks file's
**authored prose** goes through the normal per-unit loop; the **machine blocks do not** — they
are generated, owned by the tracks file, and re-running the generator is the only way to change
them. (If the project has no navigation layer, skip this.)

Finalise: the editor polish ran inside each per-unit loop, so each unit is either `final`
(passed, polished) or `flagged` (hit the cap). Set the project `status` accordingly and confirm
every unit's `reviews.*` and `open_flags` front-matter is accurate.

Report to the user: per-unit status table, claims verified vs disputed, open flags needing human
decisions, what to do next (sc-content-review, sc-chapter-write), and — **separately, clearly
marked advisory, nothing applied** — sc-efficiency-review's proposals (high-confidence safe
items first, "unsure" items below; point to its output file). End with one final `VERDICT:` line
(`PASS` only if every in-scope unit is `final` and the barrier is clean; else `ISSUES — <n>
blocker, <n> major, <n> minor` summarising the flagged/escalated units).

## 8. The manifest schema (`.claude/book-build.yaml`)

```yaml
# Per-repo sc-book-build manifest. Lives at <repo-root>/.claude/book-build.yaml.
# Declares where the units/maps live, the unit vocabulary, the reviewer-lens set, the scripts,
# and the preflights. The orchestrator and the sc-* agents stay generic; ALL specifics here.
unit_noun: chapter                       # the project's word for a unit
project_root: "books/{slug}"             # {slug} substituted from the target id argument
skeleton_path: "books/{slug}/skeleton.yaml"
content_map_path: "books/{slug}/content-map.md"
dependency_map_path: "books/{slug}/dependency-map.md"
project_descriptor: "books/{slug}/book.yaml"

# Shared writing/policy docs (resolved and handed to agents).
consistency_policy: shared/consistency-policy.md
change_impact: shared/change-impact.md
audience_doc: shared/audience-persona.md
style_guide: shared/style-guide.md

# Preflights run before any grounding fan-out (optional list of shell commands).
preflights:
  - "python3 scripts/update-regulatory-sources.py"

# Scripts (optional). gen_cmd regenerates the machine-derivable dependency-map sections;
# validate_cmd is the deterministic schema gate; *_cites exposes the cite-table seed.
validate_cmd: "python3 scripts/validate-book.py {slug}"
gen_cmd: "python3 scripts/gen-dependency-map.py {slug} --write"
cites_cmd: "python3 scripts/validate-book.py --cites {slug}"

# The review loop. Local reviewer names map to global lenses; legal-compliance has no global
# lens yet — keep it manifest-declared. (Same lens block as the chapter-write manifest.)
review_loop:
  cap: 3
  lenses:
    consistency:  sc-consistency
    technical:    sc-technical
    citation:     sc-citation
    ip:           sc-ip
    editor:       sc-editor
    audience:     sc-audience-reader
    titles:       sc-titles
    legal-compliance: { agent: legal-compliance-reviewer }
  nda:
    skill: sc-nda-check
    surface: book
  lens_select:
    consistency: always
    technical: "content makes technical/domain claims"
    citation: "content makes any sourced claim"
    ip: "content quotes/reproduces/names third-party material"
    legal-compliance: "content describes regulation/compliance"
    audience: "reader-facing prose"
    titles: "headings changed or the unit is heading-led"

# Shared recurring-note scaffolds built once per project (optional).
shared_snippets:
  - id: control-placement-note
    owner: C08-S4

# Connected-browser retrieval fallback before escalating an unsourceable gap (optional).
source_fallback: "connected-browser native-search retry (EDGAR/EUR-Lex/regulator portals)"

# Efficiency observer (advisory, non-blocking).
efficiency_review:
  agent: sc-efficiency-optimizer        # reads its own .claude/efficiency-optimizer.yaml

# Navigation layer (optional; omit if the project has no reading-tracks layer).
navigation_baseline: shared/navigation-baseline.md
tracks_path: "books/{slug}/tracks.yaml"
tracks_gen_cmd: "python3 scripts/gen-reading-tracks.py {slug} --write"

# Optional: where irreversible project-wide pass authority is recorded.
decision_log: "reviews/author-review-log.md"
```

## 9. Boundaries

- The content map and guardrails are hard constraints. A flagged gap beats a confident
  fabrication; give each writer only its slice — that's what keeps units in their lane; prefer
  fixing the map (single ownership) over patching symptoms in prose.
- **Never weaken a gate to pass.** A lens, machine check, or NDA scan that could not run is a
  fail, not a skip. The NDA gate is non-negotiable on any unit naming a client/engagement.
- Do **not** import the source repo's structures by assumption — the claims registry, content
  map, and front-matter schema are real but their shapes are declared in the manifest/templates,
  not hardcoded here.
- **sc-efficiency-review is an observer, not a gate**: it proposes, you decide. Never let its
  hand-off delay a unit, the barrier, or finalisation, and never adopt a proposal that touches a
  quality invariant without explicit sign-off.
- **Don't commit on the user's behalf.** This skill builds content; committing is PR-only and
  explicit under the GitOps rules.
