"""Recolours vinrax's secretary texture into Teke Teke's: a navy school uniform, pale grey skin, black hair,
and old blood soaked up from the waist (where she was cut). No pixels are drawn from nothing: every texel is
the source texel recoloured; which part a texel belongs to is read from the model's own triangles (height on
the body, which way the face points).

Usage:  python -I tools/make_teketeke_texture.py
Writes  game/assets/sketchfab/secretary_psx/textures/secretary_teketeke_baseColor.png
"""
from __future__ import annotations

import json
import struct
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
BASE = ROOT / "game" / "assets" / "sketchfab" / "secretary_psx"
SRC = BASE / "textures" / "secretary_mat_baseColor.png"
OUT = BASE / "textures" / "secretary_teketeke_baseColor.png"

UNIFORM, SKIN, HAIR, LEGS, BLOOD = 1, 2, 3, 4, 5


def _accessor(g: dict, data: bytes, i: int) -> list[tuple]:
    a = g["accessors"][i]
    bv = g["bufferViews"][a["bufferView"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    fmt = {5126: "f", 5123: "H", 5125: "I", 5121: "B"}[a["componentType"]]
    size = struct.calcsize(fmt)
    stride = bv.get("byteStride", size * n)
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    return [struct.unpack_from("<" + fmt * n, data, off + k * stride) for k in range(a["count"])]


def main() -> int:
    g = json.loads((BASE / "scene.gltf").read_text(encoding="utf-8"))
    data = (BASE / "scene.bin").read_bytes()
    prim = g["meshes"][0]["primitives"][0]
    pos = _accessor(g, data, prim["attributes"]["POSITION"])
    uv = _accessor(g, data, prim["attributes"]["TEXCOORD_0"])
    nrm = _accessor(g, data, prim["attributes"]["NORMAL"])
    idx = [x[0] for x in _accessor(g, data, prim["indices"])]
    src = Image.open(SRC).convert("RGB")
    w, h = src.size
    lo = min(p[1] for p in pos)
    hi = max(p[1] for p in pos)
    # which way the face looks: the side the eyes are on (texel of the left eye in the face island)
    eye_u, eye_v = 0.085, 0.885
    best = min(range(0, len(idx), 3), key=lambda t: sum((uv[k][0] - eye_u) ** 2 + (uv[k][1] - eye_v) ** 2 for k in idx[t:t + 3]))
    front_z = 1.0 if sum(nrm[k][2] for k in idx[best:best + 3]) > 0.0 else -1.0
    mask = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(mask)
    for t in range(0, len(idx), 3):
        tri = idx[t:t + 3]
        hh = (sum(pos[k][1] for k in tri) / 3 - lo) / (hi - lo)
        nz = sum(nrm[k][2] for k in tri) / 3 * front_z
        cu = sum(uv[k][0] for k in tri) / 3
        cv = sum(uv[k][1] for k in tri) / 3
        r, gg, b = src.getpixel((min(int(cu * w), w - 1), min(int(cv * h), h - 1)))
        cloth = (r > gg * 1.8 and r > 60) or max(r, gg, b) < 48  # the red skirt/sleeves, the black top
        if hh < 0.52 and not cloth and abs(sum(pos[k][0] for k in tri) / 3) < 0.25:
            part = LEGS
        elif hh > 0.885:
            part = SKIN if (nz > 0.35 and hh < 0.955) else HAIR
        elif cloth:
            part = BLOOD if hh < 0.56 else UNIFORM
        else:
            part = SKIN
        draw.polygon([(uv[k][0] * w, uv[k][1] * h) for k in tri], fill=part)
    # grow each part a little into the gaps so seams do not show the old colours
    mask = mask.filter(ImageFilter.MaxFilter(5))
    out = Image.new("RGB", (w, h))
    sp = src.load()
    mp = mask.load()
    op = out.load()
    for y in range(h):
        for x in range(w):
            r, gg, b = sp[x, y]
            lum = (0.3 * r + 0.59 * gg + 0.11 * b) / 255.0
            part = mp[x, y]
            if part in (UNIFORM, BLOOD):
                k = 0.45 + lum * 1.6
                c = (0.11 * k, 0.13 * k, 0.24 * k)
                if part == BLOOD:
                    c = (0.22 * k + 0.05, 0.04 * k, 0.05 * k)
            elif part == HAIR:
                k = 0.5 + lum * 0.6
                c = (0.05 * k, 0.045 * k, 0.05 * k)
            elif part == LEGS:
                c = (0.12, 0.03, 0.03)
            else:
                k = 0.35 + lum * 0.7
                c = (0.74 * k, 0.75 * k, 0.76 * k)
            op[x, y] = tuple(int(max(0.0, min(1.0, v)) * 255) for v in c)
    out.save(OUT)
    print("wrote", OUT.relative_to(ROOT), "front_z", front_z)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
