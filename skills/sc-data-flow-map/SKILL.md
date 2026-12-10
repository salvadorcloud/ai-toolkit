---
name: sc-data-flow-map
description: >-
  Build and maintain a repository's data-flow map: every data asset, its classification (PII,
  special-category, PHI, PCI, credentials, confidential, internal, restricted, public), where each
  type is pulled from, where it is sent to, and the exfiltration risk each flow carries. Use when
  the user says "data flow map", "where does our PII go", "what data do we hold", "data
  classification", "map the data flows", "Article 30 record", "what leaves the system", "DPIA
  input", "PCI scope", or wants the data side of a system inventoried rather than its
  vulnerabilities judged. Produces a durable machine-readable register plus a published canvas.
  Reads the repo's optional .claude/data-flow-map.yaml. Fleet mode (`--all`) fans out one
  read-only sc-data-flow-mapper per registry repo. Ends with one VERDICT line.
requires:
  skills: [sc-nda-check, sc-review-loop]
  agents: [sc-data-flow-mapper, sc-refuter]
  toolkit: [config/verification-doctrine.md]
  host: [.claude/data-flow-map.yaml]
  commands: [git]
  mentions_only: [sc-security-audit]
---

# sc-data-flow-map

Establish what data a system holds, where it comes from, where it goes, and what it would cost if
it leaked. This skill **describes**; it does not judge vulnerabilities. Exploitability, CVEs and
secure-practice gaps belong to [`sc-security-audit`](../sc-security-audit/SKILL.md), which
**consumes** the register this skill produces rather than re-deriving it. Two tools, one
inventory: the map establishes the flows, the audit rates them.

**Dispatch.** Default is **single-target** (the current repo, or the path named): §0 to §7. Fleet
(`--all`) is §8.

## 0. Pin the target and read the manifest

Confirm a git repo, record the commit SHA (the register is only meaningful against one), and read
`.claude/data-flow-map.yaml` for the register path, canvas path, declared surface, jurisdictions,
known processors, and any classification extensions. Every key is optional; with no manifest, map
the whole tree, write to `.claude/data-flow/register.yaml`, and say so.

Where the repo also declares `.claude/security-audit.yaml`, honour its `posture`: in **third-party**
posture this skill is read-only by construction too, for the reason recorded in TK-088. Mapping
someone else's code never justifies running it.

## 1. Classification taxonomy

One asset may carry several. The distinctions are load-bearing, not cosmetic:

| Class | What it covers |
|---|---|
| `pii` | Identifies or relates to a living person |
| `special-category` | GDPR Article 9: health, biometrics, genetics, race, politics, religion, trade union, sex life or orientation |
| `phi` | Health information under a US HIPAA-style regime, where that applies |
| `pci-chd` | Cardholder data: PAN, cardholder name, expiry, service code |
| `pci-sad` | Sensitive authentication data: full track, CVV/CVC, PIN and PIN blocks |
| `credentials` | Secrets, tokens, keys, session material, password hashes |
| `confidential` | Business-confidential, including anything under an NDA |
| `restricted` | Legally or contractually constrained in what may be *done* with it, regardless of who sees it |
| `internal` | Not for publication, no legal constraint |
| `public` | Cleared for any audience |

`confidential` and `restricted` are separate axes on purpose: confidential answers *who may see
this*, restricted answers *what may lawfully be done with it*. An asset can be one without the
other, and collapsing them loses the constraint that actually binds.

**An asset with no classification is a finding, not a pass.** Unclassified data is unexamined data,
and the two are indistinguishable in a clean report. Same rule the repo already applies to
unvalidated surfaces in `scripts/check-coverage.sh`.

## 2. Inventory the assets

Work from evidence in the tree, never from assumption. Schemas and migrations, model and entity
definitions, API request and response types, form and validation code, event and analytics payload
builders, log statements, fixtures and seed data, IaC describing stores and queues.

Per asset record: `id`, name, classification set, the **evidence** (`file:line`) that establishes
it, purpose, lawful basis (GDPR Article 6, plus an Article 9 condition wherever
`special-category` appears, because a lawful basis alone is not sufficient for it), retention,
residency, encryption in transit and at rest, and whether a third party handling it acts as
processor or controller.

## 3. Sources: where each type is pulled from

For every asset, establish the entry: direct user input, a third-party API or partner feed,
another internal service, a device or sensor, a public dataset, or derivation from other assets.
**Derived assets inherit the highest classification of their inputs** unless a documented
transformation demonstrably breaks the link, and pseudonymisation does not break it (a key exists
somewhere, so it stays `pii`). Anonymisation does, and the claim needs evidence.

