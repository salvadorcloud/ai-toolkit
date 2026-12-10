---
name: sc-publish-gov-doc
description: Publish approved-type governance documents to Confluence over the Atlassian (Rovo) MCP, under the declaration the no-outward-send guard requires. Use when the user says "publish the governance docs", "publish to Confluence", "push the policy/standard", or after a governance document is materially amended and its published copy is stale. Renders with the repository's own converter, verifies Page Properties survive, resolves internal links to page ids, and reads every write back. Never publishes a non-governance type, never comments, and stops if the session does not carry the declaration.
requires:
  host: [.claude/publish-gov-doc.yaml]
  commands: [python3]
---

# sc-publish-gov-doc

Publishes a governance document to Confluence over the Atlassian MCP. **This skill is the named
exception in `no-outward-send.sh`**, and the name is load-bearing: the guard allows
`createConfluenceContent` and `updateConfluenceContent` only for a session declaring
`SCT_VIA=sc-publish-gov-doc`. Those are the connector's names from 2026-10-23. The guard treats
the former `createConfluencePage` and `updateConfluencePage` the same way, because the connector
may present either. **A host's `permissions.deny` must not name these tools**: a deny rule there
overrides the declaration and closes this route without saying so.

Project specifics — which documents are eligible, the space, the folder ids, the confidentiality
check — come from the repository's own publish rule and manifest. This skill orchestrates; it
holds no project's list.

## The manifest — `.claude/publish-gov-doc.yaml`

Required. Absent, the skill stops and says what is missing rather than guessing: every key below
names something only the consuming repository knows, and a guessed space or a guessed renderer
publishes the wrong document to the wrong audience.

```yaml
publish_rule: .claude/rules/<the repo's publish-scope rule>.md   # read in full before any write
renderer: python3 scripts/<the repo's converter>.py              # emits HTML+; never hand-authored
preflight:                                # commands that must pass before any write, in order
  - python3 scripts/<the repo's redline check>.py --check
  - python3 scripts/<the repo's index check>.py --check
  - <the repo's gate runner>
confluence_manifest: .claude/<the repo's confluence config>.yaml   # where space_key and draft_prefix already live
```

Naming any of those here instead would make this skill hold one project's list, which the
paragraph above says it does not. The host's names stay in the host's manifest.

**The space and the draft prefix are read from `confluence_manifest`, never duplicated here.** A
host that already configures its Confluence connection has one home for `space_key` and
`draft_prefix`, and a second copy in this file is the value that goes stale when the first one
moves. The skill reads `publish.space_key` and `publish.draft_prefix` from the file that key names.
Only a host with **no** Confluence manifest of its own puts them inline:

```yaml
space_key: <KEY>                          # only when confluence_manifest is absent
draft_prefix: ~                           # only when confluence_manifest is absent
```

If both are present, the skill stops and says so: two homes for one value is the defect a manifest
exists to prevent, not a fallback order to resolve. If neither is present, or the file
`confluence_manifest` names does not exist or lacks `publish.space_key`, the skill stops too: a
guessed space is the failure the manifest exists to prevent.

## 0. The declaration, and why you may not fake it

**The guard reads `SCT_VIA` from the session environment, and it cannot be set from inside the
session.** That is deliberate: it makes authorising a publish an operator act at launch, not
something a session grants itself.

```
echo "${SCT_VIA:-<unset>}"
```

- **Unset** → stop. Say that publishing needs the session started with
  `SCT_VIA=sc-publish-gov-doc`, and hand over the operator's own command instead. Do not attempt
  the MCP call to "see", do not prefix an MCP call, and do not edit the guard. An instruction to
  publish is not authority to remove the control that stops you. Where the host repository has a
  guard-maintenance rule, that rule wins; where it has none, this bullet is the rule.
- **Set** → proceed. You are still bound by everything below.

The declaration authorises **a document, and nothing else**. Footer and inline comments are denied
by the same guard and are not covered: no governance publish needs to speak in the margin of
somebody's page.

## 1. Everything the repository's rule requires, first

Read the rule the manifest's `publish_rule` names, in full, and perform its checks before any
write. The transport changing does not relax one of them:

1. **Scope** — only the approved types the rule names. A work instruction, plan, register or
   untyped document does not publish, whatever its status.
2. **Companions** — a cited document of an eligible type is published too, or its citation renders
   as an identifier with no anchor.
