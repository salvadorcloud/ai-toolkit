# Efficiency proposals (Goal G57). Append-only.
#
# A YAML list, one mapping per proposal, each valid against
# schemas/efficiency-proposal.schema.json and held to scripts/check-proposal.sh: a proposal
# recommended for adoption must declare itself quality-neutral or quality-positive. An idea
# considered and rejected belongs here too, as verdict `not-safe` with recommendation `hold`.
#
# Written by the sc-efficiency-optimizer from the run records in run-records.yaml. Nothing here
# is applied until a human or the orchestrator signs off; the observer changes nothing itself.

- id: EFF-2026-09-09-1
  title: The version-bump gate is exercised only against a fixture, never against this repository
  target: .github/workflows/ci.yml, tests/run.sh:142-172, scripts/check-version-bump.sh
  observation: >-
    CONFIRMED from the files. tests/run.sh:142-165 defines `vb()`, which copies
    scripts/check-version-bump.sh into a throwaway `mktemp -d` repository and runs it there;
    the seven assertions at tests/run.sh:166-172 all go through `vb`. No line of tests/run.sh
    runs the script against $ROOT. .github/workflows/ci.yml has no step invoking it either:
    the `gates` job lists twenty steps (lines 32-120) and check-version-bump is not among them.
    So the tool is proven correct on synthetic inputs and is never pointed at the repository
    whose VERSION it exists to police. The run record for 2026-09-09 records the consequence
    under degraded_checks: a VERSION of 0.7.3 that the tool itself computes as 0.7.2 reached
    main in #137 unchallenged.
  estimated_cost_today: >-
    Not measured in this run's tool calls, because nothing detected it during the run. The cost
    is a later corrective pull request plus the reading needed to work out which of VERSION, the
    tag and the changelog is wrong; from the shape of this repository's other corrective PRs,
    that is roughly one extra unit of work per occurrence. Order of magnitude only.
  proposed_change: >-
    Add a step to the `gates` job in .github/workflows/ci.yml that runs
    `bash scripts/check-version-bump.sh` against the checkout. The checkout at line 28 already
    uses fetch-depth 0 and fetches tags, which is what the script needs to find the last release
    tag. Per docs/deprecation.md, let it start advisory for its first pull requests and promote
    it to blocking once its output on real history is seen to be true.
  quality:
    verdict: positive
    invariants_touched:
      - "G47: versioning and changelog are policy"
      - "G56: deterministic first, model tokens only where judgement is required"
      - "G50: verify against the repository, do not trust what a document claims about it"
    argument: >-
      This adds coverage rather than trading any away. Nothing existing becomes weaker: the
      fixture cases at tests/run.sh:166-172 stay exactly as they are, and this is a second,
      real-input exercise of the same script. It is the cheapest possible form of check under
      G56, a script rather than a reader, and it moves a class of error from "found later by a
      person" to "found at pull-request time by a gate".
  confidence: high
  what_would_confirm: >-
    Run `bash scripts/check-version-bump.sh` on main today. If it reports the disagreement the
    run record names, the gap is real and the current state must be reconciled before the step
    is made blocking, or CI goes red on an inherited condition rather than on a new change. If
    it reports OK, check whether the tag moved since #137 and re-derive.
  recommendation: trial-one-unit
  run: '2026-09-09T18:22:50Z'

