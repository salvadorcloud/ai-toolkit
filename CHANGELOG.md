# Changelog

Semantic versioning. Every entry says what a consuming repository must do on upgrade, because
the fleet sweep (TK-008) bumps versions autonomously and an upgrade nobody can describe is an
upgrade nobody can review.

Format: `### <version> - <date>` then **Added / Changed / Removed / Upgrade action**.

## Unreleased

### 0.9.6 - 2026-12-10

**Fixed.** `sc-nda-check` explains recoverable figures and improvised descriptors with invented
examples. The examples it carried were not invented, and a figure the skill treats as a blocker
on every public surface cannot illustrate that rule in a published tree.

**Upgrade action:** none; the skill is linked from the toolkit checkout. A repository that
vendored the skill refreshes its copy.

### 0.9.5 - 2026-12-10

**Changed.** The public-readiness gate derives its token list from a disclosure registry keyed
by entity. It read a list of `- id:` items, so on the shape `sc-nda-check` reads it took the ids
of consent artefacts and no entity's name. It now takes each entity's id, `name` and inline
`brands`, leaves out names under four characters because matching is by substring, and keeps the
spaces inside a token, where it used to remove them and so never found a name of two words.

**Upgrade action:** run `bash scripts/check-public-ready.sh --strict` in each public-tier
repository after upgrading. The derived list now holds real names, so the gate may block files it
used to pass. A name under four characters is not derived: list it in
`config/sensitive-tokens.txt` if it must be scanned.

**Changed.** The instance templates match what the tooling reads. The four facts templates show
the registry keyed by entity with `surfaces.<surface>.naming`, per-engagement obligations with
`naming_verdict` and `tracked_exceptions`, verbatim references with `text` and `grants`, and
claims with `provenance`, `action` and `public_range`. `gitops-tiers.json.example` no longer
ships `personal_dir_exempt` or a blanket exemption for a personal directory, the rule abolished
on 2026-08-27. **Added:** `config/lenses.md.example` and `config/sensitive-tokens.txt.example`;
the explicit token list is declared in the instance manifest and ignored.

**Upgrade action:** an instance built from the old facts templates is not read by `sc-nda-check`:
compare each file with its new template and move it to that shape. Remove `personal_dir_exempt`
and any directory-wide entry from `exempt` in a tier registry copied from the old template, and
record each exemption with `sct exempt`.

**Changed.** The instance manifest names the instance-bound audit skill
`skills/sc-engagement-boundary-audit`, and declares three instance-bound secret-file skills.

**Upgrade action:** an overlay that tracks the audit skill under another name renames it, or
`scripts/check-boundary.sh` blocks. No action for a repository without an overlay.

**Fixed.** This repository's `secrets` job installs the gitleaks binary, pinned by version and
verified by SHA-256, in place of `gitleaks/gitleaks-action`, which needs a paid licence key on an
organisation-owned repository and fails closed without one. Two placeholder findings in history
are pinned by fingerprint in `.gitleaksignore`. **Upgrade action:** none; the workflow is this
repository's own.

**Changed.** The tree no longer names an engagement, its repositories or the account used for it.
**Upgrade action:** none.

**Fixed.** `sct ci-local` stands in for `actions/setup-python` instead of skipping it. A workflow
step `pip install ...` after that action failed locally with `pip: command not found` (exit 127),
because a runner gets pip from the action and a macOS shell has none (an interactive `pip` alias
does not reach `bash -c`). Switching the workflow to `python3 -m pip` would not have helped: a
Homebrew Python refuses installs under PEP 668. The runner now creates a fresh venv from this
machine's python3, puts it first on PATH for the rest of that job only, and records the step
`LOCAL` with the version used and the version the workflow asks for. It is never recorded PASS.
Found landing a pull request in another repository on 2026-10-30.

**Upgrade action:** none; `sct` runs from the toolkit checkout. The runner that replaces this one
(`sct ci --local`, below) carries the same stand-in and records it `local`.

**Fixed.** `sc-publish-gov-doc` names the Atlassian connector's current Confluence tools. It
called `createConfluencePage`, `updateConfluencePage`, `searchConfluenceUsingCql` and
`getConfluencePage`, which the connector renamed to `createConfluenceContent`,
`updateConfluenceContent`, `searchConfluence` and `getConfluenceContent`. The guard had followed
the rename in 0.9.0 and the skill had not, so a declared session could not publish through it. The
skill now creates with `contentType: page` and a folder `parent`, reads the page for its
`snapshotToken` before every update, reads the connector's format guide before the first write,
and never passes `ownerId` or `private`. It also says a host's `permissions.deny` must not name the
two write tools, because a deny there overrides the declaration: one consuming repository closed
its declared route that way on 2026-10-23 by following the 0.9.0 upgrade action literally. The
converter's Page Properties markup is not yet proven on the renamed tools.

**Upgrade action:** none to vendor; the skill is linked from the toolkit checkout. A repository
that mirrored `createConfluenceContent` or `updateConfluenceContent` into `permissions.deny` and
publishes through this skill removes those two entries.

**Changed.** `sct ci --local` replaces `sct ci-local` and runs the workflow as hosted CI would,
not in the caller's checkout (TK-132). Each job runs in its own fresh clone of the commit being
judged, under an empty HOME, with the pinned `.venv` first on PATH and a local bare repository as
`origin`. Public readiness gets the locally derived token list as `SENSITIVE_TOKENS`, so it runs
`--strict`, and the run refuses to start without a list. `run:` steps use GitHub's
`-eo pipefail`. Each step prints `pass`, `FAIL` or `skip`, and a skip never counts as a pass. An
action other than checkout and gitleaks, a condition it cannot evaluate, and an expression it
does not know now FAIL, where `ci-local` recorded the action as `SKIPPED` and passed.
`actions/setup-python` is the third action it reproduces: a fresh venv for that job, recorded
`local` and never counted as a pass. A `gitleaks/gitleaks-action` step runs as `gitleaks detect`
over the pull request's commits. It takes a `<ref>`, judges the commit
rather than refusing uncommitted changes, and no longer strips `--depth` from the workflow's own
fetches. `scripts/check-public-ready.sh` gains `--emit-tokens FILE`.

**Changed.** `sc-land-pr` section 2a needs the operator's explicit override for each pull request
before a local record stands in for checks GitHub refused to start, and the merge commit body
quotes the override with the record (TK-132).

**Deprecated.** `sct ci-local`. It keeps working, runs `sct ci --local`, and warns. Removal: the
first minor release after the first minor release that carries this entry, whose number the
release that carries it writes in here. **Upgrade action:** call `sct ci --local` instead.

**Upgrade action:** none beyond the line above. A record written by `ci-local` before this
release uses the old line labels and is not accepted under the new section 2a.

### 0.9.4 - 2026-10-23

