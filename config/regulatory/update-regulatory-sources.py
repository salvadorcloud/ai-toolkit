#!/usr/bin/env python3
"""
update-regulatory-sources.py — keep the local mirror of primary regulatory texts current.

The mirror lives in the directory this script sits in (canonically
~/.claude/config/regulatory/, versioned in mac_dot_files), indexed by its sibling
`manifest.yaml`. The sc-regulatory lens agent and the sc-regulatory-check skill consult
the mirror FIRST and only go online when a text is missing or stale (see the sibling
`reference.md` for the source-priority hierarchy). This script is what keeps it fresh.

The manifest is the canonical, versioned index (identifiers, URLs, sha256, as_of dates);
the PDFs themselves are a rebuildable local cache and are NOT committed. On a fresh
machine, run the default refresh to rebuild what can be fetched headlessly, then follow
the `needs_browser_refresh` / `manual` notes for the rest.

Modes
  (default)   refresh: download each artifact per its `method`, replace the file if the
              bytes changed, and update sha256/pages/as_of/last_checked + .source.txt.
  --stamp     no network: (re)compute sha256/pages and set last_checked=today for every
              local file, then rewrite the manifest and the .source.txt notes. Use after
              adding a file by hand.
  --verify    no network: every artifact file exists and its sha256 matches the manifest.
              Exit 1 on any mismatch/missing. Clock-independent — safe for CI.
  --check     --verify PLUS staleness: exit 1 if any document's newest last_checked is
              older than manifest `max_age_days`. Suitable for a repo's Stop hook or
              build preflight (non-blocking nudge).

Network notes
  uk-legislation : legislation.gov.uk /data.pdf            — refreshes headlessly.
  eu-cellar      : EU Publications Office cellar, by CELEX  — refreshes headlessly.
  eu-eurlex      : EUR-Lex sits behind a WAF that blocks scripts. The updater tries the
                   cellar as a fallback; if that fails the file is LEFT AS-IS and the slug
                   is reported under `needs_browser_refresh` with the exact steps. It never
                   fails the run for this — fetch those through a connected browser.
  manual         : hand-placed primary text (e.g. a US source behind a CDN/WAF that blocks
                   scripts). Never fetched headlessly: refresh keeps the file as-is, --stamp
                   (re)computes its sha256/pages. Refresh it by hand when stale. A document
                   whose canonical form is an HTML statute (no single PDF) carries no artifact
                   at all — `artifacts: []` — and records the official URLs in its `note`.

Only depends on the stdlib + PyYAML (pip install pyyaml).
"""
from __future__ import annotations

import argparse
import datetime as _dt
import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
from pathlib import Path

SRC_DIR = Path(__file__).resolve().parent
MANIFEST = SRC_DIR / "manifest.yaml"
REPORT = SRC_DIR / ".last-update.json"

UA = ("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/124.0 Safari/537.36")
CELLAR = "https://publications.europa.eu/resource/celex/{celex}"
TIMEOUT = 90


def today() -> str:
    return _dt.date.today().isoformat()


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def pdf_pages(path: Path) -> int | None:
    """Best-effort page count: max /Count in the raw bytes (works for our PDFs)."""
    try:
        data = path.read_bytes()
    except OSError:
        return None
    counts = [int(m.split()[-1]) for m in re.findall(rb"/Count\s+\d+", data)]
    return max(counts) if counts else None


def uk_cutoff(path: Path) -> str | None:
    """Parse the 'in force on or before <date>' banner from a legislation.gov.uk PDF."""
    if not shutil.which("pdftotext"):
        return None
    try:
        out = subprocess.run(
            ["pdftotext", "-f", "1", "-l", "1", str(path), "-"],
            capture_output=True, text=True, timeout=30,
        ).stdout
    except Exception:
        return None
    m = re.search(r"in force on or before\s+(\d{1,2})\s+([A-Za-z]+)\s+(\d{4})", out)
    if not m:
        return None
    months = {m_: i for i, m_ in enumerate(
        ["january", "february", "march", "april", "may", "june", "july",
         "august", "september", "october", "november", "december"], 1)}
    mon = months.get(m.group(2).lower())
    if not mon:
        return None
    return f"{int(m.group(3)):04d}-{mon:02d}-{int(m.group(1)):02d}"