## 4. Sinks: where the data is sent

Every destination, with transport and controls: third-party processors and SaaS, analytics and
telemetry, error reporting, email and SMS providers, payment processors, partner integrations,
object storage and backups, log aggregation, and any cross-border transfer.

Rules that turn observations into findings:

- **Cross-border transfer needs a named mechanism** (adequacy decision, SCCs, binding corporate
  rules). A transfer with none recorded is a blocker.
- **`pci-sad` must not be stored after authorisation.** Storage is prohibited outright, so it is a
  blocker on sight and not a severity judgment.
- **`credentials` reaching a log sink or an analytics payload is a blocker**, whatever the volume.
- **A sink with no owning purpose is a finding.** Data going somewhere nobody can name a reason for
  is the definition of over-collection.

## 5. Flows and exfiltration risk

A flow is `asset -> source -> store -> sink`, carrying: classification set, transport, controls
(encryption, tokenisation, field-level redaction, allow-listing), volume, and destination trust.

Rate each flow's exfiltration risk on four axes: **classification** carried, **volume**,
**destination trust**, and **control strength**. High classification with weak controls to a
low-trust destination is a **blocker**; a real weakness with a compensating control is **major**;
hygiene is **minor**. The severity vocabulary matches the rest of the fleet so the audit can
aggregate it.

Say explicitly what the map cannot see: runtime configuration, data added by operators, and
anything a dependency does internally. An inventory that quietly overstates its coverage is worse
than one that names its edges.

**Every claim carries a verification status and meets its claim-class burden**, per
`config/verification-doctrine.md`. This skill's characteristic claim is an existential negative
("no telemetry", "nothing leaves the machine"), which is only established by a stated exhaustive
sweep: the SDK and API names searched, the scope, and what came back. Before any flow is reported
as a blocker, hand it to the `sc-refuter` agent per §4 of the doctrine; a refuted flow is recorded
withdrawn with its refuting evidence, never deleted. Findings then flow through the
[`sc-review-loop`](../sc-review-loop/SKILL.md) conventions at the repo's declared cap.

## 6. Outputs

1. **The register**, machine-readable, at the manifest's path (default
   `.claude/data-flow/register.yaml`). This is the durable asset every other tool reads. Generate it
   deterministically: a second consecutive run is a zero diff.
2. **The canvas.** A published Artifact carrying a source-to-sink diagram, the classification
   register beneath it, and the exfiltration risks ranked worst first. Re-publish to the same URL
   so the map keeps one stable link. Load the `artifact-design` skill before writing it, and
   `artifact-diagramming` for the flow diagram.
3. **The report**, ending in the §7 verdict line.

## 7. The publish gate

**A data-flow map is the most sensitive artefact this toolkit generates.** It names internal
hostnames, third-party processors, secret names, and exactly where the personal data sits, in one
page. Publishing sends it to a hosted surface, where it may be cached after deletion.

So: **write the local file first, always. Publish only after
[`sc-nda-check`](../sc-nda-check/SKILL.md) returns PASS for the manifest's declared surface.**
Undeclared surface means `public`, the most restrictive. No pass, no publish, and say plainly that
the canvas was withheld and why. This gate fails closed and is never waived for convenience.

```
VERDICT: <repo-key> MAPPED (<a> assets, <f> flows, <b> blocker, <m> major, <n> minor)
VERDICT: <repo-key> BLOCKED (<reason>)
```

## 8. Fleet mode

Enumerate registry repos (minus anything matched by `exempt`; `~/projects/personal/*` is not
excluded by location), fan out one read-only
`sc-data-flow-mapper` per repo in parallel, and aggregate into one table: repo | assets | flows |
highest classification | blocker | major | minor. Never publish a canvas per repo from fleet mode;
the fleet output is the table, and individual canvases are opt-in through §6.

```
VERDICT: FLEET (<n> repos, <a> assets, <f> flows, <b> blocker total)
```

## 9. Boundaries

- **Describes, never judges vulnerabilities.** Exploitability, CVEs and practice gaps are
  `sc-security-audit`'s lane. Name them, do not re-derive them.
- **Evidence or nothing.** Every asset, source and sink cites `file:line`. An inferred flow is
  labelled as inferred.
- **Never invent a lawful basis, a retention period, or a transfer mechanism.** What cannot be
  established from the repo is recorded as unknown, which is a finding a human resolves.
- **Not legal advice.** The register is input to a DPIA or an Article 30 record, not a substitute
  for one.
