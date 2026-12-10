---
name: sc-gitops-audit
description: >-
  Audit a git repository against its gitops tier (public or private) and report or fix gaps.
  Use when the user says "gitops audit", "check repo hygiene", "audit my repo", "is this repo
  set up right", "check branch protection / hooks / signing", or after creating a new repo that
  should adopt the standard. Checks hooks, signed commits, PR-only enforcement, secret scanning,
  branch protection/ruleset, CODEOWNERS/SECURITY/LICENSE/dependabot, and CI gates per tier,
  then optionally applies fixes. Also audits the whole fleet ("audit all repos", "which repos
  drifted", "fleet audit", `--all`) by fanning out one read-only sc-gitops-auditor agent per
  registry repo. Ends with a single VERDICT line.
requires:
  skills: [sc-open-pr]
  agents: [sc-gitops-auditor]
  instance:
    - config/gitops-tiers.json
    - config/projects.json
  host:
    - .claude/open-pr.yaml
  commands: [git, gh, jq]
---

# sc-gitops-audit

Audit a repo against the two-tier gitops standard. Report-only by default; apply fixes when asked.

**Dispatch.** Default is **single-repo** (the current/named repo) — run §0–§5 inline. If the user
asks to audit **the fleet** ("audit all repos", "which repos drifted", "fleet audit", `--all`),
run **§6 fleet mode** instead: fan out one read-only `sc-gitops-auditor` agent per registry repo
and aggregate. Single-repo fixes still flow through §5.

## 0. Resolve tier and config
- Read `~/.claude/config/gitops-tiers.json`. Find the repo by `~/`-relative path key, or by
  GitHub slug key, or fall back to `gh repo view <slug> --json visibility` (PUBLIC→public,
  PRIVATE→private). Exemption is **the `exempt` array only**. A path under
  `~/projects/personal/*` is not exempt by location; a private-tier repository there is
  audited. Report EXEMPT and stop only when the registry lists the repo (or a matching
  glob) in `exempt`.
- Resolve `${...}` paths via `~/.claude/config/projects.json` (no fallback: an unresolved key is a stop).

## 1. Checks — both tiers
- **Hooks attached**: `git config core.hooksPath` is `~/.claude/gitops/hooks` (or the repo is
  flagged `self_managed_hooks` and has its own `.githooks/`). `gitops.tier` set in git config.
- **Signing, commits**: `commit.gpgsign=true` (repo or global) and a `user.signingkey` present;
  spot-check the last commit is signed (`git log -1 --format='%G?'` ∈ G/U/E).
- **Signing, tags**: `tag.gpgSign=true` (repo or global), so an annotated tag signs by default, and
  `tag.forceSignAnnotated=true`, so one that cannot be signed fails instead of being written
  unsigned. Config is only intent, so **check the artefact too**: the newest release tag must
  verify (`git tag -v <tag>` reports a good signature). Intent was exactly what was already
  satisfied when two consecutive release tags shipped unsigned here, both carrying security-control
  changes, with the request for signed tags on record between them; nothing looked at a tag object.
- **Tag backlog, counted not failed**: older release tags that do not verify are reported as a
  count with the newest offender named, never as a failure. A gate that fails on day one against
  inherited content gets bypassed rather than adopted (TK-025), and re-signing a published tag is
  a release decision about consumers who may already pin it, not a hygiene fix.
- **Deliberately not required**: `push.gpgSign`. A signed push needs a receiving end that
  advertises the capability, and where it does not, every push is refused; it is not part of this
  standard, and a repo that wants it verifies its forge first. `merge.verifySignatures` verifies
  rather than signs and belongs per repo, because globally it refuses any merge of an upstream
  commit nobody here signed. Where `gpg.format=ssh`, also require `gpg.ssh.allowedSignersFile` to
  exist, or verification passes on this machine and nowhere else.
- **PR-only**: confirm the `pre-commit` branch guard is in place (hooks attached covers this).
- **Secret hygiene**: `gitleaks detect --no-banner --redact` over history is clean (or note the
  range scanned). `.gitignore` excludes secret-shaped files and build artefacts.
- **dependabot**: `.github/dependabot.yml` present if the repo has package manifests.

## 2. Checks — public tier (adds)
- **Branch protection/ruleset** on the default branch via `gh api repos/<slug>/rulesets` or
  branch protection: PR required, required status checks, no force-push, **require signed commits**.
- **Repo files**: `SECURITY.md`, `LICENSE`, `CODEOWNERS` present.
- **Secret scanning + push protection** enabled (`gh api repos/<slug>` →
  `security_and_analysis`). Free on public repos.
- **CI required checks**: lint/build/test; **every `uses:` is a 40-char SHA** (no tags/branches);
  security scanning for the stack (npm audit / trivy / semgrep as applicable); OpenSSF Scorecard
  workflow; **NDA forbidden-token scan** (public content is a `public` surface).
- **Deploys**: OIDC only, no long-lived tokens.

## 3. Checks — private tier
Same local controls as §1, plus server-side CI and branch protection. The reference
implementation, as of 2026-09-02: SHA-pinned workflow,
gitleaks CLI job, ruleset on `main` (PR required including admins, required checks, branch
up to date, signed commits, no force-push, no deletion).

- **CI required.** A workflow on `pull_request` and `push` to the default branch.
  `permissions: contents: read`. Every `uses:` is a 40-char SHA. Two jobs at minimum:
  the host `gitops.repocheck` (or the host's documented equivalent), and a gitleaks scan
  of full history that `--no-verify` cannot skip. Pin gitleaks by version and verify the
  tarball SHA-256. Do not use `gitleaks-action` on organisation repos: it requires a paid
  licence key and fails closed without one. NDA token scan of *file content* is public-tier
  only; private CI must not fail on client names in files.
- **Branch protection / ruleset** on the default branch: PR required (admins included),
  required status checks (the CI jobs above) with the branch up to date, require signed
  commits, no force-push, no deletion. Required reviewing count may be zero on a solo
  repository; the point is a pull request, not a second reviewer. If `gh` returns 403
  because the GitHub plan does not offer it, `N-A — server-side needs Pro/Team; enforced
  locally (hooks)`, severity **major**. If the plan offers it and it is missing or
  partial, **FAIL blocker**.

## 4. Report
For each check: PASS / FAIL / N-A with a one-line reason. Group by tier section. Map severity:
missing commit signing/secret-scan/NDA-scan-on-public = **blocker**; missing branch
protection on public, or on private where the plan offers it = **blocker**; missing CI
on private = **blocker**; a newest release tag that does not verify = **blocker on public
tier** (consumers pin tags and vendor from them), **major on private**; missing
`tag.gpgSign`/`tag.forceSignAnnotated` = **major**; private branch protection 403 because
the plan does not offer it = **major**; missing dependabot/CODEOWNERS/Scorecard = **major**;
an older unverifiable tag = **minor** (backlog); cosmetic = **minor**. End with the exact line:
`VERDICT: PASS` or `VERDICT: ISSUES — <n> blocker, <n> major, <n> minor`.

## 5. Fix (only when asked)
- Local: run `~/.claude/gitops/setup-gitops.sh <repo> [tier]` to attach hooks + tier config.
- Tag signing: `git config --global tag.gpgSign true` and
  `git config --global tag.forceSignAnnotated true`. **Two consequences to state when applying
  it**, because both have already cost a session: any test fixture that creates a tag must set
  `tag.gpgSign false` in the throwaway repo, or `git tag` fails into suppressed output, creates
  nothing, and the suite measures a repository with no tags (TK-115); and an unsigned tag that is
  **already pushed** is reported, never re-cut here, because deleting and re-pushing a tag
  consumers may pin is the operator's release decision. An unsigned tag that is still local is
  offered for re-cutting with `git tag -s`.
- Server: create/update the branch ruleset (both tiers; private uses the §3 pattern:
  PR required including admins, required CI checks, signed commits, no force-push). On
  public, also enable secret scanning + push protection and add missing
  `SECURITY.md`/`LICENSE`/`CODEOWNERS`/`dependabot.yml`. Add CI as in §3 (private) or §2
  (public). Route any change to repo contents through the
  [`sc-open-pr`](../sc-open-pr/SKILL.md) skill (it reads each repo's `.claude/open-pr.yaml`
  manifest + gate, so the site's NDA attestation is applied automatically).
  Never commit fixes to `main` directly. A 403 on a personal-account free private repo
  is not bypassed: leave it N-A/major and say the plan is the gap.
- Re-run the audit after fixing; report the new VERDICT.

## 6. Fleet mode (audit every repo in the registry)
When the user wants the whole fleet, do not audit serially in-context — fan out:

1. **Enumerate targets.** Read `~/.claude/config/gitops-tiers.json`. The audit set is every key
   under `repos` (both `~/`-relative local paths and GitHub `slug` keys), minus anything matched by
   `exempt`. Do not exclude `~/projects/personal/*` by location. Resolve `${...}` via
   `~/.claude/config/projects.json`.
2. **Fan out one `sc-gitops-auditor` agent per repo, in parallel.** Spawn the `sc-gitops-auditor`
   subagent (subagent_type `sc-gitops-auditor`) for each target; pass it the one pinned repo
   key/path and nothing else. Each agent is read-only, judges only its own repo, and returns a
   `VERDICT: <repo-key> …` line. Run them concurrently (multiple Agent calls in one message, or a
   Workflow `parallel()`/`pipeline()` over the target list) — the audits are independent. For
   local-path keys the agent reads the working copy; for slug-only keys it judges server-side via
   `gh` (local-only checks like hooks/signing then read `N-A — server-side only`).
3. **Aggregate, do not re-derive.** Collect each agent's verdict line. Present one fleet table:
   repo | tier | blocker | major | minor | one-line headline. Sort worst-first (blockers on top).
   Call out **drift** explicitly — a repo that previously passed and now FAILs a control.
4. **Fixes stay per-repo and opt-in.** Do not fix across the fleet automatically. List the repos
   with blockers and offer to fix them one at a time via §5 (each through its own `sc-open-pr`
   flow). Never commit fixes to any `main` directly.

End fleet mode with a single roll-up line:
`VERDICT: FLEET — <n> repos, <p> pass, <i> with issues (<b> blocker total), <e> exempt`.
