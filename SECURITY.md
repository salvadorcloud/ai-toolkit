# Security policy

## Reporting

Report a suspected vulnerability to **giovanni@salvador.cloud**. Please do not open a public
issue for a security report. Expect an acknowledgement within five working days.

## What this repository contains, and deliberately does not

It contains tooling: hooks, linters, guards, schemas, skills, agents and standards. It contains
**no** credentials, no customer or client data, no personal data, and no engagement information.
That is a gated property, not a convention: `scripts/check-public-ready.sh` runs on every change
and fails on any instance-data path or forbidden token (Goal G4, TK-003).

Instance data (path and tier registries, disclosure and claims registries, personas, voice
profiles, the secrets registry, the secret store) lives in a private overlay outside this
repository. This repository ships only `.example` templates for it.

## Secrets

No secret is ever committed, on any tier, in any file. Secrets resolve through one entry point
(`scripts/sc-secret`) in this order, most specific first: process environment variable, project
secret file (gitignored, with a committed template), global secret file at mode 0600, then the
operating-system keychain. The versioned registry records a secret's name, scope, backend and
rotation policy, never its value.

## Gates

| Gate | What it stops | Where |
|------|---------------|-------|
| Public-readiness scan | Instance data or a forbidden token entering the repository | `scripts/check-public-ready.sh`, CI and pre-push |
| Hardcoding and placement linter | Home and project paths, secret-shaped files, literal secrets in shell | `gitops/lib/check-hardcoding.sh`, CI and pre-push (reports; refuses per the repository's `gitops.hardcoding` mode) |
| Secret content scan | Committed credentials by entropy | `gitleaks`, pre-push |
| Signed commits | Unsigned history | `gitops/hooks/pre-push` |
| Identity guard | Commits, pushes and API calls under the wrong git or GitHub identity | `hooks/identity-guard.sh` |
| Outward-send guard | An agent sending a message or email on your behalf | `hooks/no-outward-send.sh` |
| Docs gate | Documentation drifting from source | `scripts/check-docs.sh`, CI |
| Vendored-copy integrity | A vendored gate altered after it was vendored, so a repository runs something other than the version its lockfile names. Detects drift and accident, not a determined adversary: the manifest is committed beside the tree it attests, so a coordinated edit of both is caught by review of that diff, not by this check | `sct vendor --check` against `.claude/toolkit.manifest`, pre-push |

Every guard ships with a test proving it both denies what it must and allows what it must
(Goal G46). A guard that over-denies gets switched off, which is the same outcome as no guard.

## Threat model, briefly

The adversary this repository defends against is **accident**: the wrong identity on a client
commit, a secret pasted into a tracked file, a personal detail reaching a repository that may be
published, a gate silently skipped because an optional dependency was missing. Gates therefore
fail closed and say what they degraded to, rather than passing quietly.
