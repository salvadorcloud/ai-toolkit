#!/usr/bin/env bash
# Run every guard test (Goal G46).
#
# Each guard is tested in BOTH directions: it must deny what it must deny, and allow what it
# must allow. A guard tested only for denial gets written over-broad, an over-broad guard gets
# switched off, and a switched-off guard is the same as no guard.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
pass=0; fail=0

ok()   { pass=$((pass+1)); printf '  ok    %s\n' "$1"; }
bad()  { fail=$((fail+1)); printf '  FAIL  %s\n' "$1"; }
check(){ # description, expected-exit, command...
  local desc="$1" want="$2"; shift 2
  local got=0; "$@" >/dev/null 2>&1 || got=$?
  [ "$got" = "$want" ] && ok "$desc" || bad "$desc (expected exit $want, got $got)"
}

# An assertion ABOUT THIS REPOSITORY runs in it explicitly. The suite's own cwd is a scratch
# directory (see above), so a gate that reads the current repository must be told which one.
in_repo(){ ( cd "$ROOT" && "$@" ); }

# LEAVE THE CALLER'S GIT ENVIRONMENT BEHIND, ALWAYS.
# git EXPORTS GIT_DIR (and friends) to every hook it runs. `gitops.repocheck` runs this suite
# from pre-push, so without this the suite inherits GIT_DIR pointing at the repository being
# pushed -- and GIT_DIR BEATS `git -C`. A fixture's `git -C "$dir" config user.email a@b.c`
# then writes into the REAL repository, not the fixture: that is how a push came to leave this
# repository's identity set to a fixture's values and core.bare set to true (TK-055 again).
# The scratch-cwd rule below cannot prevent this, because this is an environment variable and
# not a working directory. Unset first, so every fixture below addresses only what it names.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES
unset GIT_COMMON_DIR GIT_NAMESPACE GIT_PREFIX GIT_CONFIG GIT_CONFIG_COUNT GIT_QUARANTINE_PATH
# GIT_CONFIG_PARAMETERS is how `git -c <key>=<value> <cmd>` reaches everything it runs, hooks
# included, so a caller's ad-hoc override reached these fixtures and the suite measured the
# invocation rather than the code. Observed: `git -c push.gpgSign=true push` failed three
# unrelated cases through the pre-push hook, and injecting `tag.gpgSign=true` the same way failed
# a fourth. Same class as the signing default in TK-115 and the GIT_* and forge-token leaks above.
unset GIT_CONFIG_PARAMETERS GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM GIT_CONFIG_NOSYSTEM
unset GIT_CEILING_DIRECTORIES GIT_EXEC_PATH GIT_INTERNAL_SUPER_PREFIX

# LEAVE THE CALLER'S FORGE CREDENTIALS BEHIND, FOR THE SAME REASON.
# The `gh` stubs below decide what to answer by looking at GH_TOKEN: a set token means the call
# was pinned to a named account, an unset one means it was not. A token exported by whoever ran
# the suite is inherited by every stub, so the UNPINNED path answers as though it were pinned and
# the assertion that a call must not borrow another account's token passes vacuously. Observed
# for real: a push whose pre-push hook ran the suite from a shell holding an exported GH_TOKEN
# failed two tests that pass everywhere else. CI sets no token today, which is exactly why this
# had to be found by hand rather than by the gate.
unset GH_TOKEN GITHUB_TOKEN GH_ENTERPRISE_TOKEN GH_HOST

# AND THE GATES' OWN SWITCHES. GITOPS_STRICT turns "could not run" into a failure, the two ALLOW
# variables turn a refusal into a pass, and SCT_SCANNER_REPO_DIR answers a lookup the fixtures
# expect to find unanswered. A caller exporting any of them would have the suite measure its
# environment, the same class as the git and forge variables above.
unset GITOPS_STRICT GITOPS_ALLOW_HARDCODE GITOPS_ALLOW_NO_SCANNER SCT_SCANNER_REPO_DIR

# VENDOR THE CODE UNDER TEST, NOT THE LAST RELEASE. `sct vendor` takes the newest release tag's
# tree by default (TK-126), which is right for a consuming repository and wrong for this suite:
# the cases that adopt, vendor and --check exist to test the code in this checkout. Set once
# here, and unset by the cases that test the release default itself, so every other case is
# explicit about which tree it is judging.
export SCT_VENDOR_FROM=checkout

# USE THE PROJECT'S OWN PYTHON WHEN IT HAS ONE.
# The schema checks read YAML, so they need pyyaml. A machine whose every python3 lacks it fails
# nineteen cases with "pyyaml is not installed", which reads as nineteen defects in the code and
# is one gap in the environment. `scripts/setup-venv.sh` builds `.venv` from `requirements.txt`;
# when it exists, it goes first on PATH, so every python3 this suite and its children run is the
# pinned one. When it does not, the suite runs on whatever python3 the caller has, as before: CI
# images carry pyyaml, and the gate must not need the network to build anything (Goal G45).
if [ -x "$ROOT/.venv/bin/python3" ]; then
  PATH="$ROOT/.venv/bin:$PATH"; export PATH
fi
if ! python3 -c 'import yaml' 2>/dev/null; then
  printf 'note: python3 here has no pyyaml, so the YAML schema cases will fail. Run: bash scripts/setup-venv.sh\n\n' >&2
fi

# RUN FROM A SCRATCH DIRECTORY, NEVER FROM THE REPOSITORY.
# Fixtures address themselves with `git -C "$dir"`. If such a path ever resolves to empty or to
# a directory that does not exist, git falls back to the CURRENT directory, and the current
# directory was the repository under test. That is how this repository's own git identity came
# to hold a fixture's values (TK-055). Moving cwd out means a mis-scoped command lands on a
# scratch directory nobody cares about. The identity assertion at the end proves it stayed out.
SCT_TEST_CWD="$(mktemp -d)"
cd "$SCT_TEST_CWD"
trap 'cd /; rm -rf "$SCT_TEST_CWD"' EXIT

# Captured before any test runs, so a fixture writing into the repository is detected here
# rather than inherited by whatever runs next.
before_email="$(git -C "$ROOT" config --get user.email 2>/dev/null || true)"
before_name="$(git -C "$ROOT" config --get user.name 2>/dev/null || true)"
before_key="$(git -C "$ROOT" config --get user.signingkey 2>/dev/null || true)"

printf 'toolkit tests\n\n'

printf 'syntax\n'
for f in "$ROOT"/bin/sct "$ROOT"/install.sh "$ROOT"/lib/*.sh "$ROOT"/scripts/*.sh "$ROOT"/hooks/*.sh "$ROOT"/gitops/hooks/* "$ROOT"/gitops/lib/*.sh; do
  [ -f "$f" ] || continue
  case "$f" in *.py) continue ;; esac
  if bash -n "$f" 2>/dev/null; then ok "parses: ${f#"$ROOT"/}"; else bad "parses: ${f#"$ROOT"/}"; fi
done
for f in "$ROOT"/scripts/*.py "$ROOT"/config/docs/*.py; do
  [ -f "$f" ] || continue
  if python3 -c "import ast,sys; ast.parse(open('$f').read())" 2>/dev/null; then ok "parses: ${f#"$ROOT"/}"; else bad "parses: ${f#"$ROOT"/}"; fi
done

printf '\noutward-send guard\n'
if [ -x "$ROOT/hooks/test-no-outward-send.sh" ]; then
  if bash "$ROOT/hooks/test-no-outward-send.sh" >/dev/null 2>&1; then ok "its own suite (denies sends, allows drafts and reads)"
  else bad "its own suite"; fi
else
  bad "no test suite present for the outward-send guard"
fi

printf '\ngitops-via-skills guard\n'
gvs() { printf '{"tool_name":"Bash","tool_input":{"command":%s}}' "$(printf '%s' "$1" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))')" | bash "$ROOT/hooks/gitops-via-skills.sh" 2>/dev/null; }
for c in "gh pr create --title x" "gh pr merge 3 --squash" "gh pr edit 3" "gh repo create foo"; do
  grep -q '"deny"' <<<"$(gvs "$c")" && ok "denies: $c" || bad "should deny: $c"
done
for c in "SCT_VIA=sc-open-pr gh pr create --title x" "SCT_VIA=sc-land-pr gh pr merge 3" "gh pr list" "gh pr view 3" "gh pr checks 3" "git commit -m x" "git push origin b" "echo 'gh pr create is denied'"; do
  [ -z "$(gvs "$c")" ] && ok "allows: $c" || bad "should allow: $c"
done
# A prefix is part of the command position. Without this, the gate was skippable with
# no declaration at all: after an assignment or `sudo` the anchor found no separator.
for c in "FOO=bar gh pr create --title x" "sudo gh pr create --title x" "A=1 B=2 gh pr merge 3 --squash"; do
  grep -q '"deny"' <<<"$(gvs "$c")" && ok "denies (prefixed): $c" || bad "should deny (prefixed): $c"
done

# The declaration must look like a declaration. It was a substring match anywhere in
# the command, with no validation of the value, so all of these passed.
for c in "SCT_VIA= gh pr create --title x" \
         "SCT_VIA=lol gh pr create --title x" \
         "SCT_VIA=sc-not-a-skill gh pr create --title x" \
         "gh pr merge 3 --squash # SCT_VIA=sc-land-pr" \
         "echo SCT_VIA=sc-land-pr && gh pr merge 3 --squash"; do
  grep -q '"deny"' <<<"$(gvs "$c")" && ok "denies (bogus declaration): $c" || bad "should deny (bogus declaration): $c"
done

# A real declaration still passes, including behind a cd, which is the ordinary shape.
for c in "cd /tmp && SCT_VIA=sc-land-pr gh pr merge 3 --squash" \
         "SCT_VIA=sc-split-to-prs gh pr create --title x"; do
  [ -z "$(gvs "$c")" ] && ok "allows (declared): $c" || bad "should allow (declared): $c"
done

# A long command is judged whole. Under pipefail `printf | grep -q` read as no match once grep
# exited at its first match and printf's next write died of SIGPIPE, so a refused first line
# followed by a long heredoc was allowed.
gvs_tail='filler line of harmless heredoc text'$'\n'
while [ ${#gvs_tail} -lt 600000 ]; do gvs_tail="$gvs_tail$gvs_tail"; done
gvs_long() { gvs "$1"$'\n'"cat <<'EOF'"$'\n'"$gvs_tail"'EOF'; }
for c in "gh pr create --title x" "gh pr merge 3 --squash" "gh repo create foo"; do
  grep -q '"deny"' <<<"$(gvs_long "$c")" && ok "denies, followed by a ${#gvs_tail}-byte heredoc: $c" \
    || bad "should deny however long the command: $c"
done
[ -z "$(gvs_long "echo hi")" ] && ok "allows a harmless command followed by a ${#gvs_tail}-byte heredoc" \
  || bad "should allow a long harmless command"

# Every declaration is written down, so a shortcut nobody ran the skill for is findable.
_dl="$(mktemp -d)"
SCT_LOG_DIR="$_dl" gvs "SCT_VIA=sc-open-pr gh pr create --title x" >/dev/null 2>&1
if grep -q "sc-open-pr" "$_dl/gitops-declarations.log" 2>/dev/null; then
  ok "logs a declared invocation"
else
  bad "should log a declared invocation"
fi
# Logging must never change the decision, even when it cannot write.
if [ -z "$(SCT_LOG_DIR=/proc/nonexistent-xyz gvs 'SCT_VIA=sc-open-pr gh pr create --title x')" ]; then
  ok "an unwritable log still allows the declared call"
else
  bad "an unwritable log must not change the decision"
fi
rm -rf "$_dl"

# Fail closed on unreadable input.
out_fc="$(printf '' | bash "$ROOT/hooks/gitops-via-skills.sh" 2>/dev/null)" && grep -q '"deny"' <<<"$out_fc" && ok "fails closed on empty input" || bad "should fail closed on empty input"

printf '\nversion bump derived from the range\n'
# A hand-edited VERSION is a judgement nobody can check, which is how v0.6.12 was cut
# before #113 landed. These build throwaway repositories so the cases are pinned rather
# than dependent on whatever this checkout currently contains.
vb() { # <last tag version> <commit subject> <VERSION contents> -> prints exit code
  local d; d="$(mktemp -d)"
  git -C "$d" init -q 2>/dev/null
  git -C "$d" config user.email t@e.x; git -C "$d" config user.name t
  # LEAVE THE CALLER'S SIGNING DEFAULTS BEHIND, AS THIS SUITE ALREADY DOES FOR IDENTITY AND
  # CREDENTIALS. `commit.gpgsign false` was here from the start; `tag.gpgSign` was not, and the
  # day it was set globally (2026-09-02, closing the unsigned-tag debt) `git tag` below began
  # trying to sign, failing into the suppressed output, and creating no tag at all. The fixture
  # then measured a repository with no tags, one case flipped, and because this suite IS the
  # repo check, every push on the machine was refused. A fixture must not inherit a setting the
  # thing under test is meant to be independent of.
  git -C "$d" config commit.gpgsign false
  git -C "$d" config tag.gpgSign false
  mkdir -p "$d/scripts"; cp "$ROOT/scripts/check-version-bump.sh" "$d/scripts/"
  printf '%s\n' "$1" > "$d/VERSION"
  git -C "$d" add -A >/dev/null; git -C "$d" commit -qm "chore: base" >/dev/null 2>&1
  git -C "$d" tag "v$1" >/dev/null 2>&1
  printf 'x\n' > "$d/f"; git -C "$d" add -A >/dev/null
  git -C "$d" commit -qm "$2" >/dev/null 2>&1
  printf '%s\n' "$3" > "$d/VERSION"; git -C "$d" add -A >/dev/null
  git -C "$d" commit -qm "chore(release): $3" >/dev/null 2>&1
  ( cd "$d" && bash scripts/check-version-bump.sh --quiet >/dev/null 2>&1; echo $? )
  rm -rf "$d"
}
[ "$(vb 0.6.12 'feat(x)!: breaks' 0.7.0)" = 0 ] && ok "0.x breaking wants the minor slot" || bad "0.x breaking should want 0.7.0"
[ "$(vb 0.6.12 'feat(x)!: breaks' 0.6.13)" = 1 ] && ok "0.x breaking refuses a patch bump" || bad "0.x breaking should refuse 0.6.13"
[ "$(vb 0.6.12 'feat(x): adds' 0.6.13)" = 0 ] && ok "0.x feature takes the patch slot" || bad "0.x feature should take 0.6.13"
[ "$(vb 0.6.12 'fix(x): fixes' 0.6.13)" = 0 ] && ok "0.x fix takes the patch slot" || bad "0.x fix should take 0.6.13"
[ "$(vb 1.2.3 'feat(x): adds' 1.3.0)" = 0 ] && ok "1.x feature takes the minor slot" || bad "1.x feature should take 1.3.0"
[ "$(vb 1.2.3 'feat(x)!: breaks' 2.0.0)" = 0 ] && ok "1.x breaking takes the major slot" || bad "1.x breaking should take 2.0.0"
[ "$(vb 0.6.12 'fix(x): fixes' 0.6.12)" = 0 ] && ok "silent when no release is in progress" || bad "should be silent when VERSION is at the tag"

# A `BREAKING CHANGE:` footer must be seen however long the range is. The check used to pipe
# `git log --format=%B` into `grep -q`; under pipefail grep's early exit killed git log with
# SIGPIPE and the pipeline read as no match. On v0.7.1..8b88d01 it missed #152's footer 20 times
# in 20, and only the `!` in that subject caught the breaking change.
vbf="$(mktemp -d)"
git -C "$vbf" init -q 2>/dev/null
git -C "$vbf" config user.email t@e.x; git -C "$vbf" config user.name t
git -C "$vbf" config commit.gpgsign false; git -C "$vbf" config tag.gpgSign false
mkdir -p "$vbf/scripts"; cp "$ROOT/scripts/check-version-bump.sh" "$vbf/scripts/"
printf '0.6.12\n' > "$vbf/VERSION"; git -C "$vbf" add -A >/dev/null; git -C "$vbf" commit -qm "chore: base" >/dev/null 2>&1
git -C "$vbf" tag v0.6.12 >/dev/null 2>&1
printf 'a\n' > "$vbf/a"; git -C "$vbf" add -A >/dev/null
git -C "$vbf" commit -qm "fix(a): an old change with a long body" -m "$(seq 1 20000 | sed 's/^/body line /')" >/dev/null 2>&1
printf 'b\n' > "$vbf/b"; git -C "$vbf" add -A >/dev/null
git -C "$vbf" commit -qm "fix(b): breaks quietly" -m "BREAKING CHANGE: b is gone" >/dev/null 2>&1
printf '0.7.0\n' > "$vbf/VERSION"; git -C "$vbf" add -A >/dev/null; git -C "$vbf" commit -qm "chore(release): 0.7.0" >/dev/null 2>&1
( cd "$vbf" && bash scripts/check-version-bump.sh --quiet ) >/dev/null 2>&1 \
  && ok "a breaking footer is seen in a long range" || bad "a BREAKING CHANGE footer in a long range was missed"
rm -rf "$vbf"

# Only a release commit moves VERSION. #136 and #137 moved it inside feature pull requests, and
# #140 had to put it right. vr <subject of the commit that moves VERSION> [<landing subject>].
vr() {
  local d; d="$(mktemp -d)"
  git -C "$d" init -q 2>/dev/null
  git -C "$d" config user.email t@e.x; git -C "$d" config user.name t
  git -C "$d" config commit.gpgsign false; git -C "$d" config tag.gpgSign false
  mkdir -p "$d/scripts"; cp "$ROOT/scripts/check-version-bump.sh" "$d/scripts/"
  printf '0.6.12\n' > "$d/VERSION"
  git -C "$d" add -A >/dev/null; git -C "$d" commit -qm "chore: base" >/dev/null 2>&1
  git -C "$d" tag v0.6.12 >/dev/null 2>&1
  printf '0.6.13\n' > "$d/VERSION"; git -C "$d" add -A >/dev/null
  git -C "$d" commit -qm "$1" >/dev/null 2>&1
  if [ $# -ge 2 ]; then
    ( cd "$d" && bash scripts/check-version-bump.sh --quiet --range v0.6.12..HEAD --subject "$2" >/dev/null 2>&1; echo $? )
  else
    ( cd "$d" && bash scripts/check-version-bump.sh --quiet --range v0.6.12..HEAD >/dev/null 2>&1; echo $? )
  fi
  rm -rf "$d"
}
[ "$(vr 'chore(release): 0.6.13')" = 0 ] && ok "a release commit may move VERSION" || bad "a chore(release) commit should be allowed to move VERSION"
[ "$(vr 'feat(x): adds a thing')" = 1 ] && ok "a feature commit may not move VERSION" || bad "a feat commit that moves VERSION should be refused"
[ "$(vr 'chore(release): 0.6.13' 'feat(x): adds a thing')" = 1 ] && ok "a release commit cannot land under a feature title" || bad "a VERSION move landing as a feat title should be refused"
[ "$(vr 'chore(release): 0.6.13' 'chore(release): 0.6.13')" = 0 ] && ok "a release lands under a release title" || bad "a release landing as chore(release) should pass"

# The fixtures prove the derivation; this applies it to the repository that ships it. A gate that
# is tested but never applied looks exactly like one that is passing: #137 set 0.7.3 against a
# range that gave 0.7.2, every gate passed, and it was found by hand three pull requests later.
if vb_out="$(cd "$ROOT" && bash scripts/check-version-bump.sh 2>&1)"; then
  ok "this repository's VERSION agrees with its own range"
else
  bad "this repository's VERSION disagrees with its own range: $(printf '%s' "$vb_out" | tr '\n' ' ')"
fi

printf '\nsct release: a derived number, a commit of its own, a tag on that commit\n'
# Every release before this one was four hand steps, and each was skipped at least once: VERSION
# moved inside feature pull requests (#136, #137), 0.7.2 was written and never tagged, and a
# sweep vendored an untagged checkout because VERSION led the tag. A bare repository stands in
# for the remote, so the remote-reading half is exercised too.
rl="$(mktemp -d)"
git init -q --bare "$rl/origin.git"
git clone -q "$rl/origin.git" "$rl/w" 2>/dev/null
rg() { git -C "$rl/w" "$@"; }
rg config user.email t@e.x; rg config user.name t
rg config commit.gpgsign false; rg config tag.gpgSign false
mkdir -p "$rl/w/scripts"; cp "$ROOT/scripts/check-version-bump.sh" "$rl/w/scripts/"
printf '0.6.12\n' > "$rl/w/VERSION"
printf '# Changelog\n\n## Unreleased\n\n### 0.6.12 - 2026-01-01\n\nold notes\n' > "$rl/w/CHANGELOG.md"
rg add -A >/dev/null; rg commit -qm "chore(release): 0.6.12" >/dev/null 2>&1; rg tag v0.6.12 >/dev/null 2>&1
rg push -q origin HEAD:main refs/tags/v0.6.12 2>/dev/null
rel() { ( cd "$rl/w" && bash "$ROOT/bin/sct" release "$@" ) ; }
rl_land() { rg add -A >/dev/null; rg commit -qm "$1" >/dev/null 2>&1; rg push -q origin HEAD:main 2>/dev/null; }

out="$(rel 2>&1)"; rc=$?
# Here-strings, not `printf | grep -q`: under pipefail an early-exiting grep can break the pipe
# under printf and fail a passing case at random.
[ "$rc" = 0 ] && grep -q 'nothing to release' <<<"$out" && ok "nothing since the tag is nothing to release" || bad "with no commits since the tag, release should say so and exit 0 (rc=$rc)"

printf 'x\n' > "$rl/w/f"; rl_land "feat(x): adds a thing"
rel >/dev/null 2>&1; rc=$?
[ "$rc" = 1 ] && ! rg show-ref --verify --quiet refs/heads/chore/release-0.6.13 \
  && ok "refuses a release with empty Unreleased notes, and leaves no branch" || bad "empty Unreleased notes should refuse with no branch (rc=$rc)"

# Notes as long as a real release's, so a reader that pipes them into grep -q would break the pipe.
{ printf '# Changelog\n\n## Unreleased\n\n**Added.** a thing.\n\n'; seq 1 5000 | sed 's/^/more of the notes, line /'
  printf '\n### 0.6.12 - 2026-01-01\n\nold notes\n'; } > "$rl/w/CHANGELOG.md"
rl_land "docs: note the thing"
rel >/dev/null 2>&1; rc=$?
if [ "$rc" = 0 ] && [ "$(rg rev-parse --abbrev-ref HEAD)" = chore/release-0.6.13 ]; then ok "prepares chore/release-<derived version>"; else bad "release should prepare chore/release-0.6.13 (rc=$rc)"; fi
[ "$(tr -d '[:space:]' < "$rl/w/VERSION")" = 0.6.13 ] && ok "writes the derived number to VERSION" || bad "VERSION should read 0.6.13"
[ "$(rg log -1 --format=%s)" = "chore(release): 0.6.13" ] && ok "commits as chore(release): <version>" || bad "release commit subject is wrong: $(rg log -1 --format=%s)"
awk '/^## Unreleased/{u=NR} /^### 0\.6\.13 - /{h=NR} /a thing/{n=NR} END{exit !(u && h>u && n>h)}' "$rl/w/CHANGELOG.md" \
  && ok "heads the Unreleased notes with the new version" || bad "the Unreleased notes should sit under ### 0.6.13"
[ "$(rg diff --name-only origin/main HEAD | sort | tr '\n' ' ')" = "CHANGELOG.md VERSION " ] && ok "the release commit carries VERSION and CHANGELOG.md only" || bad "the release commit touched other files"

# The pull request merges; then main moves on before anyone tags.
release_commit="$(rg rev-parse HEAD)"
rg push -q origin HEAD:main 2>/dev/null
printf 'y\n' > "$rl/w/g"; rl_land "fix(y): lands after the release"
rel >/dev/null 2>&1; rc=$?
[ "$rc" = 1 ] && ok "refuses to prepare again while the merged release is untagged" || bad "an untagged merged release should send you to --tag (rc=$rc)"

if command -v ssh-keygen >/dev/null 2>&1; then
  ssh-keygen -q -t ed25519 -N '' -C t@e.x -f "$rl/key" >/dev/null 2>&1
  printf 't@e.x namespaces="git" %s\n' "$(cat "$rl/key.pub")" > "$rl/allowed"
  rg config gpg.format ssh; rg config user.signingkey "$rl/key"; rg config gpg.ssh.allowedSignersFile "$rl/allowed"
  rel --tag >/dev/null 2>&1; rc=$?
  [ "$rc" = 0 ] && git -C "$rl/origin.git" rev-parse --verify --quiet refs/tags/v0.6.13 >/dev/null \
    && ok "--tag pushes v<version>" || bad "--tag should push v0.6.13 (rc=$rc)"
  [ "$(rg rev-parse 'v0.6.13^{commit}' 2>/dev/null)" = "$release_commit" ] \
    && ok "the tag sits on the release commit, not on the moved head" || bad "the tag should point at the chore(release) commit"
  rg tag -v v0.6.13 >/dev/null 2>&1 && ok "the tag is signed and verifies" || bad "the release tag should verify"
  grep -q 'a thing' <<<"$(rg cat-file -p v0.6.13)" && ok "the tag message carries the release notes" || bad "the tag message should carry the notes"
  out="$(rel --tag 2>&1)"; rc=$?
  [ "$rc" = 0 ] && grep -q 'already released' <<<"$out" && ok "--tag twice is a no-op" || bad "a second --tag should report already released (rc=$rc)"
else
  printf '  skip  sct release --tag: no ssh-keygen to sign a fixture tag with\n'
fi

rg tag v0.6.99 >/dev/null 2>&1
rel >/dev/null 2>&1; rc=$?
[ "$rc" = 1 ] && ok "refuses while a local release tag is missing from the remote" || bad "a local-only release tag should refuse (rc=$rc)"
rm -rf "$rl"

printf '\nsct release --status: when a release is due (TK-127)\n'
# Seven weeks passed after v0.7.1 with eleven features merged and nothing released, and nothing
# said so: every sweep reported the fleet current because there was no newer release to be
# behind. This reads the range offline, as CI does, and says when a release is owed.
rs="$(mktemp -d)"
rsg() { git -C "$rs" "$@"; }
rsg init -q; rsg config user.email t@e.x; rsg config user.name t
rsg config commit.gpgsign false; rsg config tag.gpgSign false
mkdir -p "$rs/scripts"; cp "$ROOT/scripts/check-version-bump.sh" "$rs/scripts/"
printf '0.6.12\n' > "$rs/VERSION"; printf '# Changelog\n\n## Unreleased\n' > "$rs/CHANGELOG.md"
rsg add -A >/dev/null; rsg commit -qm "chore(release): 0.6.12" >/dev/null 2>&1; rsg tag v0.6.12 >/dev/null 2>&1
rs_commit() { # <subject> <age in days>
  printf '%s\n' "$1" >> "$rs/log"; rsg add -A >/dev/null
  GIT_COMMITTER_DATE="$(( $(date +%s) - $2 * 86400 )) +0000" GIT_AUTHOR_DATE="$(( $(date +%s) - $2 * 86400 )) +0000" \
    rsg commit -qm "$1" >/dev/null 2>&1
}
rstat() { ( cd "$rs" && bash "$ROOT/bin/sct" release --status "$@" 2>&1 ) ; }

rs_commit "docs(plans): route a finding" 30
out="$(rstat)"; rc=$?
[ "$rc" = 0 ] && grep -q 'no release due' <<<"$out" && ok "documentation alone never makes a release due" \
  || bad "a docs-only range should not be due (rc=$rc): $out"

rs_commit "fix(x): a fix" 1
out="$(rstat)"; rc=$?
[ "$rc" = 0 ] && grep -q 'release due: 0.6.13' <<<"$out" && ok "a merged fix makes the next release due" \
  || bad "a fix should make 0.6.13 due (rc=$rc): $out"

rsg reset -q --hard HEAD~1
rs_commit "feat(y): a feature from last fortnight" 14
out="$(rstat --annotate)"; rc=$?
[ "$rc" = 0 ] && grep -q 'release OVERDUE' <<<"$out" && grep -q '^::warning title=Release overdue::' <<<"$out" \
  && ok "a change older than a week is overdue, annotated, and advisory" \
  || bad "a 14-day-old feature should be overdue and annotated, exit 0 (rc=$rc): $out"
rstat --strict >/dev/null; rc=$?
[ "$rc" = 1 ] && ok "--strict turns overdue into a failure" || bad "--strict should exit 1 when overdue (rc=$rc)"
grep -q 'release due:' <<<"$(rstat --due-days 30)" && ok "--due-days moves the limit" || bad "--due-days 30 should read due, not overdue"

printf '0.7.0\n' > "$rs/VERSION"; rsg add -A >/dev/null; rsg commit -qm "chore(release): 0.7.0" >/dev/null 2>&1
out="$(rstat)"
grep -q 'release OVERDUE' <<<"$out" && grep -q 'sct release --tag' <<<"$out" \
  && ok "a merged release with no tag is overdue at once, and says how to tag it" \
  || bad "an untagged merged release should be overdue and point at --tag: $out"
rm -rf "$rs"

printf '\nsct ci --local: the workflow at the head, run as hosted CI would (TK-131, TK-132)\n'
# On 2026-10-23 GitHub refused to start any job ("an Actions budget is preventing further use").
# The runner reads the workflow at the head, runs each job in its own fresh clone under an empty
# HOME with a local origin, and prints pass, FAIL or skip per step. Both directions are fixtures
# here: a planted failure fails the run, and a skip never counts as a pass.
cl="$(mktemp -d)"
git init -q --bare "$cl/origin.git"
git clone -q "$cl/origin.git" "$cl/r" 2>/dev/null
clg() { git -C "$cl/r" "$@"; }
clg config user.email t@e.x; clg config user.name t; clg config commit.gpgsign false
mkdir -p "$cl/r/.github/workflows"
cat > "$cl/r/.github/workflows/ci.yml" <<'YML'
name: gates
on: [pull_request]
env:
  TOP: top
jobs:
  good:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout
        uses: actions/checkout@0000000000000000000000000000000000000000
        with:
          fetch-depth: 0
      - name: As a pull request sees it
        env:
          BASE: ${{ github.base_ref }}
          TOKEN: ${{ secrets.SOME_TOKEN }}
        run: |
          test "$BASE" = main
          test -z "$TOKEN"
          test "$TOP" = top
          test "${{ github.event_name }}" = pull_request
          test "$(git rev-parse HEAD)" = "${{ github.sha }}"
          test "$(git rev-parse --is-shallow-repository)" = false
          case "$(git remote get-url origin)" in file://*) ;; *) exit 1 ;; esac
          git rev-parse --verify -q origin/main >/dev/null
          test -z "$(ls -A "$HOME")"
          touch marker
      - name: Push only
        if: github.event_name != 'pull_request'
        run: exit 1
  fresh:
    steps:
      - uses: actions/checkout@0000000000000000000000000000000000000000
      - name: Own clone
        run: test ! -e marker && test "$(git rev-parse --is-shallow-repository)" = true
  onlyskip:
    steps:
      - name: Release due
        if: github.event_name != 'pull_request'
        run: "true"
  bad:
    steps:
      - name: Fails
        run: exit 3
      - name: Still reported
        run: "true"
  pipe:
    steps:
      - name: Pipefail
        run: false | cat
  foreign:
    steps:
      - name: Something else
        uses: some/action@0000000000000000000000000000000000000000
  untracked:
    steps:
      - uses: actions/checkout@0000000000000000000000000000000000000000
      - name: Needs a helper
        run: bash helper.sh
  unsure:
    steps:
      - name: Unknown condition
        if: github.actor == 'x'
        run: "true"
  unknownexpr:
    steps:
      - name: Unknown expression
        run: echo "${{ github.event.pull_request.number }}"
  tokens:
    steps:
      - name: Public readiness
        env:
          SENSITIVE_TOKENS: ${{ secrets.SENSITIVE_TOKENS }}
        run: test -n "$SENSITIVE_TOKENS"
  leaks:
    steps:
      - uses: actions/checkout@0000000000000000000000000000000000000000
        with:
          fetch-depth: 0
      - name: gitleaks
        uses: gitleaks/gitleaks-action@0000000000000000000000000000000000000000
  py:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/setup-python@0000000000000000000000000000000000000000
        with:
          python-version: '3.12'
      - name: Pip from the stand-in
        run: |
          case "$(command -v pip)" in *sct-ci-local-*) ;; *) exit 4 ;; esac
          pip --version >/dev/null
  after:
    runs-on: ubuntu-latest
    steps:
      - name: No venv carried over
        run: case "$PATH" in *sct-ci-local-*) exit 5 ;; esac
YML
# A credential-shaped value in the base's history: whole-history gitleaks would report it, a scan
# of the pull request's commits must not. Assembled here so this file never holds one.
printf 'x\n' > "$cl/r/f"; printf 'id = %s%s\n' AKIA QJ7XK2M5N4P3R6S7 > "$cl/r/old.txt"
clg add -A >/dev/null; clg commit -qm base >/dev/null 2>&1
clg rm -q old.txt; clg commit -qm "chore: drop it" >/dev/null 2>&1
clg branch -M main; clg push -q -u origin main 2>/dev/null
clg switch -q -c work; printf 'y\n' >> "$cl/r/f"; clg add -A >/dev/null; clg commit -qm "fix(x): change" >/dev/null 2>&1
cl_sha="$(clg rev-parse HEAD)"
cl_rec="$cl/r/.git/sct-ci-local/$cl_sha.txt"
clrun() { ( cd "$cl/r" && bash "$ROOT/bin/sct" ci --local "$@" ) >"$cl/out" 2>&1; }

clrun --job good; rc=$?
[ "$rc" = 0 ] && grep -q '^RESULT PASS$' "$cl_rec" 2>/dev/null && grep -q '^pass  good / As a pull request sees it$' "$cl_rec" \
  && ok "a passing job passes in a fresh full clone, empty HOME, local origin, expressions as a pull request sees them" \
  || bad "the good job should pass and record RESULT PASS (rc=$rc): $(tail -5 "$cl/out")"
grep -q '^pass  good / Checkout  (fresh clone at' "$cl_rec" 2>/dev/null && ok "the checkout step is the fresh clone, and says so" \
  || bad "the checkout step should be reported as the fresh clone"
grep -q "^head      $cl_sha\$" "$cl_rec" 2>/dev/null && ok "the record names the exact head it judged" || bad "the record should name the head sha"
grep -q "^skip  good / Push only  (if: github.event_name != 'pull_request')" "$cl_rec" 2>/dev/null \
  && grep -q '^2 passed, 0 failed, 1 skipped (a skip is not a pass)$' "$cl_rec" \
  && ok "a step whose condition is false for a pull request is a skip, and is not counted as a pass" \
  || bad "a push-only step should be reported skip and left out of the passed count"
clrun --job onlyskip; rc=$?
[ "$rc" = 1 ] && grep -q '^RESULT FAIL$' "$cl_rec" 2>/dev/null \
  && ok "a run whose only step was skipped (Release due on a pull request) does not pass" \
  || bad "a run of skips alone must not pass (rc=$rc)"
clrun --job good --job fresh; rc=$?
[ "$rc" = 0 ] && ok "each job gets its own fresh clone, at GitHub's default depth of 1" \
  || bad "the second job should not see the first job's clone (rc=$rc): $(tail -5 "$cl/out")"

clrun --job bad; rc=$?
[ "$rc" = 1 ] && grep -q '^RESULT FAIL$' "$cl_rec" 2>/dev/null && grep -q '^FAIL  bad / Fails  (exit 3)$' "$cl_rec" \
  && grep -q '^pass  bad / Still reported$' "$cl_rec" \
  && ok "a planted failing step is reported FAIL and fails the run; later steps are still reported" \
  || bad "a failing step should exit 1 and record RESULT FAIL (rc=$rc)"
clrun --job pipe; rc=$?
[ "$rc" = 1 ] && ok "a step runs with pipefail, as GitHub's bash does" || bad "false | cat should fail under pipefail (rc=$rc)"
clrun --job foreign; rc=$?
[ "$rc" = 1 ] && grep -q '^FAIL  foreign / Something else  (uses: some/action cannot be reproduced here' "$cl_rec" 2>/dev/null \
  && ok "an action that cannot be reproduced here fails, never passes" || bad "an unknown uses: should FAIL (rc=$rc)"
# A file the commit needs but never added: present in the checkout, absent from the commit. Run in
# the checkout, the step would pass; hosted CI clones the commit, and so does this.
printf 'exit 0\n' > "$cl/r/helper.sh"
clrun --job untracked; rc=$?
[ "$rc" = 1 ] && grep -q '^FAIL  untracked / Needs a helper  (exit 127)$' "$cl_rec" 2>/dev/null \
  && ok "an untracked file the commit needs fails, as on hosted CI, because the commit is cloned" \
  || bad "a step depending on an untracked file should fail (rc=$rc)"
rm -f "$cl/r/helper.sh"
clrun --job unsure; rc=$?
[ "$rc" = 1 ] && ok "a condition that cannot be evaluated fails rather than guessing" || bad "an unevaluable if: should FAIL (rc=$rc)"
clrun --job unknownexpr; rc=$?
[ "$rc" = 1 ] && grep -q 'expression not known here: github.event.pull_request.number' "$cl_rec" 2>/dev/null \
  && ok "an expression it cannot resolve fails the step rather than becoming empty" || bad "an unknown expression should FAIL (rc=$rc)"

printf 'sometoken\n' > "$cl/tokens.txt"
( cd "$cl/r" && SCT_TOKENS_FILE="$cl/tokens.txt" bash "$ROOT/bin/sct" ci --local --job tokens ) >"$cl/out" 2>&1; rc=$?
[ "$rc" = 0 ] && ! grep -q sometoken "$cl_rec" "$cl/out" \
  && ok "SENSITIVE_TOKENS is the token list derived here, and never printed" || bad "the token list should reach the step unprinted (rc=$rc)"
mkdir -p "$cl/nohome"
( cd "$cl/r" && env -u SCT_TOKENS_FILE -u CLAUDE_CONFIG_HOME HOME="$cl/nohome" bash "$ROOT/bin/sct" ci --local --job tokens ) >"$cl/out" 2>&1; rc=$?
[ "$rc" = 2 ] && grep -q 'weaker than hosted CI' "$cl/out" \
  && ok "with no token list here it refuses, rather than run public readiness weaker than CI" \
  || bad "no token list should refuse with 2 (rc=$rc)"

if command -v gitleaks >/dev/null 2>&1; then
  clrun --job leaks; rc=$?
  [ "$rc" = 0 ] && grep -q '^pass  leaks / gitleaks  (gitleaks detect over the pull request' "$cl_rec" 2>/dev/null \
    && ok "gitleaks scans the pull request's commits only, not the history behind the base" \
    || bad "a value in the base's history should not fail the PR scan (rc=$rc): $(tail -5 "$cl/out")"
  printf 'id = %s%s\n' AKIA QJ7XK2M5N4P3R6S7 > "$cl/r/new.txt"; clg add -A >/dev/null; clg commit -qm "fix(y): add" >/dev/null 2>&1
  clrun --job leaks; rc=$?
  [ "$rc" = 1 ] && ok "gitleaks fails on a credential-shaped value in the pull request's own commits" \
    || bad "a leak in the PR's commits should fail (rc=$rc)"
  clg reset -q --hard "$cl_sha"
else
  printf '  skip  gitleaks not installed: the two gitleaks fixtures did not run\n'
fi

clrun --job py --job after; rc=$?
[ "$rc" = 0 ] && grep -q '^pass  py / Pip from the stand-in$' "$cl_rec" 2>/dev/null \
  && ok "setup-python is stood in by a fresh venv, so a later pip step finds pip" \
  || bad "a pip step after setup-python should pass on the venv (rc=$rc): $(tail -5 "$cl/out")"
grep -q "^local py / actions/setup-python.*workflow asks for 3.12)" "$cl_rec" 2>/dev/null \
  && ok "the stand-in is recorded local with the version asked for, never pass" \
  || bad "setup-python should be recorded local naming the requested version"
grep -q '^pass  after / No venv carried over$' "$cl_rec" 2>/dev/null \
  && ok "the venv is that job's alone, as on a runner" || bad "the next job should not inherit the venv"

printf 'z\n' >> "$cl/r/f"
clrun --job good; rc=$?
[ "$rc" = 0 ] && grep -q '^note      the checkout has uncommitted changes; they are not judged, the commit is$' "$cl_rec" 2>/dev/null \
  && ok "uncommitted changes are not judged, and the record says so" || bad "a dirty checkout should judge the commit and note it (rc=$rc)"
clg checkout -q -- f
clg switch -q main
clrun --job good work; rc=$?
[ "$rc" = 0 ] && grep -q "^head      $cl_sha\$" "$cl_rec" 2>/dev/null \
  && ok "a ref argument judges that commit, wherever the checkout is" || bad "sct ci --local <ref> should judge the ref (rc=$rc)"
clg switch -q work
( cd "$cl/r" && bash "$ROOT/bin/sct" ci-local --job good ) >"$cl/out" 2>&1; rc=$?
[ "$rc" = 0 ] && grep -q 'deprecated: use `sct ci --local`' "$cl/out" \
  && ok "sct ci-local still works, and warns that it is deprecated" || bad "the ci-local alias should run and warn (rc=$rc)"
( cd "$cl/r" && bash "$ROOT/bin/sct" ci --job good ) >"$cl/out" 2>&1; rc=$?
[ "$rc" = 2 ] && ok "sct ci without --local refuses, so it never reads as hosted CI" || bad "sct ci without --local should refuse (rc=$rc)"

clg switch -q main; printf 'm\n' > "$cl/r/m"; clg add -A >/dev/null; clg commit -qm "fix(m): on main" >/dev/null 2>&1
clg push -q origin main 2>/dev/null; clg switch -q work
clrun --job good; rc=$?
[ "$rc" = 2 ] && ok "refuses a head the base has moved past: CI would judge the merge" \
  || bad "a head behind its base should refuse with 2 (rc=$rc)"
rm -rf "$cl"

printf '\nidentity guard\n'
# Denies: a profile whose declared email is not what git is configured with.
tmp="$(mktemp -d)"; git -C "$tmp" init -q; git -C "$tmp" config user.email "real@example.com"
mkdir -p "$tmp/.claude"
printf 'version: 1\nidentity:\n  email: declared@example.com\n' > "$tmp/.claude/profile.yaml"
( cd "$tmp" && bash "$ROOT/hooks/identity-guard.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "denies a mismatched git email" || bad "denies a mismatched git email (got $rc)"
# Allows: the same repository once the declaration matches.
printf 'version: 1\nidentity:\n  email: real@example.com\n' > "$tmp/.claude/profile.yaml"
( cd "$tmp" && bash "$ROOT/hooks/identity-guard.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "0" ] && ok "allows a matching git email" || bad "allows a matching git email (got $rc)"
# Signing keys compare by suffix: a long key id is the tail of the fingerprint and names the
# same key. The profile and git config may legitimately hold different forms (TK-046).
git -C "$tmp" config user.signingkey "F1D83E916DD81EDFBCAA5BBFBC0460621D0B23EA"
printf 'version: 1\nidentity:\n  email: real@example.com\n  signing_key: BC0460621D0B23EA\n' > "$tmp/.claude/profile.yaml"
( cd "$tmp" && bash "$ROOT/hooks/identity-guard.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "0" ] && ok "accepts a key id against a full fingerprint" || bad "suffix key comparison broken (got $rc)"
printf 'version: 1\nidentity:\n  email: real@example.com\n  signing_key: DEADBEEFDEADBEEF\n' > "$tmp/.claude/profile.yaml"
( cd "$tmp" && bash "$ROOT/hooks/identity-guard.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "still denies an unrelated signing key" || bad "should deny an unrelated key (got $rc)"
printf 'version: 1\nidentity:\n  email: real@example.com\n' > "$tmp/.claude/profile.yaml"
# Degrades rather than blocking when nothing is declared.
rm -f "$tmp/.claude/profile.yaml"
( cd "$tmp" && bash "$ROOT/hooks/identity-guard.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "0" ] && ok "passes with a warning when nothing is declared" || bad "undeclared should warn, not block (got $rc)"
# Denies: an ssh remote whose effective identity is not the declared account. Simulated with
# a host that cannot answer, to prove the check degrades rather than blocking on a bad network.
printf 'version: 1\nidentity:\n  email: real@example.com\n  account: someone-else\n' > "$tmp/.claude/profile.yaml"
git -C "$tmp" remote add origin "git@ssh.invalid.example:someone-else/x.git" 2>/dev/null || true
( cd "$tmp" && bash "$ROOT/hooks/identity-guard.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "0" ] || [ "$rc" = "1" ] && ok "handles an unreachable ssh host without hanging" || bad "ssh check misbehaved (got $rc)"
rm -rf "$tmp"

printf '\npublic-readiness gate\n'
check "passes on this repository" 0 in_repo bash "$ROOT/scripts/check-public-ready.sh" --quiet
# A consuming repository has no instance inventory. That is normal, and blocking on it failed
# the gate in every adopting repository (TK-057).
tmp="$(mktemp -d)"; git -C "$tmp" init -q; printf 'x\n' > "$tmp/f"; git -C "$tmp" add -A >/dev/null 2>&1
( cd "$tmp" && bash "$ROOT/scripts/check-public-ready.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "0" ] && ok "passes in a repository with no instance inventory" || bad "blocked a consuming repo (got $rc)"
( cd "$tmp" && bash "$ROOT/scripts/check-public-ready.sh" --strict >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "--strict still refuses when a check was skipped" || bad "--strict should refuse a skipped check (got $rc)"
# Vendored toolkit content is not re-judged by the host's coverage gate.
mkdir -p "$tmp/.claude/toolkit/weird"; printf 'x\n' > "$tmp/.claude/toolkit/weird/thing.zzz"
rm -f "$tmp/f"; printf '# t\n' > "$tmp/f.md"   # the fixture's own files must be claimed surfaces
git -C "$tmp" add -A >/dev/null 2>&1
( cd "$tmp" && bash "$ROOT/scripts/check-coverage.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "0" ] && ok "does not re-judge vendored toolkit content" || bad "host gate judged vendored content (got $rc)"
# Coverage is staged: advisory in a host that has declared nothing, blocking once it declares.
printf 'x\n' > "$tmp/mystery.zzz"; git -C "$tmp" add -A >/dev/null 2>&1
( cd "$tmp" && bash "$ROOT/scripts/check-coverage.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "0" ] && ok "coverage is advisory in a host that declared no owners" || bad "coverage blocked an undeclared host (got $rc)"
mkdir -p "$tmp/.claude"; printf '*.md|reviewed\n' > "$tmp/.claude/coverage-owners.txt"
git -C "$tmp" add -A >/dev/null 2>&1
( cd "$tmp" && bash "$ROOT/scripts/check-coverage.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "coverage blocks once the host declares its owners" || bad "coverage should block a declared host (got $rc)"
# And the toolkit's own secret accessor is not flagged when vendored into a host.
mkdir -p "$tmp/.claude/toolkit/scripts"; printf '#!/bin/sh\n' > "$tmp/.claude/toolkit/scripts/sc-secret"
git -C "$tmp" add -A >/dev/null 2>&1
( cd "$tmp" && bash "$ROOT/scripts/check-public-ready.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "0" ] && ok "vendored sc-secret is not flagged as a tracked secret" || bad "flagged the vendored secret accessor (got $rc)"
rm -rf "$tmp"
# Denies: a tracked secret-shaped file.
tmp="$(mktemp -d)"; git -C "$tmp" init -q
cp "$ROOT/instance-manifest.yaml" "$tmp/" 2>/dev/null || true
printf 'x\n' > "$tmp/deploy.key"; git -C "$tmp" add -A >/dev/null 2>&1
( cd "$tmp" && bash "$ROOT/scripts/check-public-ready.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "denies a tracked secret-shaped file" || bad "denies a tracked secret-shaped file (got $rc)"
rm -rf "$tmp"

# A public-tier repository with no root LICENSE passed this gate, in a consuming repository. The
# tier is read from the committed profile first (CI has no git config), git config second.
tmp="$(mktemp -d)"; git -C "$tmp" init -q
cp "$ROOT/instance-manifest.yaml" "$tmp/" 2>/dev/null || true
awk '/^[[:space:]]*-[[:space:]]*path:/ { sub(/^[[:space:]]*-[[:space:]]*path:[[:space:]]*/,""); print }' "$tmp/instance-manifest.yaml" > "$tmp/.gitignore"
# The token list derived from the disclosure registry. The gate first parsed a list of `- id:`
# items, while the registry the NDA check reads is a map keyed by entity: on that shape the
# derived list was the ids of consent artefacts and no entity's name at all.
dh="$(mktemp -d)"; mkdir -p "$dh/config/facts"
cat > "$dh/config/facts/engagements.yaml" <<'YAML'
version: 1
always_forbidden:
  - INTERNALPRODUCT
