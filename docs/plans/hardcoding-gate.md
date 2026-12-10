# Make the hardcoding gate run where it claims to, and stop it blessing a guessed path

**Status: step 1 built; steps 2 to 4 not done.** Requested 2026-10-02. Step 1 of the Sequence is
the pull request that carries this file. The release, the rollout to consuming repositories and
the promotion of the default are the owner's, and are recorded here so "not yet" stays a decision
rather than becoming forgetting.

**Amendments incorporated from review round 1** (eight lenses; two blockers and twenty majors,
all accepted):

- Two miscounts corrected: the linter's scope function has seven patterns, and the lines naming
  a real repository are now listed by path.
- Secret findings are staged in the hook like path findings, under one mode key. Blocking them
  from day one was an unannounced promotion (D3).
- The resolver's order, the G18 amendment and the TK-027 amendment are each tied to a named
  decision entry, and G18's status is re-evaluated.
- The added-line base is the merge-base with the remote default branch, so a rebased push does
  not count the default branch's own lines.
- The allowlist is read from the same commit as the content, and the resolver treats every
  accessor failure as "layer absent".
- The declared-but-broken stop gains a named, logged bypass, for a machine that shares the
  registry without the checkout.
- The new hook step is a script the suite can run, so its behaviour is tested rather than
  searched for. The headline success criterion is now at that level.
- Every surface is enumerated: section 9 lists each file with what happens to it, and section 2
  lists every existing exemption.
- Rollback and rollout say that the fleet is affected at merge, not at release.

**Amendments incorporated from review round 2** (seven lenses; no blocker, ten majors, all
accepted):

- A second copy of the old secret-name list was found in `scripts/check-public-ready.sh`
  (see round 3 for what was done about it).
- The third mode is renamed block-all, because "strict" already names an unrelated variable. The
  mode-to-flag mapping and the three environment variables are each defined once.
- This repository's CI turning blocking in this change is recorded as a deliberate departure
  (D2).
- The promotion takes effect when its pull request merges, so it merges only after the
  announcing release is cut (D2, Sequence step 4).
- A registry opt-in reaches the hook only when the installer is re-run (section 5).
- Criterion 3 is a pipeline that must print nothing, and the lines it would have tripped on are
  in section 9. A criterion covers the whole mode matrix.
- The home-directory expression requires an alphanumeric first character. The status-column
  citation is corrected to G7 and the charter's preamble.

**Review outcome.** Round 3 was the cap. It ended with three lenses passing and seven majors
open across four. Five of the seven concerned one addition made in round 2: replacing the
generic gate's name list with a shared, narrower rule. That addition is withdrawn. It weakened a
second security gate, which `docs/deprecation.md` allows only with a named acceptor, and the
request covered the linter's rule only (D5, D8). The other two were wording: a paragraph of D2
contradicted the one before it, and the precedent cited for marking TK-027 was wrong. The
narrowing of the SSH key pattern and the wider template exemption, neither of them asked for,
are withdrawn with it. This final amendment was checked against the tree but not re-reviewed.

## What was asked for

On 2026-10-02 several repositories moved from directly under the projects directory into a
group directory beneath it. The move found paths spelled out across a number of repositories and
in scheduled jobs, and no gate had stopped any of them. The owner's policy is: no hardcoded
paths; everything lives in config files and environment variables; system variables instead of
fixed paths.

The investigation in this repository found six gaps, each verified against the tree at
`b2a863b`:

1. The header of `gitops/lib/check-hardcoding.sh` says it has three callers, including the
   pre-push hook. `gitops/hooks/pre-push` never calls it. Its callers today are
   `.github/workflows/ci.yml`, one consuming repository's CI, the `sc-config-audit` skill and
   its agent when someone invokes them, and `scripts/sc-secret` in its check subcommand.
2. Path findings warn unless a flag is passed, and no caller passes it.
3. The linter's scope function has seven patterns: four directories and three shell extensions.
   A README, anything under `docs/`, a workspace file, an extensionless script outside those
   directories and a tracked `.env` at a repository root are invisible to it.
