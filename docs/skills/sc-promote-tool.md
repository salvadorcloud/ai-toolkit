# sc-promote-tool

Promote a project-local skill or agent into the versioned mac_dot_files dotfiles as a project-agnostic, user-level tool.

## When to use / trigger

"make this a global skill", "promote this skill/agent", "port this to my dotfiles", "bring this into mac_dot_files", "generalise this tool", "make this project-agnostic", "lift this skill out of the repo", "I want this skill everywhere", or when pointing at a `.claude/skills/<name>/` or `.claude/agents/<name>.md`.

## Reads

- The source tool (`SKILL.md` + bundled files, or the agent `.md`) and its whole project coupling (grep for absolute/`~`/`$HOME`/repo-name paths).
- `~/.claude/config/projects.json` and the reference implementations (sc-content-review, sc-efficiency-review).

## Writes

- The generalised tool under `claude/skills/<name>/` or `claude/agents/<name>.md` (live via symlink), new `projects.json` entries, and a scaffolded per-repo manifest at `<src-repo>/.claude/<name>.yaml`.

## Calls / called by

- Spawns no agents. May promote dependent sub-agents and flag non-global sibling skills it calls.

## Key rules / guardrails

- A user-level tool must work in any project with zero hardcoded coupling; when in doubt, push it to the manifest.
- Don't import repo-only structures; don't weaken a guardrail in the move (a generalised tool is not a relaxed one).
- Don't delete the source unless asked; don't commit on the user's behalf (PR-only).
- Promotion is generalisation, not a rewrite of behaviour.

## Invocation

`/sc-promote-tool`

Source: ../../skills/sc-promote-tool/SKILL.md
