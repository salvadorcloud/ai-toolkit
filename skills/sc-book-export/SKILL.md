---
name: sc-book-export
description: >-
  Render a finished book's markdown manuscript into a reflowable, marketplace-ready EPUB3 — with
  front/back matter, cover, metadata, and a logical table of contents — through the repo's
  declared toolchain (Pandoc + a diagram renderer) and a render→critique→fix design loop. Use
  when the user says "export the book", "build the EPUB", "render the ebook", "make the Kindle
  file", "produce the EPUB", or once chapters are final and the publishing package exists, before
  uploading to a marketplace (KDP or other). Reads the repo's .claude/book-export.yaml for the
  book slug, output paths, toolchain commands, and design-guide path; the render→critique loop
  stays generic. Ends with one VERDICT line.
requires:
  skills: [sc-review-loop]
  instance: [config/projects.json]
  host: [.claude/book-export.yaml]
  commands: [git, pandoc, python3]
  mentions_only: [sc-book-publish]
---

# sc-book-export

The project-agnostic ebook exporter: the generalisation of book-builder's `book-export`. It
turns a markdown manuscript into a **reflowable EPUB3** through the repo's declared toolchain and
will not ship on mechanical validation alone — it runs a **render → design-critique → fix** loop
on the sc-review-loop engine (`~/.claude/skills/sc-review-loop/SKILL.md`) until no blocker/major
design finding remains.

The export **engine is generic** (assemble → metadata → Pandoc → validate → design loop). What is
book- and marketplace-specific — the book slug, the directory layout, the toolchain commands, the
design-guide reference, the target marketplace's EPUB constraints — lives in the repo's manifest.

> Reference implementation: book-builder's `book-export`. Do not diverge from the sc-review-loop
> severity ladder, VERDICT line format, 3-round cap, or escalation rules.
>
> **Honest framing:** this is *book-portable*, not any-project. It works for any book repo that
> declares the manifest below; it is not a general document converter. The marketplace specifics
> (KDP vs another store's EPUB rules) are parameters, not assumptions baked into the engine.

## 1. Pin the git root, then resolve the manifest

This skill is **single-repo**: one book, one git root. All reads and writes stay inside it.

- **Resolve the git root first:** `git rev-parse --show-toplevel` from the working directory is
  `<repo-root>` for the whole run. If it fails (not a git repo), stop and tell the user. Never
  fall back to `$HOME` or a parent directory.
- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop) only to confirm `<repo-root>` is the intended project.
- Find the manifest at `<repo-root>/.claude/book-export.yaml`. If **absent**, tell the user this
  repo has no sc-book-export manifest yet and offer to scaffold one (§6 schema); never invent
  paths or toolchain commands silently.
- Take the **book slug** from the user (or the manifest's `default_slug`). Resolve the manifest's
  path templates by substituting `{slug}`. Reject any resolved path that escapes `<repo-root>` via
  `..`, `~`, or an absolute prefix.

## 2. Preconditions

- Chapters in the manifest's `chapters_dir` are `final` (or the user explicitly wants a draft
  export). Warn if any chapter is not final or carries open flags.
- The manifest's `front_matter`, `back_matter`, and `metadata_file` exist (run sc-book-publish
  first if not). The cover image path (if any) is in the metadata.
- **The toolchain must be installed.** Run each command in the manifest's `toolchain.check` list
  (e.g. `pandoc --version`); if any is missing, tell the user how to install it (the manifest's
  `install` hint) and stop. Do not fabricate an EPUB.

## 3. Build (engine — generic, driven by the manifest)

If the manifest declares a `build_command` (e.g. `python3 scripts/build-epub.py {slug}`), prefer
running it — it encodes the repo's full pipeline. Otherwise assemble the pipeline yourself:

1. **Assemble** the manuscript order: front-matter → chapters (by `order`) → back-matter.
   - **Strip each chapter's YAML front matter** so Pandoc does not misparse it.
   - **Namespace footnotes per chapter** — rewrite `[^id]` to `[^c<N>-id]`; chapters reuse short
     footnote ids that collide when concatenated.
   - Ensure front-matter and back-matter each **begin with a top-level `#` heading** so they
     become their own EPUB sections (otherwise their `##` content folds into the previous chapter).
   - Render diagram blocks (e.g. ```mermaid) to images via the manifest's diagram renderer so they
     are EPUB-safe; **convert fragile task-list checkboxes** `- [ ]` to a glyph; give tables
     content-proportional column widths so wide grids reflow on a narrow screen rather than
     overflowing.
2. **Build EPUB metadata** from the manifest's `metadata_file` (title, subtitle, author, language,
   publisher/imprint, description, rights) into a Pandoc metadata file or `--metadata` flags.
3. **Run Pandoc** to produce the manifest's `output_path`: reflowable EPUB3 (`-t epub3`); a logical
   TOC (`--toc --toc-depth=2`); embedded cover (`--epub-cover-image` if a cover exists); chapter
   breaks on top-level headings (`--epub-chapter-level=1` / `--split-level=1` per Pandoc version);
   the manifest's `stylesheet` for clean reflowable typography; accessibility metadata.

> **Changing the export mechanism? Validate on one hard case FIRST.** Before applying any pipeline
> change (CSS, table/footnote assembly, glyph conversion) book-wide, build it on a single
> representative unit that includes the hard case — a table with an in-cell footnote, a chapter
> with a wide grid — and check the validator + render. A raw-HTML table-conversion attempt once
> silently broke every in-cell footnote and cost a full second build before it surfaced.

## 4. Validate (mechanical — fast gate)

Confirm the file exists and is non-empty. Run the manifest's `validator` (e.g. `epubcheck`) if
declared; target 0 fatals/errors/warnings. Verify the TOC and that the first chapter renders (the
opening 10% "Look Inside" sample should be strong). **Every image must have descriptive alt text**
— flag any image missing it before declaring the export ready. A failing mechanical validation is
a **blocker**.

## 5. Visual design review — render → critique → fix LOOP (sc-review-loop engine)

Do not ship on mechanical validation alone, and do not ship until the design critique is
satisfied. Apply sc-review-loop exactly: **stop when there are no blocker- or major-severity
design findings; cap 3 rounds, then escalate** — never force a still-broken EPUB to ship-ready.

```
round = 1
loop:
  render   = render_sample(epub)            # see Render below
  findings = critique(render)               # see Critique below
  blocking = findings where severity in {blocker, major}
  if blocking is empty:    mark design-satisfied -> ship-ready; break
  if round >= 3:           ESCALATE {open blocking findings, what each round tried}; break
  apply_fixes(blocking)                      # to SOURCE only — markdown / front-back matter / export CSS
  re-run steps 3–4                           # re-assemble + re-export + mechanical validation
  round += 1
```

- **Render (something viewable).** Reflowable EPUB has no fixed pages, so render a representative
  sample: prefer the manifest's `render_command` (e.g. `ebook-convert {epub} {pdf}` via Calibre)
  and `Read` the resulting PDF pages; if absent, open the assembled XHTML in a browser and
  screenshot key spreads. Always also `Read` the **cover image** directly.
- **Sample, do not skim everything:** the cover, the title/copyright front matter, the start of
  chapter 1, one mid-chapter spread containing a **table, a figure, and a list**, a
  footnote/citation, and the back matter.
- **Critique** against the manifest's `design_guide` checklist: structure & navigation (parts,
  numbered chapters, no empty-shell TOC entries), typographic hierarchy and emphasis discipline,
  images (present, captioned, alt text), **tables (prose-in-a-grid restructured to stacked blocks,
  not just styled)**, notes, callout register, front/back matter (no duplicate title page, single
  review CTA), cover at thumbnail, and accessibility. **Always look at the worst case: narrowest
  screen, largest font, dark mode.** If the manifest names a critique sub-skill, delegate to it;
  otherwise critique in-context against the guide.
- **Fixes go to source, never the EPUB**, and re-review is **targeted** — re-check what the fixes
  changed, do not re-litigate settled spreads. Minor/stylistic findings do not keep the loop open
  (note them in the report).

## 6. The manifest schema (`.claude/book-export.yaml`)

```yaml
# Per-repo sc-book-export manifest. Lives at <repo-root>/.claude/book-export.yaml.
# Declares this repo's book layout, toolchain, and design authority. The export engine
# (assemble -> Pandoc -> validate -> design loop) stays generic; ALL specifics live here.
# {slug} is substituted with the book being exported.
default_slug: <slug>                         # optional default if the user omits the slug
chapters_dir: "books/{slug}/chapters"        # where the final markdown chapters live
front_matter: "books/{slug}/publish/front-matter.md"
back_matter:  "books/{slug}/publish/back-matter.md"
metadata_file: "books/{slug}/publish/kdp-metadata.yaml"  # title/subtitle/author/lang/rights/cover
output_path:  "books/{slug}/export/{slug}.epub"          # git-ignored build artifact
stylesheet:   "shared/epub.css"              # reflowable typography; overridable per book
design_guide: "shared/epub-design-guide.md"  # the design authority the critique scores against
build_command: "python3 scripts/build-epub.py {slug}"    # optional: the repo's full pipeline
render_command: "ebook-convert {epub} {pdf}" # optional: how to render a viewable sample
toolchain:                                   # marketplace/format-specific tools + how to verify
  check:   ["pandoc --version", "mmdc --version"]
  validator: "epubcheck"                     # mechanical validator; 0 errors target
  install: "brew install pandoc epubcheck; npm i -g @mermaid-js/mermaid-cli"
marketplace: kdp                             # which store's EPUB rules apply (kdp | other)
```

## 7. Report

Report: the output path and size; the mechanical validation result; the number of design rounds
run and the final design-critique status (design-satisfied vs flagged); findings by severity; and
any warnings (missing cover, non-final chapters included, images missing alt text). If the loop
capped at 3 rounds, **escalate** with the open blocking findings and what each round tried rather
than presenting the EPUB as ship-ready.

End with one line:

`VERDICT: PASS` (export is design-satisfied and mechanically valid) or
`VERDICT: ISSUES — <n> blocker, <n> major, <n> minor` (escalated or still-failing).

## 8. Boundaries

- **Never ship on mechanical validation alone.** A validator pass with open design blockers is
  not a pass.
- **Fixes go to source, never the EPUB** — markdown, front/back matter, or export CSS. The EPUB is
  a regenerable build artifact; never hand-edit it.
- **Do not fabricate an EPUB** when the toolchain is missing — stop and tell the user to install it.
- **Do not weaken the loop's exit condition** to ship — cap 3, then escalate.
- Marketplace EPUB constraints are a manifest parameter; do not freeze one store's rules into the
  engine.