4. The rule itself blesses a home-relative project path with no trailing segment as a compliant
   fallback (Goal G18, and the linter's deep-path expression). That assumes a flat projects
   directory and points at nothing once a repository sits in a group directory. Line 25 of the
   pre-push hook falls back to such a path, naming one specific repository inside a generic
   public toolkit, and `skills/sc-plain-language/SKILL.md` documents the same fallback.
5. The shell-secret expression does not match credential names built on PSWD or PWD.
6. The secret-filename rule flags any name containing "token" or "secret", which blocks ordinary
   tooling files whose names merely mention those words.

The request: fix these in this repository, following its own process, and include the fleet
rollout in the plan without pushing to any other repository.

## Goals

1. **The gate runs where a hardcoded path is introduced.** Serves G7 (principles ship with their
   enforcement) and G18.
2. **A claim the repository makes about itself is true.** Serves G15 (docs describe, source
   defines), and the charter's own status rule (its preamble, and G7). The linter's header and G18's Enforced status both
   assert something the tree contradicts.
3. **An unresolved location is never guessed.** Serves G41 (no skill improvises). A guessed path
   that happens to exist is the worst outcome: it reads as resolution.
4. **The gate is precise enough to be adopted.** Serves `docs/deprecation.md` ("it was noisy" is
   a reason to fix a gate). TK-112 is the precedent: a host's gitignore name pattern of the same
   shape caught a toolkit file there.
5. **A gate becomes blocking by the declared path, not by surprise.** Serves G47 and TK-025.

**Non-goals.**

- Renaming the instance-specific registry key the hook reads (`salvador_cloud_site`). The key
  stays the primary source, as asked. Replacing it with a role-based key touches every skill
  that resolves through it and every instance registry. See D7.
- Fixing the paths found in other repositories or in scheduled jobs. Those live outside this
  repository. This plan makes the gate that would have caught them.
- Refusing a push over a finding by default in any repository. See D2.
- Flagging Linux home paths. See D6.

## What already exists, and must not be rebuilt

| Thing | Where | Used for |
|-------|-------|----------|
| The linter, its allowlist and its bypass | `gitops/lib/check-hardcoding.sh` | extended, not replaced |
| A range argument on the linter | same file, `--range` | reused |
| Pushed-range computation | `gitops/hooks/pre-push`, the `ranges` array | reused; the step script carries its own default-branch detection, the same three-candidate order the hook uses inline |
| The environment accessor and its declaration file | `scripts/sc-env`, `.claude/env.yaml` | the scanner location is declared there |
| The generic token gate fallback | `gitops/hooks/pre-push`, TK-027 | kept |
| Staged promotion of a gate | `docs/deprecation.md`, TK-025 | followed |
| Per-repository hook settings copied from the tier registry | `gitops/setup-gitops.sh` | carries the new mode key |
| Vendored-copy drift gate | `gitops/hooks/pre-push`, the last step | what moves consuming repositories forward after a release |
| Decision id gate | `scripts/check-decision-ids.sh` | new ids allocated from the default branch (TK-091) |

## What is genuinely missing

1. A call to the linter in the pre-push hook.
2. A way for the linter to judge the content being pushed, and to tell a line the branch adds
   from a line that was already there.
3. A scope that covers every non-binary file in the run.
4. A declared variable for the canonical scanner's location, and a resolver that can be tested
   without running the whole hook.
5. A rule, and a linter expression, that treat a root-only project path as the hardcoding it is.
6. Credential names on PSWD, PWD, PASS and PW in the shell-secret expression.
7. A secret-filename rule that names secret stores rather than words.
8. Tests in both directions for each of the above (G46).

## The design

### Terms

Each term has one meaning throughout.

- **Whole-tree run**: the linter run with no range argument, over every tracked file and every
  untracked file that is not ignored, as CI does.
- **Range run**: the linter run with a range argument. Content, file list and allowlist all come
  from the range's tip commit.
- **Introduced finding**: in a range run, a path finding on a line the range adds or changes.
- **Inherited finding**: any other path finding. In a whole-tree run there is no added-line
  information, so every path finding is inherited.
- **Secret finding**: a secret-file or shell-secret finding. The linter has always classed these
  as blocking.
- **Linter exit status**: 0 clean or warnings only, 1 at least one blocking finding, 2 the
  linter could not run (bad arguments or no repository).
- **Declared location**: a scanner location answered by either layer of section 4.
  **Undeclared**: neither layer answers.
- **Declared**, used of a location, always means "answered by a layer", never "listed in the
  declaration file".
- **Mode**: the value of the git config key `gitops.hardcoding` in the repository being pushed.
  It has three values, defined in section 5: warn, block, block-all.
- Three environment variables, each with one meaning. **GITOPS_ALLOW_HARDCODE**: the linter's
  existing logged bypass; set to 1, blocking findings are reported and do not block.
  **GITOPS_ALLOW_NO_SCANNER**: new, defined in section 4. **GITOPS_STRICT**: existing; set to
  1, a check that could not run is fatal. It is unrelated to the mode.

### 1. The linter judges what is pushed

Range mode currently intersects the changed-file list with the working tree and reads each file
from disk. A push of a branch that is not checked out, or of a checkout with uncommitted edits,
is judged on content that is not the content being pushed. In a range run the linter will:

- take its file list from the range's changed files, skipping any file absent at the tip (a
  deleted file has nothing left to judge);
- read each file's content from the tip commit;
- read `.claude/hardcoding-allow` from the tip commit, so an allowlist line added in the same
  push takes effect in that push.

A new flag, paths-block-new, makes introduced findings block and leaves inherited findings as
warnings. In a whole-tree run it blocks nothing. The existing flag `--paths-block` keeps its
meaning: every path finding blocks. Added lines come from the range's zero-context diff, so a
line that merely moved counts as added. That is deliberate: touching the line is the moment to
fix it or allowlist it.

### 2. Scope and exemptions

Every file in the run that is not binary is in scope for path findings and for the
secret-filename rule. The shell-secret check stays on shell sources.

All six existing exemptions (seven patterns) are kept, and one is added:

