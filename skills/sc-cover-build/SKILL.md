---
name: sc-cover-build
description: >-
  Design and iterate a professional, modern, clean ebook cover through a render → critique →
  refine loop with a blind, fresh buyer-persona panel each round. Use when the user says "make the
  book cover", "design the cover", "build the cover", "iterate the cover", "work on the cover", or
  wants a marketplace ebook cover produced and refined until it passes the buyer-persona critique
  and the browse-thumbnail legibility test. Drives the repo's reusable cover generator and spawns
  a fresh panel of sc-cover-critic agents every round (one per persona) so each verdict is an
  unbiased first impression. Reads the repo's .claude/cover-build.yaml for the slug, dimensions,
  generator command, and persona panel; the cap-and-escalate loop stays generic. Ends with one
  VERDICT line.
requires:
  skills: [sc-review-loop]
  agents: [sc-cover-critic]
  instance: [config/projects.json]
  host: [.claude/cover-build.yaml]
  commands: [git, python3]
  mentions_only: [sc-book-export]
---

# sc-cover-build

The project-agnostic cover builder: the generalisation of book-builder's `cover-build`. It builds
a professional ebook cover by running the repo's reusable generator and looping **render →
critique → refine** until the cover passes both the buyer-persona critique and the
browse-thumbnail legibility test. The cover is a build artifact: the **metadata and brand are the
source**, the PNG is regenerable.

The **blind-panel loop is the generic engine** (render → fresh blind panel → collect verdicts →
orchestrator-only refine → repeat, cap 3 then escalate). What is book- and marketplace-specific —
the cover dimensions, the generator command, the persona panel, the design-guide reference, the
brand palette — lives in the manifest and in the sc-cover-critic agent it spawns.

> Reference implementation: book-builder's `cover-build`. The loop follows the sc-review-loop
> conventions (`~/.claude/skills/sc-review-loop/SKILL.md`): cap 3 rounds, then escalate.
>
> **Honest framing:** book-portable, not any-project. It assumes a book cover generated from
> metadata, judged by buyer personas at a marketplace browse-thumbnail size. The dimensions,
> personas, and thumbnail size are manifest parameters, not assumptions hardcoded into the loop.

## 1. Pin the git root, then resolve the manifest

This skill is **single-repo**: one book, one git root. All reads and writes stay inside it.

- **Resolve the git root first:** `git rev-parse --show-toplevel` is `<repo-root>`. If it fails,
  stop and tell the user. Never fall back to `$HOME` or a parent directory.
- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop) only to confirm `<repo-root>` is the intended project.
- Find the manifest at `<repo-root>/.claude/cover-build.yaml`. If **absent**, tell the user this
  repo has no sc-cover-build manifest yet and offer to scaffold one (§5 schema); never invent the
  generator command, dimensions, or persona panel silently.
- Take the **book slug** from the user (or `default_slug`). Resolve the manifest path templates by
  substituting `{slug}`. Reject any path that escapes `<repo-root>`.

## 2. Inputs and outputs

