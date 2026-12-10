# Decision log

Every decision that shapes this repository gets an id, a date, the reasoning, and its status. Ids
are stable and referencable ("see TK-007"). The log is append-only as a pair: this file holds the
decisions that bind, and an entry whose status becomes terminal moves once, verbatim, to its
archive in the archive directory under the docs root (TK-130). A decision that stops being right
is marked **Superseded** with a pointer and the reasoning, never deleted: the record of what was
believed, and why it changed, is the point.

Convention inherited from the `AR-LOG-NNN` tracker pattern, generalised (Goal G54).

---

Closed entries are kept in [the archive](../archive/decisions/log.md).

## TK-001. A dedicated repository, not the dotfiles subtree
**Date:** 2026-08-27. **Status:** Active.

`claude-shared-tooling-plan.md` (2026-06-11) recorded this as its **Open item 1**: "mac_dot_files
as the canonical home (vs. a new dedicated `claude-tooling` repo) - plan assumes mac_dot_files."
That item is now resolved in favour of the dedicated repository.

**Why.** Three limits made the subtree the wrong home once the toolkit had to serve work beyond
one Mac: it is welded to machine-specific dotfiles (shell, brew, service configs) that no
consumer wants; it holds personal and client data, so it can never be shared or published; and
it is consumed only by symlink, so a client repository's CI cannot run any of its gates.

**Consequence.** That plan's locked decision 1 ("Real files live in `mac_dot_files/claude/`,
symlinked into `~/.claude`") is **superseded**. The symlink mechanism itself is unchanged and
still correct; only the source of the symlinks moves.

## TK-002. Name: `salvadorcloud-ai-toolkit`
**Date:** 2026-08-27. **Status:** Active. Chosen by Giovanni over `sc-toolkit`,
`engineering-standards`, `sc-standards` and `agent-toolkit`. The name enters every consuming
repository's lockfile, so it is treated as stable.

## TK-003. Private now, public-ready by construction
**Date:** 2026-08-27. **Status:** Active.

The repository is private. It is built so that publishing is a one-step human decision at any
time: no personal, client or engagement data, Apache-2.0 from the first commit, public gitops
tier, and a public-readiness gate that runs on every change.

**Why build it public-ready when it is private.** Git history is permanent. A repository that
becomes public-ready later is not public-ready at all, because its history is not. The cost of
the discipline is paid once, at the start, or it cannot be paid.

**The flip is manual.** No automation makes this repository public.

## TK-004. Fresh history, no history extraction
**Date:** 2026-08-27. **Status:** Active.

The toolkit's content moves by copy, not by `git filter-repo` or subtree extraction.

**Why.** Preserving history would drag every past commit of `engagements.yaml`,
`secrets-registry.yaml` and the tracked-secret era of the dotfiles into a repository that must
stay publishable. Filtering after the fact is exactly the "still present, no longer working"
class of control this fleet rejects. Full history remains available in `mac_dot_files`, which
stays private.

## TK-005. Whole toolkit moves; instance data stays behind as templates
**Date:** 2026-08-27. **Status:** Active.

Skills, agents, gitops hooks, guards, scripts, schemas and standards move. The files that are
one instance's *data* ship as committed `.example` templates only, with the real values staying
versioned in `mac_dot_files` (private): the path and tier registries, the disclosure and claims
registries, personas, voice profiles, the secrets registry and the secret store.

**Why.** This is the repository's own `.env` / `.env.example` rule applied to itself. It is also
what makes TK-003 achievable while still honouring "the whole toolkit moves": those files were
never toolkit, they were the data one toolkit instance operates on.

## TK-006. Licence: Apache-2.0
**Date:** 2026-08-27. **Status:** Active. Chosen for the express patent grant and its status as
the default for tooling meant to be adopted. Copyright Giovanni Salvador.

## TK-007. Consumption: pinned vendoring installer plus lockfile
**Date:** 2026-08-27. **Status:** Active.

A consuming repository runs an installer that fetches a tagged version into its `.claude/` and
writes a lockfile recording exactly what it received. Git submodules were considered and
rejected: they are friction for anyone cloning a client repository, and they cannot express
profiles (a repository that wants only the CI gates, not the full agent set).

The machine-level symlink install (`install.sh`, formerly `install_claude.sh`) is retained
unchanged for user-level skills and agents. The two mechanisms serve different consumers.

## TK-008. Fleet updates: scheduled sweep, one PR per repo, no auto-merge
**Date:** 2026-08-27. **Status:** Active.

A scheduled routine walks the repository registry, bumps each stale lockfile, runs that
repository's own gate, and opens one pull request per repository with the changelog. Nothing
merges without a human.

**Why not auto-merge on green.** A toolkit change reaching every repository unreviewed means a
bad hook change can block work across the whole fleet before anyone sees it. Autonomy belongs in
discovery and preparation, not in the merge.

## TK-009. One repo profile, per-skill overlays
**Date:** 2026-08-27. **Status:** Active.

A repository states its facts once in a single profile (identity, tier, paths, surfaces,
boundaries, concurrency model). Each `.claude/<skill>.yaml` holds only what is genuinely
specific to that skill and inherits the rest.

**Why.** The ISMS repository carries six manifests, each restating repository facts, each free
to drift independently. That is the failure this prevents, and it is the single-source-of-truth
rule applied to a repository's self-description.

## TK-010. Resolution precedence, amended for portability
**Date:** 2026-08-27. **Status:** Active. **Amends** the chain in
`2026-06-12-project-agnostic-config-and-secrets.md` §2.

The plan's chain was: tool defaults < global config < repo manifest < repo local override.
The amended chain is:

```
repo local override  >  repo profile  >  global instance config (optional)  >  vendored toolkit defaults
```

**Why the change.** Under the original ordering, a global `~/.claude` outranks the toolkit's own
vendored defaults. On a stranger's machine or in a client's CI, that lets someone else's config
silently steer a gate. Making the global layer optional, and ranking it below the repository's
own declarations, is what makes "runs correctly with no `~/.claude` at all" true rather than
aspirational.

"More specific wins", the plan's actual principle, is preserved. A repository may additionally
declare itself self-contained, which skips the global layer entirely.

Every resolution records which layer answered. This is deliberately the same
resolution-order-with-provenance shape `sc-secret` already uses for secrets, so the fleet has
one idea, not two.

## TK-011. Scaffold on safe defaults, halt without them
**Date:** 2026-08-27. **Status:** Active. **Reconciles** an apparent conflict.

The config-and-secrets plan §4 says a tool with a missing manifest scaffolds it from a template,
proceeds on defaults, and reports. Goal G41 says a skill must fail rather than guess. These are
the same rule stated from opposite ends, and the reconciled wording is:

> Scaffold and proceed where a safe default exists. Halt where a required field has no safe
> default, naming the field and the file. Never fill a required field with a plausible value.

The plan's own words, "never silently invents values that have no safe default", already carried
this. No supersession is needed.

## TK-012. Evidence vocabulary: four-way superset
**Date:** 2026-08-27. **Status:** Active.

Three vocabularies existed across the fleet. The canonical set is
`[INTERNAL]`, `[PUBLIC]`, `[ASSUMPTION]`, `[UNVERIFIED]`, with `[NEEDS-SOURCE]` retained as the
unresolved-source marker. It subsumes book-builder's `[DOC]` / `[OBS as of date]`, whose dating
obligation is carried over as `as of <date>` on any time-sensitive claim.

Per-repo profiles select the subset in force. Shipping all three vocabularies would have left
the reviewer agents contradicting each other.

## TK-013. Default concurrency model: worktree
**Date:** 2026-08-27. **Status:** Active.

Two models ship. **Worktree per session** is the zero-config default. **Shared working
directory** (content-hash stale-read detection, edit-duration leases, scope claims, branch
guard, composed pull request) is opt-in.

**Why this default.** The ISMS repository's own superseded rule records the reasoning: worktrees
cannot share uncommitted work, which is exactly what sessions co-writing the same documents
need, but "in a repository with a build, the worktree model would be the right one." Most repos
in this fleet have a build, so the default follows the majority and the exception is declared.

## TK-014. Secret rotation out of scope, tracked separately
**Date:** 2026-08-27. **Status:** Active.

`secrets-registry.yaml` marks five entries `pending-migration` whose values sit in
`mac_dot_files` git history. This build does not perform the rotation.

**Why.** Rotation is a credential operation only Giovanni can perform, on live third-party
services, and blocking a repository build on it would stall unrelated work. Fresh history
(TK-004) means the new repository never inherits the exposure.

**What remains true and is not fixed by this work:** `mac_dot_files` must stay private
permanently, or those commits need rewriting and the credentials rotating. Tracked at
`docs/plans/inherited-debt.md`.

## TK-015. Efficiency observer is threshold-based
**Date:** 2026-08-27. **Status:** Active. The standing efficiency observer engages above a
declared run-size threshold rather than on every run: observing a two-file edit costs more than
it saves. The threshold is declared in the repo profile.

## TK-016. Extraction is demand-driven
**Date:** 2026-08-27. **Status:** Active. **Imported** from
`claude-shared-tooling-plan.md` Phase 5.

"Extract each the first time a second project needs it. Premature extraction is maintenance
without benefit." This governs what is allowed into this repository at all, and it is the main
defence against it bloating into a museum of one-off tools.

Corollary, from the same plan: when a tool is promoted, the project copy is deleted **in the
same change**, leaving a one-line pointer. No dual-source drift, not even briefly.

## TK-017. Git identity is declared and verified per repo
**Date:** 2026-08-27. **Status:** Active.

The machine carries two GitHub accounts, two SSH aliases with different keys, a global identity
and signing key, and at least one repository overriding both by hand. A fresh clone silently
inherits the wrong identity.

Identity (account, email, signing key, SSH alias, remote) is declared in the repo profile and
verified before any commit, push, pull request or `gh` call. A mismatch blocks the operation and
names which element is wrong.

`gh`'s active account is global mutable state shared by every concurrent session, so the guard
must also detect the case where another session has switched it underneath.

## TK-018. Five-PR sequence; cutover gated on explicit instruction
**Date:** 2026-08-27. **Status:** Active.

1. Foundation. 2. Extraction. 3. Contract (schemas, installer, guards).
4. Cutover of `mac_dot_files`. 5. Fleet rollout.

PR 4 repoints `~/.claude` and is the one genuinely risky step. It runs **only on an explicit
instruction**, with a backup taken first and no other live session, following the ordered
precondition shape of `claude-shared-tooling-plan.md` Phase 4d.

## TK-019. Prior plan inventories are stale; principles retained
**Date:** 2026-08-27. **Status:** Active.

`claude-shared-tooling-plan.md` locked decision 4 ("Repo-bound systems do NOT move") listed
cv-build, the book pipeline and the site NDA gate as staying put. Several have since been
promoted to `sc-*` user-level tools by later work.

The **principle** stands and is retained: repo-bound governance stays repo-bound, and a repo's
own locked rules are never edited from outside its process. The **inventory** in that plan is
stale as of 2026-08-27 and must not be read as current.

## TK-020. Instance data is inventoried explicitly, not by pattern
**Date:** 2026-08-27. **Status:** Active.

Which files are instance data is declared in an explicit list (`instance-manifest.yaml`), not
inferred from filename patterns.

**Why.** A pattern that is nearly right is the worst outcome here: it silently admits one
personal file into a publishable repository. An explicit list fails loudly when something new
appears that it does not classify, which is the correct direction to fail in.

## TK-021. `sc-engagement-boundary-audit` is not toolkit
**Date:** 2026-08-27. **Status:** Active.

Excluded from the extraction and left in the instance overlay. Its name, description and logic
are bound to one client engagement and one repository boundary, and its text alone would breach
G4 in a publishable repository.

The **pattern** it implements (audit the boundary between a repository and an excluded path
symlinked into it, and report every way material has crossed or could cross) is genuinely
generic and worth extracting. Per TK-016 that happens when a second project needs it, not now.

## TK-022. Uncommitted toolkit content in the source repository
**Date:** 2026-08-27. **Status:** Active.

`claude/hooks/` (the outward-send guard and its test) and the `sc-archive-chat` /
`sc-archive-check` skills were present on disk but **uncommitted** in `mac_dot_files` at
extraction time. They were copied here deliberately.

**Finding, recorded rather than silently fixed:** the machine-wide send guard was running from
an unversioned file. Had that working tree been lost, the control would have gone with it. This
is exactly the class of problem the extraction removes, since the toolkit is now versioned in
one place and installed from it.

## TK-023. `sc-network-pitch` and `sc-pitch-reviewer` are not shipped
**Date:** 2026-08-27. **Status:** Active.

Both are excluded from this repository and remain in the private instance overlay.

**Why.** They are not generic tools with a few personal references. Between them they carry 63
references to one person, a client list, engagement narratives, and exact internal figures
(a risk-reduction value, a customer count, a named integration). A pitch skill hardwired to one
person's CV is not reusable by anyone else, and its text alone breaches G4 in a repository that
must stay publishable.

This is an architecture judgement, not a shortcut: **instance data wearing a skill's clothes**.
The equivalent problem was already solved once for CV building, by making the candidate,
document set and pipeline come from a manifest.

**Queued, not dismissed.** Generalising the pitch methodology (the mode selection, the
capability menu, the sign-off discipline, the follow-up rules) into a manifest-driven skill is
worthwhile and the demand for it already exists, which satisfies TK-016. The trigger is a second
project needing outreach drafting. Tracked in `docs/plans/queued-generalisations.md`.

## TK-024. Client references removed from `sc-nda-check`
**Date:** 2026-08-27. **Status:** Active.

The NDA gate is genuinely generic and ships, but it named a specific client four times as an
illustrative example, and quoted what appears to be a real exact internal figure while
explaining why exact internal figures are forbidden.

Replaced with registry-driven conditions (`strict: true`,
`naming_verdict: forbidden-pending-consent`, `ranged_derived_internal`). The rule is unchanged
and is now stated in terms of what the registry declares rather than who the entity is, which is
how it should have been written in the first place.

**Recorded because it is the more interesting finding:** a document explaining that exact
internal figures are a fingerprint had one embedded in its own example.

## TK-025. The long-dash gate is staged, not retrospective
**Date:** 2026-08-27. **Status:** Active.

The rule is absolute: no em dashes or en dashes in prose. The gate that enforces it is staged.

**Why.** 1129 occurrences arrived with the extracted toolkit, across 122 files of skill and
agent instructions. Two options were available and both were rejected:

- Fail the gate on day one. A gate that fails against inherited content does not get adopted,
  it gets bypassed, and then it protects nothing.
- Replace every occurrence mechanically. A long dash becomes a comma, a colon, parentheses or a
  sentence break depending on the sentence, and a blind substitution across 122 files of
  behavioural instructions would degrade the tools themselves to fix punctuation.

So: blocking on `config/style-blocking-paths.txt` (everything newly authored, and everything
authored from here), advisory on the rest, with the backlog counted on every run so it stays
visible rather than becoming invisible.

**Flip condition.** When the advisory count reaches zero, remove the staging and make the gate
unconditional. This mirrors the documentation standard's own staged rollout of `conventions.md`,
and book-builder's staged dash gate, which is the precedent this follows.

## TK-026. Gate invocations live in one script per gate
**Date:** 2026-08-27. **Status:** Active.

The documentation checker is generic and takes six path arguments. Rather than repeat them in
the test suite, in CI, and in whatever a person types, the invocation lives in
`scripts/check-docs.sh`, reading this repository's paths from `.claude/docs-sync.yaml`.

**Why it matters more than it looks.** A gate invoked three ways is three gates. The first time
CI passes arguments the test suite does not, the result stops meaning anything, and nobody
notices because everything is still green.

## TK-027. The shared pre-push hook gained two steps and one fallback
**Date:** 2026-08-27. **Status:** Active. Amended by TK-121 for a declared scanner location with nothing at it.

- **Identity is verified immediately before the push** (step 0), not once at session start,
  because the forge's active account is global mutable state a concurrent session can move.
  Degrades to a warning where nothing is declared, so adopting the toolkit never breaks an
  existing repository on day one.
- **The token scan falls back to the toolkit's generic gate** when the canonical scanner is not
  present. Previously a public-tier repository on a machine without one specific checkout had an
  unusable hook: it failed closed with no path forward, which is the shape of control that gets
  disabled. It still fails closed, but only after trying a real alternative.

## TK-028. Execution doctrine is normative prose, not code
**Date:** 2026-08-27. **Status:** Active.

Re-verifying premises mid-flight, exiting a loop sideways, re-running the blast radius after a
pivot, and writing decisions down are behavioural rules. They are stated normatively in
`config/execution-doctrine.md` and marked **Partial** in the charter, not Enforced.

**Why not build a gate.** These describe judgement inside a run, and a script cannot tell a
considered pivot from thrashing. Marking them Enforced because a document exists would be
exactly the aspirational fiction the status column was introduced to prevent. The honest status
is that they are followed, and the charter says so.

## TK-029. The fleet sweep prepares, and the schedule is opt-in
**Date:** 2026-08-27. **Status:** Active.

`scripts/fleet-sweep.sh` is read-only by default. With `--prepare` it creates one branch per
stale repository, runs that repository's own gate, and commits with the verdict. It never pushes
and never merges (TK-008).

The cron entry is documented but **not registered**. A recurring job that touches every
repository on the machine should be something the operator switched on, and installing one
silently is the kind of change that is discovered rather than decided.

Two safety behaviours worth recording: a repository with a dirty working tree is skipped, because
a sweep must never commit somebody else's in-progress work; and each prepared commit carries the
repository's own gate verdict, so a failing upgrade is visible in the branch rather than at
merge time.

## TK-030. Advisory gates stay advisory where the heuristic is soft
**Date:** 2026-08-27. **Status:** Active.

`check-instructions.sh` (restated fleet rules) and `check-enumeration.sh` (filesystem walks)
report rather than block. `check-coverage.sh` blocks, because "does any gate claim this file
type" is a question with a definite answer.

**The rule this establishes:** a gate blocks when its question has a mechanical answer, and
advises when the answer needs judgement. A gate that blocks on a heuristic teaches people to
bypass gates, and a bypassed gate protects nothing. This was tested during the build: `sc-env`
initially flagged its own token-list *path* as a credential because the name contained "TOKEN".
The heuristic was narrowed. A guard that cries wolf on its own configuration is one people learn
to ignore.

## TK-031. Bulk adoption is one command, and it refuses more than it accepts
**Date:** 2026-08-27. **Status:** Active.

`sct adopt <dir>` adopts the toolkit in every eligible repository in a folder, scanning one
level deeper so grouped folders are covered.

**Why one command.** Adoption is per repository, so doing it by hand across a projects folder is
the kind of chore that gets started and not finished, leaving half a fleet governed and no
record of which half.

**Why two levels and not unlimited.** A bulk write should never wander further than a person can
predict from the command they typed.

**Why it skips so much.** Dirty working tree, exempt path, already adopted, or the toolkit
itself: each skipped with the reason printed. A bulk operation that silently does something
unexpected in twenty repositories is worse than one that does nothing. `--dry-run` writes
nothing and is the documented first step.

**What it never does.** Push, merge, or touch a default branch. Each repository gets its own
branch and its own commit, and adoption remains a change that repository's owner reviews
(TK-008). On failure in any repository, that repository is restored to where it started.

## TK-032. The worktree concurrency model ships; the shared model is queued
**Date:** 2026-08-27. **Status:** Active.

`sct session start|list|end` implements the default model (TK-013): a worktree and a branch per
session, so one session's checkout cannot move another's ground.

**The shared model is not built yet**, and a repository declaring it is **refused** by these
commands rather than silently handed worktree behaviour that does not fit. That refusal is the
important half: the wrong isolation model applied quietly is worse than none, because the
sessions believe they are protected.

**What `end` will not do.** Remove a worktree with uncommitted work. It stops and says so.
Deciding whether unfinished work is worth keeping is not a decision a cleanup command gets to
make.

## TK-033. A template check must test tracking, not presence
**Date:** 2026-08-27. **Status:** Active. **Found by CI, not by review.**

Four instance templates (`config/facts/*.example`) were never committed. `.gitignore` carried
`config/facts/`, and **git cannot re-include a file whose parent directory is excluded**, so the
`!**/*.example` negation was powerless and `git add -A` silently skipped them.

The instance contract check passed locally and failed in CI, because it tested
`os.path.exists()`. On the machine that authored the files they are always present; only a fresh
clone tells the truth.

**Two fixes, and the second is the transferable one:**

1. `.gitignore` now excludes the four instance files by name rather than their directory.
2. The validator checks the template is **tracked**, and distinguishes "does not exist" from
   "exists but is not tracked", naming the likely cause. A check that consults the working tree
   passes exactly where it must not.

**Why this is recorded rather than quietly fixed.** It is the same failure mode as the guard
that was running from an uncommitted file (TK-022): something present on one machine, absent
everywhere else, and invisible to every check that looks at the disk instead of the repository.
Any future check written here asks git, not the filesystem.

## TK-034. A test may not depend on the machine running it
**Date:** 2026-08-27. **Status:** Active. **Found by CI.**

The fleet-sweep test passed locally and failed in CI, because it read the operator's real
registry. An authoring machine has one; a CI runner does not.

Replaced with a fixture registry supplied through `CLAUDE_CONFIG_HOME`, asserting both paths
explicitly: reporting on an uncovered fleet succeeds, and a missing registry is refused.

**The pattern, twice in one build.** TK-033 was the same shape: a check that consulted the
authoring machine's disk instead of the repository. Both passed locally and failed in CI, which
is the good outcome. The rule this establishes: a check or a test reads the repository or a
fixture it created, never the machine it happens to be running on.

## TK-035. gitleaks-action v3 researched before merge
**Date:** 2026-08-27. **Status:** Active.

A major bump, so it was researched rather than merged on a green tick, per the repository's own
policy on majors.

