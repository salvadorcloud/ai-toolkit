---
name: sc-docs-sync
description: >-
  Keep a repo's documentation healthy and in lockstep with reality — the project-agnostic
  generalisation of book-builder's docs-sync, extended to own project documentation as a whole.
  Three invariants: the docs reference matches the actual .claude/ skills and agents inventory;
  the repo has a root README and a central docs folder with features-and-usage, architecture,
  and security pages per the fleet standard; and the docs are valid, accurate, current, and safe
  for the repo's gitops tier. Use when the user says "sync the docs", "sc-docs-sync", "update
  the docs for the skills/agents", "regenerate the skill/agent reference pages", "the docs are
  out of date with .claude/", "audit the docs", "docs audit", "check the docs are accurate / up
  to date / safe", "audit all repos' docs", `--all`, or after any skill, agent, or behaviour
  change. Scaffolds missing structure from templates, mirrors sources to doc pages, runs the
  deterministic gate, verifies accuracy and currency, token-scans on every tier (semantic
  sc-nda-check on public), checks cross-references and blast radius, and lands writes via
  sc-open-pr. Fleet mode fans out one read-only sc-docs-auditor per registry repo. Reads the
  optional .claude/docs-sync.yaml for repo-specific paths; works with sensible defaults if
  absent. Ends with one VERDICT line.
requires:
  skills: [sc-nda-check, sc-open-pr, sc-review-loop]
  agents: [sc-docs-auditor]
  toolkit:
    - config/docs/standard.md
    - config/docs/check-docs.py
    - config/docs/templates
    - config/voice/core.md
  instance:
    - config/gitops-tiers.json
    - config/projects.json
  host:
    - .claude/docs-sync.yaml
  external_repos:
    # The forbidden-token scanner is canonical there and referenced by path, never copied. A
    # repository without it cannot run the deterministic token scan, so an import must say so.
    - salvador-cloud-site
  commands: [git, python3]
---

# sc-docs-sync

Documentation owner for any repo. The standard it enforces is canonical at
`~/.claude/config/docs/standard.md` (anatomy, naming, links, freshness, tier rules, severity
map); this skill orchestrates. Severities, findings format, loop cap, and verdict lines follow
`~/.claude/skills/sc-review-loop/SKILL.md`.

> Ancestry: book-builder's `docs-sync` skill is the reference for the mirror/parity part (§3–§4).
> Keep its inventory→diff→sync→index loop and the "docs describe, never change behaviour" rule.
> Everything book-specific (the book-integrity validator, the named book pipelines) stays behind.

## The invariants it maintains

1. **Reference parity.** Every skill at `<skills_dir>/<name>/SKILL.md` has a doc at
   `<reference_root>/skills/<name>.md`; every agent at `<agents_dir>/<name>.md` has a doc at
   `<reference_root>/agents/<name>.md`; no orphan docs; the index and any architecture/diagram
   pages reflect the current set.
2. **Structure baseline.** The repo has a root README and a central docs folder
   (`<docs_root>`) with, at minimum, an index plus features-and-usage, architecture, and
   security pages — present and conforming to the standard.
3. **Validity.** Docs are valid (gate passes: links, anchors, parity, fences), accurate
   (verified against source, not trusted), current (drift detected and fixed), and tier-safe
   (token-scanned on every tier; semantic NDA on public).

**Dispatch.** Default is **`sync`** (single repo, writes; §1–§10). **`audit`** is read-only on
one repo: spawn one `sc-docs-auditor` agent pinned to the repo root, then add the skill-level
semantic NDA pass (§6) when the tier is public, and aggregate. **`audit --all`** ("audit all
repos' docs", "fleet docs audit") is §11.

## 1. Pin the git root and resolve manifest and tier

- Resolve the git root: `git rev-parse --show-toplevel`. That is `<repo-root>` for the whole
  run. If it fails (not a git repo), stop and say so — this skill operates inside one repo's
  root and writes only inside it. Reject any manifest path that escapes the root via `..`, `~`,
  or an absolute prefix.
- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback:
  an unresolved key is a stop) only to confirm `<repo-root>` is the intended project and to locate
  shared tooling (the token scanner) — never to read another repo's content.
- Read the optional manifest at `<repo-root>/.claude/docs-sync.yaml` (§12). If absent, the §12
  defaults apply in full. Do not invent a parity script that does not exist.
