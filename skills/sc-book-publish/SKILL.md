---
name: sc-book-publish
description: >-
  Assemble the complete publishing package for a finished book — market research (keywords,
  categories, comps, pricing), conversion blurb/description, metadata, front/back matter, pricing
  and store-program recommendation, and a pre-publish checklist — ready to upload to a marketplace
  (KDP or other). Use when the user says "publish the book", "build the publishing package",
  "assemble the KDP package", "prepare the listing", "make the book ready to list", or once a
  book's content is final and you're preparing to list it. Orchestrates sc-market-researcher,
  sc-panel-select, and the sc-kdp-publisher agent, then invokes sc-book-export. Reads the repo's
  .claude/book-publish.yaml for the slug, paths, and marketplace specifics. Ends with one VERDICT
  line.
requires:
  skills: [sc-nda-check, sc-panel-select]
  agents: [sc-kdp-publisher, sc-market-researcher]
  instance: [config/projects.json]
  host: [.claude/book-publish.yaml]
  commands: [git]
  mentions_only: [sc-book-export, sc-book-market]
---

# sc-book-publish

The project-agnostic publishing-package assembler: the generalisation of book-builder's
`book-publish`. It orchestrates the listing pipeline — market research → conversion copy
(generate → score → highest wins) → package assembly → export → verify — to make a finished book
ready to upload to a marketplace.

The **package-assembly engine is generic** (research → copy → metadata/front/back/pricing →
checklist). What is marketplace-specific — the store's metadata schema, keyword/category limits,
program economics (e.g. KDP Select/KU), and the AI-disclosure rule — lives in the manifest and in
the sc-kdp-publisher agent it spawns.

> Reference implementation: book-builder's `book-publish`. The conversion-copy step is the
> sc-panel-select engine (`~/.claude/skills/sc-panel-select/SKILL.md`); do not diverge from its
> generate → score → truthfulness-gate → highest-aggregate-wins flow.
>
> **Honest framing:** book-portable, not any-project. It assumes a book with chapters and a
> marketplace listing. The KDP/marketplace specifics are parameters in the manifest, not assumptions
> frozen into the engine; point `marketplace:` at another store and supply its schema to retarget.

## 1. Pin the git root, then resolve the manifest

This skill is **single-repo**: one book, one git root. All reads and writes stay inside it.

- **Resolve the git root first:** `git rev-parse --show-toplevel` is `<repo-root>`. If it fails,
  stop and tell the user. Never fall back to `$HOME` or a parent directory.
- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop) only to confirm `<repo-root>` is the intended project.
- Find the manifest at `<repo-root>/.claude/book-publish.yaml`. If **absent**, tell the user this
  repo has no sc-book-publish manifest yet and offer to scaffold one (§6 schema); never invent
  paths or marketplace rules silently.
- Take the **book slug** from the user (or `default_slug`). Resolve the manifest path templates by
  substituting `{slug}`. Reject any path that escapes `<repo-root>` via `..`, `~`, or an absolute
  prefix.

## 2. Preconditions

- Content is `final` (or near). Warn on open flags / unverified claims — a strong listing cannot
  fix weak content, and the opening "Look Inside" sample is part of conversion.
- Load the manifest's `book_config`, `structure`, and the finished chapters.

## 3. Steps (engine — generic, marketplace specifics from the manifest)

1. **Market research** — spawn the **sc-market-researcher** agent → the manifest's
   `marketing_dir`: `keywords.md`, `categories.md`, `comps.md`, `pricing.md` (keyword
   opportunities, winnable categories/BISAC, comparable titles + white space, pricing and program
   economics). Pass it the `marketplace` so it researches the right store.
2. **Conversion copy — generate → score → highest wins** via **sc-panel-select**. For each asset
   the manifest lists in `copy_assets` (e.g. title, subtitle, description/blurb, A+ content,
   editorial/ad hooks): run sc-panel-select seeded with the market research, with distinct
   generator angles (outcome-led, risk-led, authority-led, curiosity, audience-vs-audience) and
   the **truthfulness gate** (untruthful or ToS-risky options disqualified). Record the full
   scoreboard, winner, and rationale in the manifest's `marketing_options` file. The winners become
   the canonical copy for step 3.
