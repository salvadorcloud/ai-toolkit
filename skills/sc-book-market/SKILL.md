---
name: sc-book-market
description: >-
  Build the end-to-end go-to-market and launch plan to drive a book toward #1 in its marketplace
  category — pre-launch runway, launch-week velocity, and post-launch ads/reviews/sustain phases,
  with every tactic store-ToS-compliant. Use when the user says "build the launch plan", "market
  the book", "go-to-market plan", "launch strategy", "plan the book launch", "how do I launch this
  book", or after the publishing package exists. Orchestrates sc-market-researcher and
  sc-launch-strategist, keeps the evidence discipline ([DOC] vs [OBS as of date]) and the
  ToS-compliance hard rules intact, and reads the repo's .claude/book-market.yaml for the slug,
  paths, and marketplace ranking mechanics. Ends with one VERDICT line.
requires:
  skills: [sc-panel-select]
  agents: [sc-launch-strategist, sc-market-researcher]
  instance: [config/projects.json]
  host: [.claude/book-market.yaml]
  commands: [git]
  mentions_only: [sc-book-publish]
---

# sc-book-market

The project-agnostic launch-plan builder: the generalisation of book-builder's `book-market`. It
produces a realistic, store-compliant plan to maximise launch velocity and category rank, in three
phases — pre-launch runway, launch-week concentration, post-launch sustain.

The **launch-plan structure is generic** (research → positioning → phased strategy → reality-check
→ report). What is marketplace-specific — the store's ranking mechanics, badge rules, category and
keyword mechanics, ad platform, and program economics — lives in the manifest and in the
sc-market-researcher and sc-launch-strategist agents it spawns. The **evidence discipline** and the
**ToS-compliance hard rules** survive promotion verbatim.

> Reference implementation: book-builder's `book-market`. Positioning copy uses the sc-panel-select
> engine; the plan carries the launch-strategist's evidence discipline unchanged.
>
> **Honest framing:** book-portable, not any-project. It assumes a book launching on a marketplace
> with a category ranking system. The ranking mechanics (KDP's BSR/badges vs another store's) are
> manifest parameters carried into the agents, not assumptions hardcoded into the structure.

## 1. Pin the git root, then resolve the manifest

This skill is **single-repo**: one book, one git root. All reads and writes stay inside it.

- **Resolve the git root first:** `git rev-parse --show-toplevel` is `<repo-root>`. If it fails,
  stop and tell the user. Never fall back to `$HOME` or a parent directory.
- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop) only to confirm `<repo-root>` is the intended project.
- Find the manifest at `<repo-root>/.claude/book-market.yaml`. If **absent**, tell the user this
  repo has no sc-book-market manifest yet and offer to scaffold one (§6 schema); never invent paths
  or ranking mechanics silently.
- Take the **book slug** from the user (or `default_slug`). Resolve the manifest path templates by
  substituting `{slug}`. Reject any path that escapes `<repo-root>`.

## 2. Preconditions

- **sc-book-publish has run** (metadata, description, keywords, categories, pricing exist). If not,
  run it first — the launch plan depends on chosen keywords and the target category.

## 3. Steps (engine — generic; marketplace mechanics from the manifest)

1. **Refresh research if stale** — ensure the manifest's research files
   (`keywords/categories/comps/pricing`) are current (re-run **sc-market-researcher** if needed;
   ranks and prices move). Also ensure the `bestseller_strategy` file exists and is dated: the
   sc-market-researcher produces it (compliant best-seller mechanics + tactics, each labelled
   `[DOC]` rule vs `[OBS as of <date>]` observation). The launch-strategist reads it as its
   evidence base; a stale or missing file means a plan written from memory — not acceptable for
   this surface.
2. **Launch tagline & positioning — generate → score → highest wins** via **sc-panel-select**:
   distinct generator angles produce tagline/positioning options, an independent scorer panel
   scores them with the truthfulness gate, the highest aggregate wins. Record in the manifest's
   `marketing_options` file; the winner anchors the launch messaging.
3. **Strategy** — spawn the **sc-launch-strategist** agent → the manifest's `launch_plan` file, a
   phased plan: pre-launch (owned list + lead magnet, honest ARC/review team, short-or-no pre-order,
   community outreach), launch week (price strategy, velocity concentrated into one 24-48h window,
   day-by-day), post-launch (ad structure + seed keywords + budgets with benchmarks fetched and
   dated at plan time, review cadence, program trade-off, category/keyword iteration, series
   flywheel). The plan must carry the agent's **evidence discipline**: every number labelled
   `[DOC]` (rule) or `[OBS as of <date>]` (observation), volatile figures fetched live and flagged
   for re-verification, never hardcoded as evergreen.
