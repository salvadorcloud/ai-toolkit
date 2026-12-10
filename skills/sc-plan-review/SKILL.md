---
name: sc-plan-review
description: >-
  Review a PLAN or proposal document — a docs/plans/** version revision, a roadmap change, a
  content-refresh or migration proposal, an RFC — BEFORE it is adopted or executed, the same
  severity-ranked multi-lens way book-builder reviews a chapter, but project-agnostic and driven
  by a per-repo manifest. Use when the user says "review this plan", "review the plan", "plan
  review", "check this plan", "is this plan ready / sound / safe to adopt", "pressure-test this
  proposal", "review before we execute", or wants a plan checked by multiple reviewer lenses
  (accuracy, process / locked-decisions, NDA / source, completeness, sequencing, and any
  conditional lenses) with blocker/major/minor findings. The lens that earns its keep: it
  VERIFIES the plan's claims against the real repo (files, schemas, enums, scripts, CI gates)
  rather than trusting the plan's prose. Reads the repo's .claude/plan-review.yaml for the
  lenses, fans out the sc-plan-reviewer agent once per lens, loops to a bounded cap, and ends
  with one VERDICT line. Audits by default; amends the plan only on request.
requires:
  skills: [sc-review-loop]
  agents: [sc-plan-reviewer]
  instance: [config/projects.json]
  external_repos:
    # The forbidden-token scanner is canonical there and referenced by path, never copied. A
    # repository without it cannot run the deterministic token scan, so a lens grounded in it
    # must say so rather than report a silent pass.
    - salvador-cloud-site
  host: [.claude/plan-review.yaml]
  commands: [git]
  # The sibling pass for finished content, named as what this is NOT a substitute for.
  mentions_only: [sc-content-review]
---

# sc-plan-review

The project-agnostic design-time review pass: it catches a plan that is **wrong, leaky,
impossible, or out-of-process before any code is written**. A plan has no built artefacts, so
there is nothing for CI to run — every check here is judgment against the repository. It reads
the current repo's `.claude/plan-review.yaml` for the lenses and fans out the **sc-plan-reviewer**
agent once per lens, in parallel, applying the **sc-review-loop** engine
(`~/.claude/skills/sc-review-loop/SKILL.md`).

> Reference implementation: salvador-cloud-site's in-repo `plan-review` skill, generalised. Do
> not diverge from the sc-review-loop severity ladder, VERDICT line format, 3-round cap, or
> escalation rules. All project specifics — which lenses exist, their roles, the files each
> verifies against, where plans live, the constitution path — live in the manifest, not here.

> Why this exists: the costliest review findings are the ones a plan hides as confident prose —
> "register the slug in `functions/api/lead-magnet.ts`" (a file that doesn't exist), "12
> assertion files" (one missing, one spurious), "descriptor X" (not in the schema's enum),
> "auto-generated OG" (a hardcoded map). Each was caught only by opening the real file. This
> pass institutionalises that: **the reviewer verifies claims against the repo, it does not
> trust the plan.**

## 1. Pin the git root, then resolve the manifest

This skill is **single-repo**: one run, one project. Everything below is scoped to one git root.

- **Resolve the git root first.** Run `git rev-parse --show-toplevel` from the working
  directory; that path is `<repo-root>` for the whole run. If it fails (not a git repo), stop —
  this skill only operates inside a project's git root.
- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop) only to confirm `<repo-root>` is the intended project.
- Find the manifest at `<repo-root>/.claude/plan-review.yaml`. It declares `plan_globs`,
  `constitution`, `rule_library`, the `lenses` (each with `when`, `role`, `grounds_in`), and
  `loop` control. If the manifest is **absent**, tell the user this repo has no sc-plan-review
  manifest yet and offer to scaffold one (see §8 schema) — never invent lenses silently.

## 2. Identify the target plan

The plan file the user names, or the one under discussion, or the most recent match of
`plan_globs` from the manifest (e.g. the newest `*-PROPOSAL.md` in `docs/plans/`). Read it in
full before selecting lenses.

## 2a. The two sections every plan must carry

Checked BEFORE the lenses fan out, because a plan missing either cannot be reviewed properly by
any of them: the reviewers would be judging how well it does something nobody stated it was for.

1. **Goals.** What the plan is FOR, so a later reader can judge whether it was worth doing rather
   than only whether it was done. Each goal names the project goal, decision or rule it serves. A
   plan whose goals cannot be traced to something the repository already values is proposing a new
   value, which is a bigger decision than the plan and must be surfaced as one.
2. **Success criteria.** How to tell the plan was applied CORRECTLY, not merely applied. Each
   criterion falsifiable, and a command wherever one exists. A criterion nobody can run is an
   intention.

Both are **blockers when absent**, and a Goals section that only restates the request is absent:
"do the thing that was asked" is not a goal, it is the request again.

Three things a strong success-criteria section carries that a weak one omits, and the reviewer
asks for each by name:

- **The single criterion that matters most.** If exactly one statement were true, which one would
  mean it worked? Its absence usually means the plan has not decided what it is really for.
- **Negative criteria.** What must NOT have happened: no check weakened to make the migration
  pass, no second copy of the thing this was meant to unify, no step reporting "could not run" as
  though it were "passed". These are the criteria that get skipped, and the ones a plan fails on.
- **Rollback.** Up to which step is this a single revert, and from which step is it not. Worth
  knowing before starting rather than after.

A NON-goal belongs with the goals: the obvious next step deliberately excluded, and why. A plan
with no stated non-goal has usually not decided where it stops, which is a `major`.

Scaffolding for both, and for the sections around them, is in the toolkit's plan template.

## 3. Select the lenses (record the selection)

- Take every `when: always` lens from the manifest.
- Add each `when: conditional` lens whose surface the plan touches (e.g. a `seo-strategy` lens
  when the plan changes pillars / clusters / keywords / topology / redirects / JSON-LD). When
  unsure, include it — an applicable-but-unselected lens is silently ungated.
- **Always add the `supersession` lens (§3a) when the manifest does not declare one.** Unlike the
  other lenses it is not optional and it is not project-specific: every plan that changes
  existing behaviour has an incumbent, and the incumbent is what actually runs until something
  removes it.
- Record the final selected set in the output before round 1.

## 3a. Supersession — what a plan must say about the code it replaces

A plan that introduces a replacement is only half a plan. The other half is what happens to the
thing being replaced, and it is the half that gets skipped, because writing the new code feels
like the work and retiring the old code feels like paperwork.

**The failure this lens exists for.** A fix shipped, and six repositories carried their own older
copy of the fixed file. Every one of them kept running the OLD copy, because the resolution order
preferred it — and every one reported success while doing so. The new code was correct, merged,
and completely inert. Nobody had asked "what still resolves to the old one?"

So for every change a plan proposes, the lens answers:

1. **Is there an incumbent?** Name the existing code, config, doc, gate, route or data this
   supersedes. "None, this is new" is a valid answer, but it must be stated, not left blank —
   an unstated incumbent is the common case of an unnoticed one.
2. **Where does the incumbent still live?** Every copy, not just the canonical one: vendored
   copies, per-repo overlays, symlink targets, caches, generated artefacts, an older function
   still exported, a second route serving the same page, a duplicated rule in another doc.
3. **What still resolves to it?** If a lookup order, `PATH`, an import, a hook search path, a
   manifest or a fallback chain can still select the old thing, the new thing has not superseded
   it — the two coexist and the resolution order decides, silently.
4. **How does it actually go away?** Deleted, redirected, version-pinned forward, gated against,
   or deliberately retained with a stated reason and an owner. A plan that says "we will migrate
   callers later" must say who, when, and what blocks a new caller in the meantime.
5. **What proves it is gone?** The check that fails if the incumbent comes back or was never
   removed. Without one, the retirement is an intention.
6. **What is the rollback?** If the supersession is wrong, what brings the incumbent back, and is
   that still possible after the change lands.

Severity: an unnamed incumbent that demonstrably still exists is a **blocker**. A named incumbent
with no removal step, or a removal step with nothing that proves it happened, is a **major**. A
deliberate retention without a stated reason or owner is a **minor**.

The lens verifies rather than trusts, like every other lens here: it greps for the incumbent's
other copies and reads the resolution order itself instead of accepting the plan's claim that
there is only one.

## 4. Fan out the reviewers in parallel

One **sc-plan-reviewer** agent per selected lens, all in a single batch. Pass each: the lens id,
the plan path, that lens's `role` + `grounds_in` from the manifest, and the manifest's
`constitution` + `rule_library` paths. Instruct each to **verify the plan's claims against the
named files** (CONFIRMED / WRONG with `path:line`) and return sc-review-loop findings + its own
`VERDICT:` line.

## 5. Aggregate

Merge the per-lens findings; dedupe where two lenses hit the same line (keep the higher
severity); order blocker → major → minor. Note any cross-lens conflict explicitly rather than
silently picking one.

## 6. Report and the summary VERDICT

Report the target plan, the selected lens set (and any applicable-but-unselected warning), and
the ordered findings per lens, then emit one summary line:

- `VERDICT: PASS` — no blocker/major across any lens; the plan is sound to ratify/execute.
- `VERDICT: CHANGES REQUIRED — <n> blocker(s), <m> major(s)` — otherwise.

## 7. Loop / amend (modes)

**Modes:** `audit` (default) — report findings and stop, never edit the plan. `build` — amend
the plan. Take the mode from the user; default `audit`.

In `build` mode (only when the user asks to amend/fix the plan): apply the accepted
blocker+major fixes to the **plan document only** (never the code/content it proposes — that is
execution, gated by its own PRs), add an "Amendments incorporated from review round N" changelog
at its top (mirroring how a plan records its own revisions), then re-run the changed lenses. Cap
at 3 rounds per the sc-review-loop engine, then **escalate** rather than looping — list the open
blocker/major findings verbatim and the options. Minors are applied last or left as noted —
never invent scope the plan didn't have.

## 8. The manifest schema (`.claude/plan-review.yaml`)

```yaml
# Per-repo sc-plan-review manifest. Lives at <repo-root>/.claude/plan-review.yaml.
# The sc-plan-review skill and the sc-plan-reviewer agent stay generic; ALL project
# specifics live here.

# Where plans live (the skill resolves the target from here when none is named).
plan_globs:
  - "docs/plans/**/*.md"
  - "docs/**/*-PROPOSAL.md"
  - "docs/**/*-rfc*.md"

