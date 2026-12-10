<!-- ARCHIVE: closed entries, kept for history and audit. Nothing here binds. Regular work reads docs/plans/queued-generalisations.md. -->

# Archive: queued-generalisations.md

| Id | Item | Trigger | Source | Decision | Status |
|----|------|---------|--------|----------|--------|
| TQ-016 | Signed tags and releases: `git tag -v` must verify for every release tag, matching the signed-commit posture | Before the next tag; `v0.6.13` was tagged unsigned on the first release after this gate was requested (see inherited debt) | 2026-09-01 request | 2026-09-02 | Done 2026-10-23, by #172: `sct release` signs every tag and refuses one that does not verify; the unsigned `v0.6.13` stays as TD-001 |
