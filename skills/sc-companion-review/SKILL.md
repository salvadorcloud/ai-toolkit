---
name: sc-companion-review
description: >-
  Audit derived/companion artefacts against their source-of-truth prose — verifying faithfulness,
  completeness, accuracy, and standalone quality — the project-agnostic generalisation of
  book-builder's companion-review. Use when the user says "companion review", "sc-companion-review",
  "audit the companion pack", "check the artefacts against the source", "are the templates /
  playbooks / checklists still in sync", "do the derived files match the prose", or wants the
  artefacts that distil a body of prose checked for drift before shipping. Reads the repo's
  .claude/companion-review.yaml manifest for the artefact index, the artefact→source map, the
  deterministic pre-gate command, and the review lenses. Read-and-report only — it flags
  divergences, it never rewrites prose or artefacts. Ends with one VERDICT line.
requires:
  instance: [config/projects.json]
  host: [.claude/companion-review.yaml]
  commands: [git, python3]
  # An escalation pointer for substantive uncertainty, not a call.
  mentions_only: [sc-content-review]
---

# sc-companion-review

The project-agnostic analogue of book-builder's `companion-review`. It verifies that a pack of
**derived / companion artefacts** (templates, playbooks, checklists, crosswalks, catalogues,
policy sketches, config samples, and so on) faithfully reflects the current state of its
**source-of-truth prose** (a book's chapters; a product's spec set; a standard's clauses).
**Read-and-report only** — it flags divergences; it never rewrites the source prose or the
artefacts. Fix those with the repo's authoring tool or a direct edit after the audit.

Run it **after** the source prose is in a stable, reviewed state, so the prose is the fixed
reference point the artefacts are judged against.

> Reference implementation: book-builder's `companion-review` skill. Keep its core pattern verbatim
> — **a deterministic pre-gate runs first, then LLM judgement; drop from the LLM battery whatever a
> script already settled** — and its severity ladder. Drop everything book-specific (the hardcoded
> `companion/` layout, the fixed regulatory-mirror path); the artefact index, the source map, the
> pre-gate command, and the lenses all come from the manifest.

## 1. Pin the git root and resolve the manifest

- Resolve the git root: `git rev-parse --show-toplevel` = `<repo-root>` for the whole run. If it
  fails (not a git repo), stop and say so — this skill reads only inside one repo. Reject any
  manifest-declared path that escapes the root via `..`, `~`, or an absolute prefix.
- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop) only to confirm `<repo-root>` is the intended project.
- Read the manifest at `<repo-root>/.claude/companion-review.yaml` (§6). It declares the artefact
  index location, the artefact→source map source, the deterministic pre-gate command, and the
  review lenses to run. If the manifest is **absent**, tell the caller this repo has no
  `companion-review.yaml` yet and offer to scaffold one (§6); do not guess where artefacts or
  sources live.
- If the manifest's `artefact_index` resolves to nothing (no companion pack exists for this
  project), exit cleanly with a notice — there is nothing to audit.

## 2. Deterministic pre-gate (run BEFORE the LLM battery)

Run the manifest's `pre_gate` command first (e.g. book-builder's
`python3 scripts/validate-book.py <slug>`, which lints the companion directory for long dashes and
malformed structured data). **Mechanically-checkable facts** — em/long dashes, CSV column-count
mismatches, YAML/JSON that fails to parse, broken cross-reference targets a script can resolve —
are settled here, more reliably than an LLM reading by eye. An ad-hoc `grep` is **not** a safe
substitute (BSD vs GNU alternation differs and silently under-matches; a real run saw both the LLM
agents and a manual grep miss em dashes the tested script caught). Record the pre-gate findings;
they are **pre-resolved**. The review lenses below **do not re-verify** anything the pre-gate owns —
their tokens go to judgement, not to facts a script already settled. If the manifest declares no
`pre_gate`, say so plainly and note that the structural/well-formedness checks are then done by
eye and are weaker for it — do not pretend a gate ran.

## 3. Load context and build the artefact→source map

- Load the manifest's `context_files` (e.g. the repo's `CLAUDE.md`, a shared glossary), the
  `artefact_index` (the canonical list of artefacts with their stable IDs, owning source unit(s),
  and paths), every source unit named as an owner in the index, and every artefact the index lists.
- From the index (and any `source_map` the manifest names), construct:
  `artefact-path → [owning source unit(s)] → [claims / controls / obligations in scope]`.
  For each artefact, identify the specific source sections, ledger entries, and catalogue rows it
  depends on, anchoring on the manifest's declared ledger/dependency source where one exists.

## 4. Run the review battery (the manifest's `lenses`, in parallel where possible)

Run exactly the lenses the manifest declares; the canonical set generalised from book-builder is:

- **Faithfulness** (every artefact): does the artefact restate, paraphrase, or summarise any claim
  that now differs from its owning source? Do controls, mitigations, numbers, wording, and scope
  match the current source text? If the pack declares a "source governs" principle, flag any
  artefact that lacks that disclaimer or appears to override rather than distil the source.
