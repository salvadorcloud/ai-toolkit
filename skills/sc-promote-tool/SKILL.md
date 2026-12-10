---
name: sc-promote-tool
description: >-
  Promote a project-local skill or agent into the versioned mac_dot_files dotfiles as a
  project-agnostic, user-level tool — the same move that turned book-builder's book-review into
  sc-content-review and the in-repo optimiser into sc-efficiency-review. Use when the user says
  "make this a global skill", "promote this skill/agent", "port this to my dotfiles", "bring
  this into mac_dot_files", "generalise this tool", "make this project-agnostic", "lift this
  skill out of the repo", "I want this skill everywhere", or points at a `.claude/skills/<name>/`
  or `.claude/agents/<name>.md` in a project and wants it reusable across all projects. Inventories
  the project coupling, decides what becomes a per-repo manifest vs a `projects.json` path vs a
  shared global resource, rewrites the tool generic, places it under `claude/`, and leaves a
  scaffolded manifest in the origin repo so it still works there. Ends with one VERDICT line.
requires:
  skills: [sc-nda-check, sc-review-loop]
  toolkit: [config/voice/core.md, scripts/sc-secret]
  instance: [config/projects.json, config/secrets-registry.yaml]
  commands: [git]
  # Named as worked EXAMPLES of tools this skill's move has already produced.
  mentions_only: [sc-content-review, sc-efficiency-review]
---

# sc-promote-tool

Takes a tool that was born inside one project — a skill under `<repo>/.claude/skills/<name>/`
or an agent at `<repo>/.claude/agents/<name>.md` — and re-expresses it as a **project-agnostic,
user-level tool** living in the versioned `mac_dot_files` repo (`claude/skills/` or
`claude/agents/`, symlinked to `~/.claude/`). The promoted tool keeps a generic engine and
pushes every project specific into a **per-repo manifest**, exactly the way `sc-content-review`
generalised book-builder's `book-review` and `sc-efficiency-review` generalised the in-repo
optimiser.

> Reference implementations to mirror, not diverge from: `claude/skills/sc-content-review/SKILL.md`
> and `claude/skills/sc-efficiency-review/SKILL.md`. They are the canonical shape of a promoted
> tool — manifest-resolution preamble, `${...}` path resolution, per-repo `.claude/<name>.yaml`
> schema, generic body, boundaries. Match them.

## The one rule that governs every decision

**A user-level tool must work in any project with zero hardcoded coupling.** No absolute paths,
no project names baked into logic, no reference to a structure that exists in only one repo.
Anything project-specific is *resolved at runtime* — from `~/.claude/config/projects.json` (paths)
or from the current repo's manifest (everything else). If a coupling cannot be resolved that way,
it does not belong in the promoted tool; it belongs in the manifest or stays behind. When unsure
whether something is portable, treat it as project-specific and lift it into the manifest rather
than freezing one project's assumption into a global tool.

## 1. Identify the source tool and its kind

- Take the target from the user. Determine the **kind**:
  - **skill** — a directory `<src-repo>/.claude/skills/<name>/` containing `SKILL.md` (and
    possibly scripts, references, assets);
  - **agent** — a single file `<src-repo>/.claude/agents/<name>.md` with `name`/`description`/
    `tools`/`model` frontmatter.
- Read the whole source. For a skill, read `SKILL.md` and list every bundled file. Note any
  **sub-agents** it spawns (e.g. `cr-*` lenses) and any **sibling skills** it calls — these are
  dependencies that may need promoting too.
- Check it is not already promoted: if a tool of the same name exists under `claude/skills/` or
  `claude/agents/`, this is an **update**, not a new promotion — diff against it rather than
  overwriting blind, and reconcile.

## 2. Pin the two repos

- **Source repo root:** `git rev-parse --show-toplevel` from where the source tool lives. Call it
  `<src-repo>`.
