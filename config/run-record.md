# Run record

The measurement format behind Goal G58. Optimisation without measurement is preference dressed
as engineering, and the efficiency observer is explicitly required to cite evidence.

Written to the path a repository declares in `state.generated`, appended per substantial run.
A run is substantial when it exceeds the profile's
`efficiency.observer_threshold_tool_calls` (default 40): below that, observing costs more than
it saves (TK-015).

## Format

One YAML document per run, appended:

```yaml
- run: 2026-08-27T17:40:00Z
  task: "one line, what the run was for"
  work_unit: skill            # what this repository counts: chapter, page, skill, PR
  units: 3
  tool_calls: 62
  review_rounds: [2, 1, 3]    # per unit; a 3 means it hit the cap
  rework: 1                   # units revisited after being called done
  pivots: 0                   # approach changes (execution-doctrine section 2)
  degraded_checks: []         # gates that could not run, and why
  outcome: complete           # complete | escalated | abandoned
  notes: "what actually cost the time"
```

## What each field is for

- **`review_rounds`** carries the most signal. A unit reaching the cap did not converge, and
  three rounds at the cap across a run means the contract is wrong, not the writing.
- **`rework`** catches the expensive failure the round count hides: work declared done and then
  reopened, which is usually a missing declaration rather than a careless pass.
- **`pivots`** is not a defect count. A run with zero pivots and high rework was probably
  persisting with an approach it should have changed.
- **`degraded_checks`** is why a clean run is not automatically a good one. A run that passed
  with three gates unable to execute passed less than it appears to have.

## What is not recorded

No content, no claims, no client or engagement material, no file contents. The record measures
the *shape* of a run, and it must be safe to read on any surface.
