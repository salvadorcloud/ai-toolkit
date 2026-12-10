# sc-launch-strategist

Builds the end-to-end, ToS-compliant go-to-market and launch plan to drive a book toward #1.

## When to use

After the publishing package exists. Builds the pre-launch, launch-week, and post-launch phases covering reviews, pricing promos, ads, audience building, and ranking mechanics. Default marketplace: Amazon KDP.

## Tools

Read, Write, Edit, Glob, Grep, WebSearch, WebFetch

## Model

inherit

## Reads

The **book slug**, the **marketplace**, resolved paths (`marketing_dir`, `research_files`, `bestseller_strategy`, `launch_plan`), the book/audience context, and the `bestseller_strategy` file the market-researcher produced (commissions it if absent).

## Returns

Writes the `launch_plan` from the template — a phased plan with every number dated and evidence-labelled. Producer agent; does not end with a review verdict.

## Invoked by

`sc-book-market`.

## Key rules / guardrails

- Evidence discipline — every number is labelled `[DOC]` (store-documented rule) or `[OBS as of <date>]` (practitioner-observed); never hardcode a volatile [OBS] number as durable.
- Every tactic must be store-ToS-compliant.
- The pre-launch runway is the load-bearing work — ads amplify an audience, they don't manufacture velocity.
- ARC/launch team must be genuine target readers, never friends/family; invite honest reviews, never require or reward one.

Source: ../../agents/sc-launch-strategist.md
