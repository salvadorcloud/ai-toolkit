#!/usr/bin/env bash
# Machine-level install: link the toolkit into the Claude Code config home.
#
# Idempotent. Re-running produces no changes. Never touches Claude Code runtime files
# (settings.json, sessions, projects, history, plugins): those belong to the application, and a
# symlink over one loses state the application wrote itself.
#
# Pre-existing real files are BACKED UP, never deleted. An installer that destroys something a
# user cannot recover is not idempotent, it is merely repeatable.
#
# WHY skills/, agents/ AND config/ ARE MERGE POINTS, NOT SYMLINKS.
# The toolkit ships generic tools. An instance legitimately has its own: a skill bound to one
# engagement, a voice profile, a disclosure registry. Linking the whole directory to the toolkit
# would make the instance's own tools unreachable, and linking it to the instance would hide the
# toolkit's. So these three are real directories holding one symlink per item, and both sides
# stay visible. Where a name exists on both sides the INSTANCE wins, and the installer says so:
# an instance must be able to override a fleet tool, but never silently.
#
# Usage: install.sh [--instance DIR] [--dry-run]
#   --instance DIR   the private overlay holding this machine's own data and tools.
#                    Remembered in <config home>/instance-path, so later runs need no flag.
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_HOME="${CLAUDE_CONFIG_HOME:-$HOME/.claude}"
INSTANCE=""
DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --instance) INSTANCE="${2:-}"; shift 2 ;;
    --dry-run) DRY=1; shift ;;
    -h|--help) sed -n '2,22p' "$0"; exit 0 ;;
    *) echo "install: unknown argument $1" >&2; exit 2 ;;
  esac
done
mkdir -p "$CLAUDE_HOME"

# Remember the overlay location rather than hardcoding one: this file must work on a machine
# that lays its projects out differently (no absolute paths in tooling).
if [ -z "$INSTANCE" ] && [ -r "$CLAUDE_HOME/instance-path" ]; then
  INSTANCE="$(cat "$CLAUDE_HOME/instance-path")"
fi
if [ -n "$INSTANCE" ]; then
  INSTANCE="${INSTANCE/#\~/$HOME}"
  [ -d "$INSTANCE" ] || { echo "install: --instance is not a directory: $INSTANCE" >&2; exit 2; }
fi

say() { printf '%s\n' "$*"; }
run() { [ "$DRY" -eq 1 ] || "$@"; }

link() {
  local src="$1" dst="$2" label="${3:-}"
  if [ -L "$dst" ]; then
    if [ "$(readlink "$dst")" = "$src" ]; then say "ok:      ${dst#"$HOME"/}${label:+  ($label)}"; return; fi
    run rm "$dst"
  elif [ -e "$dst" ]; then
    local bak="$dst.bak.$(date +%Y%m%d%H%M%S)"
    say "backup:  ${dst#"$HOME"/} -> $(basename "$bak")"
    run mv "$dst" "$bak"
  fi
  run ln -s "$src" "$dst"
  say "linked:  ${dst#"$HOME"/}${label:+  ($label)}"
}

# Whole-directory links: these have no instance counterpart.
for d in gitops hooks schemas lib; do
  link "$REPO_DIR/$d" "$CLAUDE_HOME/$d"
done

