# Evidence vocabulary

The canonical provenance markers for the fleet (TK-012, Goal G28). One vocabulary, so that a
reviewer lens applies the same rule in every repository. A repository profile selects the subset
in force; it never invents a marker.

Before this was settled, three vocabularies were in use across three repositories and the
reviewer agents could contradict each other. This set subsumes all three.

## The markers

| Marker | Means | Obligation |
|--------|-------|------------|
| `[INTERNAL]` | Sourced from an internal system, document or named person | Say which one |
| `[PUBLIC]` | Sourced from a public document | Link it |
| `[ASSUMPTION]` | An inference, not yet confirmed | Name what would confirm it |
| `[UNVERIFIED]` | Heard but unchecked | Carries an owner and a date, or it is deleted |
| `[NEEDS-SOURCE]` | A load-bearing claim with no source yet | Blocks publication of that claim |

## Dating

Anything time-sensitive carries `as of <date>`. This absorbs the older `[OBS as of <date>]`
form: an observation is `[INTERNAL]` or `[PUBLIC]` **plus** a date, not a separate marker. The
older `[DOC]` form maps to `[PUBLIC]` or `[INTERNAL]` depending on where the document lives.

Where a claim was true on a date and may not be now, keep it and date it rather than deleting
it. The rule is not that documents are always right; it is that they never silently pretend to
be.

## Why markers are not optional on load-bearing claims

An undated, unsourced claim is indistinguishable from an invented one six months later, by which
time nobody remembers which it was. The marker is what makes the difference recoverable.
