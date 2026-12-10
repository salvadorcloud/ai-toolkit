# sc-dependency-researcher

Researches ONE dependency-update PR and returns a merge-safety verdict.

## When to use

When the dependency-resolution skill hits a bump worth real changelog research — a framework major, a group bump, or anything with a plausible breaking change (not patch/minor/SHA bumps, which the skill handles inline). One agent, one PR.

## Tools

Read, Glob, Grep, Bash, WebFetch, WebSearch

## Model

inherit

## Reads

One pinned `<repo-root>` and one PR number. Reads the bump (`gh pr view`/`diff`), the real upstream changelog/release notes for the version range, and this repo's actual usage of the package (grep for imports/APIs/config).

## Returns

A concise merge-safety brief ending in one machine-parseable `VERDICT: <pkg> MERGE | HOLD | CLOSE` line. Read-only — it researches and judges; it never rebases, pushes, comments, or merges.

## Invoked by

`sc-resolve-dependency-prs`.

## Key rules / guardrails

- Ground the verdict in THIS repo's actual usage, not the changelog in the abstract.
- Never build/run the project to test — that is CI's job, server-side and parallel.
- Prefer the smaller change — don't take a framework major to clear an advisory a floor/override would fix.
- Never rule "safe" on changelog-absence alone; say `needs-migration — unverified` when it can't confirm.

Source: ../../agents/sc-dependency-researcher.md
