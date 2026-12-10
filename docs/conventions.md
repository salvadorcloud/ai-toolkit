# Conventions

The rules a contributor must follow, and where each is enforced. Where a convention has no
enforcement, it says so: an unenforced convention is a preference, and saying otherwise is how
documentation starts lying.

## Naming

| Thing | Convention | Enforced by |
|-------|------------|-------------|
| Documentation files | kebab-case, except `README.md`, `SECURITY.md`, `LICENSE`, `CODEOWNERS`, `CHARTER.md`, `CHANGELOG.md` | `config/docs/check-docs.py` |
| Fleet skills and agents | `sc-` prefix | `scripts/check-namespacing.sh` |
| Project-local skills and agents | a project prefix, never `sc-` | `scripts/check-namespacing.sh` |
| Branches | `<type>/<short-description>` | convention |
| Commits | Conventional Commits | `gitops/hooks/commit-msg` |
| Decisions | `TK-NNN`, append-only as a pair with its archive; an id freezes when it lands on the default branch | `scripts/check-registers.sh` (C3, C5), advisory until its flip; until then `scripts/check-decision-ids.sh`, deprecated |
| Registers | Declared once under `registers` in `.claude/profile.yaml`; a live file holds live statuses only, and a closed entry moves once, verbatim, to its archive (TK-130) | `scripts/check-registers.sh` |
| Schemas | `<thing>.schema.json` | convention |

## Project conventions

**Single source of truth.** Every repeated or meaningful value lives in exactly one place. A
rename, bump or relocation touches one file. Enforced in part by
`gitops/lib/check-hardcoding.sh`; the rest is review judgement.

**No hardcoded paths.** No absolute paths, no home-relative project paths at any depth, no
repository names in logic. A location resolves from the path registry or a declared environment
variable, and there is no fallback: one that does not resolve is a stop that names what was
needed, never a guessed location (TK-121). Enforced by `gitops/lib/check-hardcoding.sh`, which
blocks in CI here and runs on every push through `gitops/lib/push-hardcoding.sh`, where the
repository's mode (`gitops.hardcoding`: `warn`, `block` or `block-all`) decides what refuses the
push (TK-120). Justified exceptions go in `.claude/hardcoding-allow`, one
`pattern  # justification` per line. An exception nobody had to explain is an exception nobody
can review later.

**The gate runs on a pinned Python.** The gate's Python dependencies are pinned exactly in
`requirements.txt`, and `bash scripts/setup-venv.sh` builds `.venv` from it. When `.venv`
exists, `tests/run.sh` puts it first on PATH, so the gate checks the code rather than whatever
python3 the machine has. That covers pre-push too, since `gitops.repocheck` is the same script.
Without `.venv` the suite runs on the caller's python3, as CI does. It prints one note when
pyyaml is missing, so a gap in the environment does not read as a defect in the code. Building
the venv reaches the network, so it is a setup step and never part of a gate (Goal G45).

**Enumerate with `git ls-files`, never a filesystem walk.** Git already applies `.gitignore`, so
every excluded path is excluded without the tool needing to know it exists. Enforced by
`scripts/check-enumeration.sh`.

**Generate and verify with the same code path.** Every generator takes `--check`, which fails if
a rebuild would change anything. Two implementations of "what it should be" always drift, and
the drift is invisible. Convention, checked in review.

**Guards are silent when clean.** A notice that always fires is ignored. Convention, and the
guard tests assert it.

**Guards fail closed to "ask", never to "allow".** A guard that cannot determine safety
escalates to the human with a remediation line. Convention, asserted by the guard tests.

**Extraction is demand-driven.** A tool becomes a fleet tool the first time a *second* project
needs it, never speculatively. On promotion, the project copy is deleted in the same change,
leaving a one-line pointer. No dual-source drift, not even briefly. Convention (TK-016).

**A decision id freezes when it lands, not when it is written.** Ids are allocated from the next
free number on the default branch, counted across the live log and its archive so an archived id
is never reused, so two branches in flight allocate the same one and neither can
see the other. Until a branch merges, its ids are a draft allocation and are reconciled against the
default branch before landing: the ids already on the default branch win, and the arriving branch
renumbers. After landing, an id is permanent and is never reused, renumbered or retired, because
that is the moment anything outside the branch can cite it. Renumbering a landed id would break
every "see TK-NNN" that already points at it; renumbering an unlanded one breaks nothing, and the
alternative is importing a duplicate. `scripts/check-registers.sh` (C3) fails the merge that
creates a duplicate across the pair, and until its flip `scripts/check-decision-ids.sh` does so for
the live log; that merge is the last moment the repair is free; choosing the replacement numbers is still
a person's step (TK-091).

