#!/usr/bin/env bash
# Registers hold only open work: the live and archive gate (docs/plans/live-registers-and-archives.md).
#
# A thin wrapper so the suite, CI and a person run the same thing. Everything the gate decides,
# and why, is owned by scripts/registers.py's header; this file only says how it is invoked here.
#
# ADVISORY HERE UNTIL THE FLIP. Without --strict every finding is reported and counted as the
# outstanding count, and the exit is 0: this repository's registers predate the grammar, and a
# gate that fails on day one against inherited content gets bypassed rather than adopted (TK-025).
# The flip to --strict lands when the count reaches zero. A declaration the gate cannot read, a
# live path that is not tracked, or a register that parses to nothing exits 2 in every mode,
# because a check that read nothing is not a pass.
#
# Usage: check-registers.sh [--strict] [--range <base>...HEAD] [--skip-preservation] [--quiet]
# Exit:  0 clean or advisory, 1 blocking finding (--strict), 2 cannot judge.
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
case "${1:-}" in -h|--help) sed -n '2,16p' "$0"; exit 0 ;; esac
exec python3 "$here/registers.py" check "$@"
