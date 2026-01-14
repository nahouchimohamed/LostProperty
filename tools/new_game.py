"""Start a new game from this template.

Creates a fresh Godot project folder with the reusable core (addons/jhorror_core), the example room,
the test runner, the asset checker and empty game folders. Nothing from this game (its assets, levels,
story or text) is copied.

Usage:  python tools/new_game.py <new project folder> "<Game Name>"
Example: python tools/new_game.py E:/projects/MyNextGame "My Next Game"
"""
from __future__ import annotations

import shutil
import sys
from pathlib import Path

SRC = Path(__file__).resolve().parent.parent

# Godot regenerates these; never copy them.
SKIP_SUFFIXES = {".import", ".translation"}

COPY_DIRS = ["addons/jhorror_core", "examples/minimal_room"]
COPY_FILES = [
    "default_bus_layout.tres",
    "tests/jh_test_case.gd",
    "tests/run_tests.gd",
    "tests/test_core_isolation.gd",
    "tests/test_example_room.gd",
    "tools/godot.cmd",
    "tools/check_assets.py",
    "tools/build_minimal_room.gd",
    "tools/new_game.py",
    "_inbox/README.md",
]

PROJECT = """; Engine configuration file.
; Pinned engine: Godot 4.8-stable (standard build).

config_version=5

[application]

config/name="{name}"
run/main_scene="res://examples/minimal_room/minimal_room.tscn"
config/features=PackedStringArray("4.8", "Forward Plus")

[autoload]

EventBus="*res://addons/jhorror_core/core/event_bus.gd"
Story="*res://addons/jhorror_core/story/story_state.gd"
Settings="*res://addons/jhorror_core/core/settings.gd"
SaveSystem="*res://addons/jhorror_core/save/save_system.gd"
DevLaunch="*res://addons/jhorror_core/debug/dev_launch.gd"

[display]

window/size/viewport_width=1920
window/size/viewport_height=1080
window/size/window_width_override=1600
window/size/window_height_override=900
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"

[rendering]

renderer/rendering_method="forward_plus"
anti_aliasing/quality/msaa_3d=1

[internationalization]

locale/translations=PackedStringArray("res://addons/jhorror_core/ui/core_strings.en.translation", "res://addons/jhorror_core/ui/core_strings.ja.translation", "res://examples/minimal_room/minimal_strings.en.translation", "res://examples/minimal_room/minimal_strings.ja.translation", "res://game/data/text/strings.en.translation", "res://game/data/text/strings.ja.translation")
locale/fallback="en"
locale/test="en"

[audio]

buses/default_bus_layout="res://default_bus_layout.tres"
"""

REGISTER = """# Asset Register

Every file under `game/assets/` must belong to a pack listed here. `tools/check_assets.py` fails if any file is missing.

Folder convention: `game/assets/<source>/<pack>/`, with the pack's licence file saved as `LICENSE.txt`
(or the original file name) in the same folder.

## Packs in use

<!-- One row per pack. The "Folder" column is what the checker matches against. -->

| Folder | Pack | Author | Page | Downloaded | Licence | Proof of licence | AI evidence | Files used | Changes | Credit text |
|---|---|---|---|---|---|---|---|---|---|---|
"""

GITIGNORE = """# Godot
.godot/
*.translation
/build/
/export/

# Hand downloads stay out of Git until unpacked and registered
/_inbox/*
!/_inbox/README.md

# Dev screenshots
/screenshots/tmp/

Thumbs.db
.DS_Store
*.tmp
.claude/settings.local.json
"""


def copy_tree(src: Path, dst: Path) -> int:
    n = 0
    for f in src.rglob("*"):
        if f.is_dir() or f.suffix in SKIP_SUFFIXES:
            continue
        out = dst / f.relative_to(src)
        out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(f, out)
        n += 1
    return n


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    dst = Path(sys.argv[1]).resolve()
    name = sys.argv[2].replace('"', "")
    if dst.exists() and any(dst.iterdir()):
        print(f"Stopped: {dst} already exists and is not empty. Pick a new folder.")
        return 1
    dst.mkdir(parents=True, exist_ok=True)
    count = 0
    for d in COPY_DIRS:
        count += copy_tree(SRC / d, dst / d)
    for f in COPY_FILES:
        out = dst / f
        out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(SRC / f, out)
        count += 1
    (dst / "project.godot").write_text(PROJECT.format(name=name), encoding="utf-8")
    for folder in ["game/assets", "game/levels", "game/data/text", "docs", "screenshots"]:
        (dst / folder).mkdir(parents=True, exist_ok=True)
    (dst / "game/data/text/strings.csv").write_text(
        f"keys,en,ja,_review\ngame_title,{name},{name},needs_native_review\n", encoding="utf-8")
    (dst / "docs/ASSETS.md").write_text(REGISTER, encoding="utf-8")
    (dst / ".gitignore").write_text(GITIGNORE, encoding="utf-8")
    (dst / "CREDITS.md").write_text(f"# {name}: Credits\n\n## Assets\n\n(none yet)\n", encoding="utf-8")
    print(f"Created {dst} ({count} files copied). Next: follow docs/NEW_GAME.md from step 3.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
