---
name: sc-plain-language
description: >-
  Portable plain-language quality check for ANY text: a pitch, cover letter, book chapter,
  article draft, email, LinkedIn post, or document section. Use whenever the user asks for a
  "plain language check", "readability check", "is this readable", "check the readability",
  "run plain language on this", or when another content skill needs a readability gate as one
  of its steps. Computes Flesch-Kincaid grade, sentence-length distribution, paragraph density,
  active-voice ratio, and banned-word usage against the Salvador Cloud site's exact thresholds,
  lists violations with locations and suggested rewrites, and ends with a single VERDICT line.
  Advisory and portable: for content inside the salvador-cloud-site repo, the site's own CI
  gate (scripts/check-plain-language.ts) remains canonical.
requires:
  instance: [config/projects.json]
  # The banned-words list is canonical in that repository and referenced by path, never copied.
  # A host without it cannot run the banned-words metric, and the skill says so rather than
  # silently scoring without it.
  external_repos: [salvador-cloud-site]
---

# Plain-language check

Run a sc-plain-language quality check on the supplied text. Works on any text from any source;
nothing here depends on being inside a particular repo.

## Path resolution

Resolve `${...}` variables from `~/.claude/config/projects.json` before any file access.
There is no fallback: if the config file or the key is missing, do not guess a location. Say
which key was needed, skip the banned-words metric, and mark it "not checked" in the verdict
working.

The banned-word list is **read at runtime** from:

```
${projects.salvador_cloud_site}/scripts/config/banned-words.json
```

Structure: a JSON object with a `bannedWords` map of `"banned phrase": "suggested
replacement"`. Never copy the list into this skill or any other file; the JSON file is the
single source of truth. If the file cannot be found, say so, skip the banned-words metric,
and mark it "not checked" in the verdict working.

## Thresholds (mirrors the site's CI gate exactly)

| Metric | Warn (major) | Fail (blocker) |
| --- | --- | --- |
| Flesch-Kincaid grade | > 13 | > 16 |
| Average sentence length | outside 8-18 words | - |
| Single sentence length | > 30 words | > 40 words |
| Sentences per paragraph | > 4 | - |
| Active voice ratio | < 85% | - |
| Banned words (per page/piece) | ≥ 1 occurrence | ≥ 3 occurrences |

Notes:

- **Relief contexts**: legal text and glossary-style entries (compressed regulatory
  definitions) are exempt from the Flesch-Kincaid thresholds; they legitimately push higher.
  Apply relief when the text is plainly of that kind, and say you did.
- Texts under ~200 characters are too short for meaningful stats; check banned words only.
- Flesch-Kincaid grade formula: `0.39 * (words/sentences) + 11.8 * (syllables/words) - 15.59`.
- When counting sentences, exclude bullet/numbered list lines from the sentence-length
  distribution (a list intro plus five bullets is not one 60-word sentence).
- Banned-word matching is whole-word, case-insensitive.

## Procedure

1. **Get the text.** Use the text the user supplied, or read the file they point at. Strip
   frontmatter, code blocks, inline code, markup tags, and link syntax before scoring.
2. **Load the banned-word list** from the runtime path above.
3. **Compute each metric and show the working.** The model can do this directly; be explicit:
   - word count, sentence count, estimated syllable count, and the resulting FK grade;
   - average sentence length; list every sentence over 30 words with its word count;
   - paragraphs with more than 4 sentences;
   - passive constructions found and the resulting active-voice percentage (estimate is
     fine; state it is an estimate);
   - every banned-word hit with the phrase, count, and the JSON's suggested replacement.
4. **List violations** ordered by severity. For each: the rule, the location (quote the
   offending sentence or phrase), and a concrete rewrite.
5. **Classify**: threshold *fails* are **blockers**; threshold *warns* are **majors**;
   judgement-call nits (a borderline sentence, a soft passive) are **minors**.
6. **End with the exact verdict line**, nothing after it:

   ```
   VERDICT: PASS
   ```

   or

   ```
   VERDICT: ISSUES — <n> blocker, <n> major, <n> minor
   ```

## Scope note

For content that lives in the salvador-cloud-site repo, the site's CI gate
(`scripts/check-plain-language.ts`) is canonical and this skill is advisory. For everything
else (books, pitches, cover letters, emails, posts), this skill is the check.

---

*Last reviewed: 2026-06-11*
