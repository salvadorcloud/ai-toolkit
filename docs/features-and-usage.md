# Features and usage

Everything the toolkit does, and the command for each. Every example runs as written.

## The command line: `sct`

One entry point, so a repository never has to know where an individual script lives.

| Command | What it does |
|---------|--------------|
| `sct doctor` | Checks dependencies and environment. Names every optional dependency that is absent and what the toolkit degraded to. Never silently skips a gate. |
| `sct init` | Adopts the toolkit in a repository: infers what it can, writes `.claude/profile.yaml` and the lockfile, and lists every field it could not determine. |
| `sct validate` | Validates every declaration against its schema. `--instance` additionally checks the instance contract. |
| `sct vendor` | Fetches a pinned version of the gates into the repository's `.claude/`, and writes the lockfile and manifest. The tree is the newest release tag's, read with `git archive` whatever the toolkit checkout is on, and the lockfile records that version with `channel: release`; `--unreleased` vendors the checkout instead and records its `git describe` with `channel: unreleased`. Refuses, writing nothing, when there is no release to pin. Every profile includes the toolkit's Apache-2.0 `LICENSE`, listed in the manifest like any other vendored file, so the licence text travels with the copy. Refuses, writing nothing, when a host ignore rule would keep a vendored file out of every commit, and prints the exact `!path` to add. |
| `sct update` | Moves a repository to the newest release as a reviewable diff, when its pin is behind that release. `--all` reports which repositories in the registry are behind it. |
| `sct adopt <dir>` | Adopts the toolkit in every repository in a folder, one branch each. Skips dirty trees, exempt paths, already-adopted repositories and the toolkit itself, each with a reason. |
| `sct exempt <dir> --note "<why>"` | Records a folder, and every subdirectory under it, as exempt from adoption and hooks. Refuses without a reason, because an exemption is a recorded decision and never a location; `--list` shows the register with each note, `--remove <dir>` withdraws it. |
| `sct audit` | Detects drift between what a repository declares and what it contains. `--all` reports fleet coverage, staleness, and whether each repository actually runs the vendored gates in CI, qualified by how old the cached refs are; `--all --fetch` refreshes them first and takes the newest release from the toolkit's remote, naming any local-only tag as unpushed. A pin taken from a toolkit commit that is not on its default branch reads `unmerged`. |
| `sct registers` | Keeps each register to its open work. A register is a file or directory whose entries carry an id and a status, declared under `registers` in `.claude/profile.yaml`; each has an archive under the docs root for closed entries. `check` judges grammar, placement, id uniqueness across the pair, citations, preservation against the base, the archive banner and the indexes, advisory until `--strict`; `sync` moves every closed entry to its archive, recomputes its links and regenerates the indexes, and never changes a status word; `status` prints one line per register with its live, terminal and outstanding counts. |
| `sct sweep` | The scheduled fleet pass: reports coverage and staleness across the registry. `--prepare` additionally commits one update branch per stale repository, in a worktree beside it so its own checkout never moves, keeping its vendor profile and running its own gate first; it never pushes or merges. |
| `sct identity` | Reports the git and GitHub identity this repository declares, and whether the machine currently matches it. |
| `sct release` | Cuts a release with a number derived from the commits since the newest tag on the remote: prepares the `chore(release)` commit on its own branch and pushes nothing. `--tag`, once that pull request has merged, signs the tag on the release commit, verifies it, and pushes it. |
| `sct ci --local` | Runs this repository's GitHub workflow (`.github/workflows/ci.yml` by default) here, as hosted CI would for a pull request against `main`: each job in its own fresh clone of the head, under an empty HOME. Prints pass, FAIL or skip per step, exits 0 only when every applicable step passed, and writes a record for the exact commit. The route when GitHub refuses to start jobs; see "When GitHub cannot run CI". `sct ci-local` is a deprecated alias. |
| `sct version` | Prints the toolkit version. |

Defaults are zero-config: with no profile, no registry and no `~/.claude`, `sct doctor` and
`sct validate` still run and say what they could not resolve.

## Adopting the toolkit in a repository

```bash
cd /path/to/your/repo
sct init
```

`init` writes two things:

- `.claude/profile.yaml`, the single place this repository describes itself: identity, tier,
  paths, surfaces, boundaries, concurrency model. Skill manifests inherit from it and hold only
  what is genuinely skill-specific.
- `.claude/toolkit.lock`, recording exactly which toolkit version this repository runs.
- `.claude/toolkit.manifest`, a per-file hash of the vendored tree, so `sct vendor --check` can
  tell whether that copy has been altered without consulting any toolkit checkout.

