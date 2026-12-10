---
name: sc-review-loop
description: >-
  Run a severity-ranked, multi-reviewer quality loop on any content — articles,
  pitches, CV sections, book chapters, marketing copy, web pages, talks. Use
  when the user says "review this against", "run the review loop", "quality
  pass", "iterate until it passes review", "get this reviewed properly", or
  wants content checked by multiple reviewer lenses with blocker/major/minor
  findings and a bounded revise cycle. Auto-selects the relevant reviewers,
  loops write, review, revise until no blocker or major findings remain, caps
  at 3 rounds, then escalates rather than looping forever.
requires:
  skills: [sc-nda-check]
  instance: [config/personas.md]
---

# Review Loop

> **Reference implementation:** `book-builder` (`${projects.book_builder}/shared/review-loop.md`)
> is the canonical, proven implementation of these conventions. This skill is the generic
> extraction. Do not diverge from its conventions: same severity ladder, same verdict line
> format, same loop shape, same 3-round cap and escalation. If the two ever disagree,
> book-builder wins; fix this file to match it.

Iterate a piece of content until the relevant reviewers are satisfied. Two ideas:

1. **Select** the reviewers that are actually relevant to this content.
2. **Loop** write → review → revise until the selected reviewers report no
   blocker or major findings, bounded by a hard iteration cap.

This is content-agnostic. Do NOT import book-builder structures (no claims registry,
content map, chapter front-matter, or build gates). The loop, severities, verdicts,
and escalation rules are the portable part.

## Severity ladder (exact, non-negotiable)

- **Blocker** — gates the content; it cannot pass while one is open. Factual errors,
  legal/NDA exposure, claims the underlying material does not support, broken structure.
- **Major** — re-opens the loop; blocking. Significant accuracy, audience-fit, clarity,
  or consistency problems that need a revision round.
- **Minor** — apply without re-opening the loop: flag-don't-loop. Style, polish,
  word choice. Minors never keep the loop open and are never ignored: an editor pass
  applies them after the content passes.

## Verdict line (exact format)

Every reviewer pass ends with prose findings followed by exactly one final verdict line:

```
VERDICT: PASS
```

or

```
VERDICT: ISSUES — <n> blocker, <n> major, <n> minor
```

Prose findings plus this final line. Never use structured-output schemas, JSON verdicts,
or regex-matched keywords elsewhere in the text; the gate reads the final `VERDICT:` line
and nothing else.

## Findings format

Every finding a reviewer raises uses this shape:

- **severity** — blocker | major | minor
- **location quote** — a short verbatim quote pinning exactly where in the content
- **description** — what is wrong and why it matters for this audience/surface
- **concrete proposed fix** — specific replacement wording or action, not "improve this"

## Reviewer slots (select per content type)

Reviewer slots are parameterised by surface. The generic slots are:

| Slot | What it judges | Select WHEN |
|------|----------------|-------------|
| **domain-accuracy** | Technical/factual assertions are correct, current, and supportable. | The content makes any technical, factual, statistical, or domain claim. Default ON unless pure opinion/narrative. |
| **audience-reader** | Reads the content as the target persona: usefulness, altitude, credibility, flow, engagement. Load the persona from `~/.claude/config/personas.md`; if that file or the persona is missing, ask the user to describe the reader (one line is enough) before running this slot. | The content is reader-facing prose. Default ON; OFF only for pure reference/lookup matter. |
| **legal/NDA** | Confidentiality, client-engagement exposure, regulatory or legal risk. Delegate to the **sc-nda-check** skill; do not improvise legal judgement here. | ANY mention of clients, engagements, employers, named third parties, regulation, or anything contractually sensitive. |
| **titles/headings** | Titles and headings as a set: accuracy-to-content, clarity, style consistency, scannability, conversion where the heading is a conversion surface. | Headings exist and changed, or the piece is heading-led (article, landing page, CV section). |
| **consistency** | Internal coherence: terminology used consistently, no self-contradiction, no redundancy, cross-references resolve. | Always, as a light check. |

Selection rules:

- Choose the gate reviewers per content type using the table; the user can pin an explicit
  set or exclude a slot.
- **Record which reviewers were selected** before the first round (a simple list in your
  working notes or the review output). An applicable reviewer that is not selected is
  silently ungated content — its findings can ship unguarded. If you skipped an applicable
  slot, say so explicitly and why.
- Run each reviewer as a **separate subagent, or as a sequential pass with its own verdict
  line**. One combined mega-review is not acceptable: each lens produces its own findings
  and its own `VERDICT:` line.
- Non-gate steps that always run: the writer's self-check before round 1, and a final
  **editor** polish once the content passes (the editor also applies the minors).

## The loop

Stop condition: **no blocker or major findings from any selected reviewer.**
Minor findings do NOT keep the loop open. Cap: **3 rounds**, then escalate.

```
round = 1
draft = the content (written or supplied)
loop:
  reviewers = select(content type)            # table above; record the selection
  findings  = run each reviewer (parallel subagents or sequential passes)
  blocking  = findings where severity in {blocker, major}
  if blocking is empty:
      editor pass: apply minors + polish, no substantive change
      content passes -> report VERDICT: PASS per reviewer + summary
      break
  if round >= 3:
      ESCALATE to the user: list the open blocker/major findings verbatim,
      what was tried each round, and the options. Never loop forever and
      never silently ship capped-out content.
      break
  revise the draft fixing ONLY what the blocking findings call for
  round += 1
```

Rules:

- **Re-review is targeted.** After a revision, re-run the selected reviewers focused on
  the changed parts; do not re-litigate settled passages.
- **Minors are not ignored.** The editor applies them (or logs them with the findings);
  they just never trigger another full round.
- **Escalation is structured, never silent.** A capped-out piece goes to the user with
  the open findings and the attempts, for a human decision. A flagged gap beats a forced,
  still-broken "pass".
- **Never finalise unreviewed content.** If the user asks for the finished piece before
  the loop has run, run the loop first or state plainly that it has not been reviewed.

## Output

Report to the user: the selected reviewer set, each reviewer's findings and verdict line
per round, the final per-reviewer verdicts, what the editor pass changed, and (if
escalated) the open findings and options.
