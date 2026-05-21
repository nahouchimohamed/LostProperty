"""Leaves asset packs that nothing in the game uses out of the release build.

Scans every scene, resource and script the game ships (game/, addons/, project.godot; the asset gallery
and examples are left out) for res://game/assets/<source>/<pack>/ paths, then writes the packs no file
names into export_presets.cfg's exclude_filter. Run before exporting:  python -I tools/export_filter.py
"""
import os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE_EXCLUDE = ["build/*", "tests/*", "tools/*", "docs/*", "screenshots/*", "_inbox/*", "README.md", "CLAUDE.md",
                "PROMPT.md", "examples/*", "game/levels/gallery/*", "*.blend", "*.blend1"]
PAT = re.compile(r"res://game/assets/([^/\"']+)/([^/\"']+)/")


def main() -> None:
    used = set()
    scan = [os.path.join(ROOT, "project.godot")]
    for top in ("game", "addons"):
        for dp, dn, fn in os.walk(os.path.join(ROOT, top)):
            rel = os.path.relpath(dp, ROOT).replace("\\", "/")
            if rel.startswith("game/levels/gallery") or rel.startswith("game/assets"):
                continue
            for f in fn:
                if f.endswith((".tscn", ".tres", ".gd", ".cfg", ".csv")):
                    scan.append(os.path.join(dp, f))
    # assets can name other assets (a material .tres inside a pack): follow them too
    for dp, dn, fn in os.walk(os.path.join(ROOT, "game", "assets")):
        for f in fn:
            if f.endswith((".tres", ".tscn")):
                scan.append(os.path.join(dp, f))
    found_in_assets = {}
    for f in scan:
        try:
            text = open(f, encoding="utf-8", errors="ignore").read()
        except OSError:
            continue
        rel = os.path.relpath(f, ROOT).replace("\\", "/")
        for m in PAT.finditer(text):
            pack = f"{m.group(1)}/{m.group(2)}"
            if rel.startswith("game/assets/"):
                found_in_assets.setdefault(rel.split("/")[2] + "/" + rel.split("/")[3], set()).add(pack)
            else:
                used.add(pack)
    # packs used by used packs
    changed = True
    while changed:
        changed = False
        for owner, packs in found_in_assets.items():
            if owner in used and not packs <= used:
                used |= packs
                changed = True
    unused = []
    adir = os.path.join(ROOT, "game", "assets")
    for src in sorted(os.listdir(adir)):
        if not os.path.isdir(os.path.join(adir, src)):
            continue
        for pack in sorted(os.listdir(os.path.join(adir, src))):
            if os.path.isdir(os.path.join(adir, src, pack)) and f"{src}/{pack}" not in used:
                unused.append(f"game/assets/{src}/{pack}/*")
    p = os.path.join(ROOT, "export_presets.cfg")
    cfg = open(p, encoding="utf-8").read()
    line = 'exclude_filter="' + ", ".join(BASE_EXCLUDE + unused) + '"'
    cfg = re.sub(r'^exclude_filter=".*"$', line.replace("\\", "\\\\"), cfg, count=1, flags=re.M)
    open(p, "w", encoding="utf-8").write(cfg)
    print(f"{len(used)} packs used, {len(unused)} left out of the build")


if __name__ == "__main__":
    main()
