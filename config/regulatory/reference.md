# Regulatory reference

A map of the UK and EU regimes the **sc-regulatory** lens agent checks content against —
any content, in any project: book chapters, web articles, case studies, pitches, policies.
This is an orientation aid, **not** legal advice and **not** authoritative legal text. The
reviewer must always verify the current state of any regime against primary sources
(official legislation portals, regulators, supervisory authorities) at review time,
because status, guidance, and enforcement evolve.

> **Hard rule:** never state a regulatory fact (article numbers, dates, thresholds,
> penalties, in-force status) from memory. Verify against the primary source and cite it
> with an "as of" date.

## Look local first — the mirror in this directory

Before any web search, check the **local mirror of primary texts** in this directory
(`~/.claude/config/regulatory/`), indexed by its [`manifest.yaml`](manifest.yaml). It holds
the official UK/EU legislation PDFs (EU GDPR, EU AI Act, DORA + its RTS/ITS, NIS2, Cyber
Resilience Act; UK GDPR, DPA 2018, PECR, UK NIS; selected US sources), each with its source
URL, version, and `as_of` date. A repo may declare its own mirror instead via its
`.claude/regulatory-check.yaml` (`mirror:` key); the same rules apply to it.

- **Find the regime** in the manifest, open its `preferred` artifact (the consolidated
  text where one exists), and cite it with the manifest `as_of` date and tier
  `official-primary`.
- **Only go online** when the regime is **not in the mirror**, the manifest marks the local
  copy **stale** (`last_checked` older than `max_age_days`), or you need a clause the
  mirrored version predates.
- **Grow the mirror:** if you fetch a primary text online, save the PDF into
  `<mirror>/<slug>/`, add a manifest entry, and run
  `python3 update-regulatory-sources.py --stamp` from the mirror directory. Don't strand a
  reusable primary source in a single project's folder.
- **Freshness is automated:** [`update-regulatory-sources.py`](update-regulatory-sources.py)
  refreshes the mirror; `--verify` guards integrity; `--check` adds a staleness nudge a
  repo can wire into its own hooks or build preflights. You consume the mirror, you don't
  maintain it by hand.

The mirror is the fast path to tier-1 below — not a substitute for the hierarchy. A regime
absent from the mirror still resolves to its official online source, never to generic web.

## Source priority (official documentation over generic web)

Rank every source by authority and always prefer the highest available. A regulatory or
load-bearing claim must rest on tier 1 or 2 — never on generic web content. **Tier 1 is
satisfied first from the local mirror above, then from the official portal online.**

1. **official-primary** — the legislation text itself and official documents from the
   regulator/standards body: EUR-Lex, legislation.gov.uk; ICO, EDPB, ESAs (EBA/ESMA/EIOPA),
   ENISA, NCSC, FCA/PRA; ISO/IEC and NIST official publications.
2. **official-guidance** — guidance, Q&As, and explanatory material published by those same
   authorities.
3. **standard** — the official text of a referenced standard (cite the exact version).
4. **reputable-secondary** — law-firm or established-publisher analysis: use only to *find*
   the primary source, never as the sole basis for a regulatory claim.
5. **other** — generic web, blogs, forums: context only; never the basis of a regulatory or
   load-bearing factual claim.

Record the tier of each source in the repo's reference register when its
`.claude/regulatory-check.yaml` names one.

## When uncertain — ask for the document (do not guess)

If you cannot locate or access the official source, sources conflict, or you're unsure
which version/jurisdiction applies, **stop and ask the user to provide the specific
regulatory document** (or confirm the version/date/jurisdiction). Mark the claim
`[NEEDS OFFICIAL SOURCE — requested from user]` and log it in the repo's reference
register (if it declares one). Store any document the user provides in the repo's
declared reference dir and cite it preferentially. Never fall back to generic web
information for a regulatory claim.

## EU regimes

