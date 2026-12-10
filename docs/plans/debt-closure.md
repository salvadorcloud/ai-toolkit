# Closing the open inherited debt

**Status: planned, not built.** Written 2026-09-02 after every open entry in
[inherited-debt.md](inherited-debt.md) was re-verified against the live machine, the live fleet
and the current head. That verification is recorded on each entry; this file is the order in
which the gaps close, who closes each one, and how to tell that it closed.

## What was found

Twelve entries were open before the check. After it: one is resolved (TK-022, the dotfiles
working tree is clean), one claim was withdrawn as wrong (the account-management gap is one
command, not three), one hypothesis was excluded twice over (the tag refusal reproduces on
neither of its two proposed causes and does not reproduce at all today), and one new entry was
added (the audit names an unpushed local tag as the newest release). Every other entry is still
true as written.

The entries group by who can close them. Six are the toolkit's to fix in code and prose and land
through pull requests. Three are the operator's, because they are a key operation, a credential
rotation, or a per-repository choice. Two need a decision before any code, and one is open with
no known cause and a probe proposed to find it.

## Goals

- **G1. The next release is verifiable.** A release tag that does not verify must not be
  pushable, and the release that is currently uncut (`v0.7.0`) is cut signed. Traces to the
  signed-commit posture in the gitops tiers and to the queued signed-tags row.
- **G2. A gate that exists is reachable.** A script shipped by the toolkit is invocable through
  the machine-wide path the day it lands, or the machine says it is not. Traces to the
  vendored-drift doctrine (0.6.6) applied one level up.
- **G3. A fleet reading describes the fleet.** The newest release, the behind count and the
  gates column are read from the repository, never from this checkout. Traces to TK-097.
- **G4. A refusal names its cause.** A hook that refuses says which case failed, and a guard that
  denies describes what actually happened. Traces to the fail-loud rule in `lib/common.sh`.
- **G5. No forge operation is ungated.** Account-management commands join the pinned-or-gated
  set. Traces to TK-082 and TK-104.
- **G6. A skill's verdict is true.** `sc-land-pr` says what it deleted. Traces to the docs
  standard's rule that a status line is a claim.

## Order of work

Cheap and high-value first. Each item names its owner, the entry it closes, and the change.

### 1. Cut 0.7.0 signed, and make unsigned tags unpushable (G1, G4)

Owner: the operator for the tag, the toolkit for the gate. Closes two entries: the unsigned
tags, and the refused tag push.

- Operator, three commands, in this order. Delete the local `v0.7.0` (it is on no remote, so this
  discards nothing anyone holds), re-create it with `git tag -s` on `604dabb`, and push it. Set
  `tag.gpgSign` to true in global git config first, so the default path signs from now on. The
  dry-run push on 2026-09-02 shows the hook passes on this tree; if the real push is refused,
  keep the whole output, because the failing case's name is in it.
- `v0.6.13` is published unsigned and pinned by at least one consumer. Leave it. Adding a signed
  tag beside it or re-creating it is a consumer-facing change and this plan does not make it; the
  entry stays open on that tag alone, and closes when the operator decides.
- Toolkit: in the machine-wide `pre-push`, for every ref under `refs/tags/` in the push, require
  an annotated tag whose object verifies with `git verify-tag`; a lightweight tag or an unsigned
  annotated one is refused with the tag name and the fix (`git tag -s`). One test case each:
  signed passes, unsigned refused, lightweight refused.
- Toolkit: when the repo check fails, the hook re-prints every line matching `FAIL` after the
  count, so a tail of the output carries the name.

### 2. `sct doctor` reports unlinked toolkit items (G2)

Owner: the toolkit. Closes the installer entry.

- For each merged directory the installer manages (`scripts`, `hooks`, `lib`, `gitops`,
  `schemas`, `skills`, `agents`, `config`), compare the toolkit's items against the links in the
  Claude home and print each item with no link, then one line saying to run `install.sh`. Count
  it as degraded, not missing: the toolkit still runs from its checkout, it is the machine-wide
  path that lags.