- id: EFF-2026-09-09-2
  title: The docs-moved gate in CI fails closed for infrastructure reasons on most pull requests
  target: .github/workflows/ci.yml:83-87, scripts/check-doc-sync.sh:39-55
  observation: >-
    CONFIRMED from the files. ci.yml:86 runs `git fetch --no-tags --depth=1 origin
    "${{ github.base_ref }}"` and ci.yml:87 then calls
    `bash scripts/check-doc-sync.sh --range "origin/${{ github.base_ref }}...HEAD"`. A
    depth-1 fetch grafts a shallow boundary at the base tip, so unless the branch sits on that
    exact commit there is no reachable merge-base and the three-dot range cannot be resolved.
    In check-doc-sync.sh the graceful path is unreachable here: the "no common ancestor" escape
    at lines 48-51 lives inside the `if [ -z "$range" ]` branch (line 39), so an explicitly
    passed `--range` goes straight to line 55, `git diff --name-only "$range"` fails, and the
    script exits 2. The step's own comment at ci.yml:81-82 says the checkout must not be
    shallow, and the checkout at line 30 is indeed fetch-depth 0; the `--depth=1` on the later
    fetch is what re-introduces the shallowness the comment warns against. This is the CI
    failure seen on PR #138 in this run.
  estimated_cost_today: >-
    On this run, one red CI cycle on PR #138 plus the diagnosis to establish that the failure
    was infrastructure and not content: a handful of tool calls out of the run's ~65
    (transcript-inferred, not instrumented). The larger cost is silent: while the step exits 2
    it is asserting nothing about documentation, so G14's same-pull-request half is unchecked on
    every pull request that is not on the base tip.
  proposed_change: >-
    In .github/workflows/ci.yml line 86, fetch the base branch at full depth:
    `git fetch --no-tags origin "${{ github.base_ref }}"`. The `--depth=1` argument is the
    single cause of the missing merge-base, and the checkout above it already has the full
    history the step's comment asks for.
  quality:
    verdict: positive
    invariants_touched:
      - "G14: freshness is recorded by git; behaviour changes update their docs in the same PR"
      - "G12: documentation cannot drift, because drift fails the build"
      - "G27: guards fail closed and say what to do next"
    argument: >-
      The step keeps failing closed and keeps blocking; nothing about its strictness changes.
      What changes is that it can reach a verdict at all. Today an exit-2 "cannot check" is
      indistinguishable at a glance from a content finding, which is the failure mode
      ci.yml:82 explicitly says it wants to avoid. Making the range resolvable turns a gate
      that currently checks nothing into one that checks what it was written to check.
  confidence: high
  what_would_confirm: >-
    Open any pull request whose branch is one or more commits behind the base, and compare the
    step's exit code and message before and after. Expect exit 2 with a git range error before,
    and either a clean pass or a genuine documentation finding after. If the full fetch proves
    slow on a large history, `--deepen` or fetching the merge-base explicitly is the fallback,
    not reverting to depth 1.
  recommendation: adopt
  run: '2026-09-09T18:22:50Z'

- id: EFF-2026-09-09-3
  title: The pre-push repo check judges the working tree, so unrelated in-progress work blocks a green commit
  target: gitops/hooks/pre-push:143-145, tests/run.sh
  observation: >-
    gitops/hooks/pre-push:145 runs `( cd "$root" && eval "$repocheck" )`, and for this
    repository `gitops.repocheck` is `bash tests/run.sh` (.claude/profile.yaml:37). Several
    gates that suite reaches enumerate with `--cached --others --exclude-standard`, that is,
    including untracked files: check-supersession.sh:87, check-plan-structure.sh:65,
    check-doc-claims.py:9. During this run an unrelated untracked work-in-progress skill
    directory failed four gates and refused two pushes of a commit that was itself green; the
    workaround was to move the directory aside and restore it afterwards. Nothing about the
    commits being pushed was at fault, and CI, which sees only the pushed tree, would have
    passed them.
  estimated_cost_today: >-
    Two refused pushes plus a move-aside and restore, so roughly a handful of tool calls out of
    the run's ~65 (transcript-inferred). The unquantified risk is larger than the tokens: the
    workaround is to relocate real work temporarily, which is exactly the kind of manoeuvre that
    loses a file, and a guard that refuses correct pushes is a guard that earns a bypass habit.
  proposed_change: >-
    Have the pre-push hook run `gitops.repocheck` against the commit being pushed rather than
    the working tree, by creating a temporary `git worktree` at the pushed ref, running the
    check inside it, and removing it afterwards. The untracked-file enumeration in every gate
    stays exactly as it is; it simply sees the pushed tree, which is what CI sees.
  quality:
    verdict: positive
    invariants_touched:
      - "G46: every guard ships with a test proving both directions"
      - "G26: advisory signals are rare by construction"
      - "TK-013: worktree per session is the declared concurrency model"
      - "TK-027: the shared pre-push hook's steps"
    argument: >-
      No gate is made weaker and none is bypassed: the same suite runs, with the same
      enumeration, on a tree that is strictly the one being published. It removes false refusals
      in one direction and, in the other, closes a real hole, because today a dirty tree can
      also make a check pass on files the push does not contain. It brings pre-push and CI into
      agreement, which is the property that makes a local gate worth running at all.
  confidence: medium
  what_would_confirm: >-
    This is a fleet-wide hook, so the blast radius is not traced by this run. Before acting,
    confirm: (a) whether any repository's `repo_check` legitimately needs untracked or ignored
    local files, notably an instance overlay or a `.env`, which a fresh worktree will not have;
    (b) the wall-clock cost of `git worktree add` plus a full suite on every push; (c) that the
    hook still behaves when the push is a delete or the ref is not local. Item (a) is the one
    that could make this wrong rather than merely slow.
  recommendation: needs-blast-radius-check
  run: '2026-09-09T18:22:50Z'

