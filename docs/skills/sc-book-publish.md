# sc-book-publish

Assemble the complete publishing package for a finished book — market research, conversion copy, metadata, front/back matter, pricing, and a pre-publish checklist — ready to upload to a marketplace.

## When to use / trigger

"publish the book", "build the publishing package", "assemble the KDP package", "prepare the listing", "make the book ready to list", or once a book's content is final and you're preparing to list it.

## Reads

- `.claude/book-publish.yaml` manifest (slug, book config, structure, marketing/publish dirs, design guide, copy assets, marketplace).
- The finished chapters and book config.

## Writes

- Market research files (`keywords/categories/comps/pricing`), the panel-select scoreboard, metadata, front/back matter, pricing recommendation, and a pre-publish checklist.

## Calls / called by

- Orchestrates the **sc-market-researcher**, **sc-kdp-publisher** agents and the **sc-panel-select** skill for conversion copy.
- Invokes **sc-book-export** to produce the EPUB.
- Runs **sc-nda-check** on any client-naming listing copy.
- Hands off to **sc-book-market** for the launch plan afterwards.

## Key rules / guardrails

- Does NOT click Publish; final upload and account choices are flagged `[REQUIRES HUMAN]`.
- Keep positioning truthful to the manuscript; the panel-select truthfulness gate is non-negotiable.
- Do not fabricate ISBNs/ASINs/sales figures.
- Do not freeze one store's rules into the engine; marketplace specifics are manifest parameters.

## Invocation

`/sc-book-publish`

Source: ../../skills/sc-book-publish/SKILL.md