entities:
  first_entity:
    name: Zebra Quill          # a two-word name
    brands: [Quillmark, "Zeb"]
    metrics:
      - id: metric_identifier
    consent_artifacts:
      - id: consent_identifier
  ab:
    name: Xy
YAML
( env -u SCT_TOKENS_FILE CLAUDE_CONFIG_HOME="$dh" bash "$ROOT/scripts/check-public-ready.sh" --emit-tokens "$dh/out" ) >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && grep -qx 'first_entity' "$dh/out" && grep -qx 'Zebra Quill' "$dh/out" && grep -qx 'Quillmark' "$dh/out" \
  && ok "a registry keyed by entity yields each id, name and brand" || bad "the map-shaped registry should yield ids, names and brands (rc=$rc)"
grep -qx 'INTERNALPRODUCT' "$dh/out" && ok "and the always-forbidden list" || bad "always_forbidden items should be derived"
! grep -q -e 'metric_identifier' -e 'consent_identifier' "$dh/out" \
  && ok "an id below an entity names no entity and is not taken" || bad "nested ids leaked into the token list"
! grep -qx -e 'Zeb' -e 'Xy' -e 'ab' "$dh/out" \
  && ok "a name under four characters is left out: by substring it would match everywhere" || bad "short names should not be derived"
printf 'version: 1\nentities:\n  - id: listed-entity\n    descriptor: "x"\n' > "$dh/config/facts/engagements.yaml"
( env -u SCT_TOKENS_FILE CLAUDE_CONFIG_HOME="$dh" bash "$ROOT/scripts/check-public-ready.sh" --emit-tokens "$dh/out" ) >/dev/null 2>&1
grep -qx 'listed-entity' "$dh/out" && ok "a registry written as a list of ids still yields them" || bad "the list-shaped registry should still be read"
# A two-word token must be found as written. Every space used to be removed first.
printf 'Zebra Quill\n' > "$dh/two.txt"; printf 'Work done for Zebra Quill.\n' > "$tmp/notes.md"; git -C "$tmp" add -A >/dev/null 2>&1
out="$( cd "$tmp" && SCT_TOKENS_FILE="$dh/two.txt" bash "$ROOT/scripts/check-public-ready.sh" 2>&1 )"
grep -q 'sensitive token in tracked file: notes.md' <<<"$out" \
  && ok "a token of two words is found as written" || bad "a multi-word token should be found"
git -C "$tmp" rm -q -f --cached notes.md; rm -f "$tmp/notes.md"; rm -rf "$dh"
tokf="$(mktemp)"; printf 'tok-that-matches-nothing-zzz\n' > "$tokf"   # --strict needs a token list to isolate the finding
mkdir -p "$tmp/.claude"; printf 'version: 1\ngitops:\n  tier: public\n' > "$tmp/.claude/profile.yaml"
git -C "$tmp" add -A >/dev/null 2>&1
pr(){ ( cd "$tmp" && SCT_TOKENS_FILE="$tokf" bash "$ROOT/scripts/check-public-ready.sh" "$@" 2>&1 ); }
out="$(pr)"; rc=$?
[ "$rc" = "0" ] && grep -q "no root LICENSE" <<<"$out" \
  && ok "warns when a public-tier repository has no root LICENSE" || bad "no warning for a public-tier repo without a LICENSE (got $rc)"
pr --strict >/dev/null; rc=$?
[ "$rc" = "1" ] && ok "--strict blocks a public-tier repository with no root LICENSE" || bad "--strict passed a public-tier repo without a LICENSE (got $rc)"
# On disk is not enough: publication ships commits, so the file must be tracked.
printf 'Apache-2.0\n' > "$tmp/LICENSE"
pr --strict >/dev/null; rc=$?
[ "$rc" = "1" ] && ok "an untracked LICENSE does not satisfy it" || bad "an untracked LICENSE satisfied the gate (got $rc)"
git -C "$tmp" add -A >/dev/null 2>&1
pr --strict >/dev/null; rc=$?
[ "$rc" = "0" ] && ok "--strict passes once the LICENSE is tracked" || bad "--strict still refused with a tracked LICENSE (got $rc)"
# A LICENSE somewhere below the root is not the repository's licence.
git -C "$tmp" rm -q --cached LICENSE; mkdir -p "$tmp/sub"; mv "$tmp/LICENSE" "$tmp/sub/LICENSE"; git -C "$tmp" add -A >/dev/null 2>&1
pr --strict >/dev/null; rc=$?
[ "$rc" = "1" ] && ok "a LICENSE below the root does not satisfy it" || bad "a nested LICENSE satisfied the gate (got $rc)"
# Private tier is not asked, and git config is the fallback when the profile is silent.
printf 'version: 1\ngitops:\n  tier: private\n' > "$tmp/.claude/profile.yaml"; git -C "$tmp" add -A >/dev/null 2>&1
pr --strict >/dev/null; rc=$?
[ "$rc" = "0" ] && ok "a private-tier repository is not asked for a LICENSE" || bad "asked a private-tier repo for a LICENSE (got $rc)"
printf 'version: 1\n' > "$tmp/.claude/profile.yaml"; git -C "$tmp" add -A >/dev/null 2>&1
git -C "$tmp" config gitops.tier public
pr --strict >/dev/null; rc=$?
[ "$rc" = "1" ] && ok "reads the tier from git config when the profile does not say" || bad "ignored gitops.tier in git config (got $rc)"
rm -rf "$tmp" "$tokf"; unset -f pr

# sc-secret check reads the store's permissions THROUGH the symlink the documented layout uses.
# lstat reports the link's own mode (755 macOS, 777 Linux), so a correctly locked 700 store was
# refused on every machine following the layout, and the workaround, chmod -h on the link,
# changed a mode nothing reads (2026-09-09).
printf '\nsc-secret check: store permissions\n'
tmp="$(mktemp -d)"; git -C "$tmp" init -q
mkdir -p "$tmp/locked" "$tmp/cfg1"; chmod 700 "$tmp/locked"; ln -s "$tmp/locked" "$tmp/cfg1/secrets"
( CLAUDE_CONFIG_HOME="$tmp/cfg1" bash "$ROOT/scripts/sc-secret" check --root "$tmp" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "0" ] && ok "a 700 store reached through a symlink passes" \
  || bad "a 700 store behind a symlink was refused (got $rc): the check reads the link, not the store"
