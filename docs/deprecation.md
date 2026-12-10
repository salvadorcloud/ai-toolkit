# Deprecation policy

An autonomous version sweep opens pull requests across the fleet without a human composing them
(TK-008). That is only safe if every change can be described and every removal has a path
forward. This is the other half of that promise (Goal G47).

## What counts as a breaking change

- Removing a skill, agent, script or subcommand.
- Removing or renaming a manifest or profile field.
- Changing the meaning of an existing field or default.
- Changing a gate from advisory to blocking.

Everything else is additive and ships in a minor or patch release.

## The path

1. **Announce.** The release that deprecates something says so in `CHANGELOG.md` under
   **Deprecated**, names the replacement, and gives the removal version.
2. **Warn, do not break.** The deprecated thing keeps working for at least one minor release and
   emits a warning naming its replacement. A deprecation that breaks on the announcing release
   is a removal with a note attached.
3. **Migrate where it is safe.** A renamed field is migrated in place, preserving the value and
   leaving a dated comment. A value that cannot be mapped is never deleted: it is flagged.
4. **Remove.** Only in the version the announcement named, with an **Upgrade action** line in
   the changelog saying exactly what a consuming repository must do.

## Gate promotions

A gate moving from advisory to blocking follows the same path, plus one requirement: the
outstanding count must be **zero at promotion time**, and the count must have been visible in
every run since the announcement.

The staged long-dash gate (TK-025) is the worked example. A gate promoted while a backlog exists
does not get adopted, it gets bypassed.

## What is never deprecated silently

A security gate. Removing or weakening one is a decision with its own log entry stating what
risk is now unmitigated and who accepted it. "It was noisy" is a reason to fix the gate, not to
delete it.