- Resolve the tier: `git config gitops.tier`, else the repo's key in
  `~/.claude/config/gitops-tiers.json`, else `gh repo view <slug> --json visibility`. If still
  unknown, default to `private` and say so. **The tier never comes from the docs manifest.**
- Enumerate files via `git ls-files --cached --others --exclude-standard` throughout — ignored
  files and submodule contents never participate.

## 2. Structure baseline

Check `readme_file`, `docs_root`, `index_file`, and every `required_pages` entry exist and
conform to standard §2–§4.

- **Sync mode:** scaffold whatever is missing from `~/.claude/config/docs/templates/`, adapting
  links to the manifest's paths, then fill the skeleton **only from verifiable repo sources**
  (the code, manifests, scripts, CI, git history). Honesty rule: never invent; what you cannot
  verify stays a `TODO(docs-sync)` marker, which remains a finding (major) until a human
  resolves it.
- **Audit mode:** report each gap as a finding per the severity map.
- A repo with no `<skills_dir>` and no `<agents_dir>` still gets the full baseline and
  validation — mirroring (§3) just reports N-A and the index omits the skills/agents tables.
- A required-page role already satisfied by an existing page under a different name (e.g. a
  `security-baseline.md`) gets a **suggested `required_pages` mapping in the manifest — never a
  rename**.
- **Conventions page (staged rollout).** `conventions.md` (the project's naming and project
  conventions, standard §4) is required by policy but enforced opt-in: a repo that has not yet
  listed `conventions` in `required_pages` gets a minor advisory to adopt one (scaffold it from
  the template), never a gate failure; once opted in, a missing or incomplete conventions page
  is a major. This staging keeps an unmigrated fleet repo from freezing.

## 3. Inventory and mirror

Mirror three categories, each conditional on its source dir existing: skills
(`<skills_dir>/*/SKILL.md`), agents (`<agents_dir>/*.md`), and rules (`<rules_dir>/*.md`,
default `.claude/rules`), against `<reference_root>/skills|agents|rules/*.md`. For each source
vs its doc:

- **Added** (source exists, doc missing) → create the doc.
- **Removed** (doc exists, source gone) → delete the orphan doc and remove it from the index
  and any diagrams.
- **Modified** (both exist) → compare. If purpose, trigger/when-to-use, inputs read, outputs
  written, invocation form, or relationships changed, update the doc.

Each per-item doc page follows the standard's page anatomy (§4): one-line purpose; when to use
/ trigger; inputs it reads; outputs it writes (with paths); which skills/agents/rules it calls
or is called by; key rules/guardrails; and, for a skill, its invocation form. **Link to the
source file; never duplicate it verbatim** — the doc describes, the source is canonical.

**Per-directory index.** Each populated reference subdirectory carries its own `README.md`
index listing exactly its items, one row each, alphabetical (standard §3). Generate and
maintain it deterministically: a second consecutive run is a zero diff. The `README.md` index
is never counted as an item or an orphan. A category whose source dir is absent is N-A (no
mirror, no index demanded).

## 4. Deterministic validation

- If the manifest names a `parity_check`, run it after syncing; it is the repo's canonical
  gate and takes precedence.
- Otherwise run the shipped checker with flags derived from the resolved manifest:
  `python3 ~/.claude/config/docs/check-docs.py --root <repo-root> [--skills-dir …]
  [--agents-dir …] [--rules-dir …] [--docs-root …] [--reference-root …] [--index …]
  [--readme …] --require features_usage=… --require architecture=… --require security=…
  [--require conventions=… once the repo has opted in] [--exclude …]`.
- The checker mirrors and indexes skills, agents, and rules (each conditional), excludes each
  reference subdirectory's `README.md` index from the item sets, and requires that index where
  the subdirectory is populated.
- Non-zero exit is a blocker — fix until it passes (within the §9 loop). Exit 2 means the gate
  could not run: fail closed, never report the layer as passed. **No invented gates.**

## 5. Accuracy and currency

- **Verify, don't trust.** Every path, command, count, file name, and tool name a managed doc
  asserts must exist or match in the repo; `accuracy_scope` adds extra targets. Open the
  source; a doc asserting behaviour the source contradicts is a blocker and gets corrected in
  sync mode.
- **Conventions conformance.** When the repo has a `conventions.md`, verify the repo actually
  follows its own stated conventions — spot-check branch names (`git branch`), recent commit
  subjects (`git log`), and file/directory naming against what the page declares. A convention
  the repo demonstrably violates is a major; a convention stated with no enforcement pointer is
  a minor. This is what makes the conventions "enforced", not just "tracked".
