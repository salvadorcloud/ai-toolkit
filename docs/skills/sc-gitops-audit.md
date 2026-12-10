# sc-gitops-audit

Audit a git repository against its gitops tier (public or private) and report or, when asked, fix the gaps.

## When to use / trigger

"gitops audit", "check repo hygiene", "audit my repo", "is this repo set up right", "check branch protection / hooks / signing", or after creating a new repo that should adopt the standard.

## Reads

- `~/.claude/config/gitops-tiers.json` (tier registry, exempt list) and `~/.claude/config/projects.json` for path resolution.
- Repo git config, hooks, `gh api` rulesets/security settings, and repo files (CODEOWNERS/SECURITY/LICENSE/dependabot/CI).

## Writes

- Nothing by default (report-only). When asked to fix: runs `~/.claude/gitops/setup-gitops.sh` locally and routes any content change through **sc-open-pr** (never commits to `main`).

## Calls / called by

- Defers all content fixes to the **sc-open-pr** skill (which applies the repo's NDA attestation gate).

## Key rules / guardrails

- Repos listed in registry `exempt` report EXEMPT and stop. A path under
  `~/projects/personal/*` is not exempt by location.
- Severity map: missing commit signing/secret-scan/public-or-available-private branch-protection/NDA-scan/private-CI, or a newest release tag that does not verify on a public repo = blocker; missing `tag.gpgSign`/`tag.forceSignAnnotated`, dependabot, CODEOWNERS, Scorecard, or private branch protection 403 on a free personal plan = major; an older unverifiable tag (counted backlog) and cosmetic = minor.
- Signing is judged as artefact, not intent: config says a tag *would* be signed, `git tag -v` says the released one *is*. Two consecutive release tags shipped unsigned here while the config check passed.
- `push.gpgSign` is deliberately not required: a signed push needs a forge that advertises the capability, and where it does not, every push is refused.
- Public tier requires SHA-pinned CI actions and an NDA forbidden-token scan. Private tier
  requires the same SHA-pinned CI (host `gitops.repocheck` plus a gitleaks CLI job) and
  branch protection on the default branch; a 403 because the GitHub plan does not offer
  rulesets is **major**, not a pass. Exemption is the registry `exempt` array only, never
  `~/projects/personal/*` by location.
- Never commit fixes to `main` directly.

## Invocation

`/sc-gitops-audit`

Source: ../../skills/sc-gitops-audit/SKILL.md
