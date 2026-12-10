# sc-book-export

Render a finished markdown manuscript into a reflowable, marketplace-ready EPUB3 through the repo's declared toolchain and a render→critique→fix design loop.

## When to use / trigger

"export the book", "build the EPUB", "render the ebook", "make the Kindle file", "produce the EPUB", or once chapters are final and the publishing package exists, before uploading to a marketplace.

## Reads

- `.claude/book-export.yaml` manifest (book slug, chapter/front/back-matter paths, metadata file, toolchain commands, stylesheet, design-guide).
- Final chapter markdown, front/back matter, metadata file, cover image.

## Writes

- The EPUB at the manifest's `output_path` (a git-ignored build artifact). Fixes go to source only (markdown, front/back matter, export CSS) — never the EPUB.

## Calls / called by

- Runs on the **sc-review-loop** engine for the design critique loop.
- Optionally delegates to a manifest-named critique sub-skill.
- Called by **sc-book-publish** as the final export step.

## Key rules / guardrails

- Never ship on mechanical validation alone; a validator pass with open design blockers is not a pass.
- Fixes go to source, never the EPUB; the EPUB is regenerable.
- Do not fabricate an EPUB when the toolchain is missing — stop and tell the user to install it.
- Cap the design loop at 3 rounds, then escalate.

## Invocation

`/sc-book-export`

Source: ../../skills/sc-book-export/SKILL.md
