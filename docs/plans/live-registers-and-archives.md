# Live registers and their archives: only open work stays in a working file, and a gate holds the line

**Status: Started.** Requested 2026-10-23; steps 1 to 4 landed (#180; #184 with the fix #188;
#191; #195), step 5 in progress. This file records the assessment, the design, the sequence and the open
decisions, so "not yet" stays a decision rather than becoming forgetting.

**Review history.** Three rounds of the eight-lens plan review, 2026-10-23, the loop's cap.
Round 1: six blockers and about thirty majors. Round 2: one blocker and about fifteen majors.
Round 3: two blockers and about ten majors, every one a precision fix. All were accepted and
applied; the lenses were not re-run after round 3. The body owns every claim. **Amended in
execution, step 3:** converting the archive-chat manifest's destinations to register keys was
moved from step 3 to step 5. The skill only learns to resolve a register key in step 5, so the
conversion in step 3 would have left routing unable to find its destinations for two steps. The facts in "What
was found" were re-verified against the default branch after the 0.9.0 release landed during the
review.

## What was asked for

A way to manage the repository's log and history files, the ones that hold debt, plans,
decisions taken and decisions still needed, such that:

- the main files hold only what is live and relevant;
- anything denied, superseded, done, withdrawn or otherwise closed moves to an archive version
  of the file;
- the archive exists for history and audit and is not read in regular work;
- the rule is defined with the two reference repositories in view (the public-tier site
  repository and the private-tier information security management system repository, "the ISMS
  repository" below), and is carried by the gitops machinery and the project skills,
  documentation sync included, rather than by memory.

## What was found

The files named in this section were read on 2026-10-23 at the head of the default branch,
after the 0.9.0 release. The reference repositories were read the same day, from a survey.

### This repository

Three files behave as registers, a directory of plans behaves as a fourth, and two of the three
files already hold closed items among open ones.

| File | Size | Shape | Status today |
|------|------|-------|--------------|
| `docs/decisions/log.md` | 3209 lines, 124 entries | One `## TK-NNN` section per decision, a hand-kept summary table at the top | The table lists 50 of the 124 entries. 85 entries carry the status on the first line after the heading in bold; 39 carry it on the second line in italics. Two entries (TK-056, TK-064) are Superseded and sit among the Active ones. The id gate checks that table rows resolve, not that every entry has a row. Ids 100 to 102 were allocated and renumbered before landing; TK-100 is cited in the decision log and TK-102 in the debt register. |
| `docs/plans/inherited-debt.md` | 1141 lines, 32 entries | One `## ` section per problem, status in a trailing bullet, no ids | Eight entries are resolved or closed in place: four say so in their heading, two in a status bullet only, and two in a bold sentence at the end of the body written by pull requests that landed during this review. The file's own header says a resolved entry is "marked resolved and kept". Three entries have no status bullet at all. Sessions appending concurrently have collided on the same line. |
| `docs/plans/queued-generalisations.md` | 27 rows | A table, no ids, no status column | The file says an item whose trigger fires "is no longer queued, it is work", and nothing records where it went. |
| `docs/plans/*.md` (five plans before this one) | 104 to 677 lines each | A bold Status line at the top, free text | See the plan table below. The plan-structure gate counts the two register files as plans, so its "inherited backlog" of three is one plan and two registers. |
| `CHANGELOG.md` | 1079 lines | Release sections under an Unreleased heading, newest first | A chronological log, history by nature. Out of scope here. |

The five plans, with the status each would take under the vocabulary this plan declares:

| Plan | Status line today | Target |
|------|-------------------|--------|
| `docs/plans/debt-closure.md` | planned, not built (2026-09-02) | Started or Built after re-verification, step 6 |
| `docs/plans/gate-registry.md` | planned, not built | Planned |
| `docs/plans/hardcoding-gate.md` | step 1 built; steps 2 to 4 not done | Started |
| `docs/plans/import-tools.md` | planned, not built | Planned |
| `docs/plans/sc-slack-persuasion.md` | built 2026-09-25, with owed items in its section 9 | Built, after its owed items move to the queue, step 6 |

The repository's own doctrine already wants most of this. Goal G29 says deletion is normal and
supersession carries a pointer, and is marked Partial. Goal G54 says decisions are append-only
and superseded ones are marked, never deleted. TK-091 says an id freezes when it lands. The
docs standard (`config/docs/standard.md` section 3) treats plans as unmanaged areas that are still
link-checked and token-scanned. What is missing is the split itself, the vocabulary that makes
the split mechanical, and a gate.

### The site repository (public tier)

- No decision log, no debt register, no changelog file. Roadmap items are retired by deletion,
  so the record that a thing was planned disappears with the plan. Shipped dependency bumps sit
  inside the live "deferred" list.
- The structural page carries an append-only "Recent changes" log that is about 1240 of the
  file's 1480 lines, in two orders and two separator styles.
- The plan folder is also the plan archive, by rule, so a finished 4249-line plan whose todos
  all still read `pending` sits beside the live ones. A superseded plan stub cannot be removed
  because a gate requires its filename.
- Status is duplicated: efficiency proposals carry it in their headings and again in an
  adoption ledger, and eight proposals have no ledger row at all.
- The gates claim more than they check: the roadmap gate verifies that headings and filenames
  exist, nothing about status, dates or ids.

### The ISMS repository (private tier), by pattern

- A written rule already splits documents into current, open and closed, to be applied as each
  file is next amended. Nothing enforces it.
- Chronological logs are archived by period, moved whole, with a pointer table left behind.
  That is the right pattern for a log.
- Status is written in more than one convention, so the one gate that parses status reads only
  some of it. Duplicate rows in a log are invisible to a set-based check.
- Two properties of its gate runner are worth copying: a gate that read zero files fails rather
  than passes, and every warn-level gate carries the date it becomes blocking.

### What the three repositories agree on, by failing the same way

Closed items stay in live lists because moving them is a chore nobody is reminded of. Status is
written in whatever form the author had to hand, so no tool can read it. Ids are either absent
or not unique across the files that hold them. A record that is deleted rather than archived
takes its reasoning with it. Each of those is a thing a gate can hold, and none is held today.

### Demand

Extraction is demand-driven (TK-016, G61). The second project's need is on record: the ISMS
repository wrote the rule itself and cannot enforce it, the site repository has lost records by
deleting them, and this repository has the same mixed files. The gate is therefore built as a
fleet tool from the first commit, judging only repositories that declare registers (the
declared-mode rule of TK-058), so no host receives a gate it never agreed to.

### Relation to G30

G30, the governed-document profile, is queued: front-matter identity and lifecycle fields,
generated indexes, a cross-reference graph and a check mode. This plan takes the part of it
that registers need, an id and a status per entry and a generated index, and leaves front matter
and the cross-reference graph queued. Step 3 amends the G30 text and its queue row to say so.

## Goals

1. **A working file is a list of open things (G29, G60).** Someone opening a register, and every
   agent that loads one as context, reads only entries whose status is live. The size of a live
   file is proportional to open work, not to the repository's age.
2. **Nothing is lost (G54, TK-091, execution doctrine section 4).** Every entry that ever landed
   on the default branch exists afterwards in exactly one of two files, as Move defines, under
   the id it landed with. Moving is not deleting.
3. **Status is a controlled vocabulary, so the split is mechanical (G56).** Each register
   declares its live and terminal statuses. A person sets the status; the tooling moves the
   entry.
4. **The rule ships with its enforcement (G7, G12, G42, G49).** In this repository the gate runs
   in the test suite, in pre-push through `gitops.repocheck`, in continuous integration (CI), and
   after every routing the archive-chat skill performs. From step 8, where `--strict` is switched
   on ("the flip"), a terminal entry cannot reach the default branch inside a live file. In a
   consuming repository the gate runs where that repository's repocheck names it, and nowhere
   else.
5. **The archive is a reading surface of last resort (G60).** Every manifest, skill and lens
   that reads a register is pointed at the live file. The archive is reached only when a cited
   id resolves into it or an audit asks for history, and it says so in its first line.
6. **It generalises by declaration, not by copy (G35, G36, G61).** The toolkit adopts it first
   (G8). Each other repository declares its registers, prefixes and vocabularies in its profile,
   and the same gate judges them. A repository that declares nothing gets one line and exit 0.

**Non-goals.** This section owns the scope boundary. The plan does not restructure
`CHANGELOG.md` or split any chronological log by period; it states the rule for that kind and
stops. It does not migrate the two reference repositories' content: it gives the public one a
declaration it could adopt and leaves the private one to adopt register by register. It does not
build the rest of G30. It does not shrink the live decision log beyond the two Superseded
entries: that waits on Absorbed being used (D3). It does not rewrite the backticked plan path in
the 0.7.0 changelog entry, which is history and exempt from the docs-claims gate.

## What already exists, and must not be rebuilt

| Thing | Where | Relation to this plan |
|-------|-------|-----------------------|
| Decision ids unique, summary rows resolve | `scripts/check-decision-ids.sh` | Its duplicate-id check becomes C3. Its two table checks retire with the table (D7). The script stays, with a warning, until the removal release. |
| Plan structure gate | `scripts/check-plan-structure.sh` | Enumerates `docs/plans/*.md` through `git ls-files`, so an archived plan leaves its scope. It gains a skip for the register files (Integration). |
| The id-freeze rule | TK-091, `docs/conventions.md` | Extended to every register and to the pair. |
| Repository profile as the one declaration point | `.claude/profile.yaml`, `schemas/repo-profile.schema.json` | Gains a `registers` block. The top level is closed, so the schema lands before the profile. |
| Profile validator | `scripts/validate.py` | Implements type, enum, const, required, properties, pattern, items and a literal `additionalProperties: false`, nothing else. So the schema types the block and the module validates its body. |
| Generated state must say so | `scripts/check-generated-state.sh` | Judges the new indexes without change. |
| Drift audit | `bin/sct` audit | Blocks on a declared `state` path that does not exist, which fixes when each declaration may land. |
| Staged gates | TK-025, `scripts/check-plan-structure.sh` | The advisory-until-zero pattern this gate copies, with a `--strict` flag. |
| Deprecation path | `docs/deprecation.md` | Removing a script is breaking: announce with the removal version, keep it working for at least one minor release, remove. |
| Release numbering | `scripts/check-version-bump.sh`, `scripts/release.sh` | The number is derived from the range: under 0.x a breaking change bumps the minor, anything else the patch. The release commit writes `VERSION` and one changelog heading and nothing else. Release notes are written in the pull requests that made the changes. |
| Docs gate, docs standard, docs-sync manifest | `scripts/check-docs.sh`, `config/docs/standard.md`, `.claude/docs-sync.yaml` | Excluded globs are still link-checked and token-scanned, which is the standing the archive needs. |
| Routing of session outcomes | `.claude/archive-chat.yaml`, `skills/sc-archive-chat/SKILL.md` | Destinations already point at the live files. |
| Plan review | `.claude/plan-review.yaml`, `skills/sc-plan-review/SKILL.md` | The rule library is the live log; Active is exactly what the live file holds. |
| PR pre-steps | `.claude/open-pr.yaml` | Already runs the docs sync before branching. |
| Range-aware gate in CI | `.github/workflows/ci.yml`, step "Version agrees with the range" | The form C5 copies: a `--range` over the base ref passed through `env`, on the full checkout, with no shallow fetch. The docs-moved step's shallow fetch is the known defect to avoid. |

## What is genuinely missing

1. A declared vocabulary of statuses per register, split into live and terminal.
2. An archive location, a banner that identifies an archive, and the rule for what may read it.
3. Ids on the debt register and the work queue, and one status grammar across all registers.
4. A gate that holds placement, id uniqueness across the pair, resolution of every cited id, and
   preservation of every id that ever landed.
5. A generator that moves terminal entries, recomputes their links, and emits the indexes, with
   a check mode that is the gate's placement check (G49).
6. A lifecycle for plan documents as whole files.
7. The wiring, owned by the Integration table.

## The design

### Vocabulary

- **Register.** A file, or a directory of files, whose entries each have an id and a status,
  where the set of open entries is the thing people read.
- **Chronological log.** A file whose entries are dated and never change state. Not a register.
- **Live file.** The register as it is read in regular work. Holds entries whose status is live.
- **Archive.** The file at the derived archive path (see Declaration). Holds entries whose status
  is terminal. A live file and its archive are **the pair**.
- **Header.** The text of a live file above its first entry. A `files` register has none.
- **Live status** and **terminal status.** Live means the entry still binds or still needs
  doing; terminal means it is finished with. Which class a status belongs to is declared, and it
  is the only property of a status that C2 reads.
- **Status token.** The bold text `**Status:**` in a section, the `Status` column in a table, or
  the bold `**Status:` opening a plan file. The status word follows it.
- **Archive banner.** The fixed first line of every archive file, exactly:
  `<!-- ARCHIVE: closed entries, kept for history and audit. Nothing here binds. Regular work reads <live path>. -->`
  with the live path, or for a `files` register the live directory, substituted.
- **Generated marker.** The marker `scripts/check-generated-state.sh` already requires in the
  first lines of a generated file.
- **C1 to C9.** The checks defined in "The gate and the generator".
- **Outstanding count.** The number of C1 to C6 and C8 findings the gate reports without
  `--strict`. The flip needs it at zero.
- **Move.** Copying an entry from the live file to the archive and deleting it from the live
  file, in one commit. The copy is verbatim except that relative links inside it are recomputed
  so each still resolves to the same target, and a moved plan file gains the archive banner as a
  new first line. This definition owns "verbatim" wherever the plan uses the word.

### Two kinds of history file

Registers split by state, which is this plan. Chronological logs split by period: when a log
passes a size the repository declares, the oldest complete period moves out whole into a dated
archive file, with one pointer row left behind. The gate for logs is a later plan.

### Declaration

The profile gains a `registers` block and a sibling top-level key, `archive_index`, required
once any register is declared. The YAML below is the single owner of which statuses exist; the
prose after it owns what each means.

```yaml
registers:
  decisions:
    live: docs/decisions/log.md
    shape: sections
    prefix: TK
    live_statuses: [Active]
    terminal_statuses: [Superseded, Withdrawn, Absorbed]
    never_landed: [TK-100, TK-101, TK-102]   # allocated together, renumbered before landing
    index: docs/decisions/README.md          # optional; sections registers only
  debt:
    live: docs/plans/inherited-debt.md
    shape: sections
    prefix: TD
    live_statuses: [Open, Accepted]
    terminal_statuses: [Resolved, Closed, Withdrawn]
  queue:
    live: docs/plans/queued-generalisations.md
    shape: rows
    prefix: TQ
    live_statuses: [Queued, Triggered]
    terminal_statuses: [Done, Dropped, Superseded]
  plans:
    live: docs/plans
    shape: files
    live_statuses: [Planned, Started]
    terminal_statuses: [Built, Withdrawn, Superseded]
archive_index: docs/archive/README.md
```

**The archive path is derived, never declared.** Take the live path, strip the leading docs root
(`docs_root` from `.claude/docs-sync.yaml`, default `docs`), and prefix `<docs_root>/archive/`.
A live path outside the docs root is mirrored whole under that prefix. So the live log's archive
is docs/archive/decisions/log.md, the debt register's is docs/archive/plans/inherited-debt.md,
and a plan's is docs/archive/plans/<name>.md. For a `files` register the pair is directory to
directory, matched by file name. On both sides the module skips any path that is the live or
archive path of another declared register, so the debt and queue files are never read as plans.

**What the schema holds, and what the module holds.** The schema types `registers` as an object
and `archive_index` as a string, and nothing more, because register names are free-form and the
validator cannot express per-name bodies. The module validates each body and exits 2 on a
breach. The rules:

- `live`, `shape`, `live_statuses` and `terminal_statuses` are present; `shape` is one of
  `sections`, `rows`, `files`.
- Every status is in exactly one of the two lists.
- `prefix` is present for `sections` and `rows` and absent for `files`, whose id is the file name
  without extension. Every prefix is unique within the repository.
- `index` is allowed on `sections` registers only, because its opened date comes from the
  `**Date:**` field.
- Every `live` path is tracked; a directory counts when it contains at least one tracked file.
- Every `never_landed` id matches the register's prefix.

A profile with no `registers` key has no registers: the gate prints one line saying so and exits
0.

### Entry grammar

**Sections.** The heading is `## <PREFIX>-<NNN>. <title>`; the gate also accepts a comma after
the id, because the live log uses both. The title is the heading text after the id, and any
migration preserves it. The first non-blank line after the heading is the status line:

```
**Date:** 2026-08-28. **Status:** Superseded by TK-096, 2026-09-01.
**Date:** 2026-10-02. **Status:** Open. **Verified:** 2026-10-14.
```

The date after `**Date:**` is the opened date. The status word is the first word after the status
token and must be in the declared vocabulary. For a terminal status, the closed date is the first
ISO date after the status word on that line, and C1 requires one; the rest of the line may carry
a pointer: an id, a pull request number, a path or a reason. A live debt entry may carry a
`**Verified:**` date, which C9 reads; an Accepted entry's review date is that field. Nothing
after the status line is parsed. Before the migration, `sections` enumerates every `## ` heading,
so a heading with no id is a C1 finding and never a zero set.

**Rows.** The table has an `Id` column and a `Status` column; the title is the first other
column. The status cell's first word is the status word; for a terminal status the closed date is
the first ISO date after it, and the cell may carry a pointer. Before the migration, `rows`
enumerates the body rows of the first table, so a missing column is a C1 finding and never a
zero set.

**Files.** The first bold span of the file opens `**Status: <word>.**`. The first ISO date after
the status word is the request date for a live plan and the closed date for a terminal one. The
title is the first `# ` heading. A plan is Built only when every step of its Sequence has landed
or has been moved to a queue row or a debt entry with a pointer back. That judgement is a
person's, and the plan-review completeness lens checks it; the gate checks only placement.

**Decision statuses.** Active: binds. Superseded: a later decision replaces it, pointer.
Withdrawn: the decision was wrong and nothing replaces it. Absorbed: the rule the decision
carried is now stated by a named convention or gate, pointer to it; the reasoning is history
(D3).

**Debt statuses.** Open: exists and is not fixed. Accepted: a standing risk someone has accepted,
live because it is a live risk, reviewed by its `**Verified:**` date. Resolved: fixed, pointer to
the change. Closed: no longer applies, reason given. Withdrawn: the claim was wrong. The
qualifiers "narrowed" and "widened" that `docs/plans/inherited-debt.md` uses today go after the
status word.

**Queue statuses.** Queued: waiting on its trigger. Triggered: the trigger fired and the work is
in flight, pointer to the plan or pull request. Done: landed, pointer. Dropped: declined, reason
given. Superseded: another row or a plan replaces it, pointer.

**Plan statuses.** Planned: written, nothing built. Started: at least one step landed. Built: see
above. Withdrawn: abandoned, reason in the status line. Superseded: another plan replaces it,
pointer.

### The gate and the generator

One Python module, scripts/registers.py, with two modes: `check` and `sync`. It lives under
`scripts/` because that is what the gates vendoring profile ships, and it is the entry point a
consuming repository runs. scripts/check-registers.sh wraps `check` for this repository's suite
and CI, and a `registers` dispatch case in `bin/sct` is a thin alias for people. The module
needs the YAML library only when a `registers` key exists: it tests for the key with grep first,
exits 0 with one line when absent, and exits 2 when the key exists and the library does not.

| Check | Finding | Under `--strict` |
|-------|---------|------------------|
| C1 grammar | an entry with no id, an id with the wrong prefix, no status line, a status word outside the declared vocabulary, or a terminal status with no closed date | block |
| C2 placement | a terminal status in a live file, or a live status in an archive | block |
| C3 uniqueness | an id used by two entries across the pair | block |
| C4 citations | a `<PREFIX>-<digits>` token starting at a non-alphanumeric boundary, in any tracked text file outside the tests directory and outside fenced blocks, that no entry in the pair carries and `never_landed` does not list | block |
| C5 preservation | an id present in the pair at the base and absent at HEAD. The base is `--range` (a git revision range, `<base>...HEAD`) when given; else the merge-base with the default branch, resolved from `git config gitops.defaultbranch`, then `default_branch` in `.claude/open-pr.yaml`, then `origin/HEAD`, then `origin/main` or `origin/master`. Under `--strict` an unresolved base exits 2 | block |
| C6 banner | a derived archive path whose first line is not the archive banner; or, for a `sections` or `rows` register, a live file whose header does not link its archive once one exists | block |
| C8 indexes | a declared index, or the archive index, that a regeneration would change | block |

Without `--strict`, C1 to C6 and C8 are reported and counted and the exit is 0. Two conditions
are never advisory. C7: a declared live path that is not tracked, or a declared pair that parses
to zero entries, exits 2 in every mode, because a check that read nothing is not a pass. An
unreadable or schema-invalid profile also exits 2. C9, a live debt entry whose `**Verified:**`
date is older than 90 days (D6), is a warning in every mode. Enumeration is through
`git ls-files`, so a symlinked or ignored path never participates. Fixture tests invoke
`--strict` explicitly. The repository-level run in the suite and in CI is without it until step 8.

`sync` does three things and never changes a status word (D5):

- **Move.** For every terminal entry in a live file, append it to the archive under the same id,
  recompute its relative links, and delete it from the live file. Create a missing archive with
  its banner, and for a `sections` or `rows` register add the header link to the live file. For a
  plan, move the file, prepend the banner, recompute its own relative links, and rewrite every
  relative link to it across tracked markdown; the docs gate then re-verifies all of it. The
  `files` register's live directory has no header; the archive index is what points from it to
  its archive.
- **Index.** Emit each declared `index` as a table of that register's live entries (id, title,
  status, opened date), and emit the archive index as one table of every archived entry
  (register, id, title, closed date, archive path). Both carry the generated marker and are
  listed under `state.generated` in the pull request that creates them. The hand-kept table at
  the top of the decision log is removed in the migration (D7).
- **Check.** `check` reports whether a `sync` would change anything, which is C2 and C8 by
  construction (G49).

### The archive

- **Who reads it.** Nothing by default. Skill manifests, lens grounds and routing destinations
  name live files only. Two readers are allowed: a citation resolver following an id, and an
  audit asked for history. The archive-chat skill's already-routed search reads the pair so a
  closed finding is not reopened by a session that did not know it had closed. The enforcement
  point is C6; the rest is convention, and Goal 5's success criterion greps for it.
- **Standing.** Archive files are authored state (`state.authored`), declared in the pull
  request that creates each, as a directory entry once the directory exists. The indexes are
  generated state.
- **Growth.** The archive is append-only and grows. Past 2000 lines the gate warns, and the
  period-split rule for chronological logs applies to it as a later step.

### One declaration per project

A project's registers are managed from one place, its profile, and everything else refers to
that place rather than repeating it (G17, G36).

- **Paths are stated once.** A manifest that needs a register names it by its key, never by its
  path: the archive-chat manifest's destinations become `{register: debt}` in place of a file
  path, and the skill resolves the live file from the profile. Where a manifest must hold a path
  the profile also holds, `scripts/check-single-source.sh` fails on disagreement, as it already
  does for the keys the profile owns (D10).
- **A standard layout, with the toolkit as the exception that declares its history.** The docs
  standard names the default registers a project carries and where they live under the docs
  root: a decision log at decisions/log.md, a debt register at plans/debt.md, a work queue at
  plans/queue.md, a plans directory, and the archive directory. A fresh project gets that block
  written into its profile by `sct init`, commented out until the owner uncomments it, and the
  docs sync scaffolds a declared live file that does not yet exist from a register template
  (header, grammar reminder, one example entry), in sync mode only. This repository keeps its
  historical file names by declaration (D8), which is what the declaration is for (D11).
- **One view per project, one roll-up per fleet.** `check` gains a `--status` form that prints,
  per register, the live and terminal counts, the outstanding count and the oldest unverified
  entry; sct registers exposes it. In fleet mode the docs auditor already runs the deterministic
  gate per repository, and its verdict line gains that summary, so the fleet docs audit is the
  roll-up. The fleet sweep stays unchanged: it judges toolkit coverage, not documentation.

### Where it sits in the existing workflow

No new skill and no new ceremony. Each existing step gains one behaviour, and the same four
events a session already produces are what drive the registers.

- **A session finds a problem or defers work.** The archive-chat skill routes it, as today, into
  the debt register or the queue. The entry now arrives with an id and a status line, because the
  skill writes the destination's grammar, and `post_route` runs the gate on what it wrote.
- **A pull request fixes it.** The author sets the entry's status to Resolved with the pull
  request as pointer, in the same change, which is the same-PR rule G14 already states for docs.
  The open-pr skill's existing pre-step, the docs sync, runs `sync`: the entry moves to the
  archive and the archive index regenerates before the branch is cut. Pre-push runs the suite,
  the suite runs the gate, CI runs it again, and the land-pr skill merges as it does today. The
  id freezes at landing, which TK-091 already says for decisions.
- **A session takes a decision.** The archive-chat skill appends it Active, as today. When a
  later decision replaces it, the skill routing the new one marks the old one Superseded, and
  the next pull request's pre-step moves it. The plan-review skill's process-locked lens keeps
  reading the live log as the set of Active decisions, and resolves a cited archived id through
  the archive index.
- **A plan is written, built, or abandoned.** The plan-review skill reviews it before adoption,
  as now, and its completeness lens checks a Built claim against the plan's own Sequence. The
  person landing the last step sets the status; the next pre-step moves the file and rewrites
  links to it.
- **A repository adopts it.** Nothing changes in its hooks. It uncomments the default block
  `sct init` wrote, names the gate in its repocheck or CI, and the docs sync scaffolds any live
  file that does not yet exist. The gitops audit, the land-pr skill and the fleet sweep are
  untouched; the fleet docs audit carries the per-repository status.

### Integration

This table owns every surface the plan changes. The Sequence refers to it by step. No link or
backticked path to an archive file appears anywhere before the step that creates that file.

| Surface | Change | Step |
|---------|--------|------|
| `schemas/repo-profile.schema.json`, `.claude/profile.yaml` | The `registers` block and `archive_index`, typed as object and string. Schema first, profile second, same pull request. No `state` entries yet. | 2 |
| scripts/registers.py, scripts/check-registers.sh | The module, its body validation, and the wrapper. | 2 |
| `bin/sct` | A `registers` dispatch case and usage line, with `check`, `sync` and `status`; the audit gains a pass that resolves each declared live path and each archive path once one exists; `init` writes the default `registers` block commented out. The docs-claims gate reads the dispatch, so this lands with the documentation. | 2 |
| `scripts/check-single-source.sh` | Register paths join the keys the profile owns, so a manifest that repeats one and disagrees fails. | 2 |
| `tests/run.sh` | Runs the repository check without `--strict`. Fixtures with `--strict`, each in both directions: a terminal entry in a live file; a lost id; a zero-entry register; an unresolved base; a branch behind the base tip still reaching a verdict; a `never_landed` token; a planted `TK-` token in a fenced block; a token inside a longer word, such as `UTF-8` against prefix `F`; no `registers` key with no YAML library; a moved entry with a `../` link; a moved path-bearing entry still passing the hardcoding and public-readiness gates; each body-validation rule (a status in both lists, a duplicate prefix, `prefix` on a `files` register, a missing `prefix`, an untracked live path, a `never_landed` id with the wrong prefix, `index` on a `rows` register); `sync` leaving every status word unchanged; a fixture host carrying the public reference declaration below passing on a clean pair and failing on a planted terminal row; the plan-structure skip with and without a declaration. The existing id-gate fixtures pass unchanged. The home-path grep excludes the archive directory. | 2 |
| `.github/workflows/ci.yml` | One step, "Registers hold only open work", advisory until step 8. It takes the form of the "Version agrees with the range" step: `--range "origin/$BASE_REF...HEAD"` with the base ref through `env`, on the full checkout, with no shallow fetch, and it sits before the docs-moved step so that step's shallow fetch cannot shorten its base. On push and schedule C5 is skipped with a notice. The comment above the plan-structure step is reworded to one inherited plan. | 2 |
| `CHANGELOG.md` | Under Unreleased, Added: the module, the wrapper, the subcommand and the profile keys. Changed: the plan-structure skip, the docs-claims prefix test and the two path exemptions. Upgrade action: none until a repository declares registers; re-vendor to receive it. | 2 |
| `scripts/check-doc-claims.py` | The history exemption becomes a prefix test and covers the archive directory, and only that. | 2 |
| `gitops/lib/check-hardcoding.sh`, `.claude/hardcoding-allow` | The path exemption gains the archive plans directory; the allow list gains the archive log with the same justification. A relocation of an existing exemption, not a widening. | 2 |
| `scripts/check-public-ready.sh` | The attribution exemption gains the archive decisions directory. | 2 |
| `config/style-blocking-paths.txt` | Gains the archive directory, spelt as a repository-root prefix like its neighbours. | 2 |
| `.claude/docs-sync.yaml` | `exclude` gains `archive/**`, relative to the docs root like its neighbours. | 2 |
| `scripts/check-plan-structure.sh` | When grep finds a `registers` key it asks the module for the live paths of `sections` and `rows` registers and skips them; otherwise it behaves as today. Its header count of inherited plans is reworded to one. | 2 |
| `scripts/check-coverage.sh` | The `*.md` and `*.py` owner text names the registers gate. Documentation, not a new claim. | 2 |
| `docs/features-and-usage.md` | The subcommand and the gate documented; the old script's line marked deprecated. | 2 |
| `scripts/check-decision-ids.sh` | Prints a deprecation warning that says it judges the live file only, names the pair-wide gate as its replacement, and names the removal relatively: "removed in the first minor release after the first minor release that carries this warning, see docs/deprecation.md". Then runs its original body unchanged. Honours `SCT_DECISION_LOG` as today. Lands with the announcement. | 3 |
| `docs/decisions/log.md` | One new entry recording: the policy; the G29, G30 and G54 amendments; the doctrine wording; the retirement of the two table checks; the migration allowance (D9); Absorbed; that a removal named relatively satisfies the deprecation policy's "gives the removal version" because release numbers are derived at cut; that the announcing release's own patch or minor standing does not count as the release of warning, so the removal is the minor after the first minor that carries the warning; and the step 8 departure from the gate-promotion path for this repository's own CI (count zero, visible since step 2, the owner's merge of that step as acceptance), on the TK-120 precedent. Its id is allocated from the default branch at landing, scanning the pair (TK-091). The header is rewritten for the pair. | 3 |
| `CHARTER.md` | G54 reads "append-only as a pair; an entry moves between the two once; superseded decisions are marked, never deleted", and its pointer names C3 and C5. G29 stays Partial and names the advisory gate. G30 names the part this plan takes. | 3 |
| `config/execution-doctrine.md` | Section 4 says the log is a pair and a move is not a deletion. | 3 |
| `docs/plans/inherited-debt.md`, `docs/plans/queued-generalisations.md` | Headers: "marked resolved and kept" becomes "kept in the pair"; "no longer queued, it is work" becomes the Triggered status. The G30 queue row names the part this plan takes and what stays queued. | 3 |
| `docs/conventions.md` | The decisions row names the new gate and the retirement; a new row for registers and the archive; the id-freeze paragraph says allocation scans the pair. | 3 |
| `config/docs/templates/plan.md` | The status line reads `**Status: Planned.**` with a date. | 3 |
| `config/docs/standard.md`, `config/docs/templates` | A section "Registers and archives" stating the rule, the default layout (D11), the archive location literally as the archive directory under the docs root (so Goal 5's grep finds it), and the gate; section 3 says the docs sync may move entries between a pair while never editing them. Two templates, a `sections` register and a `rows` register, each a header, a grammar reminder and one example entry, with paths as code spans and not links (TK-056). | 3 |
| `CHANGELOG.md` | Under Unreleased, Deprecated: `scripts/check-decision-ids.sh`, replacement named, removal in the first minor release after the first minor release that carries this entry. | 3 |
| `.claude/archive-chat.yaml`, `tests/run.sh` | `post_route` names the new gate in place of the old script. A fixture reads `post_route` from the manifest and executes each command. | 3 |
| `.claude/profile.yaml`, `docs/README.md`, `.claude/plan-review.yaml` | `state.generated` gains the decisions index and the archive index; `state.authored` gains the archive decisions directory; the docs index gains the archive row; the accuracy, goals-and-success and process-locked lenses ground id resolution in the archive index as well as the live log; the allocation sentence in the process-locked lens says the scan covers the pair. All in the pull request that creates the index. | 4 |
| `.claude/profile.yaml`, `skills/sc-archive-chat/SKILL.md`, `.claude/archive-chat.yaml`, `schemas/manifests/archive-chat.schema.json`, `tests/run.sh` | `state.authored` gains the archive plans directory. A destination may read `{register: <key>}`, resolved through the profile, and this repository's four file destinations become register keys, in the same pull request that teaches the skill to resolve them; a fixture resolves each register destination against the declared registers. The skill's routing rules gain three points: search the pair before routing, so an item already closed is reported as already-routed and never reopened; write every routed item in its destination's grammar, which means the next free `TD` or `TQ` id, a status line with the opened date and the status word Open or Queued, and a `**Verified:**` date on a finding, so the gate in `post_route` passes on what routing just wrote; and, when a routed decision supersedes an existing one, set the old entry's status to Superseded with the pointer, which is the operator's decision carried by the skill and not a tooling change (D5 binds `sync`). The file is at 398 of 400 budgeted lines, so the pull request trims as much as it adds, or moves the grammar to the standard's new section and points at it. Reference page and `requires` updated. | 5 |
| `docs/plans/queued-generalisations.md` row for the live run of `docs/plans/sc-slack-persuasion.md` | Retargeted before that plan moves: its outcome is recorded on the row, not in the plan. | 6 |
| `skills/sc-docs-sync/SKILL.md`, `agents/sc-docs-auditor.md` | A step after deterministic validation: run the gate; in sync mode run `sync` first, and scaffold a declared live file that does not exist from its template, which clears the C7 exit the audit would otherwise give. The auditor reports the gate's findings with the severities above and carries the `--status` summary in its verdict line, which is the fleet roll-up. Reference pages and `requires` blocks updated in the same pull request. | 7 |
| `skills/sc-plan-review/SKILL.md` | The completeness lens checks a Built plan against its own Sequence. Reference page and `requires` updated if the file changes. | 7 |
| `.claude/efficiency-optimizer.yaml` | Unchanged, deliberately: the optimiser sees Active decisions and live plans only, which is what the live paths hold. | 7 |
| `.github/workflows/ci.yml`, `tests/run.sh`, `CHARTER.md`, `CHANGELOG.md` | `--strict` on; G29 reads Enforced for register placement, naming the gate, Partial for the rest; a Changed entry saying the gate now blocks here. Promotion with the outstanding count at zero, per `docs/deprecation.md`. | 8 |
| `CHANGELOG.md`, `docs/plans/queued-generalisations.md` | On the release branch, before its pull request, a person edits the Deprecated bullet to the concrete removal number. Two adoption rows enter the queue with this release as their trigger. | 9 |
| `docs/conventions.md`, `docs/features-and-usage.md`, `docs/plans/inherited-debt.md`, `docs/plans/gate-registry.md`, `docs/plans/hardcoding-gate.md`, `tests/run.sh`, `scripts/check-decision-ids.sh` | At removal: the script is deleted; the old fixtures are removed; every other mention is reworded as history or retargeted, including the debt entry wherever the pair holds it by then, and the two in-flight plans for that one name. `docs/decisions/log.md`, `CHANGELOG.md` and `docs/deprecation.md` keep their mentions as history. Left as written until then. | 10 |

### Gitops surfaces

- **Pre-commit and pre-push** are unchanged. Pre-push runs the repository's `gitops.repocheck`,
  which here is the test suite, and the suite runs the gate.
- **A consuming repository** receives the module by re-vendoring and runs it only where its own
  repocheck or CI names it. The line is `python3 .claude/toolkit/scripts/registers.py check --strict`,
  and the adoption queue rows carry it. What a host receives at the announcing release, all
  inert until it declares registers or has an archive directory: the module and its wrapper, the
  profile keys, the plan-structure skip, the docs-claims prefix test, the two path exemptions,
  and the warning in the old script.
- **The gitops audit** is deliberately unchanged. Register hygiene is a documentation property,
  and the docs auditor owns it (Integration, step 7). The audit's CI check already requires the
  host's workflow to exist; which gates that workflow runs is the host's declaration.
- **Opening and landing pull requests** are unchanged. The docs sync already runs as a pre-step
  of every pull request here, and from step 7 it carries the move.
- **The fleet sweep** is unchanged. It judges a host by the host's own repocheck. The two new
  file names contain the word "registers", which an ignore pattern in a host could swallow, so
  `sct vendor --unreleased` is run against each registered host as step 2 closes and again as a
  precondition of step 9 (the TK-112 precedent).
- **Releases falling due mid-sequence.** The "Release due" CI step will warn during steps 2 to 8,
  which is expected. The announcing release is the first release whose notes carry the step 3
  entry, whenever it is cut; step 9 is that release if none was cut earlier, and otherwise only
  the hand edit and the adoption rows.

### Fleet adoption, by declaration

What the public reference repository could declare, from the survey:

```yaml
registers:
  adoption:
    live: reviews/efficiency-adoption.md
    shape: rows
    prefix: EFF
    live_statuses: [Hold]
    terminal_statuses: [Adopted, Dropped]
  findings:
    live: docs/reports/site-revamp-2026-04/01-findings.md
    shape: rows
    prefix: F
    live_statuses: [Open]
    terminal_statuses: [Resolved, Deferred]
  plans:
    live: docs/plans
    shape: files
    live_statuses: [Planned, Started]
    terminal_statuses: [Built, Withdrawn, Superseded]
archive_index: docs/archive/README.md
```

This block is a fixture in the suite (Integration, step 2), so it is validated rather than
claimed. Its roadmap's deferred-dependency section is a table inside a larger page, which the
three shapes do not cover; a `section` anchor on the `rows` shape would be an additive schema
change when that repository asks for it. A repository that already keeps open and closed tables
in one file adopts the gate register by register, under its own cadence.

## Open decisions

- **D1. Archive location: a mirrored directory under the docs root (TAKEN).** The alternative is
  a sibling file with a suffix beside each live file. The directory wins because one glob
  excludes it from every reader, and because the plan structure gate's `docs/plans/*.md`
  pattern, which git expands across directory separators, would otherwise reach archived plans
  placed under the plans directory.
- **D2. Where registers are declared: the repository profile (TAKEN).** Registers are a fact
  about the repository that several skills read, which is what the profile is for (G36).
- **D3. Absorbed is a terminal decision status (TAKEN, nothing moved by it here).** The live log
  holds 122 Active decisions, most of them post-mortems whose rule now lives in a convention or
  a gate header. Absorbed lets a person archive such an entry with a pointer to the rule's
  owner. Each use is a judgement, made one entry at a time by whoever next touches the rule.
- **D4. Id prefixes for the debt register and the queue: TD and TQ (TAKEN).** Each repository
  declares its own (execution doctrine section 4). Distinct from TK and from the D1, D2 numbering
  plans use internally, which C4 never reads because D is not a declared prefix.
- **D5. Tooling never changes a status word (TAKEN).** A status is a decision; a move is
  bookkeeping. Keeping them apart is what lets `sync` run unattended inside a pre-step, and it is
  TK-096's principle, that a status line is a claim about the past, kept intact. "Tooling" means
  `sync`. A skill acting on the operator's instruction, such as the archive-chat skill marking a
  decision Superseded when it routes the one that replaces it, is the person deciding, and the
  entry it writes records that.
- **D6. Ageing threshold for C9: 90 days, warn only (TAKEN).** A quarter without re-verification
  is a prompt, not a finding.
- **D7. The hand-kept summary table in the decision log is removed, not regenerated in place
  (TAKEN).** A generated section inside an authored file is the mixed case the generated-state
  gate cannot judge. The generated index beside the log is one file with one marker.
- **D8. The debt register and the queue stay under the plans directory (TAKEN).** Moving them
  would break every citation to their paths for a tidiness gain. The plan structure gate and the
  `files` shape learn to skip them instead.
- **D9. The migration allowance (TAKEN).** Steps 4 to 6 may, once: rewrite a status line to the
  grammar while preserving its status word, date and pointers; add a closed date where a
  terminal status has none; write a status line where an entry has none, from its body, including
  a bold "Resolved" sentence at the end of the body; prefix a heading with an id while preserving
  the title text; move a trailing status bullet to the status line; add an `Id` and a `Status`
  column to a table and assign row ids; and re-word a plan's status into the vocabulary, which is
  a person's decision recorded in the step 6 pull request. Nothing else in an entry changes.
  After the migration, the Move definition is the only allowance.
- **D10. Manifests name registers by key, not by path (TAKEN).** The profile is the only file that
  holds a register's path. The alternative, letting each manifest repeat the path and checking
  agreement, keeps two sources and a checker; naming by key removes the second source. The
  single-source check still covers the cases where a path must be repeated.
- **D11. The docs standard names a default layout; a project departs by declaration (TAKEN).**
  Without a default, every project would name its registers differently and nothing would be
  "central" beyond the gate. With one, a project that declares nothing beyond uncommenting the
  default block looks like every other, and this repository's older names are a recorded
  exception rather than the norm.

## Sequence

One pull request per step. Each leaves the repository green.

1. **This plan lands.** Reviewed by the plan-review skill first.
2. **Gate, generator and exemptions, advisory.** Every Integration row marked 2. The outstanding
   count on landing is the migration backlog, stated in the pull request. `install.sh` is re-run
   afterwards so the new scripts are reachable machine-wide, and the ignore-pattern pre-flight
   runs against each registered host.
3. **The policy is recorded.** Every Integration row marked 3. This lands before any entry moves,
   and the old script's warning lands with the announcement it refers to.
4. **Decision log migration.** The 39 italic status lines rewritten to the grammar, the
   hand-kept table removed, TK-056 and TK-064 moved, the banner and header link written, the
   decisions index and the archive index generated, and the Integration rows marked 4.
5. **Debt register and queue migration.** Ids assigned in order of appearance, status bullets
   moved to status lines and written for the three entries that have none, a Status column added
   to the queue, and the eight terminal debt entries moved with their links recomputed: the
   entries on TK-022, TK-056, TK-083 and TK-094, the two lockfile identifiers, the refused release
   tag, the newest release read from local tags, and the version-bump gate. The refused-tag entry
   is Resolved; its remaining open half, if still true, becomes an Open entry of its own. Any
   queue row whose work has landed is marked Done by a person in this pull request, with the
   pointer, and `sync` moves it. Integration rows marked 5.
6. **Plan lifecycle.** Each plan's status rewritten to the vocabulary, per the plan table in
   "What was found". For `docs/plans/sc-slack-persuasion.md`: its owed items become queue rows
   and the live-run row is retargeted, then the file moves. `docs/plans/hardcoding-gate.md`
   becomes Started. `docs/plans/debt-closure.md` is re-verified item by item and marked Started
   or Built with remaining items moved to the registers; its criterion that a closed entry "stays
   in the register" is read as "stays in the pair", and the re-verification note says so. The
   order 4, 5, 6 is fixed: step 6 needs step 5's ids, and step 5 appends to the index step 4
   creates.
7. **Skill wiring.** Every Integration row marked 7.
8. **Flip.** Every Integration row marked 8, with the outstanding count at zero.
9. **The announcing release.** Cut by `scripts/release.sh`, numbered from the range, changelog
   re-read against the tag range (TK-110). Every Integration row marked 9, with the
   ignore-pattern pre-flight first.
10. **The removal release.** The pull request is titled `refactor!:` with a `BREAKING CHANGE:`
    footer naming the Upgrade action, and lands before any other breaking change, so the release
    it makes is the first minor after the release of warning. Every Integration row marked 10.
    Before it: each registered host's `gitops.repocheck`, the registry's `repo_check` fields and
    the hosts' workflows are read for the old script name, since a file grep sees none of those.
    The release is then cut as in step 9.

## Cross-dependencies

| Depends | On | Why the edge is hard |
|---------|----|----------------------|
| 3 | 2 | The decision entry names the gate and its checks; naming machinery that does not exist is the failure the docs-claims gate exists for. The schema lands in 2 before the profile, same pull request, because the audit validates the profile in CI. |
| 4, 5, 6 | 2 and 3 | The migrations are written in the grammar the gate parses, and the first move must not precede the policy that licenses it. |
| 5 | 4 | The archive index exists after step 4; step 5 appends to it and to its `state` declarations. |
| 6 | 5 | Owed items become queue rows and debt entries, which need step 5's ids and Status column. |
| 8 | 4, 5, 6 | Promotion requires the outstanding count at zero. |
| 10 | 3, 9 | The removal follows a full minor release of warning after the announcement, by policy. |
| inside 2 | dispatch and documentation together | The docs-claims gate reads `bin/sct`'s dispatch. |
| inside 2 | the CI step before the docs-moved step | That step's shallow fetch shortens the base every later range step reads. |
| inside 4 | status rewrite, then table removal, then indexes, then `state` declarations | The indexes are generated from parsed status lines, and the audit blocks on a declared path that does not exist. |
| inside 6 | re-home owed items, then move the file | A plan is Built only when nothing in it is still owed. |
| fleet adoption | 9 | A consuming repository receives the module by re-vendoring a released version. |

## Risks

- **False positives in C4.** Mitigated by digits-only tokens at a word boundary, declared
  prefixes only, the `never_landed` list, the fenced-block and tests-directory skips, and a
  fixture that proves each skip.
- **A move looks like a deletion in review.** Mitigated by C5 and by the migration pull requests
  quoting the id set before and after.
- **The archive becomes the thing people grep.** Mitigated by the banner, the indexes and Goal
  5's grep. Accepted residual: a determined reader can read anything.
- **Two sessions allocate the same debt or queue id.** The collision TK-091 records, with the
  same rule: ids reconcile at landing and C3 fails the merge that creates a duplicate.
- **A host adopts a shape the three do not cover.** The survey found two such cases: status
  carried in a heading, and a table that is one section of a page. Each is an additive schema
  change when a repository asks.
- **The context budget of the archive-chat skill.** Two lines of headroom; the pull request
  trims, or the rule moves to the standard and the skill points at it.
- **The default branch moves during the migration.** It did during this review, and closed two
  more debt entries in a form the plan had not seen. C5, the id reconciliation at landing
  (TK-091) and D9's allowance for a closing sentence are what make that safe; the migration pull
  requests rebase, recount and re-run the gate before merging.

## What this plan does not do

The Non-goals paragraph owns the scope boundary. For the avoidance of doubt, three things that
sound like non-goals are in scope and listed in Integration: rewriting every plan's status line,
removing the decision log's summary table, and amending G29, G30 and G54.

## Success criteria

The one that matters: **after step 8, `bash scripts/check-registers.sh --strict` exits 0 on the
default branch, and a fixture pair with one Resolved entry in the live file exits 1 under the
same flag.**

- `grep -cE '^\*\*Date:\*\* [0-9-]+\. \*\*Status:\*\* (Superseded|Withdrawn|Absorbed)' docs/decisions/log.md`
  prints 0 after step 4, and `grep -ciE '\*\*Status:\*\* (resolved|closed|withdrawn)' docs/plans/inherited-debt.md`
  prints 0 after step 5, from a baseline of 5 today (three of the eight terminal entries carry no status token yet).
- `grep -c '^| TK-' docs/decisions/log.md` prints 0 after step 4.
- Every original entry is in the pair. Decisions: `git show <sha>:docs/decisions/log.md | grep -oE '^## TK-[0-9]+' | sort -u`
  compared with `comm -23` against the pair's ids is empty. Debt and queue: every heading title
  and every row title at the pre-migration commit appears once in the pair, and the pair's count
  equals the original (32 sections, 27 rows) plus the new entries the step 5 and step 6 pull
  requests list by id.
- Every id is in exactly one file of its pair: the per-pair intersection is empty.
- Every moved entry is verbatim as Move defines, with the D9 allowances: for each moved id, the
  section is extracted from `git show <sha>:<file>` and from the pair, relative links are
  recomputed in both, the heading id, status line, relocated status bullet and banner line are
  dropped from both, and `diff` prints nothing. The migration pull requests quote the empty
  diffs.
- `bash tests/run.sh` passes, with every fixture the Integration table names present in both
  directions and the existing id-gate fixtures unchanged.
- `bash bin/sct audit` fails when a declared live path is renamed without the declaration
  following, by the pass step 2 adds.
- `bash bin/sct registers sync && git diff --exit-code && test -z "$(git status --porcelain)"`
  passes on a clean tree.
- `bash scripts/check-context-budget.sh` passes after step 5 and after step 7.
- Goal 5: `git grep -l 'docs/archive' -- skills agents .claude config` lists exactly
  `skills/sc-archive-chat/SKILL.md`, `.claude/profile.yaml`, `.claude/plan-review.yaml`,
  `.claude/hardcoding-allow`, `config/style-blocking-paths.txt` and `config/docs/standard.md`,
  and nothing else.
- Goal 4: `.claude/archive-chat.yaml` names the gate under `post_route`, and the step 3 fixture
  executes what `post_route` names.
- D10: `grep -c 'docs/plans/inherited-debt.md\|docs/decisions/log.md\|queued-generalisations' .claude/archive-chat.yaml`
  prints 0 after step 5, and `bash scripts/check-single-source.sh` fails on a fixture manifest
  that repeats a register path with a different value.
- D11: a fixture host whose profile carries the default block, uncommented, with no live files,
  exits 2 under `check` and passes after the docs sync scaffolds the files; `bash bin/sct registers status`
  prints one line per declared register.
- After step 10: `git grep -l 'check-decision-ids' -- . ':!CHANGELOG.md' ':!docs/decisions/log.md' ':!docs/deprecation.md' ':!docs/archive'`
  prints nothing, and `test ! -e scripts/check-decision-ids.sh` passes.
- Negative: the CI step list after step 8 is a superset of today's, checked by diffing the step
  names of `.github/workflows/ci.yml` against the pre-plan commit. No gate is removed or made
  advisory. The docs-claims exemption names only the archive directory. The old script still
  exits 1 on a planted duplicate while it exists.
- Rollback: step 2 is a single revert while step 3 has not landed; after that, reverting 2 means
  reverting 3 first. Step 3's decision entry is never reverted; it is withdrawn by a new entry
  (TK-091). Steps 4, 5 and 6 are each a single revert until the next step lands or any session
  appends to a pair file; after that, restoring is a new migration pull request that moves the
  entries back. Step 6's revert undoes the file move and the link rewrite together. Step 7 is a
  single revert. Step 8 is a single revert of four files. From step 9 a revert is a new release,
  and from step 10 a host that wired the old script name must change the line it wired.

## Acceptance

A reader opening any register in this repository sees only entries whose status is live, and
can find any closed entry by its id in a generated archive index that names the file holding it.
From step 8 the gate holds this on every pull request, and C1 to C4, C6 and C8 on every push,
here and in any repository that declares registers, and the public reference repository has a
declaration, validated as a fixture, that it can adopt in its own pull request.
