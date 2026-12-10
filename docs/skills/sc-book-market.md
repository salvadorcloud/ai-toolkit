# sc-book-market

Build the end-to-end go-to-market and launch plan to drive a book toward #1 in its marketplace category, with every tactic store-ToS-compliant.

## When to use / trigger

"build the launch plan", "market the book", "go-to-market plan", "launch strategy", "plan the book launch", "how do I launch this book", or after the publishing package exists.

## Reads

- `.claude/book-market.yaml` manifest (slug, marketing dir, research files, bestseller-strategy file, marketplace ranking mechanics).
- Existing keywords/categories/comps/pricing research and the dated bestseller-strategy evidence base.

## Writes

- The marketing-options scoreboard and the phased `launch-plan` file (pre-launch runway, launch-week velocity, post-launch sustain).

## Calls / called by

- Orchestrates the **sc-market-researcher** and **sc-launch-strategist** agents.
- Uses **sc-panel-select** for tagline/positioning copy.
- Precondition: **sc-book-publish** must have run.

## Key rules / guardrails

- Strictly marketplace-ToS-compliant: refuse and flag purchased/incentivised/reciprocal reviews, bot sales, rank manipulation, miscategorisation, keyword-stuffing.
- Honest reviews only; truthful positioning (panel-select truthfulness gate non-negotiable).
- Never hardcode a volatile `[OBS]` number as evergreen — fetch dated, flag for re-verification.
- Do not overpromise #1; target a winnable narrow node / new-release badge.

## Invocation

`/sc-book-market`

Source: ../../skills/sc-book-market/SKILL.md