# Merge points. Toolkit first, then the overlay, which may override.
merge_dir() { # <subdir> <toolkit source> <overlay source or empty>
  # Split declarations: bash 3.2, which is what macOS ships, does not reliably see an
  # earlier name from the same `local` statement under `set -u`.
  local sub="$1"
  local tk="$2"
  local ov="${3:-}"
  local dest="$CLAUDE_HOME/$sub"
  if [ -L "$dest" ]; then
    say "unlink:  ${dest#"$HOME"/} (was a whole-directory link; becoming a merge point)"
    run rm "$dest"
  fi
  run mkdir -p "$dest"
  # Drop stale links that point at neither side any more, so a removed tool disappears.
  local existing
  for existing in "$dest"/*; do
    [ -L "$existing" ] || continue
    local tgt; tgt="$(readlink "$existing")"
    case "$tgt" in "$tk"/*|"$ov"/*) ;; *) say "stale:   removing ${existing#"$HOME"/} -> $tgt"; run rm "$existing" ;; esac
    [ -e "$existing" ] || { say "stale:   removing broken ${existing#"$HOME"/}"; run rm -f "$existing"; }
  done
  local item name
  for item in "$tk"/*; do
    [ -e "$item" ] || continue
    link "$item" "$dest/$(basename "$item")"
  done
  [ -n "$ov" ] || return 0
  for item in "$ov"/*; do
    [ -e "$item" ] || continue
    name="$(basename "$item")"
    if [ -e "$tk/$name" ]; then
      say "OVERRIDE: $sub/$name comes from the instance overlay, not the toolkit"
    fi
    link "$item" "$dest/$name" "instance"
  done
}

merge_dir skills "$REPO_DIR/skills" "${INSTANCE:+$INSTANCE/skills}"
merge_dir agents "$REPO_DIR/agents" "${INSTANCE:+$INSTANCE/agents}"

# config/ merges shipped defaults with instance data the toolkit deliberately does not hold.
if [ -L "$CLAUDE_HOME/config" ]; then
  say "unlink:  .claude/config (was a whole-directory link; becoming a merge point)"
  run rm "$CLAUDE_HOME/config"
fi
run mkdir -p "$CLAUDE_HOME/config"
# NOT `voice`: it is a merge point below. Linking it as a whole directory here would make
# the later per-item merge write THROUGH the symlink into this repository's own source
# tree, which is exactly what happened the first time this was written.
for c in docs regulatory defaults.yaml evidence-vocabulary.md style-blocking-paths.txt execution-doctrine.md run-record.md; do
  [ -e "$REPO_DIR/config/$c" ] && link "$REPO_DIR/config/$c" "$CLAUDE_HOME/config/$c"
done
if [ -n "$INSTANCE" ] && [ -d "$INSTANCE/config" ]; then
  for c in "$INSTANCE/config"/*; do
    [ -e "$c" ] || continue
    name="$(basename "$c")"
    case "$name" in docs|regulatory) continue ;; esac   # shipped by the toolkit
    case "$name" in voice) continue ;; esac   # handled by merge_dir below
    link "$c" "$CLAUDE_HOME/config/$name" "instance"
  done
fi

# scripts/ merges too: sc-secret and sc-env ship here, an instance may add its own.
merge_dir scripts "$REPO_DIR/scripts" "${INSTANCE:+$INSTANCE/scripts}"
merge_dir config/voice "$REPO_DIR/config/voice" "${INSTANCE:+$INSTANCE/config/voice}"

# Instance-only: the secret store and the user-level CLAUDE.md.
if [ -n "$INSTANCE" ]; then
  [ -d "$INSTANCE/secrets" ] && link "$INSTANCE/secrets" "$CLAUDE_HOME/secrets" "instance"
  [ -e "$INSTANCE/CLAUDE.md" ] && link "$INSTANCE/CLAUDE.md" "$CLAUDE_HOME/CLAUDE.md" "instance"
  run sh -c "printf '%s\n' \"$INSTANCE\" > \"$CLAUDE_HOME/instance-path\""
fi

# ~/.local/bin/sct IS MACHINE-GLOBAL MUTABLE STATE, SHARED BY EVERY REPOSITORY AND EVERY SESSION.
#
# This line is the only writer to it anywhere in the toolkit, and it points the whole machine at
# whatever checkout the installer happened to run from. Run from a session worktree it silently
# redirects every repository to an unmerged branch, and nobody need have decided anything.
#
# That happened. A client engagement repository, correctly pinned to a released tag, had its
# pre-push guard refuse every push on a drift signal measured against an unrelated feature
# branch, and unreleased work was briefly vendored into it. The fleet already treats the forge
# CLI's active account as not-to-be-touched for exactly this reason; a symlink on PATH is the
# same class of state and had none of the same care.
#
# So a linked worktree does not get to repoint the machine. It is refused with the two commands
# that do the right thing instead: install from the canonical checkout, or put the worktree's
# bin on PATH for one shell, where the scope matches the intent.
sct_worktree_is_linked() {
  local gd cd_
  gd="$(git -C "$REPO_DIR" rev-parse --absolute-git-dir 2>/dev/null || true)"
  cd_="$(git -C "$REPO_DIR" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
  [ -n "$gd" ] && [ -n "$cd_" ] && [ "$gd" != "$cd_" ]
}
mkdir -p "$HOME/.local/bin"
if sct_worktree_is_linked && [ "${SCT_ALLOW_WORKTREE_LINK:-}" != "1" ]; then
  say "SKIPPED: ~/.local/bin/sct  (this is a linked worktree, not the canonical checkout)"
  say "         pointing the machine at a worktree redirects every repository on it."
  say "         canonical install:  cd $(git -C "$REPO_DIR" rev-parse --path-format=absolute --git-common-dir 2>/dev/null | sed 's|/\.git$||') && ./install.sh"
  say "         this shell only:    export PATH=\"$REPO_DIR/bin:\$PATH\""
  say "         override anyway:    SCT_ALLOW_WORKTREE_LINK=1 ./install.sh"
else
  link "$REPO_DIR/bin/sct" "$HOME/.local/bin/sct"
fi

if [ "$DRY" -eq 0 ]; then
  chmod +x "$REPO_DIR/bin/"* "$REPO_DIR/scripts/"* "$REPO_DIR/hooks/"* 2>/dev/null || true
  chmod +x "$REPO_DIR/gitops/hooks/"* "$REPO_DIR/gitops/lib/"* "$REPO_DIR/gitops/setup-gitops.sh" 2>/dev/null || true
fi

say ""
missing=0
while IFS= read -r p; do
  [ -n "$p" ] || continue
  case "$p" in */) continue ;; esac
  [ -e "$CLAUDE_HOME/${p#config/}" ] || [ -e "$CLAUDE_HOME/$p" ] || { say "instance data absent: $p"; missing=$((missing+1)); }
done < <(awk '/^[[:space:]]*-[[:space:]]*path:/ { sub(/^[[:space:]]*-[[:space:]]*path:[[:space:]]*/,""); print }' "$REPO_DIR/instance-manifest.yaml" 2>/dev/null)
[ "$missing" -gt 0 ] && say "$missing instance file(s) not installed. This repository ships templates only (config/*.example)."

say ""
[ "$DRY" -eq 1 ] && say "DRY RUN: nothing was changed."
say "toolkit $(cat "$REPO_DIR/VERSION" 2>/dev/null) -> ${CLAUDE_HOME#"$HOME"/}${INSTANCE:+, overlay ${INSTANCE#"$HOME"/}}"
say "note: settings.json is a runtime file and is deliberately not managed here."
