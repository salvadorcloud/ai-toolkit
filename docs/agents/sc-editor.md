# sc-editor

Line and copy editor — enforces voice, clarity, concision, and structure.

## When to use

Always runs as the final polish pass, and is the lens that applies MINOR findings once the content passes its gate reviewers. Enforces voice (always core.md plus the named profile), strong openings, point-first prose, concrete takeaways, and scannability.

## Tools

Read, Glob, Grep

## Model

sonnet

## Reads

The content (or a path), the **SURFACE**, and manifest context: **voice profile**, scaffold, persona, fact_source. Loads `~/.claude/config/voice/core.md` first, then layers the named voice profile (default `giovanni.md`).

## Returns

Prose findings in the sc-review-loop format giving exact replacement wording, ending in a `VERDICT:` line. Read-only on substance — it returns findings and does not edit source files itself.

## Invoked by

`sc-content-review`, `sc-book-build`, `sc-chapter-write`.

## Key rules / guardrails

- Never changes the substance of any claim, number, or date; never invents claims, metrics, or proof.
- Flag-don't-fix substantive problems — route to the owning lens (domain-accuracy, audience-reader, sc-nda-check, consistency, scaffold).
- Runs last and applies the minors — most style/word-choice issues are minor; reserve major for voice/comprehension-breaking prose.
- Enforces core invariants: British spelling, no em/en dashes, plain language, active voice, no buzzwords, one clear CTA.

Source: ../../agents/sc-editor.md