| Exemption | Kept because |
|-----------|--------------|
| names ending in `.example` | templates carry placeholder paths and placeholder secret names by design |
| the secrets registry | it holds names, never values (G19) |
| the `sc-secret` accessor, by either of its two patterns | it is the code that handles secrets, and reads like one to a name or assignment rule |
| `.claude/hardcoding-allow` | it holds path-shaped patterns by design |
| `docs/plans/` | plans quote what they propose to remove |
| the linter itself | it holds the expressions |
| added: `.claude/toolkit/` | a vendored toolkit copy. The host cannot fix those files, `sct vendor --check` already verifies them against their manifest (TK-107), and they account for the one warning most consuming repositories report today |

### 3. The path rule

Two expressions change.

- The home-directory expression requires an alphanumeric character straight after the prefix,
  so prose that writes the prefix followed by an ellipsis of dots stops matching.
- The project-path expression matches a home-relative project path at any depth, including the
  root-only form and the placeholder form written with an angle bracket. The placeholder is
  included on purpose: it is how the old fallback is documented, and matching it is what refuses
  the retired sentence if it is written again. The bare projects directory, with no repository
  name after it, is not matched: it names where repositories live, not a repository.

The config home (`$HOME/.claude/...`) stays unflagged.

### 4. The scanner location

A new script, gitops/lib/resolve-scanner-root.sh, replaces the inline function in the hook. It
tries two layers in order and prints the directory and the layer that answered:

1. the path registry key `salvador_cloud_site`, as today;
2. the variable SCT_SCANNER_REPO_DIR, read with `scripts/sc-env` from inside the repository
   being pushed. Whatever the accessor resolves counts: process environment, that repository's
   `.env`, or a declared default.

The accessor exits non-zero when the repository has no declaration file, and when the variable
has no value. The resolver treats every accessor failure as "this layer did not answer". It
never passes the accessor's exit status through.

| Resolver exit | Meaning | What the hook does |
|---------------|---------|--------------------|
| 0 | a declared location, and the scanner is executable there | runs the canonical scanner |
| 1 | undeclared | says so, naming the key and the variable, then takes the existing TK-027 chain: the generic gate, and a refusal on public tier when there is none |
| 2 | a declared location with no executable scanner | refuses the push on both tiers, naming the layer and the path |

Exit 2 is the incident: a registry entry that went stale when a repository moved used to degrade
silently to the generic gate. One case makes a hard stop costly: a second machine that shares
the registry but has no checkout of that repository. For that, the variable
GITOPS_ALLOW_NO_SCANNER set to 1 turns exit 2 into exit 1 with a loud line on every push, in
the same style as the existing GITOPS_ALLOW_MAIN.

The variable SCT_SCANNER_REPO_DIR is declared in `.claude/env.yaml` with no default. The name
ends in DIR so the accessor's own credential heuristic does not misread it.

The registry is consulted before the variable. That is the reverse of the accessor's own order
(environment first) and of TK-010's most-specific-first rule. It is deliberate, because the
request was to keep the registry primary and the instance's own rule makes it the single source
for cross-project paths. TK-121 records it as an exception.

**Which copy runs.** The hook git runs is the one its hooks path names, which is the toolkit
checkout through the config home, never a vendored copy. The hook resolves its own physical
location (with `cd -P`, which the shell on every supported platform has) and looks for the two
new scripts beside it, then in the config home. It does not look
in the vendored copy at all. The new scripts find the linter and the accessor the same way,
relative to their own physical location. The resolver changes into the repository being pushed
before it calls the accessor, because the accessor reads the declaration file of the repository
it is run in. So the hook, the step, the linter and the resolver are always one version. This differs from the existing guards (identity and the generic gate), which
are looked up vendored-first. That difference is deliberate and is recorded in TK-119: a
vendored-first lookup would select an old linter that rejects the new flag in every consuming
repository until it re-vendors. A consuming repository's CI calls its vendored linter directly
and gets the new behaviour only after `sct update`.

### 5. The hook step

A new script, gitops/lib/push-hardcoding.sh, holds the step, so the suite can run it. The hook
calls it after the token scan and before the repository check, as step 3b. No existing step is
renumbered.

- For each pushed range the script finds the base: the merge-base of the range's tip with the
  remote default branch. The linter then runs on base to tip. The hook already filters commits
  the same way, because after a rebase the old-tip to new-tip range sweeps in the default
  branch's own commits. With no default branch to compare against (a default branch under another
  name with no remote HEAD recorded) the range's own base is used. With no base at all (a first
  push to an empty remote) the run is a whole-tree run. Two consequences are accepted and stated: a feature branch is judged on
  everything it adds each time it is pushed, not only on the latest commits; and a stale local
  copy of the remote default branch gives an old base, so the refusal message says to fetch.
- The mode decides what refuses the push:

| Mode | Secret finding | Introduced finding | Inherited finding | Linter flag | Linter exit 1 |
|------|----------------|--------------------|-------------------|-------------|---------------|
| warn | reported | reported | reported | none | reported, the push proceeds |
| block | refuses | refuses | reported | paths-block-new | refuses |
| block-all | refuses | refuses | refuses | `--paths-block` | refuses |

