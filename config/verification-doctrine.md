# Verification doctrine

How a claim earns the right to be reported. The review loop governs whether output is good
enough, `execution-doctrine.md` governs whether the approach is still right while it runs, and
this governs whether an individual assertion is **true**.

It exists because a tool that produces findings can be confidently wrong, and a confident wrong
finding is worse than a missing one: it spends a reader's trust, and the next real finding pays
for it. The worked example in §6 is a case where this happened.

Normative. A skill or agent that asserts findings, claims or verdicts follows this.

## 1. Claim classes carry different burdens

The burden of proof is set by the *shape* of the claim, not by how confident the writer feels.

- **Positive existence** ("X is at `file:line`", "this call is made"). Cite the location. One
  observation suffices, because the thing is there or it is not.
- **Existential negative** ("there is no guard", "nothing sends data out", "no secret is
  committed"). Sampling never establishes this. State the **sweep**: what was searched, by what
  names or patterns, over what scope, and what it returned. A negative claim without its sweep
  written down is an assumption wearing a finding's clothes.
- **Reachability** ("A reaches B", "an attacker can trigger this"). Trace the path **end to
  end** and enumerate **every** gate on it. Stopping at the layers you thought of is the failure
  mode, because the gate you have not found is indistinguishable from the gate that is not there.
  Name the layers examined, so a reader can see where the trace stopped.
- **Third-party behaviour** ("this library applies PKCE", "that framework escapes this"). The
  source must be on disk and read. Documentation, defaults and reputation are `inferred` at best.
  Where a posture forbids resolving the dependency, the claim is `unverified` and says so.
- **Absence of a control** is an existential negative about a reachability path, so it carries
  **both** burdens. This is the hardest claim to make honestly and the easiest to make carelessly.

## 2. Correlated observations count once

Two files lacking the same guard is **one** observation, that the guard does not live at that
layer of abstraction. It is not two independent confirmations, and treating it as such
manufactures confidence out of a single look.

Independence means the observations could have disagreed. Before counting a second observation
as corroboration, say what would have made it differ from the first. If nothing would, it is the
same observation seen twice.

## 3. Every claim declares its verification status

Not a rule to remember, a field to fill. Each claim carries one of:

- `observed`: read directly, with the location cited.
- `inferred`: deduced from what was read, with the inference stated so it can be attacked.
- `unverified`: could not be established here, with what would establish it.

Use the markers in `evidence-vocabulary.md` in prose. An empty status is not a pass; a claim
whose status nobody filled in has not been verified, and reads as fact regardless.

## 4. Refutation before promotion

A claim that would be reported as a **blocker**, or that rests on a **multi-step chain**, is
handed to an independent refuter (`sc-refuter`) before it ships. The refuter is briefed to
disprove it, not to confirm it, and returns unproven rather than agreeing when it cannot decide.

**Refutation controls promotion, never erasure.** A refuted claim is downgraded and recorded with
the refuting evidence; it is never silently dropped. Adversarial verification exists to stop false
confidence, and a process that deletes anything it cannot immediately prove would trade a false
positive for a false negative, which in a security context is the worse trade.

Correlation and severity promotion are subject to this rule first, not last: a chain assembled
from separately-plausible steps is exactly the shape most likely to be wrong.

## 5. A retraction is a record, not a deletion

When a shipped claim is withdrawn, it stays visible, marked withdrawn, with the refuting evidence
and one line on why the original reasoning was persuasive. Quietly editing it away destroys the
only evidence of how the tool fails, which is the thing that improves it.

## 6. Worked example: the guard at the third layer

A third-party review of a macOS calendar client reported a blocker: a calendar invite's URL field
reaching an application-opening sink automatically, with no click, whenever automatic join was
enabled.

The reasoning was structurally seductive. The notification handler had no meeting-link guard. The
planner had no meeting-link guard. In both files the unguarded case sat directly beside sibling
cases that *were* guarded, which reads as a deliberate omission. Two layers agreeing looked like
confirmation.

It was not. The guard lived at a third layer, in the action runner's configuration, which set
`requiresMeetingLink: true`, so the path could never reach the fallback the finding depended on.
The two conditions were mutually exclusive by construction.

Three failures, one per rule above:

- The claim was an **existential negative about a reachability path** (§1) and was established by
  sampling two layers rather than tracing the path end to end and enumerating every gate.
- The two observations were **correlated, not independent** (§2). Nothing would have made the
  second differ from the first.
- No **refutation pass** ran (§4). An agent briefed to *find* the guard would have found it,
  because it was hunting rather than confirming.

The same review asserted that a dependency applied PKCE, when that dependency's source was not on
disk and the posture forbade resolving it: a §1 third-party-behaviour claim reported as
`observed` when it was `unverified`.

Both were caught by a human running a validation cycle. That is the cost this doctrine exists to
remove.

## 7. A recorded finding is re-verified before it is amended or built on

A register entry is a claim about the past that gets read as a claim about the present. So each
time a session bears on one, by routing a finding beside it, citing it, planning its closure, or
archiving with it open, the entry is re-verified against live state before anything is written,
in this order:

1. **Reproduce the observation** with the command the entry names, or the closest command that
   changes nothing (a dry run, a read, a count). The same result means still true, and is dated.
   A different result means the entry is stale or was wrong when written, and which of the two
   is the finding.
2. **Check the cited code is what it was.** Diff the paths the entry names against the commit it
   was written at. Code that moved may leave the entry describing something that no longer
   exists, and code that did not move rules that out for the next reader.
3. **Falsify each hypothesis the entry states.** An entry that proposes causes is tested against
   every one, and a cause that is excluded is recorded as excluded with the evidence, so nobody
   tests it twice.
4. **Say "not reproduced" when it is not**, and narrow the "what would resolve it" line to what
   remains. The entry stays: an observation that cannot be repeated is still an observation.
5. **Correct beside, never over** (§5). A wrong claim gets a dated correction next to it; a
   resolved entry is marked resolved with what resolved it, and kept.
6. **Date it.** A status line names when the entry was opened and when it was last verified, so
   a reader can tell a live claim from an old one without re-running anything.

The cost is bounded to the entries a session bears on, not the whole register. What it prevents is
a register that reads as current because nobody has re-read it, which is the same failure a
clean-looking repository produces one level down, and the reason a register exists at all.