- **Currency.** Compare last-commit times (`git log -1 --format=%ct -- <path>`) of source vs
  doc as a *prioritisation signal only* — content comparison decides. Confirmed drift (purpose,
  trigger, inputs, outputs, invocation changed; doc not updated) = major, fixed in sync mode.
  Staleness without confirmed drift = minor. Mass-touch commits therefore cause no findings.
- Never write manual "last updated" stamps; freshness derives from git (standard §7).

## 6. Sensitive data

- **Deterministic token scan, every tier** (`alwaysForbidden` tokens are forbidden on every
  surface). Resolve the scanner from `~/.claude/config/gitops-tiers.json` →
  `defaults.forbidden_token_scanner` (never copy it); it reads stdin and resolves its config
  from the cwd's git root, so run each file from the scanner's own repo:
  `cd <resolved salvador_cloud_site> && bash scripts/lib/scan-forbidden-tokens.sh < <abs-file>`
  — over `readme_file` and every `.md` under `docs_root` and `reference_root`, excluded globs
  included (exclusion is not an exemption from safety gates). Exit 1 = blocker per hit; exit 2
  or scanner missing = blocker, fail closed.
- **Semantic pass, public tier.** When the tier is public and `semantic_nda` is `auto` or
  `on`, run the **`sc-nda-check` skill** (surface `public`) over new and changed pages. This is
  skill-level only — agents cannot invoke skills, so fleet audit rows carry a "semantic NDA not
  run" caveat and the pass happens here.

## 7. Cross-references and cascade

- Build the relative-link graph and its reverse index **in-run** over `readme_file`,
  `docs_root`, `reference_root`, and the source dirs. No persisted dependency map — compute,
  use, discard.
- **Blast radius:** for each source that changed since its doc's last sync (or in the diff at
  hand), list the docs that reference it and re-verify each — a renamed skill cascades to its
  doc page, the index, architecture/diagram pages, and any page linking it.
- Dangling links: fix in sync mode only when the intended target is unambiguous (e.g. a file
  moved, one candidate); otherwise a finding (major).

## 8. Index, architecture, and diagrams

- Update `index_file` so its tables list **exactly** the current set. When `reference_root`
  differs from `docs_root`, the project index links to `reference_index` instead of inlining
  the tables.
- If the manifest names an `architecture_file` and/or `diagrams_file`, and the set or the
  interactions between items changed, update them. Validate Mermaid before saving (run
  `diagram_check` if the manifest names one).
- Deterministic output: alphabetical ordering, no gratuitous reflow. **Idempotency rule: a
  second consecutive run must produce a zero diff.**
- Keep terminology consistent with the repo's `CLAUDE.md` and the source files.

## 9. Bounded fix loop

Findings from §2–§8 flow through the sc-review-loop conventions: fix blockers and majors,
re-check what changed, **cap 3 rounds**, then escalate with the open findings verbatim — never
loop forever, never silently ship a failing gate.

- **May fix without asking:** scaffold missing structure; regenerate mirror pages and the
  index; repair unambiguous links; correct a doc to match verified source behaviour; apply
  registry-form NDA replacements a finding proposes.
- **Never auto:** rename an existing page (propose a `required_pages` mapping, or an opt-in
  rename with a full link rewrite); delete a non-orphan human-authored page; rewrite human
  prose beyond what findings call for; "fix" a doc to describe behaviour that contradicts the
  source's apparent intent — that is a source problem, flag it (**docs describe; they never
  change behaviour**).

## 10. Landing the changes

Sync mode never commits to `main`: hand the changed files to the
[`sc-open-pr`](../sc-open-pr/SKILL.md) skill (branch, conventional commit, the repo's own
pre-PR gate, PR). Audit modes write nothing.

## 11. Fleet mode (`audit --all`)

1. **Enumerate targets.** Read `~/.claude/config/gitops-tiers.json`: every local-path key under
   `repos`, minus anything matched by `exempt`; resolve `${...}` via `projects.json`. Do not
   exclude `~/projects/personal/*` by location — it is not exempt.
   Slug-only keys (no local checkout) are not audited — emit
   `VERDICT: <slug> N-A — no local checkout mapped` with the remediation hint (add a path key,
   or audit from its checkout).
2. **Fan out one read-only `sc-docs-auditor` per repo, in parallel** (subagent_type
   `sc-docs-auditor`; multiple Agent calls in one message). Pass each agent its one pinned repo
   root and nothing else; each returns a `VERDICT: <repo-key> …` line.
