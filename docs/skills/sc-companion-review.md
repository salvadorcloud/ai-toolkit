# sc-companion-review

Audit derived/companion artefacts (templates, playbooks, checklists, crosswalks) against their source-of-truth prose — verifying faithfulness, completeness, accuracy, and standalone quality.

## When to use / trigger

"companion review", "sc-companion-review", "audit the companion pack", "check the artefacts against the source", "are the templates / playbooks / checklists still in sync", "do the derived files match the prose". Run after the source prose is stable.

## Reads

- `.claude/companion-review.yaml` manifest (artefact index, source units, source map, pre-gate command, reference mirror, context files, lenses).
- The artefact index, every owning source unit, and every artefact.

## Writes

- A dated audit report to the manifest's `report_dir` if declared, otherwise inline. Never rewrites prose or artefacts.

## Calls / called by

- Runs the manifest's deterministic `pre_gate` command first, then the LLM lens battery.
- Escalates substantive accuracy uncertainty to **sc-content-review**.

## Key rules / guardrails

- Read-and-report only; gaps are findings, not tasks — never creates artefacts here.
- Deterministic first, then judgement: run the pre-gate before the LLM battery and drop what the gate already settled; never substitute ad-hoc `grep`.
- The pack distils the source, nothing more; out-of-scope artefact content is a potential blocker.
- Single-repo, manifest-driven (not book-shaped).

## Invocation

`/sc-companion-review`

Source: ../../skills/sc-companion-review/SKILL.md
