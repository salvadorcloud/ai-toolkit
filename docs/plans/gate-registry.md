# The gate registry: one declaration of the gate set, read by every consumer

**Status: planned, not built.** Requested 2026-09-01. This file records the design, the
sequence and the open decisions, so "not yet" stays a decision rather than becoming
forgetting (TK-016).

## What was asked for

A structure that lets the toolkit hold and enforce the shared guardrails across the whole
fleet, **including the toolkit itself**. Not new gates: a spine that makes the existing ones
reach every repository and stay reachable.

## Goals

What this plan is FOR, so a later reader can judge whether it was worth doing rather than only
whether it was done. Each names the fleet goal or decision it serves.

1. **The toolkit stops being a special case in its own enforcement (G8).** Its continuous
   integration runs the same vendored runner over the same registry as every other repository,
   so "it governs itself" is mechanical rather than maintained by hand.
2. **The gate set has one owner (TK-009, and the principle `check-single-source.sh` enforces).**
   One declaration, read by CI, by the coverage gate, by the tests and by the docs. Adding a
   gate becomes an edit to one file.
3. **The gate runner becomes a validated surface (G51).** Today the thing that decides which
   gates run is the one surface no gate examines, which is how a gate was dropped from CI and
   left its own justification behind as a comment.
4. **Guardrails reach every repository and stay reached (G5).** A gate added here arrives in the
   fleet as a reviewable, pinned diff, and a host cannot end up holding gates it has no
   supported way to run.
5. **Staging becomes a property of the system, not a convention (G59, TK-025).** The
   blocking-versus-advisory rule that four gates currently implement three different ways is
   declared once, so the fifth gate cannot invent a fourth way.
6. **The identity and concurrency rules the toolkit already states get enforced at the moment
   they matter (G62, TK-013).** A forge write is checked when it is made, not only when the
   preceding push was made.

**A non-goal, stated because it would be the obvious next step and is deliberately excluded:**
this plan does not make guardrails self-updating. Currency stays a reviewed pull request in
every repository, because a gate that changes itself across the fleet without review is the one
failure mode worse than a stale gate.


## The defect that proves the case

`scripts/check-boundary.sh` runs in no continuous integration, anywhere. The comment at
`.github/workflows/ci.yml:72` still explains why the boundary gate was "kept in CI so a
tracker or inventory committed later is judged from the first commit, not from whenever
someone remembers (TK-076)". The step it justified is gone. The justification sits above the
efficiency-proposal step instead.

Nothing caught it, because nothing holds a list of gates against what actually runs. This is
the same class of failure `check-coverage.sh` exists to catch one level down: an unexamined
surface and a passing surface are indistinguishable in a green build. The gate runner is
itself an unexamined surface.

## The root cause

The gate set is not declared. It is restated, in four places that already disagree:

| Source | Gates named | What it is really for |
| --- | --- | --- |
| `.github/workflows/ci.yml` | 20 | what runs on a pull request here |
| `docs/features-and-usage.md` | 26 | what a reader is told exists |
| `tests/run.sh` | 32 | what is tested in both directions |
| `check-coverage.sh` `owned=()` | a hardcoded table | which gate owns which surface |

Four copies of one fact, in the repository whose `check-single-source.sh` exists to forbid
exactly that. The copies drift because nothing holds them together, and the drift is silent
because each copy looks complete on its own.

**These three numbers were 18, 24 and 30 when this plan was first written, and have been
corrected twice since.** Two gates were added during the plan's own review, and each time every
count moved and each of the four places needed its own edit. The second time, the gate being
added was one this plan's author was writing, so the cost was paid while documenting the cost:
a gate, its tests, its CI step, its docs line, and then this table. Five edits to add one gate.
That is the argument in miniature, and the registry makes the count a query rather than a
claim.

## What already exists, and must not be rebuilt

The gap is narrower than it looks. Most of the machinery is here and correct.

