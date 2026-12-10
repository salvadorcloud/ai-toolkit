# <what this plan is, as a sentence a stranger can judge>

**Status: Planned.** Requested <YYYY-MM-DD>. This file records the design, the
sequence and the open decisions, so "not yet" stays a decision rather than becoming forgetting.

## What was asked for

<The request in the requester's terms, before any solution. If the plan later drifts from this,
the drift is visible.>

## Goals

<What the plan is FOR, so a later reader can judge whether it was worth doing rather than only
whether it was done. One numbered goal per outcome, each naming the goal, decision or rule it
serves. Include at least one NON-goal: the obvious next step deliberately excluded, and why. A
plan with no stated non-goal has usually not decided where it stops.>

## What already exists, and must not be rebuilt

<A table. The most common failure in a plan is proposing machinery that is already present.>

## What is genuinely missing

<Numbered. Each item is a thing that does not exist, not a thing that could be better.>

## The design

<How it works. Examples in fenced blocks. Name every artefact that does not exist yet WITHOUT
backticks: a backticked path is a claim about the repository as it stands, and the docs-claims
gate is right to refuse one about a file that has not been written.>

## Open decisions

<D1, D2, ... Each marked TAKEN or OPEN. A TAKEN decision records the reasoning, not just the
choice. An OPEN one carries a recommendation, so the plan stays actionable without it.>

## Sequence

<One step per pull request. Each independently provable, each leaving the repository green.
State explicitly which orderings are load-bearing, and why.>

## Cross-dependencies

<A table: which step depends on which, and why each edge is hard rather than tidy. Include
orderings INSIDE a single step, which are the ones a numbered sequence hides.>

## Risks

<Each risk, and what makes it survivable. A risk with no mitigation is a decision to accept it,
so say that instead of listing it.>

## What this plan does not do

<The scope boundary. Check it against the body: a plan claiming "no behaviour change" while the
body adds a rule contradicts itself, and this is where that shows up.>

## Success criteria

<How to tell the plan was applied CORRECTLY, not merely applied. Each criterion falsifiable, and
a command wherever one exists. Lead with the single criterion that matters most: if only one
thing were true, which one would mean it worked?

Include NEGATIVE criteria, which are the ones usually skipped: what must NOT have happened. No
check weakened to make it pass, no second copy of the thing this was meant to unify, no step
reporting "could not run" as though it were "passed".

Include ROLLBACK: up to which step is this a single revert, and from which step is it not.>

## Acceptance

<One paragraph: the state of the world when this is done.>