- id: EFF-2026-09-09-4
  title: The base branch was asked for and then invalidated; two rebases followed a moving base
  target: skills/sc-open-pr/SKILL.md, config/execution-doctrine.md section 1
  observation: >-
    Two AskUserQuestion rounds, four questions in total, ran before work could start and before
    it could land: scope and mechanism for the guard, then pull-request scope and base branch.
    The base-branch answer was invalidated within minutes when #136 squash-merged, and #137 then
    merged mid-run as well. The run record for 2026-09-09 names this: `pivots: 1`, `rework: 2`,
    and the note "Both units were called done and then reopened by a base that moved... Both
    rebases were forced by that, not by review." The declared answer already existed in two
    places the run did not consult at that moment: `.claude/open-pr.yaml`'s `default_branch`
    (documented at skills/sc-open-pr/SKILL.md:143) and the `--base <default_branch>` form the
    skill prescribes at line 118.
  estimated_cost_today: >-
    Order of magnitude: one of the four questions was answered by a declaration the repository
    already holds, and its answer expired before use. The two forced rebases, one of which
    relocated a changelog entry from the 0.7.2 section to 0.7.3, are the visible rework the
    record counts as 2. Not separable from the ~65 transcript-inferred tool calls.
  proposed_change: >-
    Two halves, both cheap. Do not put a question to the operator when a manifest field answers
    it: take the base from `.claude/open-pr.yaml`'s `default_branch` and say which layer
    answered, per G37 and G41. And treat the base tip as a premise under execution doctrine
    section 1: re-read it from the remote immediately before pushing and again before landing,
    so a base that has moved is noticed at a stage boundary instead of after the unit is called
    done.
  quality:
    verdict: neutral
    invariants_touched:
      - "G41: no skill improvises; proceed where a safe default exists"
      - "G37: the resolved value names the layer that answered"
      - "G52: plans re-verify their premises mid-flight"
    argument: >-
      Nothing is checked less often; one thing is checked more often. Reading a declared field
      instead of asking for it is what G41 already requires, and re-reading the base tip is an
      addition to the premise checks, not a substitution for any of them. The operator keeps
      every decision that is genuinely theirs, namely scope and mechanism; what is dropped is a
      question whose answer is written down in the repository.
  confidence: medium
  what_would_confirm: >-
    Whether the asking was the skill's behaviour or the session's. sc-open-pr's text already
    prescribes `--base <default_branch>`, which suggests the question came from the run rather
    than from the skill, and in that case the durable fix is a line in the execution doctrine
    rather than an edit to a fleet skill. Read the transcript for where the question originated
    before changing either file. Confirmed in practice by the next multi-pull-request run
    recording zero rebases attributable to a base that moved.
  recommendation: needs-blast-radius-check
  run: '2026-09-09T18:22:50Z'

