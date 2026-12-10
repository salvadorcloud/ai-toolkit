---
name: sc-nda-check
description: >-
  Scan any draft content (pitch, CV edit, book chapter, web article, case study, LinkedIn post,
  email, reply inside a client's own workspace) for NDA violations before it leaves the machine.
  Use whenever content is about to be sent, published, exported, or pasted externally; whenever
  a draft mentions a past client or engagement; or when the user says "nda check", "is this safe
  to send/publish", "scan this". Surface-aware: rules differ per destination (cv, pitch, site,
  book, linkedin, public, client_workspace).
requires:
  # One operator's engagement data: none of it travels into a repository we do not own.
  instance: [config/facts/engagements.yaml, config/narrowing-descriptors.json, config/projects.json]
  commands: [git, jq]
---

# NDA Check

Universal NDA gate for ALL content the author produces. Any content that leaves this machine —
sent, published, exported, pasted externally — must pass this check for its declared surface
first. There are no exempt surfaces: what varies per surface is the rule set, never whether
the check runs.

Run the steps below in order. Do not skip a step because the draft "looks clean".

## 1. Determine the surface

Take the surface from the user or the calling skill. It must be one of:

`cv` | `pitch` | `site_context_a` | `site_context_b` | `book` | `linkedin` | `public` | `client_workspace`

If no surface is declared, assume `public` (the most restrictive) and say so in the report.
`site_context_b`, `book`, `linkedin`, and `public` are all public surfaces; `linkedin`
follows `site_context_b` rules unless the registry entry says otherwise.

`client_workspace` is a family of its own: disclosure back to the disclosing party, inside its
own tenant. A reply in the client's Slack, a comment in its Jira or Confluence, a mail sent from
the account it issued. One surface covers every tool, because the rules turn on who can read the
content, not on which tool carries it. The reader learning about its own engagement is not the
risk here. The risk is one client's information, or the author's own position over the
engagement, reaching another client. The surface therefore needs two facts before any check
runs:

- **The tenant**: the registry entity whose workspace this is. Only an entity whose `surfaces`
  block declares `client_workspace` can be the tenant. If exactly one entity declares it, that
  entity is the tenant; if several do, the caller names one. No candidate, or several with none
  named, is a declaration failure: run the check at `public`, report the fallback as a finding
  (see Failure handling), and name the entry that needs the surface. An entity that does not
  declare it can never be a tenant, whatever the caller says, so a past client's workspace cannot
  be declared by mistake.
- **The reach** of the destination: `open` (a public channel, an open Jira or Confluence space,
  a distribution list) or `restricted` (a private channel, a restricted space, a mail to named
  recipients). Undeclared reach is `open`, the more restrictive. Step 4 applies it.

What leaves the machine on this surface is the send (decided 2026-10-08). A draft that a draft
tool stores in the tenant, a Slack draft or a mail draft, is not yet a disclosure for this
check, so the no-outward-send sequence stands: draft, then this check on the draft text, then a
person sends. The check never runs after the send.

## 2. Load the rules

- Read the entity disclosure registry: `~/.claude/config/facts/engagements.yaml`. It holds
  one entry per engagement entity: per-surface naming rules, approved descriptors, metric
  forms (`exact` vs `public_range`), testimonial consent index, and consent artifacts.
- Read the three companion registry files from the same `~/.claude/config/facts/` directory:
  - `obligations.yaml` — per-engagement contract requirements (`naming_verdict`,
    `existence_confidential`, `derived_info_covered`, penalties) and `tracked_exceptions`
    (knowingly-retained exact claims with their `scope`).
  - `references.yaml` — verbatim reference / recommendation texts (`verbatim: true`), each
    with a `grants` list of the surfaces it may appear on.
  - `claims-evidence.yaml` — provenance for load-bearing claims (`provenance`, `action`,
    `public_range`, `surfaces_currently_used`).
- Resolve `${...}` path variables via `~/.claude/config/projects.json`. There is no fallback: if the
  file or a key is missing, stop and say which key was needed.
- On `client_workspace`, also list the directory that holds the tenant entry's `fact_source`
  (the parent directory of that file). It is the engagement's personal material, and step 4
  checks the draft against it. Read those files for the comparison only; nothing from them is
  ever quoted in the report.
