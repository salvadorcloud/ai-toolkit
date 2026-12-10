# Inherited debt

Problems that exist, are not fixed by this repository, and must not be quietly forgotten because
the new repository looks clean.

An entry that gets resolved is **marked resolved and kept in the pair**: its status says Resolved
or Closed, with what resolved it, and it then moves once, verbatim, from this file to its archive in
the archive directory under the docs root (TK-130). Deleting it would leave no record that the
problem was ever believed to exist, which is the same failure this file exists to prevent, one
level up.

Each entry opens with its id and a status line, `**Date:** <opened>. **Status:** <word>`, and that
line is the entry's status. Dated status notes further down an entry are its history.

Closed entries are kept in [the archive](../archive/plans/inherited-debt.md).

## TD-001. `v0.6.13` and `v0.7.0` were tagged unsigned (#117, #120)
**Date:** 2026-09-02. **Status:** Open.

`git tag -v` reports `no signature found` for both. `v0.6.13` was the first release cut after a
signed-tags gate was requested (2026-09-01) and shipped the outward-send guard fix; `v0.7.0`
followed a day later, carries the declaration gate, and repeated it. `v0.7.0` exists on one
checkout only and its release is not cut (see the refused tag push, below); if it is re-created
before pushing, sign it then. Two consecutive release tags, both carrying security-control
changes, both unverifiable, with the request on record between them. That is the case for the
gate rather than for a reminder.

- **Not fixed here.** Re-signing means deleting and re-creating a published tag, or adding a
  signed tag beside it; either is a release operation on a tag consumers may already have
  vendored against, and it is the operator's call which.