| Need | Already provided by |
| --- | --- |
| Copy the gates into a host repository | `sct vendor`, into `.claude/toolkit/` |
| Record which version a host runs | `.claude/toolkit.lock`, `sct init` |
| Detect a hand-edited vendored gate | `sct vendor --check` (G49) |
| Move a host to a newer version | `sct update`, `sct update --all` |
| Propagate hooks with no host action | `core.hooksPath` via `sct adopt` |
| Declare what a repository is, once | `.claude/profile.yaml` (TK-009) |
| Detect declaration drift per repository | `sct audit`, `sct audit --all` |
| Prepare fleet-wide adoption without merging | `scripts/fleet-sweep.sh --prepare` |
| Schema-validate a declaration | `scripts/validate.py` plus `schemas/` |
| Stage a gate so a host does not delete it | the opt-in pattern in four gates today |

So this is **not** a new enforcement system. It is a **declaration** plus a **runner**, and
the removal of four copies of a list.

## What is genuinely missing

1. **A registry.** No file says what the gate set is. Adding a gate means remembering four
   places, and forgetting one is invisible.
2. **A runner.** There is no single entry point. `sct` has no `gates` command, so a host that
   vendors the gates must hand-wire each one into its own workflow.
3. **A vendored runner and a CI template.** `sct vendor` ships
   `lib scripts gitops hooks schemas config/docs/check-docs.py config/defaults.yaml
   config/style-blocking-paths.txt VERSION`. It ships neither `bin/` nor any workflow. A host
   therefore receives gates it has no supported way to run.
4. **Staging as data.** One policy, implemented four times, in **three different ways**.
   `check-instructions.sh:90`, `check-coverage.sh:86` and `check-context-budget.sh:27` each
   re-read the profile and set their own `blocking=0`, and each reads a different key.
   `check-style.sh:38` does not read the profile at all: it stages by emptying a path list
   sourced from `.claude/style-blocking-paths.txt`. The divergence is the point. Four authors
   implemented one rule four ways because nothing declared it, and a fifth gate will invent a
   fifth way or forget the rule entirely.
5. **A boundary between gates and tools.** `scripts/` mixes enforcement (`check-*`) with
   operator commands (`sc-env`, `sc-secret`, `fleet-sweep.sh`, `run-record.py`,
   `with-container-runtime.sh`). With no boundary, nothing defines what belonged in the CI
   list, which is how the list drifted.
6. **A meta-gate over the runner.** `check-coverage.sh` asks whether any gate looks at a
   surface. Nothing asks whether every declared gate is wired into a stage that runs it.

## What the registry turns on

A registry "describing every existing gate" plus a runner that runs what the registry names
has a consequence worth stating before PR 1 rather than discovering at PR 4. **Five gates run
in no continuous integration today**, here or anywhere:

| Gate | Runs today via | Status today |
| --- | --- | --- |
| `check-boundary.sh` | nothing (the defect above) | passes |
| `check-decision-ids.sh` | `tests/run.sh` only | passes |
| `check-enumeration.sh` | `tests/run.sh` only | passes |
| `check-namespacing.sh` | `tests/run.sh` only | passes |
| `check-requires.sh` | `tests/run.sh` only | passes |

Four of them run only because they happen to sit inside this repository's test suite, which
is this repository's `gitops.repo_check`. **A host that declares a different `repo_check`
vendors those four gates and never runs them.** They look installed and do nothing, which is
the coverage theatre G51 exists to refuse, one level up from where it currently looks.

All five pass today, so the expansion is safe to take in one step. That is a fact about this
moment and not a property of the design: the same move in a repository where one of them
failed would be a migration, and the registry should be populated with `stages: []` there
first, then filled in per gate. Recorded so the next adopter does not learn it by breaking
their build.


## The design