- Unset means the default mode, which D2 owns. Any other value is reported on every push as
  unrecognised and treated as warn, and is fatal under GITOPS_STRICT.
- The script is silent when the linter reports nothing (G26). Otherwise it prints the findings
  and the linter's count line, which gives the number of blocking findings and of warnings.
- A linter that cannot run (missing, or exit status 2) is reported as degraded and is fatal only
  under GITOPS_STRICT, the same contract the drift gate has.
- The linter's own logged bypass, GITOPS_ALLOW_HARDCODE, still applies.

`gitops/setup-gitops.sh` copies the mode from the tier registry into git config, as it already
does for the repository check. The hook reads git config, so a registry edit takes effect only
when the installer is run again for that repository, or with its all-repositories flag. The
installer sets a key only when the registry holds a value, so removing a mode from the registry
does not unset it; that is done with git config directly.

### 6. The rule text

G18 is amended to: no hardcoded paths anywhere in tooling; a location resolves at runtime from
the path registry or a declared environment variable; a location that does not resolve is never
guessed, the tool stops and names what it needed, or degrades and says so where the dependency
is optional. Its status becomes Partial until the promotion D2 describes: the linter blocks in
this repository's CI, and in the shared hook it reports. G17's note names the same linter, so
it carries the same qualification for paths; its single-source half stays Enforced.
`docs/conventions.md` follows. TK-121 records the amendment and quotes
the old wording.

Every restatement of the old fallback goes in the same change. This section owns the count.
Measured at `b2a863b` with `git grep -c -E 'HOME/projects/<' -- skills agents config`: 49 files
(21 skills, 26 agents, 2 templates under `config/`), 50 lines. Each is reduced to resolving
through the registry, with the note that there is no fallback and an unresolved key is a stop.
The audit check that verifies the old rule is inverted: check C6 in
`skills/sc-config-audit/SKILL.md` and the "fallback shape" check in
`agents/sc-config-auditor.md` become "no fallback; an unresolved key is a stop".

### 7. The secret-filename rule

Only the two substring alternatives change. Today the rule matches any name containing "secret"
or "token". It will match a name only when the name says the file is one:

- the name up to its first dot is exactly secret, secrets or token (a leading dot is ignored),
  or begins with client_secret;
- or its last extension is secret, secrets or token.

A file whose name merely contains one of the words (a scanner script, a word list, a design
token stylesheet) no longer matches. The rule's other alternatives are unchanged: the dotenv
file, the key and tfvars extensions, and names beginning id_. So is section 2's template
exemption.

`scripts/check-public-ready.sh` carries its own copy of the old list, substring alternatives
included, and blocks on it. It is the generic gate the hook falls back to. It is deliberately
left as it is: see D5 and D8.

### 8. The credential-name expression

PSWD and PWD join the existing alternatives, and a name ending in PASS or PW after an underscore
is matched as a whole name. The shell's own PWD and OLDPWD are excluded by exact name. The
existing rule that a variable reference, a command substitution, a placeholder or an empty value
is not a literal is unchanged.

### 9. Surfaces

Every file the change touches, and what happens to it.

