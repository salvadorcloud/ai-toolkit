# sc-brand-design

Judges component/layout/style changes against a declared brand identity and design rules.

## When to use

When a diff touches the design source files the manifest names (components, layouts, styles, the token config, brand config, assets). Catches the judgment gaps a config linter and an automated visual check cannot reason about: a literal that should be a token, an un-logged intake value, a contrast-failing pairing, a raw or off-policy image.

## Tools

Read, Glob, Grep

## Model

sonnet

## Reads

The diff (or changed design files), the **SURFACE** (design shipped to web is `public`), and `.claude/brand-design.yaml` context: `brand_docs`, `token_sot`, `design_paths`, `deviation_log`, `imagery_policy`, `intake_default`. Stops if the token SoT or brand docs are missing.

## Returns

Prose findings in the sc-review-loop format, always naming what could NOT be verified in code and must be confirmed in a rendered visual check, ending in a `VERDICT:` line. Read-only content-review lens — does NOT replace a rendered visual check.

## Invoked by

`sc-content-review`.

## Key rules / guardrails

- Discipline, not taste — stray hex/spacing/type literals outside the SoT and un-logged intake are majors.
- A CDN font where the baseline self-hosts is a blocker (route to sc-security-posture).
- A failing/risky WCAG 2.2 AA contrast pairing is a blocker; never pass it.
- Holds the manifest's intake stance — flags undisciplined intake, not novelty.

Source: ../../agents/sc-brand-design.md