- **Inputs it reads** (from the manifest's `inputs`): the `metadata` file (required) — `title`,
  `subtitle`, the `author` contributor; the optional `cover_config` overrides (palette tokens,
  eyebrow, regimes, authority line). If the cover-config is absent, the generator falls back to its
  baked-in brand palette.
- **Outputs** (from the manifest's `outputs`): the full-size `cover` PNG consumed by the export; an
  at-size `preview`; and the browse-thumbnail `thumb` used for the legibility test.

## 3. The loop (the heart of this skill)

Iterate exactly like the sc-review-loop: **cap 3 rounds, then escalate** — never present a cover
that still fails.

**Each round's critique is a fresh, blind panel — not a progressive review.** Every round you spawn
**brand-new sc-cover-critic subagents (one per persona in the manifest's `personas` list)**, each of
which has **never seen any earlier version** of this cover. You — the orchestrator — are the only
one who remembers the iteration; the reviewers must not. This keeps every verdict an **unbiased
first impression** instead of a judgement anchored on "what changed since last time." Do **not**
critique the cover yourself in-context (you are biased by every prior version you have seen);
**delegate the critique to the fresh agents every round.**

```
round = 1
loop:
  run: <manifest.generator_command for {slug}>          # 1) render
  # 2) FRESH BLIND PANEL — spawn one sc-cover-critic per persona, IN PARALLEL.
  #    Pass each ONLY: the book slug + its assigned persona. Pass NOTHING about the round
  #    number, prior versions, what you changed, or what an earlier critic said.
  verdicts = parallel(
      Task(sc-cover-critic, persona=P, slug=<slug>) for P in manifest.personas
  )                                                      # 3) each agent VIEWs both images itself
  if all verdicts == PASS:                               # (each PASS already includes the
      mark cover satisfied -> ship; break                #  make-or-break thumbnail test)
  if round >= 3:
      ESCALATE {the failing verdicts + their single-most-important fixes, what you tried}; break
  refine: edit cover_config (palette/eyebrow/regimes/authority)
          or the generator emblem/text geometry          # 4) refine — orchestrator only
  round += 1
```

1. **Render** — run the manifest's `generator_command` (e.g. `python3 scripts/build-cover.py {slug}`).
2. **Spawn the fresh blind panel.** One sc-cover-critic subagent per persona in `personas`, in
   parallel. The agent definition is the source of the rubric (decision-signal,
   authority/credibility, modern+clean, no-cyber-cliche, the thumbnail-legibility make-or-break
   test, and motif coherence) and of the **blindness mandate**. Your spawn prompt to each agent
   carries **only** the book slug, the persona to embody, and the manifest's `thumb_px` and
   `design_guide` — **never** the round, the diff, the previous cover, or another critic's verdict.
3. **Collect verdicts.** Each agent returns a per-criterion breakdown, an overall **PASS/FAIL**, and
   (on FAIL) its single most important fix. The cover is satisfied only when **all personas return
   PASS**.
4. **Refine** — *orchestrator only*, using the failing agents' fixes: edit the `cover_config`
   (palette, eyebrow, regimes, authority line) or, for structural changes, the emblem/text geometry
   in the generator. The reviewers never refine and never carry state.
5. **Repeat** — re-render and spawn a **brand-new** blind panel (do not reuse the prior agents or
   their context) until **all personas PASS**.

## 4. Design principles (bake these in)

- Follow the manifest's `design_guide` cover contract (aspect ratio, minimum long-side resolution,
  RGB/sRGB, embedded via the export's cover flag, thumbnail-legible). The manifest's `dimensions`
  satisfy it.
- **Design for the thumbnail first.** If it fails at `thumb_px`, it fails — composition and type
  size follow from that constraint.
- **Restrained palette with one accent**; avoid rainbow gradients and competing highlights.
- **Strong type hierarchy with a legible title**: eyebrow → title → rule → subtitle → regimes; the
  title is the loudest element and must survive downscaling.
- **Abstract, on-domain motif over literal imagery** — use the book's own reference concept, not
  stock-genre clichés.
- **Use the brand palette if one exists** (the generator's baked-in tokens are the default).

## 5. The manifest schema (`.claude/cover-build.yaml`)

```yaml
# Per-repo sc-cover-build manifest. Lives at <repo-root>/.claude/cover-build.yaml.
# Declares this repo's cover generator, dimensions, and persona panel. The blind-panel
# render->critique->refine loop stays generic; ALL specifics live here. {slug} is substituted.
default_slug: <slug>
generator_command: "python3 scripts/build-cover.py {slug}"   # the reusable cover generator
dimensions: "1600x2560"                       # full-size cover (>=1600 long side, ~1.6:1)
thumb_px: 160                                 # the browse-thumbnail legibility test size
design_guide: "shared/epub-design-guide.md"   # cover contract the panel scores against (e.g. §10)
inputs:
  metadata:     "books/{slug}/publish/kdp-metadata.yaml"      # title/subtitle/author (required)
  cover_config: "books/{slug}/publish/cover-config.yaml"      # optional palette/eyebrow/etc overrides
outputs:
  cover:   "books/{slug}/publish/cover.png"                   # consumed by sc-book-export
  preview: "books/{slug}/publish/concepts/_preview.png"       # at-size review
  thumb:   "books/{slug}/publish/concepts/_thumb160.png"      # browse-thumbnail test
personas: [CISO, CTO, CEO_board]              # the blind panel — one sc-cover-critic per persona
marketplace: kdp                              # which store's cover rules apply (kdp | other)
```

## 6. Ship

Once the cover is chosen, the `cover` output is picked up automatically by the export. **Rebuild the
EPUB** to embed the new cover — re-run the **sc-book-export** skill for `{slug}`.

## 7. Output

Report: the number of rounds run; the final panel status (all-pass vs escalated); each persona's
verdict and (on fail) its single most important fix; what the orchestrator changed each round; and
the output paths. If the loop capped at 3 rounds, **escalate** with the failing verdicts and what
each round tried rather than presenting the cover as ship-ready.

End with one line:

`VERDICT: PASS` (all personas pass, including the thumbnail test) or
`VERDICT: ISSUES — <n> blocker, <n> major, <n> minor` (escalated or still-failing; each failing
persona is at least a major).

## 8. Boundaries

- **Keep the panel blind and stateless.** Never leak round/diff/prior-version context to a critic;
  spawn fresh agents every round; never reuse a prior agent's context.
- **Do not critique the cover yourself in-context** — you are biased by every version you have seen;
  delegate to the fresh panel.
- **Covers are a build artifact** — change the config or generator and re-render; never hand-paint a
  PNG so the result stays reproducible.
- **Do not weaken the loop's exit condition** to ship — cap 3, then escalate.
- The dimensions, personas, thumbnail size, and marketplace cover rules are manifest parameters;
  do not freeze one book's or store's values into the loop.
