<!-- ARCHIVE: closed entries, kept for history and audit. Nothing here binds. Regular work reads docs/plans/inherited-debt.md. -->

# Archive: inherited-debt.md

## TD-003. Unversioned controls in the source repository (TK-022): resolved
**Date:** 2026-08-27. **Status:** Resolved, 2026-09-02, by measurement: the dotfiles working tree was clean.

The machine-wide outward-send guard and two skills were running from **uncommitted** files at
extraction time. Had that working tree been lost, the control would have gone with it.

- **Fixed for the future** by this repository: the guard is now versioned in one place and
  installed from it.
- **Was still true** for anything else in the dotfiles working tree that had never been
  committed, and the sweep was declared out of scope.
- **Resolved 2026-09-02 by measurement rather than by a sweep.** `git status --porcelain
  --untracked-files=all` in the dotfiles working tree returned nothing: no modified file and no
  untracked file. Whatever was uncommitted on 2026-08-27 has since been committed or discarded, so
  there is nothing left for a sweep to find. Ignored files are excluded from that reading on
  purpose: an ignore rule is a recorded decision that the file is not a control.
- **Status:** resolved 2026-09-02.

## TD-005. A superseded decision still read as active (TK-056): resolved
**Date:** 2026-09-01. **Status:** Resolved, 2026-09-01, by TK-096.