# Canonical sources every lens may consult.
constitution: "CLAUDE.md"          # the repo's locked-decision doc (the lenses judge against it)
rule_library: ".claude/rules/"     # optional: a rule directory the lenses may cite

# The lenses. `when: always` runs on every plan; `when: conditional` runs only if the plan
# touches that surface (the skill decides from the plan's content). Each lens ships a `role`
# (the judging brief the agent applies) and `grounds_in` (the repo files it verifies claims
# against). The names below are conventional, not required — declare whatever lenses fit.
lenses:
  cascade-accuracy:
    when: always
    role: >-
      Verify, do not trust. Open every file/script/schema/enum/route/config/CI gate the plan
      names and mark each claim CONFIRMED / WRONG with file:line. A wrong claim is a blocker; a
      missed dependency is a major.
    grounds_in:
      - "path/to/schema-or-config"
      - "scripts/"
  supersession:
    when: always      # not optional: see SKILL.md 3a. Declared here only to override role/grounds_in.
    role: >-
      For every change the plan proposes, name the incumbent it replaces, find EVERY copy of that
      incumbent (vendored copies, overlays, symlink targets, generated artefacts, a second route
      or an older export), and read the resolution order that decides between them. If anything
      can still resolve to the old thing, the new thing has not superseded it: they coexist and
      the lookup order silently picks a winner. Then check the plan says how the incumbent goes
      away, what check proves it is gone, and what the rollback is. Verify by grepping for the
      other copies; never accept the plan's claim that there is only one.
    grounds_in:
      - "."                       # the whole tree: the point is to find copies the plan missed
      - ".claude/toolkit.lock"    # where a pinned/vendored incumbent is recorded, if any
  process-locked:
    when: always
    role: "Respect the constitution's locked decisions and amendment process; flag inline changes to locked decisions."
    grounds_in: ["CLAUDE.md"]
  nda-source:
    when: always
    role: "NDA / source-discipline in two directions: the content the plan proposes, and the plan's own committed body as a public surface."
    grounds_in: ["NDA-CRITICAL.md"]   # the token scanner is external: see requires.external_repos
  completeness:
    when: always
    role: "Every existing page/route/collection/feed/CI-gate is accounted for (keep/rewrite/create/merge/delete or deliberate no-change)."
    grounds_in: ["docs/site-structure.md"]
  sequencing-risk:
    when: always
    role: "PR ordering vs build-time deps; parallel batches file-ownership disjoint; gating-PR precedence; approval gates before hard-to-reverse steps."
    grounds_in: ["CLAUDE.md"]
  seo-strategy:
    when: conditional   # only if the plan touches pillars/clusters/keywords/topology/redirects/JSON-LD
    role: "Content-strategy correctness: locked topology, slug re-tagging + redirects, keyword-map reconciliation, on-page gate satisfied."
    grounds_in: ["docs/seo-playbook.md"]

