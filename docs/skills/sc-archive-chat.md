# sc-archive-chat

Decides whether a chat can be archived, moves everything of value out of the transcript and into the project's own durable systems, then delivers and archives. The test it enforces is that a session is safe to archive when nothing of value exists only in the transcript. Merged 2026-08-28 with the former `sc-archive-check`, whose read-only behaviour survives as `--check`.

## When to use / trigger

"archive this chat", "sc-archive-chat", "can I archive this", "archive check", "is this session done", "what's left before I archive", "is it safe to close", "prepare this for archival", "close this out properly", or naming another session to check.

## Reads

- **Its own check half (§§1 to 7)**, run first and again after routing: the session ledger, the tree read, the mine/foreign/contested/vanished attribution, delivery state, gate freshness and leftovers.
- This session's transcript, for the four categories the check does not look for because they are not tree state: **findings**, **decisions and their reasoning**, **deferrals**, **unanswered questions**.
- `<root>/.claude/archive-chat.yaml` — where each category belongs in this project. Without it the skill has no authority to write anywhere.
- The declared destinations themselves, to close items that are already routed rather than duplicating them, and to re-verify every register entry the session bears on before amending it (`config/verification-doctrine.md` §7).

## Writes

- Each triaged item into its declared destination: a register, a tracker, a state hub, a commitments file, a document's own deviations section, or the artefact a decision explains.
- Nothing at all with no manifest, or under `--dry-run`, where it prints the routing plan with every destination marked `undeclared`.
- Into a register declared in the profile (`{register: <key>}`), the entry is written in the register's grammar: the next free id across the live file and its archive, and a status line. A decision that replaces another marks the old one Superseded.
- Never a new file to hold findings, and never a per-session record.

## Calls / called by

- **Its own check half** twice: once to establish the position, once after routing, because routing dirties the tree and voids the first verdict.
- The manifest's `skill:` destinations (e.g. a project's `risk-new`), its `post_route` verifiers (e.g. `plan-sync`, `index-sync`), its `claim_skill` and `compose_skill`.
- **sc-nda-check** for any outbound content, **sc-open-pr** / **sc-land-pr** for delivery.

## Key rules / guardrails

- **Never invents a destination.** An undeclared category makes an item unroutable, which is a blocker unless the project has explicitly accepted the loss.
- **The self-contained test:** a routed item must carry what was observed, where, why it matters, what would resolve it, and who owns it, without the transcript. Compression is the failure mode the skill exists to prevent.
- **Re-verifies before it amends.** An existing register entry is reproduced, its cited code checked for change, its hypotheses falsified, and the dated outcome recorded beside it, never over it, before anything is added next to it.
- **Re-checks after routing.** A skill that checks, writes, then archives on the first verdict archives over its own uncommitted work.
- Decisions route into the artefact they explain or the PR body, never a per-session log.
- Foreign and contested paths, and destinations held by another live session, are reported and never written.
- A finding is never downgraded because archiving is inconvenient. Archive last, over a clean tree, with no blockers, on an explicit instruction.

## Invocation

`/sc-archive-chat --dry-run` · `/sc-archive-chat` · `/sc-archive-chat --archive`

Source: ../../skills/sc-archive-chat/SKILL.md
