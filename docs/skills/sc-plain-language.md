# sc-plain-language

Portable plain-language quality check for any text — pitch, cover letter, book chapter, article, email, LinkedIn post, or document section.

## When to use / trigger

"plain language check", "readability check", "is this readable", "check the readability", "run plain language on this", or when another content skill needs a readability gate as a step.

## Reads

- The supplied text or pointed-at file (frontmatter/code/markup stripped before scoring).
- The banned-word list at runtime from `${projects.salvador_cloud_site}/scripts/config/banned-words.json` (the single source of truth — never copied). There is no fallback location: if the registry or the key does not resolve, the skill says which key was needed and reports the banned-words metric as not checked.

## Writes

- Nothing. Returns metric workings, severity-ordered violations with rewrites, and a single VERDICT line.

## Calls / called by

- Spawns no agents. Called as the `plain-language` lens/step by **sc-content-review** (advisory unless the manifest marks it gating).

## Key rules / guardrails

- Mirrors the site's CI thresholds exactly (FK grade, sentence length, paragraph density, active-voice ratio, banned words).
- Threshold fails are blockers, warns are majors, judgement nits are minors.
- Relief contexts (legal/glossary text) are exempt from FK thresholds; say when applied.
- Advisory: for content inside salvador-cloud-site, the site's own CI gate (`scripts/check-plain-language.ts`) remains canonical.

## Invocation

`/sc-plain-language`

Source: ../../skills/sc-plain-language/SKILL.md
