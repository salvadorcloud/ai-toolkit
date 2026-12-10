---
name: sc-efficiency-review
description: >-
  Analyse how an agent run (a build, a review loop, a multi-agent task) actually spent its
  effort and draft proposals to make the next run leaner — fewer tokens, fewer review rounds,
  less rework, faster convergence — without ever trading away a quality invariant. Use when the
  user says "run the efficiency optimizer", "efficiency review", "where did we waste tokens /
  rounds", "why was that run so expensive", "make the next run leaner", "optimise this run",
  "review-loop is burning rounds", or after a long/expensive build when they want a proposal for
  doing it cheaper next time. Reads the repo's .claude/efficiency-optimizer.yaml manifest, hands
  the run material to the sc-efficiency-optimizer agent (proposal-only, never edits), and reports
  severity-ordered proposals with confidence and a recommendation each. Ends with one VERDICT line.
requires:
  skills: [sc-review-loop]
  agents: [sc-efficiency-optimizer]
  toolkit: [config/execution-doctrine.md]
  instance: [config/projects.json]
  host: [.claude/efficiency-optimizer.yaml]
  commands: [git]
---

# sc-efficiency-review

The on-demand entry point for the **sc-efficiency-optimizer** agent
(`~/.claude/agents/sc-efficiency-optimizer.md`). The agent is the analyst; this skill is the
orchestrator that resolves the manifest, assembles the run material, delegates, and presents
the proposals. It is **advisory and proposal-only**: nothing here edits content, contracts,
skills, or agents — it produces proposals a human or the orchestrator decides to adopt.

> The one rule the agent enforces and this skill must not undermine: **efficiency never buys (owned by `config/execution-doctrine.md` §5;
repeated here because it is the single rule this component exists to hold)
> itself with quality.** Every invariant the project declares is non-negotiable. A proposal that
> would weaken a reviewer, drop a citation/grounding step, collapse a sc-review-loop exit
> condition, or skip a guardrail is not a proposal — it is out of scope.

## 1. Pin the git root, then resolve the manifest

This skill is **single-repo**: one run, one project, one tracker file. Everything below is
scoped to exactly one git root and nothing is read from or written to another repo.

- **Resolve the git root first.** Run `git rev-parse --show-toplevel` from the working
  directory. That path is `<repo-root>` for the whole run. If the command fails (not a git
  repo), stop and tell the user — this skill only operates inside a project's git root. Never
  fall back to `$HOME` or a parent directory.
- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop) **only** to confirm `<repo-root>` is the intended project — never to
  redirect output somewhere else.
- Find the manifest at `<repo-root>/.claude/efficiency-optimizer.yaml`. It declares
  `invariants_doc`, `output_path`, `work_unit`, `review_loop` (`cap` + `reviewer_types`),
  optional `structure_doc`, and any further `context`.
- **The tracker file is per-project and lives inside this repo.** Resolve `output_path`
  against `<repo-root>`. It MUST stay inside the repo: reject any absolute path, any `~`, and
  any path that escapes the root via `..`. If `output_path` would resolve outside
  `<repo-root>`, stop and ask the user to fix the manifest — do not write outside the repo and
  do not share one project's tracker with another. The default per-repo convention is
  `.claude/efficiency/proposals.md`.
- If the manifest is **missing**, do not invent its values. Tell the user this repo has no
  sc-efficiency-optimizer manifest yet and offer to scaffold one (see §5). Do not run the analysis
  against guessed quality rules.
- If `output_path` contains an unresolved placeholder (e.g. `{slug}`), ask the user for the
  value rather than guessing a path.

## 2. Assemble the run material

The sharpness of the proposals scales with the richness of the trace. Gather whatever the user
can point you at, in rough order of usefulness:

- a **per-call trace** (tool name + target + rough token cost per call) — best;
- per-agent totals, review-round counts, the artifacts produced;
- the agent transcript(s) or final summaries for the run;
- failing/retried tool calls, backtracks, rewrites.

If the user just says "the run we just did" and you have the live transcript, use it. If only
per-agent totals exist, note that magnitude estimates will be inferred, not measured. Never
fabricate a trace you do not have.

## 3. Pick the mode

- **observe** (default) — analyse one completed run and propose. This is the common case.
- **watch** — the user wants the optimizer to run as a non-blocking observer alongside an
  in-flight build/review. Make clear it does not block or gate the run; it appends proposals
  for later.