v3.0.0 is a **runtime migration only**, Node 20 to Node 24: the release notes state no changes
to inputs, outputs or behaviour. The pinned SHA was verified against the tag ref rather than
trusted from the bot's comment.

**It was also time-sensitive.** GitHub removes Node 20 from hosted runners on **2026-09-16**,
after which v2 stops working regardless of any opt-out flag. Holding it was the riskier option.

Recorded here rather than as a pull-request comment: the outward-send guard refused
`gh pr comment`, correctly, because a comment is published speech attributed to the operator.
The guard's own instruction, "put the text in the working tree", is what this entry is.

## TK-036. skills, agents, scripts and config are merge points, not symlinks
**Date:** 2026-08-27. **Status:** Active. **Found while preparing the cutover.**

The installer previously linked whole directories into the config home. That would have made the
cutover destructive: the toolkit deliberately does not ship three instance-bound tools, and
linking `skills/` at the toolkit would have made them **disappear from the machine**.

These four are now real directories holding one symlink per item, so both sides stay visible.
Where a name exists on both sides the instance wins, and the installer prints `OVERRIDE`: an
instance must be able to override a fleet tool, but never silently.

Two further behaviours the tests pin: a link whose source has gone from both sides is removed
rather than left dangling, and a second run changes nothing.

**The general point.** The cutover was designed to be content-preserving, so a session running
during the swap sees the same set of tools before and after. That is what made it safe to do on
a machine with other live sessions.

## TK-037. An installer wrote into its own source tree, through a symlink
**Date:** 2026-08-27. **Status:** Active. **Caught by a gate, during a rehearsal.**

Preparing the cutover, the installer linked `config/voice` into the config home as a whole
directory, then merged the instance's voice profiles per item into that same path. The path was
by then a symlink to the toolkit's own `config/voice`, so the merge wrote **through** it: the
toolkit's `core.md` was replaced by a symlink to the instance copy, the real file was moved
aside as a `.bak`, and two instance profiles appeared inside this repository.

Worse, a `git add -A` then committed all of it. `core.md` was committed with mode `120000`.

**How it was caught.** Not by review. `check-coverage.sh` failed on an unrecognised file type,
`.20260827195126`, which was the backup's extension. The gate that asks "does anything claim
this surface" found a problem it was not written to look for, which is the argument for having
it at all.

**Three fixes:**

1. `config/voice` is a merge point like the others, never a whole-directory link.
2. `check-coverage.sh` now blocks on **any tracked symlink pointing outside the repository**,
   with a test pinning it. Content reachable only through a link is not really in the
   repository: it is missing from every clone and broken on every other machine.
3. The commit was repaired before it left the machine.

**The lesson worth keeping.** This is why the cutover was rehearsed into a temporary config home
first. The same sequence run directly against `~/.claude` would have corrupted the source
repository while several sessions were live.

## TK-038. A tool installed onto PATH is invoked through a symlink
**Date:** 2026-08-27. **Status:** Active. **Found by the cutover, not by the tests.**

`sct` resolved its own home from `dirname "${BASH_SOURCE[0]}"`. Installed onto PATH as a
symlink, that is the **link's** directory, so the tool looked for its library in
`~/.local/lib` and failed on the first call after cutover.

Both `bin/sct` and `lib/common.sh` now walk the symlink chain by hand. `readlink -f` was
avoided: the BSD readlink on older macOS has no `-f`, and a portability tool that is not
portable is worse than none.

**Why the tests missed it.** Every test invoked the script by its real path, which is not how
anyone actually runs it. A test now invokes it through a symlink, which is the shape of the
real installation.

**Transferable:** test the installed form, not the source form. The two differ in exactly the
ways that break.

## TK-039. A refused push reported success, because it was piped
**Date:** 2026-08-27. **Status:** Active.

A commit carrying the symlink fix (TK-038) never reached the remote, and the loss was not
noticed until the merged branch was missing a test.

**What happened, in order.** The forge account drifted to the wrong user, as it had twice
before. The identity guard did its job and refused the push. But the push had been run as
`git push … 2>&1 | tail -2`, so the exit status observed was **`tail`'s, not git's**: zero. The
refusal was in the output nobody re-read, and the work was presumed landed.

**Two separate lessons, and the second is the uncomfortable one.**