- **Destination:** the `mac_dot_files` repo. Resolve `${projects.mac_dot_files}` from
  `~/.claude/config/projects.json` (no fallback: an unresolved key is a stop). Promoted skills go
  to `claude/skills/<name>/`, agents to `claude/agents/<name>.md`. These are symlinked to
  `~/.claude/`, so writing the file makes the tool live immediately — edit in the **repo**, never
  in `~/.claude` directly.
- If `<src-repo>` *is* `mac_dot_files`, the tool is already global; tell the user and stop unless
  they want a generalisation pass on an already-global tool.

## 3. Inventory the project coupling

Scan the source for everything that ties it to one project. Build an explicit list — do not
generalise from memory:

- **Absolute / `~` / `$HOME` paths** and any path naming a specific repo (`book-builder/...`,
  `salvador-cloud-site/...`).
- **Project names in logic or prose** used as control flow or assumptions (`if book-builder`,
  "the chapter", "the site repo").
- **References to repo-only structures** — files, registries, scaffolds, configs, vocabularies
  that exist in just that project (book-builder's claims registry / content-map; a repo's CI
  script; a project-specific persona set).
- **Repo-only vocabulary** — the project's word for a unit of work ("chapter", "page", "section")
  baked into the body.
- **Shared global resources** the tool already references correctly (`~/.claude/skills/sc-review-loop`,
  `~/.claude/config/voice/core.md`, `sc-nda-check`) — these stay as `~/.claude/...` references.

Use Grep over the source for `~/`, `/Users/`, `$HOME`, the project's directory name, and
hardcoded `.claude/...` paths to make the list complete.

## 4. Decide where each coupling goes

Classify every item from §3 into exactly one bucket:

| Coupling | Goes to | How |
|---|---|---|
| Cross-project path (another repo's root or a file in it) | **`projects.json`** | Add a `projects.<name>` or `paths.<var>` entry; reference it as `${...}` in the tool with the standard fallback. Never paste the resolved path. |
| Project-specific config, scaffold, lens list, vocabulary, fact source, thresholds | **per-repo manifest** | Lift into `<repo-root>/.claude/<name>.yaml`; the tool reads it at runtime. The tool ships the *schema*, not the values. |
| Secret (token, key, password, credential, endpoint with embedded auth) | **secrets registry + `sc-secret`** | Never bake it into the tool or a manifest. Add a name-only entry to `~/.claude/config/secrets-registry.yaml` and read it at runtime via `sc-secret get <scope>/<name>`; ship a committed `.example`. |
| Shared user-level resource (sc-review-loop engine, voice profiles, sc-nda-check, personas index) | **stays a `~/.claude/...` reference** | Leave as-is; these are already global. |
| Genuinely generic engine logic (the loop, severity ladder, the procedure) | **stays in the tool body** | Keep verbatim; this is the portable core and the reason to promote. |
| Repo-only structure with no generic analogue (claims registry, chapter front-matter) | **left behind / abstracted** | Do not import it. Replace with the manifest field that *names* such a source generically (e.g. `fact_source:`), or drop the feature and note it. |

If an item does not clearly fit one bucket, default it to the manifest and say so — never freeze
it into the body.

## 5. Generalise the body

Rewrite the source into the promoted tool, matching the reference implementations:

- **Add the resolution preamble** as the first numbered step: resolve `${...}` from
  `projects.json` (with fallback); find the manifest at `<repo-root>/.claude/<name>.yaml`; if the
  manifest is **absent**, tell the user this repo has no `<name>` manifest yet and **offer to
  scaffold one** (§7 schema) — never invent its values silently.
- **Replace** every §4 path with its `${...}` reference, every project-specific value with a
  manifest lookup, every repo-only vocabulary word with the manifest's declared term.
- **Pin to one git root** when the tool reads/writes repo files: resolve `git rev-parse
  --show-toplevel`, keep all writes inside it, reject paths that escape via `..`, `~`, or an
  absolute prefix (mirror sc-efficiency-review §1).
- **Keep the engine intact** — severity ladder, VERDICT line format, loop caps, escalation rules.
  A promoted review-type tool ends with the same single `VERDICT:` line convention.
- **Add a "reference implementation" note** at the top pointing back at the origin tool, so the
  lineage stays auditable.
- For an **agent**: keep `tools:` minimal and `model:` as the source set it (or `inherit`);
  rewrite the system prompt to read its project specifics from the manifest the orchestrating
  skill passes in, not from a hardcoded repo.
- Apply house writing conventions: British spelling, the existing SKILL.md idiom (numbered
  sections, a manifest-schema section, a Boundaries section).

## 6. Bring dependencies and place the files

- Promote **sub-agents** the skill depends on (e.g. its lens agents) the same way, into
  `claude/agents/`. A skill that references an agent which isn't global yet is broken on
  promotion — either promote the agent in the same pass or note it as a follow-up and don't
  claim the skill works.
- Sibling skills it calls must already be global (`~/.claude/skills/...`); if one isn't, flag it.
- Write the skill to `claude/skills/<name>/SKILL.md` (plus any genuinely-generic bundled files;
  drop repo-only assets). Write agents to `claude/agents/<name>.md`.
- Do **not** delete the source from `<src-repo>` unless the user asks. The origin repo keeps
  working through its manifest (§7).

## 7. Register paths and scaffold the origin manifest

- Add any new `${...}` variables to `~/.claude/config/projects.json` — the single source for
  cross-project paths. Never duplicate a resolved path elsewhere.
- Scaffold the per-repo manifest at `<src-repo>/.claude/<name>.yaml` filled from the values you
  just lifted out, so the promoted tool reproduces the source's original behaviour in its home
  repo. Ship a **commented schema** in the tool body too (the manifest-schema section), so any
  other repo can adopt it.
- If a manifest field can't be derived from the source, ask the user rather than guessing.

## 8. Verify

Before reporting, confirm:

- `grep -nE '/Users/|\$HOME|~/projects/|<src-repo-dir-name>'` over the promoted files returns
  **nothing** except intentional `~/.claude/...` shared references.
- The `description` carries concrete trigger phrases (the skill won't fire without them).
- Every sub-agent and sibling skill it names resolves to a global tool (or is flagged).
- The origin repo's scaffolded manifest exists and the tool reads cleanly against it.
- No name collision silently overwrote an existing global tool.

## 9. Manifest schema convention

Every promoted tool that has project specifics declares a per-repo manifest. The shape mirrors
`content-review.yaml` / `efficiency-optimizer.yaml`: a small YAML at `<repo-root>/.claude/<name>.yaml`
whose keys are exactly the values you lifted in §4, each commented with what it controls and its
default. The tool body documents this schema; the repo only declares what it produces. Keep one
manifest file per project, never shared across repos, never written outside the repo root.

## 10. Report

Present, don't dump:

- the source (kind, path, origin repo) and the destination path under `claude/`;
- the coupling inventory and where each item landed (projects.json / manifest / shared / engine /
  left-behind);
- new `projects.json` entries and the scaffolded origin manifest;
- dependencies promoted or flagged;
- the §8 verification results;
- that the file is live immediately via the symlink, and that committing it is a separate,
  PR-only step (branch → commit → PR; never to `main`) the user must ask for.

End with a single line:

`VERDICT: promoted <name> (<kind>) — N couplings generalised, M to manifest, K paths to projects.json`

## 11. Boundaries

- **Don't freeze a project assumption into a global tool.** When in doubt, it goes to the manifest.
- **Don't import repo-only structures** (claims registries, chapter front-matter, one repo's CI
  script). Promote the portable engine; abstract or drop the rest.
- **Don't weaken a guardrail in the move.** NDA, signed-commit, sc-review-loop exit conditions, and
  voice invariants survive promotion unchanged — a generalised tool is not a relaxed one.
- **Don't commit on the user's behalf.** Writing the file makes it live; committing is PR-only
  and explicit (`mac_dot_files` is a versioned repo under the GitOps rules).
- **Don't delete the source** without being asked; the origin repo keeps using the tool via its
  manifest.
- **Promotion is generalisation, not a rewrite of behaviour.** The tool should do in every repo
  what it did in its home repo — no more, no less — driven by configuration instead of hardcoding.