Proposed artefacts are named below **without backticks**, deliberately: a backticked path
or subcommand is a claim about this repository as it stands, and `check-doc-claims` is right
to refuse one about a file that does not exist. They appear backticked only inside the
example blocks, which are illustrations rather than claims.

### The registry

A new gates/registry.yaml, validated by a new schemas/gates.schema.json through the
same `validate.py` every other declaration goes through.

```yaml
version: 1
gates:
  - id: hardcoding
    kind: script
    scope: fleet
    command: gates/check-hardcoding.sh
    owns: ["*.sh", "*.py"]
    goal: G20
    applies: always
    stages: [push, ci]
    degrades: never

  - id: secrets
    kind: forge-action           # gitleaks. Asserted, never run by the runner: see below
    scope: fleet
    goal: G20
    applies: always
    stages: [ci]

  - id: decision-ids
    kind: script
    scope: toolkit               # TK ids are this repository's namespace, not a fleet rule
    command: gates/check-decision-ids.sh
    goal: TK-091
    applies: always
    stages: [ci]

  - id: boundary
    command: gates/check-boundary.sh
    owns: ["instance-manifest.yaml"]
    goal: G32
    applies: { requires_file: instance-manifest.yaml }
    stages: [ci]
    degrades: no-op

  - id: instructions
    command: gates/check-instructions.sh
    owns: ["skills/**", "agents/**"]
    goal: G59
    applies: { opt_in: enforce_instruction_ownership }
    stages: [ci]
    degrades: advisory
```

`applies:` carries the "blocking everywhere" versus "staged until a host opts in" distinction
as data. `always` is an invariant no repository opts out of. `opt_in:` names the profile key
that flips a staged gate to blocking. `requires_file:` is the self-guarding case: absent input
means the gate cannot run, which is reported, never silently passed (G44).

`scope:` carries a different distinction, and conflating the two was the first draft's mistake.
`applies:` says **when a gate blocks**; `scope:` says **where it ships at all**. A `toolkit`
gate is not vendored and never reaches a host: the decision-id allocator, the instance-manifest
boundary check, the instance half of the public-readiness scan. A `fleet` gate travels. Some
fleet gates invert outside this repository rather than being withheld, which the gate itself
already handles: `check-namespacing.sh` requires the `sc-` prefix inside the toolkit and forbids
it outside, and that stays the gate's own logic, not the registry's.

**`scope:` has a consequence at vendor time, not only at read time.** `sct vendor` must filter
`scope: toolkit` entries out of the registry it writes into a host, and not merely skip copying
their scripts. A host receiving the full registry would hold entries naming gates it never
received, and the runner would fail on missing files, turning a scoping rule into a broken
build in somebody else's repository. Filtering the registry and filtering the files are one
operation and must not be implemented as two.

`degrades:` says what happens when a gate cannot run, and exists so that G44 is data rather
than each author's memory. `never` means the gate has no degraded mode and a failure to run is
a failure. `no-op` means absent input is the normal case outside this repository and silence is
correct. `advisory` means it runs but cannot block, which the runner must report distinctly from
a pass: a check that could not run is not a check that passed.

`kind:` exists because not every gate is a script the runner can execute.

- `script` is the ordinary case: the runner runs it.
- `command` covers the four CI steps that are not `check-*` at all, `sct doctor`,
  `tests/run.sh`, `sct audit` and `sc-env check`. Without an entry each, replacing the bespoke
  step list would silently drop them, which is the failure this plan is about, committed by
  this plan.
- `forge-action` covers gitleaks. Content-entropy scanning is the forge action's job and is
  never re-implemented here (G20), so the runner cannot run it. What the runner does instead is
  **assert it is configured**: a repository whose workflow does not invoke the action is a
  finding. The gate is held without the runner pretending to perform it.

### The runner

```
sct gates [--stage ci|push] [--profile-aware] [--quiet]
```