# Still denies: the fix must not blind the check to a store that really is open.
mkdir -p "$tmp/cfg2/secrets"; chmod 755 "$tmp/cfg2/secrets"
( CLAUDE_CONFIG_HOME="$tmp/cfg2" bash "$ROOT/scripts/sc-secret" check --root "$tmp" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "a 755 store is still refused" || bad "a 755 store passed (got $rc)"
# And a lax target behind a link is refused too: the link's mode must not stand in for it.
mkdir -p "$tmp/open" "$tmp/cfg3"; chmod 755 "$tmp/open"; ln -s "$tmp/open" "$tmp/cfg3/secrets"
( CLAUDE_CONFIG_HOME="$tmp/cfg3" bash "$ROOT/scripts/sc-secret" check --root "$tmp" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "a 755 store behind a symlink is refused" || bad "a lax store hid behind its link (got $rc)"
rm -rf "$tmp"

printf '\nvalidator\n'
check "instance contract holds" 0 in_repo python3 "$ROOT/scripts/validate.py" --instance --quiet
# Denies: a declared template that is not tracked. Presence on disk must not satisfy it
# (TK-033): that is exactly how four templates shipped as missing.
tmp="$(mktemp -d)"; git -C "$tmp" init -q
printf 'version: 1\ninstance:\n  - path: x.yaml\n    template: x.yaml.example\n    required: true\n' > "$tmp/instance-manifest.yaml"
printf 'x\n' > "$tmp/x.yaml.example"   # present on disk, deliberately not added
( cd "$tmp" && python3 "$ROOT/scripts/validate.py" --instance >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "denies an untracked template that exists on disk" || bad "should deny an untracked template (got $rc)"
rm -rf "$tmp"
check "repo profile is valid" 0 in_repo python3 "$ROOT/scripts/validate.py" --schema "$ROOT/schemas/repo-profile.schema.json" --file "$ROOT/.claude/profile.yaml" --quiet
# Denies: a profile missing a required field with no safe default.
tmp="$(mktemp -d)"; printf 'version: 1\nrepo:\n  name: x\n  purpose: y\ngitops:\n  tier: public\n' > "$tmp/p.yaml"
in_repo python3 "$ROOT/scripts/validate.py" --schema "$ROOT/schemas/repo-profile.schema.json" --file "$tmp/p.yaml" >/dev/null 2>&1; rc=$?
[ "$rc" = "1" ] && ok "halts on a required field with no safe default" || bad "should halt on missing identity (got $rc)"
rm -rf "$tmp"

printf '\nmanifest schemas\n'
# Every schema must be valid JSON, and must accept the real manifests in this repository.
for s in "$ROOT"/schemas/manifests/*.schema.json; do
  python3 -c "import json,sys; json.load(open(sys.argv[1]))" "$s" >/dev/null 2>&1 \
    && ok "valid schema: $(basename "$s")" || bad "invalid schema: $(basename "$s")"
done
check "env manifest validates" 0 in_repo python3 "$ROOT/scripts/validate.py" --schema "$ROOT/schemas/manifests/env.schema.json" --file "$ROOT/.claude/env.yaml" --quiet
# The validator must accept a union type. Four fleet manifests crashed it before (TK-042).
tmp="$(mktemp -d)"
printf '{"type":"object","properties":{"x":{"type":["string","array"]}}}\n' > "$tmp/s.json"
printf 'x: a-string\n' > "$tmp/a.yaml"; printf 'x:\n  - one\n' > "$tmp/b.yaml"
in_repo python3 "$ROOT/scripts/validate.py" --schema "$tmp/s.json" --file "$tmp/a.yaml" --quiet >/dev/null 2>&1 \
  && in_repo python3 "$ROOT/scripts/validate.py" --schema "$tmp/s.json" --file "$tmp/b.yaml" --quiet >/dev/null 2>&1 \
  && ok "accepts either arm of a union type" || bad "union type handling broken"
printf 'x: 3\n' > "$tmp/c.yaml"
in_repo python3 "$ROOT/scripts/validate.py" --schema "$tmp/s.json" --file "$tmp/c.yaml" >/dev/null 2>&1 \
  && bad "union type accepted a value in neither arm" || ok "rejects a value in neither arm"
rm -rf "$tmp"

printf '\nnda surfaces\n'
# The surface list is stated in four places: the skill's step 1, its reference page, the
# content-review manifest's `surface` enum, and the slack-persuasion schema's `nda_surface`
# enum. A surface added to one and not the others is a declaration the gate then treats as
# `public` without saying so, which is the fault TK-123 closed. Hold all four to the skill's list.
nda_list="$(cd "$ROOT" && awk '/^## 1\. Determine the surface/{f=1} f && /^`/{print; exit}' skills/sc-nda-check/SKILL.md | tr -d '` ' | tr '|' '\n' | sort)"
[ -n "$nda_list" ] && ok "the skill states its surface list" || bad "no surface list found under step 1 of skills/sc-nda-check/SKILL.md"
nda_docs="$(cd "$ROOT" && grep -oE 'Surfaces: [^.(]+' docs/skills/sc-nda-check.md | head -1 | sed 's/^Surfaces: //' | tr -d '` ' | tr '|' '\n' | sort)"
[ "$nda_list" = "$nda_docs" ] && ok "the reference page lists the same surfaces" || bad "docs/skills/sc-nda-check.md lists different surfaces from the skill"
nda_cr="$(cd "$ROOT" && grep -oE '^ *surface: [a-z_|]+' skills/sc-content-review/SKILL.md | head -1 | sed 's/^ *surface: //' | tr '|' '\n' | sort)"
[ "$nda_list" = "$nda_cr" ] && ok "the content-review manifest enum lists the same surfaces" || bad "skills/sc-content-review/SKILL.md surface enum differs from the skill"
nda_schema="$(jq -r '.properties.nda_surface.enum[]' "$ROOT/schemas/manifests/slack-persuasion.schema.json" 2>/dev/null | sort)"
[ "$nda_list" = "$nda_schema" ] && ok "the slack-persuasion schema enum lists the same surfaces" || bad "schemas/manifests/slack-persuasion.schema.json nda_surface enum differs from the skill"
# The enum is enforced both ways: the new surface is accepted and a misspelling is refused.
tmpN="$(mktemp -d)"
printf 'nda_surface: client_workspace\n' > "$tmpN/ok.yaml"; printf 'nda_surface: client-workspace\n' > "$tmpN/bad.yaml"
check "nda_surface: client_workspace is accepted" 0 in_repo python3 "$ROOT/scripts/validate.py" --schema "$ROOT/schemas/manifests/slack-persuasion.schema.json" --file "$tmpN/ok.yaml" --quiet
check "nda_surface: a misspelt surface is refused" 1 in_repo python3 "$ROOT/scripts/validate.py" --schema "$ROOT/schemas/manifests/slack-persuasion.schema.json" --file "$tmpN/bad.yaml" --quiet
rm -rf "$tmpN"

printf '\nconventions\n'
check "namespacing clean" 0 in_repo bash "$ROOT/scripts/check-namespacing.sh"
check "style: blocking set clean" 0 in_repo bash "$ROOT/scripts/check-style.sh" --quiet
# A repository with no blocking list of its own must get an ADVISORY run, never the toolkit's
# migration state applied to paths it never agreed to (TK-043).
tmp="$(mktemp -d)"; git -C "$tmp" init -q
printf '# T\n\nA sentence with an em dash \xe2\x80\x94 in it.\n' > "$tmp/README.md"
git -C "$tmp" add -A >/dev/null 2>&1
( cd "$tmp" && bash "$ROOT/scripts/check-style.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "0" ] && ok "advisory in a repository with no blocking list" || bad "should not block a repo that declared nothing (got $rc)"
# Once that repository declares one, it blocks.
mkdir -p "$tmp/.claude"; printf 'README.md\n' > "$tmp/.claude/style-blocking-paths.txt"
( cd "$tmp" && bash "$ROOT/scripts/check-style.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "blocks once the repository declares its migrated paths" || bad "should block on a declared path (got $rc)"
rm -rf "$tmp"
check "enumeration clean" 0 in_repo bash "$ROOT/scripts/check-enumeration.sh"
check "every surface has an owning gate" 0 in_repo bash "$ROOT/scripts/check-coverage.sh" --quiet
# Denies: a tracked symlink pointing outside the repository. It happened once for real
# (TK-037), so it is pinned.
tmp="$(mktemp -d)"; git -C "$tmp" init -q
ln -s /etc/hosts "$tmp/escape"; git -C "$tmp" add escape >/dev/null 2>&1
( cd "$tmp" && bash "$ROOT/scripts/check-coverage.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "denies a tracked symlink that escapes the repository" || bad "should deny an escaping symlink (got $rc)"
rm -rf "$tmp"
check "hardcoding linter runs" 0 in_repo bash "$ROOT/gitops/lib/check-hardcoding.sh" --root "$ROOT" --quiet
# `KEY="$var"` is a reference, not a literal; `KEY="ghp_..."` is a literal. Widening the
# allowlist for the first must not blind the linter to the second (TK-082).
tmpH="$(mktemp -d)"; git -C "$tmpH" init -q
printf '#!/bin/sh\nGH_TOKEN="$tok"\n' > "$tmpH/x.sh"; git -C "$tmpH" add -A >/dev/null 2>&1
check "hardcoding: a variable reference is not a literal secret" 0 \
  in_repo bash "$ROOT/gitops/lib/check-hardcoding.sh" --root "$tmpH" --quiet
# The fixture needs a line that LOOKS like a hardcoded secret, which means this file must not
# contain one: the linter reads its own repository too, and an entry explaining a placeholder by
# quoting it is how TK-067 happened. Built through a substitution, which the linter allows.
fakekey="$(printf 'GH_TOKEN')"; fakeval="$(printf 'ghp_%s' aRealLookingLiteralSecret1234567890)"
printf '#!/bin/sh\n%s="%s"\n' "$fakekey" "$fakeval" > "$tmpH/x.sh"
git -C "$tmpH" add -A >/dev/null 2>&1
in_repo bash "$ROOT/gitops/lib/check-hardcoding.sh" --root "$tmpH" --quiet >/dev/null 2>&1 \
  && bad "the widened allowlist blinded the linter to a real literal secret" \
  || ok "hardcoding: still blocks an actual literal secret"
rm -rf "$tmpH"

printf '\ndocumentation\n'
# The scaffold templates must satisfy the standard they exist to produce. standard.md §2 item 5
# requires the root README to carry a MARKDOWN LINK to the docs index, and §3 requires the index to
# link every page it lists. check-docs.py deletes inline code spans before it looks for that link
# (strip_code), so a path written as `docs/README.md` does not satisfy check #1 -- and every
# repository scaffolded from the template then fails its own docs gate on the pointer line.
#
# An earlier revision asserted the OPPOSITE, that templates must carry no relative links at all,
# on the premise that a vendored copy inside a consuming repository has its links checked (TK-056).
# That premise is wrong. The gate's scope is docs_root, reference_root, skills_dir, agents_dir and
# rules_dir plus the root README; config/docs/templates/ matches none of them, in this repository
# or in an adopting one. De-linking the templates fixed nothing and broke the scaffold. If that
# scope is ever widened to reach the templates, the docs gate check below fails first, because
# readme-root.md's docs/ links do not resolve from inside templates/.
rr="$ROOT/config/docs/templates/readme-root.md"
di="$ROOT/config/docs/templates/docs-index.md"
grep -q '\[docs/\](docs/README\.md)' "$rr" \
  && ok "readme template links the docs index as markdown (standard.md §2 item 5)" \
  || bad "readme template must link the docs index, not name it in a code span"
tpl_unlinked=0
for p in features-and-usage architecture security; do
  grep -q "]($p.md)" "$di" || tpl_unlinked=$((tpl_unlinked+1))
done
[ "$tpl_unlinked" = "0" ] \
  && ok "docs index template links every page it lists (standard.md §3)" \
  || bad "$tpl_unlinked page(s) in the docs index template are not links"
if [ -f "$ROOT/config/docs/check-docs.py" ]; then
  check "docs gate" 0 in_repo bash "$ROOT/scripts/check-docs.sh"
else
  bad "docs checker missing"
fi

printf '\nenvironment accessor\n'
check "declared variables resolve" 0 in_repo bash "$ROOT/scripts/sc-env" check
check "resolves a declared default" 0 in_repo bash "$ROOT/scripts/sc-env" where CLAUDE_CONFIG_HOME
# Denies: a required variable with no value in any layer.
tmp="$(mktemp -d)"; git -C "$tmp" init -q; mkdir -p "$tmp/.claude"
printf 'version: 1\nenv:\n  - name: SCT_TEST_REQUIRED\n    required: true\n    purpose: "test"\n' > "$tmp/.claude/env.yaml"
( cd "$tmp" && bash "$ROOT/scripts/sc-env" check >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "denies a missing required variable" || bad "denies a missing required variable (got $rc)"
# Allows: the same declaration once the environment supplies it.
( cd "$tmp" && SCT_TEST_REQUIRED=x bash "$ROOT/scripts/sc-env" check >/dev/null 2>&1 ); rc=$?
[ "$rc" = "0" ] && ok "allows it once supplied" || bad "allows it once supplied (got $rc)"
rm -rf "$tmp"

printf '\ndrift and coverage\n'
check "no drift in this repository" 0 in_repo bash "$ROOT/bin/sct" audit
# Denies: a profile declaring a path that does not exist.
tmp="$(mktemp -d)"; git -C "$tmp" init -q; mkdir -p "$tmp/.claude"
printf 'version: 1\nrepo:\n  name: t\n  purpose: t\nidentity:\n  email: a@b.c\ngitops:\n  tier: private\ncontext:\n  glossary: does/not/exist.md\n' > "$tmp/.claude/profile.yaml"
( cd "$tmp" && bash "$ROOT/bin/sct" audit >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "detects a declared path that does not resolve" || bad "should detect path drift (got $rc)"
rm -rf "$tmp"

printf '\ninstruction ownership\n'
check "advisory check runs" 0 in_repo bash "$ROOT/scripts/check-instructions.sh" --quiet

printf '\nsession isolation\n'
check "lists sessions" 0 in_repo bash "$ROOT/bin/sct" session list
check "start needs a name" 2 in_repo bash "$ROOT/bin/sct" session start
check "end refuses an unknown session" 1 in_repo bash "$ROOT/bin/sct" session end "no such session"
# Refuses to apply the worktree commands where the repository declares the shared model.
tmp="$(mktemp -d)"; git -C "$tmp" init -q; mkdir -p "$tmp/.claude"
printf 'version: 1\nconcurrency:\n  model: shared\n' > "$tmp/.claude/profile.yaml"
( cd "$tmp" && bash "$ROOT/bin/sct" session start x >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "refuses worktree commands under the shared model" || bad "should refuse under shared model (got $rc)"
rm -rf "$tmp"

printf '\ninit inference\n'
tmp="$(mktemp -d)"; mkdir -p "$tmp/r"; git -C "$tmp/r" init -q
git -C "$tmp/r" config user.email a@b.c; git -C "$tmp/r" config user.name t
git -C "$tmp/r" config user.signingkey "F1D83E916DD81EDFBCAA5BBFBC0460621D0B23EA"
git -C "$tmp/r" remote add origin "git@github.com.d1:org/the-repo.git"
( cd "$tmp/r" && bash "$ROOT/bin/sct" init >/dev/null 2>&1 )
grep -q "ssh_alias: github.com.d1" "$tmp/r/.claude/profile.yaml" && ok "records the host as the ssh alias, not user@host" || bad "ssh alias includes the user prefix"
grep -q "signing_key: BC0460621D0B23EA" "$tmp/r/.claude/profile.yaml" && ok "records the long key id, not the fingerprint" || bad "signing key recorded in full"
grep -q "name: the-repo" "$tmp/r/.claude/profile.yaml" && ok "names the repository from the remote slug" || bad "repository name wrong"
# Exemption is decided BEFORE forge visibility: a private exempt repository is exempt, not
# private, because those are different questions and one is a policy decision (TK-071).
mkdir -p "$tmp/personal/thing" "$tmp/cfg/config"; git -C "$tmp/personal/thing" init -q
tmpR="$(cd "$tmp" && pwd -P)"
printf '{"repos":{},"exempt":["%s","%s"]}\n' "$tmpR/personal/thing" "$tmpR/personal/stale" \
  > "$tmp/cfg/config/gitops-tiers.json"
export CLAUDE_CONFIG_HOME="$tmp/cfg"
( cd "$tmp/personal/thing" && bash "$ROOT/bin/sct" init >/dev/null 2>&1 )
grep -q "tier: exempt" "$tmp/personal/thing/.claude/profile.yaml" && ok "records an exempt repository as exempt, not private" || bad "reclassified an exempt repository"
# A stale local gitops.tier on an exempt repository is drift, not a decision: policy wins and the
# disagreement is surfaced rather than laundered into a declaration (TK-071).
mkdir -p "$tmp/personal/stale"; git -C "$tmp/personal/stale" init -q
git -C "$tmp/personal/stale" config gitops.tier private
( cd "$tmp/personal/stale" && bash "$ROOT/bin/sct" init >/dev/null 2>&1 )
grep -q "tier: exempt" "$tmp/personal/stale/.claude/profile.yaml" && ok "exempt beats a stale local gitops.tier" || bad "a stale git config overrode the registry"
grep -q "marks this repository EXEMPT" "$tmp/personal/stale/.claude/profile.yaml" && ok "and surfaces the disagreement as a todo" || bad "swallowed the conflict silently"
unset CLAUDE_CONFIG_HOME
rm -rf "$tmp"

printf '\nbulk adoption\n'
tmp="$(mktemp -d)"
mkdir -p "$tmp/clean" "$tmp/dirty" "$tmp/personal/thing" "$tmp/group/nested"
for d in clean dirty personal/thing group/nested; do
  git -C "$tmp/$d" init -q; git -C "$tmp/$d" config user.email t@e.st; git -C "$tmp/$d" config user.name t
  printf 'x\n' > "$tmp/$d/f"; git -C "$tmp/$d" add -A >/dev/null; git -C "$tmp/$d" commit -q -m "chore: seed" --no-gpg-sign
done
printf 'dirt\n' > "$tmp/dirty/untracked"
mkdir -p "$tmp/cfg/config"
printf '{"repos":{},"exempt":["%s"]}\n' "$(cd "$tmp" && pwd -P)/personal/thing" > "$tmp/cfg/config/gitops-tiers.json"
out="$(CLAUDE_CONFIG_HOME="$tmp/cfg" bash "$ROOT/bin/sct" adopt "$tmp" --dry-run 2>&1)"
grep -q "clean *would adopt" <<<"$out"        && ok "would adopt a clean repository"        || bad "should adopt a clean repository"
grep -q "dirty.*mid-task" <<<"$out"           && ok "skips a repository with uncommitted work" || bad "should skip uncommitted work"
grep -q "personal/thing.*exempt" <<<"$out"    && ok "skips a registry-exempt repository"    || bad "should skip a registry-exempt repository"
# A clone of the toolkit is still the toolkit: identity is the remote, not the path (TK-070).
mkdir -p "$tmp/selfclone"; git -C "$tmp/selfclone" init -q
selfr="$(git -C "$ROOT" remote get-url origin 2>/dev/null || true)"
if [ -n "$selfr" ]; then
  git -C "$tmp/selfclone" remote add origin "$selfr"
  printf 'x\n' > "$tmp/selfclone/f"; git -C "$tmp/selfclone" add -A >/dev/null
  git -C "$tmp/selfclone" commit -q -m "chore: seed" --no-gpg-sign
  out9="$(bash "$ROOT/bin/sct" adopt "$tmp/selfclone" --dry-run 2>&1)"
  grep -q "is the toolkit" <<<"$out9" && ok "refuses to adopt a clone of the toolkit" || bad "would adopt the toolkit into itself"
else
  ok "skipped the self-clone check: no remote configured"
fi
# The two overrides are explicit, named, and announced rather than silent (TK-045).
out2="$(CLAUDE_CONFIG_HOME="$tmp/cfg" bash "$ROOT/bin/sct" adopt "$tmp" --dry-run --include-exempt 2>&1)"
grep -q "EXEMPT, adopting anyway" <<<"$out2" && ok "--include-exempt announces the override" || bad "override not announced"
out3="$(bash "$ROOT/bin/sct" adopt "$tmp/dirty" --dry-run --allow-dirty 2>&1)"
grep -q "proceeding (--allow-dirty)" <<<"$out3" && ok "--allow-dirty announces the override" || bad "dirty override not announced"
# `sct exempt` records a folder AND everything under it, and only with a reason: an exemption is
# a recorded decision, never a location. The registry is written through a symlink here, as it
# is on an installed machine, and the link must survive the write.
printf '\nsct exempt\n'
mkdir -p "$tmp/cfgx/config" "$tmp/overlay"
printf '{"repos":{},"exempt":[]}\n' > "$tmp/overlay/gitops-tiers.json"
ln -s "$tmp/overlay/gitops-tiers.json" "$tmp/cfgx/config/gitops-tiers.json"
outx="$(CLAUDE_CONFIG_HOME="$tmp/cfgx" bash "$ROOT/bin/sct" exempt "$tmp/group" 2>&1)"; rcx=$?
[ "$rcx" -ne 0 ] && grep -q "recorded decision" <<<"$outx" && ok "exempt refuses a folder with no --note" || bad "exempt should refuse without a note: $outx"
outx="$(CLAUDE_CONFIG_HOME="$tmp/cfgx" bash "$ROOT/bin/sct" exempt "$tmp/group" --note "test fixture" 2>&1)"
grep -q "everything under it" <<<"$outx" && ok "exempt announces the folder-wide scope" || bad "exempt did not announce its scope: $outx"
[ -L "$tmp/cfgx/config/gitops-tiers.json" ] && ok "exempt writes through the registry symlink" || bad "exempt replaced the registry symlink with a file"
groupr="$(cd "$tmp/group" && pwd -P)"
jq -e --arg g "$groupr/*" '.exempt | index([$g])' "$tmp/overlay/gitops-tiers.json" >/dev/null && ok "exempt records the folder glob" || bad "folder glob not recorded"
jq -e --arg k "$groupr" '.exempt_notes[$k] | test("test fixture.*sct exempt")' "$tmp/overlay/gitops-tiers.json" >/dev/null && ok "exempt records the note with its provenance" || bad "note not recorded"
outx="$(CLAUDE_CONFIG_HOME="$tmp/cfgx" bash "$ROOT/bin/sct" adopt "$tmp" --dry-run 2>&1)"
grep -q "group/nested.*exempt" <<<"$outx" && ok "adopt skips a repository under an exempted folder" || bad "adopt did not honour the folder exemption: $outx"
outx="$(CLAUDE_CONFIG_HOME="$tmp/cfgx" bash "$ROOT/bin/sct" exempt --list 2>&1)"
grep -q "group/\*.*test fixture" <<<"$outx" && ok "exempt --list shows the glob with the folder's note" || bad "list did not show the note: $outx"
CLAUDE_CONFIG_HOME="$tmp/cfgx" bash "$ROOT/bin/sct" exempt --remove "$tmp/group" >/dev/null 2>&1
[ "$(jq '.exempt | length' "$tmp/overlay/gitops-tiers.json")" = "0" ] && ok "exempt --remove withdraws both entries" || bad "remove left entries behind"
# THE CASE --remove EXISTS FOR. The folder is deleted and its exemption outlives it. Resolving the
# argument on disk made exactly that case impossible, and a stale entry is not cosmetic: the
# entries are globs, so a later folder taking the same path inherits an exemption nobody decided.
mkdir -p "$tmp/vanishing"
CLAUDE_CONFIG_HOME="$tmp/cfgx" bash "$ROOT/bin/sct" exempt "$tmp/vanishing" --note "test fixture" >/dev/null 2>&1
rmdir "$tmp/vanishing"
outx="$(CLAUDE_CONFIG_HOME="$tmp/cfgx" bash "$ROOT/bin/sct" exempt --remove "$tmp/vanishing" 2>&1)"; rcx=$?
[ "$rcx" -eq 0 ] && [ "$(jq '.exempt | length' "$tmp/overlay/gitops-tiers.json")" = "0" ] && ok "exempt --remove works after the folder is deleted" || bad "remove failed on a deleted folder: $outx"
grep -q "withdrawn" <<<"$outx" && ok "remove names what it withdrew" || bad "remove did not name the entries: $outx"
# Adding still requires the folder, because there a typo becomes a permanent entry exempting nothing.
outx="$(CLAUDE_CONFIG_HOME="$tmp/cfgx" bash "$ROOT/bin/sct" exempt "$tmp/never-existed" --note "typo" 2>&1)"; rcx=$?
[ "$rcx" -ne 0 ] && grep -q "not a directory" <<<"$outx" && ok "exempt still refuses to add a folder that does not exist" || bad "add should refuse a missing folder: $outx"
# A path copied out of --list matches the entry it was copied from, whatever spelling it holds.
printf '{"repos":{},"exempt":["~/nowhere-fixture","~/nowhere-fixture/*"]}\n' > "$tmp/overlay/gitops-tiers.json"
outx="$(CLAUDE_CONFIG_HOME="$tmp/cfgx" bash "$ROOT/bin/sct" exempt --remove "~/nowhere-fixture" 2>&1)"
[ "$(jq '.exempt | length' "$tmp/overlay/gitops-tiers.json")" = "0" ] && ok "exempt --remove matches a tilde entry as --list prints it" || bad "tilde entry not removed: $outx"
# A withdrawal that removed nothing must fail, not report success.
outx="$(CLAUDE_CONFIG_HOME="$tmp/cfgx" bash "$ROOT/bin/sct" exempt --remove "$tmp/not-exempt" 2>&1)"; rcx=$?
[ "$rcx" -ne 0 ] && grep -q "no exemption matches" <<<"$outx" && ok "remove fails when nothing matched" || bad "remove reported success having removed nothing: $outx"
outx="$(CLAUDE_CONFIG_HOME="$tmp/cfgx" bash "$ROOT/bin/sct" adopt "$tmp" --dry-run 2>&1)"
grep -q "group/nested.*exempt" <<<"$outx" && bad "repository still exempt after --remove" || ok "adopt sees the repository again after --remove"
# A single repository is a valid target, so one exempt repo can be adopted without sweeping
# its whole parent folder.
grep -q "^dirty " <<<"$out3" && ok "accepts a single repository as the target" || bad "single-repo target not honoured"
grep -q "group/nested" <<<"$out"              && ok "finds a repository one level deeper"   || bad "should find a nested repository"
# Nothing may be written by a dry run.
[ -e "$tmp/clean/.claude" ] && bad "dry run wrote to a repository" || ok "dry run wrote nothing"
# For real: the repository's own checkout must be untouched. Adoption works in a worktree,
# because switching a branch under a repository someone is working in is the exact failure the
# concurrency model exists to prevent (TK-040).
before="$(git -C "$tmp/clean" rev-parse --abbrev-ref HEAD)"
bash "$ROOT/bin/sct" adopt "$tmp" >/dev/null 2>&1
after="$(git -C "$tmp/clean" rev-parse --abbrev-ref HEAD)"
[ "$before" = "$after" ] && ok "leaves each repository on its original branch" || bad "adopt switched the branch: $before -> $after"
git -C "$tmp/clean" show-ref --verify --quiet "refs/heads/chore/adopt-toolkit-$(cat "$ROOT/VERSION")" && ok "creates the adoption branch" || bad "adoption branch missing"
[ -z "$(git -C "$tmp/clean" status --porcelain)" ] && ok "leaves the working tree clean" || bad "adopt dirtied the working tree"
ls -d "$tmp/clean--adopt-"* >/dev/null 2>&1 && bad "worktree left behind" || ok "removes its worktree afterwards"
# The profile must name the REPOSITORY, not the worktree it was written in (TK-044).
nm="$(git -C "$tmp/clean" show "chore/adopt-toolkit-$(cat "$ROOT/VERSION")":.claude/profile.yaml 2>/dev/null | awk '/^  name:/{print $2; exit}')"
[ "$nm" = "clean" ] && ok "profile names the repository, not the worktree" || bad "profile named '$nm', expected 'clean'"
# The adoption branch forks from the DEFAULT branch, so a repository whose author is on a
# feature branch does not get that unrelated work dragged into the adoption PR (TK-049).
tmp2="$(mktemp -d)"; mkdir -p "$tmp2/r"; git -C "$tmp2/r" init -q -b main
git -C "$tmp2/r" config user.email a@b.c; git -C "$tmp2/r" config user.name t
printf 'base\n' > "$tmp2/r/base.txt"; git -C "$tmp2/r" add -A >/dev/null; git -C "$tmp2/r" commit -q -m "chore: base" --no-gpg-sign
git -C "$tmp2/r" switch -q -c side
printf 'wip\n' > "$tmp2/r/wip.txt"; git -C "$tmp2/r" add -A >/dev/null; git -C "$tmp2/r" commit -q -m "chore: wip" --no-gpg-sign
bash "$ROOT/bin/sct" adopt "$tmp2/r" >/dev/null 2>&1
if git -C "$tmp2/r" cat-file -e "chore/adopt-toolkit-$(cat "$ROOT/VERSION"):wip.txt" 2>/dev/null; then
  bad "adoption branch carried the feature branch's work"
else ok "adoption branch forks from the default branch"; fi
# An adoption branch that has not been merged does NOT count as adopted: the repository is
# governed when the declaration is on its default branch, not when a proposal exists.
out4="$(bash "$ROOT/bin/sct" adopt "$tmp2/r" --dry-run 2>&1)"
grep -q "branch .* exists" <<<"$out4" && ok "an unmerged adoption branch is not adoption" || bad "unmerged branch mis-read"
# Once it is merged into the default branch, it is adopted, even from a feature branch.
git -C "$tmp2/r" switch -q main
git -C "$tmp2/r" merge -q --ff-only "chore/adopt-toolkit-$(cat "$ROOT/VERSION")"
git -C "$tmp2/r" switch -q side
out5="$(bash "$ROOT/bin/sct" adopt "$tmp2/r" --dry-run 2>&1)"
grep -q "already adopted" <<<"$out5" && ok "adopted-ness read from the default branch" || bad "re-adopted an already-adopted repository"
# A repository whose own hooks refuse the commit is reported as FAILED, not adopted. It was
# reported as adopted with nothing committed (TK-053).
mkdir -p "$tmp2/refuses/.git/hooks"; git -C "$tmp2/refuses" init -q -b main
git -C "$tmp2/refuses" config user.email a@b.c; git -C "$tmp2/refuses" config user.name t
printf 'x\n' > "$tmp2/refuses/f"; git -C "$tmp2/refuses" add -A >/dev/null
git -C "$tmp2/refuses" commit -q -m "chore: seed" --no-gpg-sign
printf '#!/bin/sh\necho "this repository refuses" >&2\nexit 1\n' > "$tmp2/refuses/.git/hooks/pre-commit"
chmod +x "$tmp2/refuses/.git/hooks/pre-commit"
out6="$(bash "$ROOT/bin/sct" adopt "$tmp2/refuses" 2>&1)"
grep -q "FAILED: the repository refused the commit" <<<"$out6" && ok "reports a refused commit as a failure" || bad "a refused commit was not reported as failure"
git -C "$tmp2/refuses" show-ref --verify --quiet "refs/heads/chore/adopt-toolkit-$(cat "$ROOT/VERSION")" && bad "left a branch behind after a refused commit" || ok "leaves no branch behind after a refused commit"
rm -rf "$tmp2"
# Adopt made the worktree's .env by copying the checkout's, so in the site repository every run
# put Cloudflare, Resend and database credentials in a second directory. It now applies the
# sweep's rule (TK-129): the tracked template, copied to the ignored name, never the checkout's
# file. The fixture's hook stands in for the site's compose `env_file: .env`: it refuses unless
# `.env` exists, and records what it read, because adopt removes its worktree afterwards and the
# hook is the only witness to what was there. The checkout's `.env` carries a marker that must
# never be read. A second repository does not ignore `.env`, so a made one could be committed:
# nothing is made, its hook refuses, and adopt says so rather than reaching for the checkout.
tmpE="$(mktemp -d)"
envmk() { # name, ignore-.env(yes|no)
  local r="$tmpE/$1"; mkdir -p "$r"; git -C "$r" init -q -b main
  git -C "$r" config user.email a@b.c; git -C "$r" config user.name t; git -C "$r" config commit.gpgsign false
  printf 'PORT=8080\nORIGIN=template\n' > "$r/.env.example"
  [ "$2" = yes ] && printf '.env\n' > "$r/.gitignore"
  git -C "$r" add -A >/dev/null; git -C "$r" commit -q -m "chore: seed" --no-gpg-sign
  printf '#!/bin/sh\n[ -f .env ] || { echo "env file .env not found" >&2; exit 1; }\ncat .env >> "%s"\n' "$tmpE/$1.seen" > "$r/.git/hooks/pre-commit"
  chmod +x "$r/.git/hooks/pre-commit"
}
envmk site yes
printf 'PORT=8080\nORIGIN=CHECKOUT-ONLY-MARKER\n' > "$tmpE/site/.env"
outE="$(bash "$ROOT/bin/sct" adopt "$tmpE/site" 2>&1)"
git -C "$tmpE/site" show-ref --verify --quiet "refs/heads/chore/adopt-toolkit-$(cat "$ROOT/VERSION")" \
  && grep -q "ORIGIN=template" "$tmpE/site.seen" 2>/dev/null \
  && ok "a hook that needs an ignored .env passes on the tracked template, and adoption commits" \
  || bad "the container-hook repository was not adopted: $(tail -2 <<<"$outE")"
! grep -q CHECKOUT-ONLY-MARKER "$tmpE/site.seen" 2>/dev/null \
  && ok "the checkout's .env never reaches the adoption worktree" \
  || bad "adopt copied the checkout's secret-bearing .env into its worktree"
grep -q "note: .env made from its tracked .env.example" <<<"$outE" \
  && ok "adopt says it made .env from the template" || bad "adopt made .env in silence"
[ -z "$(git -C "$tmpE/site" ls-tree -r --name-only "chore/adopt-toolkit-$(cat "$ROOT/VERSION")" -- .env 2>/dev/null)" ] \
  && grep -q CHECKOUT-ONLY-MARKER "$tmpE/site/.env" \
  && ok "the made .env is not committed, and the checkout's own .env is untouched" \
  || bad "the made .env was committed, or the checkout's .env changed"
envmk loose no
printf 'ORIGIN=CHECKOUT-ONLY-MARKER\n' > "$tmpE/loose/.env"
outL="$(bash "$ROOT/bin/sct" adopt "$tmpE/loose" --allow-dirty 2>&1)"
grep -q "FAILED: the repository refused the commit" <<<"$outL" && [ ! -e "$tmpE/loose.seen" ] \
  && ok "a .env the repository does not ignore is never made or copied, and the refusal is reported" \
  || bad "adopt made or copied a .env the repository does not ignore"
rm -rf "$tmpE"
rm -rf "$tmp"

printf '\nfleet coverage\n'
# Adoption is a property of the repository, not of the checked-out branch. A repository whose
# profile is on the default branch counts as covered even when someone is on a feature
# branch, which is most repositories most of the time (TK-048).
tmp="$(mktemp -d)"; mkdir -p "$tmp/cfg/config" "$tmp/repos/adopted"
git -C "$tmp/repos/adopted" init -q -b main
git -C "$tmp/repos/adopted" config user.email a@b.c; git -C "$tmp/repos/adopted" config user.name t
mkdir -p "$tmp/repos/adopted/.claude"
printf 'version: 1\n' > "$tmp/repos/adopted/.claude/profile.yaml"
printf 'version: 9.9.9\n' > "$tmp/repos/adopted/.claude/toolkit.lock"
git -C "$tmp/repos/adopted" add -A >/dev/null; git -C "$tmp/repos/adopted" commit -q -m "chore: adopt" --no-gpg-sign
git -C "$tmp/repos/adopted" switch -q -c feature
git -C "$tmp/repos/adopted" rm -rq .claude >/dev/null 2>&1
git -C "$tmp/repos/adopted" commit -q -m "chore: work" --no-gpg-sign
printf '{"repos":{"%s":{"tier":"private"}},"exempt":[]}\n' "$tmp/repos/adopted" > "$tmp/cfg/config/gitops-tiers.json"
out="$(CLAUDE_CONFIG_HOME="$tmp/cfg" bash "$ROOT/bin/sct" audit --all 2>&1)"
grep -q "1 covered" <<<"$out" && ok "counts a repository adopted on its default branch" || bad "coverage missed a default-branch adoption"
rm -rf "$tmp"

# --in-place adopts in the repository's own checkout and RETURNS it, and refuses a dirty tree
# because unlike the worktree path it genuinely moves the checkout (TK-061, narrowed by TK-129).
tmp3="$(mktemp -d)"; mkdir -p "$tmp3/r"; git -C "$tmp3/r" init -q -b main
git -C "$tmp3/r" config user.email a@b.c; git -C "$tmp3/r" config user.name t
printf 'x\n' > "$tmp3/r/f"; git -C "$tmp3/r" add -A >/dev/null; git -C "$tmp3/r" commit -q -m "chore: seed" --no-gpg-sign
git -C "$tmp3/r" switch -q -c work
bash "$ROOT/bin/sct" adopt "$tmp3/r" --in-place >/dev/null 2>&1
[ "$(git -C "$tmp3/r" rev-parse --abbrev-ref HEAD)" = "work" ] && ok "--in-place returns the checkout to where it was" || bad "--in-place left the checkout moved"
git -C "$tmp3/r" show-ref --verify --quiet "refs/heads/chore/adopt-toolkit-$(cat "$ROOT/VERSION")" && ok "--in-place creates the adoption branch" || bad "--in-place made no branch"
[ -z "$(git -C "$tmp3/r" status --porcelain)" ] && ok "--in-place leaves a clean tree" || bad "--in-place dirtied the tree"
printf 'wip\n' > "$tmp3/r/wip"
# --allow-dirty is safe for the worktree path but NOT for --in-place, which moves the checkout.
# The in-place refusal must therefore survive --allow-dirty rather than defer to it. A fresh
# fixture, because an existing adoption branch would be refused first for a different reason.
mkdir -p "$tmp3/d"; git -C "$tmp3/d" init -q -b main
git -C "$tmp3/d" config user.email a@b.c; git -C "$tmp3/d" config user.name t
printf 'x\n' > "$tmp3/d/f"; git -C "$tmp3/d" add -A >/dev/null; git -C "$tmp3/d" commit -q -m "chore: seed" --no-gpg-sign
git -C "$tmp3/d" switch -q -c work
printf 'wip\n' > "$tmp3/d/wip"
out7="$(bash "$ROOT/bin/sct" adopt "$tmp3/d" --in-place --allow-dirty 2>&1)"
grep -q "refuses a dirty tree" <<<"$out7" && ok "--in-place refuses a dirty tree even with --allow-dirty" || bad "--in-place moved a dirty checkout"
[ "$(git -C "$tmp3/d" rev-parse --abbrev-ref HEAD)" = "work" ] && ok "and left the checkout where it was" || bad "checkout was moved despite the refusal"
rm -rf "$tmp3"

# The gates profile must contain NO prose: a host's linters judge every markdown file in its
# tree, including one it never wrote (TK-063).
tmp4="$(mktemp -d)"; mkdir -p "$tmp4/r"; git -C "$tmp4/r" init -q
( cd "$tmp4/r" && bash "$ROOT/bin/sct" vendor >/dev/null 2>&1 )
md="$(find "$tmp4/r/.claude/toolkit" -name '*.md' -type f 2>/dev/null | wc -l | tr -d ' ')"
[ "$md" = "0" ] && ok "the gates profile vendors no markdown" || bad "$md markdown file(s) in the gates profile"
[ -x "$tmp4/r/.claude/toolkit/scripts/check-public-ready.sh" ] && ok "and still vendors the gates themselves" || bad "gates missing from the vendored copy"
# A vendored tree is a redistributed copy, and Apache-2.0 4(a) asks that the licence text travel
# with it. Both profiles, byte-identical, and listed in the manifest so --check covers it.
cmp -s "$ROOT/LICENSE" "$tmp4/r/.claude/toolkit/LICENSE" && ok "the gates profile vendors the LICENSE" || bad "gates profile vendored no LICENSE"
grep -q ' \.claude/toolkit/LICENSE$' "$tmp4/r/.claude/toolkit.manifest" && ok "and the manifest lists it" || bad "LICENSE missing from the manifest"
rm -f "$tmp4/r/.claude/toolkit/LICENSE"
check "vendor --check notices the vendored LICENSE going missing" 1 bash -c "cd '$tmp4/r' && bash '$ROOT/bin/sct' vendor --check"
( cd "$tmp4/r" && bash "$ROOT/bin/sct" vendor --profile full >/dev/null 2>&1 )
cmp -s "$ROOT/LICENSE" "$tmp4/r/.claude/toolkit/LICENSE" && grep -q ' \.claude/toolkit/LICENSE$' "$tmp4/r/.claude/toolkit.manifest" \
  && ok "the full profile vendors the LICENSE too" || bad "full profile vendored no LICENSE"
rm -rf "$tmp4"

printf '\nsingle source, generated state, context budget\n'
check "no manifest contradicts the profile" 0 in_repo bash "$ROOT/scripts/check-single-source.sh" --quiet
check "generated files say they are generated" 0 in_repo bash "$ROOT/scripts/check-generated-state.sh" --quiet
check "skills and agents are within the context budget" 0 in_repo bash "$ROOT/scripts/check-context-budget.sh" --quiet
check "instruction ownership blocks here and is clean" 0 in_repo bash "$ROOT/scripts/check-instructions.sh" --quiet
# It must scan the dirs the REPOSITORY declares. Hardcoded globs made it scan nothing in a
# consuming repository, where it then passed vacuously (TK-074).
tmp9="$(mktemp -d)"; git -C "$tmp9" init -q; mkdir -p "$tmp9/.claude/agents"
printf '# a\n\n- You must always use British spelling and never an em dash.\n' > "$tmp9/.claude/agents/x.md"
git -C "$tmp9" add -A >/dev/null 2>&1
out10="$( cd "$tmp9" && bash "$ROOT/scripts/check-instructions.sh" 2>&1 )"
grep -q "restates a rule" <<<"$out10" && ok "scans .claude/agents in a consuming repository" || bad "scanned nothing and passed vacuously"
rm -rf "$tmp9"
# Two answers to one question is the failure the profile exists to prevent.
tmp7="$(mktemp -d)"; git -C "$tmp7" init -q; mkdir -p "$tmp7/.claude"
printf 'version: 1\ngitops:\n  tier: public\n' > "$tmp7/.claude/profile.yaml"
printf 'version: 1\ntier: private\n' > "$tmp7/.claude/x.yaml"
( cd "$tmp7" && bash "$ROOT/scripts/check-single-source.sh" >/dev/null 2>&1 ) && bad "accepted a manifest contradicting the profile" || ok "denies a manifest that contradicts the profile"
# An unmarked generated file is caught; a marked one passes.
printf 'version: 1\nstate:\n  generated:\n    - gen.md\n' > "$tmp7/.claude/profile.yaml"
printf '# thing\n\ncontent\n' > "$tmp7/gen.md"
( cd "$tmp7" && bash "$ROOT/scripts/check-generated-state.sh" >/dev/null 2>&1 ) && bad "accepted an unmarked generated file" || ok "denies a generated file with no marker"
printf '# thing\n\n<!-- Generated. Do not edit. -->\n' > "$tmp7/gen.md"
( cd "$tmp7" && bash "$ROOT/scripts/check-generated-state.sh" >/dev/null 2>&1 ) && ok "accepts one that says so" || bad "rejected a marked generated file"
# The context budget is advisory in a host that declared none.
mkdir -p "$tmp7/skills/big"; python3 -c "print('x\n'*900)" > "$tmp7/skills/big/SKILL.md"
git -C "$tmp7" add -A >/dev/null 2>&1
( cd "$tmp7" && bash "$ROOT/scripts/check-context-budget.sh" >/dev/null 2>&1 ) && ok "context budget is advisory where undeclared" || bad "blocked a host that declared no budget"
rm -rf "$tmp7"

printf '\nlockfile\n'
# The lockfile must describe the CONTENT. While the toolkit is unreleased the checkout runs ahead
# of its newest tag, and a bare version would name a tag holding different code (TK-069).
tmp8="$(mktemp -d)"; mkdir -p "$tmp8/r"; git -C "$tmp8/r" init -q
( cd "$tmp8/r" && bash "$ROOT/bin/sct" vendor >/dev/null 2>&1 )
lv="$(awk -F': ' '/^version:/{print $2}' "$tmp8/r/.claude/toolkit.lock")"
in_repo python3 "$ROOT/scripts/validate.py" --schema "$ROOT/schemas/toolkit-lock.schema.json" --file "$tmp8/r/.claude/toolkit.lock" >/dev/null 2>&1 \
  && ok "the lockfile validates, whatever form the version takes" || bad "lockfile rejected: $lv"
grep -qE '^v?[0-9]+\.[0-9]+\.[0-9]+' <<<"$lv" && ok "and its version describes the content" || bad "not a version: $lv"

printf '\na pin names a release\n'
# TK-126. The toolkit is built from this working tree into a fixture repository whose newest tag is
# v9.0.0, with one commit past it, so the release tree and the checkout tree differ by a file.
tk="$(mktemp -d)"
( cd "$ROOT" && tar --exclude ./.git --exclude ./.venv --exclude ./.claude/worktrees -cf - . ) | tar -x -C "$tk" 2>/dev/null
rm -rf "$tk/.git"; printf '9.0.0\n' > "$tk/VERSION"
git -C "$tk" init -q; git -C "$tk" config user.email t@e.x; git -C "$tk" config user.name t
git -C "$tk" config commit.gpgsign false; git -C "$tk" config tag.gpgSign false
git -C "$tk" add -A >/dev/null 2>&1; git -C "$tk" commit -qm "chore(release): 9.0.0" >/dev/null 2>&1
git -C "$tk" tag v9.0.0 >/dev/null 2>&1
printf '#!/usr/bin/env bash\n' > "$tk/scripts/check-after-the-release.sh"
git -C "$tk" add -A >/dev/null 2>&1; git -C "$tk" commit -qm "feat(x): unreleased" >/dev/null 2>&1
tag_commit="$(git -C "$tk" rev-parse 'v9.0.0^{commit}')"
pin() { awk -F': ' -v k="$2" '$1==k{print $2; exit}' "$1/.claude/toolkit.lock"; }

h="$(mktemp -d)"; git -C "$h" init -q
( cd "$h" && env -u SCT_VENDOR_FROM bash "$tk/bin/sct" vendor >/dev/null 2>&1 ); rc=$?
[ "$rc" = 0 ] && [ "$(pin "$h" version)" = 9.0.0 ] && [ "$(pin "$h" channel)" = release ] \
  && ok "vendor pins the newest release by default" || bad "default vendor should pin 9.0.0 on channel release (rc=$rc, $(pin "$h" version)/$(pin "$h" channel))"
[ "$(pin "$h" commit)" = "$tag_commit" ] && ok "the pinned commit is the tag's" || bad "the pinned commit should be v9.0.0's"
[ ! -e "$h/.claude/toolkit/scripts/check-after-the-release.sh" ] && ok "the vendored tree is the release's, not the checkout's" \
  || bad "a file committed after the release was vendored as part of it"
[ "$(tr -d '[:space:]' < "$h/.claude/toolkit/VERSION")" = 9.0.0 ] && ok "the vendored VERSION agrees with the pin" || bad "vendored VERSION disagrees with the pin"
in_repo python3 "$ROOT/scripts/validate.py" --schema "$ROOT/schemas/toolkit-lock.schema.json" --file "$h/.claude/toolkit.lock" >/dev/null 2>&1 \
  && ok "a release lockfile validates" || bad "a release lockfile was rejected by its schema"

( cd "$h" && env -u SCT_VENDOR_FROM bash "$tk/bin/sct" vendor --unreleased >/dev/null 2>&1 )
case "$(pin "$h" version)" in v9.0.0-1-g*) ok "--unreleased pins the checkout as a describe string" ;; *) bad "--unreleased should record v9.0.0-1-g..., got $(pin "$h" version)" ;; esac
[ "$(pin "$h" channel)" = unreleased ] && [ -e "$h/.claude/toolkit/scripts/check-after-the-release.sh" ] \
  && ok "and says so: channel unreleased, the checkout's tree" || bad "--unreleased should vendor the checkout and say channel: unreleased"
in_repo python3 "$ROOT/scripts/validate.py" --schema "$ROOT/schemas/toolkit-lock.schema.json" --file "$h/.claude/toolkit.lock" >/dev/null 2>&1 \
  && ok "an unreleased lockfile validates" || bad "an unreleased lockfile was rejected by its schema"
rm -rf "$h"

git -C "$tk" tag -d v9.0.0 >/dev/null 2>&1
h="$(mktemp -d)"; git -C "$h" init -q
( cd "$h" && env -u SCT_VENDOR_FROM bash "$tk/bin/sct" vendor >/dev/null 2>&1 ); rc=$?
[ "$rc" = 1 ] && [ ! -e "$h/.claude/toolkit.lock" ] && ok "with no release to pin, vendor refuses and writes nothing" \
  || bad "vendor with no release tag should refuse and write nothing (rc=$rc)"
rm -rf "$h" "$tk"

# The sweep writes into many repositories at once, so it is where the checkout override is refused.
sw="$(mktemp -d)"; mkdir -p "$sw/cfg/config"; printf '{"repos":{},"exempt":[]}\n' > "$sw/cfg/config/gitops-tiers.json"
out="$(cd "$sw" && CLAUDE_CONFIG_HOME="$sw/cfg" SCT_VENDOR_FROM=checkout bash "$ROOT/scripts/fleet-sweep.sh" --prepare 2>&1)"; rc=$?
[ "$rc" = 1 ] && grep -q 'vendors releases only' <<<"$out" && ok "sweep --prepare refuses to vendor unreleased code" \
  || bad "sweep --prepare should refuse SCT_VENDOR_FROM=checkout (rc=$rc)"
rm -rf "$sw"

printf '\nsweep --prepare works beside the checkout, never in it\n'
# The sweep used to switch a repository's own checkout onto the update branch and leave it there,
# and it vendored `gates` whatever the repository pinned. Sessions work in those checkouts: on
# 2026-10-23 one was running in a client repository the sweep was about to move. The fixture's
# checkout is on a feature branch with uncommitted work, and its default branch pins `full`.
sp_rel="$(bash -c ". '$ROOT/lib/common.sh'; sct_latest_release")"
if [ -n "$sp_rel" ]; then
  sp="$(mktemp -d)"; mkdir -p "$sp/cfg/config"
  git init -q --bare "$sp/origin.git"
  git clone -q "$sp/origin.git" "$sp/r" 2>/dev/null
  spg() { git -C "$sp/r" "$@"; }
  spg config user.email t@e.x; spg config user.name t; spg config commit.gpgsign false
  mkdir -p "$sp/r/.claude"; printf 'version: 1\n' > "$sp/r/.claude/profile.yaml"
  printf 'version: 0.0.1\nprofile: full\n' > "$sp/r/.claude/toolkit.lock"
  spg add -A >/dev/null 2>&1; spg commit -qm adopt >/dev/null 2>&1; spg branch -M main
  spg push -q -u origin main 2>/dev/null; spg remote set-head origin main >/dev/null 2>&1
  spg switch -q -c work; printf 'wip\n' > "$sp/r/wip.txt"
  printf '{"repos":{"%s":{"tier":"private"}},"exempt":[]}\n' "$sp/r" > "$sp/cfg/config/gitops-tiers.json"
  ( cd "$sp" && env -u SCT_VENDOR_FROM CLAUDE_CONFIG_HOME="$sp/cfg" bash "$ROOT/scripts/fleet-sweep.sh" --prepare ) >/dev/null 2>&1
  sp_v="${sp_rel#v}"; sp_wt="$sp/r--toolkit-$sp_v"
  [ "$(spg rev-parse --abbrev-ref HEAD)" = work ] && [ -f "$sp/r/wip.txt" ] && [ ! -e "$sp/r/.claude/toolkit" ] \
    && ok "the repository's own checkout, branch and work are left exactly as they were" \
    || bad "the sweep moved or wrote into the repository's own checkout"
  [ -d "$sp_wt" ] && [ "$(git -C "$sp_wt" rev-parse --abbrev-ref HEAD 2>/dev/null)" = "chore/toolkit-$sp_v" ] \
    && ok "the update branch is prepared in a worktree beside it, even with a dirty checkout" \
    || bad "no chore/toolkit-$sp_v worktree at $sp_wt"
  sp_lock="$sp_wt/.claude/toolkit.lock"
  [ "$(sed -n 's/^version: //p' "$sp_lock" 2>/dev/null)" = "$sp_v" ] && [ "$(sed -n 's/^channel: //p' "$sp_lock" 2>/dev/null)" = release ] \
    && [ -z "$(git -C "$sp_wt" status --porcelain 2>/dev/null)" ] \
    && ok "the worktree pins the newest release, committed" || bad "the worktree should pin $sp_v on channel release, committed"
  [ "$(sed -n 's/^profile: //p' "$sp_lock" 2>/dev/null)" = full ] && [ -d "$sp_wt/.claude/toolkit/skills" ] \
    && ok "the repository's vendor profile is kept" || bad "a full pin was vendored as something else"
  git -C "$sp/r" worktree remove --force "$sp_wt" >/dev/null 2>&1; rm -rf "$sp" "$sp_wt"
else
  printf '  skip  sweep --prepare: this checkout has no release tag to sweep to\n'
fi

printf '\nsweep --prepare: a repository whose hooks run in a container\n'
# On 2026-10-23 the site repository refused the 0.9.1 commit: its pre-commit runs through
# docker compose, the compose file declares `env_file: .env`, and `.env` is ignored, so it exists
# only in the main checkout. That `.env` holds secrets and is never copied. The fixture's hook
# stands in for compose: it refuses unless `.env` exists. Its checkout's `.env` carries a marker
# that must never reach the worktree. A second repository has a template but does NOT ignore
# `.env`, where a copy would be committed. A third is in the registry with no commits at all and
# no adoption, and must pass without a warning; a fourth is adopted with no default branch, and
# still gets one.
if [ -n "$sp_rel" ]; then
  ch="$(mktemp -d)"; mkdir -p "$ch/cfg/config"; ch_v="${sp_rel#v}"
  ch_mk() { # name, ignore-.env(yes|no)
    git init -q --bare "$ch/$1.git"; git clone -q "$ch/$1.git" "$ch/$1" 2>/dev/null
    local g=(git -C "$ch/$1")
    "${g[@]}" config user.email t@e.x; "${g[@]}" config user.name t; "${g[@]}" config commit.gpgsign false
    mkdir -p "$ch/$1/.claude" "$ch/$1/.githooks"
    printf 'version: 1\n' > "$ch/$1/.claude/profile.yaml"
    printf 'version: 0.0.1\nprofile: gates\n' > "$ch/$1/.claude/toolkit.lock"
    printf 'PORT=8080\nORIGIN=template\n' > "$ch/$1/.env.example"
    [ "$2" = yes ] && printf '.env\n' > "$ch/$1/.gitignore"
    printf '#!/bin/sh\n[ -f .env ] || { echo "env file .env not found" >&2; exit 1; }\n' > "$ch/$1/.githooks/pre-commit"
    chmod +x "$ch/$1/.githooks/pre-commit"
    "${g[@]}" add -A >/dev/null 2>&1; "${g[@]}" commit -qm adopt >/dev/null 2>&1; "${g[@]}" branch -M main
    "${g[@]}" push -q -u origin main 2>/dev/null; "${g[@]}" remote set-head origin main >/dev/null 2>&1
    "${g[@]}" config core.hooksPath .githooks
    printf 'PORT=8080\nORIGIN=CHECKOUT-ONLY-MARKER\n' > "$ch/$1/.env"
  }
  ch_mk site yes; ch_mk loose no
  git init -q "$ch/empty"
  git init -q "$ch/local"; mkdir -p "$ch/local/.claude"; printf 'version: 0.0.1\n' > "$ch/local/.claude/toolkit.lock"
  git -C "$ch/local" add -A; git -C "$ch/local" -c user.email=t@e.x -c user.name=t -c commit.gpgsign=false commit -qm a >/dev/null 2>&1
  printf '{"repos":{"%s":{},"%s":{},"%s":{},"%s":{}},"exempt":[]}\n' "$ch/site" "$ch/loose" "$ch/empty" "$ch/local" > "$ch/cfg/config/gitops-tiers.json"
  ch_out="$(cd "$ch" && env -u SCT_VENDOR_FROM CLAUDE_CONFIG_HOME="$ch/cfg" bash "$ROOT/scripts/fleet-sweep.sh" --prepare 2>&1)"
  ch_wt="$ch/site--toolkit-$ch_v"
  [ "$(git -C "$ch_wt" log -1 --format=%s 2>/dev/null)" = "chore(toolkit): update to $ch_v" ] \
    && [ -z "$(git -C "$ch_wt" status --porcelain 2>/dev/null)" ] \
    && ok "a hook that needs an ignored .env passes in the worktree, and the update is committed" \
    || bad "the container-hook repository's commit was refused in the worktree: $(tail -3 <<<"$ch_out")"
  cmp -s "$ch_wt/.env" "$ch/site/.env.example" && ! grep -rq CHECKOUT-ONLY-MARKER "$ch_wt" 2>/dev/null \
    && ok "the worktree's .env is the tracked template, never the checkout's secrets" \
    || bad "the worktree's .env is not the template, or the checkout's secret reached it"
  [ -z "$(git -C "$ch/site" ls-tree -r --name-only "chore/toolkit-$ch_v" -- .env 2>/dev/null)" ] \
    && [ "$(git -C "$ch/site" rev-parse --abbrev-ref HEAD)" = main ] \
    && ok "the made .env is not committed, and the checkout is not moved" \
    || bad "the made .env was committed, or the checkout moved"
  [ ! -e "$ch/loose--toolkit-$ch_v/.env" ] && [ -z "$(git -C "$ch/loose" ls-tree -r --name-only "chore/toolkit-$ch_v" -- .env 2>/dev/null)" ] \
    && ok "a .env the repository does not ignore is never made, so it can never be committed" \
    || bad "the sweep made a .env that is not ignored"
  grep -q "empty: no default branch" <<<"$ch_out" \
    && bad "an unadopted repository with no commits still warns about its default branch" \
    || ok "an unadopted repository with no default branch is passed over in silence"
  grep -q "local: no default branch" <<<"$ch_out" \
    && ok "an adopted repository with no default branch still warns" \
    || bad "an adopted repository with no default branch was skipped in silence"
  for r in site loose; do git -C "$ch/$r" worktree remove --force "$ch/$r--toolkit-$ch_v" >/dev/null 2>&1; done
  rm -rf "$ch"
fi

printf '\nthe newest release: read from the toolkit, never from the caller'"'"'s repository\n'
# Three register entries meet here. A linked worktree's pre-push exports GIT_DIR, GIT_DIR beats
# `git -C`, and the release lookup read the pushed repository's tags and switched the drift gate
# off. A tag that exists only in the toolkit checkout was named as the newest release. And a pin
# taken from a commit on an unmerged branch read as `current+N`, as if it were on main. The
# toolkit here is this working tree, committed into a fixture with a bare remote.
t5="$(mktemp -d)"; mkdir -p "$t5/tk"
( cd "$ROOT" && tar --exclude ./.git --exclude ./.venv --exclude ./.claude/worktrees -cf - . ) | tar -x -C "$t5/tk" 2>/dev/null
rm -rf "$t5/tk/.git"; printf '9.0.0\n' > "$t5/tk/VERSION"
git init -q --bare "$t5/origin.git"
t5g() { git -C "$t5/tk" "$@"; }
t5g init -q; t5g config user.email t@e.x; t5g config user.name t
t5g config commit.gpgsign false; t5g config tag.gpgSign false
t5g add -A >/dev/null 2>&1; t5g commit -qm "chore(release): 9.0.0" >/dev/null 2>&1; t5g tag v9.0.0 >/dev/null 2>&1
t5g branch -M main; t5g remote add origin "$t5/origin.git"
t5g push -q -u origin main refs/tags/v9.0.0 2>/dev/null
printf 'm\n' > "$t5/tk/on-main"; t5g add -A >/dev/null 2>&1; t5g commit -qm "fix(m): on main" >/dev/null 2>&1
t5g push -q origin main 2>/dev/null; main_sha="$(t5g rev-parse --short=7 HEAD)"
t5g switch -q -c side; printf 's\n' > "$t5/tk/on-side"; t5g add -A >/dev/null 2>&1
t5g commit -qm "fix(s): on a branch" >/dev/null 2>&1; side_sha="$(t5g rev-parse --short=7 HEAD)"; t5g switch -q main
lib5="$t5/tk/lib/common.sh"

st="$(bash -c ". '$lib5'; sct_pin_state v9.0.0-1-g$main_sha")"
[ "$st" = current+1 ] && ok "a pin on main past the release is current+N" || bad "a pin on main should read current+1, got '$st'"
st="$(bash -c ". '$lib5'; sct_pin_state v9.0.0-1-g$side_sha")"
case "$st" in unmerged*) ok "a pin from an unmerged branch reads as unmerged" ;; *) bad "a pin from an unmerged branch should read unmerged, got '$st'" ;; esac

other="$(mktemp -d)"; git -C "$other" init -q
st="$(GIT_DIR="$other/.git" bash -c ". '$lib5'; sct_pin_state 9.0.0")"
[ "$st" = current ] && ok "an exported GIT_DIR does not redirect the release lookup" \
  || bad "with GIT_DIR exported at a tagless repository the pin read '$st', not current"
rm -rf "$other"

t5g tag v9.1.0 >/dev/null 2>&1
rr="$(bash -c ". '$lib5'; sct_remote_latest_release")"
[ "$rr" = v9.0.0 ] && ok "the remote's newest release ignores a local-only tag" || bad "the remote's newest release should be v9.0.0, got '$rr'"

mkdir -p "$t5/cfg/config" "$t5/repos/r/.claude"; git -C "$t5/repos/r" init -q
git -C "$t5/repos/r" config user.email t@e.x; git -C "$t5/repos/r" config user.name t
printf 'version: 1\n' > "$t5/repos/r/.claude/profile.yaml"; printf 'version: 9.0.0\n' > "$t5/repos/r/.claude/toolkit.lock"
git -C "$t5/repos/r" add -A >/dev/null 2>&1; git -C "$t5/repos/r" -c commit.gpgsign=false commit -qm adopt >/dev/null 2>&1
printf '{"repos":{"%s":{"tier":"private"}},"exempt":[]}\n' "$t5/repos/r" > "$t5/cfg/config/gitops-tiers.json"
out="$(CLAUDE_CONFIG_HOME="$t5/cfg" bash "$t5/tk/bin/sct" audit --all --fetch 2>&1)"
grep -q 'behind the newest release (v9.0.0)' <<<"$out" && grep -q 'v9.1.0.*not on' <<<"$out" \
  && ok "audit --all --fetch takes the remote's release and names the local-only tag" \
  || bad "audit --all --fetch should read v9.0.0 from the remote and report v9.1.0 as unpushed"
out="$(CLAUDE_CONFIG_HOME="$t5/cfg" bash "$t5/tk/bin/sct" audit --all 2>&1)"
grep -q "this checkout's tags" <<<"$out" && ok "without --fetch the audit says its release is the checkout's reading" \
  || bad "without --fetch the audit should say the newest release was read locally"
rm -rf "$t5"

grep -qE '^ *current\|current\+\*\|unmerged\*\)' "$ROOT/gitops/hooks/pre-push" \
  && ok "pre-push treats an unmerged pin as not stale, and still verifies its copy" || bad "pre-push has no arm for an unmerged pin"
grep -q 'newest release could not be read' "$ROOT/gitops/hooks/pre-push" \
  && ok "pre-push names the failed lookup, not the pin" || bad "pre-push still blames the pin when the release lookup fails"
# It is YAML named .lock: a validator choosing its parser by extension could never read it.
printf 'name: salvadorcloud-ai-toolkit\nversion: 0.0.1\nprofile: gates\ninstalled_at: "x"\n' > "$tmp8/y.lock"
in_repo python3 "$ROOT/scripts/validate.py" --schema "$ROOT/schemas/toolkit-lock.schema.json" --file "$tmp8/y.lock" >/dev/null 2>&1 \
  && ok "reads a .lock file as YAML despite the extension" || bad "still deciding format by extension"
rm -rf "$tmp8"

printf '\nparity, offline, and vendored integrity\n'
check "templates and ignore rules agree" 0 in_repo bash "$ROOT/scripts/check-parity.sh" --quiet
check "no gate reaches the network" 0 in_repo bash "$ROOT/scripts/check-offline.sh" --quiet
# Parity is two-way: a template with nothing ignoring the real file is as wrong as the reverse.
tmp6="$(mktemp -d)"; git -C "$tmp6" init -q
printf 'x\n' > "$tmp6/thing.yaml.example"; git -C "$tmp6" add -A >/dev/null 2>&1
( cd "$tmp6" && bash "$ROOT/scripts/check-parity.sh" >/dev/null 2>&1 ) && bad "accepted a template with no ignore rule" || ok "denies a template whose real file is not ignored"
# Vendored integrity: generation and verification are the same code path (G49).
( cd "$tmp6" && bash "$ROOT/bin/sct" vendor >/dev/null 2>&1 )
( cd "$tmp6" && bash "$ROOT/bin/sct" vendor --check >/dev/null 2>&1 ) && ok "vendor --check passes on a clean copy" || bad "vendor --check failed on a clean copy"
printf '# tampered\n' >> "$tmp6/.claude/toolkit/scripts/check-coverage.sh"
( cd "$tmp6" && bash "$ROOT/bin/sct" vendor --check >/dev/null 2>&1 ) && bad "vendor --check missed a hand-edited file" || ok "vendor --check detects a hand-edited vendored file"
# And --check must never write.
before_lock="$(cat "$tmp6/.claude/toolkit.lock" 2>/dev/null | md5 2>/dev/null || true)"
( cd "$tmp6" && bash "$ROOT/bin/sct" vendor --check >/dev/null 2>&1 ) || true
after_lock="$(cat "$tmp6/.claude/toolkit.lock" 2>/dev/null | md5 2>/dev/null || true)"
[ "$before_lock" = "$after_lock" ] && ok "vendor --check writes nothing" || bad "vendor --check modified the lockfile"
rm -rf "$tmp6"
# A host ignore pattern that swallows a vendored file makes the manifest lie to every other clone:
# the file exists on the vendoring disk and in no commit, so a fresh clone fails --check and
# pre-push refuses every push. vendor refuses up front, names the rule, prints the remedy, and
# writes nothing. `*coverage*` is an ordinary pattern and it swallows check-coverage.sh.
tmp9="$(mktemp -d)"; git -C "$tmp9" init -q
printf '*coverage*\n' > "$tmp9/.gitignore"
out9="$( cd "$tmp9" && bash "$ROOT/bin/sct" vendor 2>&1 )"; rc=$?
[ "$rc" = "1" ] && ok "vendor refuses when an ignore rule would swallow a vendored file" || bad "vendor did not refuse an ignored vendored path (got $rc)"
grep -q '\*coverage\*' <<<"$out9" && ok "and names the ignore rule" || bad "did not name the ignore rule"
grep -q '!.claude/toolkit/scripts/check-coverage.sh' <<<"$out9" && ok "and prints the exact negation to add" || bad "did not print the remedy"
[ ! -e "$tmp9/.claude/toolkit.manifest" ] && [ ! -e "$tmp9/.claude/toolkit" ] && ok "and writes nothing" || bad "refusal left files behind"
printf '*coverage*\n!.claude/toolkit/scripts/check-coverage.sh\n' > "$tmp9/.gitignore"
( cd "$tmp9" && bash "$ROOT/bin/sct" vendor >/dev/null 2>&1 ) && ok "vendors once the path is un-ignored by exact path" || bad "vendor failed after the negation was added"
# The other side: a manifest that already lists an ignored path, read in a clone without the
# file, says WHY it is missing rather than only that it is.
rm -f "$tmp9/.claude/toolkit/scripts/check-coverage.sh"; printf '*coverage*\n' > "$tmp9/.gitignore"
out9="$( cd "$tmp9" && bash "$ROOT/bin/sct" vendor --check 2>&1 )"; rc=$?
if [ "$rc" = "1" ] && grep -q 'ignored by .*\*coverage\*' <<<"$out9"; then ok "--check explains a missing file that an ignore rule swallowed"; else bad "--check did not explain the ignored missing file (got $rc)"; fi
rm -rf "$tmp9"

printf '\nrun records\n'
check "summary runs on this repository" 0 in_repo bash "$ROOT/bin/sct" record summary
# A run below the threshold is REFUSED, not filtered: a file of trivial runs hides the real ones.
tmp5="$(mktemp -d)"; git -C "$tmp5" init -q
out8="$( cd "$tmp5" && python3 "$ROOT/scripts/run-record.py" append --task t --outcome complete --tool-calls 3 2>&1 )"
grep -q "below the threshold" <<<"$out8" && ok "refuses to record a run below the threshold" || bad "recorded a trivial run"
[ -e "$tmp5/.claude/efficiency/run-records.yaml" ] && bad "wrote a file for a refused record" || ok "and writes nothing when it refuses"
# A substantial run is validated against its schema and appended.
( cd "$tmp5" && python3 "$ROOT/scripts/run-record.py" append --task t --outcome complete --tool-calls 99 --review-rounds 1,2 --rework 0 --pivots 0 >/dev/null 2>&1 )
[ -e "$tmp5/.claude/efficiency/run-records.yaml" ] && ok "appends a substantial run" || bad "did not append a substantial run"
# An invalid outcome is refused by the schema, not silently coerced.
( cd "$tmp5" && python3 "$ROOT/scripts/run-record.py" append --task t --outcome nonsense --tool-calls 99 >/dev/null 2>&1 ) && bad "accepted an invalid outcome" || ok "refuses an outcome the schema does not allow"
rm -rf "$tmp5"

printf '\ncontainer-runtime wrapper\n'
check "needs a command" 2 bash "$ROOT/scripts/with-container-runtime.sh"
# It must pass the command's exit status through untouched, and must not start a runtime that
# is already up. Only run the live path when a runtime is already available, so the suite never
# boots a virtual machine on someone's laptop.
if docker info >/dev/null 2>&1; then
  check "passes a zero exit through" 0 bash "$ROOT/scripts/with-container-runtime.sh" true
  check "passes a non-zero exit through" 3 bash "$ROOT/scripts/with-container-runtime.sh" sh -c "exit 3"
else
  ok "skipped the live path: no container runtime available (the suite never boots one)"
fi

printf '\nstaleness signal\n'
# Classified against the newest RELEASE, not against main: with releases paused, main moves
# constantly and comparing against it marks every repository stale on every merge (TK-072).
. "$ROOT/lib/common.sh"
latest="$(cd "$ROOT" && git tag --sort=-v:refname 2>/dev/null | grep -E '^v?[0-9]+\.[0-9]+\.[0-9]+$' | head -1)"
if [ -n "$latest" ]; then
  [ "$(cd "$ROOT" && sct_pin_state "0.0.1")" != "current" ] && ok "an old release is behind" || bad "an old pin read as current"
  case "$(cd "$ROOT" && sct_pin_state "$latest")" in current) ok "the newest release is current" ;; *) bad "the newest release did not read as current" ;; esac
  case "$(cd "$ROOT" && sct_pin_state "$latest-7-gabc1234")" in current+7) ok "unreleased commits read as current+N, not stale" ;; *) bad "unreleased drift misread" ;; esac
  [ "$(cd "$ROOT" && sct_pin_state "")" = "not-covered" ] && ok "an empty pin is not covered" || bad "empty pin misread"
else
  ok "skipped: no release tags in this checkout"
fi

printf '\nfleet sweep\n'
# Deterministic in both environments: the sweep reads a registry, and whether the machine
# running the tests happens to have one is not something a test may depend on. CI has none;
# an authoring machine does. So supply a fixture and assert both paths explicitly.
tmp="$(mktemp -d)"; mkdir -p "$tmp/cfg/config" "$tmp/repos/one"
git -C "$tmp/repos/one" init -q
printf '{"repos":{"%s":{"tier":"private"}},"exempt":[]}\n' "$tmp/repos/one" > "$tmp/cfg/config/gitops-tiers.json"
( CLAUDE_CONFIG_HOME="$tmp/cfg" bash "$ROOT/scripts/fleet-sweep.sh" >/dev/null 2>&1 ); rc=$?
# Reporting successfully is exit 0 even when the fleet is uncovered: the report is the
# deliverable, and coverage is its content, not its outcome.
[ "$rc" = "0" ] && ok "reports successfully on an uncovered fleet" || bad "report should succeed (got $rc)"
( CLAUDE_CONFIG_HOME="$tmp/empty" bash "$ROOT/scripts/fleet-sweep.sh" >/dev/null 2>&1 ); rc=$?
[ "$rc" = "1" ] && ok "refuses to sweep with no registry" || bad "should refuse with no registry (got $rc)"
# And it must write nothing either way.
[ -e "$tmp/repos/one/.claude" ] && bad "report-only sweep wrote to a repository" || ok "report-only sweep wrote nothing"
rm -rf "$tmp"

printf '\ninstaller merge points\n'
tmp="$(mktemp -d)"; mkdir -p "$tmp/ov/skills/only-instance" "$tmp/ov/agents"
printf 'x\n' > "$tmp/ov/skills/only-instance/SKILL.md"
CLAUDE_CONFIG_HOME="$tmp/home" bash "$ROOT/install.sh" --instance "$tmp/ov" >/dev/null 2>&1
[ -e "$tmp/home/skills/sc-cv-build" ] && ok "toolkit skills are installed" || bad "toolkit skills missing"
[ -e "$tmp/home/skills/only-instance" ] && ok "instance-only skills survive alongside" || bad "instance-only skill missing"
[ "$(cat "$tmp/home/instance-path" 2>/dev/null)" = "$tmp/ov" ] && ok "remembers the overlay location" || bad "overlay location not remembered"
# Idempotent: a second run changes nothing.
out2="$(CLAUDE_CONFIG_HOME="$tmp/home" bash "$ROOT/install.sh" 2>&1)"
grep -q "^linked:" <<<"$out2" && bad "second run relinked (not idempotent)" || ok "second run is idempotent"
# A tool removed from both sides is unlinked rather than left dangling.
rm -rf "$tmp/ov/skills/only-instance"
CLAUDE_CONFIG_HOME="$tmp/home" bash "$ROOT/install.sh" >/dev/null 2>&1
[ -e "$tmp/home/skills/only-instance" ] && bad "stale link survived" || ok "removes a link whose source is gone"
rm -rf "$tmp"

printf '\ncli\n'
check "sct version" 0 in_repo bash "$ROOT/bin/sct" version
# Invoked through a symlink, as the PATH install does. This failed for real at cutover: the
# tool resolved its home to the link's directory and could not find its own library (TK-038).
tmp="$(mktemp -d)"; ln -s "$ROOT/bin/sct" "$tmp/sct"
out="$(bash "$tmp/sct" version 2>&1)"
[ "$out" = "$(cat "$ROOT/VERSION")" ] && ok "works when invoked through a symlink" || bad "symlink invocation broken: $out"
rm -rf "$tmp"
check "sct doctor" 0 in_repo bash "$ROOT/bin/sct" doctor
check "sct rejects an unknown command" 2 in_repo bash "$ROOT/bin/sct" nonsense


# ---- G57: efficiency proposals never buy themselves with quality --------------------------
# The observer's instructions already said this. These assert that something CHECKS it: a rule
# is only enforced where it survives being planted against (TK-077).
tmpP="$(mktemp -d)"
cat > "$tmpP/ok.yaml" <<'YAML'
- id: EP-001
  title: Pass the unit slice, not the whole map
  target: sc-chapter-writer
  observation: All 12 units re-read the full content map, rounds 1-3.
  proposed_change: Pass the unit's own slice of the content map.
  quality:
    verdict: neutral
    argument: The slice carries every contract the unit is judged against.
  confidence: high
  recommendation: adopt
YAML
check "proposal gate: accepts a clean proposal" 0 \
  in_repo bash "$ROOT/scripts/check-proposal.sh" --quiet --file "$tmpP/ok.yaml"

# Recommending a proposal that declares its own quality cost is the exact thing G57 forbids.
sed 's/verdict: neutral/verdict: not-safe/' "$tmpP/ok.yaml" > "$tmpP/bad.yaml"
in_repo bash "$ROOT/scripts/check-proposal.sh" --quiet --file "$tmpP/bad.yaml" >/dev/null 2>&1 \
  && bad "recommended a proposal declaring itself quality not-safe" \
  || ok "proposal gate: refuses to recommend a proposal that declares a quality cost"

# The same proposal held as a record of what was rejected is legitimate, and must pass.
sed -e 's/verdict: neutral/verdict: not-safe/' -e 's/recommendation: adopt/recommendation: hold/' \
  "$tmpP/ok.yaml" > "$tmpP/held.yaml"
check "proposal gate: a rejected idea recorded as 'hold' is allowed" 0 \
  in_repo bash "$ROOT/scripts/check-proposal.sh" --quiet --file "$tmpP/held.yaml"

# A proposal cannot omit the quality verdict it would rather not state.
grep -v "verdict:" "$tmpP/ok.yaml" > "$tmpP/noq.yaml"
in_repo bash "$ROOT/scripts/check-proposal.sh" --quiet --file "$tmpP/noq.yaml" >/dev/null 2>&1 \
  && bad "accepted a proposal with no quality verdict" \
  || ok "proposal gate: a proposal cannot omit its quality verdict"

# The three out-of-scope shapes are reported, and reported as warnings: the gate cannot read
# intent and must not pretend to. Exit 0, with the finding on stderr.
for phrase in "Remove the second reviewer lens from the panel." \
              "Drop the citation pass on unchanged units." \
              "Lower the review loop cap from 3 to 1."; do
  sed "s|proposed_change:.*|proposed_change: $phrase|" "$tmpP/ok.yaml" > "$tmpP/c.yaml"
  out="$( in_repo bash "$ROOT/scripts/check-proposal.sh" --file "$tmpP/c.yaml" 2>&1 )"; rc=$?
  case "$out" in
    *"but declares quality"*) [ "$rc" -eq 0 ] \
      && ok "proposal gate: warns without blocking on '${phrase%% *} ...'" \
      || bad "blocked instead of warning on '$phrase'" ;;
    *) bad "missed the out-of-scope shape in '$phrase'" ;;
  esac
done
rm -rf "$tmpP"

# ---- G2: the toolkit and its instance overlay share no file -------------------------------
check "boundary: toolkit and overlay share no file, inventory complete" 0 \
  in_repo bash "$ROOT/scripts/check-boundary.sh" --quiet
# Outside the toolkit there is no inventory and so no boundary to police (TK-057's shape).
tmpB="$(mktemp -d)"; git -C "$tmpB" init -q
check "boundary: self-guards outside the toolkit" 0 \
  sh -c "cd '$tmpB' && bash '$ROOT/scripts/check-boundary.sh' --quiet"
rm -rf "$tmpB"

# ---- G15: docs describe, source defines ---------------------------------------------------
check "doc claims: this repository's docs match its source" 0 \
  in_repo bash "$ROOT/scripts/check-doc-claims.sh" --quiet

# Each drift class, planted. The subcommand check in particular passed vacuously twice while
# being written: once from a regex that never matched the dispatch, once from running after the
# whitespace filter that every `sct <sub>` span trips (TK-078).
tmpD="$(mktemp -d)"
for plant in 'See `scripts/check-nothing.sh`.|does not exist' \
             'Run `sct frobnicate` now.|not a subcommand' \
             'The file `check-imaginary.sh` does it.|not a file'; do
  body="${plant%%|*}"; want="${plant##*|}"
  printf '# T\n\n%s\n' "$body" > "$ROOT/docs/_sct-test-plant.md"
  out="$( in_repo bash "$ROOT/scripts/check-doc-claims.sh" 2>&1 )"; rc=$?
  rm -f "$ROOT/docs/_sct-test-plant.md"
  case "$out" in
    *"$want"*) [ "$rc" -eq 1 ] && ok "doc claims: catches '$want'" \
                 || bad "doc claims: found '$want' but exited $rc" ;;
    *) bad "doc claims: missed a planted claim ($want)" ;;
  esac
done

# What must NOT fire: a host's declared manifest, a fenced example, a glob, a real subcommand.
printf '# T\n\nA host declares `.claude/x.yaml`.\n\n```\nsct nonsense `scripts/gone.sh`\n```\n\nUse `sct validate` on `schemas/*.json`.\n' \
  > "$ROOT/docs/_sct-test-plant.md"
in_repo bash "$ROOT/scripts/check-doc-claims.sh" --quiet >/dev/null 2>&1 \
  && ok "doc claims: silent on host paths, fences, globs and real subcommands" \
  || bad "doc claims: fired on something that is not a claim about this repository"
rm -f "$ROOT/docs/_sct-test-plant.md"
rm -rf "$tmpD"

# ---- archive-chat: what routing re-gates is the manifest's own list, and every entry runs ----
# The skill runs post_route after it writes to a destination (TK-130). A list that names a script
# that no longer exists, or that fails on a clean tree, would fail every routing; read the list
# from the manifest itself, so this cannot drift from it.
pr_cmds="$(awk '/^post_route:/{f=1;next} f&&/^[[:space:]]*-/{sub(/^[[:space:]]*-[[:space:]]*/,""); sub(/[[:space:]]+#.*$/,""); gsub(/^"|"$/,""); print; next} f&&/^[^[:space:]#]/{exit}' "$ROOT/.claude/archive-chat.yaml")"
grep -qF 'scripts/check-registers.sh' <<<"$pr_cmds" && ok "archive-chat: post_route re-gates with the registers gate" \
  || bad "archive-chat: post_route does not name scripts/check-registers.sh"
grep -qF 'check-decision-ids' <<<"$pr_cmds" && bad "archive-chat: post_route still names the deprecated id gate" \
  || ok "archive-chat: post_route no longer names the deprecated id gate"
while IFS= read -r c; do
  [ -n "$c" ] || continue
  check "archive-chat: post_route entry runs clean here: $c" 0 in_repo sh -c "$c"
done <<<"$pr_cmds"

# A register destination must name a register the profile declares, or routing has nowhere to
# write (TK-130). Checked in both directions: this repository's manifest resolves, and a planted
# destination naming an undeclared register is caught.
reg_dests_unresolved(){ # manifest -> the register keys it names that the profile does not declare
  local declared; declared="$(in_repo python3 "$ROOT/scripts/registers.py" paths | cut -f1)"
  grep -oE '\{register: *[A-Za-z0-9_-]+\}' "$1" | sed -E 's/.*: *//; s/\}//' | sort -u | while IFS= read -r k; do
    grep -qxF -- "$k" <<<"$declared" || printf '%s\n' "$k"
  done
}
n_reg="$(grep -cE '\{register: *[A-Za-z0-9_-]+\}' "$ROOT/.claude/archive-chat.yaml")"
left="$(reg_dests_unresolved "$ROOT/.claude/archive-chat.yaml")"
[ "$n_reg" -gt 0 ] && [ -z "$left" ] && ok "archive-chat: every register destination ($n_reg) names a declared register" \
  || bad "archive-chat: register destinations that resolve to nothing: ${left:-none found at all}"
tmpRD="$(mktemp)"; printf 'destinations:\n  finding: {register: nosuch}\n' > "$tmpRD"
[ "$(reg_dests_unresolved "$tmpRD")" = "nosuch" ] && ok "archive-chat: a destination naming an undeclared register is caught" \
  || bad "archive-chat: an undeclared register destination went unnoticed"
rm -f "$tmpRD"

# ---- TK-091: decision ids are unique ------------------------------------------------------
check "decision ids: this repository's log is clean" 0 \
  in_repo bash "$ROOT/scripts/check-decision-ids.sh" --quiet

# A repository with no decision log is a zero set, not a failure.
check "decision ids: no log is not a finding" 0 \
  sh -c "cd '$ROOT' && SCT_DECISION_LOG=docs/_sct-no-such-log.md bash '$ROOT/scripts/check-decision-ids.sh' --quiet"

# The collision this gate exists for: two branches allocate the same id, the merge succeeds, and
# one id now means two decisions. Both punctuation styles the real log uses are planted, because
# the first draft matched only `## TK-NNN.` and silently skipped every `## TK-NNN,` heading.
plant_log(){ printf '# D\n\n| Id | Decision | Status |\n|----|----------|--------|\n%s\n\n---\n\n%s\n' "$1" "$2" \
  > "$ROOT/docs/_sct-test-decisions.md"; }
run_ids(){ ( cd "$ROOT" && SCT_DECISION_LOG=docs/_sct-test-decisions.md \
  bash "$ROOT/scripts/check-decision-ids.sh" >/dev/null 2>&1 ); }

plant_log '| TK-001 | One | Active |' '## TK-001. One

## TK-001, One again'
run_ids; [ $? -eq 1 ] && ok "decision ids: catches an id used by two decisions" \
  || bad "decision ids: missed a duplicated id"

plant_log '| TK-002 | Two | Active |' '## TK-001. One'
run_ids; [ $? -eq 1 ] && ok "decision ids: catches a summary row with no decision behind it" \
  || bad "decision ids: missed a cited id that does not exist"

plant_log '| TK-001 | One | Active |' '## TK-001. One'
run_ids; [ $? -eq 0 ] && ok "decision ids: silent on a log that is actually clean" \
  || bad "decision ids: fired on a clean log"
rm -f "$ROOT/docs/_sct-test-decisions.md"

# ---- G14: docs move with their sources ----------------------------------------------------
tmpS="$(mktemp -d)"
git -C "$tmpS" init -q -b main 2>/dev/null || git -C "$tmpS" init -q
# The runner has no global git identity, so an unconfigured fixture cannot commit and every
# later assertion fails on a missing HEAD. Local to this throwaway repo, never to the real one.
git -C "$tmpS" config user.email "fixture@example.invalid"
git -C "$tmpS" config user.name "fixture"
mkdir -p "$tmpS/skills/demo" "$tmpS/docs/skills"
printf -- '---\nname: demo\ndescription: Does a thing.\n---\n\nBody line one.\n' > "$tmpS/skills/demo/SKILL.md"
printf '# demo\n\nDoes a thing.\n' > "$tmpS/docs/skills/demo.md"
git -C "$tmpS" add -A >/dev/null 2>&1
git -C "$tmpS" -c commit.gpgsign=false commit -qm base >/dev/null 2>&1
baseB="$(git -C "$tmpS" rev-parse --abbrev-ref HEAD)"
git -C "$tmpS" checkout -q -b f1
printf -- '---\nname: demo\ndescription: Does another thing.\n---\n\nBody line one.\n' > "$tmpS/skills/demo/SKILL.md"
git -C "$tmpS" add -A >/dev/null 2>&1
git -C "$tmpS" -c commit.gpgsign=false commit -qm change >/dev/null 2>&1
( cd "$tmpS" && bash "$ROOT/scripts/check-doc-sync.sh" --quiet >/dev/null 2>&1 ) \
  && bad "doc sync: a changed description left its reference doc behind" \
  || ok "doc sync: blocks a changed description whose reference doc did not move"

printf '# demo\n\nDoes another thing.\n' > "$tmpS/docs/skills/demo.md"
git -C "$tmpS" add -A >/dev/null 2>&1
git -C "$tmpS" -c commit.gpgsign=false commit -qm docs >/dev/null 2>&1
check "doc sync: passes once the reference doc moves too" 0 \
  sh -c "cd '$tmpS' && bash '$ROOT/scripts/check-doc-sync.sh' --quiet"

# A typo fix must be silent, or the gate gets disabled within a week.
git -C "$tmpS" checkout -q "$baseB" && git -C "$tmpS" checkout -q -b f2
printf -- '---\nname: demo\ndescription: Does a thing.\n---\n\nBody line 1.\n' > "$tmpS/skills/demo/SKILL.md"
git -C "$tmpS" add -A >/dev/null 2>&1
git -C "$tmpS" -c commit.gpgsign=false commit -qm typo >/dev/null 2>&1
check "doc sync: silent on a typo fix" 0 \
  sh -c "cd '$tmpS' && bash '$ROOT/scripts/check-doc-sync.sh' --quiet"

# A substantive body change warns, and warning means exit 0.
for i in 1 2 3 4 5 6 7 8; do printf 'New behaviour line %d.\n' "$i" >> "$tmpS/skills/demo/SKILL.md"; done
git -C "$tmpS" add -A >/dev/null 2>&1
git -C "$tmpS" -c commit.gpgsign=false commit -qm body >/dev/null 2>&1
out="$( cd "$tmpS" && bash "$ROOT/scripts/check-doc-sync.sh" 2>&1 )"; rc=$?
case "$out" in
  *"did not change with it"*) [ "$rc" -eq 0 ] \
    && ok "doc sync: warns without blocking on a substantive body change" \
    || bad "doc sync: blocked a body change it should only warn about" ;;
  *) bad "doc sync: missed a substantive body change" ;;
esac
rm -rf "$tmpS"


# ---- issue #42: adopt fetches, so it never forks from a stale remote-tracking ref ----------
# The failure this reproduces cost a manual rebase per repository: career-builder's 0.3.9
# adoption forked from a `main` that was 32 seconds out of date and arrived CONFLICTING,
# because the commit it missed had moved `.claude/toolkit.lock`, which every adoption does.
tmpF="$(mktemp -d)"
git init -q --bare "$tmpF/origin.git"
git clone -q "$tmpF/origin.git" "$tmpF/seed" 2>/dev/null
git -C "$tmpF/seed" config user.email f@example.invalid; git -C "$tmpF/seed" config user.name f
mkdir -p "$tmpF/seed/.claude"
printf 'version: 1\n' > "$tmpF/seed/.claude/profile.yaml"
printf 'version: "0.3.9"\n' > "$tmpF/seed/.claude/toolkit.lock"
printf 'x\n' > "$tmpF/seed/README.md"
git -C "$tmpF/seed" add -A >/dev/null 2>&1
git -C "$tmpF/seed" -c commit.gpgsign=false commit -qm base >/dev/null 2>&1
git -C "$tmpF/seed" push -q origin HEAD:main 2>/dev/null

# The consuming repository clones, then falls behind: someone else lands a lockfile change.
git clone -q "$tmpF/origin.git" "$tmpF/work" 2>/dev/null
git -C "$tmpF/work" config user.email f@example.invalid; git -C "$tmpF/work" config user.name f
stale="$(git -C "$tmpF/work" rev-parse origin/main)"
printf 'version: "0.4.1"\n' > "$tmpF/seed/.claude/toolkit.lock"
git -C "$tmpF/seed" add -A >/dev/null 2>&1
git -C "$tmpF/seed" -c commit.gpgsign=false commit -qm "refresh to 0.4.1" >/dev/null 2>&1
git -C "$tmpF/seed" push -q origin HEAD:main 2>/dev/null
fresh="$(git -C "$tmpF/seed" rev-parse HEAD)"

[ "$stale" != "$fresh" ] \
  && ok "fixture: the consuming repository's origin/main is genuinely stale" \
  || bad "fixture did not reproduce a stale remote-tracking ref"

mkdir -p "$tmpF/cfg/config"
printf '{"repos":{"%s":{"tier":"private"}},"exempt":[]}\n' "$tmpF/work" > "$tmpF/cfg/config/gitops-tiers.json"
CLAUDE_CONFIG_HOME="$tmpF/cfg" bash "$ROOT/bin/sct" adopt "$tmpF/work" --force --profile gates >/dev/null 2>&1 || true
adopted_branch="$(git -C "$tmpF/work" for-each-ref --format='%(refname:short)' refs/heads \
                  | grep '^chore/adopt-toolkit-' | head -1)"
if [ -n "$adopted_branch" ]; then
  base="$(git -C "$tmpF/work" rev-parse "$adopted_branch^" 2>/dev/null)"
  [ "$base" = "$fresh" ] \
    && ok "adopt forks from the fetched tip, not the stale ref" \
    || bad "adopt forked from $(git -C "$tmpF/work" rev-parse --short "${base:-HEAD}"), not the fresh tip"
else
  bad "adopt created no adoption branch, so the stale-ref assertion proved nothing"
fi
rm -rf "$tmpF"

# ---- issue #40: the commit message describes the diff, not the kind of run ------------------
# A refresh claiming to add a profile it never opened writes false history into every
# repository the toolkit installs itself into, once per upgrade.
tmpM="$(mktemp -d)"; git -C "$tmpM" init -q -b main 2>/dev/null || git -C "$tmpM" init -q
git -C "$tmpM" config user.email f@example.invalid; git -C "$tmpM" config user.name f
mkdir -p "$tmpM/.claude"
printf 'version: 1\n' > "$tmpM/.claude/profile.yaml"
printf 'version: "0.3.9"\n' > "$tmpM/.claude/toolkit.lock"
git -C "$tmpM" add -A >/dev/null 2>&1
git -C "$tmpM" -c commit.gpgsign=false commit -qm base >/dev/null 2>&1

printf 'version: "0.5.2"\n' > "$tmpM/.claude/toolkit.lock"
git -C "$tmpM" add -A >/dev/null 2>&1
msg="$(bash "$ROOT/scripts/adopt-message.sh" "$tmpM" gates 0.5.2)"
case "$msg" in
  *"refresh salvadorcloud-ai-toolkit to 0.5.2"*) ok "refresh commit says refresh" ;;
  *) bad "a refresh was described as a first adoption" ;;
