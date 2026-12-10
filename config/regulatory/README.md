# Regulatory sources — the user-level mirror of primary texts

This directory is the **shared local mirror of official / primary regulatory texts** — the
source-of-truth documents that load-bearing regulatory claims rest on, in any project, per
the source-priority hierarchy in [reference.md](reference.md). It lives in the versioned
`mac_dot_files` repo at `claude/config/regulatory/` and is reachable everywhere as
`~/.claude/config/regulatory/` via the config symlink.

> Promoted from book-builder's `regulatory-sources/` (the reference implementation) by
> sc-promote-tool. Book-builder may keep its own repo-local mirror; a repo selects its
> mirror via `.claude/regulatory-check.yaml` (`mirror:` key, default this directory).

**Agents look here first.** The sc-regulatory lens agent (and any citation/grounding lens)
consults this mirror before going online, and only fetches from the web when a regime is
missing here or its local copy is flagged stale.

## The manifest is the index — and the only committed state

[`manifest.yaml`](manifest.yaml) lists every document, its official identifier (EU CELEX /
UK URL), the local file(s), the version date (`as_of`), and integrity/freshness fields
(`sha256`, `pages`, `last_checked`). For each regime, cite the artifact marked
`preferred: true` — the **consolidated** text where one exists (corrigenda/amendments folded
in), otherwise the **adopted** text.

The PDFs and their `.source.txt` siblings are a **rebuildable local cache** and are
gitignored — committing ~40MB of binaries to a dotfiles repo would be wrong, and the
manifest's URLs + sha256 fields fully determine them. On a fresh machine:

1. `python3 update-regulatory-sources.py` — rebuilds everything fetchable headlessly
   (legislation.gov.uk, EU Publications Office cellar).
2. Anything reported under `needs_browser_refresh` (EUR-Lex WAF) or marked `manual`
   (US sources behind CDN/WAF): fetch by hand per the notes below, then `--stamp`.
3. Until the cache is rebuilt, reviewers simply fall back to the official online source —
   the mirror is the fast path, never the only path.

Each PDF has a sibling `<file>.source.txt` (generated from the manifest) recording its
source URL, version, and hash — don't hand-edit those; they're regenerated.

## Keeping it current — `update-regulatory-sources.py`

Freshness is automated; you consume the mirror, you don't maintain it by hand. Run from
this directory (or by absolute path — the script resolves its own location):

| Command | What it does |
|---|---|
| `python3 update-regulatory-sources.py` | **Refresh.** Re-download each file, replace if changed, update hashes/dates. |
| `… --check` | Offline integrity + staleness check (exit 1 past `max_age_days`) — suitable for a repo's Stop hook or build preflight. |
| `… --verify` | Offline integrity only (files present, hashes match the manifest). CI-safe. |
| `… --stamp` | Recompute hashes/pages from local files and rewrite the manifest + `.source.txt` (use after adding a file by hand). |

Requires Python 3 + PyYAML (`pip install pyyaml`).

### The EUR-Lex WAF caveat

EUR-Lex sits behind a bot challenge that blocks scripted downloads. The updater fetches
what it can headlessly (legislation.gov.uk and the EU Publications Office "cellar") and
reports anything it can't under `needs_browser_refresh`. To refresh those: in a connected
Chrome, open any `eur-lex.europa.eu` page (this clears the WAF), then fetch each PDF
in-page (`fetch(url, {credentials:'include'})`) using the CELEX id from the manifest, save
it to its folder, and run `--stamp`.

## Adding a new regime

1. Create `<slug>/` here and drop the official PDF in it.
2. Add a `documents:` entry to `manifest.yaml` (slug, title, jurisdiction, `official_page`,
   and an `artifacts:` list with `kind`, `path`, `method`, `celex`/`url`, `as_of`, and
   `preferred`).
3. Run `python3 update-regulatory-sources.py --stamp` to fill hashes/pages and generate
   the `.source.txt`.

A document whose canonical form is an HTML statute (no single PDF) carries
`artifacts: []` and records its official URLs in the manifest `note`.

## How tools use this

- **`sc-regulatory`** (agent) — the reviewer lens: judges regulatory claims in content
  against the mirror first, then official portals. Spawned by sc-content-review,
  sc-book-build, or the sc-regulatory-check skill.
- **`sc-regulatory-check`** (skill) — the standalone entry point: validate a draft's
  regulatory claims, or maintain this mirror (refresh / verify / add a regime).
- A repo can override the mirror location or narrow the regime scope in its
  `.claude/regulatory-check.yaml` (schema in the sc-regulatory-check skill).
