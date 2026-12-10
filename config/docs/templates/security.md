<!-- Template: the security page. Must answer: what is protected and from what, how
     are secrets and sensitive data handled, which gates and scans run, how to report.
     Tier rules (standard.md §8): on a PUBLIC repo this page must not be a disclosure
     vector: no internal hostnames, account identifiers, client or engagement
     information, or unpatched-weakness detail; reporting points at SECURITY.md. On a
     PRIVATE repo, document the security model fully. Never paste a real secret. -->
# Security

TODO(docs-sync) One paragraph: the security posture of this project in plain language.

## Security model

TODO(docs-sync) What is protected, from what, and where the trust boundaries are.

## Secrets and sensitive data

TODO(docs-sync) How secrets, credentials, and sensitive data are handled, stored, and
scanned. Never include a real secret, token, or credential, even as an example.

## Gates and scans

TODO(docs-sync) The checks that run (hooks, CI, scanners), what each catches, and where
it lives.

## Reporting

TODO(docs-sync) How to report a security issue with this project.