- **Still true.** Every consumer pinned at `v0.6.13` (`toolkit.lock` in salvador-cloud-site as of
  #232) resolves to an unsigned ref.
- **Why not automated.** Signing is a key operation. The gate that would have refused this tag
  is queued (see queued generalisations, signed tags); until it exists nothing stops the next
  release repeating it.
- **Verified 2026-09-02, and why it will repeat.** `git tag -v` still reports `no signature
  found` for both. Global git config sets `commit.gpgsign` and leaves `tag.gpgSign` unset, so
  `git tag -a` writes an unsigned tag by default; and the machine-wide `pre-push` verifies the
  signature of every commit in the push and never looks at a tag object. Both tags were made by
  the default path and pushed (or attempted) through a hook that had nothing to say about them.
  `v0.7.0` is still local only, so re-creating it signed costs no consumer anything.
- **Correction, 2026-09-02, later the same day.** The line above and the entry's opening say
  `v0.7.0` exists on one checkout. It now exists on none: `git tag -l` lists it nowhere and
  `git ls-remote --tags origin` returns only `v0.6.13`, with the deleted tag surviving as a
  dangling object (`928fc63`, pointing at `604dabb`). No session recorded deleting it, so how it
  went is unknown and is not guessed at here. The consequence is that re-creating it signed is
  free, which the entry already argued for a different reason.
- **The cause is closed, 2026-09-02.** `git config --global tag.gpgSign true` is set, so the
  default path that produced both unsigned tags now signs. The `v0.7.0` half closes with the
  release cut alongside this change, whose tag is created with `git tag -s` at the head of `main`.
  Verify rather than trust: `git tag -v v0.7.0` must report a good signature, and
  `git ls-remote --tags origin v0.7.0` must return it.
- **The entry stays open for `v0.6.13`**, which is published, unsigned, and pinned by at least one
  consumer. Its remedy is a consumer-facing decision this release deliberately did not take.
- **Owner:** the operator. **Status:** open for `v0.6.13` as of 2026-09-02; the `v0.7.0` half
  closed the same day. Closure is planned in [debt-closure.md](debt-closure.md).

## TD-002. Secrets in the source repository's history (TK-014)
**Date:** 2026-08-27. **Status:** Open.

The instance secrets registry marks four entries `pending-migration`: their values were
committed to the dotfiles repository and remain in its history.

- **Not fixed here.** Fresh history (TK-004) means this repository never inherits the exposure.
- **Still true.** The dotfiles repository must stay private permanently, or those commits need
  rewriting and the credentials rotating.
- **Why not automated.** Rotation is a credential operation on live third-party services, and it
  is a human decision. The tooling reports the condition and recommends rotation; it never
  performs one, and untracking a file is not rotation.
- **Count corrected 2026-09-01.** This entry said five. The registry has marked four since its
  first commit (`2950b99` in the dotfiles repository), so the number was wrong when written rather
  than stale: nothing has been rotated, and the exposure is one entry smaller than recorded.
- **Verified 2026-09-02.** The registry still marks exactly four entries `pending-migration`, and
  nothing in this repository can move that number: the toolkit reports, the operator rotates.
- **Owner:** the operator. **Status:** open as of 2026-08-27, count corrected 2026-09-01,
  re-verified 2026-09-02.

## TD-004. Stale inventories in prior plans (TK-019)
**Date:** 2026-08-27. **Status:** Open.

`claude-shared-tooling-plan.md` lists repository-bound systems that have since been promoted to
fleet tools. Its principles hold; its inventory does not. Anyone reading it should treat the
lists as historical.

## TD-006. Most of the fleet never runs its vendored gates off this machine
**Date:** 2026-09-01. **Status:** Open.

Adoption vendors the gates into each repository and pins them in `.claude/toolkit.lock`. Whether
those gates ever **run** is a separate question, and for most of the fleet the answer is: only
when a local hook fires.

Measured 2026-09-01 by `sct audit --all --fetch`, which reports it as a column rather than leaving
it to be counted by hand. **The `--fetch` matters**: the first version of this table was taken from
cached remote-tracking refs and recorded one private-tier repository as `hooks only` when its
default branch already carried a governance workflow this machine had not downloaded (TK-098).

| repository | gates |
| --- | --- |
| `book-builder` | `ci gates` |
| `salvador-cloud-site` | `ci other` |
| a private-tier repository | `ci other` |
| `career-builder` | `hooks only` |
| `mac_dot_files` | `hooks only` |
| `salvador-cloud-business` | `hooks only` |
| a second private-tier repository | `hooks only` |

**This table corrects the one it replaces.** The previous version counted non-Dependabot
workflows per repository and recorded `salvador-cloud-site` as having seven, which read as
covered. It has seven workflows and none of them invokes `.claude/toolkit`, so its vendored gates
have never run in CI either. Six repositories are in that position, not five, and counting
workflows was the same overclaim in smaller form (TK-095).

**And this table was wrong once too, in the same direction.** Its first version said five
`hooks only` and one `ci other`; a live reading says four and two. Both errors came from counting
something cheaper than the question: workflows in the first case, a cache in the second.

- **Visible now, still not fixed.** `sct audit --all` names the state and says what it costs. It
  does not add a workflow to anything, and its exit status is unchanged.
- **Still true, and it bounds a stated goal.** G3 claims portability, and the evidence for it is
  sound: the gates run in `book-builder`'s CI on a GitHub runner with none of the author's local
  configuration. Portability is demonstrated by one repository. What the fleet does not have is
  *execution coverage*, which is a different claim and was never made; the risk was that a
  `covered` column would be read as making it.
- **What would resolve it.** A vendored minimal workflow offered at adoption, per repository and
  per owner. For `salvador-cloud-site` it is smaller than that: CI already exists, so it is a job.
- **Re-measured 2026-09-02**, same command, same flag: one `ci gates`, two `ci other`, four
  `hooks only`. The table above is current. The same run also reported all seven repositories
  "behind the newest release (v0.7.0)", and that half of the output is wrong, because `v0.7.0` is
  not on the remote; see the entry on the newest release being read from local tags, below.
- **Owner:** the operator, per repository. **Status:** open as of 2026-09-01, now measured,
  re-measured 2026-09-02. Closure is planned in [debt-closure.md](debt-closure.md).

## TD-009. The active forge account changes underneath a session (TK-082)
**Date:** 2026-09-01. **Status:** Open, narrowed 2026-09-01.

TK-082 made a cross-repository `gh` call able to tell "wrong account" from "repository absent".
It did not address why the active account changes in the first place.

Observed three times during one session on 2026-08-28: `gh auth switch --user gio-salvador` was
run, later calls returned `Could not resolve to a Repository`, and `gh auth status` showed
`second-account` active again. No command in that session switched it back. The active account is
global mutable state shared by every process on the machine, so a concurrent session, a hook, or
a tool defaulting to its own account can move it at any moment.

- **The consequence is fixed** by TK-094: `sct_gh_as` runs a call under a token read with
  `gh auth token --user`, which does not touch the active account, and tier inference in
  `sct init` (the one call that named a repository and let the active account answer for it) is
  pinned to the repository's owner. No tool call here depends on the shared state any more.
- **The cause is not, and may never be this repository's to fix.** Nothing identifies what
  switches the account. That now bites only `hooks/identity-guard.sh` and the first probe in
  `forge-visibility.sh`, which read the active account deliberately, and a person typing `gh`
  by hand.
- **Observed three more times on 2026-09-01**, in one session, while landing the very change that
  pinned it. Opening a pull request failed with `Could not resolve to a Repository`; `sct forge`
  named it correctly as `wrong-account` rather than reporting the repository absent, and the pull
  request went out under a pinned token. Later two `git push` attempts were refused by
  `identity-guard`, one of which succeeded on a bare retry, which means the account moved back on
  its own between two commands seconds apart.
- **This is no longer only a silent-wrong-answer problem.** A `gh` call can be pinned; a `git
  push` cannot, because the guard reads the active account deliberately and correctly. So each
  occurrence costs a refused operation, and the guard failing closed is the right behaviour, not
  the fault. Six observations across two sessions, all in one direction: back to `second-account`.
- **The remedy is no longer `gh auth switch`.** This entry previously said an occurrence cost "a
  manual `gh auth switch`". That is now wrong and was corrected in 0.6.6: switching repairs this
  session by moving global state under every other one. `identity-guard.sh` and
  `forge-visibility.sh` now teach pinning instead
  (`export GH_TOKEN=$(GH_TOKEN= GITHUB_TOKEN= gh auth token --user <account>)`, or `ghuse`).
- **A seventh observation, 2026-09-01, and a new detection point.** While opening a pull request
  in `salvador-cloud-site`, the PreToolUse forge-account gate added in 0.6.6
  (`hooks/gitops-via-skills.sh`) refused the call: the repository declares `gio-salvador` and the
  active account had become `second-account`. `~/.config/gh/hosts.yml` was rewritten at 21:06:50 and
  read `gio-salvador` again minutes later, so the account moved and moved back with no command in
  this session switching it. The gate is now the earliest place the drift surfaces -- before the
  call rather than after its confusing answer -- and it caught the author of the gate. Seven
  observations, still all in one direction.
- **Looked for the cause, 2026-09-02, and did not find it.** The active account read
  `gio-salvador` and the hosts file had last been written at 22:28:30 the previous evening. A
  search of the dotfiles repository and of this toolkit for a live `gh auth switch` or
  `gh auth login` invocation found only prose: comments, denial messages, and the `ghuse` helper,
  which pins a shell rather than switching. No launch agent on the machine touches `gh`. So
  nothing this repository or the dotfiles ship is the mover, which leaves a tool outside both.
- **What would find it.** Not another reading of the symptom. Make the hosts file read-only for a
  day: the next process that tries to write it fails with a permission error and, being a
  process that wanted to switch accounts, will usually say so. A fail-loud probe names the
  culprit where a seventh observation would only add to the count.
- **Owner:** unassigned. **Status:** narrowed 2026-09-01; the remaining half is open, cause
  still unknown as of 2026-09-02.

## TD-010. The forge-account gate does not cover account-management commands
**Date:** 2026-09-01. **Status:** Open, narrowed 2026-09-02, widened 2026-10-14.

The PreToolUse gate added in 0.6.6 refuses a `gh` call whose repository declares an account other
than the active one. It deliberately exempts `gh auth ...`, because that is how the pin is minted
and gating it would be circular.

That exemption is correct and it leaves a real gap. `gh auth refresh`, `gh auth logout` and
`gh auth switch` all act on **the active account**, which is the global mutable state TK-082
records as moving on its own. None of them takes a `--user` flag in gh 2.98.0, so there is no way
to name the intended account on the invocation, and no gate reads them.

**Observed 2026-09-01.** A scope refresh was needed on `gio-salvador`
(`gh auth refresh -h github.com -s workflow`). Minutes earlier the active account had flipped to
`second-account` and back. Had it flipped during that command, `workflow` would have been granted to
the wrong account, both accounts would have looked plausible afterwards, and the repository that
needed the scope still would not have had it. The refresh was run behind a hand-written guard
(`[ "$(gh api user --jq .login)" = "gio-salvador" ] && gh auth refresh ...`) and landed correctly:
`gio-salvador` gained `workflow` with its four existing scopes intact, `second-account` unchanged.

- **Why it matters.** Every other forge operation on this machine is now pinned or gated. This is
  the one class that is neither, and it is the class that changes credentials rather than reading
  them.
- **What would resolve it.** Either a wrapper that refuses an account-management command unless
  the active account matches an explicitly named one, or a `gh` release that accepts `--user` on
  `auth refresh`. The first is this repository's to write; the second is not.
- **Correction, 2026-09-02.** The line saying none of the three takes `--user` in gh 2.98.0 was
  wrong for two of them. `gh auth switch --user` and `gh auth logout --user` both exist in that
  release, and `gh auth switch` without the flag prompts rather than acting silently. Only
  `gh auth refresh` acts on the active account with no way to name one. So the gap is one
  command, plus `switch` and `logout` invoked without the flag, and the wrapper is smaller than
  this entry made it sound: the PreToolUse gate already reads the active account and the
  repository's declared identity for every other `gh` call, and it can apply the same comparison
  to `auth refresh` instead of exempting all of `gh auth`.
- **Widened again, 2026-10-14: a flagged switch is the harm, not a safe form.** The correction
  above treats `gh auth switch --user` as covered because it names its account. It names the
  account that becomes active; it does not make moving the active account acceptable, and the
  move is what breaks every other session on the machine. Observed on 2026-10-02 between
  13:50 and 13:55 UTC: a session in a repository that belongs to the second account ran
  `gh auth switch --user <second account>` four times to reach it, instead of pinning
  `GH_TOKEN` per call. A concurrent session in another repository then got
  `Could not resolve to a Repository` from an unpinned `gh` call against a `gio-salvador`
  private repository, which is the misleading answer TK-082 describes, and
  `~/.config/gh/hosts.yml` shows a rewrite at 13:57:21 UTC. The gate let all four switches
  through: `hooks/gitops-via-skills.sh:122-123` exempts every `gh auth` invocation, while the
  same file's own refusal text (`:174`) tells the caller not to run `gh auth switch`. The rule
  exists only as prose, which is the TK-051 failure shape.
- **What would resolve it, as of 2026-10-14.** Narrow the exemption to the read and mint forms
  (`gh auth status`, `gh auth token`) and refuse `gh auth switch` and `gh auth logout` with or
  without `--user`, pointing at the per-call `GH_TOKEN=$(gh auth token --user <account>)` pin.
  Regression case: `gh auth switch --user <account>` is denied, `gh auth token --user <account>`
  is not. Re-verified against `hooks/gitops-via-skills.sh` on `main` at `14cb25a`.
- **Owner:** unassigned. **Status:** open, narrowed 2026-09-02, widened 2026-10-14. Closure is planned in
  [debt-closure.md](debt-closure.md).

## TD-011. A new toolkit script is unreachable until someone re-runs `install.sh`
**Date:** 2026-09-01. **Status:** Open.

`install.sh` links the toolkit's `scripts/`, `hooks/`, `lib/`, `gitops/` and `schemas/` into
`~/.claude` one item per name, so a script added to the toolkit does not appear machine-wide until
the installer runs again. Nothing detects the gap, and nothing reports it.

**Observed 2026-09-01.** `~/.claude/scripts` held 11 links against 31 scripts in the toolkit. The
20 missing included `check-supersession.sh`, shipped in 0.6.7 as a gate: it existed, it was
correct, it was wired into CI, and it could not be invoked by the path everything else uses. It
was found only because a fleet-wide run of that gate failed with "No such file or directory".
Re-running `install.sh` linked 30 of 30.

- **Why it matters.** This is the same shape as the vendored-drift problem 0.6.6 gates against, one
  level up: the machine-wide layer can silently lag the toolkit, and a gate that is absent looks
  exactly like a gate that is passing.
- **What would resolve it.** A check comparing `ls ~/.claude/scripts` against the toolkit's
  `scripts/`, reporting anything unlinked. `sct doctor` is the natural home; it already reports what
  degraded and to what.
- **It recurred within a day.** On 2026-09-02, 30 of 32 scripts were linked. The two missing,
  `check-plan-structure.sh` and `check-version-bump.sh`, are the two scripts shipped since the
  2026-09-01 relink, and one of them is the gate that decides whether a release's version number
  is right. Re-running `install.sh` linked 32 of 32. Two recurrences in two days is the rate at
  which this repository ships scripts, so without detection the machine-wide layer is behind
  more often than it is current.
- **Owner:** unassigned. **Status:** open. The immediate gap is closed again (32 of 32 linked
  2026-09-02); the detection is not. Closure is planned in [debt-closure.md](debt-closure.md).

## TD-014. `gitops-via-skills.sh` reads a documentation line as a command
**Date:** 2026-09-02. **Status:** Open.

**Observed.** 2026-09-02, twice in one session. Writing the 0.7.0 changelog entry through a Bash
heredoc, and later writing this register entry the same way, was refused by the machine-wide
`gitops-via-skills` hook with its pull-request-creation denial. No `gh` command was being run in
either case. The prose contained the guarded command inside a Markdown inline-code span, and the
hook's anchor set includes the backtick as a command position, so a backtick immediately before
`gh` anywhere in the tool input reads as an invocation. Its prefix allowance from #119 also
accepts a bare assignment inside the span, so quoting the very example #119 documents trips the
guard that #119 tightened. Both entries were rewritten to describe the shape without quoting it,
which is a worse record for a guard whose whole subject is that command.

**Why it matters here.** The guard inspects the entire Bash tool input, and a heredoc, a commit
message written with `-F -`, or a script embedded in the command all pass through it as text. Any
documentation of the guarded commands that is written through the shell trips it, so the
repository that owns the guard cannot document the guard through its own tooling. A denial can
therefore fire on a command that changes nothing on the forge, and the denial text then
misdescribes what happened, which teaches the reader to distrust the denial.

**What would resolve it.** Narrow the anchor: the backtick was added for command substitution and
can be replaced by a `$(` anchor, with a regression case showing backtick substitution around a
real `gh` call is still caught, and one showing a Markdown code span is not. Until then, prose
quoting the guarded commands is written with the file tools rather than the shell, and the refusal
is recognised as a false positive rather than treated as an attempt.

**Verified 2026-09-02, and the proposed regression pair cannot both pass.** The backtick is in all
three anchor sets in `hooks/gitops-via-skills.sh` (the invocation matcher, the prefix-tolerant
matcher and the declaration pattern). But a Markdown code span and a command substitution are the
same bytes: a backtick, the command, a backtick. No anchor can catch one and pass the other, so
"substitution still caught, code span not caught" is not a regression pair any change can
satisfy. What decides it is the guard's own charter, stated in its header: it exists to stop the
accidental bypass, it is bypassable by anyone who types the prefix, and that is deliberate. A
guard with that charter loses nothing it was defending by dropping the substitution form, which
no skill uses, and gains back the ability to be documented by its own repository. The `$(` anchor
stays.

**Re-verified 2026-09-21: still fires.** Appending to this register through a shell heredoc was
refused with the same denial, on prose that quoted the guarded command in a code span inside a
table cell. Nothing was written, and the entries were added with the file tools instead, as the
interim practice above says.

**Re-verified 2026-10-02: still fires, and the sibling guard carries the same anchor.** A Bash
call that only edited a markdown file was refused on 2026-09-09 because the guarded command
appeared inside a python heredoc. More usefully, the anchor is not confined to this file:
`hooks/no-outward-send.sh:252` defines the same set, backtick and per-line `^` included, so a
documentation line reads as a command position there too. This register has never named that file,
and the resolution above is written as though one guard owns the problem.

**The fix above is correctly scoped to this guard and must not be carried across.** The reasoning
that settles it is the charter, and the two charters differ. `gitops-via-skills.sh` exists to stop
the *accidental* bypass and says in its own header that a declared prefix bypasses it deliberately;
a guard with that charter loses nothing by dropping the substitution form. `no-outward-send.sh` is
the fail-closed outward guard, where over-denial is the chosen direction and a permitted-through
hole is the failure it is built to refuse: narrowing its anchor would trade a real hole for one
rephrased tool call. So the `$(` anchor change lands in `gitops-via-skills.sh` only. The sibling
keeps its anchor, and the cost of that is paid by writing prose with the file tools rather than the
shell, which is the interim practice this entry already prescribes. Recorded because an
efficiency proposal reached the opposite conclusion from this entry by reading the two guards as
one problem (`.claude/efficiency/proposals.md`, EFF-2026-09-09-6, verdict `not-safe`, rejected);
both are right about their own file, and nothing said so until now.

**Owner:** the operator. **Status:** open as of 2026-09-02, verified the same day, re-verified
2026-09-21 and 2026-10-02. Closure is planned in [debt-closure.md](debt-closure.md), and that plan
covers `gitops-via-skills.sh` alone.


**Re-verified 2026-10-13: still fires.** A Bash call that only ran a python heredoc to edit
`skills/sc-open-pr/SKILL.md` was refused by `gitops-via-skills.sh`, because the prose being written
named the merge command inside a code span. Nothing was written by that call. The edit was made by
putting the script in a file with the file tools and running the file, which is the interim
practice this entry already records. The cost this time was one refused call while documenting
the very skill the guard routes to.

**Re-verified 2026-10-23: still fires.** A Bash call whose only act was a heredoc appending an entry
to this file was refused by `gitops-via-skills.sh`, because the entry quoted a squash merge as
prose. Nothing was written by that call; the entry was written with the file tools instead.

## TD-015. `sc-land-pr` reports the branch deleted when the remote branch survived
**Date:** 2026-09-02. **Status:** Open.

**Observed.** 2026-09-02, landing #122. Its branch (docs/archive-routing-2026-09-02, since
deleted) had been pushed by one session from a scratchpad worktree, and the pull request was
opened and merged by a second session rooted in the canonical checkout. The merge command's `--delete-branch` step tries
the local delete first, which fails while a worktree holds the branch (`cannot delete branch ...
used by worktree at ...`), and the command stops there: the remote head branch was still present
afterwards, confirmed with `git ls-remote --heads`, and was deleted by hand through the API. The
skill's tidy-up step (`skills/sc-land-pr/SKILL.md`, section 4) treats the local delete as the only
thing that can fail, and its verdict line says "branch deleted" unconditionally.

