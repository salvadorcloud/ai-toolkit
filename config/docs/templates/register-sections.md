# <Register name, for example: Decision log, or Debt>

<One paragraph: what an entry here is, who writes one, and what makes it close. TODO(docs-sync)>

Open entries live here. An entry whose status becomes terminal moves once, verbatim, to the file
at the same relative path in the archive directory under the docs root, and nothing here is ever
deleted. The register is declared under `registers` in the repository profile, with its prefix
and its live and terminal statuses.

Each entry is a heading with its id and title, then a status line:

```
## <PREFIX>-<NNN>. <title>
**Date:** <opened, YYYY-MM-DD>. **Status:** <status word>[, <closed YYYY-MM-DD>][, <pointer>].
```

A terminal status carries the date it closed and may carry a pointer: an id, a pull request, a
path or a reason. A live entry may carry `**Verified:** <YYYY-MM-DD>`.

## <PREFIX>-001. <the first entry's title>
**Date:** <YYYY-MM-DD>. **Status:** <a live status word>.

<The entry. TODO(docs-sync)>