esac
case "$msg" in
  *"Adds .claude/profile.yaml"*) bad "a refresh claims to add a profile it never opened" ;;
  *) ok "refresh commit does not claim to add the profile" ;;
esac
case "$msg" in
  *"from 0.3.9 to 0.5.2"*) ok "refresh commit names the version it moves from" ;;
  *) bad "refresh commit did not read the previous version from the ref" ;;
esac

# A genuine first adoption must still get the first-adoption message.
tmpN="$(mktemp -d)"; git -C "$tmpN" init -q -b main 2>/dev/null || git -C "$tmpN" init -q
git -C "$tmpN" config user.email f@example.invalid; git -C "$tmpN" config user.name f
printf 'x\n' > "$tmpN/README.md"; git -C "$tmpN" add -A >/dev/null 2>&1
git -C "$tmpN" -c commit.gpgsign=false commit -qm base >/dev/null 2>&1
mkdir -p "$tmpN/.claude"; printf 'version: 1\n' > "$tmpN/.claude/profile.yaml"
printf 'version: "0.5.2"\n' > "$tmpN/.claude/toolkit.lock"
git -C "$tmpN" add -A >/dev/null 2>&1
case "$(bash "$ROOT/scripts/adopt-message.sh" "$tmpN" gates 0.5.2)" in
  *"adopt salvadorcloud-ai-toolkit 0.5.2"*"Adds .claude/profile.yaml"*)
    ok "a first adoption still says adopt, and says what it adds" ;;
  *) bad "a first adoption lost its message" ;;
