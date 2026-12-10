# sc-panel-select

Generate and score competing options for conversion copy, then pick the winner with an auditable scoreboard.

## When to use / trigger

For titles, headlines, subtitles, meta descriptions, blurbs, pitch openers, CV summary lines, lead-magnet names, taglines, subject lines, ad hooks. "give me options and pick the best", "panel select", "score some titles", "which headline wins", "generate and score", "A/B the copy".

## Reads

- The grounding material handed in (underlying content, audience, keywords, competitor context). No manifest.

## Writes

- Nothing to disk. Returns an auditable scoreboard and the winning copy inline.

## Calls / called by

- Runs the **sc-nda-check** skill on the winning option when copy touches client engagements.
- Called by **sc-book-publish** (conversion copy), **sc-book-market** (tagline/positioning), and other content skills needing chosen short copy.

## Key rules / guardrails

- At least 3 generator passes (distinct assigned angles) and at least 3 independent scorer passes; near-duplicates flagged and regenerated.
- Truthfulness gate is pass/fail and cannot be outscored — any over-promise or fabricated proof is disqualified.
- Highest aggregate score wins; synthesis must be re-scored before being declared.
- Transparent and auditable: the scoreboard and rationale are always shown.

## Invocation

`/sc-panel-select`

Source: ../../skills/sc-panel-select/SKILL.md
