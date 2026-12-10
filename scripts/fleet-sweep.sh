#!/usr/bin/env bash
# Fleet sweep (Goal G6, TK-008). The scheduled entry point.
#
# Walks the repository registry, reports coverage and staleness, and prepares one branch per
# stale repository. It NEVER merges and never pushes: autonomy belongs in discovery and
# preparation, not in the merge. A toolkit change reaching every repository unreviewed means one
# bad hook can block the whole fleet before anyone sees it.
#
# Reached as `sct sweep [--prepare]`, which is what a schedule should name: the tool, not this
# path. Running the file directly still works.
#
# Usage: fleet-sweep.sh [--prepare]   (--prepare creates branches; default is report-only)
set -uo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

# Read EVERY argument, and refuse the ones this does not understand. Testing only $1 against
# --prepare meant a typo, or a flag in second position, was discarded in silence: the sweep
# reported, prepared nothing, and exited 0, which is indistinguishable from a fleet with nothing
# to prepare. A scheduled job nobody watches must fail loudly or not at all.
prepare=0
while [ $# -gt 0 ]; do
  case "$1" in
    --prepare) prepare=1; shift ;;
    -h|--help) printf 'usage: fleet-sweep.sh [--prepare]\n'; exit 0 ;;
    *) sct_block "unknown argument '$1'"; sct_note "usage: fleet-sweep.sh [--prepare]"; exit 2 ;;
  esac
done
home="$(sct_home)"
reg="${CLAUDE_CONFIG_HOME:-$HOME/.claude}/config/gitops-tiers.json"

[ -r "$reg" ] || { sct_block "no repository registry at $reg"; exit 1; }
sct_need jq || exit 2

printf 'fleet sweep, toolkit checkout %s, newest release %s\n' "$(sct_version)" "$(sct_latest_release || true)"

# The sweep reports on the fleet using whatever this checkout has. Scheduled, that checkout may
# be sitting on somebody's feature branch, and the report would then describe the fleet through
# unmerged code without saying so. Say so (TK-073).
sweep_branch="$(git -C "$home" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
sweep_default="$(git -C "$home" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||')"
[ -n "$sweep_default" ] || sweep_default=main
if [ -n "$sweep_branch" ] && [ "$sweep_branch" != "$sweep_default" ]; then
  sct_warn "the toolkit checkout is on '$sweep_branch', not '$sweep_default'"
  sct_note "this report reflects that branch's code, which may be unmerged"
fi
printf '\n'
bash "$home/bin/sct" audit --all || true

[ "$prepare" -eq 0 ] && {
  printf '\nReport only. Re-run with `sct sweep --prepare` to create update branches.\n'
  exit 0
}

# A SWEEP MOVES REPOSITORIES TO A RELEASE, AND ONLY TO A RELEASE (TK-126). On 2026-09-03 a
# --prepare run while VERSION led the tag committed "update to 0.7.1" into four repositories whose
# lockfiles recorded v0.7.0-5-gcdac84d, code that was never released. `sct vendor` now reads the
# newest release tag's own tree, so the branch name, the commit message and the lockfile all
# carry the same number. The one way round that is the checkout override, refused here because
# this is the caller that writes into many repositories at once.
if [ "${SCT_VENDOR_FROM:-}" = checkout ]; then
  sct_block "SCT_VENDOR_FROM=checkout is set, and a sweep vendors releases only"
  sct_note "unset it; a repository that wants unreleased code runs 'sct vendor --unreleased' itself"
  exit 1
fi
latest="$(sct_latest_release)"
[ -n "$latest" ] || { sct_block "the toolkit has no release tag, so there is nothing to sweep to"; sct_note "cut one with: sct release"; exit 1; }
rel="${latest#v}"