Anything `init` could not infer is written as a commented key with a `TODO:` marker, never as a
plausible-looking default. Running `sct validate` afterwards lists them.

## Keeping repositories current

```bash
sct update              # this repository
sct update --all        # every repository in the registry
```

"Behind" means behind the newest release tag, never behind `VERSION`, which leads the tag while a
release is prepared and not yet tagged (TK-126). A repository pinned past the newest release, on
`channel: unreleased`, is not behind anything and is left alone. `--all` reads the tier registry
and reports which repositories are behind; `sct sweep --prepare` prepares one branch per
repository. Nothing merges without a human (TK-008).

## The gates

Run individually, or through the git hooks that call them.

```bash
scripts/check-public-ready.sh           # instance data, sensitive tokens, identity in logic,
                                        #   and a root LICENSE on a public-tier repository (warning)
scripts/check-public-ready.sh --strict  # additionally fail if token scanning is unavailable, or
                                        #   a public-tier repository tracks no root LICENSE
gitops/lib/check-hardcoding.sh          # home and project paths, secret-shaped files, literal
                                        #   secrets; --paths-block makes every path finding block
gitops/lib/push-hardcoding.sh           # the same linter over what a branch adds, as pre-push
                                        #   runs it: --root <repo> --mode block <base>..<tip>
gitops/lib/resolve-scanner-root.sh      # where the canonical token scanner is: the path registry,
                                        #   then SCT_SCANNER_REPO_DIR, never a guessed path
python3 config/docs/check-docs.py       # documentation structure, parity, links, naming
scripts/check-doc-claims.sh             # paths, subcommands and file names the docs claim exist
scripts/check-doc-sync.sh               # a behaviour change whose docs did not move with it
scripts/check-decision-ids.sh           # one decision id meaning two decisions after a merge;
                                        #   deprecated, judges the live log only: replaced by
                                        #   check-registers.sh, which judges the pair
scripts/check-registers.sh              # registers hold only open work: grammar, placement,
                                        #   ids unique across live file and archive, citations
                                        #   resolve, no id lost since the base, banner, indexes.
                                        #   Advisory, with the outstanding count, until --strict;
                                        #   --range <base>...HEAD sets the base
scripts/check-requires.sh               # a tool's declared dependencies against what exists
hooks/identity-guard.sh --check         # git and GitHub identity against the profile; also
                                        #   refuses a profile tracked in someone else's
                                        #   namespace, and an undeclared identity behind an
                                        #   ssh host alias
hooks/gitops-via-skills.sh              # PreToolUse: routes PR operations through their skill,
                                        #   and refuses an unpinned gh call in a repository
                                        #   whose declared account is not gh's active one
scripts/check-coverage.sh               # any tracked surface no gate claims
scripts/check-boundary.sh               # the toolkit and its instance overlay sharing a file
scripts/check-instructions.sh           # fleet rules restated in tool files (blocking here,
                                        #   advisory in a host that has not opted in)
scripts/check-namespacing.sh            # the sc- prefix: fleet tools carry it, project tools do not
scripts/check-enumeration.sh            # content enumerated by git ls-files, never a filesystem walk
scripts/check-style.sh                  # long dashes, staged by path
scripts/check-parity.sh                 # .example templates and ignore rules, both directions
scripts/check-offline.sh                # asserts no gate reaches the network
scripts/check-proposal.sh               # an efficiency proposal buying itself with quality
sct vendor --check                      # the vendored copy is intact, as vendored: every file
                                        #   matches .claude/toolkit.manifest. Consults no toolkit
                                        #   checkout, so the answer does not depend on which sct
                                        #   is running. Exits 0 match, 1 MISMATCH, 3 CANNOT VERIFY,
                                        #   and pre-push blocks only on 1 (also enforced there: a
                                        #   stale vendored copy shadows the machine-wide gates)
scripts/check-single-source.sh          # a manifest contradicting the profile that owns a fact
scripts/check-supersession.sh           # an old copy a lookup order can still reach,
scripts/check-plan-structure.sh          # a plan states its goals and how to tell it worked
                                        #   left behind by the thing that replaced it
scripts/check-generated-state.sh        # generated files say they are generated
scripts/check-context-budget.sh         # skills and agents against a per-file context budget
sct resolve <key>                       # what a setting resolves to, and which layer answered
```

Every gate is silent when clean (G26) and fails closed with a remediation line (G27).

## Environment configuration

Declared before use, in `.claude/env.yaml`. Secrets never appear there: they go through
`sc-secret`.