3. **Aggregate, do not re-derive.** One fleet table: repo | tier | blocker | major | minor |
   one-line headline, sorted worst-first. Public-tier rows carry the "semantic NDA not run —
   run `sc-docs-sync audit` on the repo for the full gate" caveat. Call out drift against a
   previous fleet run when one is known.
4. **Fixes stay per-repo and opt-in.** Offer `sync` per repo, each through its own
   `sc-open-pr` flow. Never write across the fleet from here.

End fleet mode with a single roll-up line:
`VERDICT: FLEET — <n> repos, <p> pass, <i> with issues (<b> blocker total), <x> n-a/exempt`.

## 12. The manifest schema (`.claude/docs-sync.yaml`)

```yaml
# Per-repo sc-docs-sync manifest. Lives at <repo-root>/.claude/docs-sync.yaml. All keys
# optional; the listed defaults apply when the file or a key is absent. The gitops tier is
# NEVER set here — it comes from git config gitops.tier / gitops-tiers.json.
skills_dir: .claude/skills          # where SKILL.md sources live
agents_dir: .claude/agents          # where agent .md sources live
rules_dir: .claude/rules            # where rule .md sources live; mirrored to <reference_root>/rules/ when present
docs_root: docs                     # the repo's central project-docs folder
reference_root: ~                   # skills/ + agents/ + rules/ mirror home; default = docs_root
index_file: docs/README.md          # project docs index
reference_index: ~                  # reference index when reference_root differs; default = index_file
readme_file: README.md              # the repo's main README
architecture_file: docs/architecture.md   # optional: overview page to keep current
diagrams_file: ~                    # optional: page holding the Mermaid diagrams
required_pages:                     # role -> path relative to docs_root (defaults shown);
  features_usage: features-and-usage.md   # map a role to an existing page rather than rename it
  architecture: architecture.md
  security: security.md
  # conventions: conventions.md     # opt-in: list it to enforce the conventions page here
                                    # (until listed, a missing conventions page is a minor advisory)
exclude: ["plans/**"]               # globs under docs_root not structure/staleness-managed
                                    # (still link-checked and token-scanned)
accuracy_scope: []                  # extra paths/commands to verify beyond what the docs name
semantic_nda: auto                  # auto|on|off — the semantic sc-nda-check pass ONLY;
                                    # the deterministic token scan ALWAYS runs, not configurable
parity_check: ~                     # repo's own gate (takes precedence); default = shipped checker
diagram_check: ~                    # optional: command that validates Mermaid syntax
```

## 13. Report

State: counts before/after; what was scaffolded, added, updated, and removed (with paths); the
gate result; accuracy/currency findings and what was fixed; the token-scan result and, when
run, the semantic NDA result; blast-radius notes; and confirmation the invariants hold. End
with exactly one line:

`VERDICT: PASS — <n> skills / <m> agents in sync, <k> docs changed`

or

`VERDICT: ISSUES — <n> blocker, <n> major, <n> minor`

(fleet mode ends with the §11 roll-up line instead).

## 14. Boundaries

- **Docs describe; they never change behaviour.** This skill never edits a skill, agent, or
  source file — only docs. If a source is genuinely ambiguous, flag it rather than guess.
- **Single-repo writes.** Pinned to one git root (§1); writes only inside it, and only via
  sc-open-pr. Fleet mode is read-only fan-out; fixes are per-repo and opt-in.
- **No invented gates.** If a named gate cannot run, fail closed and say so — never claim a
  check ran that did not.
- **Reference, never copy.** The standard and templates live at `~/.claude/config/docs/`; the
  token scanner lives in the salvador-cloud-site repo (resolved via the registry). Repos point
  at them; copies drift. (Exception: a repo committing its own `parity_check` copy of the
  checker for CI, which then becomes its canonical gate.)
- **`exclude:` is not an exemption.** Excluded globs skip structure/staleness management only;
  they are still link-checked and token-scanned.
- **Conventions roll out, they do not freeze the fleet.** The conventions page is enforced
  opt-in per repo (§2); never flip the zero-config default to require it until every fleet repo
  carries one. A repo that maintains its own committed checker copy (`parity_check`) gains the
  rules/per-dir-README/conventions logic only when that copy is updated separately.
- **Voice.** Everything this skill writes follows `~/.claude/config/voice/core.md`.
- **Don't import book-builder's book-integrity validator** (`validate-book.py`, claims/
  dependency-map checks). That is book domain, not docs, and stays behind.