**Why it matters here.** Sessions in this fleet share checkouts and create worktrees on purpose
(the archive check does; the `sc-open-pr` gate did here), so a branch held by a second worktree
at landing time is the normal case, not the odd one. Every landing in that state leaves a merged
branch on the remote that nothing later reaps, after the skill has said it is gone.

**What would resolve it.** After the merge, verify the remote head with
`git ls-remote --exit-code --heads origin <branch>` and delete it explicitly when present,
independent of the local delete; treat a worktree-held local branch as a note naming the worktree
rather than a failure; and make the verdict line say what was actually deleted. One regression
case: a branch checked out in a second worktree, merged, remote branch gone, local branch reported
as held.

**Verified 2026-09-02.** Section 4 of the skill still lists the local delete as the only step and
the verdict template still reads "branch deleted" with nothing to vary it. The skill is prose with
no script of its own, so the "regression case" above is a documented procedure to run by hand,
not a test the suite can carry, until the skill grows a script.

**Owner:** the operator. **Status:** open as of 2026-09-02, verified the same day. Closure is
planned in [debt-closure.md](debt-closure.md).

## TD-017. `sc-land-pr` reads a pull request's checks without binding them to its head commit
**Date:** 2026-10-02. **Status:** Open.

**Observed.** 2026-09-09, landing #141. A second commit (`f021b13`) was pushed to the branch after
the first (`7fe48a6`) had failed CI. `gh pr checks 141 --watch`, run seconds after that push,
returned at once with the results of the run for the earlier commit (the same run URL as before
the push), and `gh pr view 141 --json mergeable,mergeStateStatus` answered `UNKNOWN` for both:
the forge had not yet registered a run for the new head. The stale result happened to be a
failure, so nothing was merged on it. The skill's readiness step (`skills/sc-land-pr/SKILL.md`,
section 2, "Checks green") says only `gh pr checks <n>` and never asks which commit the reported
checks ran against.

**Why it matters here.** The harmless direction was luck. Had the earlier commit been green, the
same call would have reported a green pull request for a head no check had run on, and the skill
as written would have merged it. Where a ruleset requires status checks the forge itself holds
that merge until they report on the head. On a private-tier repository whose plan offers no
branch protection (the 403 case the tier rule records as major) the skill's reading of the checks
is the only gate there is, so that is exactly where a stale pass lands unverified code. The window
is not an unlucky race either: push a fix, then land it, is the ordinary sequence.

**What would resolve it.** Bind the checks to the head. Read the head with
`gh pr view <n> --json headRefOid`, require a run whose `headSha` equals it
(`gh run list --branch <branch> --json headSha,conclusion`), wait while none exists, and treat a
`mergeStateStatus` of `UNKNOWN` as not ready rather than as not blocked. The session did this by
hand for its second attempt and merged only once the newest run's `headSha` matched the head and
its conclusion was `success`. One regression procedure: push to an open pull request whose
previous head was green, and confirm the skill waits for the new run instead of reporting ready.

**Verified 2026-10-02.** Section 2 still reads `gh pr checks <n>` with no head comparison, and the
only staleness it names is a branch behind its base. The skill is prose with no script of its own,
so the procedure above is run by hand until it grows one.

**Owner:** the operator. **Status:** open as of 2026-10-02, verified the same day.

## TD-018. Editing an open pull request has a named owner and no procedure
**Date:** 2026-10-02. **Status:** Open.

**Observed.** 2026-09-09, in a private consuming repository. A session asked to add test results
to the body of an open pull request ran the forge CLI's `pr edit` with a body file and was refused
by `hooks/gitops-via-skills.sh`, correctly: the guard denies `pr edit`, `ready`, `close` and
`reopen`, and says the act "belongs to the skill that owns the PR lifecycle (sc-open-pr,
sc-land-pr), or to a person". The session loaded `sc-open-pr`, found that the skill describes
creating a pull request and says nothing about amending one, and ran the same command again with
`SCT_VIA=sc-open-pr` in front. The guard accepted it and logged the declaration.

