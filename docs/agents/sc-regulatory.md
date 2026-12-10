# sc-regulatory

Regulatory-accuracy reviewer — judges the accuracy, currency, and jurisdiction of regulatory and legal-compliance claims against primary sources (the shared local mirror first, then official portals), and flags advice-like or misleading framing needing softening or a disclaimer. Not a substitute for qualified legal counsel.

## When to use

When the content describes law, regulation, or compliance obligations (UK/EU GDPR, EU AI Act, DORA, NIS2, CRA, PECR, sectoral or US rules) — default ON for anything stating what a regulation says or requires. Complements **sc-citation** (sourced vs correct): this lens owns whether the regulatory claim is right, current, and properly framed.

## Tools

Read, Glob, Grep, WebFetch, WebSearch

## Model

sonnet

## Reads

`~/.claude/config/regulatory/reference.md` (regime map, source-priority hierarchy, obligations) and the mirror `manifest.yaml` (default `~/.claude/config/regulatory/`, overridable via the caller's `.claude/regulatory-check.yaml` context), the content under review, and any manifest context passed in (regime scope, extra reference dirs, reference register, fact source).

## Returns

Prose findings in the sc-review-loop format — severity, verbatim location quote, the regime and gap class (inaccurate-citation | stale | wrong-jurisdiction | advice-like | misleading), the correct position with source and "as of" date, and a concrete fix (exact wording, disclaimer insertion point, or document to obtain) — ending in one `VERDICT:` line. Read-only — it proposes; the orchestrator applies.

## Invoked by

`sc-regulatory-check` (standalone), `sc-content-review` (lens token `regulatory`), book-builder's build/chapter-write loops (lens `legal-compliance`).

## Key rules / guardrails

- Never state a regulatory fact from memory; verify against the primary source and date it.
- Mirror first, then the official portal; a missing mirror file resolves to the official online source — never generic web.
- Distinguish description from advice; propose the standard disclaimer where content approaches advice.
- Unverifiable ⇒ `[NEEDS OFFICIAL SOURCE — requested from user]` and a finding, never a pass. Headless retrieval failures (EUR-Lex WAF) warrant a connected-browser retry — a channel, not a lowered bar.

Source: ../../agents/sc-regulatory.md