Reads the registry, resolves `applies:` against `.claude/profile.yaml`, runs each gate for
the requested stage, and reports blocking findings separately from advisory ones. It is the
only thing a host ever calls. A gate added to the registry reaches every repository on
`sct update`, and no host edits a workflow again.

### Every consumer becomes a reader

- `.github/workflows/ci.yml` calls `sct gates --stage ci`, and the bespoke step list goes.
- `check-coverage.sh` reads `owns:` from the registry instead of its own table. This makes a
  registry reader out of a gate that is itself in the registry, so the runner must validate the
  registry against its schema **before** running any gate, and report a malformed registry as
  its own distinct failure. Without that, a syntax error in the registry surfaces as a coverage
  finding, which sends the reader to the wrong file.
- `docs/features-and-usage.md` gate table is **generated**, and joins `state.generated` in
  the profile beside `docs/skills/README.md`.
- `tests/run.sh` iterates the registry, so a gate with no both-directions test is a finding
  rather than an oversight.

### Layout

```
gates/          registry.yaml, and every check-*, run only through the runner
tools/          operator commands: sc-env, sc-secret, fleet-sweep, run-record
hooks/          agent-layer guards (PreToolUse)
gitops/hooks/   git-layer guards (core.hooksPath)
templates/ci/   the host workflow, one line, calling the runner
bin/sct         the runner, vendored
```

### The fleet

Three delivery channels, one registry behind all of them.

- **Hooks.** Already propagate through `core.hooksPath` and `sct adopt`. This layer is
  finished and this plan does not touch it.
- **Runner.** Called from `gitops.repo_check` at push and from the host's CI. This is the
  layer that does not exist.
- **Forge.** Rulesets and CODEOWNERS. The toolkit audits these and never owns them, because
  they are per account.

`sct audit --all` gains two assertions: which registry version each repository runs, taken
from `toolkit.lock`, and whether that repository's CI actually invokes the runner. Today a
repository that vendored the gates but never wired them is indistinguishable from a covered
one, which is coverage theatre of exactly the kind G51 was written against.

`fleet-sweep.sh` keeps its current behaviour without change: it prepares one branch per stale
repository and never merges, because "autonomy belongs in discovery and preparation, not in
the merge". It simply gets a truer staleness signal.

## Keeping the gates current across pull requests

The registry makes the gate set knowable. It does not, on its own, make it **current** in a
repository that nobody sweeps. That needs a split, and the split is forced by a rule already
in place: `check-offline.sh` forbids a gate reaching the network, so a host's continuous
integration cannot ask whether it is running the newest gates. It has no way to find out.

So currency is two obligations, not one, and only the first is a pull-request gate.

**Integrity, enforced on every pull request, in every repository.** The vendored tree must
match the version its own lockfile names. A hand-edited gate, a partial vendor, a file lost
to a bad merge: all offline-detectable, all catchable in the host's own CI with no registry
and no network. `sct vendor --check` already does exactly this comparison (G49), but against
the local toolkit checkout, which a host does not have. The host variant compares the
vendored tree against a manifest of digests written into it at vendor time. This becomes a
registry entry like any other gate, `applies: always`, `stages: [ci, push]`.

**Currency, enforced out of band, by the sweep.** Whether a pinned version is the newest is
a fleet-side question and stays with `fleet-sweep.sh`. The change this plan makes is to stop
treating its output as a report. A sweep that has not run is indistinguishable from a sweep
that found nothing, which is the same confusion `check-coverage.sh` exists to prevent one
level down. The sweep therefore records when it last completed, and a repository whose
recorded sweep is older than a declared threshold is a finding in `sct audit --all`, not a
blank column.

**Why a version floor in the vendored copy would not work.** The obvious alternative is a
`minimum_version` the host's CI checks. It is circular: the floor would ship inside the
vendored copy, so a stale copy carries a stale floor and passes itself. A floor only bites if
the host commits it outside the vendored tree, which makes it a second declaration to keep in
step with the first, and this plan exists to remove copies rather than add one. Rejected.