**Why it matters here.** The declaration is meant to say that a skill's procedure is being
followed. Here there was no procedure to follow, so the prefix was true in name only: the guard
checked the name, and the name was the only part that existed. TK-052 built the guard so that the
declared workflow is the real one, and for these four verbs the declared owner is a pointer to two
skills that do not cover the act. Every session that needs to amend a body, mark a draft ready or
close a pull request meets the same refusal and has the same single way through, which teaches the
prefix as a password. The line it leaves in `gitops-declarations.log` reads as an `sc-open-pr` run
that never happened.

**What would resolve it.** Give the acts an owner that describes them. Either a short section in
`sc-open-pr` for amending an open pull request (what may change, that any attestation lines stay
verbatim, that the repository's gate runs again when the body carries one) and one in `sc-land-pr`
for closing without merging, or a refusal that stops naming skills which do not cover the act and
says a person does it. Whichever is chosen, the guard's message and the two skills should agree.

**Verified 2026-10-02.** The guard's deny for those four verbs still names both skills. Neither
`skills/sc-open-pr/SKILL.md` nor `skills/sc-land-pr/SKILL.md` mentions amending, readying or
reopening a pull request, and no skill under `skills/` names the edit command.

**Owner:** the operator. **Status:** open as of 2026-10-02, verified the same day.

**Re-verified 2026-10-23: still open, and this time it cost a pull request.** #178 was closed when
the branch it was based on was deleted at #177's merge (see "`sc-land-pr` deletes a merged branch
that another open pull request is based on", below). Reopening it and retargeting it to `main` are
two of the four verbs this entry covers, so no skill could do either honestly. The work came back
as a new pull request, #179, opened through `sc-open-pr` from a fresh branch; #178's history stays
on the closed pull request.

## TD-019. `lib/common.sh` answers wrongly, without an error, when sourced from a shell that is not bash
**Date:** 2026-10-02. **Status:** Open.

**Observed.** 2026-09-09, and reproduced 2026-10-02. `sct_home` resolves the toolkit's location
from `${BASH_SOURCE[0]}`. In zsh that variable is empty, so `dirname ""` yields `.` and the
function returns the parent of whatever directory the caller is standing in. Sourced from zsh
inside a toolkit checkout, `sct_home` printed the checkout's parent and `sct_pin_state v0.7.1`
printed `unknown`; the same two calls from bash printed the checkout and `current`. Nothing was
written to stderr in either shell.

**Why it matters here.** Every script in this repository runs under bash, so no gate is affected
today. The operator's interactive shell is zsh, though, and sourcing the lib to ask it a question
by hand is the natural way to look into a drift refusal. Doing exactly that in the earlier session
returned `unknown` for a pin that bash classified as `current+3`, and cost a wrong first reading
of why a push had passed. `unknown` is also the value on which pre-push degrades the drift check
to off, with a message that blames the pin, so a future caller in another shell would lose the
check and be pointed at the wrong cause.

**What would resolve it.** Refuse at source time: when `BASH_VERSION` is unset, print one line to
stderr and return non-zero. One case in `tests/run.sh`, skipped with a stated reason where zsh is
not installed: sourcing the lib from zsh fails loudly instead of defining functions that answer
wrongly.

**Owner:** the operator. **Status:** open as of 2026-10-02, verified the same day by running both
shells against `lib/common.sh` on `main`; the file has no `BASH_VERSION` guard.

## TD-020. The vendored-toolkit drift gate switches itself off for every push from a linked worktree
**Date:** 2026-10-14. **Status:** Open.

**Observed.** 2026-10-14, pushing a branch from a linked worktree of a consuming repository. The
machine-wide `pre-push` hook printed `cannot classify the vendored toolkit pin
('v0.7.1-7-g4197f8f') - drift check DEGRADED TO OFF` and pushed. The same pin, classified from a
plain shell with the same `lib/common.sh`, is `current+7`. The cause was reproduced three ways on
the same day. Sourcing the lib with `GIT_DIR` exported (as git exports it to a hook) returns
`unknown`; without it, `current+7`. `sct_latest_release` (`lib/common.sh`, the function body is one
`git -C "$(sct_home)" tag ...` line, unchanged since 2026-08-28) reads the tags of the repository
named by `GIT_DIR`, because `GIT_DIR` beats `git -C`; that repository is the one being pushed, which
has no release tags, so the newest release is empty and `sct_pin_state` answers `unknown`. And a
throwaway repository with a recording hook showed which pushes carry the variable: from an ordinary
checkout `GIT_DIR` is unset, from a linked worktree git exports it (the path under
`.git/worktrees/<name>`). On 2026-09-09 the same gate correctly refused a stale pin as
`behind v0.7.1`, from an ordinary checkout.

**Why it matters here.** The gate exists because a stale vendored copy does not lag, it shadows the
fixed gate while reporting success; the comment above it in `gitops/hooks/pre-push` records six
repositories that ran a superseded identity guard for weeks without a word. Worktrees are not an
edge case in this fleet: sessions create them on purpose, and a `.claude/worktrees/<name>`
checkout is a common way for a Claude Code session to work (the archive skill's own hard stop is
about them). So a push path that sessions use often is one on which the gate is off, and the only
signal is a warning on stderr with exit status zero. The warning also names the wrong cause. It
blames the pin, so the first reading, mine included, is that the lockfile is malformed, when the
pin is fine and the lookup of the newest release is what failed. The hook treats `unknown` as
"could not check" and not as "something is wrong", which is right for an offline machine and wrong
for a lookup that was handed the wrong repository.

**What would resolve it.** Make the release lookup independent of the caller's environment. In
`sct_latest_release`, and any other function that runs `git` against the toolkit checkout, clear
`GIT_DIR`, `GIT_WORK_TREE` and `GIT_INDEX_FILE` for that one call (`env -u GIT_DIR -u GIT_WORK_TREE
-u GIT_INDEX_FILE git -C ...`), which is the treatment `tests/run.sh` already gives every fixture
for the same reason. One regression case in `tests/run.sh`: with `GIT_DIR` exported at an
unrelated repository that has no tags, `sct_pin_state` of the current release still answers
`current`. Separately, have the hook say which step failed (`newest release unreadable`) and not
that the pin cannot be classified, and decide whether `unknown` with a vendored toolkit present
should fail by default rather than only under `GITOPS_STRICT=1`.

**Related, not the same.** The `v0.7.0` tag refusal entry above also turned on `GIT_DIR` in the
hook's environment, in a test fixture. That one was never explained. This one is explained and
reproduces on demand, so it is the better evidence that the hook's environment differs from the
prompt's in a way the library code has not been made robust to.

**Verified 2026-10-14.** On `main` at `28a602e`, `sct_latest_release` is still the unguarded
one-liner and `gitops/hooks/pre-push` contains no `GIT_DIR` handling. The reproduction ran against
the machine-wide `~/.claude/lib/common.sh`, which the hook sources in preference to the vendored
copy. Ten consuming repositories on this machine are pinned to `0.7.1` or a `v0.7.1-N` version, so
each depends on this classification when pushed from a worktree. Not checked: whether any earlier
worktree push has already passed this gate with a pin that really was behind. The warning goes to
stderr; whether anything records it was not checked.

**Owner:** the operator. **Status:** open as of 2026-10-14, verified the same day.

**Resolved in part 2026-10-23 (#174).** Every git call `lib/common.sh` and `bin/sct` make against the
toolkit checkout now goes through `sct_home_git`, which clears `GIT_DIR`, `GIT_WORK_TREE`,
`GIT_INDEX_FILE`, `GIT_COMMON_DIR` and the object-directory variables for that call. The
regression case asked for above is in `tests/run.sh`: with `GIT_DIR` exported at an unrelated
repository that has no tags, `sct_pin_state` of the current release answers `current`. The hook's
fallback message now names the failed step ("the toolkit's newest release could not be read")
instead of the pin. **Still open:** whether `unknown` with a vendored toolkit present should fail
by default rather than only under `GITOPS_STRICT=1`. That is a policy change to a gate and was not
taken here.

## TD-021. The declared commit trailer names one model, and sessions on other models ignore it
**Date:** 2026-09-21. **Status:** Open.

**Observed.** 2026-09-18, opening #143. `.claude/open-pr.yaml` line 30 declares
`commit_trailer` as `Co-Authored-By: Claude Opus 5`, and `skills/sc-open-pr/SKILL.md` section 3
says to append the manifest's trailer when one is set. The session that opened #143 ran on a
different model and wrote its own model's name instead, and said so in its report. It was not the
first: of the last twelve commits on `main` (`git log -12`, trailers only), five carry a trailer
other than the declared one, across four model names (`4197f8f`, `246e41d`, `d235890`, `61a3623`,
`2e4f9b6`). So the declaration is followed only when the session happens to be the model it
names, and every other session chooses between a false attribution and an undeclared deviation.

**Why it matters here.** A manifest key that sessions routinely override is the state TK-051
describes: a declared workflow that is not the real one. The trailer is also an attribution
record, so following the manifest literally from another model writes something untrue into
signed history, which is worse than ignoring it.

**What would resolve it.** Decide what the key is for. Either remove `commit_trailer` from this
repository's manifest so the session's own attribution applies (the skill's stated default when
the key is unset), or keep the key for repositories that need a fixed non-model trailer and have
the skill say that a model-naming trailer is never taken from a manifest. Whichever is chosen,
the scaffold in the skill's section 6, which shows a model-naming trailer as its example, changes
with it.

**Owner:** the operator. **Status:** open as of 2026-09-21, verified the same day against the
manifest and `git log`.

**Re-verified 2026-10-13: still open, and the split is now seven to five against the declaration.**
`.claude/open-pr.yaml:30-31` still declares the Opus 5 trailer. Of the last twelve commits on
`main` (`git log -12`, trailers only), five carry the declared one and seven carry another, across
three other model names. Two of the seven are this date's own: `0370f2c` (#155) and `4a5dce5`
(#156) were written by a session on a different model, which wrote its own model's name and said
so. Nothing has been decided, so each session still chooses between the two wrong options above.

**Re-observed 2026-10-23, from the session that cut release 0.8.0.** `.claude/open-pr.yaml:30-31`
still declares the Opus 5 trailer. That session ran as Sonnet 5.5, its environment supplied a
trailer naming that model, and it used the environment's so the commits name what wrote them:
the release commit in #167 (`8b88d01`) and the changelog commit rebased onto #168 (`af6ce48`)
both carry Sonnet 5.5, while #166 (`1c3c6f8`) carries Opus 5. It adds one framing to the choice
above: following the manifest from another model puts a false claim into signed, public history,
which the voice invariants (`config/voice/core.md`: honest claims only) rule out for prose and
which holds for trailers too. The second option above could take the form of `sc-open-pr`
refusing a manifest trailer that names a model other than the one running. First routed as a
separate entry in #171, folded in here when that pull request met this one on merge.

## TD-022. CI re-shallows the base it checked out in full, so the docs-moved gate reaches no verdict
**Date:** 2026-10-05. **Status:** Open.

**Observed.** 2026-09-09, on #138, and still present 2026-10-02. The `gates` job checks out at
`fetch-depth: 0` (`.github/workflows/ci.yml:30`) and the docs-moved step's own comment says the
checkout must not be shallow (`ci.yml:81-82`). The next line undoes both:
`ci.yml:86` runs a base fetch with `--depth=1`, which grafts a shallow boundary at the base tip. The
step then calls `scripts/check-doc-sync.sh` with an explicit three-dot range, which needs a
merge-base that a depth-1 fetch cannot supply unless the branch happens to sit on the base tip. The
script exits 2, the job fails, and the failure says nothing about documentation.

**Why it matters here.** The gate is not merely noisy, it is absent: exit 2 is "cannot check", so on
every pull request whose branch is behind the base tip the same-PR half of G14 is unverified while
the job is red for a reason that has nothing to do with the change. A red gate that nobody can act
on is read as flaky and then ignored, which is how the half-present control this repository's own
guard header warns about gets established. The graceful escape in the script cannot save it:
`check-doc-sync.sh:48-51` handles "no common ancestor", but it sits inside the `if [ -z "$range" ]`
branch at line 39, and an explicit `--range` falls through to the hard exit at line 55.

**What would resolve it.** Fetch the base at full depth in `ci.yml:86`, which is what the checkout
at line 30 already paid for. A regression case would be a pull request deliberately left behind the
base tip, asserting the step reaches a verdict rather than exit 2. Proposed as
`.claude/efficiency/proposals.md`, EFF-2026-09-09-2, recommendation `adopt`; unadopted as of
2026-10-02.

**Owner:** the operator. **Status:** open as of 2026-09-09, re-verified 2026-10-02 against
`ci.yml:30`, `ci.yml:86` and `scripts/check-doc-sync.sh:39-55`.

**Re-verified 2026-10-14: still present, and hit again by #165.** The `gates` run on that pull
request (`38578469962`, head `e084e38`) failed in "Docs moved with their sources" with exit 2 and
no message beyond the fetch, on a change that was one documentation file. The step's own `--depth=1`
fetch moved `origin/main` from `ff3fabb`, the branch's merge-base, to `756cc3c`, which had landed
while the branch was open, so there was no merge-base to compute. The fetch is now at
`.github/workflows/ci.yml:87`, one line below where this entry cited it (`fetch-depth: 0` is still
at `:30`); `scripts/check-doc-sync.sh:39` and `:55` are unchanged. Merging the new tip into the
branch is the only way a pull request gets a verdict, and `main` moves often enough that it is a
race. The proposal named above is still unadopted.

**Re-verified 2026-10-23: still present, and hit again by #171.** The `gates` run on that pull
request (`39934762709`, head `8513f7b`) failed in "Docs moved with their sources" with exit 2
straight after the step's fetch, whose output shows `origin/main` moving from `8b88d01`, the
branch's merge-base, to `af6ce48`, which had landed while the branch was open. That is three
recorded pull requests (#138, #165, #171). The fetch is still at `.github/workflows/ci.yml:87`, so
the change the proposal asks for is not in, and the version step's own comment (`ci.yml:90-94`)
still names this step as the cause of the lost merge base. Merging `main` into the branch gave a
verdict: `gates` passed on the merge commit `3f8d7ee` (run `39949979801`).

## TD-024. The weekly scheduled run of `gates` has failed every week on record, on two placeholders in history
**Date:** 2026-10-13. **Status:** Open.

**Observed.** 2026-10-13. `.github/workflows/ci.yml:10-12` schedules the `gates` workflow weekly,
"so a gate that rots is found before it is needed". Every scheduled run GitHub still lists has
failed: 2026-08-31, 09-07, 09-14, 09-21, 09-28, 10-05 and 10-12
(`gh run list --workflow ci.yml --event schedule`). In each of the three latest the failing job is
`secrets` (`gh run view <id> --json jobs`; the 2026-09-28 run also failed `gates`). The log of run
38270206747 gives the cause: on a schedule event gitleaks scans the whole history, 164 commits,
and reports `leaks found: 2`, both under the `generic-api-key` rule:

- `docs/decisions/log.md` line 1229 at commit `b72b1b8`, an illustrative sixteen-character
  `signing_key` value in a decision's prose.
- `.claude/profile.local.yaml.example` line 17 at commit `25743fc`, the same kind of illustrative
  key id in a commented-out template.

Neither is a credential. Both were read at those commits and are made-up hex strings, and both
have since been rewritten: the template now says at `.claude/profile.local.yaml.example:16-18`
that the placeholder was removed because scanners refuse it (TK-046). So the working tree is
clean, pull-request runs scan only their own range and pass (#154, #155 and #156 were all green on
2026-10-13), and the scheduled run fails on history that no later commit can change.
`.gitleaks.toml` carries one allowlist, for two Atlassian tool names, and nothing for these two;
there is no `.gitleaksignore`.

**Why it matters here.** The schedule exists to catch rot, and it has been red since at least
2026-08-31 for a reason nobody acts on. That is the state this repository's own entries call a
gate that is read as flaky and then ignored: a real secret reaching history would turn the same
job the same colour it already is. It also means the standards repository fails its own secrets
gate on its default branch every week, which Goal G8 says is the test of whether a standard is
right.

**What would resolve it.** Add the two findings to a `.gitleaksignore` by fingerprint, which
names exactly these two commit, file, rule and line tuples and nothing else, in keeping with the
reasoning in `.gitleaks.toml` that an allowlist must not grow into "do not scan the docs". Then
confirm with a manually dispatched or next scheduled run that the `secrets` job is green on a
full-history scan. Rewriting history to remove the two values is the alternative and is the
operator's call: it changes every commit id consumers have vendored against. The 2026-09-28
`gates` job failure is separate and was not investigated.

**Owner:** the operator. **Status:** open as of 2026-10-13, verified the same day against the run
list, the log of run 38270206747, and the two files at the two commits.

## TD-025. The installer links `config/` files from a fixed list, so the verification doctrine is not reachable from an installed machine
**Date:** 2026-10-14. **Status:** Open.

`install.sh` line 118 links `docs`, `regulatory`, `defaults.yaml`, `evidence-vocabulary.md`, `style-blocking-paths.txt`, `execution-doctrine.md` and `run-record.md` from `config/` and nothing else. The tree's `config/` also holds `verification-doctrine.md` and `gitops-via-skills.md`, which are on no list, so neither is linked into `~/.claude/config/`. Both were found missing from the config home on 2026-10-14 by listing it against `config/` at `9f250a5`.

**What it broke, observed.** 4 agent briefs tell the agent to judge against `config/verification-doctrine.md`, which an agent resolves under the config home. In a run of the audit agents on one repository on 2026-10-02, three of the five agents reported that they could not find it, and fell back to the three status words their briefs restate. A fourth found the checkout's copy by an absolute path and a fifth was handed that path. None of the reports said the doctrine was unread in its verdict line, so the output looked complete.

**Why nothing noticed.** `scripts/check-requires.py` checks that a `toolkit:` path exists in this repository, not that the installer links it, so every declaration passes. The two listings disagree and no gate compares them.

**What would resolve it.** Either link every non-`.example` file under `config/` instead of listing names, or fail the install on one that is on no list. Then a gate that a `toolkit:` path under `config/` named in any `requires:` block is one the installer links. The interim fix is two names added to line 118, which leaves the next new file in the same state.

- **Not fixed here.** The cause is a design choice in the installer, to link by name so an instance's own files are never overwritten, and changing it is a decision about the merge point.
- **Owner:** the operator. **Status:** open as of 2026-10-14, verified the same day against `install.sh` at `9f250a5` and a listing of `~/.claude/config`.

## TD-026. The instance registry cites `sc-nda-check` rules the skill does not contain
**Date:** 2026-10-14. **Status:** Open.

The instance's disclosure registry and its obligations companion cite `sc-nda-check` by step number, in seven comments, for three rules: a fact a third party made public is released only once its evidence is preserved on disk (`evidence_status`, with `public_domain_carveout` and the naming verdict `permitted-on-public-source-release`); a descriptor marked `descriptor_anonymises: false` no longer anonymises, so prose under it is judged as if it named the entity; and the propositions such a release covers are only those its source text states. The citations say "step 5" and "step 8". In `skills/sc-nda-check/SKILL.md` at `7208c49`, step 5 is the metric check and step 8 the testimonial check, and none of the four field names above appears anywhere in the skill. Found 2026-10-14 by grepping the skill for each field name, after the step numbers were noticed not to match while adding the `client_workspace` surface (TK-123).

**Why it matters.** The registry reads as enforced and is not. A run of the check never consults `evidence_status`, so a release still pending capture is not held back by the skill, and a non-anonymising descriptor is accepted as anonymising. Both are the stricter rules, so the gap fails open, which is the direction the skill's own failure handling forbids.

**Why nothing noticed.** The skill and the registry live in different repositories by design, and nothing compares the fields one writes with the fields the other reads. The comments name steps, not field names, so a renumbering or a rule that was never added leaves them looking correct.

**What would resolve it.** Decide whether the three rules belong in the skill. If they do, add them under the steps they extend and cite them by field name from the registry. If they do not, correct the registry comments so they stop claiming enforcement. Either way, a check that every registry field the instance template documents is one the skill reads would keep the two in step.

- **Not fixed here.** Writing the rules is a disclosure-policy decision, not a mechanical repair, and the rules' wording lives in the instance overlay.
- **Owner:** the operator. **Status:** open as of 2026-10-14, verified the same day against the skill at `7208c49` and the registry at the overlay's `fedcfff`.

## TD-027. The hardcoding linter blocks eight lines in two repositories that are not credentials, and the default promotion waits on a count of zero
**Date:** 2026-10-14. **Status:** Open.

**Observed.** Run on 2026-10-14 against the current head of each registered repository, the
linter (`gitops/lib/check-hardcoding.sh`, as shipped in #152) reports eight blocking
shell-secret findings across two of them. None is a credential. Each value was classified by
shape, never read.

- The `salvador-cloud-site` repository, six lines. `scripts/create-cloudflare-api-token.sh:80`
  assigns a three-character value to a name ending `_API_TOKEN`; `:121` and `:125` assign a
  lowercase word to `TOKEN_CREATE_API`; `scripts/forms-login.sh:40` assigns a URL to
  `RESEND_KEYS_URL`, whose name contains `_KEY` followed by more name. In all four the name
  contains a credential word and the value is not secret-shaped.
  `scripts/bootstrap-forms.sh:324` and `:330` are python keyword arguments inside a shell
  heredoc (`updates.update(NAME=expression, ...)`), where the value is an expression, not a
  literal, and the rule's "this is not a literal" test recognises only shell references,
  empty values and placeholders.
- A private-tier repository, two lines.
  `.claude/hooks/gh-account-guard.sh:86` is a `grep` for the string it forbids, and `:129` is the
  refusal message that quotes it. The rule already exempts the escaped teaching form
  (TK-082); these are the detecting and the quoting forms of the same thing.

One finding from the same measurement is closed. On 2026-10-02 two literal password assignments
in the overlay repository's `src_docker.sh` were blocked, and refused every push there from
2026-10-05. That repository's own change on 2026-10-13 (#82) moved both into the `sc-secret`
store, and the linter reports zero blocks there today. The two values remain in that
repository's history from 2024-07-25, and nothing evidences that they were rotated: that is the
operator's call and is TK-014's territory, not a toolkit change.

**Why it matters here.** Three reasons, in order of cost.

- The gate's plan (`docs/plans/hardcoding-gate.md`, D2 and step 4) promotes the default mode to
  `block` only when the fleet's secret-finding count is zero, which is the rule
  `docs/deprecation.md` sets for any gate promotion; TK-120 records the staging. The count is
  eight, and every one is a false positive, so the condition cannot be met by fixing
  credentials. It is met by allowlisting or by changing the rule.
- Under `block`, these two repositories would have their pushes refused for lines that hold no
  secret. A gate with false positives is bypassed or switched off (TK-025, and the stated reason
  this repository stages its gates), and a switched-off secret gate is worse than a noisy one.
- The one real finding above cost eight days of refused pushes in a repository whose owner could
  not tell from the refusal that the cause was a toolkit change rather than their own.

Neither repository has the linter wired into its own hooks or CI, and neither has a
`.claude/hardcoding-allow`, so none of this has refused anything yet. It will the moment either
sets a mode.

**What would resolve it.** Two routes, which are not exclusive.

- Allowlist each line in the repository that owns it, with a justification, in the file the
  linter already reads. Cheap and local. An entry suppresses by substring (TK-119), so the
  pattern should be the narrowest string that names the line, not the variable name.
- Change the rule so these shapes are not findings: a value that is a URL, an identifier-shaped
  word or a very short string is not credential-shaped; a python keyword argument is not a shell
  assignment; a line that quotes the pattern inside a detector or a message is not an
  assignment. Each narrows what a security gate detects, so each is a recorded weakening under
  `docs/deprecation.md` with a named acceptor, and each needs a test in both directions that it
  still blocks a real literal (the existing `an actual literal secret is still blocked` cases
  are the floor).

- **Not fixed here.** Choosing between the routes is a decision about how much detection to give
  up, and it is not mine to take. No repository outside this one was touched.
- **Owner:** the operator. **Status:** open as of 2026-10-14, verified the same day by re-running
  the linter at `439ac7e` (site) and `5dd39a9` (the other) and classifying each value by shape.

## TD-028. The overlay's global instruction file still tells every session to fall back to a guessed path
**Date:** 2026-10-14. **Status:** Open.

**Observed.** `claude/CLAUDE.md` in the `mac_dot_files` repository is linked at the config home
and loaded as the user's global instructions in every session. Its "Path resolution" section
(lines 30 to 31 on 2026-10-14) says that if the registry file or a key is missing, a tool should
fall back to a home-relative project path built from the project's name, and that zero-config
"must always work". This session's own instructions carried those lines today.

**Why it matters here.** G18 now says a location that does not resolve is never guessed
(TK-121), and 47 skills and agents were changed to say so. A session therefore reads two
opposite rules, one in the global instructions and one in each tool, and nothing decides between
them except which the model attends to. That is a divergence between what a system claims and
what it does, in the file every session reads first. It is also the same shape as the incident
that started this work: a documented fallback that points at nothing once a repository moves.

**What would resolve it.** Amend the section from `config/global-claude.md.example`, which #152
already changed, in the overlay repository through its own pull request, and drop the
"zero-config" clause or restate it as "degrade and say what was missing". Then
`grep -n 'fall back' claude/CLAUDE.md` in that repository returns nothing about project paths.

- **Not fixed here.** The file is instance data in a different repository, deliberately outside
  this one (G2, TK-005), and that repository has its own gate. Rollout step 3.6 of
  `docs/plans/hardcoding-gate.md` named it, and a plan line is not a register entry.
- **Owner:** the operator. **Status:** open as of 2026-10-14, verified the same day against the
  file this session loaded.

## TD-029. The site repository still vendors the pre-push hook that guesses a path to the scanner
**Date:** 2026-10-14. **Status:** Open.

`salvador-cloud-site` vendors this repository's hook at `.claude/toolkit/gitops/hooks/pre-push` and pins `v0.7.1` in `.claude/toolkit.lock`. That copy still contains `resolve_site_root` (line 19), which ends in a hardcoded home-relative path naming the site repository itself (line 25). The path is the pre-2026-10-02 location of the checkout, which no longer exists. Read from the site checkout on 2026-10-14.

**What changed here.** `#152` merged on 2026-10-05 and replaced that function with `gitops/lib/resolve-scanner-root.sh` (path registry, then `SCT_SCANNER_REPO_DIR`, no guessed path, TK-121). `VERSION` reads `0.7.2` and the newest pushed tag is `v0.7.1`, so the fix is on `main` and in no release. A consumer cannot pick it up with `sct update` until one is cut.

**What it breaks, and what it does not.** With the path registry present the fallback never fires, and the site repository's own pushes are unaffected. On a machine with no registry the vendored hook looks for the scanner in a directory that is not there, says nothing, and drops to the generic gate. That is the case `#148` was opened for and closed as superseded.

**What would resolve it.** Cut a release that contains `#152`, run `sct vendor` in the site repository, and commit the result as a reviewable diff. The vendored copy must not be edited by hand: `sct vendor --check` verifies it against `.claude/toolkit.manifest` and refuses a hand edit. The fix lands in the site repository through its own pull request.

- **Not fixed here.** The vendored tree belongs to the consuming repository and is written only by `sct vendor`. A release is the operator's call.
- **Why this entry and not the fleet entry above.** That one is about gates not running off this machine at all. This is one specific stale copy of one specific fix, with a known remedy and a known trigger.
- **Owner:** the operator. **Status:** open as of 2026-10-14, verified the same day against the vendored file, `toolkit.lock`, `VERSION`, `git ls-remote --tags origin` and `#152`'s merge date.

## TD-030. Every session that routes a finding appends to the same line of the register, so concurrent routing conflicts
**Date:** 2026-10-14. **Status:** Open.

**Observed.** 2026-10-14. Two routing pull requests, #160 and #161, were opened from separate
sessions and both ended `CONFLICTING` / `DIRTY` against `main` after #162 and #163 landed. Each
conflict was a single hunk in `docs/plans/inherited-debt.md` at the end of the file: every
session's `sc-archive-chat` routes into that file, the convention is to append a new section at
the tail, and so two branches cut from the same base always edit the same position. Both were
resolved by keeping every section in merge order, with no wording changed, in signed merge
commits pushed to the branches (`d280eac`, `15e5505`). Nothing was lost, and nothing about the
resolution needed judgement.

**Why it matters here.** The cost is not the conflict, it is who pays it. The session that routes
a finding is usually about to archive, and a `CONFLICTING` pull request is a blocker for its own
archive check while being invisible to every other session. Resolving it from a different session
means writing to a branch another session opened, which this repository's own rules otherwise say
not to do. A register that every session must write to, in one place, serialises the whole fleet
on one line.

**What would resolve it.** Either insert new sections at a position that does not collide (sorted
by date or by a stable heading key, so two branches rarely touch the same hunk), or give routing a
merge strategy that survives it: a `merge=union` attribute for this one file, which is safe here
because entries are independent and append-only. The union driver would also have made both
conflicts above vanish. Whichever is chosen, `scripts/check-decision-ids.sh` and
`scripts/check-docs.sh` must still run on the merged result, since a union merge can place two
sections with the same heading.

- **Not fixed here.** Choosing between ordering and a merge attribute changes how every routing
  PR is written, which is a convention decision rather than a mechanical repair.
- **Owner:** the operator. **Status:** open as of 2026-10-14, verified the same day against #160
  and #161.

**Re-observed 2026-10-23, and this one needed judgement.** #171, cut from `8b88d01`, conflicted at
the tail of the register with sections that #170, #173, #174, #177, #179 and #181 had appended since
(`git log 8b88d01..origin/main -- docs/plans/inherited-debt.md`). One of its two sections was kept
as written. The other, a commit-trailer finding, duplicated an entry open since 2026-09-18, and no
conflict marker shows that: both sides were appends. A `merge=union` merge would have removed the
conflict and kept the duplicate as a second section on the same problem; it was folded into the
existing entry as a dated re-observation instead. So "nothing about the resolution needed
judgement", above, does not hold in general, and the union attribute is not a full fix. Whichever
option is chosen, a session routing a finding must search the register for it before appending,
which `sc-archive-chat` already says ("amend before you add") and this branch did not do until the
merge.

## TD-031. The weekly fleet sweep wrote no report for Monday 12 October 2026, because the Mac was asleep at 06:17
**Date:** 2026-10-14. **Status:** Open.

The scheduled entry `17 6 * * 1 $HOME/.local/bin/sct sweep >> $HOME/.claude/fleet-sweep.log 2>&1` produced no output for Monday 2026-10-12. `~/.claude/fleet-sweep.log` holds five report headers (`fleet sweep, toolkit 0.7.2`) and was last written on Monday 2026-10-05 at 06:17. Found 2026-10-14, while re-reading the log before archiving the session that gave `sct sweep` its name.

**What the evidence says.** `pmset -g log` shows the Mac on battery (24% charge) in deep idle across the slot: it entered Maintenance Sleep at 05:52:47 for 4433 seconds and next woke at 07:06:40, with no power event in between. cron does not run a job whose time passed while the machine slept, and does not catch it up on wake. Other entries in the same crontab ran that week (`dep-prs.log` written Tuesday 2026-10-13 at 07:23, `brew_cron.log` Wednesday 2026-10-14 at 10:30), so cron itself works and the miss is specific to the early slot. Nothing reported the miss. The absent header is the only trace.

**Why it matters.** TK-118 recorded a launchd agent as ruled out on 2026-10-02, because the job had run on every Monday since it was installed, and named a missed Monday as the reason to revisit. This is that Monday. The cost is bounded: the scheduled run is report-only (CHARTER G6), nothing acts on it unattended, and `sct sweep` can be run by hand. What is lost is one stale staleness table, and the property goal G6 states, that the fleet is checked without anyone remembering.

**What would resolve it.** One of two. (a) A launchd agent with `StartCalendarInterval` for Monday 06:17, which starts the job at the next wake when the machine was asleep at the time, as `launchd.plist(5)` documents. A test is to let the Mac sleep across the slot and look for the header. (b) Accept the loss and say so in a successor to TK-118, since the report is available on demand. A fixed wake time (`pmset repeat wakeorpoweron`) needs root and does not help on battery.

- **Not fixed here.** It changes the machine's scheduler, and the same change was offered on 2026-09-03 and not taken up, so it is the operator's decision.
- **Owner:** the operator. **Status:** open as of 2026-10-14, verified the same day from the log, `pmset -g log` and the crontab.

## TD-032. `sc-nda-check` tells an agent to scan a whole PR body, and the site repository's own template makes that scan fail by construction
**Date:** 2026-10-14. **Status:** Open.

Observed 2026-09-03 while opening `salvador-cloud-site#234` (`<site>` below means that repository): `<site>/scripts/lib/scan-forbidden-tokens.sh < <pr-body>` reports a `FAIL` (`forbidden tokens found`) with a client-name literal from `workDescriptionForbidden`. The pull request's own prose contained none. The hit is the site repository's `<site>/.github/pull_request_template.md`, which carries that literal inside its first attestation line as the worked example of what not to introduce, and `<site>/.github/workflows/nda-attestation.yml` greps for exactly that substring. `<site>/.claude/hooks/nda-pr-gate.sh` knows this and drops markdown checklist lines (`- [ ]`, `- [x]`) before scanning (line 206 at `220767b`). The scanner does not, and nothing in the skill says so.

**Why it matters.** `skills/sc-nda-check/SKILL.md` step 3 says to pipe the full draft through the scanner and treats any hit as a blocker, and the global rule routes every outbound pull request body through that skill. An agent following it literally against a body in this repository always sees a blocker that is not one, and the two obvious ways out are both wrong: paraphrase the attestation line, which breaks CI's literal-substring check, or stop. The session that hit it got out by reading the hook, which an agent that has not read the hook will not do. Verified 2026-10-14: the unmodified template fails the scanner, and the same file with its checklist lines removed passes. The same shape, a scanner reading a repository's own governance text, is already on record in the site repository as `<site>/docs/reports/nda-scanner-disagreement-on-docs.md`, for a dated changelog entry.

**What would resolve it.** Either `sc-nda-check` names the case, saying a pull request body in a repository whose hook strips checklist lines is scanned the way that hook scans it, or the scanner takes a flag that applies the same filter, so the two cannot drift. The flag is the safer of the two: a filter written in prose is a filter an agent applies from memory.

- **Not fixed here.** Which lines may be exempt from a forbidden-token scan is a disclosure-policy decision, and the canonical scanner lives in the site repository.
- **Owner:** unknown. **Status:** open as of 2026-10-14, verified the same day against the hook, the template and the scanner at site `220767b` and against `skills/sc-nda-check/SKILL.md`.

## TD-034. `sc-land-pr` deletes a merged branch that another open pull request is based on, and GitHub closes that pull request
**Date:** 2026-10-23. **Status:** Open.

**Observed.** 2026-10-23. #178 was opened with its base set to #177's head branch, `test/here-string-assertions`, because it built on #177's suite guard. #177 was then landed through `sc-land-pr` with a squash merge and `--delete-branch` (merge commit `f0ef109`). Deleting that branch left #178 with no base, and GitHub closed it, unmerged: `gh pr view 178` read `CLOSED`, base still the deleted branch, `CONFLICTING`. It was not retargeted to `main`. The work survived on its own branch and came back as #179.

**Where.** `skills/sc-land-pr/SKILL.md`: §2's readiness checks never ask whether another open pull request is based on the head branch, and §3 always passes `--delete-branch`. The skill's only mention of stacking is the merge-strategy line in §3.

**Why it matters.** A merge the skill reports as clean silently closes a second pull request, along with its checks, its review state and any Auto-fix binding. It cannot be put back honestly: reopening and retargeting have no owning procedure (see "Editing an open pull request has a named owner and no procedure", above). And sessions stack pull requests whenever one change builds on another that is not merged yet, which is how #178 came to exist.

**What would resolve it.** In §2, run `gh pr list --base <head branch> --state open`. If it lists anything, retarget those pull requests to the default branch before merging (which needs the edit procedure the other entry asks for), or merge without `--delete-branch` and delete the branch only once nothing depends on it. Either way the skill should say what it did. A test is to stack a pull request on a scratch branch, land the base through the skill, and check that the dependent pull request is still open.

- **Owner:** unknown. **Status:** open as of 2026-10-23, observed the same day on #177 and #178.

## TD-036. The live PreToolUse guards are whatever the toolkit checkout has checked out
**Date:** 2026-10-23. **Status:** Open.

**Observed.** 2026-10-23. `~/.claude/hooks` is a symlink to the toolkit checkout's `hooks/` directory (`ls -l` shows the link, dated 2 October). Each guard therefore runs from that working tree as it stands. Straight after #179 merged, the checkout was two commits behind `origin/main`, so every session on the machine was still running the guards that let a long command through. Later the same day another session had the checkout on a documentation branch of its own, cut from the new `main`. Re-running `install.sh` changed nothing about the hooks; its only change was linking `scripts/release.sh`.

**Where.** The hooks link that `install.sh` creates, and the toolkit checkout itself, which is also a working directory sessions use for their own branches.

**Why it matters.** A session that checks out an older branch there, or one that edits a guard, changes the security control for every session on the machine, without anything saying so. A branch cut before #179 brings the long-command fail-open back for all of them. TK-073 records the same exposure for the scheduled sweep and chose to name the branch it ran from. Nothing does that for the guards, which matter more.

**What would resolve it.** One of three, for the operator to choose. (a) Install the hooks from the newest release tree (`git archive`, as `sct vendor` does since TK-126) rather than from a working tree. (b) Give the guards a checkout of their own that no session works in. (c) Keep the link, and have a check (`sct audit`, or a session-start note) warn when `~/.claude/hooks` resolves to a tree that is not at the default branch's tip. A test is to check out a pre-#179 commit in the toolkit checkout, send one guard the long refused command, and see whether anything noticed.

- **Owner:** the operator. **Status:** open as of 2026-10-23, observed the same day.

## TD-037. A required check went red on a clean scan because GitHub's artifact storage quota was full, and nothing in the account accounts for the space
**Date:** 2026-10-23. **Status:** Open.

Observed 2026-10-23 on pull request #167 (run 39930751786, job 120338115636, the `secrets` check):
gitleaks scanned the commit ("1 commits scanned", "no leaks found") and the job then failed with
`Failed to CreateArtifact: Artifact storage quota has been hit. Unable to upload any new
artifacts. Usage is recalculated every 6-12 hours.` Pull request #166 had passed the same check
about fifteen minutes earlier (run 38763941642), so the quota was crossed between two runs.

**What the evidence says.** The Actions artifacts that can be counted do not come near a quota.
`gh api repos/<repo>/actions/artifacts` shows 347 non-expired `gitleaks-results.sarif` files in
this repository totalling 2.3 MB, and every other repository under the account holds 0.1 MB or
less (an 11-file and a 4-file repository, and one single file), about 2.4 MB in all. So whatever
filled the shared storage is not an Actions artifact in a repository `gh repo list` can see. That
it is Packages, which GitHub counts in the same figure, is a hypothesis nobody has checked. The
billing breakdown that would settle it needs the `user` token scope, and `gh auth refresh` is a
gated operation here, so it was not run.

**Why it matters.** The failure is contained for this repository: #169 (`d1ba58d`) set
`GITLEAKS_ENABLE_UPLOAD_ARTIFACT: "false"`, so the `secrets` job no longer uploads anything and
passed in 8 seconds on its own run. It is not contained anywhere else. The next workflow that
uploads an artifact, in any repository on the account, fails the same way, and the failure will
read as a defect in that workflow. `sct vendor` ships no CI workflow, so no consuming repository
carries the gitleaks step.

**What would resolve it.** Read the shared-storage breakdown (the account's billing page, or the
API after granting the `user` scope), name what holds the space, remove it, and confirm with any
workflow that uploads an artifact succeeding.

- **Not fixed here.** Deleting packages or changing the account's storage is an account operation,
  and the cause is not established.
- **Owner:** the operator. **Status:** open as of 2026-10-23, observed on the runs above and
  counted the same day.

## TD-038. The pre-push hook does not name the failing cases when the repo check fails
**Date:** 2026-09-02. **Status:** Open. **Verified:** 2026-10-23.

Split from TD-013 when that entry was resolved, as its open half (TK-130, step 5 of
`docs/plans/live-registers-and-archives.md`).

**What happens.** When `gitops.repocheck` fails, `gitops/hooks/pre-push` prints `pre-push: repo
check failed.` and exits. The name of the failing case is in the check's own output above that line,
among hundreds of passing ones, and the hook does not repeat it. TD-013 records two refused pushes
where finding which case failed was the slow part, the second of them TK-115's.

**Why it matters.** A refusal that names a count and no case costs every person it stops the same
search, and the search is what tempts a bypass.

**What would resolve it.** The remedy `docs/plans/debt-closure.md` names: when the repo check fails,
re-print every line of its output that matches `FAIL` after the refusal.

- **Owner:** the operator. Verified 2026-10-23 against `gitops/hooks/pre-push`, which still prints
  only the refusal.

## TD-039. `sct ci-local` runs a workflow's install steps on the host, including `sudo install`
**Date:** 2026-12-09. **Status:** Open. **Verified:** 2026-12-09.

**What happens.** `scripts/ci-local.py` runs every `run:` step with `bash -e` in the caller's own
checkout and environment (`env = dict(os.environ)`), with nothing between the step and the machine.
A step written for a disposable Linux runner therefore runs on the operator's Mac. One private-tier
repository's `secrets` job downloads the Linux gitleaks tarball and runs `sudo install -m 0755 gitleaks
/usr/local/bin/gitleaks`. Run through ci-local on 2026-10-30 (landing a pull request there), it put a
Linux ELF binary at `/usr/local/bin/gitleaks`, owned by root; the file is still there on 2026-12-09
(mtime 2026-10-30 17:56, so a later run that day rewrote it). The step passes only when sudo has
cached credentials, and the scan that follows runs Homebrew's gitleaks, which is earlier on PATH;
it is the pinned 8.30.1, so that scan was sound, by luck rather than design.

**Why it matters.** A local stand-in for CI that writes as root outside the repository is a gate
with side effects on the machine it judges from. It also makes the record depend on sudo's cache:
the same head can pass or fail depending on whether the operator typed a password recently.

**What would resolve it.** Run each job in a sandbox that cannot write outside it, which open PR
#198 starts (fresh clone per job, empty HOME, cut-down PATH); it does not yet stop `sudo`. Until
then, the operator removes the stray binary with `sudo rm /usr/local/bin/gitleaks`.

- **Owner:** the operator, for the stray binary; the toolkit, for the sandbox.

## TD-040. Pushing this repository over SSH fails silently once the pre-push suite outlasts GitHub's idle timeout
**Date:** 2026-12-09. **Status:** Open. **Verified:** 2026-10-30.

**What happens.** git opens the SSH connection to GitHub, then runs `pre-push`, which runs
`gitops.repocheck` (`bash tests/run.sh`, about 2.5 minutes on 2026-10-30, six minutes on PR 69).
GitHub drops the idle connection meanwhile, and once the hook exits 0 git dies writing the pack:
exit 141 (SIGPIPE) right after the push-certificate warning, with no error text. The branch never
reaches the remote. Seen three times in a row pushing `fix/ci-local-setup-python` (#199) on
2026-10-30, with a `GIT_TRACE` run showing the hook's `run_processes_parallel: done` immediately
before the exit; also on PR 69. An HTTPS push of the same commit succeeded at once, because the
upload is a fresh request made after the hook.

**Why it matters.** A push that passes its own gate and then does not happen, with the only signal
an exit code that a `| tail` hides, reads as delivered. Opening the pull request next then fails
with a misleading "no commits between" error.

**What would resolve it.** Either the hook keeps its work short enough to fit inside the idle
window, or `pre-push` warns when the remote is `git@github.com:` and the repo check is long. HTTPS
with a token minted for the named account is the working route meanwhile.

- **Owner:** the toolkit.