esac
rm -rf "$tmpM" "$tmpN"


# ---- G63: a 404 from the forge means two different things -----------------------------------
# identity-guard binds the account to THIS repository. A gh command can name any repository, and
# GitHub answers "you cannot see it" and "it does not exist" with the same 404 on purpose. Every
# caller writing `|| true` therefore reads a wrong account as an absent repository (TK-082).
printf '\ndependency declarations\n'
check "requires: this repository's declarations hold" 0 in_repo bash "$ROOT/scripts/check-requires.sh" --quiet
# Every direction the gate claims to judge, on fixtures, because a gate trusted without being
# tested is the vendored-copy problem again: it looks installed and behaves differently.
tmpQ="$(mktemp -d)"; mkdir -p "$tmpQ/skills/sc-thing" "$tmpQ/agents" "$tmpQ/config"
git -C "$tmpQ" init -q
printf 'x\n' > "$tmpQ/config/real-toolkit-file.md"
# %b, not %s: printf expands escapes in the FORMAT string, so a \n inside a substituted argument
# stays a literal backslash-n and the whole front matter lands on one line. The gate then sees no
# `requires:` block and every assertion below passes vacuously.
mk_skill() { printf -- '---\nname: sc-thing\ndescription: t\n%b---\n\n# t\n\n%b\n' "$1" "${2:-}" > "$tmpQ/skills/sc-thing/SKILL.md"; }
mk_agent() { printf -- '---\nname: sc-thing-agent\ndescription: t\n%b---\n\n# t\n' "$1" > "$tmpQ/agents/sc-thing-agent.md"; }
run_q() { ( cd "$tmpQ" && python3 "$ROOT/scripts/check-requires.py" "$tmpQ" 0 2>&1 ); }

mk_skill "requires:\n  agents: [sc-thing-agent]\n"; mk_agent "requires:\n  commands: [git]\n"
grep -q "1 finding" <<<"$(run_q)" && bad "a valid pair was a finding" \
  || ok "requires: a declaration naming a real agent passes"

mk_skill "requires:\n  agents: [sc-not-here]\n"
grep -q "not an agent here" <<<"$(run_q)" && ok "requires: names an agent that does not exist" \
  || bad "a dangling agent reference passed"

mk_skill "requires:\n  toolkit:\n    - config/gone.md\n"
grep -q "does not exist here" <<<"$(run_q)" && ok "requires: a toolkit path must exist" \
  || bad "a dangling toolkit path passed"

# The inverse check, which is the one that protects an import: a path the toolkit SHIPS is not
# one operator's data, and mislabelling it would tell an importer the wrong thing about what
# can travel.
mk_skill "requires:\n  instance:\n    - config/real-toolkit-file.md\n"
grep -q "declare it under toolkit" <<<"$(run_q)" \
  && ok "requires: a shipped path declared as instance data is caught" \
  || bad "the inverse instance check did not fire"

mk_skill "requires:\n  nonsense: [x]\n"
grep -q "not a declared key" <<<"$(run_q)" && ok "requires: an unknown key is a finding" \
  || bad "an unknown key passed"

# An agent cannot invoke a skill or spawn an agent, so declaring either is a claim it cannot back.
mk_skill "requires:\n  agents: [sc-thing-agent]\n"
mk_agent "requires:\n  skills: [sc-thing]\n"
grep -q "an agent cannot invoke a skill" <<<"$(run_q)" \
  && ok "requires: an agent claiming to invoke a skill is a finding" \
  || bad "an agent was allowed to declare a skill dependency"

# Completeness warns, never blocks, and only for skills.
mk_agent ""
mk_skill "requires:\n  agents: []\n" "This mentions sc-thing-agent in passing."
out_q="$(run_q)"; rc_q=0; ( cd "$tmpQ" && python3 "$ROOT/scripts/check-requires.py" "$tmpQ" 0 >/dev/null 2>&1 ) || rc_q=$?
grep -q "say which it is" <<<"$out_q" && [ "$rc_q" -eq 1 ] \
  && ok "requires: an unjudged mention blocks now that coverage is complete" \
  || bad "completeness did not block (exit $rc_q)"

# A tool with no declaration at all blocks too, which is only safe because all 65 declare: a gate
# that fails on every pre-existing file gets switched off before it can be satisfied.
mk_skill ""; mk_agent ""
grep -q "no requires: block" <<<"$(run_q)" \
  && ok "requires: a tool that declares nothing is a finding" \
  || bad "an undeclared tool passed"

# mentions_only records that a name was READ and judged a cross-reference, which is what lets the
# completeness pass reach zero and eventually block. It is verified both ways.
mk_skill "requires:\n  mentions_only: [sc-thing-agent]\n" "This mentions sc-thing-agent in passing."
grep -q "does not declare it" <<<"$(run_q)" \
  && bad "a judged cross-reference still warned" || ok "requires: mentions_only silences the warning"

mk_skill "requires:\n  mentions_only: [sc-deleted-tool]\n"
grep -q "no longer exists here" <<<"$(run_q)" \
  && ok "requires: a cross-reference to a deleted tool is caught" \
  || bad "a stale cross-reference passed"

mk_skill "requires:\n  agents: [sc-thing-agent]\n  mentions_only: [sc-thing-agent]\n"
grep -q "both as a dependency and as mentions_only" <<<"$(run_q)" \
  && ok "requires: a name cannot be both a dependency and a mention" \
  || bad "a contradictory declaration passed"
rm -rf "$tmpQ"

printf '\nremote-tracking refs are a cache\n'
# TK-097 again, one level out, and it bit within hours of the gates column shipping: a repository
# was reported `hooks only` while its default branch already carried a workflow this machine had
# not fetched. `origin/main` answers "what did this machine last download", not "what does the
# repository say". So the age of the cache is reported, and refreshing it is explicit.
tmpR2="$(mktemp -d)"; mkdir -p "$tmpR2/cfg/config"
git init -q --bare "$tmpR2/remote.git" 2>/dev/null
git clone -q "$tmpR2/remote.git" "$tmpR2/seed" 2>/dev/null
git -C "$tmpR2/seed" config user.email f@example.invalid; git -C "$tmpR2/seed" config user.name f
mkdir -p "$tmpR2/seed/.claude"
printf 'version: 1\n' > "$tmpR2/seed/.claude/profile.yaml"
printf 'version: "%s"\n' "$(bash "$ROOT/bin/sct" version)" > "$tmpR2/seed/.claude/toolkit.lock"
git -C "$tmpR2/seed" add -A >/dev/null 2>&1
git -C "$tmpR2/seed" -c commit.gpgsign=false commit -qm adopt >/dev/null 2>&1
git -C "$tmpR2/seed" push -q origin HEAD:main 2>/dev/null
# The repository under audit clones at that point, so its origin/main is correct for now.
git clone -q "$tmpR2/remote.git" "$tmpR2/work" 2>/dev/null
# Someone else adds CI that runs the vendored gates, and pushes. This checkout is not told.
mkdir -p "$tmpR2/seed/.github/workflows"
printf 'jobs: { g: { steps: [ { run: bash .claude/toolkit/scripts/check-style.sh } ] } }\n' \
  > "$tmpR2/seed/.github/workflows/ci.yml"
git -C "$tmpR2/seed" add -A >/dev/null 2>&1
git -C "$tmpR2/seed" -c commit.gpgsign=false commit -qm ci >/dev/null 2>&1
git -C "$tmpR2/seed" push -q origin HEAD:main 2>/dev/null
printf '{"repos":{"%s":{"tier":"private"}},"exempt":[]}\n' "$tmpR2/work" > "$tmpR2/cfg/config/gitops-tiers.json"

outR="$(CLAUDE_CONFIG_HOME="$tmpR2/cfg" in_repo bash "$ROOT/bin/sct" audit --all 2>&1)"
grep -q "Read from cached refs" <<<"$outR" \
  && ok "an unrefreshed audit says the picture came from a cache" \
  || bad "a cached reading was presented without qualification"
grep -qE 'work .*hooks only' <<<"$outR" \
  && ok "the stale answer is what the cache actually holds" || bad "unexpected cached state: $outR"

outR="$(CLAUDE_CONFIG_HOME="$tmpR2/cfg" in_repo bash "$ROOT/bin/sct" audit --all --fetch 2>&1)"
grep -qE 'work .*ci gates' <<<"$outR" \
  && ok "--fetch reads the repository and corrects the answer" \
  || bad "--fetch did not refresh the reading: $outR"
grep -q "Read from cached refs" <<<"$outR" \
  && bad "the cache qualifier spoke after a live fetch" || ok "silent about staleness once refreshed"
grep -q "Read-only. Nothing changed" <<<"$outR" \
  && bad "claimed read-only after writing remote-tracking refs" \
  || ok "--fetch does not claim to have changed nothing"
rm -rf "$tmpR2"

printf '\ncheckout versus repository\n'
# TK-097: TK-083 fixed the MISSING-lockfile case; a present but out-of-date one was still taken
# at face value. Immediately after the fleet refresh landed, `update --all` reported "7 stale"
# while every default branch pinned the newest release: the checkouts were un-pulled and the
# command was describing this machine, not the fleet. Both are facts, so both get reported.
# "Current" is the newest release, not VERSION (TK-126): VERSION leads the tag while a release
# is prepared and untagged, and nothing can be updated to a version nobody can fetch.
cur_v="$(bash -c ". '$ROOT/lib/common.sh'; sct_latest_release")"; cur_v="${cur_v#v}"
mk_pinned() { # name, default-branch pin, checkout pin ("" = remove the lockfile)
  local d="$tmpV2/repos/$1"; mkdir -p "$d/.claude"
  git -C "$d" init -q -b main 2>/dev/null || git -C "$d" init -q
  git -C "$d" config user.email f@example.invalid; git -C "$d" config user.name f
  printf 'version: 1\n' > "$d/.claude/profile.yaml"
  printf 'version: "%s"\n' "$2" > "$d/.claude/toolkit.lock"
  git -C "$d" add -A >/dev/null 2>&1
  git -C "$d" -c commit.gpgsign=false commit -qm adopt >/dev/null 2>&1
  git -C "$d" switch -q -c work
  if [ -n "$3" ]; then printf 'version: "%s"\n' "$3" > "$d/.claude/toolkit.lock"
  else git -C "$d" rm -rq .claude >/dev/null 2>&1; fi
  git -C "$d" add -A >/dev/null 2>&1
  git -C "$d" -c commit.gpgsign=false commit -qm work >/dev/null 2>&1
}
tmpV2="$(mktemp -d)"; mkdir -p "$tmpV2/cfg/config"
mk_pinned unpulled "$cur_v" "0.0.1"
cat > "$tmpV2/cfg/config/gitops-tiers.json" <<JSON
{"repos":{"$tmpV2/repos/unpulled":{"tier":"private"}},"exempt":[]}
JSON
outV="$(CLAUDE_CONFIG_HOME="$tmpV2/cfg" in_repo bash "$ROOT/bin/sct" update --all 2>&1)"
grep -q "checked 1 repositories, 0 stale" <<<"$outV" \
  && ok "an un-pulled checkout does not make its repository stale" \
  || bad "an un-pulled checkout was counted as fleet staleness: $outV"
grep -q "checkout 0.0.1 behind the repository" <<<"$outV" \
  && ok "the un-pulled checkout is reported as its own state" || bad "divergence not reported"
rm -rf "$tmpV2"

# The other direction: a local upgrade that has not landed. The repository IS stale, and the
# checkout being ahead is the legitimate case that must not read as absent.
tmpV2="$(mktemp -d)"; mkdir -p "$tmpV2/cfg/config"
mk_pinned upgrading "0.0.1" "$cur_v"
cat > "$tmpV2/cfg/config/gitops-tiers.json" <<JSON
{"repos":{"$tmpV2/repos/upgrading":{"tier":"private"}},"exempt":[]}
JSON
outV="$(CLAUDE_CONFIG_HOME="$tmpV2/cfg" in_repo bash "$ROOT/bin/sct" update --all 2>&1)"
grep -q "0.0.1 -> $cur_v" <<<"$outV" \
  && ok "staleness is read from the repository, not from the upgraded checkout" \
  || bad "a local upgrade in progress hid the repository's staleness: $outV"
grep -q "ahead of the repository" <<<"$outV" \
  && ok "a checkout ahead of its repository is named as such" || bad "direction not distinguished"
rm -rf "$tmpV2"

# Silent when clean, and no divergence for the ordinary feature-branch case TK-083 handles: a
# checkout with no lockfile at all is not a disagreement, and flagging it would be noise (G26).
tmpV2="$(mktemp -d)"; mkdir -p "$tmpV2/cfg/config"
mk_pinned onbranch "$cur_v" ""
cat > "$tmpV2/cfg/config/gitops-tiers.json" <<JSON
{"repos":{"$tmpV2/repos/onbranch":{"tier":"private"}},"exempt":[]}
JSON
outV="$(CLAUDE_CONFIG_HOME="$tmpV2/cfg" in_repo bash "$ROOT/bin/sct" update --all 2>&1)"
grep -q "checkout" <<<"$outV" \
  && bad "a checkout with no lockfile was reported as a divergence" \
  || ok "a checkout with no lockfile is not a divergence"
rm -rf "$tmpV2"

printf '\ngate execution coverage\n'
# TK-095: adoption vendors the gates; it does not run them. `audit --all` measured adoption and
# stopped, so a repository whose gates only ever fire from a local hook read as covered. Three
# states, because "has CI" and "runs the vendored gates" are different claims: collapsing them
# is the false confidence this exists to remove.
tmpG="$(mktemp -d)"; mkdir -p "$tmpG/cfg/config"
mk_repo() { # name, workflow-content ("" for none)
  local d="$tmpG/repos/$1"; mkdir -p "$d/.claude"
  git -C "$d" init -q -b main 2>/dev/null || git -C "$d" init -q
  git -C "$d" config user.email f@example.invalid; git -C "$d" config user.name f
  printf 'version: 1\n' > "$d/.claude/profile.yaml"
  printf 'version: "%s"\n' "$(bash "$ROOT/bin/sct" version)" > "$d/.claude/toolkit.lock"
  if [ -n "$2" ]; then mkdir -p "$d/.github/workflows"; printf '%s\n' "$2" > "$d/.github/workflows/ci.yml"; fi
  git -C "$d" add -A >/dev/null 2>&1
  git -C "$d" -c commit.gpgsign=false commit -qm adopt >/dev/null 2>&1
}
mk_repo gated  'jobs: { g: { steps: [ { run: bash .claude/toolkit/scripts/check-style.sh } ] } }'
mk_repo other  'jobs: { g: { steps: [ { run: npm test } ] } }'
mk_repo noci   ''
cat > "$tmpG/cfg/config/gitops-tiers.json" <<JSON
{"repos":{"$tmpG/repos/gated":{"tier":"private"},"$tmpG/repos/other":{"tier":"private"},"$tmpG/repos/noci":{"tier":"private"}},"exempt":[]}
JSON
outG="$(CLAUDE_CONFIG_HOME="$tmpG/cfg" in_repo bash "$ROOT/bin/sct" audit --all 2>&1)"
grep -qE 'gated .*ci gates' <<<"$outG"   && ok "a workflow invoking the vendored gates reads as 'ci gates'" \
  || bad "did not detect a workflow running the vendored gates"
grep -qE 'other .*ci other' <<<"$outG"   && ok "CI that never invokes the gates is not counted as gated" \
  || bad "bespoke CI was mistaken for gate coverage"
grep -qE 'noci .*hooks only' <<<"$outG"  && ok "no workflows at all reads as 'hooks only'" \
  || bad "a repository with no CI was not reported as hooks-only"
grep -q "never run the vendored gates off this machine" <<<"$outG" \
  && ok "the gap is stated, not left for the reader to infer" || bad "no summary of the ungated repositories"
# Silent when clean (G26): with every repository gated, the advisory must not speak.
cat > "$tmpG/cfg/config/gitops-tiers.json" <<JSON
{"repos":{"$tmpG/repos/gated":{"tier":"private"}},"exempt":[]}
JSON
outG="$(CLAUDE_CONFIG_HOME="$tmpG/cfg" in_repo bash "$ROOT/bin/sct" audit --all 2>&1)"
grep -q "never run the vendored gates" <<<"$outG" \
  && bad "the advisory spoke when every repository was gated" || ok "silent when every adopted repository is gated"
rm -rf "$tmpG"

printf '\nforge account pinning\n'
# TK-105: the token LOOKUP must not be decided by a credential already in the environment. The
# stub answers `auth token` differently depending on whether GH_TOKEN reached it, so the
# assertion fails if the lookup inherits one. This is a property of the helper, not of whichever
# precedence rule the installed gh happens to apply today, and it is the ambiguity that made an
# earlier reading of this helper unsettleable after the fact.
tmpA="$(mktemp -d)"
cat > "$tmpA/gh" <<'STUB'
#!/bin/sh
case "$1 $2 $3" in
  "auth token --user")
    # An inherited credential must not reach here. If it did, say so loudly in the answer.
    [ -n "$GH_TOKEN" ] && { echo "leaked-ambient"; exit 0; }
    echo "tok-$4"; exit 0 ;;
esac
[ "$1 $2" = "api user" ] && { echo "${GH_TOKEN#tok-}"; exit 0; }
exit 1
STUB
chmod +x "$tmpA/gh"
outA="$(PATH="$tmpA:/usr/bin:/bin" GH_TOKEN="tok-someone-else" bash -c ". '$ROOT/lib/common.sh'; sct_gh_as alpha api user" 2>/dev/null)"
[ "$outA" = "alpha" ] && ok "the pin lookup ignores a credential already in the environment" \
  || bad "an ambient credential reached the lookup (got '$outA')"
# And the verified pin still resolves normally with nothing ambient.
outA="$(PATH="$tmpA:/usr/bin:/bin" bash -c ". '$ROOT/lib/common.sh'; sct_gh_as beta api user" 2>/dev/null)"
[ "$outA" = "beta" ] && ok "a clean environment pins to the named account" \
  || bad "the clean path did not pin (got '$outA')"
rm -rf "$tmpA"

# TK-094: a `gh` call that names a repository must not depend on which account is globally
# active. Both directions matter: it must PIN when a token for the named account exists, and it
# must still RUN when one does not, because a missing convenience is not a reason to block (G44).
tmpP="$(mktemp -d)"
cat > "$tmpP/gh" <<'STUB'
#!/bin/sh
if [ "$1 $2 $3" = "auth token --user" ]; then
  [ "$4" = "alpha" ] && { echo tok-alpha; exit 0; }
  exit 1
fi
if [ "$1 $2" = "repo view" ]; then
  # The active account cannot see it; the pinned one can.
  [ -n "$GH_TOKEN" ] && { echo PRIVATE; exit 0; }
  exit 1
fi
exit 1
STUB
chmod +x "$tmpP/gh"
outP="$(PATH="$tmpP:/usr/bin:/bin" bash -c ". '$ROOT/lib/common.sh'; sct_gh_as alpha repo view org/repo" 2>/dev/null)"
[ "$outP" = "PRIVATE" ] && ok "pins gh to the named account, not the active one" \
  || bad "the call was not pinned (got '$outP')"
# No token for that account: fall back to a bare call rather than inventing one. Here the bare
# call fails, so the proof is that nothing was fabricated and the failure is passed through.
outP="$(PATH="$tmpP:/usr/bin:/bin" bash -c ". '$ROOT/lib/common.sh'; sct_gh_as ghost repo view org/repo" 2>/dev/null)"; rcP=$?
[ -z "$outP" ] && [ "$rcP" -ne 0 ] && ok "an unknown account does not borrow another account's token" \
  || bad "an unknown account produced '$outP' (exit $rcP)"
# The degraded path still runs: no stored token anywhere, and the bare call answers.
cat > "$tmpP/gh" <<'STUB'
#!/bin/sh
[ "$1 $2" = "auth token" ] && exit 1
[ "$1 $2" = "repo view" ] && { echo PUBLIC; exit 0; }
exit 1
STUB
outP="$(PATH="$tmpP:/usr/bin:/bin" bash -c ". '$ROOT/lib/common.sh'; sct_gh_as alpha repo view org/repo" 2>/dev/null)"
[ "$outP" = "PUBLIC" ] && ok "with no stored token it degrades to a bare call, it does not block" \
  || bad "the degraded path blocked instead of falling back (got '$outP')"
# gh absent is 127, so a caller can tell "cannot ask" from "asked and got nothing". The PATH
# holds ONLY the empty directory: keeping /usr/bin on it asserted a property of the machine
# rather than of the code, and passed here while finding a real gh on the CI runner.
tmpPe="$(mktemp -d)"
PATH="$tmpPe" bash -c ". '$ROOT/lib/common.sh'; sct_gh_as alpha repo view org/repo" >/dev/null 2>&1; rcP=$?
[ "$rcP" -eq 127 ] && ok "reports 127 when gh is absent rather than a forge answer" \
  || bad "gh absent reported exit $rcP"
rm -rf "$tmpP" "$tmpPe"

printf '\nforge visibility\n'
in_repo bash "$ROOT/scripts/forge-visibility.sh" 2>/dev/null >/dev/null && \
  bad "accepted a missing slug" || ok "forge visibility: refuses a missing owner/name"
in_repo bash "$ROOT/scripts/forge-visibility.sh" notaslug 2>/dev/null >/dev/null && \
  bad "accepted a malformed slug" || ok "forge visibility: refuses a malformed slug"

# The three answers must stay distinguishable by exit status alone, since callers branch on it.
# Without gh there is no answer to give, and saying so beats guessing (G44).
tmpV="$(mktemp -d)"; printf '#!/bin/sh\nexit 127\n' > "$tmpV/gh"; chmod +x "$tmpV/gh"
out="$(PATH="$tmpV:/usr/bin:/bin" bash "$ROOT/scripts/forge-visibility.sh" o/n --quiet 2>/dev/null)"; rc=$?
case "$out" in
  cannot-check*) [ "$rc" -eq 2 ] && ok "forge visibility: reports cannot-check when gh is unusable" \
                   || bad "cannot-check did not exit 2" ;;
  *) bad "with gh unusable it answered '$out' instead of cannot-check" ;;
esac
rm -rf "$tmpV"

# A stub standing in for the forge: the target is invisible to the active account and visible to
# another. This is the case that must never read as 'absent'.
tmpW="$(mktemp -d)"
cat > "$tmpW/gh" <<'STUB'
#!/bin/sh
case "$1 $2" in
  "auth status") printf 'Logged in to github.com account alpha\n  - Active account: true\nLogged in to github.com account beta\n  - Active account: false\n'; exit 0 ;;
  "auth token") if [ "$3" = "--user" ]; then echo "tok-$4"; else echo "tok-alpha"; fi; exit 0 ;;
esac
if [ "$1" = "api" ]; then
  [ -n "$GH_TOKEN" ] && exit 0   # the other account can see it
  exit 1                          # the active one cannot
fi
exit 1
STUB
chmod +x "$tmpW/gh"
out="$(PATH="$tmpW:/usr/bin:/bin" bash "$ROOT/scripts/forge-visibility.sh" org/repo --quiet 2>/dev/null)"; rc=$?
case "$out" in
  "wrong-account beta") [ "$rc" -eq 1 ] \
    && ok "forge visibility: names the account that can see it, and does not say absent" \
    || bad "wrong-account did not exit 1" ;;
  *) bad "a wrong active account was reported as '$out'" ;;
esac

