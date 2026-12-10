# Importing named tools into a repository that is not ours

**Status: planned, not built.** Requested 2026-09-01. This file records the design and the open
decisions so "not yet" stays a decision rather than becoming forgetting (TK-016).

## What was asked for

A command run **from inside a client repository**, naming the tools it wants:

```
/sc-import-tools "sc-docs-sync" "sc-gitops-audit" "sc-security-dossier"
```

It brings in the named `sc-` skills, agents and rules together with the context they need to run
there, so the tools become portable into work this repository does not own. A second mode,
`--update`, re-assesses an already-imported set against the current toolkit and incorporates the
changes.

## What already exists, and must not be rebuilt

Most of the machinery is here. The gap is narrower than it looks.

| Need | Already provided by |
| --- | --- |
| Copy toolkit files into a host repository | `sct vendor`, into `.claude/toolkit/` |
| Record exactly which version the host runs | `.claude/toolkit.lock`, `sct init` |
| Ship skills and agents rather than only gates | `sct vendor --profile full` |
| Detect a hand-edited vendored file | `sct vendor --check` (G49) |
| Move a host to a newer version | `sct update`, `sct update --all` |
| Declare what the host is, once | `.claude/profile.yaml` (TK-009) |

So this is **not** a new vendoring system. It is a **selective, dependency-closed profile** plus
the manifest scaffolding a named tool needs in a repository that has never seen it.

## The four things that are genuinely missing

1. **Selection.** `--profile full` is all 32 skills and 33 agents or nothing. A client repository
   wanting three tools should not carry all sixty-five, and every file vendored is a file that
   repository's linters judge (TK-063).
2. **Dependency closure.** A named tool is not self-contained. `sc-docs-sync` fans out
   `sc-docs-auditor` and reads `config/docs/standard.md`, its templates, and the shared checker;
   `sc-security-dossier` aggregates other security skills by design. Today those relationships are
   **prose in the SKILL.md**, so nothing can compute the closure. This is the real work.
3. **Manifest scaffolding.** Each fleet skill reads `.claude/<name>.yaml` in its host, and `sct
   audit` already flags a manifest with no matching skill. Importing a tool means generating its
   manifest from what the host repository actually is, with unresolvable values left as explicit
   markers rather than guesses (the `TODO(docs-sync)` discipline).
4. **`--update` semantics.** Re-resolve the closure at the new version, diff against what is
   vendored, and incorporate. It must not clobber a host's hand-edited manifest, and it must not
   silently widen the imported set when a tool gains a new dependency: a widened closure is a
   change the host reviews, like any other pinned upgrade (TK-007).

## Open decisions, to be taken before any code

**D1. Where the closure is declared. TAKEN, and in progress (TK-099).** A `requires:` block in
front matter, six keys, held against the tree by `scripts/check-requires.sh`. Seven of 65 tools
declare so far; the rest is backfill. Two things it already surfaced that this plan needs:

- **`sc-docs-sync` depends on another repository.** Its deterministic token scan runs the scanner
  that is canonical in `salvador-cloud-site`, resolved through the instance path registry. A client
  repository importing it cannot run that scan, and the import must say so rather than let a gate
  silently do less than it claims.
- **The instance/toolkit split is mechanical, not editorial.** `config/docs/standard.md` travels.
  The tier registry and the path registry do not: the toolkit ships only
  `config/gitops-tiers.json.example` and `config/projects.json.example`, and the real files are one
  operator's data. Both `sc-gitops-audit` and `sc-docs-sync` read them. The gate enforces the split
  backwards, refusing to let a path the toolkit ships be labelled as instance data.
  (The registries are named here through their `.example` files deliberately: an instance path is
  defined by *not* existing in this repository, so naming one directly is a claim `check-doc-claims`
  is right to refuse.)

**D2. Prose in a host that lints it.** The default `gates` profile deletes every `.md` from the
vendored copy precisely because a host's linters judge files nobody there wrote (TK-063, TK-096).
An import of skills is *necessarily* prose. So the host either excludes the import path from its
own gates, which silently unchecks a directory, or accepts judging it. This is the same trade
TK-056 got wrong once already, and it should be decided deliberately rather than discovered in a
client's CI.

**D3. A client repository is not ours.** The strongest constraint, and it points both ways.
Nothing carried in may include instance data, personas, voice profiles, engagement registries or
anything else from the private overlay, and the boundary check must run on the import rather than
be trusted (G2, `scripts/check-boundary.sh`). Equally, the toolkit must gain no dependency on the
client repository. An import is one-way.

**D4. Skill or subcommand.** Deterministic first (G56): selection, closure, copying and manifest
scaffolding are mechanical and belong in a new `sct` subcommand, where they cost no tokens and can
be tested. (Proposed, not present: nothing in `bin/sct` does this today.)
The skill `/sc-import-tools` should be a thin conversational wrapper over it, the way `sc-open-pr`
wraps a workflow rather than reimplementing one. Building the skill first would put judgement where
a script belongs.

**D5. Licence and attribution on the way out.** Apache-2.0 covers the code. What a client
repository ends up holding, and under whose name, is a question for the operator before the first
real import, not after.

## Trigger

Extraction is demand-driven (TK-016). The demand is stated: other repositories in
the fleet want `sc-docs-sync`, `sc-gitops-audit` and `sc-security-dossier`. The **blocking**
trigger is D1: build the `requires:` declaration and its gate first, then the importer becomes a
small deterministic command over data that is already true.

**Owner:** the operator. **Status:** D1 in progress as of 2026-09-01 (7/65 declared); the importer
itself is unstarted and should stay that way until the graph is complete.