**Deprecated.** `scripts/check-decision-ids.sh`. It judges the live decision log only;
`scripts/check-registers.sh` judges ids across the log and its archive (C3) and replaces it at its
flip. It keeps working and prints a warning naming its replacement. Removal: **0.11.0**, the first
minor release after the first minor release that carries this entry. This entry first ships in
0.9.4, a patch release, so 0.10.0 is the first minor release to carry it. **Upgrade action:** a
repository that runs it directly should switch to `scripts/check-registers.sh` once it declares
registers. (TK-130, #191)

**Added.** `sct ci-local` runs a repository's GitHub workflow on this machine, step by step, as
a pull request would, and records the result for the exact head commit under the git common
directory (`sct-ci-local/<sha>.txt`). It reads the workflow file itself rather than a copy of its
commands, applies its `env:` and `if:` conditions, substitutes the `${{ }}` expressions a pull
request sees, runs the gitleaks action as `gitleaks git` over the PR's commits, and records any
other `uses:` step as `SKIPPED`. It refuses uncommitted changes and a head its base has moved
past. On 2026-10-23 the account's Actions budget ran out and GitHub refused to start any job. (#194)

**Changed.** `sc-land-pr` section 2a: when GitHub refused to start a PR's jobs (a budget or
billing refusal, no steps run), a passing `sct ci-local` record for the PR's current head stands
in for those checks, and the squash commit carries the record. A check that started and failed
is never replaced, and every other readiness rule still holds. The route ends by itself once
GitHub runs jobs again (TK-131). (#194)

**Upgrade action:** none. A repository picks `sct ci-local` up from the installed toolkit; the
skill change applies wherever `sc-land-pr` runs.

### 0.9.3 - 2026-10-23

**Changed.** The outward-send guard lets a desktop session message another of the operator's
sessions (TK-128). `hooks/no-outward-send.sh` allows the Claude desktop app's
`mcp__ccd_session_mgmt__send_message`, which `SendMessage` goes through there, when the whole
tool name equals that string and `session_id` is a whole `local_<uuid>`. Until now the
`send_message` suffix rule denied it as mail, which cut every route between desktop sessions. The
suffix rule is not widened: `send_message` from a mail or any other connector, lookalike names,
and a short name, `"parent"` or any other id form stay denied. The mail refusal now names the
exception. Residual risk, accepted by the operator: a session with Remote Control on mirrors a
delivered message to the operator's own claude.ai account. (#190)

**Upgrade action.** None in a consuming repository. The guard runs from the toolkit checkout
that `~/.claude/hooks` links to, so it takes effect once that checkout is on a `main` that has
this change.

**Fixed.** `sct registers sync` keeps the plan's promise that moving is not deleting and that a
moved entry is copied verbatim. A Built plan whose name matched an archived plan overwrote it,
and `check --strict` still passed because the id survived; `sync` now checks every files-register
target before its first write and refuses, exit 2, naming both paths, so a refusal leaves the tree
as it was. Link rewriting skipped fenced blocks but not inline code spans, so a quoted link was
rewritten when its entry moved; links inside a code span are now left alone. `check` judges a live
path as tracked against the index only, and skips a host's vendored `.claude/toolkit/`. The
blocking fixtures assert the check id or its message, not only the exit code. (#188)

**Upgrade action:** none. A repository that declares `registers` picks the fix up on its next
vendor; until then, review a `sync` diff for a replaced archive file before committing it.

**Fixed (security).** `sct adopt` no longer copies a repository's `.env` or `.env.local` into its
adoption worktree. It did so on every run so the repository's own hooks could start their
container, and in the salvador-cloud site repository those files hold Cloudflare, Resend,
database and state-bucket credentials. Adopt now applies the sweep's rule, and both share one
helper in `lib/common.sh` (`sct_env_from_template`): when the name is absent from the worktree,
ignored by the repository, and has a tracked, regular `<name>.example`, the template is copied to
that name and the run says so. The checkout's file is never copied or linked, a name the
repository does not ignore is never made, and a dangling link at the name is left alone. A hook
that needs the real values now refuses the adoption commit, and adopt reports it as `FAILED`.
`--in-place` is kept, but its stated reason no longer holds for the site, whose hook mounts its
git common directory since 2026-10-14, so the site adopts from a worktree (TK-129, narrowing
TK-061). (#189)

**Upgrade action:** none for consuming repositories. On a machine that ran `sct adopt` before
this release, look for a `<repo>--adopt-<version>` directory left beside a repository by an
interrupted run, and delete it: it may hold a copy of that repository's `.env`. Adopting the site
no longer needs `--in-place`.

### 0.9.2 - 2026-10-23

**Added.** Registers hold only open work, step 2 of `docs/plans/live-registers-and-archives.md`.
A register is a file or directory whose entries carry an id and a status: the decision log, the
debt register, the work queue and the plans directory here. Each is a pair, a live file holding
live statuses and an archive under the docs root holding terminal ones. (#184)

- `scripts/registers.py`, one module with three modes. `check` judges grammar, placement, id
  uniqueness across the pair, citations, preservation against the base, the archive banner and
  the indexes; `sync` moves every closed entry to its archive, recomputes its relative links,
  regenerates the indexes and never changes a status word; `status` prints one line per
  register. It needs pyyaml only when the profile declares `registers`.
- `scripts/check-registers.sh`, the wrapper the suite and CI run. Advisory without `--strict`:
  findings are reported and counted as the outstanding count, and the exit is 0. An unreadable
  declaration, an untracked live path, or a register that parses to nothing exits 2 in every mode.
- `sct registers check|sync|status`, a thin alias for people.
- The profile keys `registers` and `archive_index`, typed in `schemas/repo-profile.schema.json`;
  the module validates each register's body. This repository declares its four registers, and
  the CI step "Registers hold only open work" runs the check, advisory, on every run.
- `sct audit` resolves each declared live path, and `sct init` writes the default registers
  block commented out.

**Changed.** `scripts/check-plan-structure.sh` skips the live paths of declared `sections` and
`rows` registers, so the debt register and the work queue are no longer counted as plans; its
inherited backlog here is one plan. `scripts/check-doc-claims.py` exempts the archive directory
by prefix, beside the decision log and this file. The hardcoding linter's path exemption and the
public-readiness attribution exemption gain the archive's plans and decisions directories, the
same entries in their new place. `scripts/check-single-source.sh` treats register paths as owned
by the profile. The style gate blocks on the archive directory, and the docs sync excludes it
from naming checks. `scripts/check-decision-ids.sh` is documented as deprecated in favour of the
pair-wide gate; it is unchanged and still runs.

**Upgrade action:** none until a repository declares registers; re-vendor to receive it. A
repository with no `registers` key gets one line and exit 0 from the new gate, and the changed
gates behave as before.

**Fixed.** `sct sweep --prepare` prepares each update branch in a worktree beside the repository,
`<repo>--toolkit-<version>`, cut from its default branch after a fetch, and never moves the
repository's own checkout. It used to switch the checkout onto the update branch and leave it
there, so a session working in it would go on committing to the update branch; one was running in
a client repository when this was found. The pin and the vendor profile are now read from the
default branch's lockfile, and the profile is kept: the sweep vendored `gates` whatever the
repository pinned, which would have removed a `full` repository's skills and agents. A dirty
checkout is no longer a reason to skip. (#183)

**Upgrade action:** none for consuming repositories. A swept repository's update branch is now in
the sibling worktree the sweep names; open its pull request from there, then remove the worktree.

**Fixed.** `sct sweep --prepare` commits in a repository whose hooks run in a container. The
0.9.1 sweep left the salvador-cloud site repository's update uncommitted: its pre-commit runs
through docker compose, the compose file declares `env_file: .env`, and `.env` is ignored, so it
exists only in the main checkout and compose refused to start in the worktree. When the worktree
lacks `.env` (or `.env.local`), the repository ignores that name, and a `.env.example` (or
`.env.local.example`) is tracked, the sweep now copies the template to that name in the worktree,
as the repository's own setup does for a fresh clone. The checkout's `.env` holds secrets and is
never copied or linked; a name the repository does not ignore is never made. An in-place mode like
`sct adopt --in-place` was not added: it moves a checkout a session may be working in, which the
worktree change above exists to prevent. The sweep also no longer warns "no default branch to
prepare from" for a registry repository that is not adopted (url-savior, which has no commits). (#186)

**Upgrade action:** none for consuming repositories. A worktree a 0.9.1 sweep left uncommitted,
such as `site--toolkit-0.9.1`, is skipped by the next sweep because it exists. Finish it in place
(`cp .env.example .env`, then commit) or remove the worktree and its `chore/toolkit-0.9.1` branch
and sweep again.

### 0.9.1 - 2026-10-23

**Fixed (security).** `hooks/no-outward-send.sh` and `hooks/gitops-via-skills.sh` deny a
refused command however long it is. Both tested the command with `printf '%s' "$cmd" | grep -q`
under `pipefail`; once the command outgrew a pipe, grep exited at its first match, `printf`'s
next write died of SIGPIPE, and the test read as no match. A Slack post or a raw pull-request
merge followed by a heredoc of about 650 KB was allowed 5 times in 5, silently. Every such test
in `hooks/` now reads through a here-string, as does `sct_ci_gates` in `lib/common.sh`, and long
commands are tested in both directions for each guard. The suite guard "no producer piped into
grep -q" now blocks on `hooks/` and `lib/` as well, promoted at a count of zero
(`docs/deprecation.md`). (#179)

**Upgrade action:** take the fix on the next `sct vendor` or `install.sh`. Until then a long
enough command can step around either guard, so a consumer still on an older copy should not
rely on them for commands that carry a long heredoc or a generated file.

**Fixed.** Nothing in `tests/run.sh`, `scripts/` or `gitops/` pipes a producer into `grep -q`
any more. Under `pipefail`, grep's exit at its first match kills the producer's next write with
SIGPIPE and the pipeline reads as no match. In the suite that failed passing cases at random:
PR #170's first CI run failed "an unknown key passed" with `printf: write error: Broken pipe`,
and a re-run passed. The 79 suite lines and 12 lines in five scripts and four gitops files now
read through a here-string, with the same patterns and labels. Two of the twelve read input that
can be long: `check-doc-sync.sh` piped `git diff` into its `name:`/`description:` test, and
`check-hardcoding.sh` matched a line against the list of added files. A command whose exit status
pipefail used to check as well still has it checked. (#177)

**Added.** A suite guard, "no producer piped into grep -q", tested in both directions. It blocks
on `tests/run.sh`, `scripts/` and `gitops/`, where the count is zero. In `hooks/` and `lib/` it
prints the count on every run without failing (34 today) until those are fixed and the guard is
promoted (`docs/deprecation.md`). (#177)

**Upgrade action:** none. The guard runs in this repository's suite only. A vendored copy picks
up the `scripts/` and `gitops/` fixes on its next vendor.

### 0.9.0 - 2026-10-23

This release carries everything since `v0.8.0`, the first cut with `sct release`. The breaking
change is #173: `sct vendor` now vendors the newest release tag's own tree by default, and
`--unreleased` vendors the toolkit checkout on purpose. #168's notes had been filed under 0.8.0,
but it merged after the 0.8.0 release commit and is not in `v0.8.0`, so they are here.

**Fixed.** `no-outward-send.sh` allowed every Atlassian MCP write tool the connector has renamed
or added since the case table was written, to every session, declared or not. The guard matches
the tool-name suffix against the names it was written for, and a renamed tool is a name it has
never heard of, which it passes through. Found on 2026-10-23 by feeding the hook synthetic
payloads for the connector's live tool list. Each is now denied in the same branch as its old
spelling, and the old spellings are kept because the connector may present either (#168):

- `createConfluenceContent`, `updateConfluenceContent` (the old `createConfluencePage` /
  `updateConfluencePage`): denied unless `SCT_VIA=sc-publish-gov-doc`, exactly as the Page names
  are. These two tools reach more than a document (whiteboards, databases, folders, and an
  ownership transfer through `ownerId`), and the declaration is given plain parity with the Page
  names regardless: a declared session reaches that wider surface through them. The header
  records the decision.
- `addOrEditJiraIssueWorklog` (old `addWorklogToJiraIssue`), `createJiraIssueLink` (old
  `createIssueLink`), `createJiraIssueRemoteIssueLink`, `uploadAttachmentToJiraIssue`,
  `watchJiraIssue`, `editJiraEntityProperty`, `convertJiraIssueHierarchy`: denied to every
  session, declared or not, and not opened by the `sc-register-operator` declaration, matching
  the header's "what it does not open" list, which now names them.
- `addGraphContext` (old `addTeamworkGraphContext`): denied with the catalogue writes.

`addOrEditJiraIssueComment` was already handled (append allowed under the register-operator
declaration, `commentId` denied) and is now asserted undeclared and under the governance grant
as well. `hooks/test-no-outward-send.sh` gains a case per new name, the Confluence declared
allowances, and the connector's current read tools as allowances.

**Upgrade action:** re-vendor the guard (`sct vendor`) in every consuming repository, and mirror
the new names into that repository's `permissions.deny` second layer in `.claude/settings.json`,
which is independent of the hook and does not update itself: `createConfluenceContent`,
`updateConfluenceContent`, `addOrEditJiraIssueWorklog`, `createJiraIssueLink`,
`createJiraIssueRemoteIssueLink`, `uploadAttachmentToJiraIssue`, `watchJiraIssue`,
`editJiraEntityProperty`, `convertJiraIssueHierarchy`, `addGraphContext`. A repository that
publishes governance documents through the connector now needs the declaration for
`createConfluenceContent` / `updateConfluenceContent` as it already did for the Page names, and
should not mirror those two into a deny rule it expects the declared route to pass.

**Changed.** `scripts/check-version-bump.sh` now judges this repository, not only a fixture:
`tests/run.sh` runs it against the real root and the `gates` job runs it on every push and pull
request. With `--range` it also refuses a `VERSION` change made by anything but a
`chore(release)` commit, and with `--subject` one that would land under another title. #136 and
#137 each moved `VERSION` inside a feature pull request, and #140 had to correct it. (#170)

**Upgrade action:** none for consuming repositories. The vendored copy keeps its old behaviour
without the new flags. In this repository, `VERSION` moves only in a release pull request
titled `chore(release): <version>`.

**Added.** `sct release` cuts a release whose number nobody chooses. Without flags it derives the
next version from the commits since the newest tag on the remote, and prepares
`chore/release-<version>` with `VERSION` set and the `Unreleased` notes headed
`### <version> - <date>`, as one `chore(release)` commit. It pushes nothing, and refuses on a
dirty tree, empty notes, a merged release still untagged, or a local release tag the remote
lacks. `sct release --tag`, after that pull request merges, signs `v<version>` on the commit
that set `VERSION` (not the branch head), verifies it, and pushes that tag alone.
`check-version-bump.sh --print-next [--ref <ref>]` is where the number comes from, so the release
and the gate cannot derive it two ways. (#172)

**Upgrade action:** none for consuming repositories. To release this repository: `sct release`,
open the pull request with `sc-open-pr`, merge it, then `sct release --tag`.

**Fixed.** `check-version-bump.sh` never saw a `BREAKING CHANGE:` footer in a long range. It piped
`git log --format=%B` into `grep -q`, and under `pipefail` grep's early exit killed `git log` with
SIGPIPE, so the pipeline read as no match: on `v0.7.1..8b88d01` it missed #152's footer 20 times
in 20, and only the `!` in that subject made the range breaking. It now reads the log through a
here-string. (#172)

**Upgrade action:** none. A vendored copy picks the fix up on its next vendor; until then it still
derives a breaking range correctly whenever the subject carries `!`.

**Changed (breaking).** A pin names a release (TK-126). `sct vendor` now vendors the newest
release tag's tree, read with `git archive`, whatever the toolkit checkout is on, and the
lockfile records the bare version, that tag's commit and a new `channel: release`. `--unreleased`
(or `SCT_VENDOR_FROM=checkout`) vendors the checkout as before and records its `git describe` with
`channel: unreleased`. With no release tag, `sct vendor` refuses and writes nothing. `sct update`
and `update --all` judge staleness against the newest release instead of `VERSION`; the sweep and
adoption name branches and commits from the version they vendor, and `sweep --prepare` refuses
`SCT_VENDOR_FROM=checkout`. Before this, a sweep committed "update to 0.7.1" into four
repositories whose lockfiles recorded unreleased code. (#173)

**Upgrade action:** nothing to edit. In a repository pinned to a describe string
(`v0.7.1-7-g4197f8f`), the next `sct vendor` moves it to the newest release and adds `channel:`;
`sct update` and the sweep do the same once a release newer than the pin's base exists. A
repository that wants to stay on unreleased code runs `sct vendor --unreleased` and commits the
`channel: unreleased` pin on purpose.

**Fixed.** The newest release is read from the toolkit, and from its remote when asked.
`sct_home_git` clears `GIT_DIR` and its relatives for every git call against the toolkit checkout,
so a push from a linked worktree no longer reads the pushed repository's tags and switches the
vendored-drift gate off. `sct audit --all --fetch` takes the newest release from the remote's tag
list and names a local-only tag as unpushed; without `--fetch` its summary says the reading is
this checkout's. `sct_pin_state` answers `unmerged <sha>` for a describe pin whose commit is not on
the toolkit's default branch, which used to read as `current+N`; pre-push says so and still
verifies the copy. The hook's fallback names the failed release lookup instead of blaming the pin.
(#174)

**Upgrade action:** none. A repository pinned to a feature-branch commit now reads `unmerged` in
`sct audit --all`; `sct vendor` moves it to the newest release.

**Added.** `sct release --status` says whether a release is owed (TK-127, superseding TK-064's
pause). A release is due once the default branch carries an unreleased `feat`, `fix`, `perf`,
`refactor`, `revert` or `build` commit, or anything breaking, and overdue when the oldest such
change is older than `--due-days` (default 7) or when `VERSION` names a release with no tag. It
reads the range offline. `--annotate` emits a GitHub warning, and `--strict` exits 1 when overdue.
The `gates` job runs it on pushes to `main` and on the weekly schedule, advisory. After `v0.7.1`,
seven weeks and eleven features passed with nothing released and nothing saying so. (#175)

**Upgrade action:** none. Advisory in this repository's CI; consuming repositories are unaffected.

### 0.8.0 - 2026-10-23

This release carries everything since `v0.7.1`. It folds in the 0.7.2 notes (#140), which were
written and never tagged: `scripts/check-version-bump.sh` derives the number from the range, and the
range holds a breaking change, #152, so the number is 0.8.0 and not 0.7.2. The breaking change: a
declared scanner location that points at nothing now refuses a push on both tiers, where a guessed
path used to be tried instead. Entries stay in the order they happened.

**Added.** `no-outward-send.sh` now denies the Atlassian MCP write surface. The guard already
denied `acli jira workitem comment|transition|assign|create|edit|delete` in its shell layer, and
the Atlassian MCP server reaches the same tracker with the same authority over a transport that
layer cannot see: the tool-name layer matched none of its names, because `addCommentToJiraIssue`
is not `reply` and `transitionJiraIssue` is not `send_message`. So the tracker rule was intact and
the control was half-present, which is the state this guard's own header names as the worst one. (#136)

Denied: `createJiraIssue`, `editJiraIssue`, `transitionJiraIssue`, `addCommentToJiraIssue`,
`addWorklogToJiraIssue`, `createIssueLink`; `createConfluencePage`, `updateConfluencePage`,
`createConfluenceFooterComment`, `createConfluenceInlineComment`; `createCompassComponent`,
`createCompassComponentRelationship`, `createCompassCustomFieldDefinition`,
`addTeamworkGraphContext`.

Untouched, and deliberately asserted in the tests, because detection is the reason the server is
wired in at all: every Jira and Confluence read, `searchJiraIssuesUsingJql`,
`searchConfluenceUsingCql`, `getConfluencePage` and its comment listings, the space and project
listings, `getTransitionsForJiraIssue` (which lists transitions and performs none), and the
Teamwork Graph reads.

Unlike the generic suffixes (`reply`, `send_message`, `forward`), these names are specific enough
that suffix matching carries no over-denial: no other connector plausibly offers a tool called
`transitionJiraIssue`.

**Upgrade action:** re-vendor. A repository that has wired the Atlassian MCP in for detection
should also add these names to its `permissions.deny` block, which is the independent second layer
and is not maintained by this package. Thirty-one new cases in `hooks/test-no-outward-send.sh`,
184 total. (#135)

**Added.** `.gitleaks.toml`, extending the default rule set rather than replacing it, with one
allowlist for one verifiable false positive. `searchJiraIssuesUsingJql` and
`searchConfluenceUsingCql` are each exactly 24 alphanumeric characters and sit beside the words
Jira and Confluence, which is precisely the shape the default `atlassian-api-token` rule looks
for. They are published API identifiers and the guard cannot do its job without naming them. The
allowlist is two literal strings scoped to that one rule, not a path or a file exclusion, so a
real token on the next line of the same file is still caught; verified by probe. **Upgrade
action:** a consuming repository that documents these tool names needs the same allowlist, or its
own push gate will refuse the commit. (#136) (#136)

**Changed.** The Confluence page deny added earlier in this release becomes conditional.
`createConfluencePage` and `updateConfluencePage` are still denied by default and are allowed
when the hook's environment carries `SCT_VIA=sc-publish-gov-doc`. A governance document is
written to be read by colleagues, so denying it forever was not the right answer either; what the
deny is for is the page nobody asked for. (#137)

The declaration is read from the environment rather than from the tool call, and that is forced
rather than chosen. An MCP call has no command line to carry a prefix, and both tool schemas
declare `additionalProperties: false`, so the only fields that could hold a declaration are
`title` and `body`, which are the published document itself. A declaration that prints itself
into the page it authorises is a footer, not a control. Reading it from the environment has one
property worth naming: a shell `export` inside a session does not reach the parent process, so a
session cannot mint the grant for itself mid-run. The grant is made when the session starts and
lasts it.

The exception covers a page and stops there. `createConfluenceFooterComment` and
`createConfluenceInlineComment` moved to their own branch and are denied unconditionally, because
publishing a document somebody asked for and remarking in the margin of somebody else's page are
different acts. Jira, Compass, Teamwork Graph, Slack and mail are unaffected by the declaration
and the tests assert each by name, because the way a narrow exception fails is by quietly
becoming a general one.

**Added.** A shell-layer section for Atlassian over HTTP, which no layer reached before.
The tool-name layer denied `createConfluencePage` while `curl -X POST .../wiki/api/v2/pages`
walked past it to the same API with the same authority, so the deny was a door with a wall beside
it. HTTP writes to Atlassian are now denied, the same declaration is honoured on the command line
where a command line genuinely exists, and it opens Confluence content paths only: a declared
publish is still not a licence to write Jira, move a space or change permissions. Atlassian reads
are untouched. (#137)

**Upgrade action:** re-vendor. A repository that mirrored the tool names added earlier in this release into its own
`permissions.deny` block must mirror this split too. That block is the independent second layer
and is not maintained by this package, so a repository that leaves `createConfluencePage` denied
there will find the declared route dead on arrival: the hook allows the call and the permission
block still refuses it. Thirty new cases in `hooks/test-no-outward-send.sh`, 214 total;
`tests/run.sh` stays at 401 because it runs that suite as a single check.

**Added.** `sc-publish-gov-doc`, the skill named in the outward-send guard's one declared
exception. The guard allows a Confluence page only for a session declaring
`SCT_VIA=sc-publish-gov-doc`, so until this existed the route had nothing on the other end of it. (#138)

The skill is project-agnostic like every other `sc-` tool: the publish-scope rule to obey, the
converter that emits HTML+, the preflight commands, the target space and any draft prefix all come
from the host's `.claude/publish-gov-doc.yaml`. It holds no project's list, which matters more here
than elsewhere, because a guessed space or a guessed renderer publishes the wrong document to the
wrong audience.

The guardrails are the point rather than the plumbing. The declaration cannot be self-granted, so
an unset `SCT_VIA` stops the run and hands the operator their own command instead of prefixing an
MCP call or reaching for another transport. The declaration covers a document and nothing else,
so comments stay denied. The body is rendered by the host's converter and never authored by hand,
because the MCP's HTML+ format rejects Confluence storage XML and a translation written into a
conversation is one nobody tests. Page Properties must arrive as a bodied extension rather than a
bare table, or the Page Properties Report the governance standard relies on sees nothing. Every
write is read back, and a read-back that disagrees stops the run rather than republishing over it.

**Upgrade action:** none for existing consumers. A repository that wants to publish governance
documents adds `.claude/publish-gov-doc.yaml` and starts its session with the declaration; without
the manifest the skill stops and says what is missing.


**Changed.** `sc-secret check` reads the store's permissions through a symlink. The documented
layout puts `~/.claude/secrets` as a symlink into the dotfiles repository, and the check used
`lstat`, which reports the link's own mode (755 on macOS, 777 on Linux) and never the directory
behind it. So a correctly locked 700 store failed the check on every machine that follows the
layout, and the workaround that made it pass, `chmod -h 700` on the link, changed a mode nothing
reads. Now `stat -L` on both platforms, GNU form first. That order matters and the Linux CI run is what
showed it: to GNU stat, `-f` means `--file-system`, so the BSD form failed on `'%Lp'` as a
filename yet still printed file-system status for the real operand before exiting non-zero,
and the fallback's mode was appended to that output. The check had therefore refused every
store on Linux since it was written, symlink or not. Three cases in `tests/run.sh`: the symlinked 700 store
passes, a real 755 store is still refused, and a 755 store behind a symlink is refused too,
because the link's mode must not stand in for a lax target's. **Upgrade action:** re-vendor.
Found by the repo check added in gio-salvador/mac_dot_files#63. (#141)

**Added.** `sc-open-pr --land` invokes `sc-land-pr` at the end, so opening and landing a pull
request is one request. `sc-land-pr` is unchanged and runs its own gate. (#156)

**Upgrade action:** none. Without `--land` the skill behaves exactly as before.

**Added.** `requirements.txt` pins the gate's Python dependency, pyyaml, and
`scripts/setup-venv.sh` builds a project `.venv` from it. `tests/run.sh` puts `.venv/bin` first
on PATH when the venv exists, so the gate and pre-push run on the pinned version. The suite
prints a one-line note when the python3 it got has no pyyaml. Before this, that gap showed up as
nineteen unexplained schema failures. `.venv/` is ignored, and Dependabot now watches pip. (#155)

**Upgrade action:** none for consuming repositories. In this repository, run
`bash scripts/setup-venv.sh` once on any machine whose python3 lacks pyyaml.

**Added.** The outward-send guard has a second declared route, `SCT_VIA=sc-register-operator`,
for a session that operates a security function's registers. Declared, a session may create a
private Slack channel (`slack_create_conversation` with a `channel_name` and `is_private` exactly
`true`) and post to a channel (`slack_send_message` with a channel id). With a second variable,
`SCT_JIRA_PROJECTS=<KEY[,KEY]>`, it may also create, edit, transition and append a comment to
issues in exactly those Jira projects, over the named MCP tools: the project key or the issue
key's prefix is matched exactly against the list. Everything else is denied to a declared
session as to any other: a direct message, a public channel, a message to a user id, an edit of
an existing comment, a delete, an issue link, a worklog, any project not listed, a numeric issue
id, a scheduled message, mail, calendar, Confluence and every shell route. The value is a role,
not a skill in this repository; the consuming repository's manifest names the skills that act
under it. The guard holds the Jira boundary mechanically; in Slack it holds only who may be
addressed, and its header says so (TK-124). (#154)

**Changed.** The Atlassian MCP's generic runners `executeWrite` and `executeDestructive` are now
denied to every session, declared or not. They run any operation by name, which the suffix
layer could not see, so until now a session could reach every Atlassian write through them
while the named tools were denied. `executeRead` and `discover` stay open. (#154)

**Upgrade action:** none unless a repository operates registers in Jira or incidents in Slack.
One that does names the declaration and the projects in its own manifests and has the operator
launch the operating session with `SCT_VIA=sc-register-operator` and `SCT_JIRA_PROJECTS` set.
Both are read from the hook's environment and cannot be set from inside a session.

**Added.** `sc-nda-check` has an eighth surface, `client_workspace`: disclosure back to the
disclosing party inside its own tenant (a reply in the client's Slack, a comment in its Jira or
Confluence, a mail from the account it issued). The tenant is the registry entity whose entry
declares the surface, never the caller's word alone; the tenant's own information is allowed,
every other entity is at its most restrictive, nothing from the engagement's personal material
(the directory holding the entry's `fact_source`) may be restated, and on an open-reach
destination the tenant's own information is limited to what the thread is about. The canonical
token scan stays enforced, and a declaration that resolves to no tenant runs at `public` and
reports the fallback as a finding. Decides D2 of the sc-slack-persuasion plan (TK-123). (#153)

**Changed.** `sc-slack-persuasion` documents `client_workspace` as the surface a host sets when
its discussions live in a client's tenant, and passes `restricted` reach for a private channel;
its default stays `public`. The manifest schema now enumerates the valid surfaces, so a typo in
`nda_surface` is refused rather than treated as `public` silently. (#153)

**Upgrade action:** in the instance overlay's `config/facts/engagements.yaml`, add a
`client_workspace` line to the `surfaces` block of the entity whose workspace drafts go to; a
host that drafts inside that tenant sets `nda_surface: client_workspace` in
`.claude/slack-persuasion.yaml`. A host that sets nothing changes nothing.

**Added.** `sc-regulatory-risk-mapper`: an agent that maps one repository's verified security
findings and data-flow register onto the regulatory obligations they touch, and returns one risk
per mapping. Each risk states the basis on which the regime reaches the organisation (`direct`,
`contractual`, `hypothetical` or `unresolved`), taken from an applicability record the caller
supplies and never decided by the agent. It produces no technical finding of its own, reads each
article in the mirror before citing it, takes each risk's severity from the one finding its
obligation squarely concerns, and caps a `hypothetical` or `unresolved` risk, or one whose basis
carries an open condition, at major. No skill fans it out yet (TK-117). (#151)

**Added.** The regulatory mirror indexes MiCA, Regulation (EU) 2023/1114, as published in the
Official Journal on 9 June 2023, and `reference.md` lists it in the EU regime map. (#151)

**Upgrade action:** re-run the install to link the new agent into `~/.claude/agents`, and run
`python3 config/regulatory/update-regulatory-sources.py` once to fetch the MiCA text into the
local cache.

**Added.** The pre-push hook runs the hardcoding and secret-placement linter, as step 3b, over
what the branch adds (`gitops/lib/push-hardcoding.sh`). The linter's header had claimed the hook
called it, and the hook never did; it ran in CI here and wherever someone invoked the audit skill.
What the step refuses is a per-repository mode, the git config key `gitops.hardcoding`: `warn`
reports and refuses nothing, `block` refuses a secret-shaped file, a literal secret in a shell
source and a path on a line the branch adds, and `block-all` also refuses paths that were already
there. `gitops/setup-gitops.sh` copies the mode from a repository's `hardcoding` field in the tier
registry. Unset is `warn` (TK-119, TK-120). (#152)

**Added.** `gitops/lib/resolve-scanner-root.sh` says where the canonical forbidden-token scanner
is: the path registry first, then the declared variable `SCT_SCANNER_REPO_DIR` read through
`sc-env`. It replaces a function in the hook that ended in a guessed home-relative path naming one
repository. Undeclared in both, the hook says so and takes its generic gate as before. Declared
and with no scanner there, the push is refused on both tiers; `GITOPS_ALLOW_NO_SCANNER=1` is the
loud bypass for a machine that shares a registry but has no checkout of that repository (TK-121). (#152)

**Changed.** The linter (`gitops/lib/check-hardcoding.sh`, #152):

- judges every file that is not binary, not four directories and shell files. A README, a page
  under `docs/`, a workspace file and a dotenv file at a repository root were invisible to it;
- flags a home-relative project path at any depth. The root-only form used to be a compliant
  fallback, and is now a finding, as is the placeholder spelling the old rule was documented with;
- with `--range`, reads the changed files, their content and the allowlist from the range's tip,
  so a push is judged on what it pushes, and takes `--paths-block-new` to block only a path on a
  line the range adds;
- blocks a file by name only when the name says it holds a secret (`secret`, `secrets`, `token`,
  `client_secret*`, or one of the first three as its extension). A name that merely contains
  "token" or "secret", such as a scanner script or a design-token stylesheet, no longer blocks.
  This is a recorded weakening of that rule (TK-122). `scripts/check-public-ready.sh` keeps its
  own, broader list, unchanged;
- matches credential names built on PSWD and PWD, and names ending `_PASS` or `_PW`;
- no longer reports a vendored toolkit copy under `.claude/toolkit/`.

**Changed.** The rule itself. G18 now reads: a location resolves from the path registry or a
declared environment variable, and one that does not resolve is never guessed. Forty-seven skills
and agents and two templates told their reader to fall back to a home-relative project path; each
now says there is no fallback and an unresolved key is a stop. `sc-config-audit` check C6 is
inverted to match. G18 is marked Partial until the promotion below (TK-121). (#152)

**Changed.** This repository's CI passes `--paths-block`: a path finding in any file fails the
build. Its count is zero at this change. A consuming repository's CI is unaffected unless it adds
the flag (TK-120). (#152)

**Deprecated.** The `warn` default of `gitops.hardcoding`. The default becomes `block` in a later
change, merged only after the release that carries this entry has been cut. From then, a push
that adds a hardcoded path, a secret-shaped file or a literal secret in a shell source is refused
in every repository that has not set a mode. Until then each push prints what it would refuse.
`block-all` stays opt-in. (#152)

**Upgrade action:** re-run `sct vendor` (or `sct update`) so a repository's CI gets the new
linter. Read the findings on the next push; fix each, or record a justified exception in
`.claude/hardcoding-allow`. To opt in before the default changes, set `"hardcoding": "block"` for
the repository in the tier registry and run `gitops/setup-gitops.sh` for it again: the hook reads
git config, so the registry edit alone does nothing. A repository's own tools that documented the
home-relative fallback should drop it. A machine with no path registry declares
`SCT_SCANNER_REPO_DIR` in that repository's `.claude/env.yaml`, or continues on the generic gate.
If a push is refused with "a declared location that points at nothing", the registry entry for the
scanner's repository is stale: correct it.

**Added.** `sc-slack-persuasion`: watches one live Slack discussion through the connector's read tools and, for each new message, outputs only the reply the operator should send, to bring a colleague round to the more secure option. Self-paced loop, read-only, never sends; every example is checked before it is suggested, and it recommends conceding when the other side is right. Optional manifest `.claude/slack-persuasion.yaml`, schema `schemas/manifests/slack-persuasion.schema.json`. Design and open decisions in `docs/plans/sc-slack-persuasion.md`. (#145)

**Upgrade action:** none required. Re-run the install to link the new skill into `~/.claude/skills`.

**Added.** `sct vendor` includes the toolkit's `LICENSE` in the vendored copy, in both the `gates`
and `full` profiles, and lists it in `.claude/toolkit.manifest`, so `sct vendor --check` covers
it. A vendored tree is a redistributed copy of Apache-2.0 work, and section 4(a) asks that a
recipient of a copy receives the licence text; the tree shipped without it, and a consuming
repository had worked round that with its own `LICENSES/Apache-2.0.txt`. (#143)

**Added.** `scripts/check-public-ready.sh` checks that a public-tier repository tracks a `LICENSE`
at its root (`LICENSE`, `LICENCE`, `COPYING` or `UNLICENSE`, with or without an extension). It
warns by default and fails under `--strict`, like the gate's other degradable findings. The tier
is read from `.claude/profile.yaml` first and git config second. The documentation standard
already required public repositories to link `LICENSE`; the gate passed on one that had none. (#143)

**Upgrade action:** re-run `sct vendor` (or `sct update`) so `.claude/toolkit/LICENSE` and its
manifest entry are written; a workaround copy such as `LICENSES/Apache-2.0.txt` can then be
removed. A public-tier repository with no root `LICENSE` must add one before its next push:
pre-push and CI run this gate with `--strict`, so they will now refuse. Private-tier
repositories change nothing.

**Changed.** `sc-publish-gov-doc` reads the target space and draft prefix from the host's own
Confluence config, named by a new `confluence_manifest` key in `.claude/publish-gov-doc.yaml`
(`publish.space_key`, `publish.draft_prefix`), instead of keeping a second copy inline. Inline
`space_key` / `draft_prefix` remain valid only for a host with no Confluence config. Both at once,
or neither, is a stop. (#142)

**Upgrade action:** a host that has its own Confluence config replaces the inline `space_key` and
`draft_prefix` in `.claude/publish-gov-doc.yaml` with `confluence_manifest: <path>`, and confirms
that file carries `publish.space_key`. A host with no Confluence config changes nothing.

**Changed.** The pre-commit hook reads the branch name with `git symbolic-ref`, falling back to
`rev-parse` for a detached HEAD. `rev-parse --abbrev-ref HEAD` fails on a repository with no
commits, so the first commit of every new repository died in the hook before the branch guard ran,
and the sanctioned `GITOPS_ALLOW_MAIN=1` bypass did not help (#166).

**Upgrade action:** none unless a repository carries a vendored copy of the hook, which re-vendors
to pick this up.

### 0.7.1 - 2026-09-03

**Added.** `sct sweep [--prepare]`, the scheduled fleet pass (TK-008) reachable by name rather
than only by path (`scripts/fleet-sweep.sh`, which remains the implementation). A schedule that
names a checkout directory stops working the moment that directory moves or is renamed, silently;
`sct sweep` gives the sweep the same indirection every other subcommand has (G17). Both entry
points now read every argument and refuse an unknown one with exit 2: previously only `$1` was
checked, so `--prepear` or a flag past the first position reported, prepared nothing, and exited
0, indistinguishable from a clean fleet. **Upgrade action:** none; update any scheduler entry
that invoked `scripts/fleet-sweep.sh` by path to `sct sweep` at your convenience; the old path
keeps working. Seven new cases in `tests/run.sh`. (#132)

**Added.** `no-outward-send.sh` now covers the `gws` Google Workspace CLI
([googleworkspace/cli](https://github.com/googleworkspace/cli)), which was reached by none of the
guard's existing layers. `gws` carries its own OAuth session, so it talks to Gmail, Calendar, Chat
and Drive without an MCP tool name for the suffix layer to match and without an HTTP client for the
curl rules to fire on. A `gws gmail +send` was an open route to a real mailbox from every session on
every machine running this hook.

Denied: the `+send`, `+reply`, `+reply-all` and `+forward` helpers; the API methods they wrap
(`messages send`, `messages insert`, `messages import`, `drafts send`); the destructive mailbox
verbs (`delete`, `batchDelete`, `trash`), which sit in the same class as the connector's trash and
spam tools; calendar writes (`events insert|update|patch|delete|import|move|quickAdd` and `acl`
writes), because a calendar write mails every attendee; Chat `spaces messages create`; and Drive
`permissions create`, which hands somebody a document and emails them about it.

**Both the helpers and the raw methods, deliberately.** Denying only the `+` shorthand would have
left `users.messages.send` open, producing a guard that still passes its own tests and no longer
guards, which this file's header already names as the worst state a control can be in.

**Unchanged and tested as such:** every `gws` read (`list`, `get`, `getProfile`, `labels`,
`schema`, `auth status`), and `gws gmail users drafts create|update`, because drafting is the
point. The env-prefix form `GOOGLE_WORKSPACE_CLI_CONFIG_DIR=... gws ...` is covered on both sides,
since that is how the CLI is invoked wherever more than one account profile exists.

**Upgrade action:** none, unless a repository was using `gws` to send, which it should not have
been. Re-vendor to pick it up. 21 new denial cases and 16 new allowance cases in
`hooks/test-no-outward-send.sh`; the suite is 153 cases and passes.

### 0.7.0 - 2026-09-02

**Breaking.** `gitops-via-skills.sh` no longer accepts `SCT_VIA=<anything>`. The declaration was a
substring match anywhere in the command with no validation of the value, so an empty value, any
value, the string inside a shell comment, and the string in a different command joined by `&&` all
passed. And `invokes()` anchored the command at a separator with no allowance for a prefix, so a
`gh` call behind a bare `FOO=bar` assignment or behind `sudo` matched nothing and was permitted with
no declaration at all, the same defect the outward-send guard had in 0.6.13. The two had to close
together: fixing only the declaration would have sent an invalid one through to the prefix-blind
matcher and allowed it. A declaration must now sit at a command position, name a skill that owns
the pull-request lifecycle (`sc-open-pr`, `sc-land-pr`, `sc-split-to-prs`), and be followed by the
`gh` call it belongs to. Anything else needing a pull request defers to `sc-open-pr`, which is how
the other skills are already written.

It remains an honour-system control: the caller composes the command, so no hook can prove a skill
ran. Because that residue is unverifiable, every accepted declaration is appended to
`~/.claude/gitops-declarations.log` (or `$SCT_LOG_DIR`) with the declared skill and the repository,
so a declaration no skill run accounts for is findable afterwards. Logging never changes the
decision; an unwritable log still permits the call, and there is a test for that. The prompt was an
agent that declared itself `sc-open-pr` for nine pull requests in one day without running it, and
nothing recorded it. Eighteen regression cases. (#119)

**Added.** `scripts/check-version-bump.sh`: the `VERSION` file must agree with what the commits since
the newest tag say. A `!` or a `BREAKING CHANGE:` footer is breaking, `feat` is a feature, anything
else is a patch; on `0.x` the minor slot is the breaking slot, as every package manager implements
`^0.x`, and from `1.0` the ordinary mapping applies. Silent while `VERSION` equals the newest tag.
`v0.6.12` was cut before #113 landed and nobody noticed until a consuming repository went looking
for a merged, unreleased fix; a number chosen by hand is a number nobody can check. This release is
the first judged by it: a breaking change on `0.6.13` lands as `0.7.0`, not `0.6.14`. Not yet wired
into this repository's CI; the suite exercises it with seven cases in throwaway repositories. (#119)

**Fixed.** `sct vendor` wrote `.claude/toolkit.manifest` from a walk of the tree it had just
written, without asking whether the host's ignore rules would let each file reach a commit. Where
they would not, the file existed on the vendoring disk and in no commit, so `vendor --check`
returned 0 there and 1 in every fresh clone with "vendored file missing", and `pre-push` then
refused every push as a hand-edited copy. Found in a host whose ordinary `*secret*` pattern
swallowed `scripts/sc-secret`, the toolkit's secret accessor, by name; `*coverage*` does the same
to `check-coverage.sh`. `vendor` now checks every path it is about to write against
`git check-ignore` before writing anything, refuses naming the rule and printing the exact `!path`
negations to add, and leaves the repository untouched. `vendor --check` says why a missing file is
missing when an ignore rule explains it.

**Added.** `sct exempt <dir> --note "<why>"` records a folder, and every subdirectory under it, as
exempt from adoption and the fleet hooks, replacing a hand edit of the registry. It refuses without
a note, stamps the note with the date and the command that wrote it, and says out loud that
anything placed under the folder later inherits the exemption. That is the whole difference from
the blanket `~/projects/personal/*` rule removed on 2026-08-27, which failed because the entry was
a location with nobody's reasoning attached; a reason, a date and a stated scope make the same
mechanism a decision (TK-114). `--list` prints the register with each note, and shows which
existing entries have none. `--remove` withdraws one, and works after the folder is gone, which is
the case it exists for: the entries are globs, so a stale one silently exempts a later folder that
takes the same path. Two entries are written per folder, the folder and `<folder>/*`, because every
reader already matches with a shell `case` pattern where `*` crosses `/`, so `sct adopt`, `sct init`
and `gitops/setup-gitops.sh` are unchanged and a hand-written entry stays indistinguishable from a
command-written one. Fourteen regression cases. (#126, #127)

**Changed.** `sc-archive-chat` re-verifies a register entry against live state before amending it or
building on it, rather than trusting what the entry says. `config/verification-doctrine.md` gains
§7 for the procedure: reproduce the observation with the command the entry names, check the cited
code has not moved, falsify each hypothesis the entry states, say "not reproduced" when it is not,
correct beside rather than over, and date it. A register entry is a claim about the past that gets
read as a claim about the present, and nothing was re-reading it. The cost is bounded to the
entries a session actually bears on. (#125)

**Changed.** The inherited-debt register was re-verified end to end against the live machine and
the live fleet: one entry resolved, one claim withdrawn as wrong, one observation that no longer
reproduces, one recurrence, and one new entry. `docs/plans/debt-closure.md` records the closure
order, an owner per item, and command-backed success criteria. Repository documentation only.
(#121 to #124)

**Upgrade action.** None where the vendored tree is fully tracked. A repository whose fresh clone
fails `sct vendor --check` with "vendored file missing" adds the printed `!<path>` line to its
`.gitignore` after the pattern that matches, tracks the file, and re-runs `sct vendor`. (#118)

**Upgrade action.** The guard has two copies and they move differently, as in 0.6.13. The
machine-wide `~/.claude/hooks/gitops-via-skills.sh` is a symlink into the toolkit checkout and
carries the change once that checkout is pulled to the tag; `sct update` does not touch it. A
repository whose settings point at its **vendored** copy re-vendors with `sct vendor` at the tag and
commits the result. Then check every skill and script that opens, lands or splits pull requests: any
`SCT_VIA=<name>` other than the three lifecycle skills is refused after this release and must route
through `sc-open-pr`, and any prefixed `gh` call that was passing without a declaration is now
denied and needs one. The declarations log is new and grows per accepted declaration; nothing reads
it yet, so review it by hand when a pull request appears that no skill run explains.

**Upgrade action.** None for `sct exempt`, which is additive and reads a registry key that already
existed. On the machine that holds the instance overlay, `install.sh` is re-run so the new
subcommand and the two scripts added since the last relink are reachable by the machine-wide path;
a toolkit script that is not linked is a gate that looks like it is passing. `sct exempt --list` is
worth one read after upgrading, because it names every exemption currently carrying no recorded
reason. (#126, #127)

**Note on this release.** 0.7.0 was first tagged on 2026-09-02 at `604dabb` and never reached the
remote, so it was never released and no consumer could pin it. The tag is now cut at the head of
`main`, and this entry therefore covers everything from `v0.6.13`, not only the change that
prompted the original bump. The unpushed tag was also unsigned, which is why the register carries
an entry for it.

### 0.6.13 - 2026-09-02

**Fixed.** `no-outward-send.sh` was defeated by a bare `NAME=value` prefix. `PRE` allowed `sudo`
and `env VAR=val` but not the bare form, which is how a shell actually accepts per-command
environment, so after `FOO=bar ` no command position remained for `POS` to match and the invocation
walked past **every rule in the shell layer**: not only the GitHub speech rules but the HTTP send
rules, so an assignment-prefixed POST to a chat or mail endpoint was allowed. The guard's promise,
that a repository running it drafts and does not send, did not hold for any command written that
way.

Nobody had to be devious to reach it. `gitops-via-skills` instructs operators to declare themselves
as `SCT_VIA=<skill> gh ...`, so following one guard's documented instructions silently disabled the
other. Eight regression cases were added: five allowed before this change and denied after, and
three reads carrying an assignment that must stay allowed, so the fix cannot be over-tightened into
denying ordinary work. (#113)

**Fixed.** `sct session start` produced `session/<slug>`, and no repository lists `session` among
its `branch_prefixes`, so every session branch had to be renamed by hand before `sc-open-pr` would
accept it. Three were renamed in a single evening. It now takes `<type>/<what>` and produces a
conventionally prefixed branch, which removes the rename and with it the moment a branch could
quietly acquire a name that did not describe what it held. An untyped name defaults to `chore/` and
says so; a type the repository does not declare in `.claude/open-pr.yaml` is refused, naming the
allowed set; the prefix list is read from that manifest and never restated in `sct`. `session end`
strips the type the same way, and still accepts the untyped form so a session started under 0.6.12
can be ended after upgrading. Recorded as TK-111. (#115)

**Documented.** The decision log gains the four findings from the evening that produced 0.6.12:
the integrity-versus-provenance split behind the `0/1/3` contract, and the limits of a
self-attesting check; a machine-global path is not a place to run an experiment; a structural
assertion is not a behavioural one; the changelog is written against the tag range (TK-107 to
TK-110). The debt register records that `toolkit.lock`'s `version:` and `commit:` fields are
written by different code answering different questions and disagree by construction whenever a
checkout runs ahead of its newest tag; which is canonical is undecided and the entry says so.
Nothing to act on, recorded here because a release describes its whole tag range and an omission
is indistinguishable from an oversight. (#114, #116)

**Upgrade action.** Two copies of the guard exist and they are refreshed differently. The
machine-wide copy at `~/.claude/hooks` is a symlink into the toolkit checkout, placed by
`install_claude.sh`, so it carries the fix as soon as that checkout is pulled to a commit at or
after #113; nothing else refreshes it, and `sct update` does not touch it. A repository whose
settings point at its **vendored** copy, `.claude/toolkit/hooks/no-outward-send.sh`, is protected
only once it re-vendors: run `sct vendor` at the tag in each such repository and commit the result.
Until both are done the bypass is open on the copy that was not refreshed.

Consuming repositories should also check their own hooks for the same shape. A self-filter that
anchors a command at `(^|[;&|])[[:space:]]*` and does not allow for an assignment prefix has this
bug. In salvador-cloud-site the PR-time NDA gate did, and had been inert for every
`SCT_VIA=`-prefixed invocation; the class is easy to reproduce and worth grepping for rather than
assuming absent.

### 0.6.12 - 2026-09-01

**Changed.** `sct vendor --check` now verifies the vendored tree against a per-file hash manifest
written beside the lockfile, and consults no toolkit checkout. It previously copied from the
running `sct`'s checkout and diffed, so it answered *does this match whatever sct happens to be*
rather than *has this copy been altered*. Under a correct symlink those agree, which is how it
survived; once they diverged it failed in both directions, blocking a correctly pinned repository
with false drift and passing with a success message naming a version that was not the pin. Exit
codes are now a contract: `0` match, `1` verified mismatch, `3` cannot verify. `pre-push` maps `3`
to degrade-to-off, because *the copy was edited* and *I could not tell* are different findings and
only the first justifies stopping a push.

**Fixed.** `cmd_vendor`'s argument parser ended in `*) shift`, swallowing unknown flags into
`rm -rf "$dest"`, so **`sct vendor --help` deleted the vendored tree, re-vendored it and exited 0**.
`cmd_audit_all` had the same shape. Both now refuse an unrecognised flag.

**Fixed.** `install.sh` was the only writer to the machine-global `~/.local/bin/sct` symlink and
pointed it at whichever checkout it ran from, so an installer run from a linked worktree silently
redirected every `sct` invocation on the machine. A linked worktree is now refused.

**Added.** `sc-plan-review` now requires every plan to state its **goals** and its **success
criteria**, enforced in three places rather than left in prose: the plan template, the skill's own
lenses, and `scripts/check-plan-structure.sh` wired into CI. A plan that does not say what it is
for cannot be reviewed against anything, and one that does not say how to tell it worked gets
judged on whether its steps were followed. Consuming repositories that run the plan-review gate
will see existing plans flagged until they carry both sections. (#110)

**Upgrade action.** Re-run `sct vendor` to write the manifest. A repository vendored before
manifests existed reports `3, cannot verify` until it does, which no longer blocks a push but does
mean its integrity is unverifiable. Pin on a release tag: `sct vendor` records `git describe`, and
a consuming repository that gates on release-tag pins will refuse a describe-string.

**Provenance.** Cut on 2026-09-01 to unblock a client engagement repository that could not push:
its vendored copy predated manifests, so `--check` returned `3`, and the fix `--check` prescribed
would have written a describe-string pin that the same repository's own gate refuses. Both controls
were correct; only a tagged release resolved them.

### 0.6.11 - 2026-09-01

**Changed.** `check-supersession.sh` no longer treats application source as a tool surface. It
listed `*.ts` and `*.mjs` among its extensions, which made every `index.ts` in a TypeScript
project a candidate -- barrel files are the most duplicated filename in that ecosystem and nothing
resolves BETWEEN two of them. Pointed at the fleet for the first time it reported exactly that,
alongside its genuine findings. A gate whose output a reader learns to scroll past has already
stopped working, so the extension list is now shell and python only. A tool written in TypeScript
is still covered when it lives in a tool directory, which is where a tool lives.

**Validation.** Run across the seven adopted repositories, the gate now reports three findings,
all real: a personalised fork of a security guard that no longer receives upstream fixes, and a
repository-specific documentation checker sharing a filename with the toolkit's generic one. The
false positive is gone and neither true finding was lost.

**Upgrade action.** Re-run `sct vendor`. If the gate reported an `index.ts`-shaped finding before,
it will stop.

### 0.6.10 - 2026-09-01

**Fixed.** 0.6.9 taught the forge-account gate to read a `cd` target, but only a LEADING one.
`git fetch && cd repo && gh ...` and `set -e; cd repo; gh ...` are as ordinary as `cd repo && gh`,
and both were still refused. The same gap failed in the other direction too: a `cd` INTO a
foreign-account repository was ignored when it was not the first thing in the command, so that
call was judged against the caller's own repository and let through. One gap, a false refusal and
a false pass.

The gate now walks the command's segments in order, remembers the most recent `cd` target, and
stops at the first `gh` invocation -- a `cd` after the gh call says nothing about where the gh
call runs. Env-assignment prefixes are skipped so `SCT_VIA=... gh` is still seen as a gh call.

**Upgrade action.** Re-run `sct vendor`. Two shapes that were wrongly refused now pass, and one
that wrongly passed is now caught.

### 0.6.9 - 2026-09-01

**Fixed.** The forge-account gate judged a `gh` call against the caller's CURRENT directory. The
hook runs before the command does, so that directory is wherever the caller happened to be
standing, which is not necessarily where the command will run -- and `cd <repo> && gh ...` is the
ordinary shape of an agent's invocation. The result was a refused-but-correct call, naming the
wrong repository in the refusal. It fired twice within an hour of the gate shipping, on the
author of the gate, while doing nothing unusual.

An explicit `cd` at a command position now decides which repository the call is for, falling back
to the ambient directory when there is none or when the path does not exist. `cd` INTO a
foreign-account repository is still caught, so the fix removes a false refusal without opening an
escape hatch.

This one is worth stating plainly rather than burying: a guard that refuses correct work teaches
people to route around it, and a routed-around guard protects nothing. Precision is not a
nicety here, it is the difference between a control and a nuisance.

**Upgrade action.** Re-run `sct vendor`. Nothing that was denied before is allowed now except
calls that were being judged against the wrong repository.

### 0.6.8 - 2026-09-01

**Fixed.** Both PreToolUse guards built their JSON decision with `printf`, interpolating the
reason string unescaped. That was harmless while every reason was the guard's own static prose,
and stopped being harmless in 0.6.6, when the forge-account rule began quoting a value read from
`.claude/profile.yaml` (and `no-outward-send` had long quoted a suffix off the tool call). A
backslash, a double quote or a control character in one of those produced MALFORMED JSON, so a
correctly-reached DENY became a decision the caller could not parse: the guard fires and nothing
hears it, which on a security gate is the failure that matters. `emit` now escapes through `jq`,
which both guards already require.

The no-jq fallback uses bash parameter expansion rather than `tr`. That branch runs precisely
when the PATH is impoverished, and the first version of this fix shelled out to `tr` -- which the
guard's own suite runs without, so it emitted an empty decision instead of a deny. A fallback
that depends on another tool being present is not a fallback.

**Upgrade action.** Re-run `sct vendor`. No behaviour changes for a repository whose account
names and tool names contain nothing exotic; what changes is that an exotic one no longer
silently loses the decision.

### 0.6.7 - 2026-09-01

**Added.** Supersession becomes a first-class concern, in a skill and in a gate.
`sc-plan-review` gains a `supersession` lens that is not optional and not project-specific
(SKILL.md 3a): for every change a plan proposes it must name the incumbent, find EVERY copy of
that incumbent, and read the resolution order that decides between them -- because anything that
can still resolve to the old thing means the new thing has not superseded it, it merely coexists
with it and the lookup order picks a winner silently. The lens then requires the plan to say how
the incumbent goes away, what check proves it is gone, and what the rollback is. An unnamed
incumbent that demonstrably still exists is a blocker; a named one with no removal step, or a
removal step nothing verifies, is a major.

`scripts/check-supersession.sh` is the deterministic half: within one repository it reports
tracked TOOL files sharing a basename whose contents DIFFER -- the mechanical signature of a
replacement whose incumbent was left behind. Byte-identical copies are ignored, because a copy
that cannot behave differently is a tidiness question and a noisy gate gets switched off. WARN by
default, blocking under `--strict`, which is how CI runs it, with a per-repo
`.claude/supersession-allow` for deliberate duplicates. It is complementary to `sct vendor
--check`, not a replacement: that one catches a copy that drifted from ITS pin, this one catches
a second copy nobody remembered existed.

**Fixed (second pass).** The first correction was still not tight enough, and real use found it
within the hour. `sct_pin_state` compares the pin to the newest RELEASE, so it answers `current`
for a 0.6.6 pin while the toolkit CHECKOUT sits at 0.6.7-unreleased -- and `vendor --check` diffs
against that checkout. The gate therefore called a correctly-vendored repository "hand-edited" on
the first push after 0.6.7 opened. The content diff is now gated on the CHECKOUT's own version
equalling the pin, which is the only condition under which a difference really is a hand-edit.

**Fixed.** The 0.6.6 vendored-drift gate in `pre-push` was wired straight to `sct vendor
--check`, which diffs against the toolkit checkout AS IT IS. That conflates two different things:
a pin BEHIND A RELEASE (a released fix the repository is not running, which must block) and a
checkout merely carrying unreleased commits (which `sct_pin_state` deliberately does not call
stale, TK-072). As written it would have blocked every push on the machine after every unreleased
commit -- a gate firing constantly for a reason nobody can act on, which is a gate that gets
deleted. The pin state now decides first, and the content diff runs only where the pin IS the
newest release, so a difference there really is a hand-edited vendored file. The hook also now
sources the MACHINE-WIDE `lib/common.sh` rather than the vendored one: `sct_home` resolves from
the sourced file's own location, so the vendored copy resolves to a directory with no git tags,
every pin classifies as `unknown`, and the check silently degrades to off in exactly the
repositories it exists to protect.

**Why now.** 0.6.5 fixed `identity-guard`, and six repositories each carried their own older copy
of it. `pre-push` prefers the vendored copy, so every one of them kept running the superseded
guard -- and reported "identity matches the profile" while doing so. The fix was correct, merged,
and completely inert. Nothing on the machine said a word; it was found by reading files, which is
not a control.

**Upgrade action.** Re-run `sct vendor`. If `check-supersession.sh` reports a duplicated tool
name in your repository, that is the point: decide which copy wins, delete the other, or record
in `.claude/supersession-allow` why both must exist. Repos wiring their own CI should add
`bash scripts/check-supersession.sh --strict` beside their other gates.

### 0.6.6 - 2026-09-01

**Added.** Four gates closing the ways a multi-account machine sends work out as the wrong person.
A PreToolUse forge-account gate in `gitops-via-skills.sh`: a `gh` call in a repository whose
declared account is not `gh`'s active account is refused, with the pin to use. It runs BEFORE the
`SCT_VIA` passthrough, because the skills are the unpinned callers it exists to fix, and it reads
the local label rather than asking the forge so it costs no network round trip per Bash call --
identity-guard still does the authoritative check at push time. A vendored-drift gate in
`pre-push`: `sct vendor --check` blocks a push whose `.claude/toolkit` no longer matches the
toolkit it pins, because a stale vendored copy does not lag, it SHADOWS the machine-wide gates
with older ones while reporting success. A profile-placement gate in `identity-guard.sh`: the
repository profile may not be TRACKED where the remote's owner is not the declared account, so a
machine profile stops being committed into someone else's history. And an undeclared identity
behind a non-canonical ssh host alias is now a block rather than a warning: an alias exists to
select a different account, so a repository using one while declining to say which account it
wants is the exact shape of a silent wrong-account push.

**Changed.** `identity-guard.sh` and `forge-visibility.sh` no longer advise `gh auth switch` as
the remedy for a wrong account. The active account is global mutable state shared by every session
on the machine, so switching it fixes this session by breaking whichever other one moved it; both
now teach pinning (`GH_TOKEN=$(...)` on the invocation, or `ghuse`). `check-hardcoding.sh` no
longer reads an escaped `\$(...)` or a cleared `VAR=` as a literal secret: it was blocking the
guidance that teaches the safe pattern, which pressures an author into deleting the lesson rather
than the secret.

**Upgrade action.** Re-run `sct vendor`, then push. The new pre-push gate will refuse a push from
any repository still pinning an older vendored copy, which is deliberate: that is the condition
that let six repositories here run a superseded identity-guard unnoticed. If a `gh` call starts
being refused, the repository is telling you it belongs to your other account -- pin the call as
the message shows, do not switch the active account.

### 0.6.5 - 2026-09-01

**Added.** A security suite: the `sc-security-audit`, `sc-data-flow-map` and `sc-security-dossier`
skills, with the `sc-security-auditor` and `sc-data-flow-mapper` agents and their manifest schemas.
The `sc-refuter` agent and `config/verification-doctrine.md`, so a claim resting on a multi-step
chain is adversarially verified before it ships as a blocker. `scripts/check-decision-ids.sh`,
which fails the merge that gives one decision id two meanings, at the last moment the repair is
free. `sct audit --all` gains a GATES column reporting whether a repository's vendored gates ever
run off this machine (`ci gates`, `ci other`, `hooks only`), because adoption pins the gates and
cannot run them. `sct update --all` reports a checkout whose pin disagrees with its own default
branch as its own state, naming the direction, rather than counting an un-pulled checkout as fleet
staleness. `lib/common.sh` gains `sct_gh_as`, `sct_ci_gates` and `sct_ver_num`.

**Changed.** `sc-archive-check` is folded into `sc-archive-chat` and no longer exists as a separate
skill. Tier inference in `sct init` pins the forge account to the repository's owner rather than
depending on whichever account `gh` has active, since that is global mutable state another session
can move mid-run and a 404 from the wrong account is indistinguishable from an absent repository.
The outward-send guard's `gh api` rule is scoped to the `gh api` segment of a compound command, so
a harmless read beside an unrelated mention is no longer denied. The gate list in
`docs/features-and-usage.md` is corrected: six gates were missing and one was listed twice with
contradictory descriptions.

**Upgrade action.** Re-run `sct vendor`. **Nothing you run today changes behaviour on the `gates`
profile:** the three `sct` changes above live in `bin/sct`, which that profile does not vendor, and
the new `lib/common.sh` helpers are called only from there, so they arrive inert. What you do gain
is `check-decision-ids.sh` and three manifest schemas. On `--profile full`, also note that
`sc-archive-check` is gone: update any reference to it, and you gain the security suite, the
refuter, and the verification doctrine.


### 0.6.4 - 2026-08-28
**Fixed.** `check-proposal.py` names its temporary file with `tempfile` rather than deriving it
from the tracker path. 0.6.3 moved the toolkit path off `argv` and the Semgrep
`dangerous-subprocess-use-tainted-env-args` finding survived, because the temporary file's name
was the taint that reached the subprocess argument list. Verified this time by running the rule:
one blocking finding before, none after, and a clean scan across everything the toolkit vendors.
The check also no longer writes a scratch file into the repository it is inspecting.

**Upgrade action.** Re-run `sct vendor`. Any repository on 0.6.0 through 0.6.3 still carries the
flagged file.

### 0.6.3 - 2026-08-28
**Fixed.** `check-proposal.py` derives the toolkit path from `__file__` rather than from
`sys.argv`. Passing an argv-derived path into `subprocess.run` made the interpreter call
argv-derived, and a host's Semgrep flagged it as a blocking
`dangerous-subprocess-use-tainted-env-args` finding on the first refresh that vendored the file.
`run-record.py` beside it already used `__file__`; the new file had not followed the convention.

**Upgrade action.** Re-run `sct vendor`. Any repository that took 0.6.0 through 0.6.2 carries the
flagged file and should refresh before its next security scan.

### 0.6.2 - 2026-08-28
**Fixed.** Exemption from fleet adoption comes from the registry alone. Three hardcoded
`*/personal/*` cases in `sct adopt` were overriding an explicit registry entry that tiers such a
repository `private`, so the fleet refresh skipped a repository the registry says to refresh.
`gitops/setup-gitops.sh` had removed its copy of that rule; these survived. Exemption is a
recorded decision, never a location.

**Fixed.** The exemption comparison resolves both sides before matching. A registry entry and a
scanned path can spell the same repository differently (`/var` against `/private/var`, a
symlinked parent), and an exemption that fails to match adopts a repository against a decision
that said not to.

**Upgrade action.** None for a consuming repository. Anyone relying on a repository being exempt
because of where it sits must record that exemption in `gitops-tiers.json`; a location no longer
grants it.

### 0.6.1 - 2026-08-28
**Fixed.** `sct update --all` reads adoption from the repository's default branch rather than
from whichever branch a checkout happens to be on. Two repositories in the fleet sit on feature
branches created before their own adoption landed, and both were reported "not adopted", which
would have silently skipped them in the very refresh they were the point of. `sct audit` learned
this at TK-048; this path had not.

**Upgrade action.** None. `bin/sct` is not part of either vendoring profile, so this affects the
toolkit checkout that runs the sweep, not the copy vendored into consuming repositories.

### 0.6.0 - 2026-08-28
**Added.** Nine gates, each of which found a real defect on its first run rather than confirming
work already done:

- `check-doc-claims.sh`: the claims documents make ABOUT the repository, not just links between
  them. Found `CHARTER.md` and `SECURITY.md` both naming a script that had not existed since the
  docs gate was split.
- `check-doc-sync.sh`: a source's name or description cannot change without its reference doc.
  Blocks on that; warns on a substantive body change, where a script cannot tell a behaviour
  change from a rewritten example.
- `check-boundary.sh`: the toolkit and its instance overlay share no file, and the overlay's
  inventory is complete. Found five undeclared files and one declared at a path nothing uses.
- `check-proposal.sh`: an efficiency proposal may be recommended for adoption only if it declares
  itself quality-neutral or quality-positive.
- `check-parity.sh`, `check-offline.sh`, `check-single-source.sh`, `check-generated-state.sh`
  and `check-context-budget.sh` from the earlier goal sweep. (`check-coverage.sh` shipped in
  0.5.2 and is not new here.)

Also `sct record append|summary` for run records, and `sct forge [slug]`, which tells a wrong
active forge account apart from a repository that is absent. Efficiency observation is now
standing above `efficiency.observer_threshold_tool_calls` rather than requested.

**Fixed.** Nine defects, most found by a consuming repository rather than by this one:

- `sct adopt` fetches before choosing its base, so an adoption no longer forks from a stale
  remote-tracking ref and arrives conflicting. This one cost a manual rebase per repository.
- `sct adopt` composes its commit message from the staged diff, so a refresh no longer claims to
  add a profile it never opens.
- Cross-repository `gh` calls: the forge returns the same 404 for "you cannot see this" and
  "this does not exist", and two callers read the first as the second, defaulting the gitops tier.
- Staleness is measured against the newest release, not against `main`.
- An exempt repository's stale `gitops.tier` is reported as drift rather than obeyed.
- The lockfile is validated; it never had been, because the validator chose its parser by
  extension and `.lock` is YAML.
- `sct adopt` identifies the toolkit by remote, not by path, so a dry run cannot adopt it into
  itself.
- `check-instructions` reads the tool directories a repository declares, instead of passing
  vacuously in every repository that is not this one.
- The hardcoding linter no longer reads `KEY="$var"` as a literal secret.

**Upgrade action.** Re-run `sct vendor` to pick up the new gates. A repository wanting
`check-doc-sync` in CI needs the base ref available, so its checkout must not be shallow; see
this repository's own workflow for the shape. Nothing else is required: every new gate
self-guards to a no-op where its declarations are absent.

### 0.5.2 - 2026-08-28
**Changed.** The `gates` vendoring profile contains no markdown. Prose a host will never execute
is still a file its linters judge, and it failed one on table formatting. `--profile full` still
ships the documentation standard and templates.

**Fixed.** `check-instructions` distinguishes using a term from restating its rule, so its
findings mean something.

**Upgrade action.** Re-run `sct vendor` to shrink an existing vendored copy.

### 0.5.1 - 2026-08-28
**Added.** `sct adopt --in-place` for repositories whose hooks run in a container, where a
worktree's `.git` is a file pointing outside the container's mount. Opt-in, refuses a dirty tree,
and returns the checkout to the branch it was on.

**Upgrade action.** None. Use it only where worktree adoption fails with "not a git directory".

### 0.5.0 - 2026-08-28
**Added.** `scripts/with-container-runtime.sh`: runs a command with a container runtime available
and restores the machine to how it was found, for repositories whose own gates run in containers.

**Upgrade action.** None. Compose it when a repository's hooks need a runtime:
`with-container-runtime.sh sct adopt <repo>`.

### 0.4.1 - 2026-08-28
**Fixed.** Vendored toolkit content is skipped by every gate in a host, so the toolkit's own
secret accessor is no longer flagged as a tracked secret. `check-coverage` is staged per host:
advisory until a repository declares `.claude/coverage-owners.txt`, blocking after.

**Upgrade action.** Re-run `sct vendor`. To enforce coverage in a repository, declare its owners.

### 0.4.0 - 2026-08-28
**Changed.** The vendored gates are now correct in a repository that is not the toolkit:
`check-public-ready` treats a missing instance inventory as normal rather than blocking, and
`check-coverage` no longer judges vendored toolkit content by the host's ownership table. Minor
rather than patch because it changes what those gates do in every consuming repository.

**Upgrade action.** Re-run `sct vendor` (or `sct adopt --force`), then wire the gates into the
repository's CI: they now pass in a consuming repository, which they did not before.

### 0.3.9 - 2026-08-28
**Fixed.** Documentation templates carry paths as code spans rather than relative links. Vendored
into a consuming repository, those links were dangling and failed that repository's own docs gate
on the adoption commit itself.

**Upgrade action.** Re-run `sct vendor` (or `sct adopt --force`) in any repository already carrying
a vendored copy, then re-run its docs gate.

### 0.3.8 - 2026-08-28
**Fixed.** The test suite runs from a scratch directory rather than the repository, so a fixture
whose path resolves empty can no longer write into the repository under test. It also asserts that
the repository's git identity is unchanged from before the run.

**Upgrade action.** None. If your checkout's `user.email`, `user.name` or `user.signingkey` were
altered by an earlier run, restore them; no commit carried the wrong values.

### 0.3.7 - 2026-08-28
**Fixed.** Adoption checks the commit's exit status: a repository whose own hooks refuse the
commit is reported as FAILED with its error rather than as adopted, and its branch is removed.
Adoption worktrees carry `.env` and `.env.local` so a repository's own gates can run.

**Upgrade action.** Re-run `sct adopt` for any repository a previous run reported as adopted but
whose branch carries no `.claude/profile.yaml`.

### 0.3.6 - 2026-08-27
**Added.** `hooks/gitops-via-skills.sh`: a PreToolUse guard routing repository-changing git
operations to the skill that owns them, with the rule in `config/gitops-via-skills.md`. This
repository's own `.claude/open-pr.yaml`, declaring `sc-docs-sync` as an always pre-step and
`tests/run.sh` as the pre-PR check.

**Upgrade action.** Wire `hooks/gitops-via-skills.sh` into the config home's `settings.json`
`PreToolUse` block. The installer deliberately does not manage that file. Until it is wired the
guard is inert, and a repository that wants the routing enforced must do this once per machine.

### 0.3.5 - 2026-08-27
**Fixed.** Adoption forks its branch from the default branch rather than HEAD, so a repository
whose author is on a feature branch does not carry that work into its adoption pull request.
"Already adopted" is read from the repository rather than the checkout. `--dry-run` takes the
same decisions as the real run.

**Upgrade action.** None.

### 0.3.4 - 2026-08-27
**Fixed.** `sct init` records the ssh alias as the host rather than the `user@host` prefix.
`sct audit --all` counts a repository adopted on its default branch, not only in the current
checkout, and says where it found the declaration. The public-readiness gate no longer treats an
ssh remote as an identity.

**Upgrade action.** A profile written earlier from an aliased remote can drop the `git@` prefix
from `identity.ssh_alias`; the guard accepts both.

### 0.3.3 - 2026-08-27
**Fixed.** `sct init` records the long key id rather than a full GPG fingerprint, which secret
scanners read as a generic API key and refuse. The identity guard compares signing keys by
suffix so either form matches.

**Upgrade action.** A repository adopted earlier with a 40-character `signing_key` can shorten it
to the last 16 characters, or leave it: the guard accepts both.

### 0.3.2 - 2026-08-27
**Added.** `sct adopt` accepts a single repository as its target, and takes `--include-exempt`
and `--allow-dirty` to override its two deliberate refusals. Each override announces itself per
repository. `sct init` records `tier: exempt` for a registry-exempt repository.

**Upgrade action.** None.

### 0.3.1 - 2026-08-27
**Fixed.** `sct init` names the repository rather than the directory it runs in. Adoption works
in a worktree, so the previous derivation named every adopted repository
`<repo>--adopt-<version>`.

**Upgrade action.** A repository adopted with 0.3.0 should correct `repo.name` in its
`.claude/profile.yaml`, or delete the profile and re-run `sct init`.

### 0.3.0 - 2026-08-27
**Added.** 27 manifest schemas under `schemas/manifests/`, covering every fleet manifest read by
a skill or an agent. `sct validate` checks each `.claude/*.yaml` against its schema and
distinguishes a missing fleet schema from a project-local manifest.

**Fixed.** The validator now understands union types and `null`. `check-style.sh` reads its
blocking list from the repository under check, not from the toolkit, so an adopting repository
is advisory until it declares its own migrated paths; and it loads that list once rather than
per finding (minutes to about a second on a large repository).

**Upgrade action.** None required. A repository that wants the long-dash gate to block declares
its migrated paths in `.claude/style-blocking-paths.txt`; without one the gate reports and does
not block.

### 0.2.1 - 2026-08-27
**Fixed.** The installer merges `skills`, `agents`, `scripts` and `config/voice` per item
instead of linking whole directories, so instance-bound tools are not hidden or destroyed at
install time. `sct` resolves its home through symlinks, which is how the PATH install invokes
it. `check-coverage.sh` blocks on any tracked symlink pointing outside the repository.

**Upgrade action.** Re-run `install.sh --instance <overlay>` once. Existing whole-directory
links are converted to merge points automatically and the previous target is backed up.

### 0.2.0 - 2026-08-27
**Added.** `config/execution-doctrine.md` (checkpoints, sideways exits, pivot blast radius,
decisions surviving the session), `config/run-record.md` (the cost-record format),
`docs/deprecation.md`, `scripts/sc-env` (declared environment configuration),
`sct audit` and `sct audit --all` (drift and fleet coverage), `scripts/fleet-sweep.sh`,
`scripts/check-coverage.sh`, `scripts/check-instructions.sh`, and `sct adopt` for
one-command adoption across a projects folder. Test suite 34 to 51 checks.

**Upgrade action.** None required. To adopt the new gates in CI, add `check-coverage.sh` and
`sc-env check` to your pipeline. To enable the weekly fleet sweep, register the cron entry in
`docs/features-and-usage.md`; it is deliberately not registered for you.

### 0.1.0 - 2026-08-27
**Added.** Foundation: charter (63 goals), decision log, Apache-2.0, documentation set, public
gitops tier, CI gates, the extracted toolkit, the repo-profile contract, the vendoring
installer and lockfile, the identity guard, and the validation gates.

**Upgrade action.** None. First release.

**Known staging.** The long-dash style gate is blocking only on newly authored paths; the
inherited corpus is advisory until migrated (TK-025). The gate reports the outstanding count on
every run.