printf '\npreparing update branches to %s\n' "$rel"
prepared=0
while IFS= read -r repo; do
  repo="${repo/#\~/$HOME}"
  [ -d "$repo/.git" ] || continue
  name="$(basename "$repo")"

  # PREPARED IN A WORKTREE OF ITS OWN, NEVER IN THE CHECKOUT. This used to switch the
  # repository's own checkout onto the update branch and leave it there. Sessions work in those
  # checkouts, and on 2026-10-23 one was running in a client repository the sweep was about to
  # move: everything it committed afterwards would have landed on the update branch. `sct adopt`
  # already prepares beside the checkout for the same reason. The worktree is cut from the
  # default branch, after a fetch, so neither the checkout's branch nor its in-progress work is
  # involved, and a dirty checkout is no longer a reason to skip.
  git -C "$repo" fetch --quiet origin 2>/dev/null || sct_note "$name: could not fetch origin; preparing from the cached default branch"
  def=""
  for cand in "$(git -C "$repo" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)" origin/main origin/master; do
    [ -n "$cand" ] && git -C "$repo" rev-parse --verify --quiet "$cand^{commit}" >/dev/null 2>&1 && { def="$cand"; break; }
  done
  # Adoption is checked before anything is said about a missing default branch. A registry
  # repository with no commits at all (url-savior, 2026-10-23) has no default branch AND is not
  # adopted, and a warning about the first is noise when the second already means "not ours to
  # sweep". With no default branch, the checkout and HEAD are the only places a pin can be.
  if [ -z "$def" ]; then
    if [ -e "$repo/.claude/toolkit.lock" ] || git -C "$repo" cat-file -e "HEAD:.claude/toolkit.lock" 2>/dev/null; then
      sct_warn "$name: no default branch to prepare from, skipped"
    fi
    continue
  fi

  # The pin is the repository's, read from its default branch (TK-097); the checkout may be on
  # a feature branch that predates or postdates it.
  lock="$(git -C "$repo" show "$def:.claude/toolkit.lock" 2>/dev/null || true)"
  [ -n "$lock" ] || continue                      # not adopted: adoption is a human decision
  have="$(sed -n 's/^version:[[:space:]]*//p' <<<"$lock" | tr -d '"' | head -1)"
  profile="$(sed -n 's/^profile:[[:space:]]*//p' <<<"$lock" | tr -d '"' | head -1)"
  [ -n "$have" ] || continue
  # Only a repository BEHIND A RELEASE is swept. One pinned to unreleased commits is not behind
  # anything an operator can act on, and sweeping it would open a pull request per repository
  # every time anything merged (TK-072).
  case "$(sct_pin_state "$have")" in behind*) ;; *) continue ;; esac

  branch="chore/toolkit-$rel"
  wt="$repo--toolkit-$rel"
  [ -e "$wt" ] && { sct_warn "$name: $wt exists, skipped"; continue; }
  if git -C "$repo" rev-parse --verify --quiet "refs/heads/$branch" >/dev/null; then
    sct_warn "$name: branch $branch exists, skipped"; continue
  fi
  git -C "$repo" worktree add -q -b "$branch" "$wt" "$def" 2>/dev/null || { sct_warn "$name: could not create a worktree at $wt, skipped"; continue; }
  # A WORKTREE HOLDS ONLY TRACKED FILES, and a repository whose hooks run in a container may
  # need an ignored one to start that container. On 2026-10-23 the site repository refused the
  # 0.9.1 commit because its compose file declares `env_file: .env`, and `.env` exists only in
  # the main checkout. The rule, shared with `sct adopt`, is in lib/common.sh (TK-129): the
  # tracked template, never the checkout's secrets. A hook that needs the real values still
  # fails, and says so below.
  while IFS= read -r envf; do
    [ -n "$envf" ] && sct_note "$name: $envf made from its tracked $envf.example in the worktree"
  done <<< "$(sct_env_from_template "$wt")"
  # The repository's own profile, never the default: vendoring `gates` over a `full` pin would
  # remove its skills and agents in a commit titled as an update.
  if ! ( cd "$wt" && bash "$home/bin/sct" vendor --profile "${profile:-gates}" >/dev/null ); then
    sct_warn "$name: vendor failed, nothing kept"
    git -C "$repo" worktree remove --force "$wt" >/dev/null 2>&1; git -C "$repo" branch -q -D "$branch" 2>/dev/null || true
    continue
  fi

  # The repository's own gate decides whether this upgrade is safe for it.
  check="$(git -C "$repo" config --get gitops.repocheck || true)"
  if [ -n "$check" ]; then
    if ( cd "$wt" && eval "$check" >/dev/null 2>&1 ); then verdict="gate passed"; else verdict="GATE FAILED"; fi
  else
    verdict="no gate configured"
  fi
  git -C "$wt" add -A >/dev/null
  if ! git -C "$wt" commit -q -m "chore(toolkit): update to $rel

Prepared by the fleet sweep. $verdict.
Changelog entries between $have and $rel are in the toolkit repository."; then
    sct_warn "$name: the commit was refused; the worktree at $wt is left as it is to inspect"
    sct_note "its hook output is above; a hook needing values no tracked template holds is committed there by hand"
    continue
  fi
  printf '  %-40s %s -> %s  (%s)  %s\n' "$name" "$have" "$rel" "$verdict" "$wt"
  prepared=$((prepared+1))
done < <(jq -r '.repos | keys[]' "$reg" 2>/dev/null)

printf '\n%d branch(es) prepared locally, each in its own worktree beside its repository.\n' "$prepared"
printf 'Nothing pushed, nothing merged, and no checkout moved. Review each, then open its pull request\n'
printf 'from its worktree; remove the worktree once the pull request is open.\n'
