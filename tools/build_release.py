#!/usr/bin/env python3
"""Build the distributable ProfessionSkillUpChance zip and SHA-256 checksum.

Usage:
    python tools/build_release.py
    python tools/build_release.py --out dist

The archive contains a single top-level ProfessionSkillUpChance/ folder that
can be extracted directly into World of Warcraft/_retail_/Interface/AddOns/.
The files listed in the TOC, the breakpoint generator, and the user-facing
documents are included; tests stay in the repository.
"""

from __future__ import annotations

import argparse
import hashlib
import re
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ADDON_NAME = "ProfessionSkillUpChance"
EXTRA_FILES = (
    "tools/generate_breakpoints.py",
    "README.md",
    "README.en.md",
    "CHANGELOG.md",
    "LICENSE",
)


def read_toc_meta(toc_path: Path) -> dict[str, str]:
    meta: dict[str, str] = {}
    for line in toc_path.read_text(encoding="utf-8-sig").splitlines():
        m = re.match(r"^\s*##\s*([^:]+?)\s*:\s*(.*?)\s*$", line)
        if m:
            meta[m.group(1)] = m.group(2)
    return meta


def toc_files(toc_path: Path) -> list[str]:
    listed: list[str] = []
    for line in toc_path.read_text(encoding="utf-8-sig").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        listed.append(line.replace("\\", "/"))
    return listed


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=f"Build {ADDON_NAME} release zip")
    parser.add_argument("--out", default=str(ROOT / "dist"), help="output directory")
    args = parser.parse_args(argv)

    toc = ROOT / f"{ADDON_NAME}.toc"
    if not toc.is_file():
        print(f"ERROR: TOC not found: {toc}", file=sys.stderr)
        return 2
    meta = read_toc_meta(toc)
    version = meta.get("Version", "0.0.0")

    entries: list[tuple[Path, str]] = [(toc, f"{ADDON_NAME}/{ADDON_NAME}.toc")]
    for rel in toc_files(toc) + list(EXTRA_FILES):
        path = ROOT / rel
        if not path.is_file():
            print(f"ERROR: missing file: {rel}", file=sys.stderr)
            return 2
        entries.append((path, f"{ADDON_NAME}/{rel}"))

    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    zip_path = out_dir / f"{ADDON_NAME}-v{version}.zip"
    if zip_path.exists():
        zip_path.unlink()

    seen: set[str] = set()
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for path, arcname in entries:
            if arcname in seen:
                continue
            seen.add(arcname)
            zf.write(path, arcname)
        zf.writestr(zipfile.ZipInfo(f"{ADDON_NAME}/"), b"")

    digest = hashlib.sha256(zip_path.read_bytes()).hexdigest()
    sums = out_dir / "SHA256SUMS.txt"
    sums.write_text(f"{digest}  {zip_path.name}\n", encoding="utf-8")
    print(f"Built: {zip_path}")
    print(f"SHA-256: {digest}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
