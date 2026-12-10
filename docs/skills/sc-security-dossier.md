# sc-security-dossier

Master orchestrator for a repository's complete security picture: runs every owning security tool and aggregates their verdicts into one risk register and one published canvas.

## When to use / trigger

"full security audit", "complete security assessment", "security dossier", "audit everything", "security review of this repo", "whole-repo security", "give me the security picture", "one report for all the security checks", or whenever every security domain should be covered in a single deliverable rather than run piecemeal.

## Reads

- The pinned repo at one commit SHA, which every domain shares.
- `.claude/security-dossier.yaml` (domain set, canvas surface, posture source, posture baseline, correlation settings). `surface` is required.
- Each owning tool's verdict and findings.

## Writes

- The canvas HTML locally, always. Publishing it as an Artifact is gated on **sc-nda-check**.
- No findings of its own, and no fixes.

## Calls / called by

- Runs **sc-data-flow-map** first (sc-security-audit consumes its register), then **sc-security-audit**, then **sc-gitops-audit** and **sc-config-audit** in parallel, then the **sc-security-posture** agent where a baseline is declared.
- Gated by **sc-nda-check** before any publish. Remediation belongs to the owning tools, landing through **sc-open-pr**.

## Key rules / guardrails

- Aggregates, never re-derives. Every finding traces to an owning tool; one it cannot attribute is a bug in this skill.
- Every domain runs against the same commit SHA, or the aggregate is a composite of different repositories. If the tree changes mid-run, restart.
- Posture gates the domain set: in third-party posture, governance and config hygiene are `N-A` (not our repository to govern), not run-and-report-noise.
- Correlation refutes before it promotes: every chain goes to the **sc-refuter** agent first, because steps that are individually true frequently do not compose. `UNPROVEN` blocks the promotion while the component findings still ship.
- A revision carries a retraction register: withdrawn claims stay visible with their refuting evidence, because quietly editing one away destroys the only record of how these tools fail.
- Never re-rate another tool's severity. The only place severity rises is compound-risk correlation, and the chain must be shown. It never lowers one.
- A domain with no owning tool, or no declared baseline, is `N-A` and counted unrun. Unrun is never rendered as clean, which is what the coverage line exists to preserve.
- The publish gate fails closed and binds hardest here: this one page carries code findings, infrastructure posture, secret locations and where the personal data sits. Local file first, publish only on `sc-nda-check` PASS. Never publish a canvas whose contents you have not read in full.
- No dynamic testing anywhere in the chain.

## Invocation

`/sc-security-dossier`

Source: ../../skills/sc-security-dossier/SKILL.md
