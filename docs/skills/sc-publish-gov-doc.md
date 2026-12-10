# sc-publish-gov-doc

Publish an approved-type governance document to Confluence over the Atlassian MCP, under the
declaration the outward-send guard requires.

## When to use / trigger

"publish the governance docs", "publish to Confluence", "push the policy/standard", or when a
governance document has been materially amended and its published copy is stale.

## Reads

- `.claude/publish-gov-doc.yaml` — the host contract: the publish-scope rule to obey, the
  renderer, the preflight commands, and `confluence_manifest`, the host's own Confluence config
  from which the target space and draft prefix are read. Inline `space_key` / `draft_prefix` are
  accepted only for a host with no such manifest; both at once is a stop, not a fallback order.
- The publish-scope rule the manifest names, in full, before any write.
- Confluence, via `searchConfluence` (page ids for internal links) and `getConfluenceContent`
  (read-back, and the `snapshotToken` every update needs). The connector's format guide, through
  `executeRead` `getContentFormatGuide`, before the first write in a session.

## Writes

- Confluence pages, via `createConfluenceContent` and `updateConfluenceContent` (the connector's
  names from 2026-10-23; formerly `createConfluencePage` and `updateConfluencePage`), with
  `contentType: page` and the type folder as the parent. Nothing else: no comment, no approval
  record, no Jira, no ownership transfer.

## Calls / called by

- Invoked by a person. It calls no sibling skill and spawns no agent.
- Named by `hooks/no-outward-send.sh`, which is the reason the skill's name is load-bearing.

## Key rules / guardrails

- **The declaration cannot be self-granted.** The guard reads `SCT_VIA` from the session
  environment, which a session cannot set for itself. Unset means stop and hand the operator their
  own command — never prefix an MCP call, reach for another transport, or edit the guard.
- The declaration authorises **a document and nothing else**. Footer and inline comments stay
  denied, and no publish needs one.
- Render with the host's converter, never by hand: the MCP's HTML+ format rejects Confluence
  storage XML, and a translation written into a conversation is one nobody tests.
- `details` must equal `expected_details` — Page Properties must arrive as a bodied extension, not
  a bare table, or the Page Properties Report the governance standard relies on sees nothing.
- Every write is read back before it counts. A read-back that disagrees stops the run rather than
  republishing over it.
- Never publish a type the host's rule excludes, invent a page id, or link to an unpublished page.

## Invocation

`/sc-publish-gov-doc`

Source: ../../skills/sc-publish-gov-doc/SKILL.md
