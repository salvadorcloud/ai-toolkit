---
name: sc-panel-select
description: >-
  Generate and score competing options for conversion copy, then pick the
  winner with an auditable scoreboard. For titles, headlines, subtitles, meta
  descriptions, blurbs, pitch openers, CV summary lines, lead-magnet names,
  taglines, subject lines. Use when the user says "give me options and pick
  the best", "panel select", "score some titles", "which headline wins",
  "generate and score", "A/B the copy", or wants high-stakes short copy chosen
  by scoring rather than guessed. Multiple generator passes with distinct
  angles, an independent scorer panel, a pass/fail truthfulness gate, highest
  aggregate score wins.
requires:
  skills: [sc-nda-check]
---

# Panel Select

> **Reference implementation:** `book-builder` (`${projects.book_builder}/shared/option-selection.md`)
> is the canonical, proven implementation of these conventions. This skill is the generic
> extraction. Do not diverge: same generate → score → highest-wins shape, same rubric, same
> truthfulness gate, same tie-break and synthesis rules. If the two ever disagree,
> book-builder wins; fix this file to match it.

High-stakes conversion copy is **chosen, not guessed**: multiple generator passes produce
genuinely diverse options, a panel of independent scorers rates every option, and the
highest aggregate score wins. The whole choice is auditable.

**Assets covered:** titles, headlines, subtitles, meta descriptions, blurbs and
descriptions, pitch openers, CV summary lines, lead-magnet names, taglines, email subject
lines, ad hooks, and any other short copy where the wording drives a click, reply, or buy.

## 1. Generate — multiple passes, multiple options

Run **at least 3 generator passes** (parallel subagents, or sequential passes with fresh
framing), **each ASSIGNED one distinct angle** so options are genuinely different, not
paraphrases:

- **outcome / benefit-led**
- **risk / cost-of-inaction-led** (sober, not fear-mongering)
- **authority / credibility-led**
- **curiosity / contrarian**
- **segment-specific** (a named audience segment, e.g. enterprise buyer vs startup founder)

Pick at least 3 of these angles per run; use more for higher-stakes assets. Give every
generator the same grounding material (the underlying content, audience, keywords,
competitor context where relevant) so options are grounded and differentiated. Aim for
**3 to 6 strong, distinct options** per asset, each **labelled by its angle**. If options
come back as near-duplicates, flag them and generate more before scoring.

## 2. Score — independent scorer panel

Run **at least 3 independent scorer passes**. Each scorer rates **EVERY option** with no
sight of the other scorers' numbers (separate subagents, or sequential passes that do not
read each other's output). Scorers may take lenses (conversion, audience-fit,
brand/truthfulness) to reduce single-judge bias. Each scorer returns per-criterion scores
plus a total.

**Rubric (score each 1–5):**

- **Hook / attention** — grabs the right reader.
- **Clarity & specificity** — concrete, not vague adjectives.
- **Audience fit** — right voice for the target reader; no hype.
- **Differentiation** — owns white space versus the alternatives the reader will see.
- **Keyword / SEO integration** — natural, not stuffed (where relevant to the surface).
- **Conversion potential** — would it drive the click, reply, or buy?
- *Length-constrained assets (titles, subject lines, meta descriptions) also:*
  **length/format fit** (platform limits) + **memorability**.

**Truthfulness gate (pass/fail, not scored):** any option that promises beyond what the
underlying material delivers, fabricates endorsements, reviews, or social proof, or risks
breaching the platform's terms is **disqualified regardless of score**. Selection never
overrides this gate. Where the copy touches client engagements or anything contractually
sensitive, run the **sc-nda-check** skill on the winning option before presenting it.

## 3. Select — highest aggregate score wins

Aggregate each surviving option's scores across the panel (sum or mean; state which).
**The highest total wins.** Tie-break: clear truthfulness margin first, then the higher
hook + conversion subtotal. Where a runner-up has one clearly superior element (e.g. a
sharper closing clause), the panel may **synthesize** the winner by grafting that element
in, then **re-score the synthesized option to confirm it still leads** before declaring it.

## 4. Record & report

Present an **auditable scoreboard** to the user:

- every option, labelled by angle,
- each scorer's per-criterion scores and totals,
- the aggregate per option,
- any **disqualifications** with the truthfulness reason,
- any **synthesis** performed and its re-score,
- the **winner with rationale**.

Then present the final copy, ready to use. The user may override the panel; if they do,
note it and proceed.

## Rules

- **Multiple passes, genuinely diverse options** — near-duplicates get flagged and
  regenerated before scoring.
- **Truthful or disqualified** — the gate runs before selection and cannot be outscored.
- **Transparent and auditable** — the scoreboard and rationale are always shown, never
  just the winner.
