# sc-nda-check

Universal, surface-aware NDA gate that scans any draft content for disclosure violations before it leaves the machine.

## When to use / trigger

Whenever content is about to be sent, published, exported, or pasted externally; whenever a draft mentions a past client or engagement; or "nda check", "is this safe to send/publish", "scan this". Surfaces: `cv` | `pitch` | `site_context_a` | `site_context_b` | `book` | `linkedin` | `public` | `client_workspace` (default to `public` if undeclared; `client_workspace` is a reply to the client inside its own tenant, and needs a registry entity that declares it as the tenant).

## Reads

- `~/.claude/config/facts/engagements.yaml` (entity disclosure registry) plus companions `obligations.yaml`, `references.yaml`, `claims-evidence.yaml`.
- The canonical forbidden-token scanner and `narrowing-descriptors.json` in the salvador-cloud-site repo (resolved via projects.json).
- On `client_workspace`, the directory holding the tenant entry's `fact_source` (the engagement's personal material), for comparison only; nothing from it is quoted.

## Writes

- Nothing. Returns a severity-ranked findings report with concrete proposed replacements and a single VERDICT line.

## Calls / called by

- Spawns no agents. Called as the NDA gate by **sc-cv-build**, **sc-content-review** (the `nda` lens), **sc-import-design**, **sc-open-pr**, and the book pipeline skills.

## Key rules / guardrails

- Fail closed: a missing/unparseable registry, companion file, or scanner is a blocker — never substitute an improvised token list.
- `alwaysForbidden` tokens are blockers on every surface including cv and pitch; exact-form internal metrics on public surfaces are blockers regardless of attribution (use `public_range` forms).
- Verbatim references must match character-for-character and respect their `grants`; unknown entities are a major and default to the most restrictive rules.
- `client_workspace` inverts the others: the tenant's own information is allowed, every other entity is at its most restrictive, nothing from the engagement's personal material is restated, and on an open-reach destination the tenant's own information is limited to what the thread is about. The send is the disclosure, not the draft.
- Content proceeds outward only on `VERDICT: PASS`, save an explicit, on-record user override.

## Invocation

`/sc-nda-check`

Source: ../../skills/sc-nda-check/SKILL.md