3. **Assemble package** — spawn the **sc-kdp-publisher** agent → the manifest's `publish_dir`:
   `metadata` file, `front_matter`, `back_matter`, `pricing_recommendation`, `checklist`. Pass it
   the `marketplace`, the `design_guide`, and the selected copy winners. Front/back matter and
   metadata feed the EPUB build, so they follow the design guide (no duplicate title page, single
   review CTA, complete + accessible metadata).
4. **Export** — invoke the **sc-book-export** skill for `{slug}` to produce the reflowable EPUB (or
   confirm it exists and is current).
5. **Verify** the package against the marketplace's best practices (from the manifest's
   `marketplace`): metadata limits respected; subtitle/title consistent; the store's keyword slot
   count filled with distinct buyer-intent phrases; relevant winnable categories; copyright +
   disclaimer + review CTA present; EPUB has a working TOC and cover; AI-assistance disclosure
   handled per the store's current guidelines; no rights issues.
6. **Report** — completeness of the package, chosen keywords/categories, the pricing/program
   recommendation, the checklist's blocking items, and what still `[REQUIRES HUMAN]` (cover upload,
   account selections, tax/territory, final publish click).

## 4. After publishing

Run the **sc-book-market** skill for the go-to-market and launch plan.

## 5. Hard rules

- This skill prepares everything; it does **not** click "Publish" — the final upload and
  account-specific choices are human steps, clearly flagged `[REQUIRES HUMAN]`.
- **Keep positioning truthful to the manuscript.** Never promise what the book does not deliver;
  the truthfulness gate in step 2 is non-negotiable.
- Any content that names a client/engagement must pass **sc-nda-check** for the `book`/`public`
  surface before it ships in the listing.

## 6. The manifest schema (`.claude/book-publish.yaml`)

```yaml
# Per-repo sc-book-publish manifest. Lives at <repo-root>/.claude/book-publish.yaml.
# Declares this repo's book layout and the target marketplace. The assembly engine
# (research -> copy -> package -> export -> verify) stays generic; ALL specifics live here.
# {slug} is substituted with the book being published.
default_slug: <slug>                          # optional default if the user omits the slug
book_config:   "books/{slug}/book.yaml"        # positioning, scope, audience
structure:     "books/{slug}/skeleton.yaml"    # chapter skeleton / order
marketing_dir: "books/{slug}/marketing"        # sc-market-researcher writes here
publish_dir:   "books/{slug}/publish"          # sc-kdp-publisher writes here
metadata:      "books/{slug}/publish/kdp-metadata.yaml"
front_matter:  "books/{slug}/publish/front-matter.md"
back_matter:   "books/{slug}/publish/back-matter.md"
pricing_recommendation: "books/{slug}/publish/pricing-recommendation.md"
checklist:     "books/{slug}/publish/kdp-checklist.md"
marketing_options: "books/{slug}/publish/marketing-options.md"  # sc-panel-select scoreboard
design_guide:  "shared/epub-design-guide.md"   # front/back/metadata follow this (feeds the EPUB)
copy_assets:   [title, subtitle, description, a_plus, hooks]     # assets to generate+score
marketplace:   kdp                             # which store's rules apply (kdp | other)
                                               # the agents read this to apply the right schema,
                                               # keyword/category limits, program economics, and
                                               # AI-disclosure rule
```

## 7. Output

Report: the package completeness; chosen keywords/categories; the pricing/program recommendation;
the sc-panel-select winners with their scoreboard; the checklist's blocking items; the
`[REQUIRES HUMAN]` steps; and the export status.

End with one line:

`VERDICT: PASS` (package complete, only human-only steps remain) or
`VERDICT: ISSUES — <n> blocker, <n> major, <n> minor`.

## 8. Boundaries

- **Do not click Publish** or fabricate ISBNs/ASINs/sales figures — those are human-only.
- **Do not relax the truthfulness gate** to make a stronger listing; positioning must match the book.
- **Do not freeze one store's rules into the engine** — the marketplace schema, slot limits, and
  program economics are manifest parameters carried into the agents.
- Marketing amplifies a good book; it does not substitute for content quality or a strong sample.