Take the mode from the user; default `observe`.

## 4. Delegate to the sc-efficiency-optimizer agent

Spawn the `sc-efficiency-optimizer` agent (subagent_type `sc-efficiency-optimizer`). Hand it, in the
prompt:

- the **pinned `<repo-root>`** (from §1) and the manifest path (so it reads `invariants_doc`
  and the rest itself — do not paraphrase the invariants for it). State explicitly that the
  agent must confine every read and the single append to this one repo root;
- the **run material** assembled in §2, with each source labelled (transcript / per-agent
  totals / per-call trace) so it can mark inferred vs. observed;
- the resolved `output_path` to append proposals to (append-only; never overwrite prior
  entries);
- the mode from §3.

The agent reads the invariants doc in full, judges cost only against what it can actually see,
and returns severity/confidence-ordered proposals. It will not quantify anything it did not
observe, and it will mark any proposal whose blast radius it cannot trace as
**"needs blast-radius check"**. Do not push it past that caution.

## 5. Scaffold a manifest (only when asked)

If the repo has no manifest and the user wants one, write `<repo-root>/.claude/efficiency-optimizer.yaml`:

```yaml
# Efficiency-optimizer manifest. Read by the user-level sc-efficiency-optimizer agent.
# Declares how this repo's runs are observed. The agent stays generic; ALL project specifics
# live here.

invariants_doc: CLAUDE.md          # path(s) to the project's quality rules — read in full
                                   # before judging cost. The non-negotiables.
output_path: ".claude/efficiency/proposals.md"   # this project's own tracker file. Append-only.
                                                 # MUST resolve inside the repo (no absolute path,
                                                 # no `..`). One file per project, never shared.
work_unit: section                 # this repo's word for one unit of work (section, document,
                                   # content item, PR). Used verbatim in proposals.
review_loop:
  cap: 3                           # hard exit condition — never proposed away.
  reviewer_types: [technical, legal, consistency, nda]   # the lenses this repo selects from.
structure_doc: "content-map.md"    # optional: the plan/contracts file defining scope + ownership.
context:                           # optional: anything else the agent should know.
  adoption_ledger: "reviews/efficiency-adoption.md"   # where adopt/reject decisions are recorded
                                                      # (the agent never writes here; knowing it
                                                      # exists stops re-litigating decided items).
  blast_radius_rule: shared/change-impact.md
```

Fill `invariants_doc`, `work_unit`, the sc-review-loop `cap`, and `reviewer_types` from what the
repo actually uses — ask the user for any you cannot derive. Then proceed from §2.

## 6. Report

Present the agent's proposals to the user, do not just dump the appended file:

- the matched manifest (repo, `work_unit`, invariants doc, sc-review-loop cap);
- the run material you had, and its richness (so the user knows how grounded the estimates are);
- **the few highest-confidence, clearly-safe proposals first**, each with: the target (agent /
  skill / work unit / step), the observation with locations, the rough cost ("≈", assumptions
  named), the minimal proposed change, which invariants it touches and why it is
  quality-neutral-or-positive, confidence, and a recommendation
  (`adopt` / `trial on one work unit first` / `needs blast-radius check` / `hold — insufficient evidence`);
- a separate **"Unsure — flagged, not recommended"** section for the low-evidence ones;
- where the proposals were appended (`output_path`).

End with a single line:

`VERDICT: N proposals (X adopt, Y trial, Z hold) — appended to <output_path>`

## 7. Boundaries

- **Proposal-only.** This skill and the agent never edit content, contracts, skills, or agents.
  If the user wants a proposal applied, that is a separate, explicit action they take.
- **Never weaken a gate for speed.** Any proposal that removes/weakens a reviewer, a
  citation/grounding step, a guardrail, a disclaimer, or a sc-review-loop exit condition is out of
  scope — the agent will not make it and this skill will not solicit it.
- **Non-blocking.** In `watch` mode the optimizer runs alongside the build/review and never
  gates it; the work proceeds whether or not proposals are adopted.
- **Don't invent metrics.** If a number was not observed in the run material, it is not
  quantified — the report says so rather than guessing.
- **Single-repo, single-tracker.** The whole run is pinned to one git root (§1). The agent
  reads only inside that root and appends to exactly one tracker file inside it. It never
  writes outside the repo, never aggregates across projects, and never shares a tracker
  between repos — each project owns its own file.
