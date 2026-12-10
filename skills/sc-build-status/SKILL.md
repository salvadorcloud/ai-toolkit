---
name: sc-build-status
description: >-
  Report the build and review state of any structured multi-unit project — per-unit status,
  review/lens pass-fail, claims/ledger health, coverage gaps, and open flags needing attention —
  the project-agnostic generalisation of book-builder's book-status. Use when the user says
  "build status", "sc-build-status", "where does this stand", "status report", "show me the
  per-chapter / per-unit state", "what's left to do", "which units are blocked", or wants a
  read-only diagnostic over a structured project (a book's chapters, a doc set's sections, a
  course's modules). Reads the repo's .claude/build-status.yaml manifest to learn where the units
  live and which status/review/ledger fields to report. Purely diagnostic — it never edits.
  Ends with one VERDICT line.
requires:
  # Names the tool for each next action, taken from the HOST manifest, rather than calling any.
  instance: [config/projects.json]
  host: [.claude/build-status.yaml]
  commands: [git]
  mentions_only: [sc-book-build, sc-chapter-write, sc-content-review]
---

# sc-build-status

The project-agnostic analogue of book-builder's `book-status`. It answers one question — **where
does this project stand right now?** — over ANY structured multi-unit project, by reading the
units and their status/review/ledger fields from a per-repo manifest instead of assuming a book.
It is **read-only**: it reports state, it never edits or "fixes" bookkeeping.

> Reference implementation: book-builder's `book-status` skill. Keep the gather→compute→report
> shape, the per-unit table, the claims/ledger roll-ups, the coverage-gap detection, and the
> "next actions" hints. Drop everything book-specific (the hardcoded `books/` layout, the fixed
> consistency/legal/technical/editorial reviewer names) — the unit location and the field names
> all come from the manifest.

## 1. Pin the git root and resolve the manifest

- Resolve the git root: `git rev-parse --show-toplevel` = `<repo-root>` for the whole run. If it
  fails (not a git repo), stop and say so — this skill operates inside one repo and reads only
  inside it. Reject any manifest-declared path that escapes the root via `..`, `~`, or an absolute
  prefix.
- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop) only to confirm `<repo-root>` is the intended project.
- Read the manifest at `<repo-root>/.claude/build-status.yaml` (§6). It declares where the units
  live (a glob), the per-unit status fields to report, the review/lens dimensions, the
  claims/consistency ledger location, and the "next actions" hints. If the manifest is **absent**,
  tell the caller this repo has no `build-status.yaml` yet and offer to scaffold one (§6) — do not
  guess a project's layout.

## 2. Gather (read-only — modify nothing)

- Expand the manifest's `units.glob` relative to `<repo-root>` to enumerate the units. If the
  manifest declares a `project_file` (e.g. a top-level `book.yaml` / `project.yaml`), load it for
  the overall status and metadata.
- For each unit, load the source the manifest points at (a front-matter file, a YAML sidecar, or
  the unit file's own front matter, per `units.status_from`) and read the declared `status_field`,
  the `review_fields` (the lens dimensions), and any `flags_field`.
- If the manifest names a `ledger` (claims registry, consistency ledger, or equivalent), load it.
- If the manifest names a `coverage` source (a skeleton/outline that enumerates the sections the
  project *should* contain), load it to compute gaps.
- With no argument, report the whole project; if the caller names a single unit id, scope the
  report to that unit. Never write.

## 3. Compute

- **Per-unit table:** unit id, title, the declared `status_field` value, each `review_field`
  (e.g. consistency / technical / editorial = pending | pass | issues), and the `flags_field`
  count. Use exactly the field names the manifest declares — do not assume book reviewer names.
- **Claims / ledger health:** if a `ledger` is declared, total entries and counts by the declared
  status set (e.g. draft / sourced / verified / disputed for claims; or open items by type —
  contradiction / overlap / terminology / ambiguity / gap — for a consistency ledger).
- **Coverage:** if a `coverage` source is declared, list outline sections with no corresponding
  drafted unit (gaps).
- **Open flags:** anything the units escalate for a human decision, with where each one lives.
- **Staleness:** if the `project_file`'s bookkeeping disagrees with the actual per-unit fields
  (e.g. it claims N final but the units say fewer), **report the discrepancy — do not reconcile
  it.** Surfacing stale bookkeeping is a finding, not a task for this skill.

## 4. Report

A scannable summary: overall project status, the per-unit table, claim/ledger health, open ledger
items, coverage gaps, and a short **next actions** list built from the manifest's `next_actions`
hints (e.g. "3 sections undrafted → <build tool>; 2 disputed claims in U04 → <write tool>; 1
blocker flag in U06"). Use the manifest's declared follow-on tool names in the hints rather than
hardcoding any tool.

## 5. Counts and VERDICT

End with one machine-parseable line summarising the counts:

```
VERDICT: <units total> units (<n> final, <n> in-progress, <n> not-started) — <r> with review issues, <c> claims disputed, <g> coverage gaps, <f> open flags
```

Adapt the count labels to the manifest's declared status set, but always lead with total units and
end the line with the counts of things needing attention. If a category is not configured (no
ledger, no coverage source), omit it from the line rather than reporting zero for a thing that
isn't tracked.

## 6. The manifest schema (`.claude/build-status.yaml`)

```yaml
# Per-repo sc-build-status manifest. Lives at <repo-root>/.claude/build-status.yaml.
# ${...} paths resolve from ~/.claude/config/projects.json. All paths stay inside <repo-root>.
unit_word: chapter                 # what one unit is called (chapter | section | module | page)
project_file: book.yaml            # optional: top-level file carrying overall status/metadata
units:
  glob: "books/*/chapters/*.md"    # where the units live, relative to <repo-root>
  status_from: front-matter        # front-matter | sidecar | project-file — where unit fields live
  id_field: id                     # the unit's identifier field
  title_field: title               # the unit's title field
  status_field: status             # the per-unit build status field
  review_fields:                   # the review/lens dimensions to report, in order
    - consistency
    - technical
    - editorial
  flags_field: open_flags          # field listing items escalated for a human
ledger:                            # optional: claims / consistency ledger to roll up
  path: "books/*/content-map.md"   # where the ledger lives
  kind: claims                     # claims | consistency — picks the status set below
  statuses: [draft, sourced, verified, disputed]   # the states to count
coverage:                          # optional: the outline the project should fully cover
  path: "books/*/skeleton.yaml"    # enumerates the sections that should exist
  section_field: sections          # the key listing expected sections
next_actions:                      # follow-on tool names used in the "next actions" hints
  build: sc-book-build             # what drafts an undrafted section
  write: sc-chapter-write          # what resolves a disputed claim / unit issue
  review: sc-content-review        # what re-reviews a unit
```

## 7. Boundaries

- **Purely diagnostic.** Make no edits, ever. If bookkeeping looks stale versus the unit
  front-matter, say so rather than fixing it.
- **Single-repo.** Pinned to one git root (§1); reads only inside it; never reaches into another
  repo.
- **Manifest-driven, not book-shaped.** Use the field names and unit word the manifest declares;
  never assume book-builder's `books/` layout or its specific reviewer set in a repo whose manifest
  says otherwise.
- **No invented sources.** If the manifest names no `ledger` or `coverage`, omit those sections —
  do not fabricate a claims registry or an outline that the repo does not have.
