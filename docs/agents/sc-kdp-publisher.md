# sc-kdp-publisher

Assembles a complete, marketplace-ready publishing package for a finished book.

## When to use

Once content, market research, and conversion copy exist, before uploading to the store. Assembles metadata (title, subtitle, keywords, categories/BISAC, description), front and back matter, pricing and store-program recommendation, and a pre-publish checklist. Default marketplace: Amazon KDP.

## Tools

Read, Write, Edit, Glob, Grep

## Model

inherit

## Reads

From the orchestrating skill: the **book slug**, the **marketplace**, resolved paths (`publish_dir`, `metadata`, `front_matter`, `back_matter`, `pricing_recommendation`, `checklist`), the `design_guide`, the **selected copy winners** (canonical — do not re-pick), and the market-research files.

## Returns

Writes five deliverables into `publish_dir`: metadata, front-matter, back-matter, pricing-recommendation, and a pre-publish checklist. Producer agent — assembles the package; does not end with a review verdict.

## Invoked by

`sc-book-publish`.

## Key rules / guardrails

- EPUB-correct, not just store-form-correct — front/back matter feed the EPUB build.
- Do NOT repeat title/subtitle as a manuscript H1/H2 (the export generates the title page from metadata).
- A single review CTA in back-matter; keyword slots are distinct buyer-intent phrases, no prohibited terms.
- Choose specific winnable categories; never miscategorise to game a chart; declare AI-assisted content per store rules.

Source: ../../agents/sc-kdp-publisher.md