- **Completeness:** are all owning-source topics that should surface in the pack reflected in at
  least one artefact? Does the source reference an artefact that does not exist (gap)? Does the
  index match the files on disk (flag missing files and orphan files)?
- **Domain accuracy** (artefacts citing regulations, standards, or technical specifics): are cited
  provisions, version numbers, control names, threat references, and obligations accurate and
  current against the owning source and any local reference mirror the manifest names? This is a
  targeted accuracy pass; escalate substantive uncertainty to the repo's full review tool
  (`sc-content-review`).
- **Standalone quality** (every artefact, on its own merits): is it written at the right
  professional altitude for the declared audience; does it solve its problem with minimal friction
  (no bureaucratic bloat, no missing decision branch, no silently-failing config); does it follow
  best practice for its artefact type (e.g. STRIDE/PASTA for threat models, NIST IR phases for
  playbooks, binary verifiable items for checklists, sufficient metadata for control catalogues);
  and could a practitioner with the source but without the author actually use it?
- **Structure and hygiene** (judgement only — mechanical facts are pre-gated): stable IDs present;
  internal cross-references resolve; owning-source pointers match current numbering; headings and
  tables internally consistent. **Do not** re-eyeball long dashes or structured-data
  well-formedness — those are owned by the §2 pre-gate; trust the gate.

Drive the lens set from the manifest. If the manifest names a different or reduced set, run that
set; do not bolt on a lens the project did not ask for.

## 5. Consolidate and report

If the manifest names a `report_dir`, write the full report there
(`<report_dir>/companion-audit-<datestamp>.md`); otherwise return it inline. Structure: a
one-paragraph verdict (faithfully aligned / manageable drift / critical divergences that must be
fixed before shipping); severity counts per category; per-artefact findings (severity | finding |
location in artefact | location in source | recommended fix); gaps; index mismatches; accuracy-drift
flags; standalone-quality findings; and a prioritised action list naming which artefacts to update
first and which source sections to reconcile against.

**Severity ladder** (carried over verbatim):

- **Blocker:** an artefact actively contradicts its owning source on a material claim, control, or
  obligation; or an artefact referenced in the source is missing; or a playbook/checklist has a
  logic gap that leaves a practitioner unable to proceed (missing branch, undefined escalation,
  unresolvable dependency).
- **Major:** the artefact is outdated (source revised, artefact not); a regulatory/technical
  reference is inaccurate; a required disclaimer or stable ID is missing; the professional altitude
  is wrong for the audience; a best-practice gap materially weakens the artefact.
- **Minor:** style inconsistency; heading mismatch; stale source-number pointer; orphan file not
  indexed; bureaucratic bloat; a missing example that would materially aid usability.

End with one machine-parseable line:

```
VERDICT: PASS — <count> artefacts audited, no blockers or majors
```

or

```
VERDICT: ISSUES — <n> blocker, <n> major, <n> minor across <count> artefacts
```

## 6. The manifest schema (`.claude/companion-review.yaml`)

```yaml
# Per-repo sc-companion-review manifest. Lives at <repo-root>/.claude/companion-review.yaml.
# ${...} paths resolve from ~/.claude/config/projects.json. All paths stay inside <repo-root>.
artefact_index: "books/*/companion/README.md"   # canonical list: artefact IDs, owning source, paths
source_units: "books/*/chapters/*.md"            # the source-of-truth prose the artefacts distil
id_pattern: "AR-NNN"                             # the stable artefact-ID convention to enforce
source_map: "books/*/content-map.md"            # optional: claims/dependency anchor for the map
pre_gate: "python3 scripts/validate-book.py {slug}"   # deterministic gate; run FIRST, settles facts
reference_mirror: "regulatory-sources/"         # optional: local mirror for accuracy checks
context_files:                                   # loaded for context before judging
  - CLAUDE.md
  - shared/
lenses:                                          # the review battery to run, in order
  - faithfulness
  - completeness
  - domain-accuracy
  - standalone-quality
  - structure-hygiene
governs_principle: "where artefact and source diverge, the source governs"   # the pack's rule
report_dir: "books/*/reviews"                    # optional: where to write the dated report
```

## 7. Boundaries

- **Read-and-report only.** Flag divergences; never rewrite source prose or artefacts. Gaps are
  findings, not tasks for this skill — do not create new artefacts here.
- **Deterministic first, then judgement.** Always run the pre-gate before the LLM battery and drop
  from the battery whatever the gate already settled. Never substitute an ad-hoc `grep` for a
  tested gate.
- **Single-repo.** Pinned to one git root (§1); reads/writes only inside it.
- **The pack distils the source, nothing more.** Treat any artefact content that goes beyond the
  source (an out-of-scope claim) as a potential blocker.
- **Manifest-driven, not book-shaped.** Use the index, source map, pre-gate, and lenses the
  manifest declares; never assume book-builder's `companion/` layout in a repo whose manifest says
  otherwise.
