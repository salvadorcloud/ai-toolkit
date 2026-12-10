#!/usr/bin/env bash
# Symlink user-level Claude Code tooling from this repo into ~/.claude.
# Idempotent: re-running produces no changes. Never touches Claude Code runtime
# files (settings.json, sessions, projects, history, plugins). Pre-existing real
# files/dirs at a target path are backed up, never deleted.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_HOME="${CLAUDE_HOME:-$HOME/.claude}"
mkdir -p "$CLAUDE_HOME"

link() {
  local src="$1" dst="$2"
  if [ -L "$dst" ]; then
    if [ "$(readlink "$dst")" = "$src" ]; then
      echo "ok:      $dst"
      return
    fi
    rm "$dst"
  elif [ -e "$dst" ]; then
    local bak="$dst.bak.$(date +%Y%m%d%H%M%S)"
    echo "backup:  $dst -> $bak"
    mv "$dst" "$bak"
  fi
  ln -s "$src" "$dst"
  echo "linked:  $dst -> $src"
}

link "$REPO_DIR/CLAUDE.md" "$CLAUDE_HOME/CLAUDE.md"
link "$REPO_DIR/skills"    "$CLAUDE_HOME/skills"
link "$REPO_DIR/agents"    "$CLAUDE_HOME/agents"
link "$REPO_DIR/config"    "$CLAUDE_HOME/config"
# hooks/ carries the machine-wide no-outward-send guard. Its wiring lives in
# ~/.claude/settings.json, which this installer deliberately does not manage: that
# file is a Claude Code runtime file holding UI state the app writes itself, so it
# is merged by hand rather than replaced by a symlink.
link "$REPO_DIR/hooks"     "$CLAUDE_HOME/hooks"
link "$REPO_DIR/gitops"    "$CLAUDE_HOME/gitops"
link "$REPO_DIR/scripts"   "$CLAUDE_HOME/scripts"
link "$REPO_DIR/secrets"   "$CLAUDE_HOME/secrets"

# Make gitops hooks, helper scripts, and installer executable (no-op if already set).
chmod +x "$REPO_DIR/gitops/hooks/"* "$REPO_DIR/gitops/setup-gitops.sh" 2>/dev/null || true
chmod +x "$REPO_DIR/gitops/lib/"* "$REPO_DIR/scripts/"* "$REPO_DIR/hooks/"* 2>/dev/null || true
# The secrets store holds 0600 files; keep the directory owner-only (on the source dir, not
# a mkdir over the symlink target).
chmod 700 "$REPO_DIR/secrets" 2>/dev/null || true
