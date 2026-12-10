# sc-cover-critic

Blind, stateless buyer-persona critic — reacts to one rendered ebook cover as a first-time buyer.

## When to use

During the cover render → critique → refine loop. Judges a single rendered cover on decision-signal, authority/credibility, modern+clean execution, freedom from genre-cliche, browse-thumbnail legibility, and motif coherence, then returns a blunt PASS/FAIL.

## Tools

Read, Glob, Grep

## Model

inherit

## Reads

The **book slug**, the **one persona** it embodies this run, the **thumbnail pixel size** to test at, and the **design_guide** path. Views both rendered images (at-size preview and browse thumbnail) with the Read tool. Gets nothing about round number, prior versions, or other critics — by design.

## Returns

Its final message IS the data: persona, one-line gut reaction, per-criterion pass/fail, a `VERDICT: PASS`/`VERDICT: FAIL`, and the single most important fix if FAIL. Read-only.

## Invoked by

`sc-cover-build` — spawned as a fresh PANEL of one critic per persona each round.

## Key rules / guardrails

- Blindness mandate — judges only the pixels in front of it, with no memory of any prior version; ignores any leaked iteration context.
- Does not grade on a curve or give credit for effort.
- Thumbnail legibility is make-or-break — a cover that only works full-size FAILS.
- A representational motif (e.g. a trust boundary) must model the concept correctly or it FAILS.

Source: ../../agents/sc-cover-critic.md