| Surface | Action |
|---------|--------|
| `gitops/lib/check-hardcoding.sh` | changed: sections 1, 2, 3, 7, 8; header rewritten (callers, the retired rule) |
| gitops/lib/push-hardcoding.sh | created |
| gitops/lib/resolve-scanner-root.sh | created |
| `scripts/check-public-ready.sh` | unchanged, deliberately: its name list keeps the substring alternatives (D5, D8) |
| `gitops/hooks/pre-push` | changed: inline resolver, its guessed path and the comment describing that fallback removed; step 3b added; header lists the step and the mode key |
| `gitops/setup-gitops.sh` | changed: copies the mode; header lists it; line 25 comment covered by the allowlist |
| `.claude/env.yaml` | changed: declares SCT_SCANNER_REPO_DIR |
| .claude/hardcoding-allow | created, three entries, each justified: the retired location exemption written as `projects/personal` (TK-084, TK-114: a rule quoted in prose and guards, never resolved); `docs/decisions/log.md` and `CHANGELOG.md` by file (append-only history that quotes retired paths). An entry suppresses by substring, so a real finding on a line that also quotes the retired exemption would be suppressed too; TK-119 records that as a known property |
| `.github/workflows/ci.yml` | changed: the linter step passes `--paths-block` |
| `tests/run.sh` | changed: new cases; fixture strings assembled at run time as the existing cases do, so the file carries no literal finding |
| `CHARTER.md` | changed: G17 note, G18 text and status |
| `docs/conventions.md` | changed: the two paragraphs on single source and hardcoded paths; the sentence naming the emergency bypass gains the two linter-related variables |
| `docs/decisions/log.md` | changed: four entries, four summary rows, a pointer line on TK-027 |
| `CHANGELOG.md` | changed: Unreleased entry with upgrade action and the Deprecated announcement |
| `SECURITY.md`, `docs/security.md` | changed: the push boundary row names the mode |
| `docs/architecture.md` | changed: component table gains the two scripts; flowchart puts the linter after the token scan |
| `docs/features-and-usage.md` | changed: gate listing, hook settings, the bypass list, and the example paths at lines 145, 152 and 259 rewritten as placeholders. Lines 170 to 172 name the bare projects directory and are unchanged (section 3) |
| `README.md` | changed: clone instructions lose their fixed target directory |
| `scripts/with-container-runtime.sh` | changed: one example path in a comment |
| `bin/sct` | changed: one comment that spells a user name in a path; the `projects/personal` comment is covered by the allowlist |
| `scripts/check-coverage.sh` | changed: the ownership table names the linter for every text surface, and the two new scripts are covered by the shell row |
| `scripts/sc-secret` | unchanged. Its check subcommand calls the linter as a whole-tree run and fails on secret findings only, so it gains the wider scope, the narrower name rule and the wider credential names. Intended |
| `skills/sc-config-audit/SKILL.md`, `agents/sc-config-auditor.md` | changed: the description line in the frontmatter, C1 (severities, the mode, public tier), C2 (the new name list), C6 inverted, section 0's fallback clause |
| `docs/skills/sc-config-audit.md`, `docs/agents/sc-config-auditor.md` | changed: follow their sources |
| the other 20 skills and 25 agents of section 6 | changed: the fallback clause |
| `config/global-claude.md.example`, `config/projects.json.example` | changed: the paths rule and the registry's comment line. The example entry's path is unchanged: a template, exempt from the linter and excluded from criterion 3 |
| `config/gitops-tiers.json.example` | changed: shows the mode field. Its example paths are unchanged, for the same reason |
| six lines naming a real repository: `skills/sc-plain-language/SKILL.md:29`, `skills/sc-promote-tool/SKILL.md:67`, `skills/sc-panel-select/SKILL.md:19`, `skills/sc-review-loop/SKILL.md:19`, `agents/sc-ats-safety.md:22`, `agents/sc-domain-accuracy.md:29` | rewritten as registry references, except the last, an instance-specific example that is removed |
| `skills/sc-open-pr/SKILL.md:170` | rewritten: a manifest example with a home-relative clone directory |
| `skills/sc-promote-tool/SKILL.md:159` | unchanged: a verification search whose pattern spells the bare projects directory followed by a pipe, which neither section 3's expression nor criterion 3 matches |
| `agents/sc-gitops-auditor.md:113`, `config/docs/standard.md:117` | unchanged: prefix-and-ellipsis prose, which section 3 stops matching |
| lines quoting `projects/personal` in skills, agents, `docs/skills/`, `docs/agents/` | unchanged, covered by the allowlist entry |
| `docs/plans/hardcoding-gate.md` | status line updated to say what was built |
| `VERSION` | unchanged: no release is cut here |

## Open decisions

**D1. TAKEN. One pull request.** The pieces are not independently landable: the hook step needs
the new flag, the rule change edits the same expressions the precision fixes edit, and every
piece appends to the same three files (`CHANGELOG.md`, `docs/decisions/log.md`, `tests/run.sh`).
Separate branches from the default branch would conflict on landing and would need a follow-up
push to an open pull request, which this repository has twice regretted. A stack would be
squash-merged out from under itself. The cost is a large diff, most of it the one clause of
section 6 repeated.

**D2. TAKEN. What blocks, per tier.** This section owns the staging. The target is the same on
both tiers, because a hardcoded path breaks portability identically on both and the incident was
mostly in private repositories: mode block by default. Getting there follows the gate-promotion
path in `docs/deprecation.md`.

| | This change | After the promotion |
|---|-------------|---------------------|
| Default mode, either tier | warn | block |
| A repository that opts in | block or block-all, from the tier registry | unchanged |
| This repository's CI, a whole-tree run | every path finding blocks; the count here is zero after this change | unchanged |

When the promotion takes effect: the hook every repository runs is the toolkit checkout, so a
changed default is live the moment its pull request merges, not when a release is tagged. The
promotion's pull request is therefore merged only after the release that carries this change's
announcement has been cut and the counts have been visible since. The release after that
carries it to vendored copies.

The promotion is of secret findings and introduced findings only. For introduced findings the
outstanding count is zero by construction. For secret findings it must be driven to zero across
the fleet before the promotion, and the count is printed on every push that touches an affected
file in the meantime. Inherited findings are never promoted by default: block-all stays opt-in,
for a repository that has reached zero.

One departure is taken deliberately and recorded in TK-120: this repository's own CI moves to
blocking on path findings in this change, with no release of warning first. The policy's reason
is that a gate promoted over a backlog gets bypassed. Here the count is zero at promotion, CI
has printed the count on every run, and this repository is the only one affected: a consuming
repository's CI gets the flag only if it adds it. Merging the pull request is the owner's
acceptance of that departure, and the pull request says so.

The tiers differ in one thing: on public tier an inherited home-directory path is also a
disclosure, so the `sc-config-audit` skill reports it as a major on public tier and a minor on
private tier.

