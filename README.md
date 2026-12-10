# salvadorcloud-ai-toolkit

The single source of truth for how work gets done across every repository: the principles, the
rules, and the automation that enforces them. One canonical home, referred to from everywhere,
never restated.

It holds the agent skills and reviewer agents, the git hooks and gates, the documentation
standard, the schemas a repository uses to describe itself, and the installer that puts all of
it into a repository at a pinned version.

It holds **no** credentials, client data, personal data or engagement information. That is a
gated property, checked on every change, not a convention.

## Install

Machine-wide, so every session on this machine picks up the skills and agents:

```bash
git clone git@github.com:salvadorcloud/ai-toolkit.git
ai-toolkit/install.sh
```

The installer is idempotent, backs up anything it replaces, and never touches Claude Code
runtime files.

## Quick start

Adopt the toolkit in a repository, at a pinned version:

```bash
sct init
```

That inspects the repository, writes `.claude/profile.yaml` and a lockfile, and tells you every
field it could not infer rather than guessing one.

Then, in that repository:

```bash
sct doctor      # dependency and environment check, says what degraded and to what
sct validate    # every declaration checked against its schema
sct vendor      # fetch a pinned version of the gates into .claude/
sct update      # move to the latest version, as a reviewable diff
```

Attach the git hooks (pull-request only, signed commits, secret and identity gates):

```bash
gitops/setup-gitops.sh <repo-path> [public|private]
```

## Repository layout

| Path | What it holds |
|------|---------------|
| `CHARTER.md` | The 63 goals this repository is held to, each with an honest status |
| `bin/` | `sct`, the command line entry point |
| `lib/` | Shared shell helpers: path resolution, precedence, dependency checks |
| `schemas/` | JSON Schemas for the repo profile, the lockfile and the instance contract |
| `skills/`, `agents/` | The agent toolkit |
| `gitops/` | Git hooks, the tier installer, and the hardcoding and placement linter |
| `hooks/` | Tool-level guards: outward-send, git identity |
| `scripts/` | Gates and helpers, including the secret entry point and the public-readiness scan |
| `config/` | The documentation standard, the evidence vocabulary, voice invariants, templates |
| `tests/` | A test per guard, proving it denies and allows correctly |
| `docs/` | How this repository works, and the decision log |

## Documentation

Start at [docs/README.md](docs/README.md): [features and usage](docs/features-and-usage.md),
[architecture](docs/architecture.md), [security](docs/security.md),
[conventions](docs/conventions.md), and the [decision log](docs/decisions/log.md).

The goals, and how far each is actually enforced, are in [CHARTER.md](CHARTER.md).

## Security and licence

Security policy and reporting route: [SECURITY.md](SECURITY.md).
Licensed under Apache-2.0: [LICENSE](LICENSE).