- If the registry OR any of the three companion files is missing or unparseable, FAIL CLOSED
  (see Failure handling).

## 3. Token scan — every surface, no exemptions

Pipe the full draft through the canonical scanner in the salvador-cloud-site repo. The script
resolves its token config from the CURRENT directory's git root, so it MUST be invoked with the
working directory inside that repo (write the draft to an absolute path first):

```bash
cd ${projects.salvador_cloud_site} && bash scripts/lib/scan-forbidden-tokens.sh < /absolute/path/to/draft.txt
```

The script reads stdin and exits non-zero on any hit. Read the script's usage header first in
case invocation details have changed.

- ANY `alwaysForbidden` hit (internal product names, NPA/incident IDs, internal terminology,
  leadership references) is a **blocker on every surface, including cv and pitch**. There is
  no surface where these tokens are acceptable.
- The scanner also reports `workDescriptionForbidden` client names; interpret those hits per
  the entity rules in step 4 (they are not automatically blockers on cv/pitch).
- On `client_workspace`, a `workDescriptionForbidden` hit is allowed only when it is one of the
  tenant's own names (the `name` and any `brands` its registry entry lists). Any other client's
  name is a **blocker** on this surface, not advisory as on cv and pitch: it is one client's
  name reaching another client.
- Exit code 2 (jq missing, config unreadable) is an environment failure: FAIL CLOSED.

## 4. Entity check

For each registry entity that is mentioned by name OR identifiable from context in the draft:

- Look up `surfaces.<surface>.naming` in the registry. If naming is forbidden on this
  surface → **blocker**; propose the registry `descriptor` as the replacement.