# Loop control (mirrors sc-review-loop).
loop:
  cap_rounds: 3
  stop_when: "no blocker or major findings remain"
  default_mode: audit        # report findings; do NOT rewrite the plan
  amend_mode: build          # only when the user asks to amend/fix the plan
```

## 9. Boundaries

- **Read-then-judge; amend only when asked.** Auditing never edits the plan. Amending edits only
  the plan document, never the code/content it proposes.
- **The constitution and the repo's NDA / source-discipline rules outrank the plan.** A plan
  that contradicts a locked decision or a disclosure rule is wrong, not the rule; a
  locked-decision change must be framed as the project's declared plan-revision process, or it
  is a blocker.
- **NDA self-consistency is in scope.** A committed plan is a public surface; the nda-source lens
  reviews the plan's own body for leakage where the repo's source-discipline scanner does not
  cover `docs/**`.
- **Findings need file evidence.** A finding without a `path:line` is an opinion — the reviewers
  downgrade or drop it.
- Not a substitute for the finished-content review pass (e.g. `sc-content-review`) or the
  PR-time NDA gate (the diff); it runs *upstream* of both, on the plan.

## Cross-references

- `<repo-root>/.claude/plan-review.yaml` — the per-repo manifest (lenses, `grounds_in`, loop).
- `~/.claude/agents/sc-plan-reviewer.md` — the per-lens read-only reviewer this skill invokes.
- `~/.claude/skills/sc-review-loop/SKILL.md` — the severity ladder + bounded-loop engine.
- `~/.claude/skills/sc-content-review/SKILL.md` — the sibling pass for finished content.