For the hook, blocking by default from this change was considered and rejected.
`docs/deprecation.md` requires a gate moving from advisory to blocking to be announced, to warn
for a release and to show its count in between. Unlike this repository's CI, the hook runs in
every repository, where the counts are not zero. The cost is stated: for one release
cycle a new hardcoded path draws a warning rather than a refusal in any repository that has not
opted in.

**D3. TAKEN. Secret findings are staged with the rest.** No push has ever been refused on them,
so wiring them to refuse is a promotion, not merely a new call site. Measured with the current
linter, a minority of the registered repositories report secret findings; about half of those
findings are the filename false positive this plan removes, and the rest are literal assignments
in shell sources that are either real or belong in that repository's allowlist.

**D4. TAKEN. Undeclared is not the same as declared and broken.** TK-027 is Active and is kept
for the undeclared case. TK-121 amends it in one respect, defined in section 4, and TK-027 gets
a pointer line to the amendment.

**D5. TAKEN. Narrowing the filename rule is a recorded weakening, of one gate.**
`docs/deprecation.md` requires a log entry stating the risk now unmitigated and who accepted it.
The gate: the linter. The risk: a secret kept in a file whose name merely contains "token" or
"secret" is no longer caught by the linter's name rule. What still catches it: the content scan
gitleaks runs in the same hook and in CI (G20), which does not catch a low-entropy secret, and
on a public-tier push with no canonical scanner the generic gate, whose list is unchanged. The
residue is the accepted risk. Accepted by the owner, who asked for this narrowing. The same
change widens the rule's reach from the linter's seven scope patterns to every file in the run,
which is where a root `.env` was being missed.

The generic gate's copy of the list is not narrowed. That would weaken a second security gate,
and the request did not cover it. The two lists therefore differ, on purpose, until D8 is
decided: a file the linter passes by name can still be refused by the generic gate.

**D6. OPEN. Linux home paths.** The linter flags the macOS home prefix only. Recommendation:
leave it, and add the Linux prefix when a second machine or a contributor on Linux exists, with
its own false-positive measurement. It was not asked for and it is not what the incident showed.

**D7. OPEN. A role-based registry key for the scanner.** Recommendation: queue it. Trigger: a
second instance of the toolkit that keeps its scanner in a differently named repository.

**D8. OPEN. One name rule for both gates.** Recommendation: unify them, in one file both gates
read, once the owner accepts the narrower rule on the generic gate. Three things the review
found that the change must then carry: the file's own name must not contain "secret" or
"token", because a host's ignore pattern would refuse to vendor it (TK-112); a gate that cannot
read the rule must block, not skip it; and the generic gate's own path exemptions stay where
they are.

D6, D7 and D8 are recorded here and in TK-122 rather than in
`docs/plans/queued-generalisations.md`, which another open pull request is editing.

## Sequence

**Step 1, one pull request in this repository.** Everything in The design, with tests, four
decision entries, and the changelog entry under Unreleased. The entry carries an upgrade action
(re-run the installer after setting a mode in the registry) and a Deprecated line that announces
the promotion D2 describes, saying that a repository prepares by clearing its count or
allowlisting with a justification. Decision ids are allocated from the default branch, where the next free id is
TK-119:

- TK-119: the gate runs where it said it did. Records the hook step, the range run, the scope,
  the sibling lookup as a deliberate difference from the vendored-first guards, and the
  allowlist's substring property. Cites TK-107 for the vendored exemption.
- TK-120: what blocks, and when. Records D2 and D3. It states the departure for this
  repository's CI in its own text: the count at the commit that adds the flag, and that the
  owner's merge of this pull request is the acceptance.
- TK-121: an unresolved location is never guessed. Records the G18 and G17 amendments with the
  old wording, the resolver, the registry-first exception to TK-010, and the amendment to
  TK-027 with its bypass. The entry's status line carries an Amends marker, as TK-010's does.
  TK-027 keeps Status Active and its reasoning, and its status line gains a pointer, "amended by
  TK-121 for a declared location with no scanner". The nearest precedent for an entry that
  changes part of an earlier one while both stay Active is TK-084.
- TK-122: the linter's filename rule names secret stores. Records D5, the two lists differing
  on purpose, D8, and the credential names. Cites TK-112 as precedent.

**Step 2, release.** The owner cuts the next release from the default branch and re-reads the
changelog entry against the tag range (TK-110). Not done in this session.

**Step 3, rollout.** Not done in this session, and nothing is pushed to another repository.

1. **At merge, before any release.** The hook every repository runs is the toolkit checkout, so
   once that checkout is on the merged default branch every repository whose hooks path points
   at it runs the new step in warn mode and the new resolver. Skills and agents are links into
   the same checkout, so the amended rule text is live at the same moment. Vendored copies are
   not consulted by the hook (section 4), so there is no stuck state in this window.
2. **At release.** The drift gate refuses a consuming repository's push while its vendored pin
   is behind the release, as it does for every release. Each takes the release through
   `sct update`, or `sct sweep --prepare` across the fleet. Its CI then runs the new linter.
   The skill and agent edits reach only repositories vendoring the full profile.
3. Each repository reads its count, fixes or allowlists, and sets its mode in the tier registry,
   then the installer is re-run for it (section 5).