# ACCOUNTS THAT SHARE ONE CREDENTIAL (TK-104). `gh auth token --user` returns a label's token, and
# where the accounts share a keyring slot it returns the SAME token for every one of them. The
# probe loop then re-runs the call that already failed and reads its failure as absence, which is
# the confidently-wrong 404 this script exists to abolish. It must say it cannot tell instead.
cat > "$tmpW/gh" <<'STUB'
#!/bin/sh
case "$1 $2" in
  "auth status") printf 'Logged in to github.com account alpha\n  - Active account: true\nLogged in to github.com account beta\n  - Active account: false\n'; exit 0 ;;
  "auth token") echo "one-shared-token"; exit 0 ;;
esac
exit 1
STUB
chmod +x "$tmpW/gh"
out="$(PATH="$tmpW:/usr/bin:/bin" bash "$ROOT/scripts/forge-visibility.sh" org/repo --quiet 2>/dev/null)"; rc=$?
case "$out" in
  "cannot-check shared-token") [ "$rc" -eq 2 ] \
    && ok "forge visibility: indistinguishable accounts cannot-check, they do not read as absent" \
    || bad "cannot-check shared-token did not exit 2" ;;
  *) bad "accounts sharing one token were reported as '$out'" ;;
esac

# Visible to nobody stays 'unknown', never 'wrong-account': the gate must not invent an account.
cat > "$tmpW/gh" <<'STUB'
#!/bin/sh
case "$1 $2" in
  "auth status") printf 'Logged in to github.com account alpha\n  - Active account: true\nLogged in to github.com account beta\n  - Active account: false\n'; exit 0 ;;
  "auth token") if [ "$3" = "--user" ]; then echo "tok-$4"; else echo "tok-alpha"; fi; exit 0 ;;
esac
exit 1
STUB
out="$(PATH="$tmpW:/usr/bin:/bin" bash "$ROOT/scripts/forge-visibility.sh" org/repo --quiet 2>/dev/null)"; rc=$?
case "$out" in
  unknown) [ "$rc" -eq 2 ] && ok "forge visibility: invisible everywhere stays 'unknown'" \
             || bad "unknown did not exit 2" ;;
  *) bad "invisible everywhere was reported as '$out'" ;;
esac
rm -rf "$tmpW"

check "sct forge is a real subcommand" 0 bash -c "cd '$(mktemp -d)' && grep -q . <<<\"\$(bash '$ROOT/bin/sct' forge 2>&1)\""


# ---- the fleet sweep is reachable by name, and reads every argument -------------------------
# The sweep is the scheduled entry point (TK-008), and a schedule that names a checkout
# directory stops working the moment the checkout moves. `sct sweep` exists so the crontab names
# the tool. The refusals matter more than the alias: the script tested only $1 against
# --prepare, so `--prepear` reported, prepared nothing, and exited 0 -- a silent no-op that a
# scheduled job nobody reads cannot be distinguished from a clean fleet.
printf '\nfleet sweep: the sct entry point\n'
sweep_dir="$(mktemp -d)"
check "sct sweep is a real subcommand" 0 \
  bash -c "cd '$sweep_dir' && grep -q -- --prepare <<<\"\$(bash '$ROOT/bin/sct' sweep --help)\""
check "sct sweep refuses a mistyped flag rather than reporting" 2 \
  sh -c "cd '$sweep_dir' && bash '$ROOT/bin/sct' sweep --prepear"
check "sct sweep refuses a positional argument" 2 \
  sh -c "cd '$sweep_dir' && bash '$ROOT/bin/sct' sweep somewhere"
check "fleet-sweep.sh itself refuses an unknown argument" 2 \
  sh -c "cd '$sweep_dir' && bash '$ROOT/scripts/fleet-sweep.sh' --prepear"
check "fleet-sweep.sh reads arguments past the first" 2 \
  sh -c "cd '$sweep_dir' && bash '$ROOT/scripts/fleet-sweep.sh' --prepare --prepear"
# Zero-config: with no instance overlay the sweep says what is missing and changes nothing.
out="$(cd "$sweep_dir" && CLAUDE_CONFIG_HOME="$sweep_dir/none" bash "$ROOT/bin/sct" sweep 2>&1)"; rc=$?
case "$out" in
  *"no repository registry"*) [ "$rc" -eq 1 ] && ok "sct sweep names the missing registry instead of crashing" \
                                || bad "sweep without a registry exited $rc, expected 1" ;;
  *) bad "sweep without a registry said: $out" ;;
esac
rm -rf "$sweep_dir"

# The usage text must list it, or a command nobody can find is a command nobody runs.
out_help="$(bash "$ROOT/bin/sct" --help)" && grep -q '^  sweep ' <<<"$out_help" \
  && ok "sct --help lists sweep" \
  || bad "sct --help does not list sweep"


# ---- TK-083: `update --all` reads the repository, not the checked-out branch ---------------
# A repository adopted on its default branch, with the checkout sitting on an older feature
# branch, is adopted. Reading the working tree reported it as never adopted, so a refresh sweep
# would skip exactly the repositories it exists to update. `sct audit` learned this at TK-048.
tmpU="$(mktemp -d)"; mkdir -p "$tmpU/cfg/config" "$tmpU/repos/r"
git -C "$tmpU/repos/r" init -q -b main 2>/dev/null || git -C "$tmpU/repos/r" init -q
git -C "$tmpU/repos/r" config user.email f@example.invalid
git -C "$tmpU/repos/r" config user.name f
mkdir -p "$tmpU/repos/r/.claude"
printf 'version: 1\n' > "$tmpU/repos/r/.claude/profile.yaml"
printf 'version: "0.0.1"\n' > "$tmpU/repos/r/.claude/toolkit.lock"
git -C "$tmpU/repos/r" add -A >/dev/null 2>&1
git -C "$tmpU/repos/r" -c commit.gpgsign=false commit -qm adopt >/dev/null 2>&1
# Someone is on a branch that predates the adoption.
git -C "$tmpU/repos/r" switch -q -c older
git -C "$tmpU/repos/r" rm -rq .claude >/dev/null 2>&1
git -C "$tmpU/repos/r" -c commit.gpgsign=false commit -qm work >/dev/null 2>&1
printf '{"repos":{"%s":{"tier":"private"}},"exempt":[]}\n' "$tmpU/repos/r" > "$tmpU/cfg/config/gitops-tiers.json"
outU="$(CLAUDE_CONFIG_HOME="$tmpU/cfg" in_repo bash "$ROOT/bin/sct" update --all 2>&1)"
case "$outU" in
  *"not adopted"*) bad "update --all called an adopted repository unadopted from its branch" ;;
  *"0.0.1 -> "*)   ok "update --all reads adoption from the default branch, not the checkout" ;;
  *)               bad "update --all reported neither staleness nor adoption: $outU" ;;
esac
rm -rf "$tmpU"


# ---- TK-084: exemption is a recorded decision, never a location ----------------------------
# A blanket `*/personal/*` case exempted anything placed in that directory without a decision
# being taken, and overrode a registry entry that explicitly tiered such a repository `private`.
tmpX="$(mktemp -d)"; mkdir -p "$tmpX/cfg/config" "$tmpX/projects/personal/tiered" "$tmpX/projects/personal/listed"
for r in tiered listed; do
  git -C "$tmpX/projects/personal/$r" init -q -b main 2>/dev/null || git -C "$tmpX/projects/personal/$r" init -q
  git -C "$tmpX/projects/personal/$r" config user.email f@example.invalid
  git -C "$tmpX/projects/personal/$r" config user.name f
  printf 'x\n' > "$tmpX/projects/personal/$r/README.md"
  git -C "$tmpX/projects/personal/$r" add -A >/dev/null 2>&1
  git -C "$tmpX/projects/personal/$r" -c commit.gpgsign=false commit -qm base >/dev/null 2>&1
done
# One is exempt because the registry SAYS so; the other only lives under personal/.
tmpXR="$(cd "$tmpX" && pwd -P)"
cat > "$tmpX/cfg/config/gitops-tiers.json" <<JSON
{"repos":{"$tmpXR/projects/personal/tiered":{"tier":"private"}},
 "exempt":["$tmpXR/projects/personal/listed"]}
JSON
outX="$(CLAUDE_CONFIG_HOME="$tmpX/cfg" in_repo bash "$ROOT/bin/sct" adopt "$tmpX/projects/personal/tiered" --dry-run 2>&1)"
case "$outX" in
  *"skipped: exempt"*) bad "a location exempted a repository the registry tiers private" ;;
  *"would adopt"*)     ok "location alone does not exempt a repository" ;;
  *)                   bad "unexpected adopt output: $outX" ;;
esac
outX="$(CLAUDE_CONFIG_HOME="$tmpX/cfg" in_repo bash "$ROOT/bin/sct" adopt "$tmpX/projects/personal/listed" --dry-run 2>&1)"
case "$outX" in
  *"skipped: exempt"*) ok "a registry-listed exemption is still honoured" ;;
  *)                   bad "removing the location rule also lost a recorded exemption" ;;
esac
rm -rf "$tmpX"


printf '\nforge account gate (PreToolUse)\n'
# The gate that stops an unpinned `gh` running as the wrong account. Both directions: it must
# deny where the repository's declared account differs from gh's active one, and it must stay
# out of the way everywhere else -- an over-broad gate here would block every gh call on the
# machine and be switched off within the hour.
tmpFA="$(mktemp -d)"
mk_repo() { # <dir> <remote> [account]
  mkdir -p "$1/.claude"; git -C "$1" init -q 2>/dev/null
  git -C "$1" remote add origin "$2" 2>/dev/null
  [ -n "${3:-}" ] && printf 'identity:\n  account: %s\n' "$3" > "$1/.claude/profile.yaml"
}
mkdir -p "$tmpFA/gh"; printf 'github.com:\n    user: acct-active\n' > "$tmpFA/gh/hosts.yml"
mk_repo "$tmpFA/other" "git@github.com.alias:someorg/r.git" "acct-other"
mk_repo "$tmpFA/same"  "git@github.com:acct-active/r.git"   "acct-active"
mk_repo "$tmpFA/nodecl" "git@github.com:acct-active/r.git"
gate() { # <dir> <command> -> prints the decision, or "pass" when the hook stayed silent
  # A passthrough is EMPTY OUTPUT, not a JSON decision, and `jq` given empty input prints
  # nothing and exits 0 -- so the default has to be applied here, not inside the filter.
  local d
  d="$(printf '%s' "$2" | jq -Rs '{tool_name:"Bash",tool_input:{command:.}}' \
       | ( cd "$1" && GH_CONFIG_DIR="$tmpFA/gh" bash "$ROOT/hooks/gitops-via-skills.sh" 2>/dev/null ) \
       | jq -r '.hookSpecificOutput.permissionDecision // empty' 2>/dev/null || true)"
  printf '%s' "${d:-pass}"
}
[ "$(gate "$tmpFA/other" 'gh pr list')" = "deny" ] \
  && ok "denies an unpinned gh call where the declared account is not the active one" \
  || bad "an unpinned gh call ran as the wrong account"
# The invocation that most needs the pin wears an env prefix, so the matcher must see past it.
[ "$(gate "$tmpFA/other" 'SCT_VIA=sc-open-pr gh pr create --base main')" = "deny" ] \
  && ok "a skill declaring itself is still required to pin the account" \
  || bad "SCT_VIA bypassed the forge-account gate"
[ "$(gate "$tmpFA/other" 'GH_TOKEN=$(gh auth token --user acct-other) gh pr list')" = "pass" ] \
  && ok "a pinned call passes" || bad "a correctly pinned call was denied"
# `gh auth` is how the pin is minted; gating it would be circular.
[ "$(gate "$tmpFA/other" 'gh auth token --user acct-other')" = "pass" ] \
  && ok "gh auth is not gated, or the pin could never be minted" || bad "gh auth was gated"
[ "$(gate "$tmpFA/same" 'gh pr list')" = "pass" ] \
  && ok "silent when the declared account is already the active one" || bad "gated a matching account"
[ "$(gate "$tmpFA/nodecl" 'gh pr list')" = "pass" ] \
  && ok "silent where no account is declared, so adoption is never broken" || bad "gated an undeclared repository"
[ "$(gate "$tmpFA/other" 'echo "gh pr list is a read"')" = "pass" ] \
  && ok "prose mentioning gh is not an invocation" || bad "gated a mere mention of gh"
[ "$(gate "$tmpFA/other" 'git status')" = "pass" ] \
  && ok "a command with no gh in it is untouched" || bad "gated a command containing no gh"

printf '\nrepository profile placement\n'
# A machine profile belongs in your own namespace, never committed into somebody else's history.
tmpPP="$(mktemp -d)"
mk_tracked() { # <dir> <remote> <account>
  mkdir -p "$1/.claude"; git -C "$1" init -q 2>/dev/null
  git -C "$1" remote add origin "$2" 2>/dev/null
  printf 'identity:\n  account: %s\n' "$3" > "$1/.claude/profile.yaml"
  git -C "$1" add -A >/dev/null 2>&1
}
mk_tracked "$tmpPP/foreign" "git@github.com:someorg/r.git" "myacct"
mk_tracked "$tmpPP/mine"    "git@github.com:myacct/r.git"  "myacct"
# Capture, then match. Piping the guard straight into grep looks equivalent and is not: the
# guard exits 1 when it blocks, and `set -o pipefail` then fails the whole pipeline even though
# grep matched, so the assertion reads a correct block as a miss.
outPPf="$( ( cd "$tmpPP/foreign" && bash "$ROOT/hooks/identity-guard.sh" --check ) 2>&1 || true)"
outPPm="$( ( cd "$tmpPP/mine"    && bash "$ROOT/hooks/identity-guard.sh" --check ) 2>&1 || true)"
grep -q "not your namespace" <<<"$outPPf" \
  && ok "blocks a profile tracked in someone else's namespace" || bad "a profile tracked in a foreign namespace passed"
grep -q "not your namespace" <<<"$outPPm" \
  && bad "blocked a profile tracked in the operator's own namespace" || ok "a profile in your own namespace is yours to commit"

printf '\nundeclared identity on a host alias\n'
# "Nothing to verify" is an acceptable answer on a canonical host and an unacceptable one behind
# an ssh alias, because an alias exists only to select a different account.
tmpUA="$(mktemp -d)"
for c in alias:git@github.com.d9:someorg/r.git canon:git@github.com:someorg/r.git; do
  d="$tmpUA/${c%%:*}"; mkdir -p "$d"; git -C "$d" init -q 2>/dev/null
  git -C "$d" remote add origin "${c#*:}" 2>/dev/null
done
check "an undeclared identity behind a host alias is refused" 1 \
  bash -c "cd '$tmpUA/alias' && bash '$ROOT/hooks/identity-guard.sh' --check"
check "an undeclared identity on a canonical host still only warns" 0 \
  bash -c "cd '$tmpUA/canon' && bash '$ROOT/hooks/identity-guard.sh' --check"
rm -rf "$tmpFA" "$tmpPP" "$tmpUA"

printf '\nsecret linter: teaching the safe pattern is not a secret\n'
tmpSL="$(mktemp -d)"; git -C "$tmpSL" init -q
cat > "$tmpSL/x.sh" <<'SL'
SAFE_ESCAPED="run: GH_TOKEN=\$(gh auth token --user x) gh pr list"
SAFE_CLEARED="GH_TOKEN= GITHUB_TOKEN= gh auth token --user x"
SL
git -C "$tmpSL" add -A >/dev/null 2>&1
check "an escaped \$( ) and a cleared VAR= are not literal secrets" 0 \
  bash -c "cd '$tmpSL' && bash '$ROOT/gitops/lib/check-hardcoding.sh' --quiet"
# Assembled at run time, never written literally here: this file is itself scanned by the linter
# under test, and a real-looking `KEY=value` in the fixture would block this repository's own push.
slkey="$(printf 'REAL_%s' TOKEN)"; slval="$(printf 'ghp_%s' aLiteralLookingSecretValue1234567890)"
printf '%s="%s"\n' "$slkey" "$slval" > "$tmpSL/y.sh"
git -C "$tmpSL" add -A >/dev/null 2>&1
check "an actual literal secret is still blocked" 1 \
  bash -c "cd '$tmpSL' && bash '$ROOT/gitops/lib/check-hardcoding.sh' --quiet"
rm -rf "$tmpSL"

printf '\nsupersession: the old copy that never went away\n'
# The gate exists because a fix shipped and six older copies kept winning. Both directions:
# divergent copies must be reported, identical ones must not (a byte-identical copy cannot
# behave differently, and a gate that reports it is noise that gets it switched off).
tmpSU="$(mktemp -d)"; git -C "$tmpSU" init -q
mkdir -p "$tmpSU/hooks" "$tmpSU/.claude/toolkit/hooks" "$tmpSU/bin" "$tmpSU/scripts"
printf 'echo new\n' > "$tmpSU/hooks/guard.sh"
printf 'echo OLD\n'  > "$tmpSU/.claude/toolkit/hooks/guard.sh"
printf 'echo same\n' > "$tmpSU/bin/twin.sh"
printf 'echo same\n' > "$tmpSU/scripts/twin.sh"
git -C "$tmpSU" add -A >/dev/null 2>&1
outSU="$(bash "$ROOT/scripts/check-supersession.sh" --root "$tmpSU" 2>&1)"
grep -q 'guard.sh' <<<"$outSU" \
  && ok "reports two divergent copies answering to one name" \
  || bad "a superseded copy left behind went unreported"
grep -q 'twin.sh' <<<"$outSU" \
  && bad "reported byte-identical copies, which cannot diverge in behaviour" \
  || ok "byte-identical copies are not reported"
check "WARN by default does not block" 0 \
  bash "$ROOT/scripts/check-supersession.sh" --root "$tmpSU"
check "--strict makes it blocking" 1 \
  bash "$ROOT/scripts/check-supersession.sh" --root "$tmpSU" --strict
# A deliberate duplicate is recorded, not silently tolerated and not permanently blocking.
mkdir -p "$tmpSU/.claude"; printf 'hooks/guard.sh  # deliberate, documented\n' > "$tmpSU/.claude/supersession-allow"
git -C "$tmpSU" add -A >/dev/null 2>&1
check "an allowlisted duplicate is suppressed" 0 \
  bash "$ROOT/scripts/check-supersession.sh" --root "$tmpSU" --strict
# Content files are not tool files: a repeated README is not a supersession question.
rm -f "$tmpSU/.claude/supersession-allow"
rm -f "$tmpSU/hooks/guard.sh" "$tmpSU/.claude/toolkit/hooks/guard.sh"
mkdir -p "$tmpSU/docs/a" "$tmpSU/docs/b"
printf 'one\n' > "$tmpSU/docs/a/NOTES.md"; printf 'two\n' > "$tmpSU/docs/b/NOTES.md"
git -C "$tmpSU" add -A >/dev/null 2>&1
# Application source is not a tool surface. `index.ts` is the most duplicated filename in a
# TypeScript project and nothing resolves between two barrel files; an early version listed
# `*.ts` and reported one on the first real repository it was pointed at. A gate whose findings
# a reader learns to scroll past has already stopped working.
mkdir -p "$tmpSU/app/config" "$tmpSU/app/types"
printf 'export const a = 1\n' > "$tmpSU/app/config/index.ts"
printf 'export type B = 2\n' > "$tmpSU/app/types/index.ts"
git -C "$tmpSU" add -A >/dev/null 2>&1
check "duplicated application source is not a supersession finding" 0 \
  bash "$ROOT/scripts/check-supersession.sh" --root "$tmpSU" --strict
# But a tool written in TypeScript, living where tools live, is still covered.
mkdir -p "$tmpSU/scripts" "$tmpSU/bin"
printf 'console.log(1)\n' > "$tmpSU/scripts/gen.ts"
printf 'console.log(2)\n' > "$tmpSU/bin/gen.ts"
git -C "$tmpSU" add -A >/dev/null 2>&1
check "a duplicated tool in a tool directory is still caught" 1 \
  bash "$ROOT/scripts/check-supersession.sh" --root "$tmpSU" --strict
rm -rf "$tmpSU/app" "$tmpSU/scripts/gen.ts" "$tmpSU/bin/gen.ts"
git -C "$tmpSU" add -A >/dev/null 2>&1

check "a duplicated content file is not a finding" 0 \
  bash "$ROOT/scripts/check-supersession.sh" --root "$tmpSU" --strict
rm -rf "$tmpSU"

printf '\nvendored drift gate: stale vs merely unreleased\n'
# The gate must block a pin BEHIND A RELEASE (a released fix this repo is not running) and must
# NOT block a pin that is simply the newest release with unreleased commits on top. Conflating
# them fires the gate constantly for a reason nobody can act on, and a gate like that is deleted.
outPS="$(bash -c '. "'"$ROOT"'/lib/common.sh"; sct_pin_state 0.0.1' 2>/dev/null)"
case "$outPS" in
  behind\ *) ok "a pin behind the newest release classifies as behind" ;;
  *) bad "a stale pin did not classify as behind (got '$outPS')" ;;
esac
outPS="$(bash -c '. "'"$ROOT"'/lib/common.sh"; latest="$(sct_latest_release)"; sct_pin_state "${latest#v}-3-gdeadbee"' 2>/dev/null)"
case "$outPS" in
  current+*) ok "the newest release plus unreleased commits is not called stale (TK-072)" ;;
  *) bad "unreleased commits on the newest release classified as '$outPS', which would block every push" ;;
esac
# sct_home resolves from the sourced file, so a vendored lib has no tags to read. The hook must
# prefer the machine-wide lib or the check degrades to off exactly where it is needed.
# Read the candidate list that follows `lib=""` specifically: the file mentions
# CLAUDE_CONFIG_HOME earlier for the identity guard, so a first-match grep tests the wrong block.
# TK-072's PROPERTY, NOW TESTED AS BEHAVIOUR RATHER THAN AS A STRING IN THE HOOK.
#
# The property: a correctly-vendored repository must NOT be called hand-edited merely because the
# toolkit checkout has moved on. `sct_pin_state` says `current` for a 0.6.6 pin while the checkout
# sits at 0.6.7-unreleased, and the old `vendor --check` diffed against that checkout, so every
# such repository was reported as edited the moment the toolkit gained one unreleased commit.
# Observed for real on the first push after 0.6.7 opened.
#
# This used to be asserted by grepping pre-push for its `VERSION file == pin` guard. That guard
# is gone, because it was a PROXY for "is the diff meaningful" and the proxy leaked: the VERSION
# file moves only on release while content moves on every commit, so a checkout three commits and
# one new gate past the tag still read as the pinned version, and a client repository was blocked
# through that gap. `vendor --check` now verifies the vendored tree against the hash manifest
# written at vendor time, consulting no toolkit checkout, so the property holds at ANY pin
# distance rather than only when the version strings happen to line up.
#
# Asserting the behaviour instead of the mechanism is what lets the mechanism be replaced without
# the property being quietly dropped along with it.
tmpTK="$(mktemp -d)"; git -C "$tmpTK" init -q .; mkdir -p "$tmpTK/.claude"
printf 'version: 1\nrepo:\n  name: s\n  purpose: p\nidentity:\n  email: a@b.c\ngitops:\n  tier: private\n' > "$tmpTK/.claude/profile.yaml"
( cd "$tmpTK" && bash "$ROOT/bin/sct" vendor ) >/dev/null 2>&1
# Upstream has moved on: the lock names a commit the running toolkit is no longer at. Nothing in
# this repository has changed.
sed -i '' 's/^commit: .*/commit: 1111111111111111111111111111111111111111/' "$tmpTK/.claude/toolkit.lock" 2>/dev/null \
  || sed -i 's/^commit: .*/commit: 1111111111111111111111111111111111111111/' "$tmpTK/.claude/toolkit.lock"
check "a correct vendored copy is not called hand-edited while upstream has moved on (TK-072)" 0 \
  bash -c "cd '$tmpTK' && bash '$ROOT/bin/sct' vendor --check"
rm -rf "$tmpTK"
firstlib="$(awk '/^  lib=""/{f=1;next} f&&/common\.sh/{print;exit}' "$ROOT/gitops/hooks/pre-push")"
grep -q 'CLAUDE_CONFIG_HOME' <<<"$firstlib" \
  && ok "pre-push prefers the machine-wide lib, which is where the tags are" \
  || bad "pre-push would source the vendored lib first, classifying every pin as unknown"

printf '\nhook decisions are valid JSON whatever they carry\n'
# A deny reason can carry a value read from the repository or off the tool call: an account name
# from a profile, a tool suffix from the invocation. A backslash, quote or control character in
# one of those broke the hand-built JSON, so a correctly-reached DENY became a decision the
# caller could not parse -- the guard fires and nothing hears it.
tmpJ="$(mktemp -d)"; git -C "$tmpJ" init -q; mkdir -p "$tmpJ/.claude" "$tmpJ/ghcfg"
git -C "$tmpJ" remote add origin git@github.com.alias:org/r.git 2>/dev/null
# The gate only denies when the ACTIVE account differs from the declared one, and it reads the
# active one from gh's config. Without a fixture it reads the developer's own ~/.config/gh --
# so these assertions passed locally and failed in CI, which has no gh config at all and
# therefore no mismatch to deny. Pin the config dir: a test that needs the host's credentials
# is testing the host.
printf 'github.com:\n    user: acct-active\n' > "$tmpJ/ghcfg/hosts.yml"
probe_json() { # <account literal> <label>
  printf 'identity:\n  account: %s\n' "$1" > "$tmpJ/.claude/profile.yaml"
  local out
  out="$( cd "$tmpJ" && printf 'gh pr list' \
         | jq -Rs '{tool_name:"Bash",tool_input:{command:.}}' \
         | GH_CONFIG_DIR="$tmpJ/ghcfg" bash "$ROOT/hooks/gitops-via-skills.sh" 2>/dev/null )"
  if printf '%s' "$out" | jq -e '.hookSpecificOutput.permissionDecision == "deny"' >/dev/null 2>&1; then
    ok "a deny reason survives $2 as valid JSON"
  else
    bad "a deny reason carrying $2 did not parse as JSON"
  fi
}
probe_json 'plain-acct'      'a plain account'
probe_json '"quoted"'        'double quotes'
probe_json 'back\slash'      'a backslash'
probe_json 'tab	sep'         'a tab'
# Both guards share the emit implementation, so both must escape.
for g in gitops-via-skills no-outward-send; do
  if grep -q 'jq -cn --arg d' "$ROOT/hooks/$g.sh"; then
    ok "$g emits JSON through jq rather than hand-quoting"
  else
    bad "$g still hand-builds its JSON and can emit an unparseable decision"
  fi
done
rm -rf "$tmpJ"

printf '\nforge gate: which repository is the call actually for\n'
# The hook runs BEFORE the command, so the working directory is wherever the caller happens to be
# standing -- not necessarily where the command will run. `cd <repo> && gh ...` is the ordinary
# shape of an agent invocation, and judging it against the previous command's directory denies a
# correct call and names the wrong repository while doing it. That happened twice within an hour
# of the gate shipping. A guard that cries wolf is a guard that gets switched off.
tmpCD="$(mktemp -d)"; mkdir -p "$tmpCD/gh"
printf 'github.com:\n    user: acct-own\n' > "$tmpCD/gh/hosts.yml"
mkdir -p "$tmpCD/own" "$tmpCD/foreign"
git -C "$tmpCD/own" init -q; mkdir -p "$tmpCD/own/.claude"
git -C "$tmpCD/own" remote add origin 'git@github.com:acct-own/r.git' 2>/dev/null
printf 'identity:\n  account: acct-own\n' > "$tmpCD/own/.claude/profile.yaml"
git -C "$tmpCD/foreign" init -q; mkdir -p "$tmpCD/foreign/.claude"
git -C "$tmpCD/foreign" remote add origin 'git@github.com.alias:org/r.git' 2>/dev/null
printf 'identity:\n  account: acct-other\n' > "$tmpCD/foreign/.claude/profile.yaml"
cdgate() { # <cwd> <command> -> decision
  local o
  o="$( cd "$1" && printf '%s' "$2" | jq -Rs '{tool_name:"Bash",tool_input:{command:.}}' \
        | GH_CONFIG_DIR="$tmpCD/gh" bash "$ROOT/hooks/gitops-via-skills.sh" 2>/dev/null \
        | jq -r '.hookSpecificOutput.permissionDecision // empty' 2>/dev/null || true)"
  printf '%s' "${o:-pass}"
}
[ "$(cdgate "$tmpCD/foreign" "cd $tmpCD/own && gh run list")" = "pass" ] \
  && ok "an explicit cd decides the repository, not the caller's directory" \
  || bad "a correct call was denied because the caller stood elsewhere"
[ "$(cdgate "$tmpCD/own" "cd $tmpCD/foreign && gh pr list")" = "deny" ] \
  && ok "a cd INTO a foreign-account repository is still caught" \
  || bad "cd into a foreign repository escaped the gate"
[ "$(cdgate "$tmpCD/foreign" 'gh pr list')" = "deny" ] \
  && ok "no cd: the ambient directory still decides" || bad "the ambient case regressed"
[ "$(cdgate "$tmpCD/foreign" 'cd /nonexistent-xyz && gh pr list')" = "deny" ] \
  && ok "a cd to a missing directory falls back to the ambient one" \
  || bad "a bogus cd path became an escape hatch"
[ "$(cdgate "$tmpCD/foreign" "cd \"$tmpCD/own\" && gh run list")" = "pass" ] \
  && ok "a quoted cd path is understood" || bad "a quoted cd path was not unquoted"
rm -rf "$tmpCD"

printf '\nforge gate: a cd anywhere before the gh call\n'
# `cd repo && gh` was understood; `git fetch && cd repo && gh` and `set -e; cd repo; gh` were not,
# and both are as ordinary as the first. The leading-cd-only version refused those correct calls
# AND let through a `cd` INTO a foreign-account repository when the cd was not leading -- a false
# refusal and a false pass from the same gap.
tmpC2="$(mktemp -d)"; mkdir -p "$tmpC2/gh" "$tmpC2/own" "$tmpC2/foreign"
printf 'github.com:\n    user: acct-own\n' > "$tmpC2/gh/hosts.yml"
git -C "$tmpC2/own" init -q; mkdir -p "$tmpC2/own/.claude"
git -C "$tmpC2/own" remote add origin 'git@github.com:acct-own/r.git' 2>/dev/null
printf 'identity:\n  account: acct-own\n' > "$tmpC2/own/.claude/profile.yaml"
git -C "$tmpC2/foreign" init -q; mkdir -p "$tmpC2/foreign/.claude"
git -C "$tmpC2/foreign" remote add origin 'git@github.com.alias:org/r.git' 2>/dev/null
printf 'identity:\n  account: acct-other\n' > "$tmpC2/foreign/.claude/profile.yaml"
c2(){ local o
  o="$( cd "$1" && printf '%s' "$2" | jq -Rs '{tool_name:"Bash",tool_input:{command:.}}' \
        | GH_CONFIG_DIR="$tmpC2/gh" bash "$ROOT/hooks/gitops-via-skills.sh" 2>/dev/null \
        | jq -r '.hookSpecificOutput.permissionDecision // empty' 2>/dev/null || true)"
  printf '%s' "${o:-pass}"; }
c2want(){ # cwd cmd want label
  [ "$(c2 "$1" "$2")" = "$3" ] && ok "$4" || bad "$4 (wanted $3)"; }
F="$tmpC2/foreign"; O="$tmpC2/own"
c2want "$F" "git fetch -q && cd $O && gh pr list"      pass "a cd after another command is understood"
c2want "$F" "set -e; cd $O; gh pr list"                pass "a cd after a semicolon is understood"
c2want "$F" "cd $O && SCT_VIA=sc-open-pr gh pr create" pass "a cd plus an env-prefixed gh is understood"
c2want "$F" "gh pr list && cd $O"                      deny "a cd AFTER the gh call does not excuse it"
c2want "$O" "git fetch -q && cd $F && gh pr list"      deny "a non-leading cd INTO a foreign repo is caught"
c2want "$O" "cd $F && cd $O && gh pr list"             pass "the last cd before the gh call wins"
c2want "$F" "cd /nonexistent-zz && gh pr list"         deny "a cd to a missing directory falls back"
rm -rf "$tmpC2"

after_email="$(git -C "$ROOT" config --get user.email 2>/dev/null || true)"
after_name="$(git -C "$ROOT" config --get user.name 2>/dev/null || true)"
after_key="$(git -C "$ROOT" config --get user.signingkey 2>/dev/null || true)"
if [ "$after_email" = "$before_email" ] && [ "$after_name" = "$before_name" ] && [ "$after_key" = "$before_key" ]; then
  ok "the suite left this repository's git identity unchanged"
else
  # DETECTING THIS IS NOT ENOUGH. This assertion runs inside pre-push, so when it fired the push
  # was refused and the corrupted identity was LEFT BEHIND for the next commit to be signed with.
  # Put back exactly what was captured before the first test, then report. A guard that reports a
  # broken repository without repairing it hands the mess to whoever pushes next (G44).
  for kv in "user.email:$before_email" "user.name:$before_name" "user.signingkey:$before_key"; do
    k="${kv%%:*}"; v="${kv#*:}"
    if [ -n "$v" ]; then git -C "$ROOT" config --local "$k" "$v" >/dev/null 2>&1 || true
    else git -C "$ROOT" config --local --unset-all "$k" >/dev/null 2>&1 || true; fi
  done
  bad "the suite MUTATED this repository's git identity: '$before_email' -> '$after_email' (restored)"
fi

printf '\nvendor: unknown flags must not mutate, and --check must verify the COPY not the checkout\n'
# Every case below is an observed failure from the evening a client engagement repository was
# blocked by a false drift signal and briefly carried unreleased work.
mk_host(){ local d; d="$(mktemp -d)"; git -C "$d" init -q .; mkdir -p "$d/.claude"
  printf 'version: 1\nrepo:\n  name: s\n  purpose: p\nidentity:\n  email: a@b.c\ngitops:\n  tier: private\n' > "$d/.claude/profile.yaml"
  printf '%s' "$d"; }
sed_i(){ sed -i '' "$1" "$2" 2>/dev/null || sed -i "$1" "$2"; }

tmpV="$(mk_host)"; mkdir -p "$tmpV/.claude/toolkit"; printf 'SENTINEL\n' > "$tmpV/.claude/toolkit/marker.txt"
check "vendor --help does not run the vendor" 0 bash -c "cd '$tmpV' && bash '$ROOT/bin/sct' vendor --help"
[ -f "$tmpV/.claude/toolkit/marker.txt" ] && ok "vendor --help left the vendored tree alone" || bad "vendor --help DESTROYED the vendored tree"
check "vendor rejects an unknown flag" 2 bash -c "cd '$tmpV' && bash '$ROOT/bin/sct' vendor --no-such-flag"
[ -f "$tmpV/.claude/toolkit/marker.txt" ] && ok "an unknown flag left the vendored tree alone" || bad "an unknown flag DESTROYED the vendored tree"
rm -rf "$tmpV"