3. **Confidentiality** — the space is a wider audience than the repository. No script checks this
   and nothing else will. State what you read and what you found.
4. **The host's own preflight** — run every command in the manifest's `preflight:` list, in the
   order given, and stop on the first non-zero exit. Typically a redline-honesty check, an index
   check and the repository's gate runner. Their names belong to the host, not to this skill.

## 2. Render with the repository's converter, never by hand

```
<manifest renderer> --emit-htmlplus --only IDENT[,IDENT] --page-ids ids.json
```

Returns JSON per document: `title` (with the draft prefix applied), `folder`, `html`,
`details`/`expected_details`, and `unresolved`.

**Why not author the HTML.** The MCP's HTML+ format rejects Confluence storage XML outright, so
the body needs translating — and a translation written into a conversation is one nobody tests.
The storage-to-HTML+ translation lives beside the host's converter and is covered both ways by
that converter's own tests, including that an unmapped macro and any untranslated storage
construct **stop the run** rather than being dropped. If the host has no such test, say so before
publishing: an untested translation is the one failure mode this section exists to prevent.

- **`details` must equal `expected_details`.** Page Properties must reach the page as
  `<div data-type="bodied-extension" data-extension-key="details" ...>`. A bare table is invisible
  to a Page Properties Report, which is the evidence the governance standard actually requires.
- **Never "fix" a divergence by editing the HTML.** A document that diverges from its template is
  corrected in the repository.
- **Read the connector's format guide before the first write in a session.** The create and update
  tools ask for it: `executeRead` with `name: getContentFormatGuide` and
  `inputs: {"toolName": "createConfluencePage"}`. The converter's Page Properties markup was proven
  on the former tools on 2026-09-09 and has not yet been proven on the renamed ones. If the guide
  says that markup is not accepted, stop and say so rather than adapting the body by hand.

## 3. Resolve page ids before rendering

Storage links pages by title and needs no ids. HTML+ has no equivalent, so every internal link
becomes a page URL.

```
searchConfluence  cql: space = <KEY> AND type = page AND title ~ "<prefix>"
```

Build `ids.json` as `{"<exact page title>": "<id>"}` and pass it to `--emit-htmlplus`. Any title
not in the map comes back in `unresolved` and renders as a plain identifier — never a guessed URL.

**Circular references need two passes.** Where two documents cite each other, publish both, then
re-render with the now-complete id map and update each page once. Say that the second pass is a
link fix, not a content change.

## 4. File under the right folder

- The parent is a **folder**, not a page. The former descendants tool returned 404 on a folder
  and `acli` cannot open one either. To learn a type folder's id, read the parent off a page
  already filed in it.
- A document files under **its own type's** folder. A standard under Frameworks is a defect a
  folder-exists check will not catch.
- Create with `contentType: page` and the type folder as the parent:
  `parent: {"spaceId": "<numeric space id>", "parentContentId": "<folder id>"}`, or
  `parent: {"parentContentUrl": "<site>/wiki/spaces/<KEY>/folder/<folder id>"}`.

## 5. Read every write back

The write is not done until it is confirmed:

```
getConfluenceContent  content_id: <id>   detail: full   content_format: html
```

Confirm the title, and that the Page Properties macro wrappers are present and count correctly. Report
the page URL. If a read-back disagrees with what was sent, **say so and stop** — do not republish
over it, because a half-written page is easier to reason about than two overlapping attempts.

**An update reads first.** `updateConfluenceContent` requires the `snapshotToken` from a
`getConfluenceContent` read of that page. Take it immediately before the update, never from an
earlier read in the session.

## 6. What this skill may never do

- Publish while `SCT_VIA` is unset, or set it, or edit the guard, or reach for another transport
  when one refuses.
- Publish a type the repository's rule excludes, or a document whose confidentiality check has not
  been done for what changed.
- Post a comment, footer or inline. The declaration does not reach them and no publish needs one.
- Record an approval. That is the approver's act, posted from their own account.
- Author or patch the HTML body by hand, or accept a Page Properties count that disagrees with the
  template.
- Invent a page id, or link to a page that is not published.
- Create anything but `contentType: page`, or pass `ownerId` or `private`. The renamed tools also
  make whiteboards, databases and folders and can transfer ownership; the declaration covers a
  governance page and nothing else.
