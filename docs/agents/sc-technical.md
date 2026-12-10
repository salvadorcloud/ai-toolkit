# sc-technical

Cybersecurity and AI subject-matter depth lens — correct, current, and pitched for senior practitioners.

## When to use

When the content makes security/AI technical assertions and you want subject-matter depth, not just claim-vs-source grounding. Checks threat models, architectures, controls, crypto, attack/defence claims, and AI/ML specifics, mapping to frameworks (MITRE ATT&CK, OWASP incl. LLM Top 10, NIST AI RMF). Complements sc-domain-accuracy.

## Tools

Read, Glob, Grep, WebFetch, WebSearch

## Model

sonnet

## Reads

The content (or a path), the **SURFACE**, and optional `.claude/technical.yaml` context: the audience persona/altitude, the `domain_scope` (cyber / cloud / AI-ML), any `frameworks` to check mappings against, a `glossary`/terminology source, and relevant sources. Falls back to standard frameworks when absent.

## Returns

Prose findings in the sc-review-loop format, citing the source checked, ending in a `VERDICT:` line. Read-only content-review lens — critiques, never edits.

## Invoked by

`sc-content-review`, `sc-book-build`, `sc-chapter-write`.

## Key rules / guardrails

- Check framework mappings are actually right (correct technique ID/category, not a plausible mis-cite).
- An invented/wrong technical claim a sceptical CISO would catch is a blocker; outdated/wrong-mapping/unsound-recommendation is a major.
- Don't approve claims you can't substantiate — verify against primary/authoritative sources.
- Keep any dual-use/offensive detail at the level the audience needs, no further.

Source: ../../agents/sc-technical.md
