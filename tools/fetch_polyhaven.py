"""Download CC0 assets from the Poly Haven public API into game/assets/polyhaven/<id>/.

Usage:  python tools/fetch_polyhaven.py model <id> [<id> ...]
        python tools/fetch_polyhaven.py texture <id> [<id> ...]

Follows the API terms (https://github.com/Poly-Haven/Public-API/blob/master/ToS.md): a unique User-Agent naming
this project. Downloads 1k resolution (fits the retro look and texture density target). Writes LICENSE.txt and
SOURCE.json (the API's info record, used as proof of licence/date/author).
"""
from __future__ import annotations

import json
import sys
import time
import urllib.request
from datetime import date
from pathlib import Path

UA = "LostPropertyGame-AssetPipeline/0.1 (indie horror game prototype)"
ROOT = Path(__file__).resolve().parent.parent / "game" / "assets" / "polyhaven"
LICENCE = """CC0 1.0 Universal (public domain dedication)
Source: Poly Haven, https://polyhaven.com/a/{id}
Licence page: https://polyhaven.com/license ("Our assets are all licensed as CC0")
Provenance: "All assets ... are the original work of Poly Haven staff, or artists who willingly and directly
donate/sell their work to Poly Haven."
Author(s): {authors}
Published: {published}
Downloaded: {today} via the Poly Haven public API.
"""
TEX_MAPS = ("Diffuse", "nor_gl", "Rough", "AO")


def get(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    for attempt in range(3):
        try:
            return urllib.request.urlopen(req, timeout=60).read()
        except Exception:
            if attempt == 2:
                raise
            time.sleep(2)
    return b""


def fetch(kind: str, asset_id: str) -> None:
    info = json.loads(get(f"https://api.polyhaven.com/info/{asset_id}"))
    files = json.loads(get(f"https://api.polyhaven.com/files/{asset_id}"))
    out = ROOT / asset_id
    out.mkdir(parents=True, exist_ok=True)
    if kind == "model":
        entry = files["gltf"]["1k"]["gltf"]
        (out / f"{asset_id}.gltf").write_bytes(get(entry["url"]))
        for rel, inc in entry.get("include", {}).items():
            p = out / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_bytes(get(inc["url"]))
    else:
        for m in TEX_MAPS:
            if m in files and "1k" in files[m]:
                f = files[m]["1k"].get("jpg") or files[m]["1k"].get("png")
                ext = f["url"].rsplit(".", 1)[-1]
                (out / f"{asset_id}_{m.lower()}_1k.{ext}").write_bytes(get(f["url"]))
    (out / "SOURCE.json").write_text(json.dumps(info, indent=1), encoding="utf-8")
    (out / "LICENSE.txt").write_text(LICENCE.format(
        id=asset_id, authors=", ".join(info.get("authors", {}).keys()),
        published=date.fromtimestamp(info.get("date_published", 0)).isoformat(),
        today=date.today().isoformat()), encoding="utf-8")
    print(f"ok {kind} {asset_id} ({len(list(out.rglob('*')))} files)")


if __name__ == "__main__":
    kind, ids = sys.argv[1], sys.argv[2:]
    for i in ids:
        try:
            fetch(kind, i)
        except Exception as e:
            print(f"FAILED {i}: {e}")
        time.sleep(0.5)
