# sc-cv-build

Build, edit, review, or export a candidate's job-application package (ATS CV, executive CV, references, cover letter) from a structured source — keeping every document parser-correct, consistent, and defensible.

## When to use / trigger

Whenever the user wants to change, rebuild, regenerate, review, export, or ATS-check any document in an application package: edit a section, add/reword a role or skill, fix a date, adjust the summary, tailor the cover letter, produce a .docx/.pdf, or sanity-check ATS-readiness — even if they don't name the skill.

## Reads

- `.claude/cv-build.yaml` manifest (candidate identity, document set, source layout, build/export commands, versioning, editorial rules, verification gates).
- The declared document sources.

## Writes

- Edits the declared `source` files only; renders outputs to the git-ignored `output_dir` via the manifest's build commands. Never hand-edits generated outputs.

## Calls / called by

- Runs **sc-nda-check** (surface `cv`) and **sc-content-review** on changed content.

## Key rules / guardrails

- Every claim must survive an interview — never fabricate; a real gap is flagged honestly. No manifest setting overrides this.
- Never hand-edit generated outputs; edit only the declared sources.
- Never let the document set disagree; the cross-document consistency lint is a gate.
- NDA is non-negotiable; `alwaysForbidden` tokens are blockers everywhere, internal metrics use `public_range` forms.

## Invocation

`/sc-cv-build`

Source: ../../skills/sc-cv-build/SKILL.md