4. **Reality-check the goal — target the narrow-node #1 / New-Release badge, not #1 of a broad
   node.** Confirm the target category from `categories.md` is winnable and model the rough sales
   velocity needed (fetch a current estimate, dated). The realistic launch-week win is the store's
   **new-release badge** and/or #1 in a narrow, honestly-relevant sub-node, not #1 in a broad head
   node on day one (which needs sustained, far-higher velocity over weeks). If the plan cannot
   plausibly hit even the narrow-node target, recommend a more winnable node or more runway rather
   than overpromising.
5. **Report** — the headline strategy, the winning tagline, target category + implied velocity, the
   top 3 highest-leverage tactics, the budget envelope, and key risks.

## 4. Hard rules (enforce, do not just mention)

- **Strictly marketplace-ToS-compliant.** No purchased, incentivised, reciprocal, or
  friends-and-family reviews; no bot/fake sales; no rank manipulation; no misleading categorisation.
  **Refuse and flag** any such request — they risk permanent account loss. Name and refuse the
  specific schemes: bulk discounted/gift-card buy coordination to fake velocity, review swaps /
  paid / "street-team" reviews, miscategorising into an off-topic node for an easy badge, and
  keyword-stuffing banned terms.
- **Honest reviews only.** ARC readers may receive a free advance copy but must not be paid for or
  required to leave a review, and must disclose where required.
- **Truthful positioning.** Marketing claims must match what the book delivers; the sc-panel-select
  truthfulness gate is non-negotiable.

## 5. Notes (durable, store-agnostic)

- "#1" always means #1 in a specific browse node (awarded on sales velocity), never #1 on the store
  overall; the plan is built around a winnable one.
- A badge is **velocity, not lifetime sales**: a one-day push grabs a transient badge for hours;
  holding rank needs sustained day-over-day velocity. The screenshot has marketing value; the rank
  decays without sustain.
- Marketing amplifies a good book; it does not substitute for content quality, reviews, or a strong
  opening sample.

## 6. The manifest schema (`.claude/book-market.yaml`)

```yaml
# Per-repo sc-book-market manifest. Lives at <repo-root>/.claude/book-market.yaml.
# Declares this repo's book layout and the target marketplace. The launch-plan structure
# (research -> positioning -> phased strategy -> reality-check) stays generic; ALL specifics live
# here. {slug} is substituted with the book being marketed.
default_slug: <slug>
book_config:   "books/{slug}/book.yaml"
marketing_dir: "books/{slug}/marketing"
research_files:
  keywords:   "books/{slug}/marketing/keywords.md"
  categories: "books/{slug}/marketing/categories.md"
  comps:      "books/{slug}/marketing/comps.md"
  pricing:    "books/{slug}/marketing/pricing.md"
bestseller_strategy: "books/{slug}/marketing/bestseller-strategy-research.md"  # dated evidence base
marketing_options:   "books/{slug}/marketing/marketing-options.md"             # sc-panel-select scoreboard
launch_plan:         "books/{slug}/marketing/launch-plan.md"                   # sc-launch-strategist output
marketplace: kdp     # which store's ranking mechanics apply (kdp | other). The agents read this
                     # to apply the right BSR/badge model, category+keyword limits, ad platform,
                     # and program economics. Ranking mechanics are NOT hardcoded in the engine.
```

## 7. Output

Report: the headline strategy; the winning tagline; target category + implied velocity; the top 3
tactics; the budget envelope; the key risks; and confirmation the plan carries the [DOC]/[OBS]
evidence labels and re-verification flags.

End with one line:

`VERDICT: PASS` (plan complete, compliant, evidence-dated) or
`VERDICT: ISSUES — <n> blocker, <n> major, <n> minor`.

## 8. Boundaries

- **Never recommend a ToS-violating tactic** — refuse and flag; these risk account termination.
- **Never hardcode a volatile [OBS] number as evergreen** — fetch at plan time, label it dated, and
  tell the reader to re-verify at launch.
- **Do not freeze one store's ranking mechanics into the engine** — they are a manifest parameter
  carried into the agents.
- **Do not overpromise #1** — state the conditions under which the narrow-node / new-release target
  is achievable, and be honest that a badge decays without sustained velocity.
