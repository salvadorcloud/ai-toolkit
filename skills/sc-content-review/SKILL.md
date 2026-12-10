---
name: sc-content-review
description: >-
  Review any content the same way book-builder reviews a chapter — multi-lens, severity-ranked,
  looped, gated — but project-agnostic, driven by a per-repo manifest. Use when the user says
  "review this", "review the CV / this article / this page", "content review", "review like the
  book", "run the review", "is this good to ship", or wants a CV, website article, case study,
  pitch, or document checked by the relevant reviewer lenses with blocker/major/minor findings
  before it ships. Reads the repo's .claude/content-review.yaml to pick the lenses, runs machine
  checks and reviewer sub-agents, loops to a bounded cap, and ends with one VERDICT line.
requires:
  skills: [sc-nda-check, sc-review-loop, sc-plain-language]
  agents: [sc-ats-safety, sc-audience-reader, sc-brand-design, sc-citation, sc-consistency, sc-domain-accuracy, sc-editor, sc-ip, sc-regulatory, sc-scaffold, sc-security-posture, sc-technical, sc-titles]
  toolkit: [config/regulatory]
  instance: [config/projects.json]
  host: [.claude/content-review.yaml, .claude/regulatory-check.yaml]
  mentions_only: [sc-chapter-write]
---

# Content Review

The project-agnostic sc-content-review orchestrator: the generic analogue of book-builder's
`book-review`. It applies the **sc-review-loop** engine (`~/.claude/skills/sc-review-loop/SKILL.md`)
to arbitrary content, choosing the reviewer lenses, machine checks, scaffold, voice, persona,
and disclosure surface from the **current repo's manifest** so the review logic lives in one
place and each repo only declares what it produces.

> Reference implementation: book-builder's `book-review` / `book-build`. Do not diverge from the
> sc-review-loop severity ladder, VERDICT line format, 3-round cap, or escalation rules.

## 1. Resolve paths and the manifest

- Resolve `${...}` variables from `~/.claude/config/projects.json` (no fallback: an unresolved key is a stop).
- Find the repo's review manifest at `<repo-root>/.claude/content-review.yaml`. If absent, tell
  the user this repo has no sc-content-review manifest yet and offer to scaffold one (see §6 schema);
  do not invent lenses silently.

## 2. Identify the content and its type

- Take the target file(s)/draft from the user. Determine the **content type** by matching the
  file path against each manifest content type's `match` glob (or take an explicit type from the
  user). If nothing matches, ask the user which content type applies rather than guessing.
- From the matched content type, read its: `surface`, `voice`, `persona`, `scaffold`,
  `lenses`, `machine_checks`, `consistency_with`, `fact_source`, `length_band`.

## 3. Select the lenses (record the selection)

Use the content type's `lenses` list. Cross-check it against the sc-review-loop slot-selection
table: if an applicable slot is NOT in the manifest list (e.g. content makes domain claims but
`domain-accuracy` is absent), surface that as a warning — an applicable-but-unselected lens is
silently ungated content. Record the final selected set in the output before round 1.

Lens → how it runs:

| Lens (manifest token) | Runs as | Notes |
|---|---|---|
| `domain-accuracy` | sub-agent `sc-domain-accuracy` | checks claims-evidence.yaml against the `fact_source`; has web tools |
| `citation` | sub-agent `sc-citation` | grounding/traceability: load-bearing claims must carry a resolvable, appropriately-sourced, dated citation. Complements domain-accuracy (sourced vs correct). Web tools |
| `ip` | sub-agent `sc-ip` | third-party IP/copyright/trademark/licensing + attribution hygiene; for content that quotes/reproduces/names third-party material. Web tools |
| `audience-reader` | sub-agent `sc-audience-reader` | loads the named `persona` from personas.md |
| `editor` | sub-agent `sc-editor` | loads the named `voice` profile; also applies minors at the end |
| `consistency` | sub-agent `sc-consistency` | uses `consistency_with` for cross-document checks |
| `scaffold` | sub-agent `sc-scaffold` | uses the content type's `scaffold` list |
| `titles` | sub-agent `sc-titles` | headings/title set |
| `ats-safety` | sub-agent `sc-ats-safety` | `cv` ATS content only |
| `technical` | sub-agent `sc-technical` | cybersecurity/AI technical depth, currency, framework correctness (ATT&CK, OWASP LLM Top 10, NIST AI RMF); the subject-matter complement to domain-accuracy. Web tools |
| `regulatory` | sub-agent `sc-regulatory` | accuracy/currency/jurisdiction of regulatory and legal-compliance claims against primary sources (local mirror `~/.claude/config/regulatory/` first, then official portals); advice-vs-description framing and disclaimers. Pass the repo's `.claude/regulatory-check.yaml` context if present. Web tools |
| `security-posture` | sub-agent `sc-security-posture` | IaC / security-header / DNS-posture diffs judged against a declared baseline; a weakening is a finding |
| `brand-design` | sub-agent `sc-brand-design` | brand-token discipline / hierarchy / imagery on design diffs |
| `nda` | the **sc-nda-check** skill (not an agent) | pass the `surface`; fail-closed |
| `plain-language` | the **sc-plain-language** skill (not an agent) | advisory unless the manifest marks it gating |