- Consider making the installer's per-item link step the shared implementation, so the doctor
  and the installer cannot disagree about what "linked" means.
- One test case: with a scratch Claude home holding all links but one, `sct doctor` names the
  missing one; with all present, it says nothing about links.

### 3. Read the newest release from the remote (G3)

Owner: the toolkit. Closes the new local-tags entry and corrects the fleet audit's behind count.

- `sct_latest_release` takes the remote's tag list when the caller has asked for fresh state
  (`--fetch`), reading it with `git ls-remote --tags --refs`, and falls back to local tags with a
  note that the reading is local when it has not. A local tag the remote lacks is reported once,
  as unpushed, on its own line, in the same shape TK-097 uses for a working tree that disagrees
  with its default branch.
- One test case: a scratch toolkit checkout with a tag the scratch remote does not have is not
  behind that tag, and the audit output names the tag as unpushed.

### 4. Gate `gh auth refresh` (G5)

Owner: the toolkit. Closes the account-management entry as narrowed.

- In `hooks/gitops-via-skills.sh`, the `gh auth` exemption narrows to `token`, `status`, `login`,
  and to `switch` and `logout` when `--user` is present. `auth refresh`, and `switch` or `logout`
  without `--user`, go through the same comparison every other `gh` call already gets: the
  repository's declared identity against the active account in the hosts file, deny on mismatch,
  with a message that gives the one-line hand guard the entry records (`gh api user` first).
  Outside a repository that declares an identity there is nothing to compare, so the call passes,
  and the message on the deny says that a pin cannot protect a command that rewrites the pin.
- Test cases: `auth refresh` in a repository declaring the active account passes; declaring the
  other account is denied and the denial names both; `auth token --user` is still exempt;
  `auth switch --user x` passes and bare `auth switch` is compared.

### 5. `sc-land-pr` verifies the remote branch and says what it deleted (G6)

Owner: the toolkit. Closes the land-pr entry.

- Section 4 of the skill gains a step after the merge: `git ls-remote --exit-code --heads origin
  <branch>`; when the branch is present, delete it explicitly through the API, independent of
  whether the local delete worked. A local branch held by another worktree is reported as held,
  naming the worktree, and is not a failure. The verdict line carries what was actually deleted:
  remote gone or still present, local deleted or held.
- The regression case stays a documented procedure in the skill until the skill has a script:
  branch checked out in a second worktree, merged, remote gone, local reported as held.

### 6. Drop the backtick anchor from the forge guard (G4)

Owner: the toolkit. Closes the false-positive entry.

- Remove the backtick from the three anchor sets in `hooks/gitops-via-skills.sh`; keep `$(`.
  Record the reasoning as a decision, because it narrows a guard: a code span and a command
  substitution are the same bytes, the guard's charter is to stop the accidental bypass and not
  the deliberate one, and no skill invokes `gh` through backtick substitution.
- Test cases: a Bash heredoc quoting a guarded command inside a Markdown code span passes; the
  same command inside `$(` is still denied; the plain invocation is still denied.

### 7. Decide the lockfile's canonical identifier

Owner: a decision entry, then possibly nothing. Closes the two-identifiers entry.

Recommendation: `version:` keeps the describe string, because TK-069's reason stands (the bare
version would name a tag holding different code), and `commit:` is the identity every comparison
uses, which TK-107 already made true for `--check`. A consumer that refuses any `version:` that is
not an exact release is thereby choosing to vendor only at tags, and the decision entry says so
in those words so the composition is a recorded choice rather than an accident. The alternative,
bare version plus commit, re-opens TK-069 for no gain that the commit field does not already
give. No code changes under the recommendation; the schema's description already documents the
describe form.

### 8. Offer a gates workflow at adoption

