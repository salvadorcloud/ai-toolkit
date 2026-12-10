# Execution doctrine

How a long piece of work is carried out once it has started. The review loop governs whether
output is good enough; this governs whether the *approach* is still right while it runs.

Plans are checked before adoption. Nothing was checking them afterwards, and a plan's premises
are exactly the thing that moves while it executes (Goals G52 to G55).

Normative. A skill or agent running multi-step work follows this.

## 1. Checkpoints re-verify premises

A plan is approved on premises: that a file has a certain shape, that a gate exists, that an
interface behaves a certain way, that a decision still stands. Long work must re-check the
premises it depends on rather than assume the approval carried them.

At each declared checkpoint:

- Re-read the premises this stage depends on, from the repository, not from the plan's prose.
- Where a premise has moved, **stop and say so** before continuing. A stage built on a premise
  that has changed produces work that must be redone, and usually is not.
- Where a premise cannot be checked, record it as `[ASSUMPTION]` with what would confirm it.

Checkpoints belong at stage boundaries, not on a timer. A stage that cannot state its premises
is a stage that has not been designed.

## 2. A loop can exit sideways

The review loop caps at three rounds and then escalates. That cap is a hard exit condition and
is never collapsed. But three attempts at the *same* approach is not persistence, it is a stuck
loop with a countdown.

- A finding that survives **two** rounds triggers a change of approach, not a third identical
  attempt. Say what is being changed and why.
- Escalation carries a **proposed alternative**, not only a stop. "This is not converging" is a
  status; "this is not converging, and here is the different shape I would try" is a handover.
- Changing approach is not failure and is not recorded as one. Repeating a failing approach to
  exhaust a budget is the failure.

## 3. Pivots re-run the blast radius

Changing approach invalidates work that depended on the old one, exactly as changing a claim
invalidates the sections that cite it.

On a pivot: identify what the abandoned approach produced, find what depends on it, re-verify
those dependents, and update them or mark them stale. A pivot is not complete until its
dependents are confirmed still valid.

## 4. Decisions survive the session

Every decision, pivot and adopted optimisation is appended to the decision log with an id
(`TK-NNN` here; each repository declares its own prefix). Ids are stable and referencable
months later.

- The log is append-only **as a pair**: the live file holds what binds, and an entry whose status
  becomes terminal moves once, verbatim, to its archive. A move is not a deletion. Each repository
  declares its registers in its profile.
- Superseded decisions are **marked, with the reasoning, never deleted**. The record of what was
  believed and why it changed is the useful part.
- A decision made in a session and not written down did not happen: the next session cannot see
  it, and neither can a person.

## 5. Cost is recorded, and never bought with quality

Substantial runs emit a cost record (see `config/run-record.md`), so proposals to make the next
run leaner cite measurements rather than impressions, and a change that made things worse is
visible.

The standing rule over every optimisation: **efficiency never buys itself with quality**. A
proposal that weakens a reviewer, drops a grounding or citation step, collapses a loop's exit
condition or skips a guardrail is out of scope. Not a trade-off to be weighed: out of scope.