- id: EFF-2026-09-09-5
  title: A changelog entry had to be relocated between version sections when the base moved
  target: CHANGELOG.md
  observation: >-
    When #137 merged mid-run, the rebase of #138 required moving its changelog entry from the
    0.7.2 section to the 0.7.3 section. This is a real edit made for no content reason,
    observed once in this run.
  estimated_cost_today: >-
    One edit, part of a rebase that was happening anyway. Small, and observed only once, which
    is exactly why it is recorded rather than recommended.
  proposed_change: >-
    Consider writing in-flight entries under a heading that does not name a version yet, with
    the release step giving it its number. This would make an entry's position independent of
    which release lands first.
  quality:
    verdict: neutral
    invariants_touched:
      - "G47: versioning, changelog and deprecation are policy"
      - "G17: every meaningful value has exactly one source of truth"
    argument: >-
      It would move where an entry is written, not what it must say, and no check would run
      less often. But the argument is weak in the other direction too: I have not read how
      scripts/check-version-bump.sh and the release process parse the changelog's headings, and
      a floating heading could easily break a parser or create a second place where the next
      version number is implied, which G17 forbids.
  confidence: low
  what_would_confirm: >-
    Read how the release path and check-version-bump.sh consume CHANGELOG.md headings, and count
    how often this relocation has actually happened across past releases. One occurrence in one
    run is not evidence of a pattern, and if it stays at one, the right action is none.
  recommendation: hold
  run: '2026-09-09T18:22:50Z'

- id: EFF-2026-09-09-6
  title: A markdown backtick span reads as a command position, so a documentation edit was refused
  target: hooks/gitops-via-skills.sh:83-86, hooks/no-outward-send.sh:252
  observation: >-
    A Bash call that only edited a markdown file was denied because the literal string
    "gh pr create" appeared inside a python heredoc. The attribution in the run brief is WRONG
    on one point and worth correcting: hooks/identity-guard.sh contains no command matching at
    all, and the deny message for this class is at hooks/gitops-via-skills.sh:222. The cause is
    in that file's anchor, `invokes()` at lines 84-86, whose command-position set is
    "(^|[;&|]|&&|\\|\\||\\bthen\\b|\\bdo\\b|\\(|\\`|\\$\\()". Two members of that set match text
    that is not a command: a backtick, which in markdown opens an inline code span, and `^`,
    which grep applies to every line of a multi-line command including heredoc body lines. The
    second correction: hooks/no-outward-send.sh does not solve this class either. Its POS at
    line 252, "(^|[;&|(`]|&&|\\|\\|)", carries the same backtick and the same `^`.
  estimated_cost_today: >-
    One refused tool call and one rephrasing, so on the order of two or three calls out of the
    run's ~65 (transcript-inferred). Observed once.
  proposed_change: >-
    Narrow the command-position anchor in `invokes()` so a backtick immediately followed by
    `gh ` inside prose is not treated as a command position, for instance by requiring that a
    backtick opening a command substitution be unclosed on that line.
  quality:
    verdict: not-safe
    invariants_touched:
      - "G27: guards fail closed to ask, never to allow"
      - "G26: advisory signals are rare by construction"
      - "TK-051: a rule that lives only in prose holds until the first time somebody is in a hurry"
    argument: >-
      I cannot make the neutrality argument, so this is recorded as rejected rather than
      recommended. A backtick genuinely is command substitution in shell, and any rule that
      distinguishes it from markdown has to guess at intent on a string the caller composed.
      The heuristic I can think of, unclosed on the line, is defeated by a single line
      containing a real `` `gh pr create ...` `` substitution alongside other text, which is a
      permitted-through hole in a guard whose whole history (TK-051, the nineteen unnoticed
      pull requests recorded at gitops-via-skills.sh:222) is about holes exactly like it. The
      cost of the false positive is one rephrased tool call. The cost of the false negative is
      an ungated pull request. Those are not comparable, and G27 settles the direction.
  confidence: high
  what_would_confirm: >-
    Frequency. If this deny recurs across several runs rather than once, the right response is
    still not a looser anchor but a cheaper way to satisfy it, such as writing file content
    with the Write tool rather than through a shell heredoc, which sidesteps the matcher without
    touching it. That is a habit change, costs nothing, and leaves the guard exactly as strict.
  recommendation: hold
  run: '2026-09-09T18:22:50Z'
