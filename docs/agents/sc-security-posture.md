# sc-security-posture

Judges an IaC / security-header / DNS-email diff against a declared, locked baseline.

## When to use

When a diff touches the IaC paths, header/CSP, DNS/email, or a security-relevant edge function the manifest names. Catches CSP weakening, a new third-party origin, relaxed DMARC/CAA/DNSSEC/SPF/DKIM/MTA-STS, loosened WAF or rate limits, unpinned actions, inline secrets — the things a config linter cannot reason about.

## Tools

Read, Glob, Grep

## Model

sonnet

## Reads

The diff (or changed paths), the **SURFACE** (posture changes treated as `public`), and `.claude/security-posture.yaml`: `baseline_docs`, `iac_paths`, the declared locked `baseline` values, and `plan_revision_process`. Stops if the manifest or `baseline` is missing (itself a finding).

## Returns

Prose findings in the sc-review-loop format, ending in a `VERDICT:` line. Read-only content-review lens — critiques, never edits or applies.

## Invoked by

`sc-content-review`.

## Key rules / guardrails

- Any move that weakens a declared control is a finding; severity follows the baseline's emphasis.
- CSP weakening, removed/weakened required headers, and weakened DMARC/DNS are blockers.
- A new third-party origin is a blocker until self-hosted or SRI-pinned (where the baseline forbids them).
- A deliberate change must go through the `plan_revision_process`, not silently pass.

Source: ../../agents/sc-security-posture.md
