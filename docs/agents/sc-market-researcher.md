# sc-market-researcher

Researches a book's marketplace — keywords, categories, comps, pricing, and a best-seller strategy.

## When to use

Before the listing or launch plan is written. Researches keyword opportunities, category/BISAC selection, comparable titles, pricing benchmarks, positioning gaps, and a dated, evidence-labelled best-seller-strategy file. Default marketplace: Amazon KDP.

## Tools

Read, Write, Edit, Glob, Grep, WebSearch, WebFetch

## Model

inherit

## Reads

The **book slug**, the **marketplace**, the resolved `marketing_dir`, and the book config / audience context.

## Returns

Writes five files into `marketing_dir` — keywords.md, categories.md, comps.md, pricing.md, and bestseller-strategy-research.md — then a structured summary. Outputs feed sc-kdp-publisher and sc-launch-strategist. Producer agent; no review verdict.

## Invoked by

`sc-book-publish`, `sc-book-market`.

## Key rules / guardrails

- Evidence over assertion — cite sources with an "as of" date; label strategy claims `[DOC]` vs `[OBS as of <date>]`.
- Be realistic about "#1" — charting #1 means #1 in a category; recommend categories specific enough to be winnable yet relevant.
- No manipulation tactics — no miscategorisation, no irrelevant keyword stuffing.
- Stay truthful to the book's actual content; positioning must be deliverable.

Source: ../../agents/sc-market-researcher.md