**What this deliberately accepts.** A repository that leaves the registry and is never swept
runs correct-but-old gates, silently, and no pull request in it will say so. That is a
genuine hole and it is not closable offline. It is bounded by making adoption visible
(`sct audit --all` reports uncovered repositories) rather than by pretending a host can
self-diagnose staleness.


## The stage the registry does not yet model: the forge write

Two stages were enough while every gate ran against files: `push` and `ci`. The pull-request
lifecycle is a third, and leaving it out hides two live gaps.

**Gap one: the highest-consequence forge writes are unpinned.** The forge CLI's active account is
global mutable state shared by every process on this machine, which the toolkit says repeatedly
and designs around: `sct_gh_as` runs a call under a token read with `auth token --user`, so a
pinned call neither reads nor corrupts the state another session shares (TK-094). It has exactly
one caller, tier inference in `sct init`. Meanwhile `gh pr create` and `gh pr merge`, the two writes that
cannot be undone by a later commit, run under whatever account happens to be active.

`identity-guard.sh` does verify the account against the profile by asking the forge, and
`gitops/hooks/pre-push` runs it, so a push is checked. But the pull request is created **after**
the push, as a separate command, and nothing re-checks. A concurrent session moving the active
account in that window produces a pull request opened by an account this repository never
declared, with every earlier check having passed honestly. The guard's own advice, pin the shell
rather than switch the account, is printed to a human and applied by nothing.

**Gap two: nothing enforces the concurrency model.** TK-013 makes worktree-per-session the
default and `sct session start|list|end` implements it, but no gate requires a session to claim
anything. `sc-open-pr` says to surface uncommitted work and confirm before stashing, which is
prose in a skill, not a check. Two sessions sharing one working directory therefore looks exactly
like one session, and the commit that results carries whatever both of them had touched.

This is not a hypothesis, and it is not rare. While this plan was being written it happened three
times in one afternoon: one session's untracked files were swept into another session's commit
alongside unrelated work, and two later increments were lost when the shared checkout was
committed and reset mid-edit. `sct session list` reported no sessions registered on every
occasion. Nothing on the machine said anything, because nothing was looking.

**What the registry needs.** A third stage, `forge`, meaning a gate that runs immediately before
a write to the forge. The interception point already exists: `hooks/gitops-via-skills.sh` reads
the command text and already refuses a pull-request creation that does not declare its skill.
Requiring the pin and the claim is the same move, one condition further on.

```yaml
  - id: forge-account-pinned
    kind: script
    scope: fleet
    goal: G62
    applies: always
    stages: [forge]
    degrades: never          # an unverifiable pin is a refusal, never a warning

  - id: session-claim
    kind: script
    scope: fleet
    goal: TK-013
    applies: { opt_in: enforce_session_claim }   # staged: worktree-per-session is a default, not yet universal
    stages: [forge, push]
    degrades: advisory
```

`forge-account-pinned` refuses a forge write that is not routed through `sct_gh_as` under the
account the profile declares. It closes the window between the push check and the write.

`session-claim` refuses to commit or open a pull request over paths the session did not itself
touch, and reports foreign dirty paths rather than staging them. It is staged rather than
absolute because a shared working directory is a declared exception in the profile
(`concurrency.model: shared`, which already requires a stated reason), and a gate that blocked it
outright would block a configuration the schema deliberately permits.

**A note on the interception point itself.** `hooks/gitops-via-skills.sh` matches on command
text, so it cannot tell a command being invoked from the same words being written into a file.
Authoring this section tripped it: the guard refused a `python3` heredoc because the prose it was
writing quoted the command name. The guard is right to be broad at the point of refusal and the
false positive is cheap, but a `forge` stage adding two conditions to the same matcher should
narrow it first, or the noise is what gets it switched off.


## Open decisions

