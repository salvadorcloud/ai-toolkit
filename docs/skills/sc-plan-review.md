# sc-plan-review

Review a PLAN or proposal document (a docs/plans/** revision, roadmap change, content-refresh or migration proposal, RFC) BEFORE it is adopted or executed — multi-lens, severity-ranked, and grounded: it VERIFIES the plan's claims against the real repository instead of trusting the prose.

## When to use / trigger

"review this plan", "plan review", "check this plan", "is this plan ready / sound / safe to adopt", "pressure-test this proposal", "review before we execute". Two modes: `audit` (default, report only) and `build` (amend the plan document on request).

## Reads

- `.claude/plan-review.yaml` manifest (plan globs, constitution, rule library, lenses with `when`/`role`/`grounds_in`, loop control).
- The target plan (named, under discussion, or newest `plan_globs` match) and every repo file a lens verifies claims against.
- `config/docs/templates/plan.md`, the scaffold a conforming plan is written from.

## Writes

- Nothing in `audit` mode. In `build` mode: the plan document only (with an amendments changelog) — never the code/content the plan proposes.

## Calls / called by

- Fans out one **sc-plan-reviewer** agent per selected lens, in parallel, on the **sc-review-loop** engine.
- Upstream sibling of **sc-content-review** (finished content) and **sc-pr-review** (the diff); it runs before either, on the plan.

## Key rules / guardrails

- Every plan must carry a **Goals** section and a **Success criteria** section. Both are checked before the lenses fan out, because a plan missing either cannot be reviewed against anything, and both are blockers when absent. A Goals section that only restates the request counts as absent.
- Verify, don't trust: every concrete repo claim is opened and marked CONFIRMED/WRONG with `path:line`; a WRONG claim is a blocker.
- The constitution and NDA/source-discipline rules outrank the plan; an inline change to a locked decision is a blocker.
- A committed plan is a public surface — the nda-source lens reviews the plan's own body.
- Applicable-but-unselected lenses are warned about; cap 3 rounds then escalate.
- Manifest absent ⇒ offer to scaffold; never invent lenses silently.

## Invocation

`/sc-plan-review`

Source: ../../skills/sc-plan-review/SKILL.md
