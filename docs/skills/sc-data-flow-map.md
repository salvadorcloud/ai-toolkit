# sc-data-flow-map

Build and maintain a repository's data-flow map: every data asset, its classification, where each type is pulled from, where it is sent to, and the exfiltration risk each flow carries.

## When to use / trigger

"data flow map", "where does our PII go", "what data do we hold", "data classification", "map the data flows", "Article 30 record", "what leaves the system", "DPIA input", "PCI scope", or whenever the data side of a system needs inventorying rather than its vulnerabilities judging.

## Reads

- The pinned repo tree at one commit SHA: schemas and migrations, model and entity definitions, API types, form and validation code, event and analytics payload builders, log statements, fixtures, and IaC describing stores and queues.
- `.claude/data-flow-map.yaml` (register path, canvas path, declared surface, jurisdictions, known processors, classification extensions). Every key optional except `surface`.
- `.claude/security-audit.yaml` for the repo's posture, so a repository declares that once.

## Writes

- The machine-readable register, default `.claude/data-flow/register.yaml`, regenerated deterministically (a second consecutive run is a zero diff).
- The canvas HTML locally, always. Publishing it as an Artifact is gated on **sc-nda-check**.

## Calls / called by

- Fans out the **sc-data-flow-mapper** agent, one per repo, in fleet mode.
- Its register is consumed by **sc-security-audit** (exfiltration lane) and by **sc-security-dossier**, which runs it first for that reason.
- Gated by **sc-nda-check** before any publish.

## Key rules / guardrails

- `confidential` (who may see it) and `restricted` (what may lawfully be done with it) are separate axes; collapsing them loses the constraint that binds.
- An asset with no classification is a finding, not a pass. Unclassified data is unexamined data.
- Derived assets inherit the highest classification of their inputs. Pseudonymisation does not break the link (a key exists somewhere); anonymisation does, and the claim needs evidence.
- Blockers that are not judgment calls: `pci-sad` stored after authorisation, `credentials` reaching a log or analytics sink, a cross-border transfer with no named mechanism.
- Never invent a lawful basis, retention period, or transfer mechanism. What the repo does not establish is recorded as unknown, which is a finding.
- Evidence (`file:line`) on every asset, source and sink. Inferred flows are labelled inferred, and the report states what the map could not see.
- The publish gate fails closed: local file first, publish only on `sc-nda-check` PASS for the declared surface. Undeclared surface means `public`.
- This skill's characteristic claim ("no telemetry", "nothing leaves the machine") is an existential negative, established only by a stated exhaustive sweep, never a sample. See [the verification doctrine](../../config/verification-doctrine.md).
- Flows reported as blockers go to the **sc-refuter** agent first; findings then flow through **sc-review-loop** at the repo's declared cap.
- Describes; never judges vulnerabilities. That is sc-security-audit's lane.

## Invocation

`/sc-data-flow-map`

Source: ../../skills/sc-data-flow-map/SKILL.md
