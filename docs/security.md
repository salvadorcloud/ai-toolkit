# Security model

What is protected, from what, and where the trust boundaries are. The reporting route is in
[../SECURITY.md](../SECURITY.md); this page is the model.

## What is protected

1. **Credentials.** No secret in any tracked file, on any tier, in any repository the toolkit
   governs. One entry point reads and writes them.
2. **Confidential material.** Client names, engagement facts, exact internal figures and
   personal data must not reach a surface that is not cleared for them.
3. **Identity.** Commits, pushes and API calls must carry the identity the repository declares,
   not whatever the machine happens to be set to.
4. **The operator's voice.** No agent sends a message, mail or invitation as the operator.

## The adversary

Primarily **accident**, not an attacker: the wrong identity on a client commit, a secret pasted
into a tracked file, a personal detail reaching a repository that may be published, a gate
silently skipped because an optional dependency was missing.

That shapes the design. Gates fail closed, they say what they degraded to rather than passing
quietly, and every guard is tested in both directions because an over-denying guard gets
switched off, which is the same outcome as no guard.

## Trust boundaries

| Boundary | Crossed by | Control |
|----------|------------|---------|
| Working tree to git history | commit | signing, conventional commits, branch guard |
| Local repository to remote | push | signed-range verify, gitleaks, hardcoding linter (reports on every push; refuses per the repository's `gitops.hardcoding` mode), public-readiness scan, identity guard |
| Repository to another person | publication, sharing | public-readiness scan, NDA check by surface |
| Session to another person | a message, mail, invitation, comment, a published page | outward-send guard |
| A change to a shared pull request | `gh pr create`, `merge`, `edit` | gitops-via-skills guard: the operation goes through the skill that carries its pre-steps, gate and tier checks |
| Toolkit to consuming repository | vendoring | pinned version plus lockfile, reviewable diff |
| Instance overlay to toolkit | never crossed | instance manifest, gitignore, tracked-file check |

**The one declared exception, and how strong it is not.** The outward-send guard denies
everything in that row outright, save one route: a Confluence page publishes when the caller
declares itself the governance-publishing skill, in the shape `hooks/gitops-via-skills.sh`
already uses for pull requests. A governance document is written to be read, so withholding it
forever is not the right answer either; what the deny is for is the page nobody asked for.

Two things about that route are worth stating plainly rather than leaving a reader to assume the
stronger reading. It authorises a page and stops there: a comment, a Jira write, a space and a
permission grant are all still denied with the declaration set, and the guard's tests assert each
of those by name, because the way a narrow exception fails is by quietly becoming a general one.
And it is a declaration, not an authorisation the guard can verify. On the tool-name layer it is
read from the hook's environment, which a session cannot set for itself mid-run, so the grant is
made when the session starts and lasts it. That stops the accidental publish, which is the one
that happens. It does not stop a determined one, and it is not designed to.

## Secrets

Four layers, most specific first: process environment variable, project secret file
(gitignored, template committed), global secret file at mode 0600, operating-system keychain.
Callers never know which layer answered, so a tool works unchanged in CI where only the
environment layer exists.

The registry records a secret's name, scope, backend and rotation policy. Never a value.

**Known limitation.** Untracking a secret is reversible; history rewriting and credential
rotation are not automatic and are not attempted. Where a secret has ever been committed, the
tooling reports it and recommends rotation. Performing it is a human decision. See
[plans/inherited-debt.md](plans/inherited-debt.md).

## Publication safety

`scripts/check-public-ready.sh` is the control that makes publishing a one-step decision:
instance data is never tracked, no sensitive token appears outside the attribution allowlist, no
identity is hardcoded in tool logic, and no secret-shaped file is tracked. A public-tier
repository (tier read from `.claude/profile.yaml`, then git config) must also track a `LICENSE`
at its root: a warning by default and a failure under `--strict`, because code published with
no licence is all rights reserved, whatever its author intended.

The sensitive-token list is read from **outside** this repository. Committing a list of client
names to a repository that may be published would leak precisely what the list exists to
protect. With no list available the scan degrades to a warning and says so; `--strict` turns
that into a failure, and CI runs strict.

## Guards and their tests

Every guard in `hooks/` and `scripts/` has a test in `tests/` proving it denies what it must and
allows what it must. `tests/run.sh` runs them all; CI runs it on every change.