def fetch(url: str, accept: str | None = None) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    if accept:
        req.add_header("Accept", accept)
        req.add_header("Accept-Language", "en")
    with urllib.request.urlopen(req, timeout=TIMEOUT) as resp:
        return resp.read()


def download(artifact: dict) -> bytes | None:
    """Return PDF bytes for an artifact, or None if it must be fetched via a browser."""
    method = artifact["method"]
    if method in ("manual", "browser"):
        # Hand-placed primary text (e.g. a US source behind a CDN/WAF, or a PDF fetched
        # through a connected browser). Never fetched headlessly: keep the local file,
        # refresh it by hand when stale.
        return None
    if method == "uk-legislation":
        return fetch(artifact["url"])
    if method == "eu-cellar":
        return fetch(CELLAR.format(celex=artifact["celex"]), accept="application/pdf")
    if method == "eu-eurlex":
        # WAF-blocked for scripts; try the cellar as a long shot, else signal browser-needed.
        try:
            data = fetch(CELLAR.format(celex=artifact["celex"]), accept="application/pdf")
            if data[:5] == b"%PDF-":
                return data
        except urllib.error.HTTPError:
            pass
        except Exception:
            pass
        return None
    raise ValueError(f"unknown method: {method}")


def source_note(doc: dict, art: dict) -> str:
    ident = (f"CELEX {art['celex']}" if "celex" in art else art.get("url", ""))
    lines = [
        f"Primary source: {doc['title']}",
        f"Official page:  {doc['official_page']}",
        f"Artifact:       {art['kind']} ({ident})",
        f"Version as of:  {art.get('as_of', '?')}",
        f"Local file:     {art['path']}",
        f"SHA-256:        {art.get('sha256', '?')}",
        f"Last checked:   {art.get('last_checked', '?')} via {art['method']}",
    ]
    if doc.get("note"):
        lines.append(f"Note:           {' '.join(doc['note'].split())}")
    return "\n".join(lines) + "\n"


def write_note(doc: dict, art: dict) -> None:
    (SRC_DIR / (art["path"] + ".source.txt")).write_text(source_note(doc, art))


def load_manifest() -> dict:
    import yaml
    return yaml.safe_load(MANIFEST.read_text())


def save_manifest(data: dict) -> None:
    import yaml
    MANIFEST.write_text(yaml.safe_dump(data, sort_keys=False, allow_unicode=True, width=100))


# ----------------------------------------------------------------------------- modes

def mode_stamp(man: dict) -> int:
    changed = 0
    for doc in man["documents"]:
        for art in doc["artifacts"]:
            f = SRC_DIR / art["path"]
            if not f.exists():
                print(f"  MISSING  {art['path']}")
                continue
            art["sha256"] = sha256(f)
            p = pdf_pages(f)
            if p:
                art["pages"] = p
            art["last_checked"] = today()
            write_note(doc, art)
            changed += 1
            print(f"  stamped  {art['path']}  ({art.get('pages','?')}p)")
    save_manifest(man)
    print(f"Stamped {changed} artifact(s).")
    return 0


def mode_verify(man: dict, *, with_age: bool) -> int:
    problems: list[str] = []
    stale: list[str] = []
    max_age = int(man.get("max_age_days", 30))
    for doc in man["documents"]:
        newest = None
        for art in doc["artifacts"]:
            f = SRC_DIR / art["path"]
            if not f.exists():
                problems.append(f"missing file: {art['path']}")
                continue
            want = art.get("sha256")
            if want and sha256(f) != want:
                problems.append(f"sha256 mismatch: {art['path']}")
            lc = art.get("last_checked")
            if lc and (newest is None or lc > newest):
                newest = lc
        if with_age and newest:
            try:
                age = (_dt.date.today() - _dt.date.fromisoformat(newest)).days
                if age > max_age:
                    stale.append(f"{doc['slug']} (checked {newest}, {age}d ago)")
            except ValueError:
                pass
    for p in problems:
        print(f"  FAIL  {p}")
    for s in stale:
        print(f"  STALE {s}")
    if problems:
        print(f"Integrity: {len(problems)} problem(s).")
        return 1
    if with_age and stale:
        print(f"{len(stale)} document(s) past max_age_days={max_age}; run the updater to refresh.")
        return 1
    print("Regulatory sources OK." + ("" if not with_age else " (fresh)"))
    return 0