tmpV2="$(mk_host)"; ( cd "$tmpV2" && bash "$ROOT/bin/sct" vendor ) >/dev/null 2>&1
[ -s "$tmpV2/.claude/toolkit.manifest" ] && ok "vendor writes an integrity manifest" || bad "vendor wrote no integrity manifest"
check "--check passes an intact copy" 0 bash -c "cd '$tmpV2' && bash '$ROOT/bin/sct' vendor --check"
# THE FLEET-BLOCKING CASE. Pin names a different commit from the running toolkit, which is the
# normal state during development. It must NOT block: the copy is intact either way.
sed_i 's/^commit: .*/commit: 0000000000000000000000000000000000000000/' "$tmpV2/.claude/toolkit.lock"
check "--check does NOT block when the pin is not the running commit" 0 \
  bash -c "cd '$tmpV2' && bash '$ROOT/bin/sct' vendor --check"
# A verified mismatch still blocks, in both of its shapes.
( cd "$tmpV2" && bash "$ROOT/bin/sct" vendor ) >/dev/null 2>&1
printf 'tampered\n' >> "$tmpV2/.claude/toolkit/VERSION"
check "--check blocks an altered vendored file" 1 bash -c "cd '$tmpV2' && bash '$ROOT/bin/sct' vendor --check"
( cd "$tmpV2" && bash "$ROOT/bin/sct" vendor ) >/dev/null 2>&1
printf 'x\n' > "$tmpV2/.claude/toolkit/sneaky.sh"
check "--check blocks a file added to the vendored tree" 1 bash -c "cd '$tmpV2' && bash '$ROOT/bin/sct' vendor --check"
# CANNOT VERIFY IS ITS OWN EXIT CODE. Collapsing it into 1 is what would block the fleet.
( cd "$tmpV2" && bash "$ROOT/bin/sct" vendor ) >/dev/null 2>&1; rm -f "$tmpV2/.claude/toolkit.manifest"
check "--check reports CANNOT VERIFY (3), not mismatch (1), with no manifest" 3 \
  bash -c "cd '$tmpV2' && bash '$ROOT/bin/sct' vendor --check"
rm -rf "$tmpV2"

# THE INVARIANCE TEST, AND IT IS THE WHOLE CLAIM.
#
# Everything above tests what --check CONCLUDES. Only this tests that nothing outside the
# repository can change the conclusion. The property being sold is "--check consults no toolkit
# checkout", and every other test here runs from one checkout, so a refactor that reintroduced a
# checkout read would pass all of them. That is exactly how the VERSION==pin proxy survived: under
# a correct symlink the difference was invisible.
#
# This is tonight's incident encoded. A repository vendored from one toolkit had --check run
# against a DIFFERENT toolkit carrying one extra gate, and was told it had drifted. Its pre-push
# guard then refused every push and it was a client engagement repository.
tmpINV="$(mk_host)"
( cd "$tmpINV" && bash "$ROOT/bin/sct" vendor ) >/dev/null 2>&1
before_inv="$( (shasum -a 256 "$tmpINV/.claude/toolkit/VERSION" 2>/dev/null || sha256sum "$tmpINV/.claude/toolkit/VERSION") | awk '{print $1}')"
# A second, DIFFERENT toolkit checkout: same code, one extra gate, and no git history at all.
otherTK="$(mktemp -d)"
( cd "$ROOT" && git archive HEAD ) | tar -x -C "$otherTK" 2>/dev/null
printf '#!/usr/bin/env bash\nexit 0\n' > "$otherTK/scripts/check-not-in-the-other-checkout.sh"
chmod +x "$otherTK/scripts/check-not-in-the-other-checkout.sh" 2>/dev/null || true
if [ -x "$otherTK/bin/sct" ]; then
  check "--check is INVARIANT to which toolkit checkout sct runs from" 0 \
    bash -c "cd '$tmpINV' && bash '$otherTK/bin/sct' vendor --check"
  after_inv="$( (shasum -a 256 "$tmpINV/.claude/toolkit/VERSION" 2>/dev/null || sha256sum "$tmpINV/.claude/toolkit/VERSION") | awk '{print $1}')"
  [ "$before_inv" = "$after_inv" ] \
    && ok "--check from a foreign checkout left the vendored tree untouched" \
    || bad "--check from a foreign checkout MUTATED the vendored tree"
  # And the same run must not have been answered by luck: the foreign checkout really does differ.
  [ -f "$otherTK/scripts/check-not-in-the-other-checkout.sh" ] \
    && ok "the foreign checkout genuinely differs from the one that vendored" \
    || bad "the invariance fixture did not actually differ, so it proved nothing"
else
  bad "could not build a second toolkit checkout for the invariance test"
fi
rm -rf "$otherTK" "$tmpINV"

# The hook must map the two findings differently. THESE ARE STRUCTURAL ASSERTIONS, NOT
# BEHAVIOURAL ONES, and that is a known weakness rather than an oversight: they read the hook's
# branching instead of running it, because running pre-push end to end needs signing, a remote and
# a scanner. They are pinned to the CONTROL FLOW (the rc variable and the case arms), not to any
# user-facing wording, so rewording a message does not break them. Absence-of-a-string is
# deliberately not used: it passes for a thousand reasons that are not the one wanted.
hookPP="$ROOT/gitops/hooks/pre-push"
grep -q 'rc_vc=\$?' "$hookPP" \
  && ok "pre-push captures the vendor --check exit code instead of collapsing it to true/false" \
  || bad "pre-push does not capture vendor --check's exit code, so 1 and 3 cannot be told apart"
awk '/rc_vc=\$\?/{f=1} f&&/^ *3\)/{found=1} END{exit !found}' "$hookPP" \
  && ok "pre-push has a distinct arm for CANNOT VERIFY (3)" \
  || bad "pre-push has no arm for exit 3, so a check that could not run would block a push"
awk '/rc_vc=\$\?/{f=1} f&&/^ *3\)/{a=1} a&&/GITOPS_STRICT/{strict=1} END{exit !strict}' "$hookPP" \
  && ok "CANNOT VERIFY is fatal only under strict mode, per G44" \
  || bad "CANNOT VERIFY does not degrade loudly-but-non-fatally"
awk '/rc_vc=\$\?/{f=1} f&&/^ *\*\)/{a=1} a&&/exit 1/{e=1} END{exit !e}' "$hookPP" \
  && ok "a verified mismatch still blocks the push" \
  || bad "a verified mismatch no longer blocks the push"

# AND ONE BEHAVIOURAL ASSERTION, because the four above passed while the block they describe
# could not run. They read the hook's text and the text was correct; `( ... ); rc=$?` under
# `set -euo pipefail` exits AT the subshell, so the case was unreachable and the 3-arm had never
# executed. A structural test cannot see that. This one lifts the real lines out of the hook,
# drives them with a stub that exits 3, and asserts the degrade path both SPEAKS and CONTINUES.
seg="$(awk '/vendor --check >\/dev\/null/{f=1} f{print} f&&/^ *esac/{exit}' "$hookPP")"
if [ -n "$seg" ]; then
  tmpBEH="$(mktemp -d)"
  printf '%s\n' '#!/usr/bin/env bash' 'set -euo pipefail' 'root=.' 'pin=0.6.x' \
    'sct_bin="$1"' "$seg" 'echo REACHED_END' > "$tmpBEH/block.sh"
  printf '%s\n' '#!/usr/bin/env bash' 'exit 3' > "$tmpBEH/sct3"; chmod +x "$tmpBEH/sct3"
  out="$(bash "$tmpBEH/block.sh" "$tmpBEH/sct3" 2>&1)"; rc=$?
  if [ "$rc" = 0 ] && grep -q 'DEGRADED TO OFF' <<<"$out" && grep -q REACHED_END <<<"$out"; then
    ok "CANNOT VERIFY (3) actually degrades at runtime: the arm executes and the push continues"
  else
    bad "the exit-3 arm does not execute; the hook dies at the subshell (rc=$rc)"
  fi
  printf '%s\n' '#!/usr/bin/env bash' 'exit 1' > "$tmpBEH/sct1"; chmod +x "$tmpBEH/sct1"
  out1="$(bash "$tmpBEH/block.sh" "$tmpBEH/sct1" 2>&1)"; rc1=$?
  if [ "$rc1" != 0 ] && grep -q 'has been altered' <<<"$out1"; then
    ok "a verified mismatch (1) still blocks at runtime, and says why"
  else
    bad "a verified mismatch does not block with a message at runtime (rc=$rc1)"
  fi
  rm -rf "$tmpBEH"
else
  bad "could not lift the vendor-check block out of the hook, so its behaviour is untested"
fi

# The installer must not point the whole machine at a linked worktree.
outIW="$(bash "$ROOT/install.sh" --dry-run 2>&1 || true)"
if [ "$(git -C "$ROOT" rev-parse --absolute-git-dir 2>/dev/null)" = "$(git -C "$ROOT" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" ]; then
  grep -q 'local/bin/sct' <<<"$outIW" && ok "the canonical checkout still links ~/.local/bin/sct" || bad "the canonical checkout no longer links ~/.local/bin/sct"
else
  grep -q 'SKIPPED: ~/.local/bin/sct' <<<"$outIW" && ok "a linked worktree refuses to repoint the machine-global sct symlink" || bad "a linked worktree would repoint the machine-global sct symlink"
fi

printf '\nplan structure: a plan says what it is for and how to tell it worked\n'
# Both directions, per the rule this suite exists to enforce. The half-complete case matters
# most: it is the only one that is never inherited content.
tmpPS="$(mktemp -d)"; git -C "$tmpPS" init -q .
mkdir -p "$tmpPS/docs/plans"
mk_plan(){ { printf '# a plan\n\n'
    [ "$2" = 1 ] && printf '## Goals\n\nsomething.\n\n'
    [ "$3" = 1 ] && printf '## Success criteria\n\nsomething.\n\n'
    printf '## Sequence\n\none step.\n'; } > "$tmpPS/docs/plans/$1"; }
run_ps(){ ( cd "$tmpPS" && bash "$ROOT/scripts/check-plan-structure.sh" --root "$tmpPS" "$@" ) >/dev/null 2>&1; }

mk_plan complete.md 1 1
check "a plan with both sections passes" 0 run_ps
mk_plan halfway.md 1 0
check "a plan with Goals but no Success criteria BLOCKS" 1 run_ps
rm -f "$tmpPS/docs/plans/halfway.md"
mk_plan halfway2.md 0 1
check "a plan with Success criteria but no Goals BLOCKS" 1 run_ps
rm -f "$tmpPS/docs/plans/halfway2.md"
mk_plan inherited.md 0 0
check "a plan with neither is advisory backlog, not a block" 0 run_ps
check "--strict makes the inherited backlog blocking" 1 run_ps --strict
rm -f "$tmpPS/docs/plans/inherited.md"
check "a repository with no plans directory is a zero set, not an error" 0 \
  bash "$ROOT/scripts/check-plan-structure.sh" --root "$(mktemp -d)"
# Anchored: a plan MENTIONING the words in prose has not declared the section.
printf '# p\n\nwe have goals here and success criteria too.\n\n## Sequence\n\nx.\n' > "$tmpPS/docs/plans/prose.md"
check "prose mentioning the words is not a declared section" 0 run_ps
rm -rf "$tmpPS"

printf '\nsession branches are named like the pull request branches they become\n'
# They used to be `session/<slug>` unconditionally, which no repository's branch_prefixes allows,
# so every one had to be renamed by hand before it could be proposed. Three were, in one evening.
mk_sess_repo(){ # <prefix-list> -> a scratch repo declaring those prefixes
  local d; d="$(mktemp -d)"; git -C "$d" init -q .
  mkdir -p "$d/.claude"
  printf 'version: 1\nrepo:\n  name: probe\n  purpose: p\nidentity:\n  email: a@b.c\ngitops:\n  tier: private\nconcurrency:\n  model: worktree\n' > "$d/.claude/profile.yaml"
  printf 'default_branch: main\nbranch_prefixes: [%s]\n' "$1" > "$d/.claude/open-pr.yaml"
  git -C "$d" -c user.email=a@b -c user.name=t commit -q --allow-empty -m init
  printf '%s' "$d"
}
sess_branch(){ ( cd "$1" && bash "$ROOT/bin/sct" session start "$2" >/dev/null 2>&1 && git -C "$1" worktree list --porcelain | awk '/^branch/{b=$2} END{sub("refs/heads/","",b); print b}' ); }

dS="$(mk_sess_repo 'feat, fix, chore')"
[ "$(sess_branch "$dS" 'fix/pre-push')" = "fix/pre-push" ] \
  && ok "a typed session name becomes that branch, ready to propose" \
  || bad "a typed session name did not produce its own prefix"
rm -rf "$dS"

dS2="$(mk_sess_repo 'feat, fix, chore')"
[ "$(sess_branch "$dS2" 'tidy-things')" = "chore/tidy-things" ] \
  && ok "an untyped session name defaults to a conventional prefix, not to session/" \
  || bad "an untyped session name did not default to a conventional prefix"
rm -rf "$dS2"

# THE PREFIX LIST IS THE REPOSITORY'S, NOT A SECOND COPY INSIDE sct. A repo that does not allow
# a type must reject it, and a repo that does must accept it, using the SAME input.
dS3="$(mk_sess_repo 'feat, fix, chore')"
check "a type the repository does not declare is refused" 2 \
  bash -c "cd '$dS3' && bash '$ROOT/bin/sct' session start 'docs/whatever'"
rm -rf "$dS3"
dS4="$(mk_sess_repo 'feat, fix, chore, docs')"
check "the same type is accepted where the repository declares it" 0 \
  bash -c "cd '$dS4' && bash '$ROOT/bin/sct' session start 'docs/whatever'"
rm -rf "$dS4"

# start and end must agree on how a name resolves, or a session that exists reports as absent.
dS5="$(mk_sess_repo 'feat, fix, chore')"
( cd "$dS5" && bash "$ROOT/bin/sct" session start 'fix/round-trip' ) >/dev/null 2>&1
check "a session ends by the same name it was started with" 0 \
  bash -c "cd '$dS5' && bash '$ROOT/bin/sct' session end 'fix/round-trip'"
rm -rf "$dS5"

# And sct must not carry its own copy of the list it just read from the manifest.
grep -q 'feat,fix,chore,docs,refactor,test,style,perf,build,ci,revert' "$ROOT/bin/sct" \
  && ok "sct carries only a fallback list, used when no manifest declares one" \
  || bad "sct has no fallback prefix list, so a repo without a manifest cannot start a session"

printf '\nhardcoding gate: scope, the path rule, the range run, the push step, the scanner resolver\n'
# TK-119 to TK-122. The linter's header said the pre-push hook called it, and the hook never did;
# the rule it enforced blessed a guessed path. Everything below RUNS the thing it asserts, because
# a string search for the wiring is how that went unnoticed (TK-109).
LINT="$ROOT/gitops/lib/check-hardcoding.sh"
STEP="$ROOT/gitops/lib/push-hardcoding.sh"
RESOLVE="$ROOT/gitops/lib/resolve-scanner-root.sh"

# FIXTURE STRINGS ARE ASSEMBLED AT RUN TIME, never written here. This file is scanned by the
# linter under test, and from this change CI blocks on a path finding anywhere in the repository,
# so a fixture spelled out literally would fail the build that tests it (TK-067, TK-082).
hg_home="$(printf '%sHOME' '$')"
hg_proj="$(printf '%s/projects/%s' "$hg_home" 'acme-repo')"
hg_place="$(printf '%s/projects/<%s>' "$hg_home" 'name')"
hg_tilde="$(printf '%s/projects/%s' '~' 'acme-repo')"
hg_users="$(printf '/%s/%s/work' 'Users' 'alice')"
hg_dots="$(printf '/%s/.../hooks' 'Users')"
hg_bare="$(printf '%s/projects --dry-run' '~')"
hg_cfg="$(printf '%s/.claude/config/x.json' "$hg_home")"

hg_repo() { # -> a repository with one commit on main, and origin/main pointing at it
  local d; d="$(mktemp -d)"
  git -C "$d" init -q; git -C "$d" checkout -q -b main 2>/dev/null || true
  git -C "$d" config user.email t@e.x; git -C "$d" config user.name t
  git -C "$d" config commit.gpgsign false; git -C "$d" config tag.gpgSign false
  printf 'base\n' > "$d/README.md"; git -C "$d" add -A >/dev/null
  git -C "$d" commit -qm "chore: base" >/dev/null 2>&1
  git -C "$d" update-ref refs/remotes/origin/main HEAD
  printf '%s' "$d"
}
hg_commit() { git -C "$1" add -A >/dev/null 2>&1; git -C "$1" commit -qm "chore: fixture" >/dev/null 2>&1; }
hg_file() { # description, expected exit under --paths-block, file, content
  local d; d="$(hg_repo)"; mkdir -p "$d/$(dirname "$3")"; printf '%s\n' "$4" > "$d/$3"
  check "$1" "$2" bash "$LINT" --root "$d" --paths-block --quiet
  rm -rf "$d"
}

# Scope: the linter used to look at four directories and shell files. Both directions.
hg_file "a README is in scope, and a root-only project path is a finding" 1 README.md "see $hg_proj"
hg_file "a page under docs is in scope" 1 docs/guide.md "clone into $hg_tilde"
hg_file "a workspace file is in scope" 1 fleet.code-workspace "{ \"path\": \"$hg_users\" }"
hg_file "a script outside the old directories is in scope" 1 tools/run.js "const p = '$hg_proj/src';"
hg_file "the retired fallback sentence, in its placeholder spelling, is a finding" 1 skills/x/SKILL.md "fallback $hg_place"
hg_file "prose that writes the home prefix and an ellipsis is not a finding" 0 docs/guide.md "never link $hg_dots"
hg_file "the bare projects directory names no repository, and is not a finding" 0 docs/guide.md "sct adopt $hg_bare"
hg_file "the config home is not a finding" 0 scripts/x.sh "cfg=\"$hg_cfg\""
hg_file "a vendored toolkit copy is not the host's to fix, and is not reported" 0 .claude/toolkit/scripts/x.sh "p=\"$hg_proj\""

d="$(hg_repo)"; printf 'see %s\n' "$hg_proj" > "$d/README.md"
check "a path finding warns by default" 0 bash "$LINT" --root "$d" --quiet
check "--paths-block-new blocks nothing in a whole-tree run: there are no added lines to judge" 0 \
  bash "$LINT" --root "$d" --paths-block-new --quiet
mkdir -p "$d/.claude"; printf 'acme-repo   # a fixture\n' > "$d/.claude/hardcoding-allow"
check "a justified allowlist entry suppresses the finding" 0 bash "$LINT" --root "$d" --paths-block --quiet
rm -rf "$d"

# The name rule: a name that SAYS secret blocks, a name that merely contains the word does not.
for n in scripts/lib/scan-forbidden-tokens.sh scripts/config/forbidden-tokens.json src/tokens.css docs/secret-santa.md .env.example; do
  d="$(hg_repo)"; mkdir -p "$d/$(dirname "$n")"; printf 'x\n' > "$d/$n"
  check "name rule allows $n" 0 bash "$LINT" --root "$d" --quiet
  rm -rf "$d"
done
for n in .env deploy.key prod.tfvars id_ed25519 secrets.yaml config/token.json client_secret_1.json api.token .secrets; do
  d="$(hg_repo)"; mkdir -p "$d/$(dirname "$n")"; printf 'x\n' > "$d/$n"
  check "name rule blocks $n" 1 bash "$LINT" --root "$d" --quiet
  rm -rf "$d"
done

# Credential names. The value is assembled so that this file holds no literal assignment.
hg_val="$(printf "'%s'" 'aLiteralLookingValue1234')"
for n in X_PSWD DB_PWD SMTP_PASS DB_PW; do
  d="$(hg_repo)"; printf '#!/bin/sh\n%s=%s\n' "$n" "$hg_val" > "$d/x.sh"
  check "a literal assigned to $n is blocked" 1 bash "$LINT" --root "$d" --quiet
  printf '#!/bin/sh\n%s="$fromvault"\n' "$n" > "$d/x.sh"
  check "a variable reference assigned to $n is not" 0 bash "$LINT" --root "$d" --quiet
  rm -rf "$d"
done
for n in PWD OLDPWD BYPASS MAX_PASSES; do
  d="$(hg_repo)"; printf '#!/bin/sh\n%s=%s\n' "$n" "$hg_val" > "$d/x.sh"
  check "$n is not a credential name" 0 bash "$LINT" --root "$d" --quiet
  rm -rf "$d"
done

# The range run: what the range adds, read from its tip.
d="$(hg_repo)"
printf 'old %s\nline two\n' "$hg_proj" > "$d/notes.md"; printf 'x\n' > "$d/old.key"; hg_commit "$d"
git -C "$d" update-ref refs/remotes/origin/main HEAD
hg_base="$(git -C "$d" rev-parse HEAD)"
git -C "$d" checkout -q -b feat/x
printf 'old %s\nline two, changed\n' "$hg_proj" > "$d/notes.md"; hg_commit "$d"
check "an untouched path line in a changed file is inherited, and only warns" 0 \
  bash "$LINT" --root "$d" --range "$hg_base..HEAD" --paths-block-new --quiet
printf 'old %s\nline two, changed\nnew %s\n' "$hg_proj" "$hg_tilde" > "$d/notes.md"; hg_commit "$d"
out="$(bash "$LINT" --root "$d" --range "$hg_base..HEAD" --paths-block-new 2>&1)"; rc=$?
{ [ "$rc" = "1" ] && grep -q 'BLOCK  notes.md:3 .*introduced' <<<"$out" && grep -q 'WARN  notes.md:1 ' <<<"$out"; } \
  && ok "an added path line is introduced and blocks, beside the inherited one that does not" \
  || bad "the range run did not separate introduced from inherited (rc $rc): $out"
printf 'clean\n' > "$d/notes.md"
check "the range run reads the tip, not the working tree" 1 \
  bash "$LINT" --root "$d" --range "$hg_base..HEAD" --paths-block-new --quiet
git -C "$d" checkout -q -- notes.md
mkdir -p "$d/.claude"; printf 'acme-repo   # a fixture\n' > "$d/.claude/hardcoding-allow"; hg_commit "$d"
rm -f "$d/.claude/hardcoding-allow"
check "an allowlist line added in the same range takes effect, read from the tip" 0 \
  bash "$LINT" --root "$d" --range "$hg_base..HEAD" --paths-block-new --quiet
git -C "$d" checkout -q -- .claude/hardcoding-allow
git -C "$d" rm -q old.key >/dev/null 2>&1; hg_commit "$d"
check "a secret-shaped file the range deletes has nothing left to judge" 0 \
  bash "$LINT" --root "$d" --range "$hg_base..HEAD" --quiet
printf 'x\n' > "$d/new.key"; hg_commit "$d"
check "a secret-shaped file the range adds is blocked" 1 \
  bash "$LINT" --root "$d" --range "$hg_base..HEAD" --quiet
check "a three-dot range is a usage error, not a silent whole-tree run" 2 \
  bash "$LINT" --root "$d" --range "$hg_base...HEAD" --quiet
check "a range naming no commit is a usage error" 2 \
  bash "$LINT" --root "$d" --range "$hg_base..no-such-ref" --quiet
rm -rf "$d"

# The push step. One fixture per class of finding, so each cell of the mode table is its own case.
hg_case() { # secret | introduced | inherited | clean -> a repository on a branch ahead of origin/main
  local d; d="$(hg_repo)"
  if [ "$1" = "inherited" ]; then
    printf 'old %s\nline two\n' "$hg_proj" > "$d/notes.md"; hg_commit "$d"
    git -C "$d" update-ref refs/remotes/origin/main HEAD
  fi
  git -C "$d" checkout -q -b feat/y
  case "$1" in
    secret)     printf 'x\n' > "$d/deploy.key" ;;
    introduced) printf 'see %s\n' "$hg_proj" > "$d/added.md" ;;
    inherited)  printf 'old %s\nline two, changed\n' "$hg_proj" > "$d/notes.md" ;;
    clean)      printf 'nothing to see\n' > "$d/added.md" ;;
  esac
  hg_commit "$d"; printf '%s' "$d"
}
hg_r="origin/main..HEAD"

# THE HEADLINE. A branch that adds a project path is refused where the repository opted in, and
# named file and line; where it did not, the push proceeds and the finding and the count are said.
d="$(hg_case introduced)"
out="$(bash "$STEP" --root "$d" --mode block "$hg_r" 2>&1)"; rc=$?
{ [ "$rc" = "1" ] && grep -q 'added.md:1' <<<"$out"; } \
  && ok "mode block refuses a branch that adds a project path, naming file and line" \
  || bad "mode block did not refuse an added project path (rc $rc): $out"
# This half pins the default BEFORE the promotion TK-120 announces; that change updates it.
out="$(bash "$STEP" --root "$d" "$hg_r" 2>&1)"; rc=$?
{ [ "$rc" = "0" ] && grep -q 'added.md:1' <<<"$out" && grep -q 'check-hardcoding: 0 block, 1 warn' <<<"$out"; } \
  && ok "with no mode set the same branch is allowed, and the finding and the count are printed" \
  || bad "the default mode did not report and allow (rc $rc): $out"
git -C "$d" config gitops.hardcoding block
check "the mode is read from git config when none is passed" 1 bash "$STEP" --root "$d" "$hg_r"
git -C "$d" config --unset gitops.hardcoding
check "an unrecognised mode is treated as warn" 0 bash "$STEP" --root "$d" --mode blok "$hg_r"
out="$(bash "$STEP" --root "$d" --mode blok "$hg_r" 2>&1)"
grep -q 'not warn, block or block-all' <<<"$out" \
  && ok "and it is said, not guessed at" || bad "an unrecognised mode was accepted silently: $out"
check "under strict an unrecognised mode is a failure" 1 env GITOPS_STRICT=1 bash "$STEP" --root "$d" --mode blok "$hg_r"
check "the step judges the right repository with GIT_DIR inherited from the hook" 1 \
  env GIT_DIR="$d/.git" bash "$STEP" --root "$d" --mode block "$hg_r"
# The linter beside the step wins over a vendored one. A planted vendored linter that passes
# everything must not be the one consulted (TK-119).
mkdir -p "$d/.claude/toolkit/gitops/lib"; printf '#!/bin/sh\nexit 0\n' > "$d/.claude/toolkit/gitops/lib/check-hardcoding.sh"
check "the step uses the linter beside it, not a vendored copy" 1 bash "$STEP" --root "$d" --mode block "$hg_r"
tmpL="$(mktemp -d)"; ln -s "$ROOT/gitops" "$tmpL/gitops"
check "the step finds its linter when reached through a linked directory" 1 \
  bash "$tmpL/gitops/lib/push-hardcoding.sh" --root "$d" --mode block "$hg_r"
mkdir -p "$tmpL/alone"; cp "$STEP" "$tmpL/alone/"
out="$(bash "$tmpL/alone/push-hardcoding.sh" --root "$d" --mode block "$hg_r" 2>&1)"; rc=$?
{ [ "$rc" = "0" ] && grep -q 'DEGRADED' <<<"$out"; } \
  && ok "a missing linter is reported as degraded, never as a pass" \
  || bad "a missing linter was not reported as degraded (rc $rc): $out"
check "under strict a missing linter is a failure" 1 \
  env GITOPS_STRICT=1 bash "$tmpL/alone/push-hardcoding.sh" --root "$d" --mode block "$hg_r"
rm -rf "$d" "$tmpL"

# The mode table, cell by cell: finding class against mode, expected exit.
for cell in secret:warn:0 secret:block:1 secret:block-all:1 \
            introduced:warn:0 introduced:block:1 introduced:block-all:1 \
            inherited:warn:0 inherited:block:0 inherited:block-all:1; do
  kind="${cell%%:*}"; rest="${cell#*:}"; m="${rest%%:*}"; want="${rest#*:}"
  d="$(hg_case "$kind")"
  check "mode $m, $kind finding" "$want" bash "$STEP" --root "$d" --mode "$m" "$hg_r"
  rm -rf "$d"
done
d="$(hg_case secret)"
out="$(bash "$STEP" --root "$d" --mode warn "$hg_r" 2>&1)"
grep -q 'would refuse this push under gitops.hardcoding=block' <<<"$out" \
  && ok "in warn mode a blocking finding says what block mode would do" \
  || bad "warn mode did not say what it let through: $out"
rm -rf "$d"
d="$(hg_case clean)"
out="$(bash "$STEP" --root "$d" --mode block-all "$hg_r" 2>&1)"; rc=$?
{ [ "$rc" = "0" ] && [ -z "$out" ]; } && ok "the step is silent when there is nothing to report" \
  || bad "the step spoke on a clean branch (rc $rc): $out"
rm -rf "$d"

# After a rebase the pushed range is old-tip..new-tip, which sweeps in the default branch's own
# commits. Their lines are not this branch's, and must not be judged as introduced by it.
d="$(hg_repo)"; git -C "$d" checkout -q -b feat/z
printf 'mine\n' > "$d/mine.md"; hg_commit "$d"; hg_old="$(git -C "$d" rev-parse HEAD)"
git -C "$d" checkout -q main; printf 'see %s\n' "$hg_proj" > "$d/theirs.md"; hg_commit "$d"
git -C "$d" update-ref refs/remotes/origin/main HEAD
git -C "$d" checkout -q feat/z; git -C "$d" rebase -q main >/dev/null 2>&1
check "after a rebase, a path the default branch gained is not this branch's finding" 0 \
  bash "$STEP" --root "$d" --mode block "$hg_old..HEAD"
check "judged on the literal pushed range it would have been (the linter alone, for contrast)" 1 \
  bash "$LINT" --root "$d" --range "$hg_old..HEAD" --paths-block-new --quiet
rm -rf "$d"
# With no default branch and no base, it is a whole-tree run, where every path finding is inherited.
d="$(hg_case introduced)"; git -C "$d" update-ref -d refs/remotes/origin/main
check "with no base at all the run is whole-tree, so a path only warns under block" 0 \
  bash "$STEP" --root "$d" --mode block HEAD
check "and block-all still refuses it" 1 bash "$STEP" --root "$d" --mode block-all HEAD
rm -rf "$d"

# The installer carries the mode from the tier registry into git config, which is what the hook
# reads. A registry edit alone changes nothing, so this copy is the opt-in.
if command -v jq >/dev/null 2>&1; then
  tmpH="$(mktemp -d)"; mkdir -p "$tmpH/.claude/config" "$tmpH/.claude/gitops/hooks" "$tmpH/r"
  git -C "$tmpH/r" init -q
  printf '{ "repos": { "~/r": { "tier": "private", "hardcoding": "block" } } }\n' > "$tmpH/.claude/config/gitops-tiers.json"
  HOME="$tmpH" bash "$ROOT/gitops/setup-gitops.sh" "$tmpH/r" >/dev/null 2>&1
  [ "$(git -C "$tmpH/r" config --get gitops.hardcoding 2>/dev/null)" = "block" ] \
    && ok "the installer copies the mode from the registry into git config" \
    || bad "the installer did not copy the mode, so a registry opt-in would never reach the hook"
  rm -rf "$tmpH"
else
  ok "installer mode copy: skipped, jq not installed"
fi

# The scanner resolver: registry, then a declared variable, and never a guess.
hg_entry="$(sed -n 's/^REGISTRY_ENTRY="\(.*\)"$/\1/p' "$RESOLVE")"
hg_var="$(sed -n 's/^VARIABLE="\(.*\)"$/\1/p' "$RESOLVE")"
hg_scanner() { # -> a directory laid out like the scanner's repository
  local s; s="$(mktemp -d)"; mkdir -p "$s/scripts/lib"
  printf '#!/bin/sh\nexit 0\n' > "$s/scripts/lib/scan-forbidden-tokens.sh"; chmod +x "$s/scripts/lib/scan-forbidden-tokens.sh"
  printf '%s' "$s"
}
hg_host() { # declared|undeclared -> a repository that does or does not declare the variable
  local h; h="$(mktemp -d)"; git -C "$h" init -q
  if [ "$1" = "declared" ]; then
    mkdir -p "$h/.claude"
    printf 'version: 1\nenv:\n  - name: %s\n    required: false\n    purpose: "test"\n' "$hg_var" > "$h/.claude/env.yaml"
  fi
  printf '%s' "$h"
}
hg_resolve() { # config home, host, [extra env...] -> runs the resolver from inside the host
  local ch="$1" h="$2"; shift 2
  ( cd "$h" && env -u "$hg_var" -u GITOPS_ALLOW_NO_SCANNER CLAUDE_CONFIG_HOME="$ch" "$@" bash "$RESOLVE" --root "$h" )
}
hg_s="$(hg_scanner)"; hg_ch="$(mktemp -d)"; mkdir -p "$hg_ch/config"
hg_hd="$(hg_host declared)"; hg_hu="$(hg_host undeclared)"

out="$(hg_resolve "$hg_ch" "$hg_hu" 2>/dev/null)"; rc=$?
{ [ "$rc" = "1" ] && [ -z "$out" ]; } && ok "undeclared in both layers: exit 1, and no path is printed" \
  || bad "an undeclared scanner location did not exit 1 with nothing printed (rc $rc): $out"
# Captured, then searched: under pipefail a pipeline takes the resolver's own exit 1.
out="$(hg_resolve "$hg_ch" "$hg_hu" 2>&1 >/dev/null)"
grep -q "$hg_var" <<<"$out" \
  && ok "and the message names what to declare" || bad "the undeclared message does not name the variable"
check "a repository with no declaration file is undeclared, not a refusal" 1 \
  hg_resolve "$hg_ch" "$hg_hu" "$hg_var=$hg_s"
out="$(hg_resolve "$hg_ch" "$hg_hd" "$hg_var=$hg_s" 2>/dev/null)"; rc=$?
{ [ "$rc" = "0" ] && [ "$out" = "$(printf '%s\tvariable' "$hg_s")" ]; } \
  && ok "the declared variable resolves, through the accessor, and says which layer answered" \
  || bad "the declared variable did not resolve (rc $rc): $out"