**D1. Where the registry lives. TAKEN.** `gates/registry.yaml`, beside the gates it declares,
not in `config/`. `config/` holds what repositories read as configuration; the registry is
the toolkit's own inventory of its enforcement, and it moves when the gates move.

**D2. Whether `scripts/` is split. TAKEN, staged.** Yes, but the move is its own pull request
with no behaviour change, and it lands last. Splitting and rewiring in one change makes the
diff unreviewable and every `git blame` on a gate useless at the same moment.

**D3. Whether the runner replaces per-gate staging logic, or wraps it. OPEN.** Wrapping is
cheaper and reversible: the runner decides blocking, the gates keep their own logic for
direct invocation. Replacing is cleaner but touches four working gates. Recommendation:
wrap first, delete the in-gate logic once the runner has run in the fleet for one cycle.

**D4. What a host with no profile gets. TAKEN.** Every `applies: always` gate, blocking, and
every staged gate advisory. This is what the current staged gates already do individually,
and it is the property that stops an inherited gate being deleted on day one (TK-025, G59).

**D5. Whether CI generates a step per gate, or runs one command. OPEN.** One command is
simpler and is what a host wants. A step per gate gives a readable failure surface in the
forge UI, which is worth something on a 20-gate run. Recommendation: one command, with the
runner printing a per-gate summary, and revisit only if failures become hard to read.

**D6. Whether toolkit-only gates live in the registry at all. TAKEN.** Yes, with
`scope: toolkit`. Keeping them out would leave a second list of gates somewhere, which is the
problem. The registry describes the gate set; `scope:` describes who receives it.

**D7. How the integrity manifest is produced. OPEN.** Digests written at vendor time is the
simple answer and needs no network. The alternative is reusing the lockfile's recorded commit
and having the host compare against a copy of the file list. Recommendation: digests, because
a file list detects deletion but not edit, and the edit is the case that matters.

**D8. Decision identifiers.** Adopting this plan allocates the next free ids on the default
branch, not on the branch that writes them, per the allocator rule in TK-091. The highest id
in the log today is TK-105.

## Sequence

Ten pull requests. Each is independently provable, and each leaves the repository green.

**The ordering is load-bearing, and one edge is not obvious.** The layout split renames every
gate, which changes every `command:` in the registry and every digest in the integrity
manifest. Landing it *after* the vendoring pull request would push a pure rename into every
repository in the fleet as a mandatory re-vendor, which each must review as though its gates
had changed. So the split goes first. The cost is paid once, by the only repository that can
absorb it for free: this one.

**PR 1: the registry and its schema.** Add gates/registry.yaml describing every existing
gate, plus its schema under schemas/, plus validation in CI. It must cover all three kinds
from the first commit: the `check-*` scripts, the four `command` steps, and the gitleaks
`forge-action`. A registry that holds only the easy kind is a fourth copy of a partial list.
Nothing reads it yet. Proves the shape without changing behaviour.

**PR 2: `check-coverage.sh` reads the registry.** Delete the hardcoded `owned=()` table.
First consumer, and the one that proves the registry is sufficient rather than decorative.

**PR 3: the runner.** A new sct gates subcommand, wrapping the existing gates, honouring `applies:` and
`stages:`. Add both-directions tests. Nothing calls it in CI yet.

**PR 4: this repository's CI calls the runner.** Replace the bespoke step list with
`sct gates --stage ci`. **`check-boundary.sh` runs again here**, because the registry names
it and the runner runs what the registry names. The orphaned comment goes with the steps.

**PR 5: the wiring meta-gate.** A gate that holds the registry against reality: every
declared gate exists, is executable, and is wired into at least one stage. This is the check
that would have caught the boundary defect, and it belongs in the registry itself.

**PR 6: the layout split.** `scripts/check-*` to gates/, operator commands to tools/. Pure
moves, no behaviour change, registry paths updated in the same commit. **This must land before
anything is vendored.** The first draft of this plan had it last, which was wrong: see the
ordering note above.