1. The guard worked. Three times now it has caught the shared forge account being switched by
   another session (TK-017's exact scenario).
2. A gate is only as good as the exit status someone actually reads. Wrapping a gated command in
   a pipeline discards the very signal the gate produces. `set -o pipefail`, or do not pipe a
   command whose failure matters.

**Recovery.** The commit was still reachable through the reflog and was cherry-picked back. Had
it been garbage-collected first, it would have been rewritten from scratch.

**The general form:** an automated check that reports through a channel nobody reads is
indistinguishable from no check. That is the same failure the outward-send guard's own comments
warn about, in a different costume.

## TK-040. Bulk adoption works in a worktree, never in the repository's checkout
**Date:** 2026-08-27. **Status:** Active.

`sct adopt` originally ran `git switch -c` in each repository. Across a projects folder that
would have switched the branch under every repository at once, including ones another session
was actively working in.

That is the precise failure the concurrency model exists to prevent (TK-013): "a checkout in one
session moves the ground under every other, and none of them find out." Having written that
down, the bulk command was about to do it to the whole fleet.

Adoption now creates a worktree, works there, commits, and removes the worktree. Each
repository's HEAD, branch and working tree are exactly as they were found; only a new branch
exists. Four assertions pin it: original branch preserved, adoption branch created, working tree
clean, worktree removed.

A repository with uncommitted work is still skipped. A worktree makes it technically safe, but
uncommitted work signals someone mid-task, and a bulk operation should not add branches to a
repository somebody is in the middle of.

**Worth noticing:** the rule was already written and still nearly violated, because it was
written about sessions and this was a script. A rule stated for one actor applies to every actor.

## TK-041. Switching a branch changed the machine's SSH identity
**Date:** 2026-08-27. **Status:** Active.

Mid-cutover, every `gio-salvador` repository started reporting **"Repository not found"** over
SSH, including ones that had just been pushed successfully.

**The chain.** `~/.ssh/config` is a symlink into the dotfiles repository, and has been since
February 2025. Checking out an older branch there replaced the live SSH configuration with that
branch's version, which predated a fix another session had already landed on `main`. So a
routine `git checkout` silently changed which identity the machine authenticates as.

The underlying fix, already on `main`, was `IdentitiesOnly yes`. Without it the agent's key is
offered before the host block's `IdentityFile`, the forge accepts it, and every request runs as
the other account. The agent held only the client key, so every personal repository read as
missing.

**Two lessons.**

1. **A repository whose working tree drives live machine configuration has effects outside
   git.** Branch switching there is a configuration change, not a source-control operation. It
   strengthens the worktree default (TK-013) considerably: a worktree would have left the live
   config untouched.
2. **The identity guard was checking the wrong thing.** It compared the alias in the remote URL,
   which says which host block ssh will *read*, not which key ssh will *offer*. It now verifies
   the **effective** identity by asking the forge who it thinks you are, and names
   `IdentitiesOnly yes` as the fix. It degrades rather than blocking when ssh or the network is
   unavailable: a guard that fails closed on a flaky network is a guard people disable.

**Not a regression introduced here:** the fix was already on `main`; the local branch was simply
behind, and no local commit was lost.

## TK-042. Manifest schemas are written against the real manifests, and are deliberately open
**Date:** 2026-08-27. **Status:** Active.

Seven schemas now exist under `schemas/manifests/`, covering the manifests that eleven of the
twenty-three manifest-consuming skills read. `sct validate` checks every `.claude/<name>.yaml`
against its schema and **reports the ones with no schema yet**, so the gap stays visible while
the set is filled in.

**Written against reality, not against the documentation.** Each schema was validated against
every real manifest in the fleet before being committed. That immediately produced three
findings the prose had not:

- The validator **crashed** on four manifests. JSON Schema allows `"type": ["string", "array"]`,
  and the implementation used the list as a dictionary key. Real manifests use the union form
  constantly; the documentation examples never did.
- `plan-review.lenses` is keyed **by lens id** in every real manifest, not a list as the skill's
  example shows.
- `open-pr.pre_pr_checks` entries can be objects carrying a condition, not only bare strings.

All three were the schema being wrong about the world. Writing them from the documentation alone
would have shipped a validator that rejected every working configuration.

**The looseness is deliberate.** These schemas require the keys a skill cannot run without,
type-check the keys it understands, and permit keys they do not know. Closing them would fail
manifests that work today, and a validator that blocks correct configurations gets switched off,
after which nothing is validated at all. The strictness that matters is the required set: a
missing field with no safe default halts the skill.

**Remaining:** thirteen manifests still have no schema. They are named by `sct validate` on any
repository that uses them.

## TK-043. A staged gate's list belongs to the repository being checked
**Date:** 2026-08-27. **Status:** Active. **Found by running the gate outside the toolkit.**

`check-style.sh` read its blocking-path list from the toolkit and applied it to whatever
repository it was run in. So a consuming repository was judged against **the toolkit's own
migration state**: paths like `README.md` and `docs/` blocked immediately, against content that
repository never agreed to migrate.

Every repository adopting the toolkit would have failed this gate on the first run. That is
exactly how a staged gate stops being staged and starts being bypassed, which TK-025 exists to
prevent, undone by reading the list from the wrong place.

The list now comes from the repository under check (`.claude/style-blocking-paths.txt`). A
repository that has declared nothing gets an **all-advisory** run: the backlog is counted and
visible, and nothing blocks until that repository says what it has migrated. The toolkit's own
list still governs the toolkit.

**Also fixed here:** the list was re-read from disk once per finding, turning an O(findings)
check into O(findings x prefixes) with a file read each time. On a repository with several
thousand occurrences it ran for minutes, which is indistinguishable from broken. Hoisted out of
the loop: 1059ms on an 8119-finding repository, from never finishing.

**The general shape, twice in one change:** a shared gate must read its policy from the thing it
is judging, and must not do per-item work that can be done once.

## TK-044. `sct init` named the directory, not the repository
**Date:** 2026-08-27. **Status:** Active. **Found by reading the output of a real run.**

Every repository adopted in the first real fleet run got a profile saying
`name: <repo>--adopt-0.3.0`.

`init` derived the name from `basename` of the directory it ran in. That was correct until
adoption moved into a worktree (TK-040), at which point the directory is the worktree's, not the
repository's. One fix quietly broke another, in a field nothing validated because a name is a
free string.

Now: the remote slug where there is one, then the **main** working tree's directory, then the
current directory. A test pins that the profile names the repository even when written from a
worktree.

**Why this is the entry worth reading.** Every gate passed. Schemas validated, tests were green,
the adoption reported success in six repositories. It was caught by *looking at what was
produced*, which is the check no gate performs.

## TK-045. Overriding a policy takes a named flag and says so
**Date:** 2026-08-27. **Status:** Active.

Adoption was asked for on a repository the registry marks **exempt**, and on one with
uncommitted work. Both are deliberate refusals, so both overrides are deliberate too:
`--include-exempt` and `--allow-dirty`. Each prints what it is overriding, per repository, rather
than quietly proceeding.

A third change made the first usable: **a single repository is a valid target**. Without it,
adopting one exempt repository would have meant running `--include-exempt` across its whole
parent folder and sweeping in every other exempt repository there, which is precisely the
over-broad bulk write this command is otherwise careful to avoid.

**What an override does not do.** Adoption only *declares*: a profile, a lockfile, a vendored
copy, on a branch. It never attaches hooks or scanners, so adopting an exempt repository leaves
the exemption's actual protection untouched. `sct init` now records `tier: exempt` for such a
repository rather than writing `private`, which would be a quiet reclassification of a policy
decision somebody made on purpose.

**One hazard worth stating** for a repository holding personal material: a worktree materialises
a second full checkout for the duration of the adoption, including any protected subtree. It is
removed immediately afterwards, but it exists on disk while the command runs.

## TK-046. Adoption wrote a value that secret scanning refuses
**Date:** 2026-08-27. **Status:** Active. **Caught by gitleaks, on a client repository's push.**

The first adoption push to a repository with secret scanning was **refused**. The finding was
the profile's `signing_key`: a 40-character GPG **fingerprint**.

A fingerprint is public by design. It is also forty high-entropy hexadecimal characters, which
is indistinguishable from a generic API key to any scanner, so gitleaks blocked the push. This
was not specific to one repository: adoption would have tripped the gate in **every** repository
whose git config stores the key as a fingerprint.

**Two changes, and neither is an allowlist.**

1. `sct init` records the **long key id**, the last 16 characters, when git holds a full
   fingerprint. It names the same key, git accepts it, and most configurations already hold that
   form.
2. The identity guard compares signing keys by **suffix**, in both directions, so a profile and
   a git config may legitimately hold different forms of the same key. An unrelated key is still
   a mismatch, and a test pins both.

**Why not allowlist it.** Suppressing a scanner finding to make our own output acceptable teaches
the wrong lesson and leaves the next tool with the same problem. The value was avoidable, so it
was avoided.

**Worth noting:** the finding was a false positive, and the gate was still right to fire. It
caught a real defect (a tool injecting high-entropy strings into every repository it touches) by
way of a claim that was technically wrong.

## TK-047. The ssh alias captured the user prefix
**Date:** 2026-08-27. **Status:** Active.

`sct init` recorded `ssh_alias: git@github.com.d1` where the alias is `github.com.d1`. The alias
is the **host**, not the whole `user@host` prefix.

Nothing failed, which is why it survived: the identity guard tests the alias with a substring
match against the remote URL, and `git@github.com.d1` is a substring of
`git@github.com.d1:org/repo.git`. So a wrong value sat in every profile written from an aliased
remote and every check passed.

Fixed, with three assertions on what `init` infers: the alias is the host, the signing key is the
long key id rather than a fingerprint (TK-046), and the name comes from the remote slug (TK-044).

**Three defects in the same function, none of which failed a test.** They were found by reading
the file it produced. That is now pinned, because reading the output is not something a gate does
and is not something to rely on doing twice.

## TK-048. Coverage is a property of the repository, not of the checked-out branch
**Date:** 2026-08-27. **Status:** Active.

`sct audit --all` reported **0 of 6 covered** immediately after four adoption pull requests had
merged. Every answer it gave was true and none of them was useful: it read
`.claude/profile.yaml` from the working tree, and those repositories were on feature branches or
simply had not pulled.

A fleet audit that reports a repository as ungoverned because somebody is mid-task on a branch
will be ignored within a week, and an ignored audit is the same as no audit.

It now falls back to the default branch and says where it found the declaration
(`stale (on origin/main)`), so the report distinguishes *not adopted* from *adopted, and this
checkout has not caught up*.

**The recurring shape, now four times over:** a check that consults the local working tree
answers a question about one machine's current state, when the question was about the
repository. TK-033 was the same error about tracked files, TK-034 about a test's fixtures, and
TK-043 about which policy applies.

## TK-049. Adoption forked from HEAD, not from the default branch
**Date:** 2026-08-27. **Status:** Active. **Caught before running, by thinking about who is on what branch.**

`git worktree add -b <branch> <dir>` defaults to **HEAD**. Adoption therefore forked its branch
from whatever the repository happened to have checked out. Two of the repositories due for a
refresh were on feature branches, so their adoption pull requests would have carried unrelated
in-progress work.

Adoption now forks from the default branch, and "already adopted" is read from the repository
rather than the checkout, so a repository is not re-adopted merely because its author is
mid-task on a branch.

**Fifth instance of the same mistake.** TK-033 (tracked files), TK-034 (test fixtures), TK-043
(which policy applies), TK-048 (coverage), and now this. Every one asked the local working tree a
question that was about the repository. It is worth stating as a rule rather than rediscovering:
**when a tool asks about a repository, it reads git; when it asks about right now, it reads the
working tree. Confusing the two is the most common defect in this codebase.**

## TK-050. A dry run must predict what the real run does
**Date:** 2026-08-27. **Status:** Active.

`sct adopt --dry-run` reported `would adopt` for a repository where the real run would have
refused, because the existing-branch check sat *after* the dry-run early return.

`--dry-run` is the documented first step for a bulk operation across a whole projects folder. A
preview that disagrees with the real run is worse than no preview: it is trusted, and it is
wrong. The check now runs before the return, so the preview and the execution take the same
decisions.

## TK-051. The repository was not using its own pull-request skill
**Date:** 2026-08-27. **Status:** Active. **Raised by Giovanni, not by any gate.**

Every pull request in this repository, nineteen of them, was opened with a raw `gh pr create`.
The toolkit ships `sc-open-pr` precisely so that pull requests carry their pre-steps, their
pre-PR gate and their declared commit trailer, and none of that ran.

Compounding it, this repository had **no `.claude/open-pr.yaml`**, so even invoking the skill
would have found no pre-steps declared. The most conspicuous consequence would have been
`sc-docs-sync` never running before a PR, leaving derived reference pages to drift from their
sources.

**Why nothing broke.** The documentation gate runs in CI and in the test suite, so drift would
have failed the build. That is enforcement after the fact, not the declared workflow, and
treating the second as though it were the first is how a documented process quietly stops being
real.

**Fixed here** by declaring the manifest: `sc-docs-sync` as an always pre-step, `tests/run.sh` as
the pre-PR check, and the commit trailer.

**The uncomfortable part.** This is the repository whose entire purpose is that principles ship
with their enforcement, and its own most-used workflow was unenforced for nineteen pull requests.
Nothing detected it. It was noticed by a person asking whether the thing that was supposed to
happen was happening.
## TK-052. The gitops rule became a guard
**Date:** 2026-08-27. **Status:** Active.

TK-051 recorded that nineteen pull requests were opened here with a raw `gh pr create`, bypassing
`sc-open-pr` and everything it carries, and that no gate noticed. Declaring the manifest fixed
what was missing; it did not fix what allowed the bypass.

`hooks/gitops-via-skills.sh` denies `gh pr create`, `gh pr merge`, `gh pr edit|ready|close|reopen`
and `gh repo create|delete|archive|edit`, naming the skill that owns each. Reads and local git are
untouched: they are the skills' own building blocks, and a guard that blocked them would block the
skills it protects.

**How a skill gets through, and why that shape.** The declaration rides on the invocation:
`SCT_VIA=sc-open-pr gh pr create ...`. An environment variable set in an earlier tool call cannot
reach a PreToolUse hook, and a marker file would be state to clean up. On the invocation it is
visible in the transcript.

**The bypass is left open on purpose.** Anyone who types the prefix passes. This guard is aimed at
the accidental bypass, which is the one that happened; a deliberate override is a considered act
that appears in the record, exactly like `GITOPS_ALLOW_MAIN=1`. A guard with no override is worked
around instead, and a worked-around guard protects nothing while appearing to protect everything.

Thirteen assertions pin it, including that prose merely mentioning `gh pr create` is not an
invocation, and that it fails closed on input it cannot read.

**What this does not solve.** The guard runs where the hook is wired. `settings.json` is a Claude
Code runtime file the installer deliberately does not manage, so wiring it is a manual step, once,
per machine. That is a real limit and is stated rather than papered over.

## TK-053. Adoption reported success for a repository where nothing was committed
**Date:** 2026-08-28. **Status:** Active. **Found by reading a branch, not by any gate.**

The fleet refresh reported `salvador-cloud-site  adopted on chore/adopt-toolkit-0.3.6 (0 field(s)
need you)`. The branch existed. It pointed at that repository's own last commit, and contained no
profile, no lockfile and no vendored copy. **Nothing had been committed.**

Two independent defects, and the second is much the worse.

1. **A worktree holds only tracked files.** That repository's pre-commit runs a containerised
   lint that reads `.env`, which is gitignored by design and therefore absent from the worktree.
   The commit failed. Adoption now carries `.env` and `.env.local` across so a repository's own
   gates can run.
2. **The commit's exit status was never checked.** The command sat inside an `if` testing only
   `init` and `vendor`, so a rejected commit fell through to the success path and printed
   `adopted`. Now checked: a refused commit is a **FAILED** row carrying the repository's own
   error, the branch is deleted, and the run's failure count reflects it.

**Why this is the most serious defect so far.** Every earlier one produced a wrong value or a
noisy report. This produced a **confident false success**: a fleet report saying six repositories
were adopted when one was not, in a tool whose entire purpose is telling you the state of your
repositories. A report that is wrong is worse than no report, because it is acted on.

**And no gate could have caught it.** The tests, the schemas, the audit, CI: all green throughout.
It was found by reading a branch that the tool said was fine. That is now pinned by a test using a
repository whose hook refuses commits.

## TK-054. `git add -A` in a shared checkout committed another session's work
**Date:** 2026-08-28. **Status:** Active. **Self-inflicted, in the repository that documents the rule.**

A release commit here used `git add -A`. Another session was concurrently merging two skills and
had **deleted `skills/sc-archive-check/` in the working tree without committing it**. The wildcard
stage swept that deletion, its doc page and its schema into a commit whose stated contents were a
version bump and a changelog entry.

It surfaced as a skill count dropping from 30 to 29 in a gate's output, and as a docs gate that
failed once and passed a minute later: the shared tree was mid-edit by someone else, so the same
check saw different states seconds apart.

Repaired by undoing the commit and recommitting with explicit paths. The other session's work was
left exactly as found, uncommitted.

**The rule this repository already stated and I did not follow:** in a checkout that may be
shared, stage the paths you intend, never `-A` or `.`. The concurrency doctrine says a session
must not move the ground under another; committing their unfinished work is a sharper version of
the same failure, because it *publishes* it.

**Second-order lesson.** The toolkit's answer to concurrency is a worktree per session (TK-013),
and its own maintenance was being done by switching branches in one shared checkout. The worktree
model is not only for agents writing content; it is for anyone editing a repository somebody else
is also editing, including whoever maintains the toolkit.

## TK-055. The test suite rewrote the identity of the repository it was testing
**Date:** 2026-08-28. **Status:** Active. **Found by a guard refusing a push.**

This repository's git config was discovered holding `user.email a@b.c`, `user.name t`, and a
signing key belonging to an unrelated identity. Those are fixture values from `tests/run.sh`.

A fixture addresses itself as `git -C "$dir" config ...`. When such a path resolves to empty or to
a directory that no longer exists, git falls back to the **current directory**, and the current
directory was the repository under test. The same mechanism later wiped a worktree's index when a
fixture's `git rm` landed on it.

No commit carried the wrong identity: the merges are authored by the forge's squash author, and
the guard refused the first push made under the contaminated config, which is how it was found at
all.

**Two changes, one structural and one detective.**

1. **The suite runs from a scratch directory**, never from the repository. A mis-scoped command
   now lands somewhere nobody cares about. Assertions that are genuinely *about* this repository
   say so explicitly through an `in_repo` helper, which also makes them easier to read.
2. **The suite asserts, at the end, that the repository's git identity is exactly what it was at
   the start.** Detection, in case something finds another route in.

**The wider point.** A test suite is the one program routinely pointed at the source tree that
produced it, and it is trusted precisely because it is supposed to be inert. This one was not, and
nothing in the repository was watching for that. Fixtures write; the question is only where.

## TK-057. Two gates failed in every repository that adopted them
**Date:** 2026-08-28. **Status:** Active. **Found by running the vendored gates in a host, before wiring them into its CI.**

Wiring enforcement into the first consuming repository, two of the vendored gates failed there
while passing here.

- **`check-public-ready`** blocked on a missing `instance-manifest.yaml`. Only the toolkit carries
  an instance inventory; a consuming repository has no instance data to keep out, so there was
  nothing to compare against and nothing wrong. It now warns and runs its remaining checks, and
  `--strict` still refuses so the toolkit's own CI keeps full coverage.
- **`check-coverage`** flagged `.claude/toolkit.lock` as an unclaimed surface, and would have
  judged every vendored file by the host's ownership table. Vendored content belongs to the
  toolkit and is gated in the toolkit's own CI; re-judging it produces findings the host's author
  cannot act on, in files they did not write. That directory is now skipped, and `.lock` is
  claimed.

**Same shape as TK-056, one release later.** A tool that installs itself into other repositories
inherits their gates and imposes its own. Both directions have to work: what it vendors must
satisfy every gate its hosts run, and every gate it ships must be correct in a repository that is
not it. Our CI proved neither, because our CI only ever runs against the toolkit.

**What would have caught it earlier:** running the gates inside a consuming repository. That is now
what the enforcement wiring does, so the next one of these fails in CI rather than in someone's
afternoon.

## TK-058. A gate a host never agreed to must not fail its build
**Date:** 2026-08-28. **Status:** Active. **Third instance of one pattern; stating the rule rather than patching again.**

Wiring the vendored gates into the first host turned up two more of the same kind:

- `check-public-ready` flagged **the toolkit's own secret accessor**, `sc-secret`, as a tracked
  secret-shaped file, because vendoring moved it to a path its exemption list did not name. The
  fix is not a longer list: **vendored content is skipped entirely**, in every check, because it
  is gated in the toolkit's own CI and the host's author cannot act on findings in files they did
  not write.
- `check-coverage` demanded an owning gate for `.mjs`, `.gitmodules`, `.gitkeep` and an
  extensionless data file. The shipped ownership table is the toolkit's, and a host legitimately
  has types the toolkit never has. Editing that table inside a vendored copy would be lost on the
  next upgrade.

**The rule, now stated once instead of rediscovered per gate.** A gate ships in one of two modes:

1. **Universal**: it asserts something true of any repository (no secret in git, no tracked
   symlink escaping the repository, identity matches the declaration). It blocks everywhere.
2. **Declared**: it asserts something only the repository can define (which paths are migrated,
   which file types have owners). It is **advisory until that repository declares**, and blocking
   after.

`check-coverage` moves to mode 2, reading `.claude/coverage-owners.txt`, exactly as the long-dash
gate reads `.claude/style-blocking-paths.txt` (TK-043). Both block in the toolkit, which declares
its own.

**Why this keeps recurring.** Our CI only ever runs the gates against the toolkit, where every
declaration exists and no content is vendored. A gate is not proven by passing in the repository
that wrote it. The enforcement wiring closes that, at last, by running them in a host.

## TK-059. Adoption became enforcement
**Date:** 2026-08-28. **Status:** Active.

`book-builder` now runs the toolkit's gates in its own CI, from the vendored copy pinned in its
lockfile, on a runner with none of this machine's configuration. Until now "adopted" meant
*declared*: a profile and a pinned version, with nothing running them anywhere but here.

**Universal gates block** there: profile validity against its schema, publication safety,
hardcoding and secret placement, tool namespacing. **Declared gates report** until that repository
says what it has migrated: 8119 long dashes and four unclaimed file types, both visible and
neither failing its build.

This is what closes G3 and G23. Portability was previously an assertion checked only by the
machine that wrote it; it is now a passing job on a runner that has no `~/.claude`, no instance
overlay, and no access to the author's identity or keys.

**It also cost four defects to get there**, each invisible to our own CI because our CI only ever
runs the gates against the toolkit: templates whose links failed the host's docs gate, a gate
blocking on an inventory only the toolkit has, a gate judging vendored content by the host's
rules, and a gate flagging the toolkit's own secret accessor as a secret. The wiring is therefore
not just enforcement for that repository, it is the first test the gates ever had.

## TK-060. Starting a container runtime is composed, never a side effect
**Date:** 2026-08-28. **Status:** Active.

One repository's pre-commit is a containerised lint, so adoption there failed whenever the
runtime was down. `scripts/with-container-runtime.sh` starts it, runs a command, and stops it
again if it was not running to begin with, passing the command's exit status through untouched.

**It is a wrapper, not a feature of adoption.** Booting a virtual machine as a side effect of a
command whose job is to write two files would be a genuine surprise, and a tool that silently
starts infrastructure is one people stop trusting with anything else. The operator composes it:
`with-container-runtime.sh sct adopt <repo>`.

**Restoring state is the whole contract.** If the runtime was already up it stays up; if this
started it, it stops it, on every exit path including a failure or an interrupt. A helper that
leaves a virtual machine running because the thing it wrapped failed is worse than no helper: the
cost shows up later, on someone else's battery, with no explanation attached.

The test exercises the live path **only when a runtime is already available**, so running the
suite never boots one.

## TK-061. A worktree is invisible to a host's containerised hooks
**Date:** 2026-08-28. **Status:** Active, narrowed by TK-129: the site, the host it was written for, no longer needs it.

With the container runtime finally up, the site's adoption still failed, now with
`Current directory is not a git directory!` from inside its own pre-commit container.

A worktree's `.git` is a **file** containing a path to the real git directory, which sits outside
the worktree. The repository's hook mounts only the working directory into its container, so git
inside sees a `.git` pointing at a path that does not exist there. The worktree model, which
exists precisely to keep adoption out of everyone's way, is unusable for a host whose tooling
runs in a container.

`--in-place` adopts in the repository's own checkout instead: opt-in, refuses a dirty tree
because unlike the worktree path it genuinely moves the checkout, and returns the checkout to the
branch it was on, on success and on failure alike.

**Why it is a flag and not a fallback.** Silently switching to a mode that moves someone's
checkout, because a commit failed for a reason the tool inferred, is exactly the sort of helpful
guess that loses work. The failure is reported, the operator chooses.

**The pattern, again:** the default is right for most hosts and wrong for one, and the honest
response is an opt-in alternative rather than a cleverer default.

## TK-062. The instruction check was mostly wrong, so it was fixed before its findings were
**Date:** 2026-08-28. **Status:** Active.

`check-instructions.sh` reported fifteen restated fleet rules. Reading them, almost all were
ordinary **use** of a term rather than a **restatement** of its rule: a writer agent inserting a
`[NEEDS-SOURCE]` marker is doing its job, not publishing a second definition of the marker.

An advisory gate that is mostly wrong is one people stop reading, and acting on fifteen findings
of which eleven were noise would have made the instructions worse. So the instrument was fixed
first: a finding now requires a **normative** sentence (must, never, always, do not) about the
owned concept, with code spans stripped so a marker's own template text does not count, and lines
that already point at the owner excluded.

Four survived, and they split three ways:

- **`sc-editor`** restated the voice invariants, numbers and banned-word list included, in a file
  that has already loaded `config/voice/core.md`. That is a second source of truth that will
  drift. It now enforces the owner and states only the judgement the owner does not cover.
- **The efficiency rule** in two files is load-bearing exactly where it sits: it is the single
  rule those components exist to hold. It stays, and now **cites its owner**, so it is one rule
  written twice on purpose rather than two rules that can disagree.
- **One was the marker's own template**, and the checker was wrong.

**The lesson worth keeping.** When a check produces a list, read the list before working it. The
first question is not "how do I fix these fifteen" but "are these fifteen real". Here, four were.

## TK-063. The vendored copy failed a host's markdown linter
**Date:** 2026-08-28. **Status:** Active. **Third instance of one pattern; the fix is to vendor less.**

The site's adoption pull request failed its `Install + lint + typecheck + build` job. The errors
were `MD060/table-column-style` in `.claude/toolkit/config/docs/standard.md` and
`config/docs/templates/docs-index.md`: table pipe spacing, in files nobody in that repository
wrote, reads, or can act on.

This is the third time host tooling has judged vendored content: their docs gate found dangling
links in our templates (TK-056), our own gates judged their files by our tables (TK-058), and now
their linter judges our prose.

**The fix is not another exclusion.** Asking every adopter to add `.claude/toolkit/` to
markdownlint, and then to prettier, and then to whatever they adopt next, pushes an unbounded
chore onto every host. The gates profile simply should not have contained prose: the
documentation standard and the scaffolding templates are for people, and the gates never read
them.

The rule is now absolute rather than a list of exceptions: **the gates profile contains no
markdown at all**, enforced after the copy and asserted by a test. `--profile full` still ships
the prose for a host that wants to scaffold from it. Vendored surface drops from 62 files to 55.

**The general form, now stated three times over:** every file a tool installs into someone else's
repository is a file their tooling will judge. The safest vendored file is the one not vendored.

## TK-065. Runs are measured, so optimisation can cite evidence
**Date:** 2026-08-28. **Status:** Active.

`config/run-record.md` defined a measurement format and nothing produced one, which left every
claim about efficiency an impression. `sct record append` validates a record against
`schemas/run-record.schema.json` and appends it; `sct record summary` reads them back.

**The summary interprets rather than counts.** Units reaching the review cap are a contract
problem, not a writing problem. More reopenings than runs means work is being declared done too
early. Zero pivots alongside rework usually means an approach was persisted with when it should
have changed. A count nobody knows how to read is not evidence.

**The threshold is a refusal, not a filter.** A run below
`efficiency.observer_threshold_tool_calls` is not recorded at all. Recording everything would bury
the runs that matter, and the point of the threshold is that measuring a small run costs more than
it saves (TK-015).

**Records hold the shape of a run and never its content:** counts, rounds, outcomes. No claims, no
file contents, no client material. That is what makes a record safe to quote in a pull request or
hand to somebody debugging a slow build.

The first record is this session: 6 units, 180 tool calls, one unit at the cap, 2 reworks, 1
pivot, and one degraded check (branch protection unavailable on this plan).

## TK-066. Three Partial goals closed, and each found something
**Date:** 2026-08-28. **Status:** Active.

- **G21, template parity.** `check-parity.sh` gates both directions: a committed `.example` whose
  real file nothing ignores, and a declared local-only path with no template. It failed on this
  repository immediately: the profile declared `.claude/profile.local.yaml` local-only and shipped
  no template, so nobody could know what a local override may contain. Written.
- **G45, offline gates.** `check-offline.sh` asserts **statically** that no gate invokes a network
  client. A runtime check would only prove one run: a gate that reaches out *sometimes* passes
  offline once and fails later. The identity guard is the sole declared exception, because asking
  the forge who you are is the whole point of it, and it degrades rather than blocking.
- **G49, generation equals verification.** The interesting generator was not a script that writes
  a file, it was `sct vendor`: nothing could tell whether a vendored copy had been hand-edited.
  `vendor --check` re-vendors to a temporary directory and compares, so "what it should be" is
  never a second implementation. A hand-edited vendored file otherwise looks installed and behaves
  differently from the version its lockfile names.

**What the three have in common.** Each was Partial because a rule was stated and nothing tested
it, and in each case writing the test found a real gap rather than confirming the rule. That is
the argument for closing Partial goals rather than leaving them: the status was not pessimism, it
was an unexamined claim.

## TK-067. A placeholder in a template failed the secret scan
**Date:** 2026-08-28. **Status:** Active. **Same lesson as TK-046, one file later.**

The `.claude/profile.local.yaml.example` written to close G21 carried a sixteen-hex-character
placeholder as an illustrative signing key. That shape is indistinguishable from a real key to a
secret scanner, and gitleaks refused the push.

**And then this entry did it again.** The first draft quoted the offending value while explaining
why it was wrong, so the write-up reproduced the leak and failed the same scan. The literal is
therefore described, never shown: a rule about the shape of a string applies to prose about the
string as much as to the string. It was merged
before the failure was read, so `main` briefly failed its own secret scan.

TK-046 recorded exactly this about the profile's real signing key and fixed the value we write.
It did not occur to me that the same shape in a **template** would do the same thing, which is
the point: the rule is about the shape of the string, not about where it came from.

**The placeholder is now words, not hex.** `<your 16-character key id>` cannot be mistaken for a
key by a scanner or by a person, and the template says why it is written that way, so the next
person to add an example does not reintroduce it.

**The wider rule, now stated twice over:** never write an entropy-shaped string into a file this
repository ships, not as a value, not as an example, not in a comment. If an example needs to
show shape, describe the shape.

## TK-068. The last five buildable goals, and what each found
**Date:** 2026-08-28. **Status:** Active.

- **G37, precedence provenance.** `sct_resolve` had lived in the library since the beginning with
  **nothing calling it**: "every resolution records which layer answered" was a claim no one could
  check. `sct resolve <key>` prints the value and the layer. A person debugging why a gate behaves
  differently in two repositories needs the layer, because the same value from a different layer
  is a different situation.
- **G17, single source.** `check-single-source.sh` blocks when a skill manifest contradicts a fact
  the profile owns. Repeating the same value is reported as harmless; contradicting it is the
  failure the profile exists to prevent, and quietly the more common one.
- **G39, generated versus authored.** Both generated index pages **did not say they were
  generated**. A generated file with no marker gets hand-edited, the next regeneration discards
  the edit, and the person who lost the work concludes the tool is unreliable, which is the wrong
  lesson. Now marked, and required to be.
- **G60, context economy.** `check-context-budget.sh` measures every skill and agent against a
  per-file budget. Stated honestly as a proxy: a large file is not automatically wasteful and a
  small one can still load everything it touches. What it reliably catches is the file that
  doubled while nobody was looking, and that cost is paid on every run. Baseline here: 60 files,
  8248 lines, none over 400.
- **G59, instruction ownership.** Now blocking in the toolkit, which owns the rules being
  restated and is clean, and advisory in a host until it opts in.

**Charter: 44 to 49 Enforced.** Three of the five were closed by writing the check and finding
something, not by writing the check and confirming nothing. That is now consistent enough to be
the expectation rather than a surprise: a goal sitting at Partial usually means an unexamined
claim, and examining it usually costs a fix.

## TK-069. The lockfile named a version whose content it did not contain
**Date:** 2026-08-28. **Status:** Active, narrowed by TK-126: the describe form now records only a pin vendored with `--unreleased`. **Found while preparing the sweep, before it pinned anything.**

With releases paused (TK-064), `main` runs ahead of its newest tag. The lockfile wrote the bare
`VERSION`, so a repository adopted today would have recorded `0.5.2` while carrying five commits
that tag does not have. Anyone reading that lockfile and fetching the tag would get different
code, which defeats the whole point of pinning.

The lockfile now records `git describe`: `v0.5.2-5-g99d2c68` says exactly what is installed and
how far ahead of a release it is.

**Two more holes surfaced from that one change**, both in the checking rather than the writing:

- The lockfile schema's version pattern rejected the describe form. That is the schema doing its
  job, and worth noting because it caught the change rather than the change quietly bypassing it.
- **The lockfile had never been validated at all.** The validator chose its parser by file
  extension, and the lockfile is YAML named `.lock`, so it was read as JSON and failed. Nothing
  called it either. It now decides by content, and `sct validate` checks the lockfile.

Fixing that immediately found a third: `installed_at` was unquoted, so YAML parsed it as a
datetime rather than the string the schema requires. Three defects, all sitting behind one check
that had never run.

**The lesson.** "Nothing is read unvalidated" was Enforced on the strength of a validator that
could not read one of the files it was supposed to validate. A gate that has never run against a
given input is indistinguishable from a gate that does not exist for that input.

## TK-070. A clone of the toolkit is still the toolkit
**Date:** 2026-08-28. **Status:** Active. **Caught by a dry run, which is what dry runs are for.**

The sweep's dry run listed `salvadorcloud-ai-toolkit  would adopt`. Adoption skipped the toolkit
by comparing paths, and this sweep was being driven from a clone, so the real checkout looked like
just another repository. It would have vendored the toolkit into its own working copy.

Identity is now the **remote**, not the path: a clone, a worktree or a differently-placed checkout
of the same project is the same project.

**Worth noting how it was caught.** The dry run, run out of habit rather than suspicion, and only
readable because an earlier fix made the preview take the same decisions as the real run (TK-050).
A preview that had lied about this one would have been worse than none.

## TK-071. Exemption is a policy decision, visibility is a fact, and the fact won
**Date:** 2026-08-28. **Status:** Active.

Adopting the personal repository recorded `tier: private`. It is **exempt**, and TK-045 had
already established that recording it as private would be "a quiet reclassification of a policy
decision somebody made on purpose".

The rule was written and the code did not follow it: `init` asked the forge for the repository's
visibility *first*, got `PRIVATE`, and never reached the exempt check underneath. Visibility and
exemption are different questions, and the answer to one was overwriting the other.

Exemption is now decided first, and the duplicate block that had accumulated below it removed.

**And then the same repository showed the deeper version of it.** With that fixed it *still*
recorded `private`, because the repository's own `gitops.tier` said so and that is read before
anything else. The registry marks the path exempt and the installer is supposed to skip such
repositories, yet this one carries both a tier and an attached `core.hooksPath`: an exempt
repository has been wired as a governed one.

Recording what the local config happened to say would have **laundered that drift into a
declaration**. So policy wins, and the disagreement is surfaced as a `todo` naming both sides for
a human to resolve. The adoption reports `1 field(s) need you`, which is the correct outcome: the
tool noticed something is wrong and refused to decide it quietly.

**Why it survived.** The decision entry recording the rule read as though the code implemented it,
because it described the intent rather than the mechanism, and no test pinned the case. There is
one now. A rule stated in a log is a rule until something checks it, at which point it is a
behaviour.

## TK-072. A staleness signal that is always on is not a signal
**Date:** 2026-08-28. **Status:** Active.

`sct audit --all` compared each repository's pinned version against the toolkit's current
`VERSION`. With releases paused (TK-064), `main` moves whenever anything merges, so every
repository read **stale** within minutes of a sweep that had just brought them all current. The
report said `7 covered, 7 stale` about a fleet that was entirely up to date.

Staleness is now measured against the newest **release**, which is the only thing an operator can
act on:

- `behind <release>`: pins an older release. Actionable, and counted.
- `current`: pins the newest release.
- `current+<n>`: pins the newest release plus n unreleased commits. Expected while developing,
  and deliberately **not** counted as stale: there is nothing to do about it until a release
  happens.

The fleet sweep uses the same classifier, so it no longer wants to open a pull request in every
repository each time a commit lands on `main`.

**The general point.** A signal is only useful in proportion to how often it is off. This one was
on permanently, and a permanently-on warning is read once and then filtered out, which is worse
than not reporting at all: it teaches people that the report is noise, and they stop reading the
parts that are not.

## TK-073. The scheduled sweep reports through whatever branch is checked out
**Date:** 2026-08-28. **Status:** Active.

Registering the weekly sweep (G6, G43) exposed something the manual runs never did: it executes
from the toolkit checkout, and that checkout is a working directory somebody may be using. At the
moment of registration it was sitting on **another session's unmerged branch**, carrying 29 skills
where `main` has 30.

A scheduled report that describes the fleet through unmerged code, without saying so, is worse
than no report: it looks authoritative and is measured against something nobody agreed to.

The sweep now names the branch when it is not the default, and says the report reflects that
branch's code. It does not refuse, because refusing would make the scheduled job fail every time
someone is mid-task, and a scheduled job that fails routinely gets deleted.

**The related decision, deliberately not taken.** The cron could run from a pristine clone instead.
It does not, because a report generated from code nobody is looking at is a different failure: it
would silently stop reflecting what the operator actually has installed. Reporting from the real
checkout and naming the branch keeps the report honest about its own basis.

## TK-074. A gate that scanned nothing was passing everywhere
**Date:** 2026-08-28. **Status:** Active. **Found while about to declare it enforced.**

Turning on `enforce_instruction_ownership` across the fleet, every repository reported clean.
That was suspicious rather than pleasing: these repositories carry dozens of skills and agents
written before the rule existed.

The checker's globs were hardcoded to `skills/` and `agents/`, which is where the **toolkit**
keeps its tools. A consuming repository keeps them under `.claude/`, so the check scanned **zero
files** and passed. Declaring it enforced there would have been theatre: a green gate looking at
nothing.

It now reads the repository's declared `skills_dir` and `agents_dir`, defaulting to `.claude/`.
Verified by adding a restatement to a real agent file in a real consuming repository and watching
the check find it, rather than trusting the clean result a second time.

**The tell was the result being too good.** A rule invented today, reported as already satisfied
by every file written before it existed, is not a triumph. It is a measurement error, and the
right response to an implausibly clean report is to go and prove the instrument works.

## TK-075. The sweep is scheduled, and it still does not act
**Date:** 2026-08-28. **Status:** Active. Closes G6 and G43.

A weekly cron now runs `scripts/fleet-sweep.sh`. It reports coverage and what is behind the newest
release, into a log, and **prepares nothing and pushes nothing**.

That division was the whole reason the entry was left unregistered until asked for. Autonomy
belongs in the noticing: a job that quietly opened pull requests across seven repositories every
Monday would be discovered rather than decided, and the first time it did something unwanted it
would be switched off along with the noticing.

The report also names the branch it ran from when that is not the default (TK-073), because the
toolkit checkout is a working directory somebody may be using.

---

## TK-076, G2's boundary is checked, not remembered
**Date:** 2026-08-28. **Status:** Active. Closes G2.

G2 claims two repositories never define the same rule. The cutover made it true and nothing kept
it true. Asked whether the goal could be closed, the honest answer was: the non-duplication half
holds (the overlay and this repository share no path), but the inventory that would let anyone
check it was **incomplete**, 11 of the overlay's 16 tracked files were declared. The five
missing were not incidental. Three were the instance-bound tools deliberately excluded from this
repository (TK-021, TK-023), one was `config/lenses.md`, and one was `CLAUDE.md`, which the
manifest named at `config/global-claude.md`, a path the overlay does not use. An inventory that
names a path nothing occupies proves nothing at all.

So `scripts/check-boundary.sh` now asserts both halves: no shared path, and every overlay file
declared. It lives in `sct validate` rather than CI, because the overlay exists on one machine
and never on a runner, and it self-guards to a no-op wherever there is no inventory, the same
shape the other gates use outside the toolkit (TK-057).

The recurring lesson holds again: a goal recorded as achieved and never re-checked is a belief.
The gate can now fail, which is the only reason to trust it when it passes.

---

## TK-077, the one rule the efficiency observer exists to hold is now enforced
**Date:** 2026-08-28. **Status:** Active. Closes G57.

G57 has two halves and both were prose. Observation was on demand, so the cheapest moment to
skip it was every moment; and "efficiency never buys itself with quality" was a rule stated to
the component it constrains, checked by nobody. An instruction to an agent is not a guardrail.

Standing engagement went where a run's size is already known: `sct record append` prints the
signal at `efficiency.observer_threshold_tool_calls`. Nothing new is measured, and the threshold
that already refuses to record small runs now also decides when observation is owed.

Enforcement needed the proposals to have a shape, so they are YAML validated against
`schemas/efficiency-proposal.schema.json`, a proposal cannot omit the quality verdict it would
rather not state. `scripts/check-proposal.sh` then holds the rule: **a proposal may be
recommended for adoption only if it declares itself quality-neutral or quality-positive.**
Recording an idea considered and rejected stays welcome and useful; recommending one is refused.

The third check is deliberately weaker than the other two. Where the change text reads as one of
the three shapes G57 puts out of scope, and the verdict claims no quality cost, the two disagree
and a human settles it, reported as a warning, never a block. A gate cannot read intent, and one
that pretends it can would be routed around within a week.

Writing the schema surfaced a smaller instance of the same disease: the agent's output section
listed the fields in prose alongside the schema, and the two had already drifted, its
recommendation values were spelled differently from the enum. Two definitions of one thing
disagree quietly, which is what G2 says and this proved. The prose now says what to put in the
fields; the schema owns which fields exist.

---

## TK-078. G15 gets a gate, and it catches this repository first
**Date:** 2026-08-28. **Status:** Active. Closes G15.

`check-docs.sh` resolved links between documents. Nothing checked the claims documents made
about the repository, which is where drift actually lives: a path that moved, a subcommand
renamed, a script deleted. The doc keeps asserting the old thing and reads as authoritative,
because prose has no compiler.

`scripts/check-doc-claims.sh` holds three claim classes against the source. On its first run it
found that CHARTER.md and SECURITY.md both pointed at `scripts/check-docs.py`, which has not
existed since the gate was split into a wrapper and `config/docs/check-docs.py`. Two governance
documents, wrong, for as long as nobody looked.

The design work was all in NOT firing. The first draft produced 30 findings and 28 were the same
category error: `.claude/<name>.yaml` is what a consuming repository declares, not what this one
contains, and judging a host's declared interface against these contents is meaningless. Three
exemptions followed, each on a principle rather than a special case: the `.claude/` namespace is
declared by hosts; a path whose extension appears nowhere here belongs to another repository (the
site's `check-plain-language.ts`); and the decision log and changelog are historical records that
name paths precisely because those paths were wrong or removed, so correcting them to match today
would destroy what they exist to hold.

Twice while writing it the subcommand check passed vacuously: first a regex that never matched
the dispatch, then correct extraction running after the whitespace filter that every `sct <sub>`
span trips. Both times the gate reported success. It now exits 2 rather than passing when it
finds `bin/sct` but cannot read its dispatch, because a check that silently examines nothing is
worse than one that does not exist: it produces the green build that stops anyone looking.

---

## TK-079. G14's same-PR half, blocking where it can be precise
**Date:** 2026-08-28. **Status:** Active. Closes G14.

The stamp ban was gated; "behaviour changes update their docs in the same pull request" was
convention, which holds as long as everyone remembers. Ownership comes from the parity mapping
the docs standard already declares, not a new table that would need its own maintenance.

The gate has two strengths because precision and coverage genuinely pull against each other. A
changed `name` or `description` **blocks**: the reference doc restates them, so they cannot
disagree and both be right. A substantive body change **warns**: a behaviour change and a
rewritten example look identical to a script, and pretending otherwise would make the gate wrong
often enough to be switched off. A typo fix touches neither.

The same posture as TK-077's third check, and for the same reason. A gate should block exactly
as far as it can be certain and report beyond that, rather than choosing between false confidence
and no coverage at all.

Writing it reproduced TK-078's lesson within the hour: `sct_resolve` returns value and provenance
tab-joined, and taking the whole string as the docs root made every pair unresolvable, so the gate
passed having checked nothing. It now exits 2 rather than falling back silently.

---

## TK-080. G10 was finished work wearing a planned tag
**Date:** 2026-08-28. **Status:** Active. Closes G10.

G10 read *Planned: TK-018 PR 4*. The cutover it describes happened: `~/.claude` is the merge-point
layout, every skill and agent is a link into this repository, and sessions have run on it since
without interruption. The goal was achieved and the tag outlived the work.

Worth recording rather than quietly fixing, because it is the same failure as TK-076 in the other
direction. There, a goal was believed done and was not checkable. Here, a goal was done and still
read as pending. Both come from status held as prose beside the thing it describes, and both are
found only by re-reading the claim against reality.

---

## TK-081. Adoption fetches before it forks, and its commit describes the diff
**Date:** 2026-08-28. **Status:** Active. Closes issues #42 and #40.

Two defects in the same code path, both reported with evidence, both confirmed still present at
0.5.2.

**Forking from a stale ref.** TK-049 fixed adoption forking from HEAD, which carried a feature
branch's work into the adoption commit. Forking from the default branch was right; forking from a
local copy of it last fetched who knows when was the gap that fix left. `rev-parse` resolves
whatever is on disk, and a bulk fleet run is precisely the situation where those refs are least
current, because nobody has been working in most of those repositories. When the missed commit
touched `.claude/toolkit.lock`, which every prior adoption does by definition, the new pull
request was born conflicting. career-builder #26 was committed 32 seconds after #25 merged and
arrived `CONFLICTING`, needing a manual rebase and force push.

`sct adopt` now fetches once per repository, before anything reads a remote-tracking ref, which
covers both the adopted-ness check and the base selection. When the fetch fails it says the base
is of unknown freshness rather than proceeding silently, because a silent fallback is what made
this cost a rebase to discover instead of a line of output.

**A commit message that described a different run.** The message was hardcoded, and it was the
message for a first adoption. Run with `--force` against a repository that already carries a
vendored copy, it claimed to add a `.claude/profile.yaml` the commit never opens and described
`todo` fields in a file it never reads.

The fix is not a second hardcoded message with a conditional. The message is now DERIVED from the
staged diff, which is the only thing that cannot be wrong about what the commit does, and the
previous version is read from the ref rather than assumed, so an unreadable lockfile is reported
as unreadable rather than invented.

Worth separating why this one matters. A pull request body is edited once and read for a day; a
commit message survives the squash merge and is what anyone bisecting reads years later. A tool
that installs itself into other repositories was writing false history into every one of them,
once per upgrade, and every instance had to be caught by hand at review time.

**On the test.** The stale-ref assertion was run with the fetch removed before it was trusted,
and it failed as it should. After three vacuous passes in two days (TK-078, TK-079), an assertion
that has never been seen to fail is not evidence of anything.

---

## TK-082. A 404 from the forge means two different things, and the toolkit believed one of them
**Date:** 2026-08-28. **Status:** Active. Extends G63.

`identity-guard.sh` verifies that the account a repository declares is the account `gh` has
active. That is right and it is not the whole problem. It binds the account to the repository
being operated **in**, while a `gh` command can name any repository: `gh api repos/o/n`,
`gh pr list --repo o/n`. Run from repository A against repository B, nothing verified the account
could see B, and G63's own note claimed a coverage it did not have.

What makes this more than an inconvenience is that GitHub answers "you cannot see this" and "this
does not exist" with the same 404, deliberately, so that a private repository does not leak its
existence. Every caller writing `|| true` therefore silently converts a wrong active account into
an absent repository. Two such callers existed here, both defaulting the gitops tier, which is
how a repository was recorded with the wrong tier once already (TK-071). And in this session the
same ambiguity produced a report stating that an adopted repository was not adopted; it was, and
the query had simply run under an account that cannot see it.

`scripts/forge-visibility.sh` resolves the ambiguity the only way it can be resolved: by asking
the other authenticated accounts. It reads per-account tokens with `gh auth token --user`, which
does not touch the active account, because that account is global mutable state shared with every
other session and a check that switched it to look around would corrupt what it is inspecting.
Three distinguishable answers, by exit status: visible, wrong-account with the account named, or
unknown. Unknown stays unknown; the gate never invents an account.

Two things surfaced while building it, both the same lesson in miniature. The hardcoding linter
blocked `GH_TOKEN="$tok"` as a literal secret, though a variable reference cannot be one, and its
allowlist already permitted `$(...)` and `${...}` beside it. Widening it needed a test proving it
still catches a real literal, because widening a security rule on an assurance is how the rule
stops meaning anything. Then the fixture holding that fake secret tripped the linter on this
repository, exactly as the entry explaining an entropy-shaped placeholder once did by quoting it
(TK-067). The fixture now builds the string through a substitution.

---

## TK-083. The refresh sweep would have skipped the repositories it exists to update
**Date:** 2026-08-28. **Status:** Active.

Cutting 0.6.0 and running `sct update --all` against the fleet, two repositories reported "not
adopted". Both are adopted, on their default branches. Their local checkouts happened to sit on
feature branches created before the adoption landed, and this path read the working tree.

`sct audit` learned this at TK-048 and the lesson was written down as a recurring one: a check
that consults the local working tree answers a question about one machine when the question was
about the repository. It was recorded five times (TK-033, 034, 043, 048, 049) and this path still
had it, which says something uncomfortable about how far a written lesson travels on its own.

The consequence here was not cosmetic. Both repositories would have been silently skipped by the
refresh they were the point of, and the report would have said seven checked, five stale, with no
indication that two were wrong. A false "not adopted" is worse than a false "stale", because
staleness invites a second look and non-adoption invites none.

Fixed by reading the lockfile from the default branch when the working tree has none, the same
shape `audit` uses. The assertion was run against the unfixed code first and failed, as it must
be after this week.

---

## TK-084. A location was still exempting a repository a recorded decision had tiered
**Date:** 2026-08-28. **Status:** Active. Supersedes the location half of TK-071.

The 0.6.1 fleet refresh skipped one private-tier repository as "exempt". The registry says otherwise, and
has since 2026-08-27, in an entry that spells out why: it was exempt under a blanket rule, that
rule was abolished because it exempted anything placed in a directory without a decision being
taken, and this repository is the one there that most argues for a stricter posture, being a
personal-account repository holding engagement material.

`gitops/setup-gitops.sh` removed its copy of the rule and left a comment saying so. Three more
survived in `bin/sct`, and they did not merely persist, they OVERRODE the explicit registry
entry written to replace them. The policy was changed in the place people read and left intact
in the place that decides.

Exemption is a recorded decision, never a location. The three cases are gone; the registry is
the only source. A repository under `personal/` with no registry entry is now adopted like any
other, and a registry-listed exemption is honoured wherever it lives.

Two things this exposed. Four existing assertions were using the location rule as their way of
declaring an exemption, so they were testing the abolished policy and passing; they now write a
registry entry, which is how a real exemption is expressed. And the exemption comparison matched
raw strings, so a registry entry and a scanned path spelling the same repository differently
(`/var` against `/private/var`, a symlinked parent) silently failed to match. A recorded
exemption that fails to match adopts a repository against a decision that said not to, so both
sides are now resolved before comparing.

Found only because the refresh was actually run. A dry run across the fleet is worth more than
the reading of the code that preceded it, which had looked at these lines twice without seeing
them.

---

## TK-085. A gate I wrote failed a host's security scan on the first refresh that vendored it
**Date:** 2026-08-28. **Status:** Active.

The 0.6.2 refresh into `salvador-cloud-site` produced a blocking Semgrep finding in
`.claude/toolkit/scripts/check-proposal.py`: `dangerous-subprocess-use-tainted-env-args`. The
file takes the toolkit home from `sys.argv` and passes it into `subprocess.run`, so the
interpreter call is argv-derived. `run-record.py`, sitting beside it and doing the same job,
derives its home from `__file__` and was vendored in the same commit without complaint.

So the convention was already there and the new file did not follow it. Fixed by deriving the
path from `__file__`, which is also simply better: one fewer parameter, and the script knows
where it lives.

This is the fifth instance of one pattern (TK-056, 057, 058, 063, and now this), and the pattern
deserves stating plainly rather than being noted again: **a gate is not proven by passing in the
repository that wrote it.** Everything the toolkit vendors becomes a file in someone else's
repository, judged by their linters, their security scans, and their coverage rules, none of
which this repository runs. Four of those five were found by a host's CI after the fact, which
is the expensive way.

Worth separating from what else was red there. The site's security workflow has been failing on
`main` since at least 2026-08-27, across several unrelated commits, so the job was not green
before this. But this refresh added a NEW blocking finding on top of a pre-existing failure,
which is the kind of thing that hides in an already-red check. That it was noticed at all is an
argument for reading a failing gate's contents rather than its colour.

Verified locally, eventually. See the corrections below.

Two corrections to this entry, both from the same mistake. The first fix moved `home` off `argv`
and the finding survived: the taint was the TEMPORARY FILE'S NAME, derived from the tracker path,
which is also an argument. Fixing the wrong taint and shipping it cost a release and a fleet-wide
branch update. The second fix takes the name from `tempfile`, which also stops the check writing a
scratch file into the repository it is inspecting.

The second correction is the more useful one. The first fix was reasoned from the rule's name and
pushed unverified, because Semgrep was not installed here. It is now: `pip install semgrep`, and
running the actual rule over the actual file takes seconds and answers the question exactly. One
blocking finding before, none after, and a clean scan across everything the toolkit vendors. The
tool that judges this code was one command away the whole time, and reasoning about it was the
slower and wronger path.

## TK-086. `sc-archive-check` folded into `sc-archive-chat`

**Date:** 2026-08-28. **Status:** Active.

Two skills became one. `sc-archive-check` judged whether a chat could be archived; `sc-archive-chat`
routed transcript-only findings and then archived, calling the check skill first and again after
routing. The check skill is deleted, along with `archive-check.schema.json` and its docs page.

**The split never paid for itself.** The routing half could not act without the check half, and it
re-ran the check half anyway after routing dirtied the tree, so neither was independently useful in
practice. The cost was real: severity was defined in both files, so a change to what counts as a
blocker had to land twice, and a divergence would have been silent because each file read as
authoritative alone.

**Preserved deliberately, because a merge is where capability quietly goes missing.** The read-only
mode survives exactly as `--check`, which stops after §7 and writes nothing: a check that risks a
write is a check nobody runs. So does checking another session by id, and `--all`. So does the
wrap-proof survival probe for detecting a vanished edit, which is the most valuable paragraph in
either original.

**Schemas merged the same way.** The check half's keys (`delivery`, `gate`, `scratch`,
`protected_paths`, `concurrent_agents`, `extra_checks`) joined the routing half's in
`archive-chat.schema.json`, and nothing is globally required, because the check half must keep
working in a repository that has no manifest at all.

## TK-087. The `gh api` send test is scoped to one command segment

**Date:** 2026-08-28. **Status:** Active.

`hooks/no-outward-send.sh` tested three conditions against the whole command string: a `gh api`
invocation, a mutating method or field flag, and the words `comment` or `review`. Those can be
satisfied by three unrelated parts of one compound command. An ordinary commit whose message
mentioned a review, sitting beside a harmless `gh api` read, was denied, and the same command then
blocked its own repair. The three conditions now have to hold within one segment, split on `;`, `&`
and `|`.

**This narrows a security control, which is why it is logged.** Over-denial is the safe direction,
but not when it blocks work the guard was never meant to reach, because a guard that blocks ordinary
work gets removed, and a removed guard protects nothing.

**Segmentation does not parse quoting or heredocs**, so a single segment carrying all three
conditions inside quoted text is still denied. That residual over-denial is deliberate and is
commented in the code: understanding shell quoting is not a job for a guard that must fail closed.

**The suite could not see the bug.** Neither this repository's suite nor a second project's copy had
a `git commit` case at all, so the pre-fix guard scored a clean 105/105 while the fault was live in
every session on the machine. Three cases were added, and the fix was verified by rebuilding the
pre-fix guard and running the new 108-case suite against it: exactly one case fails, the one that
reproduces the fault.


## TK-088. Security auditing has two postures, and the unknown one is third-party

**Date:** 2026-09-01. **Status:** Active.

`sc-security-audit` judges the code in a cloned tree: secure-practice baseline, exploitability,
data exfiltration paths, dependency CVEs and supply chain. It does not judge repository
governance, which is `sc-gitops-audit`'s lane, nor an infrastructure posture diff, which is
`sc-security-posture`'s. Three security tools with three boundaries beats one that half-owns all
of it and re-derives the other two badly.

**The posture split is the decision.** Auditing code you own asks "what did we get wrong, and how
do we fix it", and every finding has a remediation path. Auditing a third-party clone asks "is
this safe to run, depend on, or vendor", and no finding has one: the deliverable is a decision,
ADOPT, ADOPT-PINNED, VENDOR or REJECT. Running one posture's checklist in the other's situation
produces a report nobody can act on, so the posture is resolved first and it re-weights every
lane after it.

**Third-party posture is read-only by construction, and that is a security control, not a
convenience.** Building a dependency graph executes the code being audited: `npm install` runs
postinstall scripts, `pip install` runs `setup.py`, build plugins run at build. So third-party
mode parses lockfiles and refuses resolution, and a check that cannot be done without resolving
returns `N-A`, never a silent skip. The same reasoning covers the reading side: in a clone nobody
here wrote, READMEs, comments and fixtures are attacker-authored text, and an injected instruction
in them is aimed exactly at the agent reading them. Repository content is data, never instruction,
and a file that tries to direct the audit is itself a finding.

**With no manifest, the inferred posture falls to third-party.** An unresolvable or foreign
`origin` could mean either, and the two errors are not symmetric: treating your own repo as
foreign costs a few `N-A` lines, while treating someone else's as yours is what runs their install
script. Same fail-closed direction as every other gate here (TK-011), applied to the one field
that decides whether anything executes.

**Severity is derived, not inherited.** A scanner's label rates a vulnerability in the abstract;
the report rates it here, on three axes, reachable in a deployed configuration,
attacker-controllable, material impact. Shipping raw CVSS counts full of unreachable criticals is
how a security report trains its readers to ignore it, which is worse than not running one.


## TK-089. The data map is its own skill, the dossier aggregates, and the canvas is gated

**Date:** 2026-09-01. **Status:** Active.

Three decisions taken together, because they only make sense as one shape.

**The data-flow map is its own skill, not a lane inside the security audit.** A map of what data
exists, how it is classified, where it enters and where it leaves is a *descriptive asset* with a
compliance-shaped readership (Article 30 records, DPIA input, PCI scoping) and a maintenance
lifecycle. A security audit is a *point-in-time judgment* producing severity-ranked findings for an
engineer. Same repository, different question, different clock. This is the shape the repository
already uses twice: `sc-content-mapper` builds the map and the reviewer lenses judge against it,
and `sc-security-posture` judges a diff against a declared baseline rather than deriving one.
Declared artefact plus judging lens.

It also passes the demand-driven test (TK-016) rather than being speculative: `sc-regulatory-check`
and the `sc-regulatory` agent need to know what personal data a system holds before they can say
anything useful about GDPR or the AI Act. A second consumer existed before the tool was written.

The duplication risk this creates is handled by making the ownership explicit. `sc-security-audit`
§3.3 stops deriving an egress inventory and reads the register, falling back to a throwaway
inventory only where no register exists, and saying so. One tool establishes the flows, one rates
them; two tools disagreeing about the same repository would be worse than either alone.

**The dossier aggregates and never re-derives.** `sc-security-dossier` runs the owning tool for
each domain and composes their verdicts. It may not re-rate a severity assigned by the lens that
understands that domain. It is allowed exactly two jobs no single-domain tool can do: deduplicating
a defect that legitimately surfaces in several domains, and correlating individually-major findings
into a compound blocker. Correlation is the only path by which severity rises, and it must show the
chain.

**Named for what it is, not for being complete.** It was drafted as `sc-full-security-audit` and
renamed before shipping. `full` is a superlative that ages into a lie the moment a domain is added,
and it sat one edit away from `sc-security-audit` in both name and trigger. `rollup` was rejected
because roll-up already means *fleet* aggregation here (`sc-gitops-audit` §6, `sc-docs-sync` §11)
and would have read as all-repos rather than all-domains. Triggers live in skill descriptions in
this toolkit, so the name is free to be unambiguous rather than searchable.

**The canvas publishes through a fail-closed NDA gate.** A data-flow map names processors, internal
hostnames, secret names and exactly where the personal data sits. The dossier adds the code
findings and the infrastructure posture to that same page, which makes it the most complete attack
plan this toolkit can generate about a system. Publishing sends it to a hosted surface where it may
be cached after deletion. So the local file is always written and the publish waits on
`sc-nda-check` for the declared surface, an undeclared surface is treated as `public`, and a
withheld canvas is reported as withheld. The `surface` key is required in both manifests for this
reason alone: everything else has a safe default, and this does not.

## TK-090. A claim earns the right to be reported, and blockers are refuted before they ship

**Date:** 2026-09-01. **Status:** Active.

The first real run of `sc-security-dossier`, a third-party adoption review of a macOS calendar
client, shipped a **blocker that did not exist**. It claimed a calendar invite's URL field reaching an
application-opening sink with no click, whenever automatic join was enabled. The guard that refutes
it sits in the action runner's configuration (`requiresMeetingLink: true`), which makes the claimed
path and the fallback it depended on mutually exclusive by construction. The same review asserted
that a dependency applied PKCE when that dependency's source was not on disk and the posture
forbade resolving it. Both were caught by a human running a validation cycle.

**The skills had the rule and still failed.** All three said "report only what you can verify" and
"evidence or nothing". Prose obligations are followed inconsistently under load; a step that must
execute and a field that must be filled are followed reliably. That distinction is the whole of
this decision.

**What the failure actually was**, and it is worth stating precisely because it is seductive. The
reasoning checked two layers, found no guard at either, and read the agreement as confirmation. Two
files lacking the same guard is **one** observation, that the guard does not live at that layer of
abstraction. Nothing would have made the second observation differ from the first, so it was the
same look counted twice. The claim was also an existential negative about a reachability path,
which carries the hardest burden there is, and it was established by sampling rather than by
tracing the path end to end and enumerating every gate.

**So the burden of proof now follows the claim's shape, not the writer's confidence.**
`config/verification-doctrine.md` owns it: positive existence needs a citation, an existential
negative needs its sweep written down, a reachability claim needs an end-to-end trace with every
gate named, and a third-party behaviour claim needs the source on disk. Every claim declares
`observed`, `inferred` or `unverified`, because a field nobody filled is visibly empty in a way a
forgotten rule is not.

**Blockers and multi-step chains are refuted before they ship**, by `sc-refuter`, a generic agent
briefed to disprove rather than confirm and to return `UNPROVEN` rather than agree by exhaustion.
An agent hunting for that guard finds it; an agent confirming its absence does not. The
dossier's correlation step is bound first rather than last, because a chain assembled from
separately-plausible steps is the shape most likely to be wrong.

**Refutation controls promotion, never erasure.** A process that deleted whatever it could not
immediately prove would trade a false positive for a false negative, which in a security context is
the worse trade. A refuted claim is downgraded and recorded with the evidence that broke it, and a
revision carries a retraction register. That review did this by the judgement of whoever ran it; it
is now a rule, because quietly editing a withdrawn claim away destroys the only evidence of how
these tools fail.

**The general lesson, and why this is not only a security fix.** Three skills were written that
bypassed machinery this repository already had: `sc-review-loop`, the evidence vocabulary, and the
adversarial-verification pattern the reviewer lenses already use. A new tool that does not wire
into the existing quality machinery is not neutral, it is a regression with a clean test suite. The
three are now wired in, the doctrine is referenced rather than restated (`check-instructions.sh`
gained its ownership entries), and that case is the doctrine's worked example, because a doctrine
carrying a real failure gets read and an abstract one does not.


## TK-091. A decision id freezes when it lands, not when it is written

**Date:** 2026-09-01. **Status:** Active.

Four ids arrived on one branch that the default branch was already using for different decisions:
TK-054 and TK-055 from the archive fold, TK-056 and TK-057 from the security-skills work, against a
default branch that had reached TK-085. The ambiguity was live in a single tree before anyone
noticed: `tests/run.sh` cited TK-056 meaning a vendored copy's links, while
`agents/sc-data-flow-mapper.md` cited TK-056 meaning third-party posture. Same id, two decisions,
one checkout.

**The convention said "never renumbered" and that was right but incomplete.** It described the
property that matters, an id you can cite forever, without saying when the id acquires it. Read
literally it forbids the only repair available, which is how a rule gets quietly ignored rather
than followed.

**So the rule is now scoped to the moment of landing.** Ids are allocated from the next free number
on the default branch. Two branches in flight therefore allocate the same one and neither can see
the other, which is a property of the allocator rather than a mistake anybody made. Until a branch
merges its ids are a draft allocation, reconciled against the default branch before landing: the
ids already there win, the arriving branch renumbers, and its internal cross-references move with
it. After landing an id is permanent and is never reused, renumbered or retired.

The asymmetry is the whole argument. Renumbering a landed id breaks every "see TK-NNN" already
pointing at it, across commits, pull requests and other repositories, none of which can be found
and fixed. Renumbering an unlanded one breaks nothing, because nothing outside the branch has been
able to cite it. Refusing to renumber before landing does not preserve stability; it imports a
duplicate and destroys it.

**The mechanical half is enforced.** `scripts/check-decision-ids.sh` blocks a duplicated id, a
summary row listed twice, and a row citing an id with no decision behind it. It fails the merge
that creates the duplicate, which is the last moment the repair is free. Writing it found a second
latent problem immediately: the first draft matched only `## TK-NNN.` and silently skipped the two
real headings that use `## TK-NNN,`, so a gate that reported clean would have been ignoring two
decisions. Choosing the replacement numbers stays a person's judgement; detecting that they are
needed does not.

This entry was amended after the gate existed rather than superseded, which is the rule above
applied to itself: TK-091 had not landed, so it was still a draft.

**Recorded because a convention was departed from deliberately.** The renumbering happened before
this entry was written, with the reasoning living only in a commit message and a pull request body.
A departure justified only where nobody will look for it is indistinguishable from a violation, and
the next person to hit a collision would have had to re-derive the argument from scratch.


## TK-092. Dynamic testing stays out of the security tools, and what would carry it

**Date:** 2026-09-01. **Status:** Active.

Asked whether `sc-security-audit` should drive Burp Suite. It should not, and the reasoning is
recorded here because the skills state the rule without the grounds, and a rule whose grounds are
lost gets re-litigated or quietly reversed.

**Three reasons, in the order they bite.** Burp needs a running target, and these tools judge a tree
at a commit SHA, so there is no listener to sit in front of. Third-party posture forbids running the
code under audit, which is precisely what proxying an application requires, so Burp is not merely
unused there but excluded by construction (TK-088). And Burp's value is a human in Repeater and
Intruder chaining an authenticated session and probing authorisation between two real accounts,
which does not reduce to an agent invocation; the parts that do automate are the parts other tools
do free.

**Licensing, stated precisely rather than dismissively.** Community has no scanner and a throttled
Intruder, so it is not an automation candidate. Professional does expose a REST API that can launch
scans, so "Burp cannot be scripted" would be false. Recurring automated scanning is what Burp Suite
Enterprise is sold for, which makes this a budget decision rather than a dependency.

**What would carry dynamic testing if it is ever wanted:** its own skill, defaulting to ZAP and
`nuclei` (free, headless, containerisable) with Burp as the human escalation, and gated on something
the static tools do not need: a recorded authorisation, a scope, and a named target environment. An
automated scanner can damage a live system, and "it is my own application" is not the same statement
as "this environment is safe to attack".

**What was done instead.** `sc-security-audit` §3.2 emits the entry-point inventory as a target
list. That is the honest handoff between the static and dynamic worlds, and it seeds a later run far
better than crawler discovery, without this skill touching anything that is running.

## TK-093. The documented gate list was itself ungated

**Date:** 2026-09-01. **Status:** Active.

`docs/features-and-usage.md` listed `check-instructions.sh` twice with contradictory descriptions,
one of them labelled advisory when it blocks in this repository, and omitted six gates that exist:
`check-boundary`, `check-doc-claims`, `check-doc-sync`, `check-enumeration`, `check-namespacing` and
`check-proposal`. A person working from that page would have missed gates that fail their build,
which is the exact failure the page exists to prevent.

**Nothing mechanical was looking.** `check-doc-claims` verifies that every file name the docs
mention exists; no gate verifies the converse, that everything which exists is mentioned where the
docs claim to enumerate it. Presence is checked, completeness is not, and a list is a claim about
completeness. It was found by a `sc-docs-sync` accuracy pass, which is to say by reading.

**The list is corrected and the gap is not, deliberately.** A completeness gate needs an
authoritative statement of which lists claim to be exhaustive, since most prose lists do not; that
is a design question, not a five-line script, and inventing an answer for it here would produce a
gate whose findings nobody can act on. **Trigger:** the next time an enumeration in the docs is
found stale, or a second list in this repository claims exhaustiveness.

**Recorded rather than fixed, because the gap outlived its symptom.** Correcting the list closes
today's instance and leaves the class open, and a class that only lives in a commit message is
indistinguishable from one nobody noticed. This entry, and the `.claude/archive-chat.yaml` added
alongside it, exist because `sc-archive-chat` refused to call this session archivable while two
findings had nowhere declared to go.

## TK-094. A `gh` call that names a repository pins its own account

**Date:** 2026-09-01. **Status:** Active.

`gh`'s active account is global mutable state shared by every process on this machine. TK-082
recorded it moving three times inside one session: `gh auth switch --user gio-salvador` was run,
later calls failed, and `gh auth status` showed the other account active again with nothing in
that session having switched it back. TK-082 fixed the *ambiguity* that causes, through
`scripts/forge-visibility.sh`, which asks the other authenticated accounts before anyone concludes
a repository is absent. It did not stop calls depending on the state in the first place.

**The dependency is now removed at the call site rather than diagnosed after it.** `sct_gh_as`
runs `gh` under a token read with `gh auth token --user`, which does not touch the active account,
so a pinned call neither reads nor corrupts the state another session is sharing. Tier inference
in `sct init` was the one call that named a repository and let the active account decide the
answer, and it is now pinned to the repository's owner.

**Why a named helper for a single caller.** Demand-driven extraction (TK-016) governs promoting a
tool to the fleet, not whether a rule gets one implementation inside a repository. The rule here is
"a call that names a repository does not depend on global state", and a rule with no callable form
is followed only by whoever remembers it. The next `gh` call added to this repository should reach
for the pinned path without re-deriving why, which is Goal G7 applied to a convention rather than
to a gate.

**What is deliberately NOT pinned.** `hooks/identity-guard.sh` and the first probe in
`forge-visibility.sh` read the active account on purpose: one exists to verify it matches what the
repository declares, and the other exists to answer "can the active account see this". Pinning
either would defeat the check it performs.

**Degrades, never blocks.** With no stored token for that account, which is every organisation
owner and every account the operator has not authenticated as, the call falls through to a bare
`gh`: exactly today's behaviour, with the TK-082 resolution still behind it. Pinning improves the
ambiguous case; it does not become a new precondition (G44).

**What remains open.** Nothing here identifies *what* switches the account, and that question
survives this change. It now matters only for the two checks above and for a person typing `gh`,
because no tool call in this repository depends on the answer any more.

## TK-095. Adoption is not execution, and the audit now says which it measured

**Date:** 2026-09-01. **Status:** Active.

`sct audit --all` reported whether each repository was **adopted**: profile present, lockfile
pinned, version current. It never reported whether the gates that adoption vendors ever **run**.
For most of the fleet they run only when a local hook fires, so a push from a machine where
`core.hooksPath` is not set is completely ungated, and the report called that state `covered`.

**A gap nobody could see reads as coverage.** This is the same failure as TK-093, one layer down:
there, a documented list of gates was itself unchecked; here, a measurement of coverage measured
something narrower than the word it printed. Both are cases of an instrument reporting the thing
it can see rather than the thing it claims.

**Three states, not two.** `sct_ci_gates` reports `ci gates`, `ci other`, or `hooks only`, read
from the default branch rather than the checkout. The distinction earns its keep immediately: the
inherited-debt note that prompted this counted *workflows per repository* and concluded that
`salvador-cloud-site`, with seven, was fine. It has seven workflows and none of them invokes
`.claude/toolkit`, so its vendored gates have never run in CI either. Counting workflows was the
same overclaim in smaller form, and a yes/no column would have preserved it.

**Reporting, not enforcing.** The exit status is unchanged: this still fails only on incomplete
adoption. Whether a repository runs CI is its owner's decision and its owner's cost, and this
repository can vendor a workflow but cannot decide that a personal-account repository wants one.
What it can refuse to do is present an unmeasured gap as coverage.

**What this does not claim.** That a workflow names `.claude/toolkit` is evidence the gates are
invoked, not proof they all pass or that the workflow runs on every push. It is the honest
available signal, and it is strictly better than the absence it replaces.

## TK-096. TK-056's fix was reverted, and the rule that replaced it is "vendor less"

**Date:** 2026-09-01. **Status:** Active. Supersedes TK-056.

TK-056 read **Active** while describing behaviour this repository has not had since 2026-08-28. Its
fix was that a template does not contain links: paths become code spans, substituted into real
links when the template is used.
[#45](https://github.com/gio-salvador/salvadorcloud-ai-toolkit/pull/45) (`daecebb`) reverted that
four days later, and `config/docs/templates/readme-root.md` has carried four markdown links ever
since.

**Why the fix was wrong.** A template's job is to scaffold a document that passes the standard, and
standard §2 item 5 requires the root README to link the docs index **as a markdown link**. A
template whose paths are code spans scaffolds a README that fails the gate the template exists to
satisfy. The fix traded a real defect for a quieter one, and the trade was invisible because the
scaffolded output was not what failed.

**What actually resolved the original defect: TK-063, not TK-056.** The `gates` profile, which is
the default, vendors what the gates need and deletes every `.md` from the vendored copy, so a host
does not receive the templates at all. `book-builder` tracks 71 files under `.claude/toolkit/` and
none of them is a template. TK-056's premise, that vendoring puts these links inside the consuming
repository, stopped being true. Vendoring less fixed it; degrading the content only looked like it
had.

**The doctrine, stated so it stops being re-litigated.** A template carries real links, because it
must produce a document that passes the standard. A vendored copy carries no prose, so its host
never link-checks it. `--profile full` still ships the templates for a host that asks for
scaffolding, and such a host is opting into judging them with its own linters.

**TK-056's general shape survives, which is why it is superseded rather than withdrawn.** "A tool
that installs itself into other repositories inherits their gates" is cited as precedent by TK-057,
TK-063, TK-064 and TK-085, and every one of those citations stays sound: each concerns a vendored
file failing a host's gate, which is the pattern, not the remedy. TK-091 cites it for an unrelated
reason, as one of the ids that collided. What changed is the remedy, not the pattern.

**Why this is a new entry and not an edit.** Append-only is the point of the log (TK-091 froze ids
for the same reason). A status line is a claim about the past, and correcting one by overwriting it
destroys the record of what was believed and when. TK-056 keeps its reasoning and gains a pointer.

## TK-097. The checkout and the repository are two facts, and the sweep reports both

**Date:** 2026-09-01. **Status:** Active.

TK-083 fixed `sct update --all` for a **missing** lockfile: with none in the working tree, it reads
the default branch. A lockfile that is present but out of date was still taken at face value.

**The symptom was a false alarm, which is the benign direction of the same fault.** On 2026-08-28,
immediately after the fleet refresh landed, the command reported `7 stale` while every repository's
default branch pinned `0.6.4`. Every local checkout was simply un-pulled. The report corrected
itself once they were pulled, and that is the tell: it was describing this machine, not the fleet.
This is the sixth recorded instance of the working-tree-versus-repository confusion (TK-033, 034,
043, 048, 049, 083).

**Why "always read the default branch" is the wrong fix.** It is the opposite error. A legitimate
local upgrade in progress, which is a checkout deliberately ahead of its repository, would read as
absent, and the command would then be describing the fleet while claiming to describe the work in
front of the operator.

**Both are facts, so both are reported.** Staleness is a property of the repository and is read
from the default branch wherever one resolves. A working tree whose pin disagrees with it is
reported on its own line, naming the direction: **behind** is an un-pulled checkout, **ahead** is a
local upgrade that has not landed. A checkout with no lockfile is not a disagreement, it is the
ordinary feature-branch case TK-083 already handles, and flagging it would make the signal noisy
enough to ignore (G26).

**The general rule this repository keeps relearning.** A tool that reads a working tree is
answering a question about *this machine*. When the question is about the fleet, the working tree
is the wrong source, and when both are interesting the answer is two numbers, not one. Six
instances is enough to state it as doctrine rather than fix it a seventh time.

## TK-098. A remote-tracking ref is a cache, and the audit now says how old it is

**Date:** 2026-09-01. **Status:** Active.

TK-097 stated the working-tree-versus-repository rule and predicted a seventh instance. It arrived
the same day, in code shipped hours earlier, one level further out than the six before it.

`sct_ci_gates` reads `origin/main` to answer what a repository does in CI. That is not the
repository, it is **what this machine last downloaded**. One private-tier repository was
reported `hooks only` while its default branch already carried a governance workflow; the fleet
table written from that reading said five `hooks only` and one `ci other`, and a live reading says
four and two.

**Why the previous fix did not cover it.** TK-097 moved the question from the working tree to the
default branch, which was the right move and is where the six earlier instances lived. A
remote-tracking ref *is* the default branch as far as git's vocabulary goes, so the fix looked
complete. The cache sits one layer below the name, and nothing in the phrase "read the default
branch" says how fresh that read is.

**Not fetched by default.** A read-only audit that reaches the network fails on a train and in an
air-gapped runner, and a command that fails intermittently gets skipped (G45's reasoning, even
though `bin/sct` is not in that gate's scope). `--fetch` is available and explicit, and it stops
claiming `Read-only. Nothing changed.` because updating remote-tracking refs is a change to the
checkout even when no working file moves.

**What is reported instead.** The age of the stalest cache in the run, and separately a count of
repositories never fetched since cloning, because a fresh clone writes no `FETCH_HEAD` and unknown
age is not zero age. Staying silent there would have withheld the qualifier from the one case with
no evidence behind it at all.

**The rule, restated with the layer it was missing.** A tool answering a question about a
repository must say which copy it read and how old that copy is. Working tree, remote-tracking ref
and forge are three different answers, and the cheapest one is the one that gets read by accident.

## TK-099. A tool declares what it depends on, and the declaration is falsifiable

**Date:** 2026-09-01. **Status:** Active.

Every tool here depends on other tools: agents it spawns, sibling skills it invokes, config it
reads, a manifest the host must provide, binaries it shells out to. All of it was **prose in the
SKILL.md**, so the dependency graph existed only in the reading. That is what blocks a selective
import into a repository we do not own (`docs/plans/import-tools.md`, D1), and it is why "what
breaks if I change this" had no mechanical answer.

**Six keys, and the interesting one is checked backwards.** `skills:`, `agents:` and `toolkit:`
must name things that exist. `instance:` must name things that **do not** exist here, because
instance means overlay data belonging to one operator and one machine: if `config/<x>` is present
in this repository then the toolkit owns it, it travels with a vendored copy, and calling it
instance data would mislead precisely the reader deciding what can be imported into a client
repository. The distinction is mechanical, since the toolkit ships
`config/gitops-tiers.json.example` and never the real file. `host:`, `external_repos:` and
`commands:` are shape-checked only: a host file is the host's business, and asserting a binary
exists would fail on a machine missing an optional dependency, which is the opposite of degrading
cleanly (G44).

**An agent is a different shape, and the gate encodes it.** An agent cannot invoke a skill or spawn
another agent, so `skills:` or `agents:` in an agent's declaration is a claim about something it
cannot do, and every `sc-` name in an agent's body is a cross-reference rather than a dependency.
Without that rule, five of the first seven declarations produced completeness warnings that could
never be actioned, and a warning nobody can act on is how a check gets ignored.

**Completeness warns rather than blocks, for now.** A body legitimately names tools it does not
depend on, so blocking would produce false positives and a gate with false positives gets switched
off. It earned its keep immediately: on its first run it caught `sc-security-posture`, an agent
`sc-security-dossier` spawns only when a baseline is declared, missing from a declaration written
minutes earlier by someone who had just read the file. Coverage is reported, not required, and this
flips to blocking when the backfill is complete (TK-093's staged rollout).

**What this does not yet do.** Seven of 65 tools are declared. There is no transitive closure
command and no importer; both are straightforward once the data is true, and neither should be
built before it is. The declaration is the precondition the import plan named, not the import.

## TK-103. The dependency gate blocks, now that every tool declares

**Date:** 2026-09-01. **Status:** Active.

TK-099 shipped `requires:` with completeness **advisory**, on the stated condition that it would
block once coverage was complete. All 65 tools now declare, with no outstanding mentions, so the
condition is met and the gate blocks in both directions: a tool with no `requires:` block is a
finding, and so is a name mentioned in a body that is neither declared a dependency nor listed in
`mentions_only`.

**The staging was the point, not caution.** A gate that fails on every pre-existing file gets
switched off before it can ever be satisfied, so it had to warn while the backfill ran and block
the moment it could not produce a false positive. Six batches, ten tools each, every one judged by
reading the file rather than pattern-matching it: the difference between a dependency and a
cross-reference is the verb, and no grep can see a verb.

**What the graph now says that no one could see before.** Two skills depend on a repository that
is not this one: `sc-docs-sync` for the forbidden-token scanner and `sc-plain-language` for the
banned-words list, both canonical in `salvador-cloud-site` and referenced by path. Neither can be
fully imported into a repository we do not own, and the import must say so rather than let a gate
silently do less than it claims. That is the answer D1 was asked for.

**On the ids.** This entry is TK-103 rather than TK-100 because 100 to 102 were allocated by a
concurrent session working in this same checkout when it was written. Numbers are cheap and a
collision is not (TK-091): the gate that catches a duplicate catches it at merge, and taking a
number known to be in flight would have created exactly the merge it exists to fail.

## TK-104. The forge account is asked, not read

**Date:** 2026-09-01. **Status:** Active.

Three tools pinned or verified the forge account by reading local state, and on this machine local
state does not say what the forge sees. `gh auth switch --user <second-account>` returns success and
moves the label in `gh auth status`, while `gh api user` keeps answering the first. `gh auth token
--user` returns the SAME token for every account, verified by hash. Both accounts resolve to one
keyring slot, so `--user` selects a label and never a credential.

**Every affected tool was doing the thing it was written to prevent.** `identity-guard.sh` compared
the label, so it could block a correct push (it did, which is how this was found) and, worse, pass
while `gh` acted as the wrong account. `sct_gh_as` pinned with a token that was not the requested
account's and reported nothing, so a "pinned" call ran as whoever held the slot. And
`forge-visibility.sh`, written specifically to stop a 404 being read as absence, probed the other
accounts with the active account's own token, re-ran the call that had already failed, and answered
`unknown`. Asked about a repository that demonstrably exists, it said "absent, or no access".

**Nothing caught it because every test stubs `gh`, and the stubs honoured `--user`.** A stub that
implements the premise proves the logic and never the premise. The suite was sound and the ground
underneath it was not, which is the failure mode the fleet already names: still present, still
trusted, no longer working.

**The fix is the move the same guard already makes for ssh.** There, the remote URL is not trusted
and the forge is asked directly, because config says which key will be offered and not which key
was accepted (TK-041). The forge account now gets the identical treatment: `gh api user`, which
cannot drift from the credential, replaces every read of the label. The label is still read, but
only to describe the drift in the message, because a stale label misleads the next reader and
everything else still trusting it is wrong.

**Where it degrades and where it blocks, kept apart.** No stored token stays a degradation and falls
back to a bare call, as before (G44). A token that resolves to a DIFFERENT account is not ambiguous,
it is the harm, and it blocks. `forge-visibility.sh` gains a third answer, `cannot-check
shared-token`, for accounts it cannot tell apart: an honest refusal, not a confident absence.

**This does not restore pinning, and must not be read as if it did.** With one credential behind two
labels there is no per-invocation way to choose an account: `GH_CONFIG_DIR` reports the pinned name
and uses the other token, and switching moves the label alone. What changes here is that every one
of those failures is now loud instead of silent. Real pinning needs the accounts genuinely
separated, each authenticated into its own credential, and that is an operator action.

## TK-105. The pin's premise is made true, not assumed, and one claim is withdrawn

**Date:** 2026-09-01. **Status:** Active. Narrows TK-104.

TK-104 made `sct_gh_as` verify a pinned token by asking the forge who it belongs to, which is
right and stands. Two things about it needed correcting the same day.

**The lookup now runs with no ambient credential.** `gh` consults `GH_TOKEN` and `GITHUB_TOKEN`,
and this helper sets `GH_TOKEN` itself for the call it wraps, so a nested or already-pinned caller
was asking "which token belongs to this account" in an environment that already asserted an answer.
Whether the installed `gh` prefers the environment there is not the point. The premise should hold
because it was made to, not because a precedence rule currently favours it, and a stub test now
pins the property rather than the behaviour of one version.

**"Pinning is impossible on this machine" is withdrawn.** Measured directly: two separate keychain
items, two distinct well-formed 40-character `gho_` tokens, `gh api user` resolving each to its own
login, and `sct_gh_as gio-salvador` resolving correctly even with `GH_TOKEN` set to the other
account's token. The pin works here.

**What cannot be settled, and so is not claimed.** Both keychain items were rewritten during the
session (15:46:52Z and 16:04:13Z). Either the credentials were genuinely shared and were separated
mid-session, or both readings that concluded "one shared token" were taken in shells holding an
ambient `GH_TOKEN` -- a credential the reader had supplied to the thing being read. The evidence
does not distinguish these. Recording which question could not be answered is worth more than
picking the likelier story, because the next person can then re-run the measurement rather than
inherit a guess.

**The lesson is the one TK-104 already stated, turned on its author.** A test can only falsify what
it does not itself supply, and neither can a person: every reading that produced the retracted
claim was taken in an environment the reader had modified. The fix is not more care, it is removing
the ambient variable from the measurement, which is exactly what the lookup change does.

**What survives regardless.** The loud-failure machinery is correct whichever story is true: a pin
resolving to another account blocks rather than running as the wrong identity, and indistinguishable
accounts answer `cannot-check` rather than "absent". A guard that was unnecessary today still fires
the day the condition returns.

## TK-106. Vendoring is kept; the toolkit is not consumed by symlink alone

**Date:** 2026-09-01. **Status:** Active. Answers a question left open by TK-001 and TK-007.

**The question.** Should the toolkit simply be symlinked into `~/.claude` in its entirety, rather
than vendored per repository? It is the obvious simplification: it deletes the drift class that
0.6.6 had to build a gate against, and it replaces seven upgrade pull requests per release with
nothing at all.

**Rejected, on three grounds, in ascending order of weight.**

1. **A consuming repository's CI would lose its gates.** Measured the same day by
   `sct audit --all --fetch`: `book-builder` reports `ci gates`, meaning its own workflows invoke
   `.claude/toolkit`. A symlink into `~/.claude` exists on one laptop and nowhere else, so that job
   breaks. This is the concrete instance of the general limit already recorded in TK-001, which
   rejected the dotfiles subtree partly because "it is consumed only by symlink, so a client
   repository's CI cannot run any of its gates".
2. **A committed symlink is a hardcoded absolute path.** It would point at
   `/Users/<someone>/projects/salvadorcloud-ai-toolkit`, which this repository's own
   `check-hardcoding.sh` blocks, and which is meaningless to CI, to a second machine, and to any
   other contributor. It would therefore have to be gitignored -- at which point the repository
   declares nothing about which gates it runs, and the lockfile stops meaning anything.
3. **The reviewable diff is the property being bought.** The lockfile makes a gate change arrive as
   a pull request somebody reads (Goal G5, TK-007). Under a symlink, editing the toolkit changes
   the gates under every repository at once, with no diff and no review. For security gates that is
   the wrong trade, and it is the trade the drift gate exists to make visible rather than to avoid.

**What the drift problem actually was.** Six repositories ran a superseded `identity-guard` for
days. The cause was not vendoring; it was that **nothing gated staleness**. 0.6.6 added that gate,
so the cost of vendoring is now paid by a check rather than by an audit.

**What the data says instead.** The same audit shows the opposite problem to the one symlinking
would solve: six of seven repositories never run their vendored gates off this machine, which is
recorded in `docs/plans/inherited-debt.md` under "Most of the fleet never runs its vendored gates
off this machine". The remedy there is to make CI run them, not to delete the vendored copy.

**Unchanged.** The machine-level symlink install (`install.sh`) is still correct and still how
`~/.claude` is populated (TK-001, and the `install.sh` retention noted with it). This decision is
about the per-repository copy only.


## TK-107. Integrity and provenance are separate questions, and `--check` answers only the first

**Date:** 2026-09-01. **Status:** Active. Shipped in 0.6.12 (#109).

**What went wrong.** `sct vendor --check` copied from `$SCT_HOME`, the checkout the running `sct`
happens to live in, diffed that against the vendored tree, and never read `toolkit.lock` at all.
Under a correctly installed symlink those two agree, so the difference was invisible for as long
as nothing disturbed them. When they diverged it was wrong in both directions. A client
engagement repository, correctly pinned to a released tag, was told its copy had drifted and its
pre-push guard refused every push, with nothing in that repository having changed. And a lock
naming one version over a tree from another returned exit 0 with a success message naming a
version that was not the pin.

**Two questions were riding on one exit code.**

1. Has this vendored copy been altered since it was vendored? Answerable from the repository
   alone, offline, at any distance from the pin.
2. Is the running toolkit the version this repository pinned? A different question, and not a
   reason to stop somebody pushing.

**The decision.** `sct vendor` writes a per-file hash manifest beside the lockfile, and `--check`
verifies the tree against that manifest, consulting no toolkit checkout. Question 2 is reported
and never fatal. The manifest also catches a file ADDED to the vendored tree, which hashing only
what the manifest lists would miss.

**Exit codes are part of the contract, and callers must not collapse them.** `0` verified match,
`1` verified MISMATCH, `3` CANNOT VERIFY. `pre-push` maps `3` to its degrade-to-off path. The
first draft of the fix refused whenever the lock's commit differed from the running checkout,
which would have blocked every correctly-vendored repository in the fleet for the whole window
between releases, because during ordinary development the toolkit sits at tag+N. That is what
TK-072 exists to prevent, and it was caught in review rather than by a gate.

**What this does NOT claim.** The manifest is committed beside the tree it attests, so it is
self-attesting: edit a file and its manifest entry together and `--check` returns 0. That is the
right trade for drift, because the manifest change is then a reviewable diff and review is the
real control. It detects drift and accident, not a determined adversary, and it must not be cited
as tamper evidence. Recorded in `bin/sct` and in SECURITY.md's guard table so that the honest
answer is available before somebody needs it for a questionnaire.

**Removed with it.** `pre-push` used to gate the content diff on the VERSION file equalling the
pin. That was a proxy for "is this diff meaningful", and it leaked: VERSION moves only on
release while content moves on every commit, so a checkout three commits and one new gate past
the tag still read as the pinned version. That gap is where the incident lived.

## TK-108. A machine-global path is not a place to run an experiment

**Date:** 2026-09-01. **Status:** Active. The structural finding of the 0.6.12 evening.

**It happened twice in one evening, in two disguises, and neither time did the mechanism resemble
the symptom.**

First, `~/.local/bin/sct` was repointed at an unmerged feature-branch worktree. `install.sh` was
the only writer to that path anywhere in the toolkit, and it pointed the whole machine at
whatever checkout it happened to run from, silently and with no scoping. Every repository's
`sct vendor --check` then measured against that branch. A client repository was told it had
drifted, its pushes were refused, and unreleased work was briefly vendored into it. The visible
symptom pointed at the client repository both times it was investigated.

Second, and more instructive because nobody was careless: a session ran a vacuity proof on
`gitops/hooks/pre-push`, deliberately reintroducing a defect for about seventy seconds to confirm
that a new assertion actually fails on it. That is the correct discipline and exactly what
TK-109 argues for. But the INSTALLED hook tracked that working tree, so a controlled experiment
on a file under test became an uncontrolled change to something every repository on the machine
executes, and it landed in the middle of another session's live push.

**The decision.** Editing a file that something machine-wide resolves to is an uncontrolled
experiment however careful the edit is. The fleet already treats the forge CLI's active account
as not-to-be-touched for this reason (TK-094); a symlink on `PATH` and an installed hook are the
same class of state and had none of the same care.

Enforced so far: `install.sh` refuses to repoint `~/.local/bin/sct` when run from a linked
worktree, naming the canonical install and the PATH-scoped alternative instead, with an explicit
override for somebody who means it. Not yet enforced, and left as the open half: nothing stops an
edit to an installed hook, and the honest mitigation for now is to run experiments in a worktree
whose files nothing global resolves to.

## TK-109. A structural assertion is not a behavioural one

**Date:** 2026-09-01. **Status:** Active. Extends the both-directions rule in G46.

**338 tests passed against a control that could not run.** `pre-push` captured a status as
`( ... ); rc_vc=$?` under `set -euo pipefail`. A bare compound command exiting non-zero is not
exempt from `set -e` because the next line reads `$?`: the shell dies at the subshell, and every
arm below it is dead code. The arm written specifically so that a CANNOT VERIFY would degrade
rather than block had never once executed, and a repository whose copy predated manifests was
refused with nothing printed.

The suite could not see it. Its assertions read the hook's text and asserted that the arm EXISTS,
and it did exist. It was simply unreachable. **Asserting that a branch is present is not
asserting that it can be reached**, and the tests carried a comment admitting they were
structural rather than behavioural, which is precisely where the defect landed.

**The decision.** Where a gate's behaviour matters, lift the real lines out of the shipped file
and execute them against a stub, asserting both what is printed and the resulting exit status.
Keep structural assertions only for what execution cannot reach, and say in the file that they
are structural so a reader does not mistake their coverage.

**The corollary, which cost more than the bug.** A proof that a test is not vacuous can itself be
invalid, and from outside it is indistinguishable from the real thing. The first such proof here
reverted the whole hunk to watch the new test fail; that also deleted the line the test anchored
its lift on, so the block under test came back empty and the assertions passed trivially. Read as
"the test does not catch it", it nearly caused a sound test to be rewritten. Mutate the smallest
thing that expresses the defect, keep every anchor the test depends on, and check that the
assertions which stay green stay green for a reason you can state.

Three harnesses were written before one could be trusted. One grepped for a marker in the
output, which is absence-of-a-string and passes for a thousand reasons. One ran the block in a
subshell of the suite, where an interactive `chpwd` hook made `cd` fail under `set -u`. One used
`env -i ... bash --noprofile --norc`, which on this machine did not invoke bash at all, so the
status asserted was a usage error from an unrelated binary. All three reported green while the
property was broken. What shipped is a plain temporary script run with plain `bash`.

## TK-110. The changelog is written against the tag range

**Date:** 2026-09-01. **Status:** Active.

**What happened.** The 0.6.12 changelog entry was drafted on the release branch and was accurate
for it. Another pull request merged between the release commit and the tag, so the tagged range
contained a change the entry did not describe, and that change ships a CI gate consuming
repositories inherit. It was caught by a person reading the range, not by a gate, and corrected
in #112 before anyone consumed it.

**The decision.** A changelog describes a RANGE, not the branch it was drafted on. Write it, or
re-read it, against `previous-tag..HEAD` at the moment of tagging. The repository's own stated
reason for the lockfile applies here unchanged: an upgrade nobody can describe is an upgrade
nobody can review, so an entry that omits part of its range is a defect rather than an omission.

## TK-111. A session branch is named like the pull request it becomes

**Date:** 2026-09-01. **Status:** Active. Closes the open question left by TK-110's entry.

**The conflict.** `sct session start` produced `session/<slug>`. `sc-open-pr` requires a prefix
from the repository's own `branch_prefixes`, and no repository lists `session`. So every session
branch had to be renamed by hand before it could be proposed. Three were renamed in one evening,
which is the point at which a convention has stopped being one: a rule worked around on every
use is a rule nobody is following, and the rename is exactly the moment a branch can quietly
acquire a name that does not describe what it holds.

**The decision.** `session start` takes `<type>/<what>` and creates that branch, so a session
begins on a branch that is already proposable. An untyped name defaults to `chore/`, which is a
conventional type everywhere and is honest about work not yet classified, and it says so rather
than choosing silently. A type the repository does not declare is refused, naming the allowed
set.

**Where the list lives, and why not here.** The prefixes are read from `.claude/open-pr.yaml`,
which already owns them. Repositories differ: this one allows eleven types and another in the
fleet allows five. Restating the list inside `sct` would be the second copy that
`check-single-source.sh` exists to forbid, and it would drift the first time a repository
changed its own. `sct` carries a fallback used only where no manifest declares any.

**`session end` had to learn the same spelling.** The registry is keyed on the slug, and `end`
derived it from the whole name, so ending `fix/thing` looked for `fixthing` and reported a
session that plainly existed as absent. It now strips the type the way `start` does, and still
accepts the untyped form so a session started before this change can be ended after it.

## TK-112. A manifest is only true where its files can be committed

**Date:** 2026-09-02. **Status:** Active. Shipped with the vendor ignore pre-flight.

**What went wrong.** TK-107 made `sct vendor` write a per-file hash manifest from the tree it had
just written, and `--check` verify against it. The manifest was built by a filesystem walk. The
host's `.gitignore` was never consulted, and it is the host's ignore rules, not the walk, that
decide which of those files reach a commit. A consuming repository carried an ordinary
`*secret*` pattern, which matched `scripts/sc-secret`, the toolkit's own secret accessor, by name.
The file was vendored, hashed into the manifest, and never committed. On the vendoring disk
`--check` returned 0 and the pull request said so. In a fresh worktree of the same branch it
returned 1, "vendored file missing", and both the vendored and the machine-wide `pre-push` then
refused every push as a hand-edited copy. Before TK-107 the same repository had no manifest and
`pre-push` degraded to off, so the integrity fix turned a silent gap into a hard false positive
for every clone but one.

**Neither side was wrong on its own.** The pattern is a sensible default for a repository that
holds engagement material. The file is code with no value in it. Only the vendor run sees both,
so the vendor run is where the disagreement has to be caught.

**The decision.** Before `sct vendor` writes anything it runs every path it is about to write
through `git check-ignore`. If any is ignored it refuses with exit 1, names the matching rule per
file, prints the exact `!path` negation lines to add, and leaves the repository as it was. The
check runs before the `rm -rf` of the old tree, so a refusal is not a half-upgrade. `--check`
additionally explains a missing file when an ignore rule accounts for it, because a manifest
written before this pre-flight can still list one.

**What was rejected.** Excluding `sc-secret` from the gates profile. It is called by
`check-public-ready.sh`, `check-coverage.sh`, `sc-env` and `check-hardcoding.sh`, so the gates
need it, and excluding by name fixes one file while `*coverage*`, `*token*` and `*credentials*`
stay live against the rest of the tree. Having the manifest honour the host's ignore rules by
skipping ignored files was also rejected: it makes the manifest differ per host, which is
exactly the environment dependence TK-107 removed. A tracked file is not reported by
`check-ignore`, so a host that has already un-ignored and committed the path is not asked twice.

**Test.** `tests/run.sh` vendors into a repository ignoring `*coverage*`, asserts the refusal,
the named rule, the printed remedy, that nothing was written, that the negation unblocks it, and
that `--check` on a clone missing the file explains why.


## TK-113. A bot command is not speech, and the guard still does not carve it out

**Date:** 2026-09-02. **Status:** Active. Proposed and declined in one review; the narrow half was kept as a design.

**What was asked.** The unattended dependency sweep cannot post the one thing it needs, a rebase
request addressed to Dependabot, because `no-outward-send.sh` refuses every pull-request comment
as published speech attributed to the operator. The operator asked for the skill to be allowed
to post.

**What was found instead.** Mapping where a carve-out would fit exposed that the guard was
already open: a bare `NAME=value` prefix defeated its whole shell layer, HTTP sends included,
and the sibling gitops guard instructs operators to write exactly that prefix. Closed in #113.
The accidental hole permitted far more than any deliberate carve-out would.

**The carve-out that was drafted.** Allow a pull-request comment only when the invocation
declares itself and the body is exactly one allow-listed bot command (`@dependabot rebase` or
`@dependabot recreate`) with no prose attached. Excluded on purpose: `@dependabot merge`, which
lands code and belongs to `sc-land-pr`; `@dependabot close`, which signals rejection of a version
and Dependabot then stops re-proposing it (nine pull requests were lost that way in a consuming
repository on 2026-09-01); any review, which is a judgement whatever its body says; and any body
with a word appended, so the allow-list cannot smuggle a sentence. Nine cases were verified
against the patched hook.

**The decision.** Take the bypass fix. Do not take the carve-out, for now. The guard's own
rationale holds: under-denying costs a client a message they never approved, and a machine
addressed command is the only case with no judgement in it, which makes it the only case worth
revisiting. Until then the skill drafts the command into its report and a human posts it; the
friction is real and it is preferred to the hole.

**Revisit when.** The unattended sweep is blocked on a rebase request more than once a month, or
the run-token design (queued generalisations) lands and a declaration can be tied to a skill
that actually ran. The drafted patch and its nine cases are in the 2026-09-02 proposal delivered
to the operator; the design is recorded here so the next person does not start from zero.

## TK-114. A folder-wide exemption is allowed again, and the note is what makes it a decision

**Date:** 2026-09-02. **Status:** Active. Shipped as `sct exempt`.

**What was asked.** A command to exempt a folder, including every subdirectory, from adoption
and the fleet hooks, instead of editing the registry by hand one repository at a time.

**The tension.** TK-084 removed the blanket `~/projects/personal/*` rule precisely because a
folder-wide exemption exempts whatever is placed there later, with no decision taken. A command
that writes one back is the same mechanism, so the question was whether it reintroduces the
same failure.

**The decision.** It does not, provided the decision is written down at the moment it is taken.
`sct exempt <dir>` refuses to run without `--note`, stamps the note with the date and the
command, and prints that everything placed under the folder later inherits the exemption. The
2026-08-27 rule failed because nothing recorded why the folder was exempt or that anyone had
chosen it; the entry was a location. An entry with a reason, a date and a stated scope is a
decision, and the register (`sct exempt --list`) shows it beside the others.

**Why two entries and no reader changes.** Every reader of the exempt list (`sct adopt`,
`sct init`, `gitops/setup-gitops.sh`) matches with a shell `case` pattern, where `*` crosses
`/`. So `<dir>/*` already covers every depth, and the bare `<dir>` covers the folder itself.
Writing both keeps three readers untouched and keeps a hand-written entry indistinguishable from
a command-written one, which is the property the register had before and should keep.

**What it does not do.** It never detaches hooks from a repository already under the folder;
that remains `gitops/setup-gitops.sh` or `sct init` re-run there, and the command says so. And it
writes through the registry symlink rather than replacing it, because the registry is versioned
in the instance overlay and a rename over the link would silently unversion every exemption.

## TK-115. Closing the unsigned-tag debt broke every push on the machine

**Date:** 2026-09-02. **Status:** Active. Shipped with the 0.7.0 release.

**What happened.** `git config --global tag.gpgSign true` was set to close the cause of the
unsigned-tag debt, so the default path would sign from then on. The next push was refused by
`pre-push` with `393 passed, 1 failed`. The suite passes at the prompt on the same tree, minutes
earlier, on byte-identical code.

**The cause.** The version-bump fixture builds a throwaway repository, sets `commit.gpgsign false`,
and creates a tag with output suppressed. It never set `tag.gpgSign`, so the new global default
reached it, `git tag` tried to sign in a repository with no signing identity, failed into the
suppressed output, and created no tag. The fixture then measured a repository with no tags, and the
case asserting that a breaking change refuses `0.6.13` flipped. One line in the fixture, and because
this suite **is** the repo check, every push on the machine was refused until it was found.

**The class, third instance.** The suite already leaves the caller's `GIT_*` variables behind
(TK-055) and their forge credentials (#89), each after the same failure: a fixture inheriting
something the thing under test is meant to be independent of, so the test measures the machine
rather than the code. Signing configuration is the same class and was not covered. A fixture
neutralises the environment it is sensitive to, or it eventually reports on the wrong subject.

**Why it is written down rather than just fixed.** It is the shape recorded in the debt register
for the refused `v0.7.0` tag push: a suite that fails under the hook and passes at the prompt, with
the hook reporting a count and no name. That earlier instance is still unexplained and now
unexplainable, because the ref it held is gone. This one was solved in minutes for one reason: the
hook's output was read for the failing case's **name** instead of its last lines. That is the whole
argument for the queued change making `pre-push` re-print the failing cases after a failed repo
check, and it now has two instances behind it rather than one.

## TK-116. The signing audit judged intent, and the artefact is what consumers get

**Date:** 2026-09-02. **Status:** Active. Shipped in `sc-gitops-audit` and `sc-gitops-auditor`.

**The gap.** The audit checked `commit.gpgsign` and a present `user.signingkey`, and spot-checked
that the last commit was signed. Nothing looked at a tag. So `v0.6.13` and `v0.7.0` were both cut
unsigned, both carrying security-control changes, with a request for signed tags on record between
them, while the signing check passed every time it ran. Configuration says what *would* be signed;
only `git tag -v` says what *is*, and a consumer pins the tag, not the configuration.

**What was added.** `tag.gpgSign` and `tag.forceSignAnnotated`, so an annotated tag signs by
default and one that cannot be signed fails rather than being written unsigned; and a check of the
newest release tag itself. Blocker on public tier, where consumers vendor from tags, major on
private.

**Staged, deliberately.** Older non-verifying tags are counted and the newest offender named, never
failed. Every repository here has unsigned history, and a gate that fails on day one against
inherited content gets bypassed rather than adopted (TK-025). It also would not be a hygiene fix:
deleting and re-pushing a tag consumers may already pin is a release decision that belongs to the
operator, which is why `v0.6.13` is reported and left alone while `v0.7.0`, still unpushed, was
re-cut signed.

**What was deliberately excluded.** `push.gpgSign`. A signed push requires a receiving end that
advertises the capability, and where it does not, every push is refused; a standard that bricks
pushing would be abandoned within a day. It is named as excluded rather than omitted, so the next
person does not read the absence as an oversight and add it. `merge.verifySignatures` verifies
rather than signs, and globally it refuses any merge of an upstream commit nobody here signed, so
it stays a per-repository choice.

**A fourth instance of the fixture-leakage class, found while writing this.** Verifying whether the
forge accepts signed pushes meant running `git -c push.gpgSign=true push --dry-run`, which failed
three unrelated test cases. `-c` travels as `GIT_CONFIG_PARAMETERS`, the suite did not unset it, and
so the fixtures measured the invocation rather than the code. After `GIT_DIR` (TK-055), the forge
token (#89) and the signing default (TK-115), the runner now also drops `GIT_CONFIG_PARAMETERS`,
`GIT_CONFIG_GLOBAL`, `GIT_CONFIG_SYSTEM` and `GIT_CONFIG_NOSYSTEM`. The pattern is stable enough to
state: **any environment channel that can change git's behaviour is neutralised at the top of the
suite, not discovered one incident at a time.** The dry run never reached the server, so whether
the forge supports signed pushes is still unverified here, and the guidance says so rather than
asserting it.

## TK-117. A finding is not a regulatory risk until somebody says who the regulation binds

**Date:** 2026-10-02. **Status:** Active. Shipped as the `sc-regulatory-risk-mapper` agent.

**The gap.** The security audit produces findings and the data-flow map produces an inventory, and
`sc-regulatory` checks whether a sentence about a regulation is accurate. Nothing sat between
them. A report that had to say "this finding bears on that obligation" was written by hand, and
the step most likely to be wrong, whether the regime applies at all, was made silently by whoever
wrote it.

**What was added.** One agent, per repository, that maps what the other two established onto the
obligations it touches. Three constraints carry the design.

- **It translates and never discovers.** Every risk cites a finding it was handed. If it could add
  findings from its own reading, two tools would disagree about the same repository, which
  TK-088 already rules out for the dossier.
- **Applicability is an input.** Whether a regime binds turns on legal entities, authorisations
  and contracts, none of which is in a repository. The caller supplies a record and each risk
  carries one basis from it: `direct`, `contractual`, `hypothetical`, or `unresolved` where the
  record is silent. An agent that inferred applicability from the code would produce the most
  confident sentence in the report from the least evidence.
- **Severity is derived and capped.** It never exceeds the cited findings, and a `hypothetical` or
  `unresolved` risk stops at major. A regime nobody has established applies cannot be the reason a
  release is blocked.

**What was deliberately excluded.** A skill to fan it out and a host manifest. The first run is by
hand, on one repository, and the manifest keys worth having are the ones that run shows are
needed. Building the orchestration first would fix the shape before there is evidence for it.
Citation accuracy also stays out: the agent labels what it read in the mirror, and `sc-regulatory`
remains the lens that verifies it.

**MiCA joins the mirror in the same change**, because the agent's first rule about citations is
that an article is read before it is cited, and a regime absent from the mirror can only ever be
labelled unverified.

**What the first run changed, the same day.** The first version took a risk's severity from the
highest finding among everything it cited. On its first repository one severe finding touched six
obligations and produced six blockers, every one of which fell when that finding's rating did not
survive refutation. The rule also rewarded leaving a finding out of an evidence list to keep a
rating down. Severity now comes from a named **driving finding**, the one the obligation squarely
concerns, and everything else cited is supporting evidence. The same run showed a record can name
a basis and still leave open whether this repository is inside the arrangement, which is neither
silence nor certainty: it is now a stated condition on the basis, and it caps severity at major.

## TK-118. A scheduled job names the installed command, not a checkout and not `$PROJECTS_HOME`

**Date:** 2026-09-03. **Status:** Active. Recorded 2026-10-02.

**Asked.** While giving `sct sweep` a scheduler entry, the instruction was to use
`$PROJECTS_HOME/<toolkit>` wherever the entry needed the repository's path, so the schedule would
not hardcode where a checkout lives.

**Decided.** The entry names the installed command through its fixed link,
`$HOME/.local/bin/sct sweep`, and carries no repository path at all. It stays report-only: the
scheduled pass notices and the operator acts, as `CHARTER.md` G6 states, so `--prepare` is a manual
act.

**Why the variable was not used.** `PROJECTS_HOME` is exported from one place, the interactive
shell's startup file. A scheduled job does not read that file, so `$PROJECTS_HOME/...` expands to
the empty string inside the job, the `cd` fails, and the failure lands in a log nobody reads.
Checked on 2026-10-02: the variable is unset in a non-interactive shell, and the entry runs to
completion under cron's default `PATH`. `$HOME` is safe in a schedule line because the scheduler
sets it, which is why the entry uses it.

**What the path-free form bought, observed.** The checkout was later moved to a different parent
directory. The entry needed no edit and kept running: the log holds four report headers, the last
written on Monday 28 September at 06:17, and a run on 2026-10-02 after the move exited 0 against
nine repositories. The one thing a move does require is re-pointing the `~/.local/bin/sct` link,
which `install.sh` does. A job that must `cd` into a repository, such as the dependency-PR entry in
the same crontab, does need a resolver and uses `projects.json` for it; the sweep goes nowhere, so
it needs none.

**Ruled out: a launchd agent in place of cron.** It was offered on 2026-09-03 because no log existed
that day, which was read as the job never firing while the Mac slept. The inference was not
supported: the entry has fired on every Monday since. With no failure to fix, the migration was not
made. If a Monday is ever missed, the missed-run behaviour of launchd's `StartCalendarInterval` is
the reason to revisit this, and the log's missing header is how it would show.

## TK-119. The hardcoding gate ran in one place and claimed three

**Date:** 2026-10-02. **Status:** Active. Shipped with `gitops/lib/push-hardcoding.sh`.

**What was found.** On 2026-10-02 several repositories moved from directly under the projects
directory into a group directory beneath it. The move found paths spelled out across a number of
repositories and in scheduled jobs, and no gate had stopped one of them. The linter that should
have was sound. Its header said it had three callers, the pre-push hook first among them, and the
hook had never called it. It ran in this repository's CI, in one consuming repository's CI, and
wherever someone remembered to invoke the audit skill. G18 was marked Enforced throughout.

**Three more reasons it would not have caught them even where it ran.** Path findings warned
unless a flag was passed, and no caller passed it. Its scope was four directories and three shell
extensions, so a README, anything under `docs/`, a workspace file and a tracked dotenv file at a
repository root were invisible. And its range mode intersected the changed files with the working
tree and read them from disk, so a push of a branch that was not checked out was judged on content
that was not the content being pushed.

**What changed.**

- The hook runs the linter, as step 3b, through a script the suite can run. A step that lives
  inside the hook can only be proved by running the hook, which needs signing and a remote, so it
  ends up asserted by searching for a string. That is how a header came to describe a call that
  did not exist (TK-109).
- Every file in a run that is not binary is in scope.
- A range run takes its file list, its content and its allowlist from the range's tip. The
  allowlist matters most: read from disk, a push could not unblock itself by adding the exception
  the refusal message tells it to add.
- The step judges what the branch adds: the diff from the merge-base with the remote default
  branch. Judged on the literal pushed range, a rebased push counts the default branch's own lines
  as the branch's, which is the same sweep the hook already filters out of its signing check.
- A new flag blocks only a path finding on a line the range adds. An untouched line in a touched
  file stays a warning, so a gate can refuse new hardcoding without first clearing a backlog.

**The lookup order differs from the other guards, deliberately.** The identity guard and the
generic gate are looked up vendored-first. The new step's scripts are looked up beside the hook,
by its physical location, and never in a vendored copy. The hook git runs is the toolkit checkout.
A consuming repository's vendored linter is older until it re-vendors, and it rejects a flag it
has never heard of, so a vendored-first lookup would have switched the step off in exactly the
repositories it exists for, until each took a release.

**Exemptions.** The six existing ones are kept. One is added: a vendored toolkit copy. The host
cannot fix those files, their integrity is already verified against a manifest (TK-107), and they
accounted for the one warning most consuming repositories reported.

**A known property of the allowlist.** An entry suppresses a finding whose location or matched
text contains it. So an entry also suppresses any other finding on a line that contains it. The
three entries this repository adds are a retired exemption rule quoted in prose and two
append-only history files. A real finding on a line that also quotes that rule would be
suppressed with it.

## TK-120. A gate that never refused a push does not start by refusing them all

**Date:** 2026-10-02. **Status:** Active.

**The decision.** What the pre-push hardcoding step refuses is a per-repository mode, the git
config key `gitops.hardcoding`, copied from the tier registry by `gitops/setup-gitops.sh`.

| Mode | Secret-shaped file, literal secret | Path on a line the branch adds | Path already there |
|------|------------------------------------|--------------------------------|--------------------|
| `warn` | reported | reported | reported |
| `block` | refuses | refuses | reported |
| `block-all` | refuses | refuses | refuses |

Unset means `warn` in this change. It becomes `block` in a later change, merged only after the
release that carries this entry's announcement has been cut. The hook every repository runs is the
toolkit checkout, so a changed default is live when it merges, not when a tag is cut, and "warn
for a release" is only true if the order is kept.

**Per tier.** The target is the same on both. A hardcoded path breaks portability identically on
both, and the paths the move found were mostly in private repositories. The tiers differ in one
thing: on public tier a home path already in the tree is also a disclosure, so the config audit
reports it as a major there and a minor on private tier.

**Why not block from the start.** `docs/deprecation.md` requires a gate moving from advisory to
blocking to be announced, to warn for a release, and to show its count in between. That covers
secret findings as much as path findings. The linter has always classed a secret finding as
blocking, but no push had ever been refused on one, because the hook never ran it. Calling that
"only a new call site" would have been a promotion with the announcement skipped, and the counts
across the fleet are not zero. The cost is stated rather than hidden: for one release cycle, a
new hardcoded path draws a warning and not a refusal in any repository that has not opted in.
`block-all` is never promoted by default. It is for a repository that has reached zero.

**One departure, taken deliberately.** This repository's own CI passes the flag that makes every
path finding block, from this change, with no release of warning first. The policy's reason is
that a gate promoted over a backlog gets bypassed. Here the count is zero at the commit that adds
the flag, CI has printed the count on every run, and no other repository is affected: a consuming
repository's CI gets the flag only if it adds it. The owner's merge of the pull request that
carries this entry is the acceptance.

**Opting in is two steps.** The hook reads git config, not the registry. Setting `hardcoding` for
a repository in the registry changes nothing until the installer is run again for it. Left unsaid,
that is a repository its owner believes is protected while it still only warns.

## TK-121. A location that does not resolve is never guessed

**Date:** 2026-10-02. **Status:** Active. **Amends** G18 and G17, and TK-027 for a declared scanner location with
nothing at it. An exception to TK-010's order, stated below.

**The old rule.** G18 read: "Variables resolve at runtime; fallbacks are project-root only." The
linter enforced exactly that. A home-relative project path with a trailing segment was a finding,
and the same path with none was a compliant fallback. Forty-seven skills and agents and two
templates told their reader to fall back to it.

**Why it was wrong.** It assumes every repository sits directly under one projects directory. Once
a repository sits in a group directory beneath it, the fallback names a location that does not
exist, and a tool that follows it is not degraded, it is wrong while reading as resolved. The
pre-push hook carried one such fallback, to a single named repository, inside a toolkit that is
generic and public. When the registry entry behind it went stale the hook did not fail. It found
no scanner at the guessed location and took its generic gate, and nothing said so.

**The rule now.** A location resolves at runtime from the path registry or a declared environment
variable. One that does not resolve is never guessed: the tool stops and names what it needed, or
degrades and says so where the dependency is optional. There is no fallback form, at any depth,
and the linter flags the retired sentence even in its placeholder spelling, which is what keeps it
from being written again. G18 moves to **Partial** until the promotion in TK-120 lands. It was
marked Enforced while its enforcement ran in one repository's CI, which is the fault the status
column exists to prevent. G17's note carries the same qualification for its hardcoding half.

**The scanner's location.** `gitops/lib/resolve-scanner-root.sh` replaces the function in the
hook. It tries the path registry, then the declared variable `SCT_SCANNER_REPO_DIR` read through
`scripts/sc-env` from inside the repository being pushed. Registry before variable is the reverse
of the accessor's own order and of TK-010's most-specific-first rule. It is deliberate: the owner
asked for the registry to stay primary, and the instance's own rule makes it the single source for
cross-project paths. The variable is for a machine that has no registry.

The accessor exits non-zero when a repository has no declaration file and when the variable has no
value. The resolver treats both as "this layer did not answer". Passing the status through would
have turned "undeclared" into a refusal in every repository that declares nothing.

**Three answers.**

- Declared, and the scanner is there: the canonical scanner runs.
- Undeclared: the hook says so, names the key and the variable, and takes TK-027's chain
  unchanged. TK-027's reasoning stands. A hook that is unusable without one specific checkout is a
  control that gets disabled, and a third party adopting the toolkit has no such checkout.
- Declared, and nothing is there: the push is refused, on both tiers. This is the amendment to
  TK-027, which used to send this case to the generic gate too. A declared location that points at
  nothing is the stale-registry case, and it must not be missable.

**The cost of the third answer, and its relief valve.** A second machine that shares the registry
but has no checkout of that repository would have every push refused. `GITOPS_ALLOW_NO_SCANNER=1`
turns the refusal back into the undeclared case, with a line on every push saying the canonical
scanner did not run.

**Not done.** The registry entry the resolver reads is still named for one instance's repository.
Renaming it to a role touches every skill that resolves through it and every instance registry. It
waits for a second instance that keeps its scanner somewhere else.

## TK-122. The linter's filename rule names secret stores, and the generic gate's does not yet

**Date:** 2026-10-02. **Status:** Active. A recorded weakening of one security gate, as `docs/deprecation.md` requires.

**The noise.** The linter blocked any tracked file whose name contained "secret" or "token". That
caught a forbidden-token scanner and its word list, a design-token stylesheet, and anything else
that merely mentioned the word. The findings were blocking, so a repository with such files could
not wire the linter in without allowlisting its own tooling. TK-112 had already recorded a name
pattern of the same shape, in a host's ignore rules, catching the toolkit's secret accessor.

**The rule now.** Only the two substring alternatives change. A name matches when it says the file
is one: up to its first dot it is exactly `secret`, `secrets` or `token`, or it begins
`client_secret`, or its last extension is one of the first three. The dotenv file, the key and
tfvars extensions and names beginning `id_` are unchanged.

**The risk now unmitigated.** A secret kept in a file whose name merely contains one of those
words is no longer caught by the linter's name rule. What still catches it is the content scan
gitleaks runs in the same hook and in CI (G20), and gitleaks does not catch a low-entropy secret.
That residue is the accepted risk. **Accepted by** the owner, who asked for this narrowing.

**What the same change strengthens.** The rule now reaches every file in a run, not four
directories. A tracked dotenv file at a repository root was invisible before. The credential-name
expression gains names built on PSWD and PWD, and names ending in PASS or PW after an underscore.
The shell's own working-directory variables are excluded by exact name.

**The two lists differ, on purpose.** `scripts/check-public-ready.sh` carries its own copy of the
old list, substring alternatives included, and it is the generic gate the hook falls back to under
TK-027. It is left exactly as it is. Narrowing it would weaken a second security gate, and the
request covered the linter only. So a file the linter passes by name can still be refused by the
generic gate. Unifying the two in one file both gates read waits for the owner's acceptance of the
narrower rule there. The review of this change found three things that unification must carry:
the shared file's own name must not contain either word, or a host's ignore pattern refuses to
vendor it (TK-112 again); a gate that cannot read the rule must block, not skip it; and the
generic gate's own path exemptions stay where they are.

**Also left open.** The linter flags the macOS home prefix only. The Linux one waits for a second
machine or a contributor on Linux, with its own false-positive measurement.

## TK-123. A reply to the client is a surface of its own, keyed to the tenant

**Date:** 2026-10-08. **Status:** Active. Decides D2 of the sc-slack-persuasion plan and retires its queued row.

**What happened.** `sc-nda-check` accepted seven surfaces, every one of them an outward material
of the author's own: a CV, a pitch, the site, a book, a social post, the open public. Any other
declared surface fell back to `public`. A working message to the client inside the client's own
workspace, a Slack reply about the client's own data, a Jira comment, a mail from the account the
client issued, had no surface. It fell to `public`, whose rules exist to keep an engagement's
detail off a surface anyone can read, and a working message to the client is nothing but that
detail, so it could not pass. The host's send rule requires the check before anything leaves the
machine, which left two outcomes in practice: the check was skipped, or it was run and ignored. A gate that legitimate work cannot
pass is not a gate, it is a habit of bypass waiting to form, which is the argument TK-025 made
about the style gate.

**The decision.** An eighth surface, `client_workspace`: disclosure back to the disclosing party,
inside its own tenant. One surface for Slack, Jira, Confluence and mail, because the rules turn on
who can read the content, not on which tool carries it. Its rules invert the others. The tenant's
own information is allowed, since it is the tenant's and is going back to the tenant, and
everything else is at its strictest, because the risk on this surface is one client's information
reaching another client.

- **The tenant is declared by the registry, not by the caller.** Only an entity whose entry
  declares a `client_workspace` surface can be the tenant; the caller names one only when several
  qualify. A past client's workspace therefore cannot be declared by mistake, and a declaration
  that resolves to no tenant runs at `public` and reports the fallback as a finding.
- **Every other entity is most restrictive**: naming blocked, metrics ranged, any narrowing pair a
  blocker whatever the entity's own fingerprint setting. The reader is a client with every reason
  to identify a previous one.
- **The engagement's personal material is never restated**: every file in the directory that
  holds the tenant entry's `fact_source`. A derived analysis carries its source's provenance, so
  summarising does not launder it. The finding names the file and never quotes it.
- **The canonical forbidden-token scan stays enforced.** Fee figures and contract terms stay
  forbidden here as everywhere. The tenant's own counterparties are the tenant's information, not
  unknown entities. The testimonial and verbatim-reference checks do not apply, because nothing
  is published.

**Two questions the owner answered.** The send is the disclosure, not the draft: a draft that a
draft tool stores in the tenant is not yet a disclosure for this check, so the host send rule's
sequence (draft, check, a person sends) stands unchanged. And a third party inside the workspace
does not change the rules; the reach of the destination does. On open reach (a public channel, an
open Atlassian space, a distribution list) the tenant's own information is limited to what the
thread is about, a major with the remedy of a narrower destination. On restricted reach (a
private channel, a restricted space, named recipients) no such limit applies: who sits there is
the tenant's membership decision. Undeclared reach is open.

**Name.** D2 proposed `workplace`. `client_workspace` names whose tenant it is; the author's own
workspace is not a client's, and a reader of the registry should not have to guess.

**What this does not change.** `sc-slack-persuasion` keeps `public` as its default, so a host
whose discussions live in a client's tenant opts in through `nda_surface`. The reviewer agents'
SURFACE enumerations are untouched: they judge content quality on outward surfaces, and nothing
on this surface reaches them. The registry line itself lives in the instance overlay, as every
engagement fact does.

## TK-124. A register operator is a second declared route: a channel, never a person; the listed projects, never another

**Date:** 2026-10-13. **Status:** Active.

**What happened.** A consuming repository adopted an incident process in which every incident has
its own private channel, opened with a link to the record, and every new incident is announced in
one named channel. That is three Slack writes in the first minutes of every incident, and the
outward-send guard denied all three to every session, so the person leading an incident made
them by hand while also running it. The operator asked for the session that keeps the record to
be able to make them.

**Decision.** `hooks/no-outward-send.sh` honours a second declaration, `SCT_VIA=sc-register-operator`,
read from the hook's environment exactly as the governance-publishing one is. Declared, a session
may call `slack_create_conversation` for a private channel and `slack_send_message` for a
channel; and, with `SCT_JIRA_PROJECTS` listing plain project keys, may create, edit, transition
and append a comment to issues in exactly those projects over the named MCP tools. Nothing else
moves. Widened from incidents to registers the same morning, on the operator's instruction, when
the risk register and the delivery board were put under the same grant as the incident register.

**Why this shape.** The first declared route established the pattern and its honest limits: a
standing grant made by the operator at launch, which a session cannot mint for itself, stronger
than a prefix any caller can type and weaker than an approval per act. An incident is the case
where a per-act approval is least affordable, and a standing grant for one coordinating session
is the proportionate answer.

**The boundary the guard holds, and the one it cannot.** A message to an individual is never
coordination, so the guard refuses a user id and a direct-message id whatever is declared, refuses
a conversation with no channel name, and refuses a channel that is not explicitly private. It
cannot tell which channel is the incident's: it sees an id, not a name. A declared session can
therefore post in any channel the operator's account can. Confining it to the right channels is
the carrying skill's job and the operator's trust in that skill, and the guard's header says so
rather than implying more.

**The value is a role.** This repository is shared and carries no consuming repository's skill
names. `sc-register-operator` names what the session is doing; the consuming repository's manifest
names the skill that does it and what that skill may do under the grant.

**What the tests found.** The first version tested the channel id with `grep -x`, which matches
per line, so a value carrying a user id on one line and a channel id on the next was allowed. The
negative case written for it failed, and the check moved into `jq` anchored with `\A` and `\z`.
A guard's negative tests are the part that earns their keep.

**What this does not change.** The shell layer. A declared session reaching Slack through an HTTP
client is denied exactly as before, and the two declarations do not cross: the governance grant
opens nothing in Slack and the incident grant opens nothing in Confluence.

**The Jira half holds where the Slack half cannot.** Every Jira write names its target, so the
guard matches the project key, or the issue key's prefix, exactly against the list. An edit of an
existing comment is denied whatever is declared, because a register whose comments are evidence
is append-only, and that line is cheaper for the guard to hold than for every skill to remember.
A list that is not plain keys, with a space, a lower-case letter or a regex character anywhere,
denies everything rather than partly working.

**A hole found on the way.** The Atlassian MCP exposes `executeWrite` and `executeDestructive`,
generic runners that take an operation name. The suffix layer never saw them, so a session could
reach every Atlassian write through them while `createJiraIssue` was denied. Both are now denied
to everyone, declared or not; `executeRead` and `discover` stay open.

**Two defects the tests caught before anything was committed.** A `grep -x` on the channel id
matched per line, so a user id on one line and a channel id on the next was allowed; the check
moved into `jq` anchored with `\A` and `\z`. Then, in the project-list version, a bare `.`
inside `select($k | test(...))` bound to the key rather than the project, so every listed key
was denied; the positive cases failed and the binding was made explicit. A guard's tests are the
part of it that earns their keep.


## TK-125. `sc-open-pr --land` only invokes `sc-land-pr`; it carries no waiting or gate logic of its own

**Date:** 2026-10-13. **Status:** Active.

**What happened.** The operator asked for a `--land` option on `sc-open-pr` that triggers
`sc-land-pr` once the pull request is created. The first draft did more than that. It added a
step that waited for the new pull request's checks with one blocking watch, stopped without
handing over if any check was red, and only then invoked `sc-land-pr`, plus a boundary rule and a
pair of combined verdict lines. The operator rejected it in one message: there is already a skill
for landing, and all that was wanted was to trigger it at the end when the flag is present.

**Decision.** `skills/sc-open-pr/SKILL.md` section 5a is a hand-over and nothing else. With
`--land` in the arguments the skill finishes by invoking `sc-land-pr` with the new pull request's
number, and that skill's verdict ends the run. `sc-land-pr` was not changed (#156).

**Why the larger draft was wrong.** It restated, inside the opening skill, part of the readiness
judgement that `sc-land-pr` section 2 already owns. Two places deciding whether a pull request may
merge is two places to keep in step, and the second one would have been the less complete. The
single-source rule in the conventions applies to gate logic at least as much as to values.

**The consequence that was accepted.** A pull request that has just been opened usually has its
checks still running. `sc-land-pr` section 2 requires required checks to be completed and green,
and on anything else it reports what is not ready and offers to wait (`skills/sc-land-pr/SKILL.md`
lines 41-42 and 56-57). So `--land` on a repository with CI may end with the pull request open and
a verdict that says checks are pending, until `sc-land-pr` itself is taught to wait when the
operator has already asked for the merge. That change belongs in `sc-land-pr`, is queued with its
trigger in `docs/plans/queued-generalisations.md`, and was deliberately not made here.

## TK-126. A pin names a release: `sct vendor` takes the newest release tag's tree, and an unreleased pin says so

**Date:** 2026-10-23. **Status:** Active. Narrows TK-069.

**What happened.** The lockfile carried two identifiers written by different code. `version:` came
from `VERSION` and was then overwritten by `git describe` whenever the toolkit checkout ran ahead of
its tag (TK-069), and `sct update`, `sct update --all` and the sweep's branch names and commit
messages compared against or announced `VERSION`. On 2026-09-03 a `sweep --prepare` run while
`VERSION` read 0.7.1 and no `v0.7.1` tag existed committed `chore(toolkit): update to 0.7.1` into
four repositories whose lockfiles recorded `v0.7.0-5-gcdac84d`: code that was never released, under
a message naming a release that did not exist. The register entry "`toolkit.lock` carries two
identifiers that disagree by construction" asked for one canonical identifier and one writer.

**Decision.** A pin names a release. `sct vendor` reads the newest release tag's own tree with
`git archive`, whatever branch or commit the toolkit checkout is on, and records the bare version
(`0.8.0`), that tag's commit, and `channel: release`. Vendoring the checkout is a deliberate
choice, `--unreleased` (or `SCT_VENDOR_FROM=checkout` for a caller that vendors through another
command), and records the `git describe` string with `channel: unreleased`. `cmd_vendor_lockfile`
is the one writer and takes what was vendored from its caller. `sct update` and `update --all`
judge staleness against the newest release through `sct_pin_state`, never against `VERSION`, and
the sweep and adoption name their branches and commits from the version they vendor. The sweep
refuses the checkout override outright, because it is the one caller that writes into many
repositories at once.

**Why the tree and not a refusal.** The register proposed refusing to vendor unless the checkout
sat exactly at a tag. The installed toolkit is a working checkout of `main` and is almost never at
a tag, so that refusal would have made `sct update` fail nearly every time it was run, and the
remedy (checking out an old tag in the checkout that serves every skill on the machine) is worse
than the problem. Reading the tag's tree removes the dependency on the checkout's state instead.

**What it narrows.** TK-069's describe string remains the right record for unreleased content; it
is now the record only for content vendored unreleased on purpose, and the channel says which kind
a pin is in words rather than leaving a reader to parse the version's shape.

**Consequence accepted.** Default vendoring now changes meaning, which `docs/deprecation.md` counts
as breaking, so this ships as a breaking change. Lockfiles written before the field existed have no
`channel:` and are read from the form of `version:` as before.

## TK-127. A release is due when shipped code is unreleased, and overdue after a week; releases are no longer paused

**Date:** 2026-10-23. **Status:** Active. Supersedes TK-064.

**What happened.** TK-064 paused releases on 2026-08-28 while adoption was still finding
host-compatibility defects, and was never marked as ended. Releases resumed anyway (0.6.x, 0.7.0,
0.7.1), each one cut when somebody noticed, and after `v0.7.1` on 2026-09-03 nothing was cut for
seven weeks while 31 commits landed, eleven of them features and one of those breaking (#152). Consuming
repositories could not move to any of it: every sweep reported them current, because there was no
newer release to be behind. The recorded policy said not to cut releases, and the tooling had no
way to say that one was owed.

**Decision.** A release is **due** as soon as the default branch carries an unreleased change that
a consuming repository would run differently: a `feat`, `fix`, `perf`, `refactor`, `revert` or
`build` commit, or anything breaking. Documentation, tests, CI and plan-routing commits ship
nothing and never make a release due on their own. A due release is **overdue** once its oldest
such change is seven days old, and at once when `VERSION` names a release that has no tag, because
that release was reviewed and merged and only the tag is missing. Releases are cut with
`sct release` and tagged with `sct release --tag`. `sct release --status` reports the state; the
`gates` job runs it on every push to the default branch and on the weekly schedule, and annotates
an overdue release as a warning.

**Why advisory.** `docs/deprecation.md` promotes a gate to blocking only once its count has been
visible at zero; this one starts as a warning so its reading of real history can be checked first.
`--strict` exists for the day it is promoted.

**Why a week.** A release per merge would produce one per day on this repository's pace and a
pull request in every consuming repository with it, which is the churn TK-064 was right to stop.
Waiting for the toolkit to "settle" is what produced seven weeks of nothing. A week bounds how
long a fix can sit merged and unshipped, and a busy week still produces one release, not ten.

## TK-128. The desktop app's session message is allowed by its exact name, to a `local_` session only

**Date:** 2026-10-23. **Status:** Active. Narrows a security control; the operator accepted the residual risk.

**What happened.** On 2026-10-23 a session found two blockers in a pull request and could not
tell the sibling session that was about to land it. In the Claude desktop app, `SendMessage` to
another session goes through the app's own tool `mcp__ccd_session_mgmt__send_message`, and
`hooks/no-outward-send.sh` denied it at the `send_message|reply|forward)` arm, which matches on
the suffix alone and told the session it was sending mail. The guard's header called this a
deliberate over-denial on the premise that `SendMessage` was still available. In the desktop app
that premise was false: the denied tool was the only route between sessions. Recorded in the
debt register the same day ("The outward-send guard's `send_message` collision rests on a
fallback that a desktop session does not have").

**What the tool does, established before deciding.** From its own schema: it delivers a message
into another of the operator's sessions, where it arrives as a user turn labelled with the
sender. Every recipient is the operator's own session; no person receives it. Its server segment,
`ccd_session_mgmt`, is a fixed name the app owns, not one of the rotating server hashes that are
the reason the guard matches suffixes. It does not stay on the machine in every case:
`list_sessions` showed Remote Control on for most of the operator's sessions, and Remote Control
mirrors a session to claude.ai. The app can also run sessions over SSH and in the cloud; whether
messages to those go through this tool was not established.

**Decision.** The guard allows `mcp__ccd_session_mgmt__send_message` when the whole tool name
equals that string and `tool_input.session_id` is a whole `local_<uuid>`, tested in jq with `\A`
and `\z`. Everything else is unchanged and stays denied: `send_message`, `reply` and `forward`
from any other server, a lookalike name that merely contains `ccd_session_mgmt`, the app's
prefix on `reply` or `forward`, and every Slack tool. A short family name, `"parent"`, an empty
or non-string id, and any other id form are denied, because the guard cannot tell where they
lead; the app tells sessions to address peers by their `local_` id anyway. The mail refusal now
names the one exception, and the app tool's own refusal says what to retry with.

**Why not widen the suffix rule.** A suffix allow would open `send_message` on every mail
connector under every hash, which is the act this guard exists to stop. Exact equality on a name
the app owns opens one tool and nothing that can be renamed into it.

**Residual risk, accepted by the operator on 2026-10-23.** A message delivered into a session
with Remote Control on is mirrored to the operator's own claude.ai account, and may reach the
operator's own SSH or cloud sessions if those carry `local_` ids. The guard cannot see a target's
Remote Control state, so it cannot narrow further. The exposure is bounded: the text is already
in the sending session's transcript, as this tool call's input, and that transcript goes to the
same API and, with Remote Control on, the same account. Delivery reaches no new party. The
operator's words: "I accept the residual risk that a delivered message is mirrored to claude.ai
through Remote Control."

**Tested both ways** in `hooks/test-no-outward-send.sh`: the exact tool to a `local_` id is
allowed, declared or not; the same input under the mail connector, an unknown hash, a bare name
and Slack is denied; five lookalike names and the app's prefix on `reply` and `forward` are
denied; and ten malformed session ids are denied, including a `local_` id with a second line on
either side.

## TK-129. A worktree's env file is made from the tracked template, never copied from the checkout

**Date:** 2026-10-23. **Status:** Active. Narrows TK-061.

**What happened.** `sct adopt` copied `.env` and `.env.local` from a repository's checkout into
its adoption worktree, so the repository's own hooks could run there. In the salvador-cloud site
repository those files hold Cloudflare, Resend, database and state-bucket credentials, so every
adoption put them in a second directory. The fleet sweep met the same need on 2026-10-23 (#186) and
answered it the other way: the tracked template, copied to the ignored name, which is what the
site's own setup does for a fresh clone. Two commands answering one question two ways is how the
secret-bearing answer survived.

**Decision.** One rule, in `lib/common.sh` (`sct_env_from_template`), used by both: when `.env`
or `.env.local` is absent from a fresh worktree, the repository ignores that name, and
`<name>.example` is tracked and a regular file, the template is copied to that name. The
checkout's file is never copied or linked, and a name the repository does not ignore is never
made, so the copy cannot be committed. A dangling link at the name counts as present, because
`cp` would write through it. A hook that needs the real values refuses the commit, and both
commands report the refusal rather than reaching for the secrets.

**TK-061 narrowed.** `--in-place` exists because the site's hook container mounted only the
working directory, so a worktree's `.git` file pointed at a path the container could not see.
The site's #258 (2026-10-14) mounts the git common directory at its host path
(`HOST_GIT_COMMON_DIR`), and its own rules say a worktree then needs only its `.env`, by
`cp .env.example .env`. So the site no longer needs `--in-place`, and with this rule its worktree
adoption has everything it needs. The flag stays, documented for a host whose hook still mounts
the working directory alone: removing it would break a command line for a host this repository
cannot see, and an opt-in that nobody passes costs nothing.

## TK-130. Registers keep only open work, and a closed entry moves once, verbatim, to an archive
**Date:** 2026-10-23. **Status:** Active. Amends G29, G30 and G54, and section 4 of the execution doctrine.

**The policy.** A register is a file, or a directory of files, whose entries each carry an id and a
status: this log, the debt register, the work queue and the plans directory. Each is declared once,
under `registers` in `.claude/profile.yaml`, with its id prefix and which statuses are live and
which are terminal. The live file holds live entries only. A person sets a status; an entry whose
status is terminal then moves once, verbatim, to the file at the same relative path in the archive
directory under the docs root. `scripts/registers.py` judges each pair and does the move, and never
changes a status word. The design, its sequence and its review are in
`docs/plans/live-registers-and-archives.md`.

**Why.** The registers had grown by accretion, and closed entries sat among open ones: two
Superseded decisions among the Active ones, eight resolved debt entries kept in place by the debt
register's own header, a built plan beside the unbuilt ones. Everyone who opened a register, and
every agent that loaded one as context, paid for the history to read the open work. Deleting closed
entries would lose the record this log exists to keep, so they move instead.

**What it amends.**

- G54 now reads append-only as a pair: an entry moves between the live file and its archive once,
  and superseded decisions are still marked with their reasoning and never deleted. Section 4 of
  `config/execution-doctrine.md` says the same.
- G29 stays Partial. Register placement now has a gate, advisory until its outstanding count
  reaches zero; G29 is marked Enforced for register placement only at that flip, never before.
- G30 stays Planned. The register part of it, an id and a status per entry, generated indexes and
  a check mode, ships here; front matter and the cross-reference graph stay queued.

**What it retires.** `scripts/check-decision-ids.sh` makes three checks. The duplicate-id check
becomes C3 of the new gate, judged across the pair. The other two judge the hand-kept summary table
at the top of this file, which the migration removes because the generated index replaces it, so
they retire with it. TK-091's description of the script stays as written: it was true when written.

**The migration allowance.** The pull requests that migrate the registers to the grammar may, once,
rewrite a status line to the grammar while keeping its status word, date and pointers; add a closed
date where a terminal status has none; write a status line where an entry has none, from its body;
put an id in front of a heading's title; move a trailing status bullet up to the status line; add
`Id` and `Status` columns to a table; and reword a plan's status into the vocabulary, as a person's
decision recorded in that pull request. Nothing else in an entry changes. After the migration, a
move is the only change an entry undergoes. TK-096's principle stands: a status line is a claim
about the past, and no tool rewrites one.

**Absorbed.** A decision whose rule is now stated by a named convention or gate may be marked
Absorbed, with a pointer to the rule's owner, and moves to the archive like any terminal entry.
Each use is a judgement made one entry at a time; this decision marks none.

**The deprecation's removal version.** Release numbers are derived from the range when a release is
cut, so an announcement cannot name the removal number in advance. Naming it relatively, as the
first minor release after the first minor release that carries the warning, satisfies
`docs/deprecation.md`'s requirement to give the removal version, and the release that carries the
announcement writes the number in. The announcing release does not itself count as the release of
warning when it is a patch, which is why the removal is the minor after the first minor that
carries it.

**A departure, stated in advance.** The flip of the gate to blocking in this repository's own CI
will be taken before the release that announces it, with the outstanding count at zero and visible
in every run since the gate landed, and the owner's merge of that pull request as the acceptance.
That is TK-120's recorded departure applied again, for this gate only; it is not a standing licence
for others.

## TK-131. A job GitHub refused to start is not a verdict: a local run of the same workflow stands in for it
**Date:** 2026-10-23. **Status:** Active.

**What happened.** The account's Actions budget ran out during a day of fleet updates, and GitHub
refused to start any job: "The job was not started because an Actions budget is preventing
further use". Both checks on the 0.9.3 release PR (#192) showed as failed with no step run. The
operator chose to run the CI locally and merge on that result; it was done with a hand-copied
list of the workflow's commands, all 24 passed, and the merge commit recorded it. The operator
then asked for local CI to stand in for GitHub CI while the budget is out.

**Decision.** `sct ci-local` runs a repository's workflow file here, step by step, as a pull
request would, and writes a record for the exact head commit. `sc-land-pr` section 2a accepts a
passing record in place of checks GitHub refused to start, and only those: each failed job must
show the refusal and no steps; the record must name the PR's current head and end `RESULT PASS`;
every other readiness rule still applies; and the squash commit carries the record.

**Why the workflow file and not a list.** The gate set changes often in this repository, and a
copy of its commands drifts silently: the copy would pass while CI would have failed. Reading
`.github/workflows/ci.yml` keeps one source for what CI checks. A step that cannot be reproduced
here (a `uses:` action other than checkout and gitleaks) is recorded `SKIPPED`, so the gap is in
the record, not hidden behind a pass.

**What it does not do.** It never replaces a check that ran and failed, which is a verdict. It is
not a switch: there is no setting to prefer local CI, and once GitHub starts jobs again the first
condition fails and the route closes by itself. The local machine is trusted to the same degree
as the operator's own pre-push hook, which already runs the suite; the record is what makes the
substitution reviewable afterwards.

## TK-132. Local CI stands in only with the operator's override for that pull request, and never weaker than hosted CI
**Date:** 2026-10-23. **Status:** Active.

**What happened.** TK-131 landed `sct ci-local` and let `sc-land-pr` section 2a accept its record
whenever GitHub refused to start a job, with no one deciding. Its own landing record shows the
gap that left: `secrets.SENSITIVE_TOKENS (empty...)`, so the public-readiness step took its
degraded branch and the token scan was off. That step is what keeps this repository safe to
publish, and the scan hosted CI would have run did not run. The same tool ran in the caller's
checkout under the caller's HOME, so the operator's overlay and global git config were in reach
of every gate, and it recorded an action it could not reproduce as `SKIPPED` and still passed.
The strict scan was run over main by hand on the same day and was clean, so nothing slipped
through.

**Decision.** Two rules, amending TK-131.

1. **An override, per pull request.** A local record stands in for refused checks only when the
   operator has said so for that pull request, in their own words, after the refusal. A standing
   instruction, a yes for another pull request, a memory or a note from another session does not
   count. The merge commit body quotes the override with its date, next to the refusal and the
   record. A refused job remains the precondition, so the route still closes by itself.
2. **Never weaker than hosted CI.** `sct ci --local` runs each job in its own fresh clone of the
   commit, under an empty HOME, with a local origin; it gives the public-readiness step the token
   list derived on this machine, so the step runs `--strict`, and it refuses to run without one.
   A step it cannot reproduce, a condition it cannot evaluate and an expression it does not know
   fail; a skip never counts as a pass. Every remaining departure from hosted CI is stated in the
   header of `scripts/ci-local.py` and in the record.

**Why an override and not the refusal alone.** On a forge, the machine that judges a change is
not the author's. Locally it is: the record is produced by the same hands and the same machine
that wrote the change, and a refusal says only that GitHub did not run, not that anyone accepted
a substitute. The override costs the operator one sentence per pull request and puts a named
decision in the permanent record, which is what TK-131 relied on the record to provide.

**What it does not do.** It never replaces a check that ran and failed. It does not make the
local run equivalent to hosted CI: it runs on this machine's tools, not ubuntu-latest, and says
so in every record.
