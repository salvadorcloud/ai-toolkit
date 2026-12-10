# <Register name, for example: Work queue>

<One paragraph: what a row here is, who adds one, and what makes it close. TODO(docs-sync)>

Open rows live here. A row whose status becomes terminal moves once, verbatim, to the file at the
same relative path in the archive directory under the docs root, and nothing here is ever deleted.
The register is declared under `registers` in the repository profile, with its prefix and its live
and terminal statuses.

The status cell starts with the status word. A terminal status carries the date it closed and may
carry a pointer: an id, a pull request, a path or a reason.

| Id | <Item> | Status |
|----|--------|--------|
| <PREFIX>-1 | <the first item. TODO(docs-sync)> | <a live status word> |
