# Documentation

How this repository works, for someone who has to change it.

The source is canonical. These pages describe behaviour; they never define it. When a page and
the source disagree, the page is wrong and gets fixed.

| Page | What it is for |
|------|----------------|
| [features-and-usage.md](features-and-usage.md) | What the toolkit does and how to use each part, with real commands |
| [architecture.md](architecture.md) | The parts, how they fit together, and the decisions that shaped them |
| [security.md](security.md) | What is protected, from what, and which gates enforce it |
| [conventions.md](conventions.md) | Naming and project conventions, and where each is enforced |
| [deprecation.md](deprecation.md) | How things are removed or changed without breaking consumers |
| [decisions/log.md](decisions/log.md) | Every decision that binds this repository, with reasoning; [its generated index](decisions/README.md) lists them |
| [archive/README.md](archive/README.md) | Closed register entries, kept for history and audit; regular work reads the live files |
| [plans/](plans/) | Working documents: queued work and inherited debt |
| [skills/README.md](skills/README.md) | One page per skill, mirroring `skills/` |
| [agents/README.md](agents/README.md) | One page per agent, mirroring `agents/` |

The goals this repository is held to, each tagged with how far it is actually enforced, are in
[../CHARTER.md](../CHARTER.md).