- Any descriptor used in the draft must match the registry verbatim. An improvised variant
  ("a large Dutch parcel carrier" instead of the registry's "a logistics business") is a **major**:
  improvised descriptors leak narrowing detail the enum was rotated to avoid. Propose the
  exact registry form.
- Consult `obligations.yaml` `<entity>.naming_verdict` and `existence_confidential`:
  `naming_verdict: forbidden-pending-consent` hard-blocks naming on every
  public surface INCLUDING `site_context_a`; `permitted` / `permitted-low-risk` allow naming
  per the existing surface rules above.
- Strict-mode entities: naming is forbidden on every public surface INCLUDING `site_context_a`, absent a
  written consent artifact in the registry (contract clause iv — the engagement's existence
  is itself Confidential Information).

On `client_workspace` the entity check splits in two, and then applies the reach:

- **The tenant.** Naming is allowed, and so are the work, the outcomes and the figures: it is the
  tenant's own information going back to the tenant. Three things stay forbidden even here, as
  on every surface: `alwaysForbidden` tokens; fee and contract-term figures; and anything
  restated or summarised from the engagement's personal material, which is every file in the
  directory that holds the entry's `fact_source`. A proposition whose source is one of those
  files is a **blocker** whether it is quoted, paraphrased or summarised, because a derived
  analysis carries its source's provenance. The finding names the file and the offending
  passage of the draft, and never quotes the personal material; the remedy is to re-derive the
  point from a source the tenant already holds, or to drop it. The tenant's own counterparties
  (its vendors, auditors, counsel, customers) are the tenant's information, not engagement
  entities of the author's: they are neither unknown entities under step 10 nor subject to the
  rules for other entities below.
- **Every other registry entity** is at its most restrictive, whatever its own surface rules
  say: naming is a **blocker** (propose the registry descriptor), metrics are ranged (step 5),
  fingerprints are strict (step 7). The reader is a client with every reason to identify a
  previous one, and a descriptor dropped into a thread sits next to the author's name for as
  long as the workspace exists.
- **Reach.** On `open` reach, the tenant's own information is limited to what the thread, the
  ticket or the list is about. A fact about the tenant that the destination has no need of
  (another team's incident, a figure from a different programme, a decision not yet announced)
  is a **major**, with the remedy "move it to a restricted destination or a named recipient".
  On `restricted` reach that limit does not apply. Decided 2026-10-08: the qualifier follows the
  reach of the destination, not whether a third party is present. Who sits in a private channel
  or a restricted space is the tenant's own membership decision, and a third party the tenant
  admitted there reads under the tenant's authority.

## 5. Metric check

Find every figure in the draft (currency amounts, counts, percentages, volumes) and match
against the registry's metric forms. Matching is by recoverability, not string equality: any
figure from which the exact value can be recovered ("over 120 million parcels annually",
"about 2,000 drivers", "$3M+") counts as the exact form. Only the registry's `public_range`
phrasing (or vaguer) escapes the match.

- An exact-form internal metric on any public surface is a **blocker REGARDLESS of
  attribution**. Where the profile declares a single author whose CV, LinkedIn and site map one-to-one,
  so an unattributed exact figure is re-linkable to the engagement — an exact unique number
  IS a compositional fingerprint. De-attribution does not sanitise it.
- The remedy is the registry's `public_range` form (e.g. an exact annual parcel count →
  "more than a hundred million parcels a year"), not removing the client name. Propose it.
- Exact internal figures for an entity the registry marks `ranged_derived_internal` are a
  **blocker on cv and pitch too** (ranged-derived-internal
  rule): disclosure to any third party is prohibited in perpetuity, and recruiters and
  prospects are third parties. Propose the ranged or generified form.

On `client_workspace`, the tenant's own figures may stay exact: they are the tenant's numbers
returning to the tenant, and the de-attribution argument does not arise. Every other entity's
figures are checked as on a public surface, exact form a **blocker** with the `public_range`
form proposed, and `ranged_derived_internal` entities are blocked here as everywhere.

## 6. Claims-evidence check

For any figure in the draft that matches a claim in `claims-evidence.yaml` (match by
recoverability, as in the metric check), apply the claim's recorded provenance and action:

- `provenance: internal` AND `action: range-everywhere` → exact use is a **blocker on every
  surface, including cv and pitch**. Propose the `public_range` form (e.g. "120 million
  parcels annually" → "more than a hundred million parcels a year").
- `provenance: public-but-mischaracterised` → **major** (accuracy): the figure is NDA-safe,
  but the draft wording misdescribes it. Quote the claim's `finding` and propose the
  correction (the figure is not an NDA fix, it is an accuracy fix).
- `provenance: public` AND `action: keep-exact` → **pass**; note that the figure is evidenced
  (cite the claim's public source).
- `action: tracked-exception` → **record, do not block** on the surfaces listed in the
  exception's scope. Read the matching `obligations.yaml` `<entity>.tracked_exceptions[].scope`;
  if the current surface is in that scope, RECORD it as a tracked exception (see Verdict) and
  do not flag it. On any surface NOT in scope, treat the figure as internal → **blocker**,
  proposing the ranged form. State in the report that a tracked exception was applied and on
  what basis (entity, claim, scope).
- A figure with NO `claims-evidence.yaml` entry that looks load-bearing or engagement-derived,
  on a public or cv/pitch surface → **major**: tell the user to add a `claims-evidence.yaml`
  entry recording its provenance before it ships.

On `client_workspace`, a figure that belongs to the tenant needs no `claims-evidence.yaml`
entry: that file records provenance for claims made outward, and nothing on this surface goes
outward. Figures of every other entity are checked exactly as on a public surface, and a tracked
exception applies only if its `scope` names `client_workspace`.

## 7. Fingerprint check — public surfaces

On `site_context_b`, `book`, `linkedin`, and `public`, check combinations of narrowing
descriptors against the thresholds in
`${projects.salvador_cloud_site}/scripts/config/narrowing-descriptors.json`:

- a narrowing pair → **major** (warn)
- a narrowing triple → **blocker**
- Strict mode (registry `strict: true`): ANY narrowing pair → **blocker**

Scope honesty: that config file may list terms for some entities only. For every OTHER
entity, apply the same logic by judgement — any pair of sector + geography + scale +
distinctive-technology details that narrows an anonymised client toward identification is a
**major**; flag it and propose dropping or blurring one element.

On cv/pitch, report narrowing combinations as advisory (minor) only.

On `client_workspace`, apply strict mode to every other entity, whatever its own `fingerprint`
setting: any narrowing pair is a **blocker**. The reader is a client, and narrowing a previous
client toward identification in front of a current one is the leak this surface exists to stop.
The tenant itself is not fingerprinted; it is named.

## 8. Testimonial check

Any named person or company attribution (quote, endorsement, reference) requires a consent
artifact in the registry's entry that grants THIS surface. No matching artifact →
**blocker**; propose the anonymised fallback (role-only attribution, e.g. "CTO, a UK energy
market operator", using the registry descriptor).

Not applicable on `client_workspace`: nothing is published, and the tenant's own people are
addressed, not quoted outward. An attribution to any other entity's person is caught by step 4
as naming.

## 9. Verbatim reference check

If the draft reproduces or attributes a reference / recommendation that matches an entry in
`references.yaml`:

- The quoted text MUST match the registry `text` character-for-character (ipsis literis —
  including any typos or US spellings; do NOT "fix" them). Any paraphrase, truncation,
  grammar or spelling correction, or Britishisation of a logged reference is a **blocker**.
  Show the divergence (draft vs registry) and quote the canonical `text` as the required form.
- Enforce `grants`: a reference quoted on a surface not in its `grants` list is a **blocker**.
  Propose the surface where it is allowed, or note that consent is needed for this surface.
- A reference attributed but NOT in `references.yaml`, on a public surface → **major**:
  capture it verbatim into `references.yaml` (with `verbatim: true`, author, title at time of
  writing, date, and `grants`) before it ships.

Not applicable on `client_workspace`. A reference from any other entity reproduced there is
caught by step 4 as naming.

## 10. Unknown entity

Any engagement-like mention (client, employer, project, named counterparty of past work) that
is not in the registry → **major**. Treat it under the most restrictive rules (public:
naming forbidden, metrics ranged, fingerprints enforced) and tell the user to add a registry
entry to `~/.claude/config/facts/engagements.yaml` before the content ships.

On `client_workspace` this applies to engagement-like entities of the author's only. The
tenant's own counterparties are the tenant's information (step 4), not unknown entities.

## 11. Verdict

Report findings grouped by severity: **blocker**, then **major**, then **minor**. For each
finding give:

- the location, quoting the offending text verbatim,
- the rule violated (which step, which registry field),
- a concrete proposed replacement (registry descriptor, `public_range` form, anonymised
  attribution) — never a vague "rephrase this".

Tracked exceptions are reported under a separate **"Exceptions applied"** note, NOT as a
finding, so the audit trail shows what was knowingly allowed: for each, name the entity, the
claim, the surface, and the scope basis from `obligations.yaml`. A tracked exception applied
in-scope does not by itself count toward the blocker/major/minor totals.

On `client_workspace`, the report opens with one line naming the tenant (its registry id) and
the reach it was checked at, so a wrong tenant is visible before any finding is read.

End the report with exactly one machine-parseable line:

```
VERDICT: PASS
```

or

```
VERDICT: ISSUES — <n> blocker, <n> major, <n> minor
```

Content may proceed outward ONLY on `VERDICT: PASS`. The single exception is an explicit user
override, which you must state back to the user as an override ("Sending despite N unresolved
NDA findings, on your explicit instruction") so the decision is on record.

## Failure handling — fail closed, never open

- Scanner script missing, unreadable, or exiting 2: treat as a **blocker**. Tell the user the
  canonical scanner in the salvador-cloud-site repo is unavailable and the check cannot pass
  without it. Do NOT substitute an improvised token list.
- Registry (`engagements.yaml`) missing or unparseable: treat as a **blocker** likewise; the
  entity, metric, and testimonial checks cannot run without it.
- Any companion file (`obligations.yaml`, `references.yaml`, `claims-evidence.yaml`) missing
  or unparseable: treat as a **blocker** likewise; the entity, claims-evidence, and verbatim
  reference checks cannot run without them.
- `narrowing-descriptors.json` missing: fingerprint check fails closed on public surfaces and
  on `client_workspace` (**blocker**); on cv/pitch report it as a major and continue the other
  checks.
- `client_workspace` declared with no resolvable tenant (no entity declares the surface, or
  several do and none was named): run the check at `public`, and report the fallback itself as
  a **major** so the result cannot be read as a pass of the surface that was asked for. Name
  the registry entry that needs a `client_workspace` line.
- On `client_workspace`, the directory holding the tenant's `fact_source` missing or
  unreadable: the personal-material check cannot run, which is a **blocker**.
- Never weaken any failure to a pass. A check that could not run is a check that failed.