`docs/decisions/log.md` recorded TK-056 as **Status: Active** while describing the vendored
documentation templates carrying paths as code spans rather than relative links. That fix was
reverted by [#45](https://github.com/gio-salvador/salvadorcloud-ai-toolkit/pull/45) (`daecebb`),
and the template has carried four markdown links ever since.

- **Resolved 2026-09-01 by TK-096**, which supersedes it: TK-056's status line now points there,
  and its reasoning is left intact, because a status line is a claim about the past and correcting
  one by overwriting it destroys the record.
- **The doctrine question it was waiting on is answered.** A template carries real links, because
  standard §2 item 5 requires the README it scaffolds to carry them. The original defect was
  resolved by TK-063 rather than TK-056: the default `gates` profile vendors no prose at all, so a
  host never receives the templates and never link-checks them.
- **The citations were sound and remain so.** TK-057, TK-063, TK-064 and TK-085 cite TK-056 for
  the pattern (a vendored file failing a host's gate), which is unchanged. Only the remedy moved.

## TD-007. `sct update --all` trusted a stale lockfile in the working tree (TK-083): resolved
**Date:** 2026-09-01. **Status:** Resolved, 2026-09-01, by TK-097.

TK-083 fixed this path for a **missing** lockfile: when the working tree had none, it read the
default branch. A lockfile that was *present but out of date* was still taken at face value.

Observed on 2026-08-28: immediately after the fleet refresh landed, `sct update --all` reported
`7 stale` while every repository's default branch pinned `0.6.4`. Every local checkout was simply
un-pulled. The report corrected itself once the checkouts were pulled, which is the tell: the
command was describing this machine, not the fleet.

- **Resolved 2026-09-01 by TK-097.** Staleness is now read from the default branch wherever one
  resolves, and a working tree that disagrees with it is reported on its own line, naming the
  direction: behind is un-pulled, ahead is a local upgrade that has not landed.
- **The decision the fix was waiting on.** Not "always read the default branch", which would make
  a legitimate local upgrade read as absent, but report both and say which is which.
- **The class stays open even though this instance is closed.** This was the sixth recorded
  instance of the working-tree-versus-repository confusion (TK-033, 034, 043, 048, 049, 083).
  TK-097 states it as doctrine rather than fixing it a seventh time, but nothing mechanical
  detects a new tool reading a working tree to answer a question about the fleet.
- **The seventh instance arrived the same day** (TK-098), in code shipped hours earlier: the gates
  column read `origin/main`, which is a cache of the default branch rather than the branch. The
  doctrine did not prevent it, because "read the default branch" does not say how fresh the read
  is. The class is not merely open, it is actively producing instances.

## TD-008. A pinned forge call was believed to be a no-op (TK-094): closed, and the claim narrowed
**Date:** 2026-09-01. **Status:** Closed, 2026-09-01: the claim that pinning is impossible here was withdrawn.

TK-094 pinned forge calls with a token read by `gh auth token --user <account>`, on the stated
premise that this returns *that account's* token without touching the active one. **On this
machine it does not.** Both authenticated accounts return the identical token, so the pin sets
`GH_TOKEN` to a credential that was never account-specific, and every "pinned" call runs as
whoever the shared keyring slot holds.

Verified 2026-09-01 by comparing hashes (never values) of `gh auth token --user gio-salvador` and
`gh auth token --user second-account`: identical. It also explains the other half of TK-082, since
`gh auth switch` moves the label in `gh auth status` while leaving the credential alone, so the
label and the effective identity can disagree.

- **Nothing caught it, and the reason generalises.** Every test stubs `gh`, and a stub that
  honours `--user` proves the logic while assuming the premise. A test can only falsify what it
  does not itself supply.
- **The mechanism is not wrong, its premise is.** Pinning is still the right shape; it needs the
  identity **verified** rather than assumed, by asking the forge (`gh api user`) instead of
  reading local state. That is the move `hooks/identity-guard.sh` already makes for ssh (TK-041).
- **Closed by [TK-104](../../decisions/log.md) on 2026-09-01**, which is where the fix and its
  reasoning now live. Read that rather than this: per the note this entry carried when it was
  written, the fix supersedes it rather than duplicating it. The in-flight work described here
  as "referencing TK-102" is the same work; it was renumbered to TK-104 before landing, because
  100 to 102 were already allocated by a concurrent session.
- **What landed.** `gh api user` replaces every read of the local label, in the identity guard, in
  `sct_gh_as` (which now blocks rather than degrades when a pin resolves to a different account),
  and in `forge-visibility.sh` (which answers `cannot-check shared-token` instead of reading
  indistinguishable accounts as absence). The stubs were corrected to hand out per-account tokens,
  so the premise is no longer supplied by the thing testing it.
- **Correction, 2026-09-01, later the same day.** Pinning is **not** impossible on this machine,
  and the line that said so is withdrawn. Measured directly: the two accounts hold separate
  keychain items, `gh auth token --user` returns two distinct well-formed 40-character `gho_`
  tokens, `gh api user` under each resolves to `gio-salvador` and `second-account` respectively, and
  `sct_gh_as gio-salvador` resolves to `gio-salvador` even with `GH_TOKEN` set to the other
  account's token. The pin works.
- **What cannot be settled, and is therefore not claimed.** Both keychain items were rewritten
  during this session (15:46:52Z and 16:04:13Z). So either the credentials were genuinely shared
  and were separated mid-session, or both readings that concluded "one shared token" were taken in
  shells holding an ambient `GH_TOKEN`, which is a credential the reader supplied to the thing it
  was reading. The evidence does not distinguish these, and a record that guesses is worse than one
  that says which question it could not answer.
- **What survives regardless.** The loud-failure machinery is right whichever it was: a pin that
  resolves to another account now blocks instead of running as the wrong identity, and
  indistinguishable accounts answer `cannot-check` instead of "absent". A check that was
  unnecessary today still fires the day the condition returns.
- **Status:** closed 2026-09-01, with the "pinning is impossible here" claim withdrawn the same
  day. Separating credentials remains an operator action, and is now a precaution rather than a
  repair.

## TD-012. `toolkit.lock` carries two identifiers that disagree by construction
**Date:** 2026-09-01. **Status:** Resolved, 2026-10-23, by TK-126 (#173).

**Observed.** The lockfile records `version:` and `commit:` for the same checkout, and they are
written by different code that answers different questions. `cmd_vendor_lockfile` in `bin/sct` takes `version:` from
`sct_version`, which reads the `VERSION` file via `sct_home`. the same function then overwrites
it with `git describe --tags` output whenever the checkout runs ahead of its newest tag (TK-069),
which is the normal state during development. On this checkout today the two read `0.6.12` and
`v0.6.12-3-gf1a7d17`.

**Why it matters here.** Anything comparing a pin to a running toolkit has to know which
identifier it is holding, and the answer changes with how far the checkout has drifted from its
tag. This is not hypothetical and it has already cost twice.

- A first attempt at the 0.6.12 `vendor --check` fix compared the lock's `version:` against
  `sct_version` and rejected the honest case: a correctly vendored scratch repository was told it
  could not be verified, because the two spellings of one checkout are not equal. The shipped fix
  compares `commit:` instead reading the lockfile's commit against the running checkout's `HEAD`, which routes around the
  inconsistency rather than resolving it.
- A consuming repository in the fleet has since adopted a policy gate that refuses any
  `toolkit.lock` whose `version:` is not an exact release tag. That is deliberate for a client
  engagement repository, and it means a legitimate vendor taken off the default branch, rather
  than off a tag, produces a pin that repository will refuse. The two decisions are individually
  correct and the composition has one exit, which is to vendor only at a tag.

**What would resolve it.** A decision on which identifier is canonical, and one writer for it.
Either `version:` always records the release version and `commit:` carries the exactness (in
which case TK-069's reason for the describe-string needs re-stating), or the describe-string is
canonical and every consumer is told to parse it. Either is defensible; carrying both without
saying which one answers "what version is this" is what is not.

**Confirming it is still live.** `git describe --tags` and `cat VERSION` in this repository
disagree whenever the default branch is ahead of its newest tag, which is most of the time.

**Verified 2026-09-02.** `VERSION` reads `0.7.0` and `git describe --tags` reads
`v0.7.0-3-g81b729e` on the same checkout; the two writers in `bin/sct` are unchanged. The fleet
already holds both spellings: six lockfiles carry a bare version and `mac_dot_files` carries a
describe string, and `sct audit` classifies both, which is why the inconsistency has not cost a
third time yet.

**Third occurrence, and the first to reach other repositories. Verified 2026-10-02.** On
2026-09-03 the fleet sweep was run with `--prepare` while `VERSION` read `0.7.1` and no `v0.7.1`
tag existed (newest tag `v0.7.0`, checkout five commits past it, `git describe` reading
`v0.7.0-5-gcdac84d`). In four repositories it committed `chore(toolkit): update to 0.7.1`, with
the one repository that has a gate reporting `gate passed` and the other three `no gate
configured`, while the lockfile in each commit recorded `version: v0.7.0-5-gcdac84d` and
`commit: cdac84df1460c8e2071b84e80d5c3d742b2f8a32`: code that was never released. The message
takes its number from `sct_version` (the `VERSION` file) and the lockfile takes its from `git
describe`, which is the disagreement this entry already describes, now written into four
repositories at once. A person reading the lockfile before pushing caught it. Nothing in the sweep
refuses: `scripts/fleet-sweep.sh` judges the *target* (only a repository behind a release is swept,
TK-072) and never the *source*, so it vendors from whatever the toolkit checkout happens to be.
The commit from book-builder is `eae7b07`, reachable by hash until garbage collection; both
strings are quoted above so the evidence does not depend on it.

- **Why it matters.** The commit message promises a release that does not exist, and the pin it
  writes is one the policy gate in the consuming repository mentioned above would refuse. A
  scheduled `--prepare` would do this unattended, to every stale repository, on any day `VERSION`
  leads the tag.
- **Still live.** `origin/main` is `b2a863b`, `VERSION` reads `0.7.2`, there is no `v0.7.2` tag,
  and `git describe --tags` reads `v0.7.1-11-gb2a863b`. A `--prepare` run now would repeat it. The
  scheduled entry runs report-only, so nothing fires unattended today; the exposure is a manual
  `--prepare`.
- **Re-verified 2026-10-14.** Still open. `origin/main` is `8f44f27`, `VERSION` reads `0.7.2`,
  the newest tag is `v0.7.1`, there is no `v0.7.2` tag, and `git describe --tags origin/main`
  reads `v0.7.1-26-g8f44f27`. `scripts/fleet-sweep.sh`, `bin/sct` and `lib/` contain no refusal on
  an untagged source checkout (searched for `exact-match`, `not at a tag` and `refus.*untagged`).
  The scheduled entry is still report-only, so the exposure remains a manual `--prepare`.
- **What would resolve it.** `fleet-sweep.sh --prepare` refuses, naming the release to cut first,
  unless the toolkit checkout is exactly at a tag equal to `VERSION`
  (`git describe --tags --exact-match`). That is the "vendor only at a tag" exit this entry already
  names, enforced at the one caller that writes into many repositories at once. It does not settle
  which identifier is canonical. A test needs two fixtures: `VERSION` ahead of the tag must refuse,
  exit non-zero and create no branch, and a checkout at the tag must proceed.
- **Worked around on the day.** `v0.7.1` was tagged, the four branches discarded unpushed, and the
  sweep re-run; the merged commits carry `version: 0.7.1`. The workaround is a person remembering
  to tag first.

**Owner: unknown.** It was surfaced during the 0.6.12 work by the session that hit it and by the
consuming repository's session, and no decision has been taken. TK-107 records the `--check`
design that avoids it; it does not resolve it. The decision is proposed in
[debt-closure.md](../../plans/debt-closure.md).

**Resolved 2026-10-23 by TK-126 (#173).** The decision taken is the first option above: `version:`
records the release, and the exactness is the tree itself. `sct vendor` reads the newest release
tag's tree with `git archive` whatever the checkout is on, and writes the bare version, the tag's
commit and `channel: release`; `--unreleased` writes the describe string with `channel:
unreleased`, and `cmd_vendor_lockfile` takes both from its caller, so there is one writer.
`sct update`, `update --all`, the sweep and adoption all name the version they vendor, and the
sweep refuses `SCT_VENDOR_FROM=checkout`. The `--prepare` refusal proposed above was not built:
with the source fixed to a tag it has nothing left to refuse, and it would have made `sct update`
fail on any checkout ahead of its tag, which is nearly all of them. **Status:** resolved.

## TD-013. The `v0.7.0` tag was refused by pre-push while the same suite passes when run directly
**Date:** 2026-09-02. **Status:** Resolved, 2026-09-02, the release cut; its open half is TD-038.

**Observed.** 2026-09-02, on the toolkit checkout at `604dabb` (the #120 merge commit, `VERSION`
`0.7.0`). An annotated tag `v0.7.0` was created on that commit and the push of that tag was
refused by the machine-wide `pre-push` hook: `379 passed, 1 failed` followed by
`pre-push: repo check failed`. Immediately afterwards `bash tests/run.sh` on the identical tree
passed `380 passed, 0 failed`, and `scripts/check-version-bump.sh` reported the tag as current. The
push was not retried. **The tag exists only on that checkout. The 0.7.0 release is therefore not
cut**: consuming repositories pin to tags, and `sct vendor` at `0.7.0` is impossible until it is
on the remote.

**Why it matters here.** A gate that fails under the hook and passes at the prompt is one of two
things: a test that depends on state the hook changes (a `GIT_DIR` or `GIT_PUSH_OPTION` variable
in the hook's environment leaking into a test that runs `git` in a throwaway directory is the
usual shape), or a test that depends on the refs being pushed (a tag now present locally that some
assertion expected absent). Either way the release procedure has a step that cannot complete from
a clean state, and the hook's output did not name the failing case, so the operator is left with a
count and no cause.

**What would resolve it.** Run the suite the way the hook runs it and read the failing case, for
example with `GIT_DIR=.git` exported, or make the hook print the failing case's name in its
refusal so the next person is not left with a number. Then push the tag. If the tag is re-created
before pushing, signing it with `git tag -s` would also close the unsigned-tag entry another
session has recorded for `v0.6.13` and `v0.7.0`.

**Tried to reproduce it, 2026-09-02, and could not.** `git push --dry-run origin v0.7.0` runs the
same hook with the same ref on stdin and touches nothing on the remote; it ran the suite to
`380 passed, 0 failed` and reached the point of pushing the tag. The code the suite exercises is
byte-identical between the tag commit and the current head (the three commits between are prose).
Both hypotheses above are excluded: the runner unsets every `GIT_*` variable before the first
fixture and passes with `GIT_DIR` exported, and it has unset `GH_TOKEN` since #89 landed at 15:53
on 2026-09-01, ten hours before the tag attempt, after exactly this hook-versus-prompt divergence
was seen once before. And the runner does print a `FAIL` line naming each failing case, so the
name was in the hook's output; it was lost in the reading, which took the last lines. The one
failing case is therefore unexplained and, on current evidence, not repeatable.

**What would resolve it, narrowed.** Push the tag, signed (the two entries close together). And
have the hook re-print the `FAIL` lines after a failed repo check, so a tail of its output carries
the name and not only the count; the next unrepeatable failure is then at least recorded.

**Closed 2026-09-02 by cutting the release, and the refusal never reproduced.** The tag is
re-created signed at the head of `main` and pushed through the same machine-wide `pre-push`, which
runs the suite; `git ls-remote --tags origin v0.7.0` is the check that it landed. Between the
refusal and this push the tag was also deleted from the
checkout by something that recorded nothing (see the unsigned-tags entry), so the ref the failing
run held is gone and cannot be re-examined. **The one failing case therefore has no explanation and
never will**, which is the honest end state: it was seen once, by a hook whose output was read for
its count rather than its names, and three attempts to reproduce it (a dry-run push, the suite with
`GIT_DIR` exported, the suite plain) all passed on byte-identical code.

**What survives.** The release is cut, so the half of this entry that blocked consumers is closed.
The half that is a lesson is not: a hook that refuses with a count and no name costs the next
person the same hour. Re-printing the `FAIL` lines after a failed repo check stays queued, and is
worth more than the vanished case was.

**The shape returned the same day, with a cause this time (TK-115).** Cutting this release set
`tag.gpgSign` globally, and the next push was refused by the same hook with `393 passed, 1 failed`
while the prompt passed on the same tree. The new default reached a test fixture that neutralised
commit signing but not tag signing, so `git tag` failed into suppressed output and the fixture
measured a repository with no tags. It took minutes rather than an hour for one reason: **the
hook's output was read for the failing case's name rather than its last lines.** Two instances now
argue for the queued change, and this one is evidence that the earlier one was probably also a
fixture inheriting something, not a mystery.

**Owner:** the operator. **Status:** resolved 2026-09-02, release cut; the hook's output remains
the open half. Closure is planned in [debt-closure.md](../../plans/debt-closure.md).

## TD-016. The newest release is read from local tags, so an unpushed tag becomes a release
**Date:** 2026-09-02. **Status:** Resolved, 2026-10-23, by #174.

**Observed.** 2026-09-02. `sct audit --all --fetch` reported all seven adopted repositories as
"behind the newest release (v0.7.0)". `v0.7.0` exists on one checkout and not on the remote (see
the refused tag push, above), so no repository can vendor it and none is behind it. The newest
release is computed in `lib/common.sh` from the toolkit checkout's own tag list, and `--fetch`
does not help: a fetch refreshes remote-tracking refs and adds remote tags, and a tag that exists
only locally survives it untouched. The flag added to close TK-098 reaches the branches and not
the tags.

**Why it matters here.** It is the eighth recorded instance of the checkout-versus-repository
class (TK-033, 034, 043, 048, 049, 083, 098), in the same function family that the seventh was
fixed in, one day later. The doctrine TK-097 states, read the repository rather than the working
tree, was applied to the branch and not to the tag list beside it. Concretely, `sct update --all`
run today would tell seven owners to upgrade to a version `sct vendor` cannot fetch, and the
audit's "behind" count, which is the number a person acts on, is wrong in the direction that
creates work.

**What would resolve it.** With `--fetch`, read the newest release from the remote's tag list
rather than the local one, and report a local tag the remote lacks as unpushed rather than as a
release; without `--fetch`, say that the reading is local. One regression case: a tag present in
the toolkit checkout and absent from its remote is not named as the newest release.

**Owner:** the operator. **Status:** open as of 2026-09-02. Closure is planned in
[debt-closure.md](../../plans/debt-closure.md).

**Resolved 2026-10-23 (#174), as proposed.** With `--fetch`, `sct audit --all` fetches the toolkit's
tags, takes the newest release from `sct_remote_latest_release` (the remote's tag list), judges
every pin against that, and names a local-only tag as unpushed rather than counting it. Without
`--fetch` the summary says the release was read from this checkout's tags. `sct release` reads the
remote's tags too and refuses while a local release tag is missing from it (#172). Regression
cases: a local-only `v9.1.0` is ignored by the remote reading and reported by the audit. **Status:**
resolved.

## TD-023. `check-version-bump.sh` never judges the repository that ships it
**Date:** 2026-10-05. **Status:** Resolved, 2026-10-23, by #170.

**Observed.** 2026-09-09, and unchanged 2026-10-02. The gate that decides whether a release number
is right runs only against a throwaway fixture: `tests/run.sh:155` copies the script into a
`mktemp -d` repository and all of its assertions go through that copy (`tests/run.sh:163`). No line
points it at `$ROOT`, and no workflow invokes it. It was reachable by hand and by nothing else. The
consequence is on the record: #137 set `VERSION` to `0.7.3` when the script's own derivation from
the `v0.7.1..HEAD` range gives `0.7.2`, every gate passed, and the disagreement reached `main`
unchallenged. It was found by running the script by hand three PRs later and corrected in #140.

**Why it matters here.** This is the same shape as the unlinked-script entry above and the
vendored-drift problem 0.6.6 gates against: a gate that is tested but never applied looks exactly
like a gate that is passing. The repository's whole argument for deriving the version from the
commits instead of trusting the person cutting the release is that a number chosen by hand cannot
be checked. That argument holds only while something actually runs the derivation here.

**What would resolve it.** Invoke `bash scripts/check-version-bump.sh` against the real root, in CI
and in `tests/run.sh` alongside the fixture cases rather than instead of them. The precondition is
already met: `main` agreed with the range as of #140, so the step will not go red on an inherited
disagreement. Proposed as `.claude/efficiency/proposals.md`, EFF-2026-09-09-1, recommendation
`trial-one-unit` (advisory first, per [deprecation.md](../../deprecation.md)); unadopted as of
2026-10-02.

**Resolved 2026-10-23 (#170).** `tests/run.sh` now runs the script against `$ROOT` beside the
fixture cases, and the `gates` job runs it as "Version agrees with the range": on a pull request
with `--range origin/<base>...HEAD` and the title it will land under, otherwise against the
newest tag. It went in blocking rather than advisory, because the promotion condition in
[deprecation.md](../../deprecation.md) is an outstanding count of zero and `main` agreed with its
range at the time (0.8.0 for `v0.7.1..8b88d01`, #167); the script exits 1 on disagreement and
always has, so nothing it judges changed meaning. The same change adds the rule the 0.7.3 and
0.7.2 corrections both needed: only a `chore(release)` commit moves `VERSION`. Run on
`v0.7.1..8b88d01` it names #136, #137 and #140.

**Owner:** the operator. **Status:** resolved 2026-10-23, EFF-2026-09-09-1 adopted.

## TD-033. The outward-send and gitops-via-skills guards allowed a denied command when it was long enough: resolved
**Date:** 2026-10-23. **Status:** Resolved, 2026-10-23, by #179.

Both PreToolUse guards test the command with `printf '%s' "$cmd" | grep -qE ...` under `pipefail`. When the command is longer than a pipe holds, grep exits at its first match, the next write from `printf` dies of SIGPIPE, and the test reads as no match, so a command the guard exists to refuse is allowed. Found 2026-10-23 while removing the same pattern from `tests/run.sh` (#177).

**What the evidence says.** Verified 2026-10-23 at `4cc6ec8`, five runs each. A Slack `curl -X POST` to `chat.postMessage` followed by a 20,000-line heredoc (about 650 KB): the unmodified `hooks/no-outward-send.sh` allowed it 5 times in 5, and a copy with every `printf | grep` rewritten as a here-string denied it 5 times in 5. The same command with 2,000 lines (about 65 KB) was denied every time. A squash merge of a pull request, written as a raw forge-CLI call and followed by the same heredoc: `hooks/gitops-via-skills.sh` allowed it 5 in 5, and its here-string copy denied it 5 in 5. Neither guard prints anything when it fails open.

**Why it matters.** These are the guards that stand between a session and an outward send or an ungated merge. The threshold is high, so an ordinary command does not reach it, but a command carrying a long heredoc or a generated file does, and a guard that can be stepped around by length is not the guard the documentation describes.

**What would resolve it.** Rewrite the 33 sites in `hooks/` and the one in `lib/common.sh` (`sct_ci_gates`, reading a workflow file with `git show`) as here-strings, add a long-command case per guard in both directions, and promote the suite guard "no producer piped into grep -q" to cover `hooks/` and `lib/`. The suite prints that count on every run (34 on 2026-10-23), so the promotion can happen at zero as `docs/deprecation.md` requires.

- **Not fixed in #177.** It was scoped to the suite, `scripts/` and `gitops/`. A change to two security guards deserves its own pull request, review and changelog entry.
- **Resolved 2026-10-23 by `fix(guard): deny a refused command however long it is`**, the resolution named above in full. The 33 sites in `hooks/` and the one in `lib/common.sh` read through here-strings; `sct_ci_gates` keeps `git show`'s exit status (`body="$(git show ...)" || continue`). `hooks/test-no-outward-send.sh` sends a `gh pr comment`, a Slack post and an `osascript` Mail send, each followed by a 606,208-byte heredoc, and expects a deny, and expects the same heredoc after `echo hi` to be allowed; `tests/run.sh` does the same for `gitops-via-skills.sh` with a pull-request create, a merge and a repository create. Against the unmodified hooks the long refused cases are allowed and fail; nothing else changes. The suite guard now blocks on `hooks/` and `lib/` too, promoted at a count of zero.
- **Status:** resolved 2026-10-23.
- **Verified live 2026-10-23, after #179 merged as `229a7c1`.** Against the hooks this machine runs (`~/.claude/hooks`, which resolves to the toolkit checkout's `hooks/`, both files identical to `229a7c1`): the Slack post and the merge, each with and without a 20,000-line heredoc, were denied 5 times in 5, and the same heredoc after `ls -la` was allowed. Live only because the checkout had reached `229a7c1`; see "The live PreToolUse guards are whatever the toolkit checkout has checked out", below.

## TD-035. The outward-send guard's `send_message` collision rests on a fallback that a desktop session does not have
**Date:** 2026-10-23. **Status:** Resolved, 2026-10-23, by TK-128 (#190).

**Observed.** 2026-10-23. A session in the Claude desktop app tried to hand a follow-up brief to a session it had started, using the `SendMessage` tool. The app delivered it through the session-management connector's `send_message`, and `hooks/no-outward-send.sh` refused it at the `send_message|reply|forward)` arm with "Refused: 'send_message' sends mail". The brief reached the other session only because the operator pasted it there.

**Where.** `hooks/no-outward-send.sh`, the comment block headed "THE COLLISION, AND THE CHOICE MADE ABOUT IT", and the `send_message|reply|forward)` arm of the tool-name switch. The comment records the over-deny as deliberate, on the premise that "the Agent tool's SendMessage is still available" as a route to a peer agent.

**Why it matters.** The decision may well be right: denying on the suffix alone is what keeps the guard working when a connector's server id changes, and under-denying costs a message nobody approved. But its premise does not hold for desktop sessions. There, `SendMessage` to another session is that same connector tool, so what the comment counts as one lost route is every route between sessions. The message also tells the session it was sending mail, which it was not, so a session reading it cannot tell a blocked peer message from a blocked email.

**What would resolve it.** The operator decides between two options. (a) Keep the deny and correct the record: the comment says peer sessions cannot message each other here and that a follow-up goes through the operator, and the refusal says so too. (b) Allow the session-management connector's `send_message` by an exact, stable tool name, if one exists that is not a rotating server id, with a test in both directions, as the header of `tests/run.sh` asks of every guard.

- **Resolved 2026-10-23 by TK-128, option (b) narrowed.** The app's tool name is fixed, not a server hash, so the guard now allows `mcp__ccd_session_mgmt__send_message` by that exact full name, and only to a session named by a whole `local_<uuid>` id. Every other `send_message` stays denied. The header no longer claims `SendMessage` as a fallback, and the mail refusal names the exception. The operator accepted the residual risk of Remote Control mirroring a delivered message to claude.ai.
- **Owner:** the operator: this is a decision about a security control. **Status:** resolved 2026-10-23.
