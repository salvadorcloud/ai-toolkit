# Documentation standard

The canonical documentation standard for every repo in the fleet. The `sc-docs-sync` skill
scaffolds and syncs against this file; the `sc-docs-auditor` agent judges against it; the
shipped checker (`check-docs.py`, same directory) enforces the deterministic parts. Per-repo
`.claude/docs-sync.yaml` manifests map paths onto this standard. Repos reference this file
(reachable as `~/.claude/config/docs/standard.md`); they never copy it.

## 1. Purpose and scope

Documentation exists so a competent newcomer can understand, use, and change the project
without reading the whole source. Every repo carries two layers:

- a root README that orients a first-time visitor in under a minute;
- a docs folder (default `docs/`, manifest key `docs_root`) that centralises and documents
  the project as a whole.

The source is canonical. Docs describe behaviour; they never define it. When docs and source
disagree, the docs are wrong and get fixed.

## 2. Root README anatomy

The root README (manifest key `readme_file`, default `README.md`) must cover, in roughly
this order:

1. **What it is.** The project name as the H1, then one paragraph: what it does, who it is
   for. Proof over adjectives; no marketing language.
2. **Install or setup.** The smallest set of steps from clone to working.
3. **Usage quick start.** The smallest real example of using it.
4. **Repository layout.** A top-level map, one line per directory that matters.
5. **Documentation pointer.** A link to the docs index (`docs/README.md` by default).
6. **Security and licence pointers.** Public repos link `SECURITY.md` and `LICENSE`;
   private repos link the security page in `docs/`.

A README is not the manual. Anything deeper than the quick start belongs under `docs/` with
a link from the README.

## 3. Docs folder structure

The structure follows the Diátaxis split between how-to, explanation, and reference:

| Page | Role | Layer |
|------|------|-------|
| `README.md` (the index, manifest key `index_file`) | Entry point: lists every page with a one-line purpose. When the repo has skills/agents, its tables list the exact current set. | navigation |
| `features-and-usage.md` | What the project does and how to use each feature, with real commands and examples. | how-to |
| `architecture.md` | The components, how they fit together, control and data flow, key decisions. | explanation |
| `security.md` | Security model, sensitive-data handling, gates and scans, reporting route. | explanation |
| `conventions.md` | The project's naming and project conventions, and where each is enforced. | reference |
| `skills/`, `agents/`, `rules/` | One page per skill, agent, and rule, mirroring `.claude/` sources (only the categories the repo has; manifest key `reference_root` when they live elsewhere, `rules_dir` for the rules source). | reference |

Each **populated reference subdirectory** (`skills/`, `agents/`, `rules/`) carries its own
`README.md` index that lists exactly its items, one row each, alphabetical. The top-level
docs index links down to these per-directory indexes.

The four named pages plus the index are the **required pages** (manifest key
`required_pages`; a repo may map a role to an existing page under a different name rather
than rename it). Repos add further pages as needed: runbooks, how-to guides, ADRs.

**Conventions rollout.** A `conventions.md` is required by policy in every repo, but the
gate is staged so adopting it never freezes an unmigrated repo: a repo that has not yet
declared `conventions` in its `required_pages` gets a minor advisory to adopt one, not a
gate-failing finding. Once a repo opts in (lists the page, or the page exists), a missing
or incomplete conventions page is a major. The zero-config default flips to require it
fleet-wide once every repo carries one.

**Unmanaged areas.** Working documents such as `plans/`, ADRs, and runbooks may live under
`docs_root` but are excluded from structure and staleness management via the manifest
`exclude:` globs. Excluded files are still link-checked and token-scanned; exclusion is not
an exemption from safety gates. The docs sync may move entries between a register and its
archive, and never edits them.

**Registers and archives.** A register is a file, or a directory of files, whose entries each
carry an id and a status: a decision log, a debt register, a work queue, a plans directory. Each
is declared once, under `registers` in the repository profile, with its id prefix and which
statuses are live and which terminal. The live file holds live entries only; an entry whose status
becomes terminal moves once, verbatim, to the file at the same relative path under the archive
directory, docs/archive/ by default, where it is read only to resolve a cited id or for an audit.
A project starts from the default layout under the docs root, decisions/log.md, plans/debt.md,
plans/queue.md, the plans directory and the archive directory, and keeps other names by declaring
them. The toolkit's `scripts/registers.py`, vendored with the gates, judges each pair and does the
moves; the register templates beside the other templates scaffold a new live file. An entry routed
into a register is written in its grammar: the next free id, counted across the live file and its
archive, then the status line, `**Date:** <today>. **Status:** <first live status>.`, with
`**Verified:** <today>` on a finding, then a body that stands without the transcript.