**Instance data is inventoried explicitly.** `instance-manifest.yaml` lists it by path, never by
pattern. Enforced by `scripts/check-public-ready.sh`.

**Documentation changes ride with the behaviour change.** Same pull request. Enforced in part by
`config/docs/check-docs.py` parity checks; the rest is review judgement.

**No em dashes or en dashes.** Re-punctuate. Enforced by `scripts/check-style.sh`, **staged**:
blocking on the paths listed in `config/style-blocking-paths.txt`, advisory on the inherited
corpus until it is migrated (TK-025). British spelling throughout: the same script samples a
few common American spellings and says plainly that the sample is not a complete check.

**Evidence markers on load-bearing claims.** `[INTERNAL]`, `[PUBLIC]`, `[ASSUMPTION]`,
`[UNVERIFIED]`, `[NEEDS-SOURCE]`, with `as of <date>` on anything time-sensitive. See
`config/evidence-vocabulary.md`. Convention, checked by the reviewer lenses.

**A claim earns the right to be reported.** The burden of proof is set by the claim's shape, not
by the writer's confidence: an existential negative needs its sweep stated, a reachability claim
must be traced end to end with every gate enumerated, and correlated observations count once. Every
claim declares `observed`, `inferred` or `unverified`; blockers and multi-step chains are refuted by
an independent agent before they ship; and a withdrawn claim stays visible as a retraction rather
than being edited away. Normative in `config/verification-doctrine.md`, whose worked example is a
real false blocker this fleet shipped. Behavioural, so it is followed rather than gated, with the
restatement check in `scripts/check-instructions.sh`.

**Execution is re-assessed, not just completed.** Checkpoints re-verify premises, a loop can
exit sideways, a pivot re-runs the blast radius, and decisions survive the session. Normative in
`config/execution-doctrine.md`; behavioural, so it is followed rather than gated.

**Every surface has an owning gate.** A file type nothing validates is an unexamined surface,
not a passing one. Enforced by `scripts/check-coverage.sh`.

**Rules are stated once.** A tool file that restates a fleet rule should point at its owner
instead: these files are read on every run by every agent. Reported by
`scripts/check-instructions.sh`, advisory by design.

**Environment variables are declared before use.** In `.claude/env.yaml`, read through
`scripts/sc-env`. Enforced by `sc-env check`.

**Repository-changing git operations go through their skill.** Opening, landing or altering a
pull request is `sc-open-pr`, `sc-land-pr` or `sc-pr-review`, never a raw `gh` command: the skill
carries the pre-steps, the pre-PR gate, the commit trailer and the tier checks a command cannot.
Enforced by `hooks/gitops-via-skills.sh`; the full rule is in `config/gitops-via-skills.md`. A
skill declares itself on the invocation: `SCT_VIA=sc-open-pr gh pr create ...`.

**A declaration is the only way past a guard, and it is always the same shape.** `SCT_VIA` names
the skill acting, and the outward-send guard reads it for a second case: publishing a governance
document to Confluence, which is otherwise denied. Same vocabulary, and the same rule that the
value must match a skill name exactly rather than merely contain one. The publishing case reads
it from the hook's environment rather than the command line, because the route it guards is an
MCP tool call and there is no command line to carry a prefix; `hooks/no-outward-send.sh` records
why, and what that does and does not buy.

The same guard reads it for a third case, `SCT_VIA=sc-register-operator`: a session operating a
security function's registers may create a private Slack channel and post to a channel, and,
with `SCT_JIRA_PROJECTS=<KEY[,KEY]>` also set at launch, create, edit, transition and append a
comment to issues in exactly those Jira projects. The value is a role and not a skill in this
repository: the consuming repository's own manifests say which of its skills act under it. A
message to a person, a public channel, an edit of an existing comment, a delete, an unlisted
project and every shell route stay denied to a declared session, and neither declaration opens
what the other opens.

## Pull requests

Every repository is pull-request only, including this one, including sessions. Signed commits
everywhere. Emergency bypass `GITOPS_ALLOW_MAIN=1`, which logs loudly. The hardcoding step has
its own, `GITOPS_ALLOW_HARDCODE=1`, and a declared token scanner that is missing has
`GITOPS_ALLOW_NO_SCANNER=1`; both are as loud.
