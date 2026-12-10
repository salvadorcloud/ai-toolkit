# Manifest schemas

One schema per per-repository manifest, so onboarding, validation, failure and drift detection
are a single implementation rather than one per skill (Goal G35).

## The deliberate looseness

These schemas **require** the keys a skill cannot run without, **type-check** the keys it
understands, and **permit** keys they do not know (`additionalProperties` is not set to false).

That is a considered trade, not laziness. These manifests are rich, several predate this
repository, and a schema that rejects an unrecognised key would fail on manifests that work
today. A validator that blocks correct configurations gets switched off, and then nothing is
validated at all. The strictness that matters is the required set: a missing field with no safe
default halts the skill (TK-011), and that is what these encode.

Tightening to a closed set is possible per manifest, once every repository in the fleet is known
to satisfy it. `sct audit` reports which manifests have no schema yet.

## Coverage

`sct validate` checks every `.claude/<name>.yaml` against `schemas/manifests/<name>.schema.json`
when one exists, and lists the manifests that have none.