One topic per page. A page that has grown past roughly 300 lines is usually two pages. Never
duplicate another page's content; link to it.

## 4. Page anatomy

Every managed page:

- has exactly one H1, first;
- opens with a paragraph stating its purpose and intended reader;
- uses scannable H2 sections, short paragraphs, lists over walls of text;
- contains code blocks that run as written;
- makes only claims verifiable from the repo, or dated "as of <month year>" when they
  describe the outside world;
- marks known gaps with `TODO(docs-sync)`, which is always a finding until resolved.

Each required page must answer its questions:

- **features-and-usage**: what can I do with this? How do I do each thing (command,
  invocation, workflow, with a real example)? Where is behaviour configured and what are
  the defaults?
- **architecture**: what are the parts and where does each live? How do they interact
  (a validated Mermaid diagram where it genuinely helps)? Where does control and data flow?
  Which decisions shaped the design, and what were the trade-offs?
- **security**: what is protected, from what, and where are the trust boundaries? How are
  secrets and sensitive data handled? Which gates and scans run, and where do they live?
  How does someone report a security issue?
- **conventions**: what are the project's naming conventions (repository, branch, commit,
  directory, file, and code-symbol)? What are its project conventions (layout, where config
  and manifests live and how they are named, the single-canonical-source rule, and any
  project-specific rules a contributor must follow)? For each convention, where is it
  enforced (a named hook, a CI gate, the docs checker, or auditor judgment)? Point at the
  enforcing machinery rather than restating it.
- **index**: which pages exist and what is each for?

## 5. Naming

- Files under `docs_root` are kebab-case: `features-and-usage.md`, not
  `Features_And_Usage.md`.
- Allowlist for conventional uppercase names: `README.md`, `SECURITY.md`, `CONTRIBUTING.md`,
  `LICENSE`, `CODEOWNERS`.

## 6. Links

- Links inside the repo are relative and must resolve, including `#anchor` fragments
  (GitHub heading-slug rules).
- Link, don't duplicate: a doc points at the canonical source rather than restating it.
- Never link an absolute local path (`/Users/...`); it breaks for every other reader.
- External links use `https`.

## 7. Freshness

- Git history is the freshness record. No manual "last updated" stamps in page bodies; they
  rot and add churn.
- A change to behaviour updates the affected docs in the same PR.
- Claims about the outside world (versions, prices, regulations, third-party services)
  carry "as of <month year>".

## 8. Security page, by tier

The repo's gitops tier comes from git config `gitops.tier` or
`~/.claude/config/gitops-tiers.json`, never from a docs manifest.

- **Public tier:** the security page must not become a disclosure vector. No internal
  hostnames, account identifiers, internal IPs, client or engagement information, or detail
  about unpatched weaknesses. Vulnerability reporting points at `SECURITY.md`. NDA registry
  rules apply in full: `alwaysForbidden` tokens are forbidden on every surface.
- **Private tier:** document the security model fully: threat model, controls, residual
  risks.
- **Both tiers:** never paste a real secret, token, or credential, even as an example.

## 9. Voice

All documentation follows the writing invariants in `~/.claude/config/voice/core.md`:
British spelling, no em or en dashes, plain language, honest claims, proof over adjectives.

## 10. Severity map

The canonical mapping from documentation findings to the sc-review-loop severity ladder.
The skill, the auditor agent, and the checker all defer to this table.

| Severity | Findings |
|----------|----------|
| **blocker** | Forbidden-token scan hit (any tier). Semantic NDA blocker (public tier). Missing root README. Missing `docs_root`. Parity gate (the repo's `parity_check` or the shipped checker) exits non-zero. A doc asserts behaviour the source contradicts. |
| **major** | Required page or index missing (or unmapped). Missing per-directory `README.md` index in a populated reference subdirectory, or one that does not list the exact current set. Dangling internal link or unresolved anchor. Confirmed source-to-doc drift (purpose, trigger, inputs, outputs, or invocation changed; doc not updated). Leftover `TODO(docs-sync)` marker. A required page missing its must-answer anatomy (§4). A declared convention the repo demonstrably violates. Missing `conventions.md` in a repo that has opted in. |
| **minor** | Naming violations (§5). Staleness signal without confirmed drift (source committed after its doc, content still accurate). Voice or formatting nits. Missing `conventions.md` in a repo that has not yet opted in (advisory to adopt one). A convention stated with no enforcement pointer. |
