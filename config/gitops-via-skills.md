# Repository-changing git operations go through their skill

A rule, and the guard that enforces it.

## The rule

Opening, landing or altering a pull request is done by the skill that owns that operation, never
by a raw command:

| Operation | Skill |
|---|---|
| Open a pull request | `sc-open-pr` |
| Merge a pull request | `sc-land-pr` |
| Review a pull request before merging | `sc-pr-review` |
| Clear a dependency-update backlog | `sc-resolve-dependency-prs` |
| Split a large change into reviewable PRs | `sc-split-to-prs` |

Everything else stays as it is. Reads are untouched. Local git (commit, branch, worktree, push)
is untouched, because those are the skills' own building blocks.

## Why a raw command is not equivalent

A skill carries what the command cannot:

- the repository's declared **pre-steps**, so a change and its documentation ship together;
- the repository's own **pre-PR gate**, so a PR is not opened on a state that has not passed;
- the declared **commit trailer**;
- the **tier checks** before a merge: required checks green, signed, CODEOWNERS satisfied.

None of that is optional, and none of it happens when somebody types `gh pr create`.

## Why this is a guard and not a paragraph

It already failed as a paragraph. Nineteen pull requests were opened in this repository with a
raw `gh pr create`, bypassing `sc-open-pr` every time, in the repository whose stated purpose is
that principles ship with their enforcement. No gate noticed. A person did (TK-051).

## How a skill declares itself

The guard reads the command text, so the declaration rides on the invocation:

```bash
SCT_VIA=sc-open-pr gh pr create --title ... --body ...
```

An environment variable set in an earlier tool call cannot reach a PreToolUse hook, and a marker
file would be state to clean up. Putting it on the invocation keeps it visible in the transcript.

## The bypass, and why it is left open

Anyone who types the prefix gets through. That is deliberate. This guard exists to stop the
**accidental** bypass, which is the one that actually happened. A deliberate override is a
considered act that appears in the record, exactly like `GITOPS_ALLOW_MAIN=1`.

A guard that could not be overridden at all would be worked around instead, and a worked-around
guard protects nothing while appearing to protect everything.

## Installing it

The guard is `hooks/gitops-via-skills.sh`. Wire it into the config home's `settings.json`
`PreToolUse` block alongside the outward-send guard. That file is a Claude Code runtime file, so
the installer deliberately does not manage it; it is merged by hand, once.