```bash
scripts/sc-env list                # declared variables and what each is for
scripts/sc-env check               # every required variable resolves, or exit 1 naming it
scripts/sc-env get   <NAME>        # the value
scripts/sc-env where <NAME>        # which layer answers, without printing the value
```

Resolution: process environment, then `.env` (gitignored), then the declared default.

## Running several sessions in one repository

```bash
sct session start feat/rewrite-export-path   # its own worktree, on a branch named
                                             #   like the pull request it will become.
                                             #   The type must be one this repository
                                             #   declares in .claude/open-pr.yaml;
                                             #   an untyped name defaults to chore/.
sct session list                              # what is live
sct session end "rewrite the export path"     # removes the worktree, keeps the branch
```

Each session gets its own directory and its own branch, so a checkout in one cannot move the
ground under another.

The limit, stated rather than discovered: **worktrees cannot share uncommitted work**. Sessions
co-writing the same documents need exactly that, which is why the shared-working-directory model
exists as a declared exception. A repository whose profile says `concurrency.model: shared` gets
a refusal from these commands rather than a pretence that isolation is free.

## Repositories whose own gates need a container

Some repositories run their gates in containers. With the runtime down, their commit hooks fail
and any tool operating on them fails with it.

```bash
scripts/with-container-runtime.sh sct adopt <path-to-repo>
```

Adoption works in a worktree beside the repository, and a worktree holds only tracked files.
A repository whose hooks run in a container can need an ignored file there, typically a compose
file's `env_file: .env`. Adopt applies the sweep's rule: when `.env` (or `.env.local`) is absent
from the worktree, ignored by the repository, and has a tracked `.env.example` (or
`.env.local.example`), the template is copied to that name in the worktree and the run says so.
The checkout's `.env` is never copied or linked, because it holds secrets, and a name the
repository does not ignore is never made, so the copy cannot be committed. A hook that needs the
real values still refuses the commit, and adopt reports the refusal.

`--in-place` adopts in the repository's own checkout instead. It was added for a host whose
container mounted only the working directory, where a worktree's `.git` file points at a path
the container cannot see and git inside reports "not a git directory". The salvador-cloud site
repository, the host it was added for, now mounts its git common directory into the container,
so its hooks run from a worktree and it no longer needs the flag. Use it only for a host whose
hook still mounts the working directory alone:

```bash
scripts/with-container-runtime.sh sct adopt <path-to-repo> --in-place
```

`--in-place` refuses a dirty tree because it genuinely moves that checkout, and returns it to the
branch it was on whether the adoption succeeds or fails. It is opt-in: silently switching to a
mode that moves someone's checkout, because a commit failed for a reason the tool inferred, is
the sort of helpful guess that loses work.

If the runtime was already up, this changes nothing and leaves it up. If it was down, it starts
it, runs the command, and stops it again, whatever the command's exit status.

Adoption does not start a runtime on its own: that would be a surprising side effect of a command
whose job is to write two files, and a tool that silently boots infrastructure is one people stop
trusting with anything else. So this is composed explicitly when you want it.

## Adopting the toolkit everywhere, in one command

```bash
sct adopt ~/projects --dry-run      # see exactly what would happen, write nothing
sct adopt ~/projects                # adopt every eligible repository, one branch each
sct adopt ~/projects --profile full # additionally vendor the skills and agents
```

It scans the folder's repositories and one level deeper, so grouped folders that hold several
repositories are covered. Two levels, not unlimited: a bulk write should never wander further
than you can predict from the command.

Each adopted repository gets `.claude/profile.yaml`, `.claude/toolkit.lock`, `.claude/toolkit.manifest` and the vendored
profile, committed on `chore/adopt-toolkit-<version>`. Nothing is pushed, nothing is merged, and
the default branch is never touched: adoption is still a change each repository's owner reviews.

