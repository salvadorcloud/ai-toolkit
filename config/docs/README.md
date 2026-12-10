# Docs config area

The canonical home for the fleet documentation standard. Reachable as
`~/.claude/config/docs/` via the dotfiles symlink; versioned in `mac_dot_files`.

| File | Role |
|------|------|
| [standard.md](standard.md) | The documentation standard every repo is judged against: README anatomy, docs folder structure, page anatomy, naming, links, freshness, tier rules, and the canonical severity map. |
| [check-docs.py](check-docs.py) | Stdlib-only deterministic gate: skills/agents/rules parity, orphans, per-directory indexes, links (file and directory) and anchors, required pages, naming, fences. The default gate when a repo's manifest names no `parity_check`. |
| [templates/](templates/) | Skeletons sc-docs-sync scaffolds from: root README, docs index, features-and-usage, architecture, security, conventions, a plan, and a register in its two shapes (sections and rows). Placeholders are `TODO(docs-sync)` markers, which the checker flags until resolved. |

Who reads this area:

- the `sc-docs-sync` skill, when it scaffolds, syncs, and validates a repo's docs;
- the `sc-docs-auditor` agent, when it judges one repo read-only (fleet audits fan it
  out per repo).

How a repo adopts the standard: nothing to copy. The optional per-repo manifest
`.claude/docs-sync.yaml` maps the repo's paths (docs root, reference root, required
pages, exclusions) onto the standard; zero-config defaults apply without it. Templates
assume default paths; sc-docs-sync adapts links to the manifest when scaffolding. A repo
that wants the deterministic gate in CI commits its own copy of the checker and names it
in the manifest's `parity_check`; that copy then takes precedence over this shipped one.