**PR 7: vendor the runner, ship the template, and gate integrity.** Add `bin/` to the `gates`
profile's vendored set, add templates/ci/gates.yml, and write the digest manifest at vendor
time together with the integrity gate that reads it. Hosts stop hand-wiring, and from this
point a host's own pull request fails on a hand-edited or partial gate set. Note that the
`gates` profile strips markdown (TK-063), so the template must be YAML only. `sct vendor` must
also filter `scope: toolkit` entries out of the registry it writes, per the design above.

**PR 8: the sweep records completion.** `fleet-sweep.sh` records when it last finished, and
`sct audit --all` reports a repository whose last sweep is past the threshold. This is the
currency half. It is separate because it touches the instance layer rather than anything a
host receives.

**PR 9: the forge stage.** Add the `forge` stage to the runner, and `forge-account-pinned`
routing pull-request creation and merge through `sct_gh_as` under the declared account, enforced
in `hooks/gitops-via-skills.sh` where the command is already intercepted. Narrow that matcher in
the same PR.

**PR 10: the session claim.** Add `session-claim`, staged behind a profile key. It refuses to
stage paths the session did not touch and names foreign dirty paths instead of sweeping them.

Then, one cycle later and separately: delete the in-gate staging logic if D3 resolves that
way, and run `sct update --all` through `fleet-sweep.sh --prepare` so every repository
adopts on a reviewed branch.

## Cross-dependencies

Each pull request depends only on those above it. Three edges are hard rather than tidy.

| PR | Depends on | Why the edge is hard |
| --- | --- | --- |
| 1 registry and schema | nothing | |
| 2 coverage reads it | 1 | schema validation must be ordered first, within the PR |
| 3 the runner | 1 | reads `applies:`, `stages:` and `kind:` |
| 4 CI calls the runner | 3 | also deletes the equivalence check carried by 1 to 3 |
| 5 wiring meta-gate | 1, 4 | can only compare registry against reality once one runner owns both |
| 6 layout split | 1 to 5 | renames the paths every earlier PR wrote |
| 7 vendor and integrity | 6 | digests must be taken after the final paths exist |
| 8 sweep completion | 7 | currency is only meaningful once hosts have the runner |
| 9 forge stage | 3 | needs the runner before a third stage means anything |
| 10 session claim | 9 | shares the interception point the forge stage adds |

The 6-before-7 edge is the one the first draft got wrong. The 2-after-schema ordering is the
one most likely to be got wrong in implementation, because it is an ordering *inside* a pull
request rather than between two of them, and nothing in the sequence makes it visible.

## Risks

**A fleet-wide runner is a fleet-wide single point of failure.** One bad runner blocks every
repository at once. Mitigated by the same property that already protects hook changes:
`fleet-sweep.sh` prepares branches and never merges, so a bad version reaches the fleet as
reviewable pull requests rather than as a broken push everywhere.

**The registry becomes a fifth copy rather than the single source.** Prevented by PR 5, and
only by PR 5. If PRs 1 to 4 land and 5 does not, this plan has made the problem worse by
adding a copy. PR 5 is therefore not optional and not deferrable.

**The migration window lets the registry and the workflow drift apart.** Between PR 1 and
PR 4 the registry exists and the bespoke step list still runs, so the two can disagree with
nothing to notice, which is precisely the failure this plan is about. PRs 1 to 3 therefore
carry a temporary equivalence check: the set of gates named in the registry must equal the
set invoked by `.github/workflows/ci.yml`. It is deleted by PR 4, which removes the step list
that made it necessary.

**A generated docs table hides gate changes from review.** Generated files are reviewed as
diffs like any other, and `check-generated-state.sh` already requires each to say it is
generated in its first lines.

**The layout split invalidates `git blame` on every gate.** Real, and the reason D2 stages it
last and forbids behaviour changes in the same pull request.

