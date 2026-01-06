"""Asset register check.

Fails (exit code 1) if any file under game/assets/ is not covered by a pack row in docs/ASSETS.md,
if a registered pack folder has no licence file, or if a registered folder does not exist.

A pack row's first column is its folder, relative to game/assets/, in backticks, e.g. `polyhaven/wood_floor_01`.
Godot's generated *.import / *.uid sidecar files are ignored.

Usage:  python tools/check_assets.py
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "game" / "assets"
REGISTER = ROOT / "docs" / "ASSETS.md"
IGNORED_SUFFIXES = {".import", ".uid"}
LICENCE_NAMES = re.compile(r"^(licen[cs]e|copying|readme|terms)", re.IGNORECASE)


def registered_folders(text: str) -> list[str]:
    """Pack folders from the 'Packs in use' table: rows whose first cell is `folder`."""
    section = text.split("## Packs in use", 1)[-1].split("\n## ", 1)[0]
    folders = []
    for line in section.splitlines():
        m = re.match(r"^\|\s*`([^`]+)`\s*\|", line)
        if m:
            folders.append(m.group(1).strip().strip("/"))
    return folders


def main() -> int:
    errors: list[str] = []
    folders = registered_folders(REGISTER.read_text(encoding="utf-8"))

    for folder in folders:
        path = ASSETS / folder
        if not path.is_dir():
            errors.append(f"Registered folder does not exist: game/assets/{folder}")
            continue
        if not any(LICENCE_NAMES.match(p.name) for p in path.iterdir() if p.is_file()):
            errors.append(f"No licence file in game/assets/{folder}")

    count = 0
    if ASSETS.exists():
        for f in ASSETS.rglob("*"):
            if not f.is_file() or f.suffix in IGNORED_SUFFIXES or f.name == ".gdignore":
                continue
            count += 1
            rel = f.relative_to(ASSETS).as_posix()
            if not any(rel == d or rel.startswith(d + "/") for d in folders):
                errors.append(f"Not in register: game/assets/{rel}")

    if errors:
        print("ASSET CHECK FAILED")
        for e in errors:
            print("  -", e)
        return 1
    print(f"Asset check passed: {count} files in {len(folders)} registered packs.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
