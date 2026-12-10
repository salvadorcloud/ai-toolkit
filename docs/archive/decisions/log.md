<!-- ARCHIVE: closed entries, kept for history and audit. Nothing here binds. Regular work reads docs/decisions/log.md. -->

# Archive: log.md

## TK-056. The vendored toolkit broke its host's documentation gate
**Date:** 2026-08-28. **Status:** Superseded by TK-096, 2026-09-01. **Caught by a consuming repository's CI, not by ours.**

The first refresh pull request into `book-builder` failed that repository's docs gate with four
broken links, all inside `.claude/toolkit/config/docs/templates/readme-root.md`.

The templates contain links like `[architecture](docs/architecture.md)`, which are correct once a
template has been copied and substituted, and dangling everywhere else. Vendoring puts them inside
the consuming repository, whose own gate link-checks every markdown file it tracks. **Every
repository adopting the toolkit would have failed its docs gate on the adoption commit itself.**

The obvious fixes were both wrong. Excluding `.claude/toolkit/` from each host's gate pushes work
onto every adopter and silently unchecks a directory. Dropping the templates from the vendored
copy removes the scaffolding a repository may legitimately want.

**The actual fix:** a template does not contain links. Paths are code spans, substituted into real
links when the template is used. A link that only resolves after substitution has no business
being a link, and calling it one was the error.

**The general shape.** A tool that installs itself into other repositories inherits their gates.
Anything it vendors must satisfy every gate its hosts run, not merely its own. Our gate passed
this file for months because our own docs root excludes the templates directory; the host's did
not.

## TK-064. Releases are paused while the toolkit is still being developed
**Date:** 2026-08-28. **Status:** Superseded by TK-127 (2026-10-23): releases resumed without this being ended, and the pause it recorded let seven weeks pass with nothing released.

Twelve releases were cut in one day. Every one was reactive: adoption into a real host kept
finding host-compatibility defects (TK-056, TK-057, TK-058, TK-061, TK-063), and each fix had to
be released before the next adoption attempt could use it.

That was the right loop while adoption was the thing finding the bugs. It has now found them, so
work continues on `main` **unreleased**, and the fleet is refreshed once when the toolkit settles
rather than chased version by version.

**What this changes in practice:** no version bump and no tag per merge. A consuming repository's
lockfile still pins a commit, so nothing loses traceability in the meantime.