It refuses more than it accepts, deliberately. A repository is skipped, with the reason printed,
when its working tree is dirty, when its path is exempt (anything under `personal/`, plus the
registry's exempt list), when it is already adopted, or when it is the toolkit itself. A bulk
operation that silently does something unexpected in twenty repositories is worse than one that
does nothing.

Fields that could not be inferred are listed under `todo` in each profile, and the summary line
says how many need you.

## Cutting a release

```bash
sct release --status # is a release owed? read-only and offline
sct release          # prepare: branch chore/release-<version>, set VERSION, head the notes
sct release --tag    # after that pull request merges: sign, verify and push v<version>
```

A release is due as soon as the default branch carries an unreleased `feat`, `fix`, `perf`,
`refactor`, `revert` or `build` commit, or anything breaking; documentation, tests, CI and
plan-routing commits never make one due on their own. It is overdue once the oldest such change
is seven days old (`--due-days` changes that), and at once when `VERSION` names a release that
has no tag. The `gates` job runs `sct release --status --annotate` on every push to `main` and on
the weekly schedule, and shows an overdue release as a warning; `--strict` makes it a failure
(TK-127).

Nobody chooses the number. It comes from `scripts/check-version-bump.sh --print-next`, the same
code the `gates` job runs, over the commits since the newest tag on the remote: a `!` or a
`BREAKING CHANGE:` footer is breaking, `feat` is a feature, anything else is a patch, and while
the major version is 0 a breaking change takes the minor slot. The preparing half refuses when
the working tree is dirty, when the `Unreleased` section of `CHANGELOG.md` is empty, when a
merged release is still untagged, and when a release tag exists in this checkout but not on the
remote. Open the pull request it prepares with `sc-open-pr`, titled `chore(release): <version>`;
the version gate refuses a `VERSION` change under any other title.

`--tag` puts the tag on the commit that set `VERSION` on the default branch, not on its head, so
commits merged after the release are not shipped under notes that do not describe them. A tag
that does not verify is not pushed.

## When GitHub cannot run CI

```bash
sct ci --local --title "<the PR's title>"            # judge HEAD as a pull request against main
sct ci --local --base main --title "<title>" <ref>   # judge another commit or branch
```

When the account's Actions budget runs out, GitHub refuses to start jobs ("The job was not
started because an Actions budget is preventing further use"), and every pull request is blocked
behind checks that never ran. `sct ci --local` runs the same checks here. It reads the workflow
file at the commit being judged, so it checks exactly what CI would check for that commit.

How it runs:

- **A commit, not a working tree.** It judges `<ref>` (default `HEAD`). Uncommitted changes are
  not judged, and the record says so. It fetches the base with your credentials, then refuses a
  head the base has moved past, because CI judges the pull request merged with its base.
- **A fresh clone per job, under an empty HOME.** Your overlay and global git config cannot make
  a gate pass. The pinned `.venv` goes first on PATH, because an empty HOME has no PyYAML. The
  clones' `origin` is a local bare repository holding the base, the head and the tags, so the
  workflow's own `git fetch origin main` works without credentials. The `secrets` job gets its own
  clone, so the docs-moved step's depth-1 fetch cannot shorten the history gitleaks scans.
- **Each step as GitHub runs it.** `run:` steps run under `bash --noprofile --norc -eo pipefail`,
  with the workflow, job and step `env:` and the `${{ }}` expressions a pull request sees. The
  checkout action is the fresh clone, honouring `fetch-depth`. The gitleaks action is
  `gitleaks detect` over the pull request's commits only; a whole-history scan always reports the
  two placeholders recorded as TD-024.
- **Never weaker than CI.** `SENSITIVE_TOKENS` is the token list derived on this machine
  (`check-public-ready.sh --emit-tokens`), so public readiness runs `--strict`. With no list
  here, it refuses to run.
- **Fails closed.** A step prints `pass`, `FAIL` or `skip`. A skip is a step whose `if:` is
  false for a pull request (Release due, for one) and never counts as a pass. An action other
  than checkout and gitleaks, a condition it cannot evaluate, or an expression it does not know
  is a `FAIL`. Later steps still run after a failure, so one run names every failure.

Every way it departs from hosted CI is stated in the header of `scripts/ci-local.py`.

The record is `<git common dir>/sct-ci-local/<full sha>.txt`, untracked, ending `RESULT PASS` or
`RESULT FAIL`. `sc-land-pr` accepts it in place of the refused checks only for jobs GitHub never
started, and only with the operator's explicit override for that pull request; the merge commit
body carries both the override and the record (section 2a of the skill, TK-131, TK-132). A check
that ran and failed is a verdict and is never replaced.

## Keeping the fleet current

```bash
sct sweep             # report only: coverage, staleness, per repository
sct sweep --prepare   # additionally prepare one update branch per stale repository
```

`--prepare` never pushes and never merges, and never moves a repository's own checkout. Each
update branch, `chore/toolkit-<version>`, is prepared in a worktree beside the repository,
`<repo>--toolkit-<version>`, cut from its default branch after a fetch, so a session working in
the checkout is undisturbed and a dirty checkout is not a reason to skip. The pin and the profile
are read from the default branch's lockfile, and the profile is kept. It runs each repository's
own gate in the worktree before committing, so the branch carries a verdict. Anything
other than `--prepare` is refused rather than ignored, so a mistyped flag cannot report success
having prepared nothing.

A worktree holds only tracked files, so a repository whose hooks run in a container can find the
ignored file that container reads missing there, typically a compose file's `env_file: .env`.
When `.env` (or `.env.local`) is absent from the worktree, ignored by the repository, and has a
tracked `.env.example` (or `.env.local.example`), the sweep copies the template to that name in
the worktree, as the repository's own setup does for a fresh clone, by the same rule `sct adopt`
uses. The checkout's `.env` is never copied or linked, because it holds secrets, and a name the repository does not ignore is
never made, so the copy cannot be committed. A hook that needs the real values still refuses the
commit; the sweep then leaves the worktree as it is, with the hook's output, to commit by hand.
A registry repository that is not adopted is passed over in silence, including one with no
commits and so no default branch.

To run it weekly, add one entry to your scheduler:

```bash
17 6 * * 1 ~/.local/bin/sct sweep >> ~/.claude/fleet-sweep.log 2>&1
```

The entry names the command, not a checkout: `sct` resolves its own location through the symlink
on PATH, so moving or renaming the toolkit directory does not silently stop the sweep. The full
path is spelled out only because cron runs with a minimal `PATH`. Add `--prepare` if you want the
schedule to prepare branches as well as report; the entry above only reports.

Registering the schedule is deliberately a manual step: a recurring job that touches every
repository should be something you switched on.

`scripts/fleet-sweep.sh` remains the implementation and still runs directly, which is what an
environment without the symlink on PATH uses.

## Measuring a run

```bash
sct record append --task "what it was for" --outcome complete \
  --units 6 --tool-calls 180 --review-rounds 1,1,2,1,1,3 --rework 2 --pivots 1 \
  --degraded "gitleaks: not installed"
sct record summary
```

`summary` does not just count. It says what the numbers mean: units at the review cap are a
contract problem rather than a writing problem, more reopenings than runs means work is being
declared done too early, and zero pivots alongside rework usually means an approach was persisted
with when it should have changed.

A run below the profile's `efficiency.observer_threshold_tool_calls` is **refused**, not filtered:
measuring a two-file edit costs more than it saves, and a file full of trivial runs hides the real
ones.

Records hold the shape of a run only, never its content, so they are safe to read on any surface.

## Secrets

One entry point. Nothing reads or writes a secret store directly.

```bash
scripts/sc-secret get   <scope>/<name>     # print the value
scripts/sc-secret set   <scope>/<name>     # value from stdin, preferred
scripts/sc-secret where <scope>/<name>     # which layer answers, without printing the value
scripts/sc-secret list                     # the registry's names
scripts/sc-secret check                    # placement check
```

Resolution order, most specific first: process environment variable, project secret file,
global secret file at mode 0600, operating-system keychain.

## Git hooks

```bash
gitops/setup-gitops.sh <path-to-repo> private
gitops/setup-gitops.sh --all
```

Sets `core.hooksPath`, records the tier in the repository's git config, and verifies signing.
The hooks then enforce, per tier: conventional commits, pull-request only, signed commits,
secret scanning, the hardcoding linter, and the identity guard.

The hardcoding linter runs on every push and reports. What it refuses is the repository's mode,
the git config key `gitops.hardcoding`: `warn` (the default until the promotion TK-120 announces)
refuses nothing; `block` refuses a secret-shaped file, a literal secret in a shell source and a
path a branch adds; `block-all` also refuses paths that were already there. Set it per repository
as `hardcoding` in the tier registry and run `setup-gitops.sh` again: the hook reads git config,
so the registry edit alone changes nothing.

Emergency bypasses exist and are loud: `GITOPS_ALLOW_MAIN=1`, `GITOPS_ALLOW_HARDCODE=1`, and
`GITOPS_ALLOW_NO_SCANNER=1` for a machine whose registry names a token scanner it has no checkout
of. Each echoes a warning. A gate with no relief valve gets disabled entirely the first time it blocks
something urgent.

## Skills and agents

Installed to `~/.claude` by `install.sh`, so every session on the machine has them. One page per
skill in [skills/README.md](skills/README.md) and per agent in [agents/README.md](agents/README.md).

## Where behaviour is configured

| Setting | Where | Default |
|---------|-------|---------|
| Repository identity, tier, paths, surfaces | `.claude/profile.yaml` | inferred by `sct init` |
| Per-skill specifics | `.claude/<skill>.yaml` | inherits the profile |
| Local overrides | `.claude/profile.local.yaml` (gitignored) | absent |
| Machine-wide instance data | the private instance overlay | templates in `config/*.example` |
| Toolkit version for a repository | `.claude/toolkit.lock` | written by `sct init` |
| Integrity of a repository's vendored copy | `.claude/toolkit.manifest` | written by `sct vendor` |