def mode_refresh(man: dict) -> int:
    report = {"ran": today(), "updated": [], "unchanged": [], "errors": [],
              "needs_browser_refresh": []}
    for doc in man["documents"]:
        for art in doc["artifacts"]:
            f = SRC_DIR / art["path"]
            label = f"{doc['slug']}/{art['kind']}"
            if art.get("method") in ("manual", "browser"):
                # Hand-placed primary text — keep as-is, never fetch headlessly.
                report["unchanged"].append(label)
                status = "kept" if f.exists() else "MISSING (place by hand)"
                print(f"  manual   {label} ({status})")
                continue
            try:
                data = download(art)
            except Exception as e:  # network/HTTP error — keep existing file
                report["errors"].append({"artifact": label, "error": str(e)})
                print(f"  ERROR    {label}: {e}")
                continue
            if data is None:
                report["needs_browser_refresh"].append(doc["slug"])
                art["last_checked"] = today()
                print(f"  BROWSER  {label}: EUR-Lex WAF — refresh via a connected browser")
                continue
            if data[:5] != b"%PDF-":
                report["errors"].append({"artifact": label, "error": "not a PDF response"})
                print(f"  ERROR    {label}: response was not a PDF (kept existing file)")
                continue
            old = sha256(f) if f.exists() else None
            new = hashlib.sha256(data).hexdigest()
            if new != old:
                # The PDFs are a gitignored cache; on a fresh clone the regime dir
                # may not exist yet.
                f.parent.mkdir(parents=True, exist_ok=True)
                with tempfile.NamedTemporaryFile(dir=f.parent, delete=False) as tmp:
                    tmp.write(data)
                Path(tmp.name).replace(f)
                report["updated"].append(label)
                print(f"  UPDATED  {label}  ({len(data)} bytes)")
            else:
                report["unchanged"].append(label)
                print(f"  ok       {label} (unchanged)")
            art["sha256"] = new
            p = pdf_pages(f)
            if p:
                art["pages"] = p
            if art["method"] == "uk-legislation":
                cut = uk_cutoff(f)
                if cut:
                    art["as_of"] = cut
            art["last_checked"] = today()
            write_note(doc, art)
    report["needs_browser_refresh"] = sorted(set(report["needs_browser_refresh"]))
    save_manifest(man)
    REPORT.write_text(json.dumps(report, indent=2) + "\n")
    nb = report["needs_browser_refresh"]
    print(f"\nRefresh: {len(report['updated'])} updated, {len(report['unchanged'])} unchanged, "
          f"{len(report['errors'])} error(s).")
    if nb:
        print("Needs a browser (EUR-Lex WAF): " + ", ".join(nb))
        print("  In a connected Chrome, open an eur-lex.europa.eu page (clears the WAF), then "
              "fetch each PDF in-page with credentials and save it to its folder. The CELEX ids "
              "are in manifest.yaml.")
    return 0


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    g = ap.add_mutually_exclusive_group()
    g.add_argument("--stamp", action="store_true", help="recompute hashes/pages from local files (no network)")
    g.add_argument("--verify", action="store_true", help="integrity check only (no network, CI-safe)")
    g.add_argument("--check", action="store_true", help="integrity + staleness nudge (no network)")
    args = ap.parse_args(argv)

    if not MANIFEST.exists():
        print(f"manifest not found: {MANIFEST}", file=sys.stderr)
        return 2
    try:
        import yaml  # noqa: F401
    except ModuleNotFoundError:
        print("PyYAML not installed (pip install pyyaml)", file=sys.stderr)
        return 2

    man = load_manifest()
    if args.stamp:
        return mode_stamp(man)
    if args.verify:
        return mode_verify(man, with_age=False)
    if args.check:
        return mode_verify(man, with_age=True)
    return mode_refresh(man)


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