Pass each lens: the content (or path), the `surface`, and the manifest context it needs
(voice/persona/scaffold/consistency_with/fact_source). Each lens returns sc-review-loop-format
findings ending in its own `VERDICT:` line.

## 4. Run machine checks first (fast gates)

Before spawning lenses, run the content type's `machine_checks` in order (shell commands the
manifest declares, e.g. `npm run build`, a page-count assertion, the site's `make check:plain-language`).
A failing machine check is a **blocker** for the round — report it and fix before (or alongside)
the lens findings. Machine checks are cheap and deterministic; never skip them.

## 5. Run the loop (sc-review-loop engine)

Apply the sc-review-loop exactly:
- Round 1: run machine checks, then spawn all selected lens sub-agents **in parallel**; delegate
  `nda`/`plain-language` to their skills. Collect every lens's findings + VERDICT line.
- `blocking = findings where severity in {blocker, major}` across all lenses + failed machine checks.
- If no blocking findings: run the `editor` lens as the final polish (it applies the minors),
  then report `VERDICT: PASS` with the per-lens verdicts.
- Else if round < 3: revise the draft fixing ONLY what the blocking findings call for (this is a
  `build`-mode action — in `audit` mode you stop here and report instead of revising), then
  re-run the affected lenses focused on the changed parts. round += 1.
- At round 3 with blocking findings still open: **ESCALATE** — list the open blocker/major
  findings verbatim, what each round tried, and the options. Never loop forever; never silently
  ship capped-out content.

**Modes:** `audit` (default) — report findings, do not rewrite. `build` — revise-and-loop like
sc-chapter-write. Take the mode from the user; default `audit`.

## 6. The manifest schema (`.claude/content-review.yaml`)

```yaml
# Per-repo sc-content-review manifest. Lives at <repo-root>/.claude/content-review.yaml.
# Declares the repo's content types and how each is reviewed. The orchestrator and the
# cr-* lens agents stay generic; ALL project specifics live here.
content_types:
  <type_id>:
    match: "glob/**/*.md"          # path glob(s) that identify this content type
    surface: cv|pitch|site_context_a|site_context_b|book|linkedin|public|client_workspace
    voice: byline|company # voice profile for the editor lens
    persona: <id from personas.md> # for the audience-reader lens (optional)
    scaffold: [section, section]   # ordered required sections (optional; enables scaffold lens)
    length_band: "min-max words"   # optional
    lenses: [domain-accuracy, audience-reader, editor, consistency, scaffold, titles, ats-safety, nda, plain-language]
    consistency_with: <other_type_id>   # cross-document agreement check (optional)
    machine_checks: ["npm run build", "page-count:8"]  # shell gates run before the lenses (optional)
    fact_source: ${cv_experience_file}  # where domain-accuracy/consistency verify facts (optional)
    plain_language_gating: false   # if true, plain-language findings gate; else advisory
```

## 7. Output

Report: the matched content type and surface; the selected lens set (and any applicable-but-
unselected warning); machine-check results; each lens's findings and verdict per round; what
changed each round (build mode) or the full finding list (audit mode); the editor's applied
minors; and one final summary `VERDICT:` line for the whole review (PASS only if every gating
lens and machine check passed). If escalated, the open findings and options.

## 8. Boundaries

- Never weaken a gate to pass. A lens or machine check that could not run is a fail, not a skip.
- Do not import book-builder structures (claims registry, content map, chapter front-matter).
  The portable parts are the loop, the lenses, the manifest.
- For content inside salvador-cloud-site, the repo's own CI gates remain canonical for the
  machine checks; this skill's panel complements them, it does not replace them.
- `nda` is non-negotiable on any content that names a client/engagement: it runs and must pass
  before content ships, regardless of the other lenses.