4. A repository that wants the variable route for the scanner declares SCT_SCANNER_REPO_DIR in
   its own declaration file. The toolkit's declaration file is not vendored.
5. The repository that keeps its own committed hooks does not run the shared hook. Wiring the
   linter into its hooks and CI is a change in that repository, now unblocked by the filename
   fix.
6. The instance overlay's global instruction file still states the old fallback and its
   zero-config promise. It is amended there, from `config/global-claude.md.example`.
7. The path cleanup the move started continues per repository, now with a count.

**Step 4, the promotion.** A second pull request makes block the default. It is merged only
after step 2's release is cut, the counts have been visible since, and the fleet's
secret-finding count is zero (D2). G18 returns to Enforced in that change, and the test that
pins "unset means warn" is updated with it.

The ordering inside step 1 that matters: the expression changes, the cleanup of section 9 and
the allowlist land in the same pull request as the CI flag, because CI starts blocking on path
findings there and must be at zero when it does.

## Cross-dependencies

| Depends | On | Why it is hard |
|---------|----|----------------|
| The hook step | the new flag and the range run | an older linter rejects the flag |
| The hook finding its scripts | the sibling lookup of section 4 | a vendored-first lookup selects an old linter in exactly the repositories this is for |
| The resolver | the accessor's exit statuses | passing them through would turn "undeclared" into a refusal everywhere |
| An allowlist line added in a push | the allowlist being read from the tip | otherwise the remedy the Risks section prescribes cannot work |
| Introduced findings after a rebase | the merge-base with the remote default branch | otherwise the default branch's lines count as the branch's |
| CI passing the blocking flag here | section 9's cleanup and allowlist | CI blocks in the same pull request |
| The rule amendment | the files of section 6 | a charter that says "never guessed" beside tools that say "fall back to" is two rules |
| Consuming repositories' CI | a release, then `sct update` | a vendored copy changes through a reviewable lockfile diff (TK-106), and the drift gate keys on the release |
| Step 4 | step 2 being cut first, visible counts since, a zero secret count | `docs/deprecation.md`, gate promotions; the default is live at merge |
| A repository's opt-in | the installer being re-run | the hook reads git config, not the registry |
| New decision ids | the default branch at landing time | TK-091: another branch may take the next id first, and the arriving branch renumbers (it did: TK-117 and TK-118 went to #151 and #150, so these are TK-119 to TK-122) |

## Risks

- **The widened scope floods a consuming repository with warnings.** Measured with a plain
  expression search over the registered repositories: from none to a few dozen path-shaped lines
  each. They are warnings, they are counted, and nothing refuses a push until the repository
  opts in.
- **The declared-but-broken stop refuses every push on a machine whose registry is stale or
  whose checkout is absent.** Intended for the first, which is the incident, and costly for the
  second. The message names the layer, the path and the bypass variable of section 4.
- **PWD-style names produce false positives.** Measured here: no shell source in this repository
  assigns to such a name. Elsewhere a hit is either a literal credential or an allowlist line.
- **Editing the instruction files of section 6 mechanically degrades them.** TK-025 rejected a
  blind substitution across instruction files. This one is a single formulaic clause, replaced
  by a shorter one, and the diff is read file by file before it is committed.
- **The hook's three-arm handling of the resolver cannot be run end to end in the suite** (the
  hook needs signing and a remote). The arms are a `case` on the resolver's exit status. The
  resolver, the bypass and the step script are tested by running them; the arms are asserted
  structurally, which is a stated departure from TK-109, the same one the drift gate's arms
  already carry.
- **One pull request carries roughly a hundred files.** Most are the one clause. The decision entries
  and the changelog say which part of the diff carries behaviour.

## What this plan does not do

- It does not refuse a push over a finding by default in any repository. A repository that opts
  in is refused by its own declaration.
- It does not change `scripts/check-public-ready.sh`.
- It does not change the identity, signing, gitleaks or drift steps, or the pushed-range
  computation they share.
- It does not touch another repository or a scheduled job.
- It does not rename the registry key or add a Linux home expression.
- It does not bump `VERSION` or cut a release.

It does change behaviour, in six ways:

1. Every push runs the linter and reports findings.
2. A declared scanner location that points at nothing refuses the push.
3. A machine with neither the registry key nor the variable no longer resolves the scanner from
   a guessed path. It is told so and takes the TK-027 chain, which on public tier with no
   generic gate is a refusal.
4. This repository's CI refuses a path finding in any non-binary file of a whole-tree run.
5. The check subcommand of `scripts/sc-secret` judges every file, with the narrower name rule
   and the wider credential names.
6. Skills and agents are links into the toolkit checkout, so their amended rule text is live at
   merge: a skill that would have guessed a location now stops.

## Success criteria

**The one that matters most.** In a fixture repository with mode block, the step script refuses
a branch that adds a line carrying a home-relative project path, and names the file and line.
With the mode unset, the same branch is allowed, the finding is printed and so is the count.
Both halves are asserted in `tests/run.sh` by running the script. The unset half pins the
default before the promotion; step 4 updates it.