printf '%s=%s\n' "$hg_var" "$hg_s" > "$hg_hd/.env"
check "the repository's own .env layer counts, because the accessor reads it" 0 hg_resolve "$hg_ch" "$hg_hd"
rm -f "$hg_hd/.env"
if command -v jq >/dev/null 2>&1; then
  printf '{ "projects": { "%s": "%s" } }\n' "$hg_entry" "$hg_s" > "$hg_ch/config/projects.json"
  out="$(hg_resolve "$hg_ch" "$hg_hu" 2>/dev/null)"; rc=$?
  { [ "$rc" = "0" ] && [ "$out" = "$(printf '%s\tregistry' "$hg_s")" ]; } \
    && ok "the registry resolves, and is the layer named" || bad "the registry did not resolve (rc $rc): $out"
  hg_other="$(hg_scanner)"
  out="$(hg_resolve "$hg_ch" "$hg_hd" "$hg_var=$hg_other" 2>/dev/null)"
  [ "$out" = "$(printf '%s\tregistry' "$hg_s")" ] \
    && ok "the registry is consulted before the variable" || bad "the variable overrode the registry: $out"
  hg_gone="$(mktemp -d)"
  printf '{ "projects": { "%s": "%s" } }\n' "$hg_entry" "$hg_gone" > "$hg_ch/config/projects.json"
  out="$(hg_resolve "$hg_ch" "$hg_hu" 2>/dev/null)"; rc=$?
  { [ "$rc" = "2" ] && [ -z "$out" ]; } && ok "a declared location with no scanner is exit 2, and nothing is printed" \
    || bad "a stale registry entry was not refused (rc $rc): $out"
  check "the bypass turns that into undeclared" 1 hg_resolve "$hg_ch" "$hg_hu" GITOPS_ALLOW_NO_SCANNER=1
  out="$(hg_resolve "$hg_ch" "$hg_hu" GITOPS_ALLOW_NO_SCANNER=1 2>&1 >/dev/null)"
  grep -q 'GITOPS_ALLOW_NO_SCANNER=1 - continuing WITHOUT' <<<"$out" \
    && ok "and says so loudly" || bad "the bypass was silent"
  rm -rf "$hg_other" "$hg_gone"; rm -f "$hg_ch/config/projects.json"
else
  ok "registry layer: skipped, jq not installed"
fi
# From a copy laid out as a vendored toolkit, the resolver finds the accessor in that copy. The
# config home here holds no scripts at all, so nothing else could have answered.
tmpV="$(mktemp -d)"; mkdir -p "$tmpV/.claude/toolkit"
cp -R "$ROOT/gitops" "$ROOT/scripts" "$ROOT/lib" "$tmpV/.claude/toolkit/"
out="$( cd "$hg_hd" && env CLAUDE_CONFIG_HOME="$hg_ch" "$hg_var=$hg_s" bash "$tmpV/.claude/toolkit/gitops/lib/resolve-scanner-root.sh" --root "$hg_hd" 2>/dev/null )"
[ "$out" = "$(printf '%s\tvariable' "$hg_s")" ] \
  && ok "from a vendored layout the resolver finds the accessor that shipped with it" \
  || bad "the resolver could not find its accessor in a vendored layout: $out"
rm -rf "$tmpV" "$hg_s" "$hg_ch" "$hg_hd" "$hg_hu"

# The hook's wiring. It cannot be run end to end here (it needs signing and a remote), so its
# three-arm handling of the resolver is asserted structurally, as the drift step's arms are. What
# the arms CALL is run above.
hookHG="$ROOT/gitops/hooks/pre-push"
grep -q 'beside_hook push-hardcoding.sh' "$hookHG" \
  && ok "pre-push runs the hardcoding step" || bad "pre-push does not call the hardcoding step"
grep -q 'beside_hook resolve-scanner-root.sh' "$hookHG" \
  && ok "pre-push asks the resolver where the scanner is" || bad "pre-push does not call the scanner resolver"
grep -q '"\$rc_sr" -ne 0 \] && \[ "\$rc_sr" -ne 1 \]' "$hookHG" \
  && ok "pre-push refuses when the resolver says declared-and-missing" \
  || bad "pre-push has no refusing arm for a declared scanner location that is missing"
grep -qiE 'HOME/projects|HOME path' "$hookHG" \
  && bad "pre-push still carries a guessed home-relative path" || ok "pre-push guesses no path"
grep -q 'toolkit/gitops/lib' "$hookHG" \
  && bad "pre-push looks for the linter in a vendored copy, which is older until re-vendored" \
  || ok "pre-push never looks for the hardcoding scripts in a vendored copy"
[ "$(cd "$ROOT" && git grep -l "$hg_entry" -- gitops)" = "gitops/lib/resolve-scanner-root.sh" ] \
  && ok "the registry entry is named in one file under gitops" \
  || bad "the registry entry is named in more than one place under gitops"

# This repository, held to it. CI passes the same flag (TK-120).
check "this repository carries no path finding, in any file" 0 in_repo bash "$LINT" --root "$ROOT" --paths-block --quiet
[ -z "$(cd "$ROOT" && git grep -n -E '(HOME|~)/projects/[A-Za-z0-9_<-]' -- . ':!docs/plans' ':!docs/decisions' ':!docs/archive' ':!CHANGELOG.md' ':!.claude/hardcoding-allow' ':!*.example' | grep -v 'projects/personal')" ] \
  && ok "the retired fallback is written nowhere outside history, plans and templates" \
  || bad "a home-relative project path is still written somewhere the linter exempts"
# An exception nobody had to explain is an exception nobody can review later.
if awk '{ l=$0; sub(/^[[:space:]]+/, "", l) } l == "" || l ~ /^#/ { next } $0 !~ /[^[:space:]][[:space:]]+#[[:space:]]*[^[:space:]]/ { bad=1 } END { exit bad }' "$ROOT/.claude/hardcoding-allow"; then
  ok "every allowlist entry carries its justification"
else
  bad "an allowlist entry has no justification"
fi
[ -z "$(cd "$ROOT" && git grep -n -i -E 'root-only|root only' -- skills agents docs/skills docs/agents config CHARTER.md docs/conventions.md gitops)" ] \
  && ok "nothing still describes a root-only fallback as compliant" \
  || bad "the root-only fallback rule is still stated somewhere"

# ---- registers: only open work in a live file, and a gate that holds the line -------------
# docs/plans/live-registers-and-archives.md, step 2. Every fixture runs --strict explicitly and in
# both directions; the repository-level run is advisory until the flip, and says its count.
printf '\nregisters: a live file holds open work, its archive holds the rest\n'
REG="$ROOT/scripts/registers.py"
reg_sub(){ python3 -c 'import sys; p,o,n=sys.argv[1:4]; s=open(p).read(); assert o in s, o; open(p,"w").write(s.replace(o,n,1))' "$1" "$2" "$3"; }
reg_run(){ local d="$1"; shift; ( cd "$d" && python3 "$REG" "$@" ) >/dev/null 2>&1; }
reg_expect(){ # description, expected exit, stderr pattern (ERE), dir, args... -- the exit AND why
  local desc="$1" want="$2" pat="$3" d="$4" err rc=0; shift 4
  err="$( ( cd "$d" && python3 "$REG" "$@" ) 2>&1 >/dev/null )" || rc=$?
  if [ "$rc" = "$want" ] && grep -qE -- "$pat" <<<"$err"; then ok "$desc"
  else bad "$desc (exit $rc, want $want; stderr lacks /$pat/: ${err%%$'\n'*})"; fi
}
reg_git(){ local d="$1"; shift; git -C "$d" "$@" >/dev/null 2>&1; }
reg_commit(){ reg_git "$1" add -A; reg_git "$1" commit -q -m "${2:-change}"; }
reg_profile_head='version: 1
repo:
  name: fixture
  purpose: a registers fixture
identity:
  email: fixture@example.invalid
gitops:
  tier: private
'
reg_decl='registers:
  decisions:
    live: docs/decisions/log.md
    shape: sections
    prefix: TK
    live_statuses: [Active]
    terminal_statuses: [Superseded, Withdrawn]
    never_landed: [TK-100]
  debt:
    live: docs/plans/debt.md
    shape: sections
    prefix: TD
    live_statuses: [Open, Accepted]
    terminal_statuses: [Resolved, Closed]
  queue:
    live: docs/plans/queue.md
    shape: rows
    prefix: TQ
    live_statuses: [Queued]
    terminal_statuses: [Done, Dropped]
  plans:
    live: docs/plans
    shape: files
    live_statuses: [Planned, Started]
    terminal_statuses: [Built, Withdrawn]
archive_index: docs/archive/README.md
'
reg_init(){ # dir -> an empty fixture repository on main, committing unsigned
  git -C "$1" init -q -b main 2>/dev/null || { git -C "$1" init -q; git -C "$1" checkout -q -b main; }
  git -C "$1" config user.email fixture@example.invalid; git -C "$1" config user.name fixture
  git -C "$1" config commit.gpgsign false; git -C "$1" config tag.gpgSign false
}
reg_fix(){ # -> a committed fixture whose pairs are clean, indexes generated, base resolvable
  local d; d="$(mktemp -d)"; reg_init "$d"
  git -C "$d" config gitops.defaultbranch main
  mkdir -p "$d/.claude" "$d/docs/decisions" "$d/docs/plans"
  printf '%s%s' "$reg_profile_head" "$reg_decl" > "$d/.claude/profile.yaml"
  printf '# Decisions\n\n## TK-001. One\n**Date:** 2026-01-01. **Status:** Active.\n\nThe first.\n\n## TK-002. Two\n**Date:** 2026-01-02. **Status:** Active.\n\nThe second, see [the plan](../plans/a-plan.md).\n' > "$d/docs/decisions/log.md"
  printf '# Debt\n\n## TD-001. Something open\n**Date:** 2026-01-01. **Status:** Open. **Verified:** 2026-01-01.\n\nStill true.\n' > "$d/docs/plans/debt.md"
  printf '# Queue\n\n| Id | Item | Status |\n|----|------|--------|\n| TQ-1 | First | Queued |\n' > "$d/docs/plans/queue.md"
  printf '# A plan\n\n**Status: Planned.** Requested 2026-01-01.\n\n## Goals\n\ng.\n\n## Success criteria\n\nc.\n' > "$d/docs/plans/a-plan.md"
  reg_run "$d" sync
  reg_commit "$d" init
  printf '%s' "$d"
}

check "registers: this repository is judged, advisory, with its outstanding count" 0 \
  in_repo bash "$ROOT/scripts/check-registers.sh"
out="$(in_repo bash "$ROOT/scripts/check-registers.sh" 2>/dev/null)"
grep -qE 'outstanding count [0-9]+' <<<"$out" && ok "registers: the repository run states the outstanding count" \
  || bad "registers: the repository run did not state an outstanding count: $out"
out="$(in_repo bash "$ROOT/bin/sct" registers status 2>/dev/null)"
[ "$(grep -c . <<<"$out")" = "4" ] && ok "registers: sct registers status prints one line per declared register" \
  || bad "registers: status printed something other than one line per register: $out"

d="$(reg_fix)"
check "registers: a clean fixture passes --strict" 0 reg_run "$d" check --strict

# A terminal entry in a live file, then the move that fixes it. The move is also the lost-id
# counter-case: TK-002 leaves the live file and is still in the pair.
reg_sub "$d/docs/decisions/log.md" '**Date:** 2026-01-02. **Status:** Active.' '**Date:** 2026-01-02. **Status:** Superseded by TK-001, 2026-02-01.'
reg_expect "registers: a terminal entry in a live file BLOCKS under --strict (C2)" 1 ' C2 ' "$d" check --strict
check "registers: and is advisory, exit 0, without it" 0 reg_run "$d" check
statuses(){ cat "$1"/docs/decisions/log.md "$1"/docs/archive/decisions/log.md 2>/dev/null \
  | awk '/^## TK-/{id=$2} /\*\*Status:\*\*/{match($0,/\*\*Status:\*\* [A-Za-z]+/); print id, substr($0,RSTART,RLENGTH)}' | sort; }
before="$(statuses "$d")"
reg_run "$d" sync
[ "$before" = "$(statuses "$d")" ] && ok "registers: sync leaves every status word unchanged" \
  || bad "registers: sync changed a status word"
grep -q '^## TK-002' "$d/docs/decisions/log.md" && bad "registers: sync left the terminal entry in the live file" \
  || ok "registers: sync moved the terminal entry out of the live file"
check "registers: after the move the pair passes --strict, the id preserved" 0 reg_run "$d" check --strict
head -1 "$d/docs/archive/decisions/log.md" > "$d/.banner"
grep -qxF '<!-- ARCHIVE: closed entries, kept for history and audit. Nothing here binds. Regular work reads docs/decisions/log.md. -->' "$d/.banner" \
  && ok "registers: the archive opens with its banner" || bad "registers: the archive's first line is not the banner"
rm -f "$d/.banner"
# A moved entry with a ../ link: recomputed, so it still reaches the same file.
grep -qF '](../../plans/a-plan.md)' "$d/docs/archive/decisions/log.md" && [ -f "$d/docs/archive/decisions/../../plans/a-plan.md" ] \
  && ok "registers: a moved ../ link is recomputed and still resolves" || bad "registers: a moved ../ link was not recomputed"
grep -qF '](../plans/a-plan.md)' "$d/docs/archive/decisions/log.md" \
  && bad "registers: the moved entry kept a link that no longer resolves" || ok "registers: the moved entry keeps no stale relative link"
# A banner that is not the banner.
reg_commit "$d" moved
reg_sub "$d/docs/archive/decisions/log.md" '<!-- ARCHIVE:' '<!-- archive:'
reg_expect "registers: an archive without its banner BLOCKS (C6)" 1 ' C6 ' "$d" check --strict
reg_git "$d" checkout -- docs/archive/decisions/log.md
# A lost id: present at the base, in neither file now.
python3 -c 'import re,sys; p=sys.argv[1]; s=open(p).read(); open(p,"w").write(re.sub(r"\n## TK-002\..*", "\n", s, flags=re.S))' "$d/docs/archive/decisions/log.md"
python3 "$REG" sync --root "$d" >/dev/null 2>&1
reg_expect "registers: an id lost since the base BLOCKS under --strict (C5)" 1 ' C5 ' "$d" check --strict
reg_git "$d" checkout -- .
check "registers: and the same pair with the id kept passes" 0 reg_run "$d" check --strict
rm -rf "$d"

# The base. Unresolved: no config, no manifest, no remote. --strict refuses to call that a pass.
d="$(reg_fix)"; reg_git "$d" config --unset gitops.defaultbranch
reg_expect "registers: an unresolved base exits 2 under --strict" 2 'C5 cannot resolve a base' "$d" check --strict
check "registers: and is a warning without it" 0 reg_run "$d" check
check "registers: --range resolves it" 0 reg_run "$d" check --strict --range main...HEAD
# A branch behind the base tip still reaches a verdict: the base is the merge-base, so an entry
# main gained after the fork is not "lost" here.
reg_git "$d" checkout -q -b behind
reg_git "$d" checkout -q main
printf '\n## TK-003. Three\n**Date:** 2026-01-03. **Status:** Active.\n' >> "$d/docs/decisions/log.md"
python3 "$REG" sync --root "$d" >/dev/null 2>&1; reg_commit "$d" three
reg_git "$d" checkout -q behind
check "registers: a branch behind the base tip still reaches a verdict" 0 reg_run "$d" check --strict --range main...HEAD
python3 -c 'import re,sys; p=sys.argv[1]; s=open(p).read(); open(p,"w").write(re.sub(r"\n## TK-001\..*?(?=\n## )", "", s, flags=re.S))' "$d/docs/decisions/log.md"
python3 "$REG" sync --root "$d" >/dev/null 2>&1
reg_expect "registers: and a branch behind it that drops an id still BLOCKS (C5)" 1 ' C5 ' "$d" check --strict --range main...HEAD
rm -rf "$d"

# Citations: never_landed, fenced blocks.
d="$(reg_fix)"
printf 'Allocated and renumbered: TK-100.\n' > "$d/docs/notes.md"; reg_git "$d" add -A
check "registers: a never_landed id is a resolved citation" 0 reg_run "$d" check --strict
printf 'Allocated and renumbered: TK-101.\n' > "$d/docs/notes.md"
reg_expect "registers: an id nobody carries BLOCKS as a citation (C4)" 1 ' C4 ' "$d" check --strict
printf 'An example:\n\n```\n## TK-555. planted\n```\n' > "$d/docs/notes.md"
check "registers: a planted TK- token in a fenced block is not a citation" 0 reg_run "$d" check --strict
printf 'Outside a fence: TK-555.\n' > "$d/docs/notes.md"
reg_expect "registers: the same token outside the fence BLOCKS (C4)" 1 ' C4 ' "$d" check --strict
rm -f "$d/docs/notes.md"

# A zero-entry register: a check that read nothing is not a pass, in every mode.
printf '# Queue\n\n| Id | Item | Status |\n|----|------|--------|\n' > "$d/docs/plans/queue.md"
reg_expect "registers: a register that parses to zero entries exits 2 (C7)" 2 'zero entries' "$d" check
reg_git "$d" checkout -- docs/plans/queue.md
check "registers: and with one entry it is judged" 0 reg_run "$d" check --strict

# Body validation: each rule breached once, against the same clean baseline.
P="$d/.claude/profile.yaml"
reg_body(){ # description, old, new, the message that must name the rule
  cp "$P" "$P.keep"; reg_sub "$P" "$2" "$3"
  reg_expect "registers: $1 exits 2" 2 "$4" "$d" check
  mv "$P.keep" "$P"
}
reg_body "a status in both lists" 'terminal_statuses: [Done, Dropped]' 'terminal_statuses: [Done, Dropped, Queued]' 'in both lists'
reg_body "a duplicate prefix" 'prefix: TQ' 'prefix: TD' 'already the prefix'
reg_body "a prefix on a files register" $'shape: files\n' $'shape: files\n    prefix: PL\n' 'files register has no prefix'
reg_body "a missing prefix" $'    prefix: TQ\n' '' 'required for a rows register'
reg_body "an index on a rows register" $'shape: rows\n' $'shape: rows\n    index: docs/plans/queue-index.md\n' 'sections registers only'
reg_body "a never_landed id with the wrong prefix" 'never_landed: [TK-100]' 'never_landed: [TQ-100]' "does not match the register's prefix"
reg_body "a live path that does not exist" 'live: docs/plans/queue.md' 'live: docs/plans/absent.md' 'is not tracked'
printf 'docs/plans/ignored.md\n' > "$d/.gitignore"; cp "$d/docs/plans/queue.md" "$d/docs/plans/ignored.md"
reg_body "an untracked (ignored) live path" 'live: docs/plans/queue.md' 'live: docs/plans/ignored.md' 'is not tracked'
rm -f "$d/.gitignore" "$d/docs/plans/ignored.md"
cp "$d/docs/plans/queue.md" "$d/docs/plans/untracked.md"
reg_body "an untracked (never added) live path" 'live: docs/plans/queue.md' 'live: docs/plans/untracked.md' 'is not tracked'
rm -f "$d/docs/plans/untracked.md"
check "registers: and the unbreached baseline passes" 0 reg_run "$d" check --strict

# The plan-structure gate skips the registers that live in the plans directory, and only when
# they are declared: the queue and debt files carry no Goals.
check "plan structure: declared registers in the plans directory are skipped" 0 \
  bash "$ROOT/scripts/check-plan-structure.sh" --root "$d" --strict
python3 -c 'import sys; p=sys.argv[1]; s=open(p).read(); open(p,"w").write(s[:s.index("registers:")])' "$P"
check "plan structure: with no declaration they are counted as plans" 1 \
  bash "$ROOT/scripts/check-plan-structure.sh" --root "$d" --strict

# No registers key needs no YAML library; the key with no library cannot be judged.
mkdir -p "$d/.shadow"; printf 'raise ImportError("planted: no yaml")\n' > "$d/.shadow/yaml.py"
check "registers: no registers key and no YAML library is one line and exit 0" 0 \
  env PYTHONPATH="$d/.shadow" python3 "$REG" check --strict --root "$d"
printf '%s' "$reg_decl" >> "$P"
check "registers: a registers key with no YAML library exits 2" 2 \
  env PYTHONPATH="$d/.shadow" python3 "$REG" check --root "$d"
rm -rf "$d"

# A moved, path-bearing entry still passes the hardcoding and public-readiness gates: the
# exemptions moved with it. The home path is spliced at run time, so this file stays clean.
d="$(reg_fix)"
printf '\n## TD-002. Fixed long ago\n**Date:** 2026-01-01. **Status:** Resolved by #1, 2026-01-05.\n\nIt lived at %s/projects/somewhere.\n' "$hg_home" >> "$d/docs/plans/debt.md"
printf '\n## TK-003. A closed decision\n**Date:** 2026-01-03. **Status:** Withdrawn, 2026-01-04.\n\nIt named tok-fixture-entity.\n' >> "$d/docs/decisions/log.md"
reg_run "$d" sync; reg_git "$d" add -A
[ -f "$d/docs/archive/plans/debt.md" ] && [ -f "$d/docs/archive/decisions/log.md" ] \
  && ok "registers: sync created both archives" || bad "registers: sync did not create the archives"
check "hardcoding gate: a moved path-bearing entry is still exempt in the archive" 0 \
  bash "$ROOT/gitops/lib/check-hardcoding.sh" --root "$d" --paths-block --quiet
cp "$d/docs/archive/plans/debt.md" "$d/docs/notes.md"; reg_git "$d" add -A
check "hardcoding gate: the same entry outside the archive BLOCKS" 1 \
  bash "$ROOT/gitops/lib/check-hardcoding.sh" --root "$d" --paths-block --quiet
rm -f "$d/docs/notes.md"; reg_git "$d" add -A
regtok="$(mktemp)"; printf 'tok-fixture-entity\n' > "$regtok"
check "public-readiness gate: a moved decision naming an entity is attribution, as before" 0 \
  env SCT_TOKENS_FILE="$regtok" sh -c "cd '$d' && bash '$ROOT/scripts/check-public-ready.sh'"
cp "$d/docs/archive/decisions/log.md" "$d/docs/notes.md"; reg_git "$d" add -A
check "public-readiness gate: the same text outside it BLOCKS" 1 \
  env SCT_TOKENS_FILE="$regtok" sh -c "cd '$d' && bash '$ROOT/scripts/check-public-ready.sh'"
rm -f "$regtok" "$d/docs/notes.md"; reg_git "$d" add -A

# The drift audit resolves each declared live path; the single-source gate owns register paths.
check "sct audit: declared registers that resolve are no drift" 0 \
  sh -c "cd '$d' && CLAUDE_CONFIG_HOME='$d/.none' bash '$ROOT/bin/sct' audit"
reg_git "$d" mv docs/plans/queue.md docs/plans/renamed.md
check "sct audit: a live path renamed without its declaration is drift" 1 \
  sh -c "cd '$d' && CLAUDE_CONFIG_HOME='$d/.none' bash '$ROOT/bin/sct' audit"
reg_git "$d" mv docs/plans/renamed.md docs/plans/queue.md
printf 'version: 1\nqueue: {file: docs/plans/queue.md}\n' > "$d/.claude/archive-chat.yaml"
check "single source: a manifest repeating a register path with the same value is harmless" 0 \
  sh -c "cd '$d' && bash '$ROOT/scripts/check-single-source.sh'"
printf 'version: 1\nqueue: {file: docs/plans/other.md}\n' > "$d/.claude/archive-chat.yaml"
check "single source: a manifest naming a register at another path BLOCKS" 1 \
  sh -c "cd '$d' && bash '$ROOT/scripts/check-single-source.sh'"
rm -rf "$d"

# The public reference repository's declaration, from the plan, validated rather than claimed.
d="$(mktemp -d)"; reg_init "$d"; git -C "$d" config gitops.defaultbranch main
mkdir -p "$d/.claude" "$d/reviews" "$d/docs/reports/site-revamp-2026-04" "$d/docs/plans"
printf '%sregisters:\n  adoption:\n    live: reviews/efficiency-adoption.md\n    shape: rows\n    prefix: EFF\n    live_statuses: [Hold]\n    terminal_statuses: [Adopted, Dropped]\n  findings:\n    live: docs/reports/site-revamp-2026-04/01-findings.md\n    shape: rows\n    prefix: F\n    live_statuses: [Open]\n    terminal_statuses: [Resolved, Deferred]\n  plans:\n    live: docs/plans\n    shape: files\n    live_statuses: [Planned, Started]\n    terminal_statuses: [Built, Withdrawn, Superseded]\narchive_index: docs/archive/README.md\n' "$reg_profile_head" > "$d/.claude/profile.yaml"
printf '# Adoption\n\n| Id | Proposal | Status |\n|----|----------|--------|\n| EFF-1 | Cache the build | Hold |\n' > "$d/reviews/efficiency-adoption.md"
printf '# Findings\n\nEncoded as UTF-8 throughout.\n\n| Id | Finding | Status |\n|----|---------|--------|\n| F-1 | Slow page | Open |\n' > "$d/docs/reports/site-revamp-2026-04/01-findings.md"
printf '# Revamp\n\n**Status: Started.** Requested 2026-04-01.\n' > "$d/docs/plans/revamp.md"
reg_run "$d" sync; reg_commit "$d" init
check "registers: the public reference declaration passes on a clean pair" 0 reg_run "$d" check --strict
printf '| F-2 | Broken link | Resolved 2026-05-01 |\n' >> "$d/docs/reports/site-revamp-2026-04/01-findings.md"
reg_expect "registers: and BLOCKS on a planted terminal row (C2)" 1 ' C2 ' "$d" check --strict
reg_git "$d" checkout -- .
check "registers: a token inside a longer word (UTF-8 against prefix F) is not a citation" 0 reg_run "$d" check --strict
printf 'See F-8.\n' > "$d/docs/notes.md"; reg_git "$d" add -A
reg_expect "registers: the bare token F-8 is a citation, and nothing carries it (C4)" 1 ' C4 ' "$d" check --strict
rm -rf "$d"

# The move paths. A moved plan carries the banner, keeps its links resolving, and drags every link
# to it along; a link quoted in code is text and never rewritten; a row moves with its status word
# intact; a second sync changes nothing; and a move never overwrites an archived plan.
d="$(reg_fix)"
printf '# Notes\n\nSee [the plan](plans/a-plan.md). Quoted, not live: `[the plan](plans/a-plan.md)`.\n' > "$d/docs/notes.md"
printf '\nIts log is [here](../decisions/log.md); quoted: `[log](../decisions/log.md)`.\n' >> "$d/docs/plans/a-plan.md"
reg_sub "$d/docs/plans/a-plan.md" '**Status: Planned.** Requested 2026-01-01.' '**Status: Built.** 2026-02-01, every step landed.'
printf '\n## TK-003. Quoted\n**Date:** 2026-01-03. **Status:** Withdrawn, 2026-01-04.\n\nThe template said `[architecture](docs/architecture.md)` and linked [the plan](../plans/a-plan.md).\n' >> "$d/docs/decisions/log.md"
printf '| TQ-2 | Second | Done 2026-02-01, by #9 |\n' >> "$d/docs/plans/queue.md"
reg_commit "$d" closed
python3 "$REG" sync --root "$d" >/dev/null 2>&1; reg_git "$d" add -A
[ ! -e "$d/docs/plans/a-plan.md" ] && [ -f "$d/docs/archive/plans/a-plan.md" ] \
  && ok "registers: sync moves a Built plan into the archive" || bad "registers: sync did not move the Built plan"
head -1 "$d/docs/archive/plans/a-plan.md" > "$d/.first"
grep -qxF '<!-- ARCHIVE: closed entries, kept for history and audit. Nothing here binds. Regular work reads docs/plans. -->' "$d/.first" \
  && ok "registers: a moved plan opens with the banner naming its live directory" || bad "registers: a moved plan has no banner"
rm -f "$d/.first"
grep -qF 'Its log is [here](../../decisions/log.md)' "$d/docs/archive/plans/a-plan.md" \
  && ok "registers: a moved plan's own link is recomputed" || bad "registers: a moved plan's own link was not recomputed"
grep -qF 'quoted: `[log](../decisions/log.md)`' "$d/docs/archive/plans/a-plan.md" \
  && ok "registers: a link quoted in code inside a moved plan is copied verbatim" || bad "registers: sync rewrote a code-span link inside a moved plan"
grep -qF 'See [the plan](archive/plans/a-plan.md).' "$d/docs/notes.md" \
  && ok "registers: a link to a moved plan follows it" || bad "registers: a link to the moved plan was not rewritten"
grep -qF 'Quoted, not live: `[the plan](plans/a-plan.md)`.' "$d/docs/notes.md" \
  && ok "registers: a link to the plan quoted in code elsewhere is left alone" || bad "registers: sync rewrote a code-span link in a referring file"
grep -qF 'The template said `[architecture](docs/architecture.md)` and linked [the plan](../plans/a-plan.md).' "$d/docs/archive/decisions/log.md" && [ -f "$d/docs/archive/decisions/../plans/a-plan.md" ] \
  && ok "registers: a moved section keeps its code span verbatim and recomputes its live link" || bad "registers: a moved section was not verbatim outside its links"
grep -qF '| TQ-2 | Second | Done 2026-02-01, by #9 |' "$d/docs/archive/plans/queue.md" && ! grep -qF 'TQ-2' "$d/docs/plans/queue.md" \
  && ok "registers: a terminal row moves with its status cell unchanged" || bad "registers: the terminal row did not move verbatim"
check "registers: after every move the pairs pass --strict" 0 reg_run "$d" check --strict
reg_commit "$d" moved
python3 "$REG" sync --root "$d" >/dev/null 2>&1
[ -z "$(git -C "$d" status --porcelain)" ] && ok "registers: a second sync changes nothing" \
  || bad "registers: a second sync changed the tree: $(git -C "$d" status --porcelain | head -3)"
# A second plan of the same name, now Built: the move is refused before anything is written.
cp "$d/docs/archive/plans/a-plan.md" "$d/.kept"
printf '# A plan, again\n\n**Status: Built.** 2026-03-01.\n\n## Goals\n\ng.\n\n## Success criteria\n\nc.\n' > "$d/docs/plans/a-plan.md"
reg_expect "registers: sync refuses to overwrite an archived plan of the same name" 2 'already holds an archived plan' "$d" sync
cmp -s "$d/.kept" "$d/docs/archive/plans/a-plan.md" && [ -f "$d/docs/plans/a-plan.md" ] \
  && ok "registers: and the refusal leaves both files as they were" || bad "registers: the refused move changed a file"
rm -f "$d/.kept" "$d/docs/plans/a-plan.md"
# A host's vendored toolkit carries the toolkit's own ids; the host cannot fix them, so C4 skips it.
mkdir -p "$d/.claude/toolkit/config"; printf 'decision: TK-999\n' > "$d/.claude/toolkit/config/defaults.yaml"; reg_git "$d" add -A
check "registers: a token inside the vendored toolkit is not a citation" 0 reg_run "$d" check --strict
printf 'decision: TK-999\n' > "$d/docs/notes2.md"; reg_git "$d" add -A
reg_expect "registers: the same token in the host's own docs BLOCKS (C4)" 1 ' C4 ' "$d" check --strict
rm -rf "$d"

# sct init writes the default block commented out. Commented, nothing is declared; uncommented
# in a repository with none of its files, the gate refuses to call that a pass.
d="$(mktemp -d)"; reg_init "$d"
( cd "$d" && CLAUDE_CONFIG_HOME="$d/.none" bash "$ROOT/bin/sct" init ) >/dev/null 2>&1
grep -q '^# registers:' "$d/.claude/profile.yaml" && ok "sct init writes the default registers block, commented out" \
  || bad "sct init wrote no commented registers block"
check "registers: the commented default declares nothing, exit 0" 0 reg_run "$d" check --strict
python3 -c 'import re,sys; p=sys.argv[1]; s=open(p).read(); a=s.index("# registers:"); b=s.index("# archive_index:"); b=s.index("\n", b); open(p,"w").write(s[:a]+re.sub(r"(?m)^# ", "", s[a:b])+s[b:])' "$d/.claude/profile.yaml"
reg_expect "registers: the default block uncommented with no live files exits 2 (C7)" 2 'is not tracked' "$d" check
rm -rf "$d"

# ---- no producer piped into an early-exiting grep -----------------------------------------
# Under pipefail, `producer | grep -q` exits at grep's first match, the producer's next write
# dies of SIGPIPE, and the pipeline reads as no match. It failed PR #170's first CI run on a
# passing case, and hid every BREAKING CHANGE footer from check-version-bump.sh on long ranges
# (#172), and let both PreToolUse guards allow a refused command followed by a long heredoc.
# Read through a here-string instead: grep -q PATTERN <<<"$out". Blocking everywhere: hooks/
# and lib/ were advisory until their count reached zero (docs/deprecation.md, gate promotions).
printf '\nno producer piped into grep -q\n'
pipe_grep_q() { # NUL-separated files on stdin -> every non-comment `| grep -q` line, nothing when clean
  xargs -0 grep -HnE '(^|[^|])\|[[:space:]]*grep([[:space:]][^|]*)?[[:space:]](-[A-Za-z]*[qm][A-Za-z0-9]*([[:space:]]|$)|--quiet|--silent|--max-count)' -- 2>/dev/null \
    | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' || true
}
tmpPG="$(mktemp -d)" pg_bar='|'   # the bar is spliced in, or the guard would find its own fixtures
printf '%s\n' "printf '%s' \"\$out\" $pg_bar grep -q x && echo y" > "$tmpPG/piped"
printf '%s\n' "git log --format=%B \"\$r\" ${pg_bar}grep -Eq '^BREAKING'" > "$tmpPG/piped-cmd"
printf '%s\n' 'grep -q x <<<"$out" && echo y' \
              '# Here-strings, not `printf | grep -q`.' \
              '[ -f a ] || grep -q x b' \
              "printf '%s' \"\$out\" $pg_bar grep -c x" > "$tmpPG/clean"
[ -n "$(printf '%s\0' "$tmpPG/piped" | pipe_grep_q)" ] && ok "the guard finds a value piped into grep -q" \
  || bad "the guard missed printf | grep -q"
[ -n "$(printf '%s\0' "$tmpPG/piped-cmd" | pipe_grep_q)" ] && ok "the guard finds a command piped into grep -Eq" \
  || bad "the guard missed a command piped into grep -Eq"
[ -z "$(printf '%s\0' "$tmpPG/clean" | pipe_grep_q)" ] && ok "the guard passes here-strings, comments, || and a full reader" \
  || bad "the guard fired on a safe form: $(printf '%s\0' "$tmpPG/clean" | pipe_grep_q)"
rm -rf "$tmpPG"
# The file list is checked first: an empty one (no git, wrong root) would pass vacuously.
pg_files="$(cd "$ROOT" && git ls-files -- tests/run.sh scripts gitops hooks lib 2>/dev/null | grep -c .)"
[ "${pg_files:-0}" -gt 10 ] && ok "the guard reads this repository's suite, scripts, gitops, hooks and lib ($pg_files files)" \
  || bad "the guard found no files to read under $ROOT"
pg_block="$(cd "$ROOT" && git ls-files -z -- tests/run.sh scripts gitops hooks lib | pipe_grep_q)"
[ -z "$pg_block" ] && [ "${pg_files:-0}" -gt 10 ] && ok "no producer is piped into grep -q in tests/run.sh, scripts/, gitops/, hooks/ or lib/" \
  || bad "a producer is piped into grep -q, read it through a here-string: $pg_block"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -gt 0 ] && exit 1
exit 0
