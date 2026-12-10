# sc-cover-build

Design and iterate a professional, modern ebook cover through a render → critique → refine loop with a blind, fresh buyer-persona panel each round.

## When to use / trigger

"make the book cover", "design the cover", "build the cover", "iterate the cover", "work on the cover", or to produce and refine a marketplace ebook cover until it passes the buyer-persona critique and the browse-thumbnail legibility test.

## Reads

- `.claude/cover-build.yaml` manifest (slug, generator command, dimensions, thumbnail size, design guide, persona panel, inputs).
- The metadata file (title/subtitle/author) and optional cover-config overrides.

## Writes

- The full-size cover PNG (consumed by the export), an at-size preview, and the browse-thumbnail. The cover is a regenerable build artifact.

## Calls / called by

- Spawns a fresh blind panel of **sc-cover-critic** agents (one per persona) every round.
- Follows the **sc-review-loop** conventions (cap 3, then escalate).
- Hands off to **sc-book-export** to rebuild the EPUB with the new cover.

## Key rules / guardrails

- Keep the panel blind and stateless: never leak round/diff/prior-version context to a critic.
- Do not critique the cover yourself in-context (you are biased) — delegate to the fresh panel.
- Covers are a build artifact: change the config or generator and re-render; never hand-paint a PNG.
- Design for the thumbnail first; do not weaken the loop's exit condition to ship.

## Invocation

`/sc-cover-build`

Source: ../../skills/sc-cover-build/SKILL.md