Positive. Each is a case in `tests/run.sh` unless a command is given.

1. Wiring: `git grep -n push-hardcoding -- gitops/hooks` is not empty, and
   `git grep -n -i -E 'HOME/projects|HOME path' -- gitops/hooks` is empty.
2. `bash gitops/lib/check-hardcoding.sh --root . --paths-block` exits 0 here, and CI runs it
   with that flag.
3. The retired rule is gone. Both of these print nothing:
   `git grep -n -E '(HOME|~)/projects/[A-Za-z0-9_<-]' -- . ':!docs/plans' ':!docs/decisions' ':!CHANGELOG.md' ':!.claude/hardcoding-allow' ':!*.example' | grep -v 'projects/personal'`
   and
   `git grep -n -i -E 'root-only|root only' -- skills agents docs/skills docs/agents config CHARTER.md docs/conventions.md gitops`.
   Criterion 2 is what proves the linter agrees; this one covers the templates and the linter's
   own header, which the linter exempts.
4. The linter matches the retired sentence in its placeholder form, and does not match
   prefix-and-ellipsis prose.
5. Range run: an untouched path line in a changed file is inherited; an added one is introduced;
   content is read from the tip when the working tree differs; an allowlist line added in the
   same range suppresses its finding; a deleted secret-shaped file is not reported.
6. After a rebase onto a default branch that gained a path line, that line is not reported as
   introduced. With no remote default branch and no base, the run is a whole-tree run.
7. The step script uses the linter beside it when a different linter is planted under
   `.claude/toolkit/`, and when it is invoked through a symlinked directory; it reports a
   missing linter as degraded and exits 0, and exits 1 for the same case under GITOPS_STRICT;
   it runs correctly with GIT_DIR inherited from the hook.
7a. The mode matrix: each of the nine cells of section 5's table, run through the step script.
   Also: the script prints nothing when the linter reports nothing; an unrecognised mode value
   is reported, treated as warn, and fatal under GITOPS_STRICT; the installer copies the mode
   field from a fixture registry into git config.
8. Resolver: exit 1 with neither layer; exit 1 in a repository with no declaration file; exit 0
   from the registry; exit 0 from the variable when the registry has no key; exit 2 for a
   declared directory with no scanner; exit 1 with a loud line for that case under the bypass;
   and, run from a copy laid out as a vendored toolkit, it finds the accessor in that copy. Its
   output never contains a path it was not given.
9. Filename rule, both directions, on the linter. Pass: `scan-forbidden-tokens.sh`,
   `forbidden-tokens.json`, a tokens stylesheet, a dotenv template. Block: a dotenv file at the
   root, a key file, a tfvars file, a name beginning id_, a secrets data file, a singular token
   data file, a client_secret file, a file with the extension token.
10. Credential names: a literal assignment to a PSWD, PWD, PASS or PW name is blocked; PWD and
    OLDPWD themselves, a variable reference, and names that merely contain PASS are not.
11. A file under `.claude/toolkit/` with a path finding is not reported.
12. `bash tests/run.sh`, `bash scripts/check-decision-ids.sh`, `bash scripts/sc-env check` and
    `bash scripts/check-docs.sh` pass.

Negative:

- `git diff origin/main -- tests/run.sh | grep -E '^-[^-]'` prints nothing: no line of the suite is
  removed or rewritten, only added.
- The existing cases "still blocks an actual literal secret", "an actual literal secret is
  still blocked" and "denies a tracked secret-shaped file" pass unchanged; each is found by that
  description string in the suite's output.
- `git diff --stat origin/main -- scripts/check-public-ready.sh` prints nothing: the second gate
  is untouched.
- Removing the step script, or the linter beside it, is reported as degraded and never as a
  pass; removing the resolver is treated as undeclared.
- The registry key name appears in exactly one file under `gitops/`:
  `git grep -l salvador_cloud_site -- gitops` lists only the resolver.
- A linter that cannot run is reported as degraded, never as passed.
- `.claude/hardcoding-allow` holds the three entries of section 9 and no others, each with a
  justification.

Rollback. The fleet is affected from the moment the toolkit checkout is on the merged default
branch (Sequence, step 3.1), not from the release. Until step 2, rolling back is one revert of
one squash commit, and the checkout going back with it. In the meantime the escape hatches are
warn mode itself (nothing refuses), and for the resolver the registry fix or the bypass of
section 4. An unset or unrecognised mode left behind after a revert is inert. After step 2 a revert needs a further release before a consuming
repository's CI receives it, so from there rollback is a forward fix. A repository that set its
mode keeps an unused config key, which is harmless.

## Acceptance

Every push runs the linter over what the branch adds and says what it found. This repository's
CI refuses a hardcoded path in any non-binary file of a whole-tree run. The hook resolves the canonical
scanner from the registry or a declared variable, refuses a declared location that points at
nothing, and guesses nothing. The charter, the conventions, the audit check and every tool file
say the same thing about fallbacks, and the linter refuses the old sentence. A file is blocked
by the linter's name rule only when its name says it holds a secret. The
promotion to refusing by default is announced and not yet taken (D2).