Owner: the toolkit for the template, the operator per repository for whether to adopt it. Closes
the execution-coverage entry one repository at a time.

- `sct vendor` gains a flag that writes a minimal workflow running the vendored gates from
  `.claude/toolkit`, modelled on the `toolkit-gates` job that `book-builder` already runs, with
  SHA-pinned actions. The audit's gates column is the measure: each repository that adopts it
  moves to `ci gates`. For `salvador-cloud-site`, CI exists, so the offer is a job to add to it.
- This is not a fleet-wide push. Each repository's owner decides, and the audit reports the state
  either way.

### 9. Find what moves the active forge account

Owner: the operator. Does not close TK-082; finds its cause.

- Make the gh hosts file read-only for a working day. The next writer fails with a permission
  error instead of silently succeeding, and a tool that wanted to switch accounts will usually
  say so in its own output. Revert the permission afterwards. If the file is never written, the
  mover is something that rewrites it through a rename, and the next probe is a file watcher.
- If found, the fix belongs to whatever moved it, and this repository's gates stay as they are.

### 10. Rotate the four exposed credentials (TK-014)

Owner: the operator. Closes nothing in this repository; recorded here so the order is complete.
Rotation on the live services, then the registry entries move off `pending-migration`. The
toolkit reports the count and never performs the rotation.

## What this plan does not do

- It does not re-sign or replace `v0.6.13`. That tag is vendored against and the choice is the
  operator's.
- It does not sweep the dotfiles repository; the entry that asked for that is resolved by a clean
  working tree.
- It does not touch TK-019's stale inventories, which are labelled historical in the entry and
  live in another repository.
- It does not add a workflow to any consuming repository. Item 8 offers one.

## Success criteria

Each is falsifiable, and carries the command where one exists. Run from the toolkit checkout
unless the item says otherwise.

- **Release cut signed.** `git ls-remote --tags origin v0.7.0` prints one ref, and `git tag -v
  v0.7.0` reports a good signature. `git config --global tag.gpgSign` prints `true`.
- **Unsigned tags refused.** `bash tests/run.sh` carries three cases for the tag check in
  `pre-push`, and a dry-run push of a lightweight tag to a scratch remote is refused naming the
  tag.
- **Refusals name the case.** With a repo check that fails one case, the hook's last five lines
  of output include the `FAIL` line for that case.
- **Unlinked items reported.** Remove one link under the Claude home's `scripts` directory;
  `sct doctor` names the script and exits non-zero or reports degraded, per the doctor's existing
  convention; re-run `install.sh` and it no longer does.
- **Newest release is the remote's.** With a tag present locally and absent on the remote,
  `sct audit --all --fetch` does not name it as the newest release and reports it as unpushed.
  Today this criterion fails; that is the point of writing it.
- **Account refresh gated.** From a repository declaring the account that is not active, a Bash
  tool call invoking `gh auth refresh` is denied by the PreToolUse hook and the denial names both
  accounts; `gh auth token --user` in the same repository is not denied.
- **Land-pr verdict true.** After landing a pull request whose branch is held by a second
  worktree, `git ls-remote --heads origin <branch>` prints nothing and the verdict line says the
  local branch is held, naming the worktree.
- **Guard documents itself.** A Bash heredoc writing a Markdown code span containing `gh pr
  create` to a file passes the hook, and the test suite carries that case beside the two that
  still deny.
- **Lockfile identifier decided.** A decision entry in `docs/decisions/log.md` names the canonical
  identifier and the meaning of a consumer refusing non-release versions, and the two-identifiers
  entry in the debt register points to it.
- **Coverage moves only by choice.** For every repository that adopts the offered workflow,
  `sct audit --all --fetch` shows `ci gates`; for every one that declines, the column is unchanged
  and the audit still warns.
- **Each closed entry stays in the register**, marked resolved with what resolved it, per the
  register's own first rule.
