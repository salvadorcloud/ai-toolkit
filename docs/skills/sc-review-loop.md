# sc-review-loop

Run a severity-ranked, multi-reviewer quality loop on any content — articles, pitches, CV sections, book chapters, marketing copy, web pages, talks.

## When to use / trigger

"review this against", "run the review loop", "quality pass", "iterate until it passes review", "get this reviewed properly", or whenever content should be checked by multiple reviewer lenses with blocker/major/minor findings and a bounded revise cycle.

## Reads

- The content (written or supplied) and `~/.claude/config/personas.md` for the audience-reader persona.
- No manifest — it is content-agnostic; the reference implementation is book-builder's `shared/review-loop.md`.

## Writes

- Nothing to disk. Reports the selected reviewer set, per-reviewer findings/verdicts per round, the editor's applied minors, and (if capped) escalation.

## Calls / called by

- Delegates the legal/NDA slot to the **sc-nda-check** skill (never improvises legal judgement).
- The engine underneath **sc-content-review**, **sc-chapter-write**, **sc-book-build**, **sc-book-export**, and **sc-cover-build**.

## Key rules / guardrails

- Severity ladder is exact and non-negotiable: blockers gate, majors re-open the loop, minors are applied without re-opening (flag-don't-loop).
- Each lens runs as its own pass with its own `VERDICT:` line; no combined mega-review or structured-output schemas.
- Cap 3 rounds, then escalate structured findings — never loop forever, never silently ship capped-out content.
- Record which reviewers were selected; an applicable-but-unselected slot is silently ungated content.

## Invocation

`/sc-review-loop`

Source: ../../skills/sc-review-loop/SKILL.md