| Regime | What it governs | Primary source to verify against |
|--------|-----------------|----------------------------------|
| **EU GDPR** (Reg. 2016/679) | Personal data protection across the EU | EUR-Lex; EDPB guidance; relevant DPA |
| **EU AI Act** (Reg. 2024/1689) | Risk-based regulation of AI systems & GPAI | EUR-Lex; European Commission AI Office; staggered application dates |
| **DORA** (Reg. 2022/2554) | Digital operational resilience for financial entities & ICT third parties | EUR-Lex; ESAs (EBA/ESMA/EIOPA) RTS/ITS |
| **MiCA** (Reg. 2023/1114) | Crypto-asset issuers and crypto-asset service providers: authorisation, governance, safekeeping, custody, outsourcing | EUR-Lex; ESMA and EBA RTS/ITS and guidelines; the national competent authority |
| **NIS2** (Dir. 2022/2555) | Cybersecurity of essential/important entities | EUR-Lex; national transpositions vary |
| **Cyber Resilience Act** (Reg. 2024/2847) | Security of products with digital elements | EUR-Lex; ENISA guidance |
| **ePrivacy Directive** (2002/58/EC) | Confidentiality of communications, cookies | EUR-Lex; national rules |
| **eIDAS / eIDAS 2.0** | Electronic identity & trust services | EUR-Lex |

## UK regimes

| Regime | What it governs | Primary source to verify against |
|--------|-----------------|----------------------------------|
| **UK GDPR + Data Protection Act 2018** | Personal data protection in the UK | legislation.gov.uk; ICO guidance |
| **Data (Use and Access) Act / DPDI successor reforms** | UK data-protection reform landscape | legislation.gov.uk; ICO — confirm current status |
| **NIS Regulations 2018** (UK) | Network & information systems security | legislation.gov.uk; NCSC; competent authorities |
| **PECR** | Privacy in electronic communications (cookies, marketing) | legislation.gov.uk; ICO |
| **Computer Misuse Act 1990** | Unauthorized access/offences | legislation.gov.uk |
| **UK AI regulation (sectoral/pro-innovation approach)** | AI governance via existing regulators | gov.uk; relevant regulators — confirm current posture |
| **FCA/PRA operational resilience rules** | Operational resilience for financial firms | FCA/PRA handbooks |

## Other jurisdictions

The mirror also carries selected US sources (e.g. NYDFS Part 500, SEC cyber-disclosure
rules, Colorado AI Act, CCPA/CPRA). The same rules apply: verify against the official
text, cite with an "as of" date, and flag jurisdiction explicitly. For any jurisdiction
not mapped above, state that the regime is outside the maintained scope and verify
against its official portal before passing any claim.

## Cross-cutting standards frequently referenced (not law, but load-bearing)

ISO/IEC 27001 & 27002, ISO/IEC 42001 (AI management), ISO/IEC 23894 (AI risk),
NIST CSF 2.0, NIST AI RMF, SOC 2, PCI DSS, CIS Controls, MITRE ATT&CK, OWASP
(incl. LLM Top 10). Cite the specific version.

## Reviewer obligations for any regulatory passage

1. **Verify currency** against the primary source; record the "as of" date.
2. **Check accuracy** of every article/clause number, threshold, date, and penalty cited.
3. **Distinguish description from advice.** Describing a law is fine; telling the reader
   what they must do for their specific situation drifts into legal advice — add the
   disclaimer and soften to "generally / typically / consult counsel".
4. **Flag jurisdiction errors** (e.g. applying EU GDPR mechanics to a UK-only scenario,
   or conflating NIS2 with the UK NIS Regulations).
5. **Flag staleness risk** for fast-moving items (AI Act application timeline, UK data
   reform) so the orchestrator can schedule a refresh.

**Standard disclaimer to insert where content approaches legal advice:**

> *This material is for information only and does not constitute legal advice. Regulation
> changes; verify the current position and consult qualified counsel for your situation.*
