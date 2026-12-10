# Architecture

What the parts are, how they fit, and which decisions shaped them.

## The one idea

**A generic engine, plus per-instance declarations.** Every tool here is written to work in any
repository. Everything specific to a repository lives in that repository's own profile;
everything specific to a person or a machine lives in a private instance overlay that this
repository ships only templates for.

That split is what makes three otherwise incompatible things true at once: one canonical source
of truth, portability to machines and accounts that are not the author's, and a repository that
can be published without a scrub.

## The layers

```
  toolkit (this repository)      generic engine: skills, agents, gates, schemas, standards
        |
        |  vendored at a pinned version, recorded in a lockfile
        v
  consuming repository           .claude/profile.yaml  + .claude/<skill>.yaml overlays
        |
        |  optional, skipped when a repository declares itself self-contained
        v
  instance overlay (private)     path registry, tier registry, disclosure and claims
                                 registries, personas, voice profiles, secret store
```

## Resolution precedence

Most specific wins (TK-010):

```
repo local override  >  repo profile  >  global instance config (optional)  >  vendored defaults
```

Every resolution records which layer answered. The global layer sits **below** the repository's
own declarations and above the vendored defaults, and is optional: that ordering is what makes
"runs correctly with no `~/.claude` present" true rather than aspirational. A repository may
declare `self_contained: true` to skip it entirely.

This is deliberately the same resolution-order-with-provenance shape that secrets already use,
so there is one idea in the fleet rather than two.

## Components

| Component | Responsibility | Notes |
|-----------|----------------|-------|
| `bin/sct` | The single entry point | Repositories never call an individual script by path |
| `lib/common.sh` | Root pinning, precedence resolution, dependency checks, verified forge-account pinning, output | Every design rule that must exist in exactly one place |
| `schemas/` | The contract each declaration must satisfy | The keystone: onboarding, validation, failure and drift detection are one implementation driven by these |
| `gitops/hooks/` | commit-msg, pre-commit, pre-push | Attached by `core.hooksPath`, tier read from git config |
| `gitops/lib/check-hardcoding.sh` | Placement and hardcoding | Never re-implements entropy detection; that is gitleaks' job |
| `gitops/lib/push-hardcoding.sh` | The pre-push step that runs the linter over what a branch adds | A script rather than lines in the hook, so the suite runs it; the linter it uses is the one beside it, never a vendored copy |
| `gitops/lib/resolve-scanner-root.sh` | Where the canonical token scanner is | The path registry, then a declared variable; an undeclared location is never guessed, and a declared one that points at nothing refuses the push |
| `hooks/no-outward-send.sh` | Denies sending as the operator | Matches on tool-name suffix, not server id; and on the shell routes to the same systems, including CLIs that carry their own OAuth session (`acli`, `gws`) and HTTP clients reaching the same APIs. Where a system has two routes, both layers carry the rule: the Atlassian MCP writes are denied alongside `acli jira workitem` and an HTTP write to Atlassian. Two declared exceptions, which do not cross. Carried on both layers: a Confluence page publishes when the caller declares the governance-publishing skill, and a comment, a Jira write, a space or a permission never rides it. Carried on the tool-name layer only: a session declared as register operator may create a private Slack channel and post to a channel, and write to issues in the Jira projects listed at launch; a message to a person, a public channel, an edit of an existing comment, a delete, an unlisted project and every shell route never ride it. The generic Atlassian runners `executeWrite` and `executeDestructive` are denied to everyone |
| `hooks/identity-guard.sh` | Denies acting under the wrong identity, and a profile committed into someone else's namespace | Asks the forge (`gh api user`), because the local account label can disagree with the credential |
| `scripts/check-public-ready.sh` | Keeps publication a one-step decision | Token list read from outside the repository |
| `config/docs/` | The documentation standard and its checker | Referenced by every repository, copied by none |

## Control flow: a gate running

```mermaid
flowchart TD
  A[git push] --> B[gitops/hooks/pre-push]
  B --> C{tier from git config}
  C --> H[identity-guard: profile vs machine]
  H --> D[signed commits over the pushed range]
  D --> E[gitleaks: secret content]
  E --> G[token scan: the canonical scanner, or check-public-ready when none is declared]
  G --> F[check-hardcoding: placement, over what the branch adds]
  F --> R[repository check, when one is declared]
  R --> H2[sct vendor --check: vendored gates match the manifest written when they were vendored]
  H2 --> I{any block?}
  I -- yes --> J[refuse, name the finding and the fix]
  I -- no --> K[push proceeds, silently]
```

The range gated is only what the push introduces (`--not --remotes=origin`), never all of
history. Without that, a rebase onto an updated default branch sweeps in commits already on the
remote, the hook fails on somebody else's unsigned squash-merge tip, and the hook gets disabled.

## Decisions that shaped this

Full reasoning in [decisions/log.md](decisions/log.md). The ones with the widest blast radius:

- **TK-001.** A dedicated repository rather than a dotfiles subtree, resolving an open item left
  by the 2026-06-11 shared-tooling plan.
- **TK-004.** Fresh history, because a repository that becomes publishable later is not
  publishable at all: its history is not.
- **TK-005 and TK-020.** Instance data ships as templates, inventoried by an explicit list
  rather than a filename pattern, so the classification fails loudly rather than quietly.
- **TK-007.** A pinned vendoring installer rather than submodules, because submodules cannot
  express profiles and are friction in a client's clone.
- **TK-010.** The amended precedence chain, above.
- **TK-013.** Worktree per session as the default concurrency model, shared working directory
  as the declared exception.

## What deliberately lives elsewhere

- **Instance data**: path and tier registries, disclosure and claims registries, personas, voice
  profiles, the secret store. Private overlay.
- **Machine setup**: shell, package manager, service configuration. The dotfiles repository.
- **Repository-bound governance**: a repository's own locked rules stay in that repository and
  are never edited from outside its process.
- **The regulatory mirror's texts**: a rebuildable local cache, indexed here by manifest only.