## What this plan does not do

- **PRs 1 to 8 add, remove and weaken nothing.** They widen where five existing guardrails run,
  which is not the same thing and is stated rather than buried: see "What the registry turns on"
  above.
- **PRs 9 and 10 do add two guardrails**, `forge-account-pinned` and `session-claim`, because the
  forge-write gaps are real and were found during this plan's own review. They are last in the
  sequence and separable: stopping after PR 8 delivers the spine with no new rules, which is where
  someone who wants only the structural change can stop.
- It does not touch the **git** hook layer (`core.hooksPath`), which already propagates correctly.
  PR 9 does change the **agent-layer** guard `hooks/gitops-via-skills.sh`, narrowing its matcher
  and adding the pin condition at a point it already intercepts.
- It does not make the toolkit own forge rulesets or CODEOWNERS.
- It does not change `fleet-sweep.sh`'s refusal to merge.
- It does not let a host detect that its gates are old. That is unanswerable offline, and the
  attempt is rejected above rather than left as an assumed capability.

## Success criteria

How to tell the plan was applied CORRECTLY, rather than merely applied. Each is falsifiable, and
most are a command. A criterion nobody can run is an intention, which is the standard this
repository already holds its own gates to.

**The single one that matters most, because every other benefit follows from it:**

- **Adding a gate is an edit to exactly one file.** Add an entry to the registry, and it runs in
  CI, is counted by the coverage gate, is exercised by the suite, and appears in the docs. If
  adding a gate still means remembering a second place, the plan failed regardless of what else
  landed.

**Per goal, checkable:**

| # | Criterion | How it is checked |
| --- | --- | --- |
| 1 | CI names no individual gate | `.github/workflows/ci.yml` invokes the runner and nothing else |
| 2 | One inventory | no gate list exists outside the registry; the docs table is generated |
| 3 | Every declared gate is wired to a stage | the wiring meta-gate (PR 5) passes, and fails when an entry is unwired |
| 4 | The five dark gates run on every pull request | boundary, decision-ids, enumeration, namespacing and requires appear in a PR run |
| 5 | A host can run what it receives | a fresh vendor into a scratch repository runs the runner with no hand-wiring |
| 6 | `scope: toolkit` entries do not travel | the vendored registry in that scratch repository contains none of them |
| 7 | A hand-edited vendored gate is caught | edit one vendored gate in the scratch repository; the integrity gate fails |
| 8 | Staging is declared, not coded | no gate computes its own `blocking` from the profile |
| 9 | An unpinned forge write is refused | attempt one without the declared account; it is refused, not warned |
| 10 | The fleet report distinguishes stale from unswept | a repository never swept reads as a finding, not as a blank column |

**Negative criteria, which are the ones usually skipped:**

- No gate was weakened to make the migration pass. The set of blocking findings on this
  repository is the same before PR 1 and after PR 10, plus the five newly-running gates and the
  two new guardrails, and nothing else.
- No gate list survives anywhere as a second copy, including in prose. The docs table is
  generated, or it is a copy.
- The runner reports a gate that could not run distinctly from a gate that passed. If those two
  look the same in the output, criterion 3 is satisfied on paper and defeated in practice.

**Rollback.** Through PR 5 the bespoke step list still exists and reverting is a single revert.
From PR 6 the paths have moved, so rollback is a revert of the range rather than of one commit.
That is the point at which this becomes hard to undo, and it is worth knowing before starting
rather than after.

## Acceptance

The plan is complete when every success criterion above holds and the toolkit is not a special
case in its own enforcement: its continuous integration calls the same vendored runner, reading
the same registry, as every other repository in the fleet, and the three stages a gate can run at
(`push`, `ci`, `forge`) are all declared rather than assumed. At that point "the standards survive
being applied to the standards repository" (G8) is a mechanical property rather than a discipline
somebody maintains by hand.
