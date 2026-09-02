"""Paint the blank papers the lore notes are written on, and the stains that can sit on them.

Procedural code art (noise, lines, cut-out shapes): no photos, no image AI, no words. The writing itself is
put on at runtime by the core lore reader (JHLoreReader), in the note's own font and ink.
Each kind gives three images:
  <kind>.png       the front (RGBA: torn or cut edges are transparent; printed rules/boxes baked in)
  <kind>_back.png  the back, already mirrored so the reader samples it at (1-u, v); same edges, no print
  <kind>_n.png     a normal map (folds, creases, crumples), front side
plus stain_*.png overlays (coffee ring, water blot, blood) and tape.png (a strip of clear tape).
Run:  python -I tools/make_paper.py      ->  game/assets/made_here/paper/
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game", "assets", "made_here", "paper")
RNG = np.random.default_rng(1987)


# ----------------------------------------------------------------------------------------------- helpers

def noise(w: int, h: int, cell: int, octaves: int = 3) -> np.ndarray:
    """Smooth value noise in 0..1 (bicubic-upscaled random grids, summed over octaves)."""
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        c = max(2, cell >> o)
        gw, gh = w // c + 2, h // c + 2
        g = Image.fromarray((RNG.random((gh, gw)) * 255).astype(np.uint8), "L")
        g = g.resize((gw * c, gh * c), Image.BICUBIC).crop((0, 0, w, h))
        out += np.asarray(g, np.float32) / 255.0 * amp
        tot += amp
        amp *= 0.5
    return out / tot


def jagged(n: int, amp: float, cell: int) -> np.ndarray:
    """A 1D ragged edge profile, length n, values 0..amp (pixels)."""
    a = np.zeros(n, np.float32)
    for o, k in enumerate([cell, cell // 3 + 1, 3]):
        pts = RNG.random(n // k + 3)
        a += np.interp(np.arange(n) / k, np.arange(len(pts)), pts) * (0.6 ** o)
    a -= a.min()
    return a / max(1e-6, a.max()) * amp


def edge_mask(w: int, h: int, torn: dict, corner: float = 0.0) -> np.ndarray:
    """Alpha 0..1. torn = {"top": amp, "bottom": amp, "left": amp, "right": amp} in px (0 = clean cut)."""
    yy, xx = np.mgrid[0:h, 0:w]
    m = np.ones((h, w), np.float32)
    for side, amp in torn.items():
        if amp <= 0:
            continue
        if side in ("top", "bottom"):
            prof = jagged(w, amp, 40) + 2
            d = yy if side == "top" else (h - 1 - yy)
            m *= (d >= prof[None, :]).astype(np.float32)
        else:
            prof = jagged(h, amp, 40) + 2
            d = xx if side == "left" else (w - 1 - xx)
            m *= (d >= prof[:, None]).astype(np.float32)
    if corner > 0:
        r = corner
        for cx, cy in [(r, r), (w - 1 - r, r), (r, h - 1 - r), (w - 1 - r, h - 1 - r)]:
            in_corner = ((xx < r) if cx < w / 2 else (xx > w - 1 - r)) & ((yy < r) if cy < h / 2 else (yy > h - 1 - r))
            far = (xx - cx) ** 2 + (yy - cy) ** 2 > r * r
            m[in_corner & far] = 0
    # one pixel of soft edge
    im = Image.fromarray((m * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(0.8))
    return np.asarray(im, np.float32) / 255.0


def base_paper(w: int, h: int, col: tuple, grain: float, blotch: float, edge_dark: float, fibres: int = 0) -> np.ndarray:
    """RGB float 0..1: flat colour, fine grain, big soft blotches, darker towards the edges."""
    c = np.array(col, np.float32)[None, None, :] / 255.0
    img = np.ones((h, w, 3), np.float32) * c
    fine = RNG.normal(0, 1, (h, w)).astype(np.float32)
    fine = np.asarray(Image.fromarray(np.clip(fine * 40 + 128, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7)), np.float32) / 255 - 0.5
    img += fine[..., None] * grain
    big = noise(w, h, 256, 3) - 0.5
    img += big[..., None] * blotch * np.array([1.0, 0.95, 0.8])[None, None, :]
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)).astype(np.float32)
    ramp = np.clip(1.0 - d / (0.09 * min(w, h)), 0, 1) ** 2
    ramp *= 0.6 + 0.8 * noise(w, h, 64, 2)
    img -= ramp[..., None] * edge_dark * np.array([0.8, 0.95, 1.4])[None, None, :]
    if fibres:
        im = Image.new("L", (w, h), 0)
        dr = ImageDraw.Draw(im)
        for _ in range(fibres):
            x, y = RNG.random() * w, RNG.random() * h
            a = RNG.random() * math.pi
            ln = 8 + RNG.random() * 40
            pts = []
            for k in range(6):
                pts.append((x + math.cos(a) * ln * k / 5 + RNG.normal(0, 2), y + math.sin(a) * ln * k / 5 + RNG.normal(0, 2)))
            dr.line(pts, fill=int(40 + RNG.random() * 80), width=1)
        f = np.asarray(im.filter(ImageFilter.GaussianBlur(0.6)), np.float32) / 255.0
        img -= f[..., None] * 0.12
    return np.clip(img, 0, 1)


def spots(img: np.ndarray, n: int, rmin: float, rmax: float, col: tuple, strength: float) -> None:
    """Foxing: small brown age spots."""
    h, w, _ = img.shape
    im = Image.new("L", (w, h), 0)
    dr = ImageDraw.Draw(im)
    for _ in range(n):
        x, y = RNG.random() * w, RNG.random() * h
        r = rmin + RNG.random() * (rmax - rmin)
        dr.ellipse((x - r, y - r * (0.7 + RNG.random() * 0.6), x + r, y + r), fill=int(90 + RNG.random() * 160))
    m = np.asarray(im.filter(ImageFilter.GaussianBlur(rmax * 0.5)), np.float32) / 255.0
    c = np.array(col, np.float32)[None, None, :] / 255.0
    img[:] = img * (1 - m[..., None] * strength) + c * m[..., None] * strength


def height_to_normal(hm: np.ndarray, strength: float) -> Image.Image:
    gy, gx = np.gradient(hm)
    nx, ny = -gx * strength, gy * strength
    nz = np.ones_like(hm)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx / ln, ny / ln, nz / ln], -1)
    return Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8), "RGB")


def crease_height(w: int, h: int, folds_x: int, folds_y: int, crumple: float, curl: float = 0.0) -> np.ndarray:
    """Height: low crumple noise plus ridges/valleys at the fold lines (alternating, like a real fold)."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    hm = (noise(w, h, 128, 4) - 0.5) * crumple * 30
    hm += (noise(w, h, 24, 2) - 0.5) * crumple * 6
    for i in range(1, folds_y + 1):
        y0 = h * i / (folds_y + 1) + RNG.normal(0, h * 0.006)
        s = 1 if i % 2 else -1
        hm += s * 9 * np.exp(-np.abs(yy - y0) / 5.0)
    for i in range(1, folds_x + 1):
        x0 = w * i / (folds_x + 1) + RNG.normal(0, w * 0.006)
        s = 1 if i % 2 else -1
        hm += s * 9 * np.exp(-np.abs(xx - x0) / 5.0)
    if curl:
        hm += curl * ((xx / w - 0.5) ** 2) * 60
    return hm


def finish(name: str, rgb: np.ndarray, alpha: np.ndarray, print_layer=None, hm=None, normal_strength: float = 1.0) -> None:
    """Save front (base + print), back (mirrored base, a little duller), normal."""
    h, w, _ = rgb.shape
    front = rgb.copy()
    if print_layer is not None:
        pl, pa = print_layer
        front = front * (1 - pa[..., None]) + pl * pa[..., None]
    a8 = (alpha * 255).astype(np.uint8)[..., None]
    Image.fromarray(np.concatenate([(np.clip(front, 0, 1) * 255).astype(np.uint8), a8], -1), "RGBA").save(
        os.path.join(OUT, name + ".png"), optimize=True)
    back = rgb[:, ::-1] * 0.94 + 0.02
    ba = a8[:, ::-1]
    Image.fromarray(np.concatenate([(np.clip(back, 0, 1) * 255).astype(np.uint8), ba], -1), "RGBA").save(
        os.path.join(OUT, name + "_back.png"), optimize=True)
    if hm is None:
        hm = crease_height(w, h, 0, 0, 0.4)
    height_to_normal(hm, normal_strength).save(os.path.join(OUT, name + "_n.png"), optimize=True)
    print(name, (w, h))


def print_layer(w: int, h: int):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def to_layer(im: Image.Image, wear: float = 0.25):
    a = np.asarray(im, np.float32) / 255.0
    rgb, al = a[..., :3], a[..., 3]
    h, w = al.shape
    al = al * (1 - wear * noise(w, h, 8, 2))  # ink that did not take everywhere
    return rgb, np.clip(al, 0, 1)


# ----------------------------------------------------------------------------------------------- kinds

def notebook() -> None:  # B5 school notebook page, torn out along the stitched edge (rules are drawn at runtime)
    w, h = 1024, 1446
    rgb = base_paper(w, h, (244, 243, 236), 0.05, 0.05, 0.10)
    alpha = edge_mask(w, h, {"left": 18})
    finish("notebook", rgb, alpha, None, crease_height(w, h, 0, 0, 0.5, 0.2), 0.6)


def folded() -> None:  # a notebook page folded small to pass in class: four creases, crumpled
    w, h = 1024, 1365
    rgb = base_paper(w, h, (246, 244, 238), 0.05, 0.06, 0.12)
    alpha = edge_mask(w, h, {"top": 14})
    hm = crease_height(w, h, 1, 2, 1.4)
    shade = (hm - hm.mean()) / (np.abs(hm).max() + 1e-6)
    rgb -= np.clip(-shade, 0, 1)[..., None] * 0.08
    finish("folded", np.clip(rgb, 0, 1), alpha, None, hm, 1.2)


def diary() -> None:  # a cream diary page, torn out at the top and along the binding
    w, h = 1024, 1456
    rgb = base_paper(w, h, (238, 229, 205), 0.06, 0.10, 0.22)
    spots(rgb, 14, 3, 10, (160, 120, 70), 0.25)
    alpha = edge_mask(w, h, {"top": 30, "left": 12})
    finish("diary", rgb, alpha, None, crease_height(w, h, 0, 0, 0.8, 0.3), 0.8)


def letter() -> None:  # old letter paper (binsen), yellowed, folded in three
    w, h = 1024, 1422
    rgb = base_paper(w, h, (236, 224, 190), 0.05, 0.14, 0.30)
    spots(rgb, 40, 2, 9, (150, 105, 55), 0.35)
    hm = crease_height(w, h, 0, 2, 0.6)
    shade = (hm - hm.mean()) / (np.abs(hm).max() + 1e-6)
    rgb -= np.clip(-shade, 0, 1)[..., None] * 0.06 * np.array([1.0, 1.0, 1.2])
    alpha = edge_mask(w, h, {}, 4)
    im, dr = print_layer(w, h)
    dr.rectangle((70, 90, w - 70, h - 90), outline=(170, 60, 50, 120), width=3)  # the printed frame of binsen
    finish("letter", np.clip(rgb, 0, 1), alpha, to_layer(im, 0.4), hm, 1.0)


def chart() -> None:  # a printed hospital / office form: header band, frame, a column, clipboard holes
    w, h = 1024, 1448
    rgb = base_paper(w, h, (240, 243, 243), 0.04, 0.05, 0.10)
    im, dr = print_layer(w, h)
    blue = (70, 100, 130, 200)
    dr.rectangle((60, 60, w - 60, h - 70), outline=blue, width=3)
    dr.rectangle((60, 60, w - 60, 150), fill=(170, 195, 215, 150), outline=blue, width=3)
    dr.line((60, 150, w - 60, 150), fill=blue, width=4)
    for x in (300, 640):
        dr.line((x, 60, x, 150), fill=blue, width=2)
    dr.line((200, 150, 200, h - 70), fill=(70, 100, 130, 120), width=2)
    for x in (w / 2 - 120, w / 2 + 120):
        dr.ellipse((x - 14, 22, x + 14, 50), fill=(0, 0, 0, 0), outline=(120, 130, 140, 120), width=2)
    alpha = edge_mask(w, h, {}, 2)
    for x in (w / 2 - 120, w / 2 + 120):  # punched holes
        yy, xx = np.mgrid[0:h, 0:w]
        alpha[(xx - x) ** 2 + (yy - 36) ** 2 < 11 ** 2] = 0
    finish("chart", rgb, alpha, to_layer(im, 0.15), crease_height(w, h, 0, 0, 0.35), 0.5)


def ledger() -> None:  # a page of an old bound ledger: brown edges, printed red columns (rows drawn at runtime)
    w, h = 1024, 1400
    rgb = base_paper(w, h, (232, 220, 188), 0.06, 0.14, 0.34)
    spots(rgb, 30, 2, 7, (140, 95, 50), 0.3)
    im, dr = print_layer(w, h)
    red = (150, 50, 40, 170)
    dr.line((60, 120, w - 50, 120), fill=red, width=3)
    dr.line((60, 128, w - 50, 128), fill=red, width=1)
    for x in (200, w - 190):
        dr.line((x, 70, x, h - 60), fill=red, width=2)
    alpha = edge_mask(w, h, {}, 3)
    finish("ledger", rgb, alpha, to_layer(im, 0.35), crease_height(w, h, 0, 0, 0.5, 0.5), 0.6)


def washi() -> None:  # hand-made Japanese paper, fibrous, deckle edges, old (the shrine keeper's)
    w, h = 1024, 1536
    rgb = base_paper(w, h, (226, 214, 182), 0.07, 0.18, 0.36, fibres=2600)
    spots(rgb, 50, 3, 14, (130, 90, 45), 0.35)
    alpha = edge_mask(w, h, {"top": 12, "bottom": 12, "left": 10, "right": 10})
    finish("washi", rgb, alpha, None, crease_height(w, h, 1, 0, 0.9), 0.8)


def receipt() -> None:  # thermal till roll, serrated top and bottom, curling, faded at one side
    w, h = 512, 1400
    rgb = base_paper(w, h, (246, 246, 243), 0.03, 0.04, 0.05)
    yy, xx = np.mgrid[0:h, 0:w]
    tooth = (np.abs(((xx / 22.0) % 1.0) - 0.5) * 2 * 14).astype(np.float32) + 2
    alpha = edge_mask(w, h, {}, 0)
    alpha *= (yy > tooth).astype(np.float32) * ((h - 1 - yy) > tooth).astype(np.float32)
    finish("receipt", rgb, alpha, None, crease_height(w, h, 0, 1, 0.5, 1.4), 0.7)


def memo() -> None:  # a square sticky memo, yellow, the glue strip a little darker
    w, h = 1024, 1024
    rgb = base_paper(w, h, (246, 228, 120), 0.04, 0.06, 0.10)
    rgb[:150] *= 0.96
    alpha = edge_mask(w, h, {}, 0)
    finish("memo", rgb, alpha, None, crease_height(w, h, 0, 0, 0.3, -0.8), 0.6)


def tag() -> None:  # a manila luggage tag: cut top corners, a hole with a reinforcing ring
    w, h = 640, 1240
    rgb = base_paper(w, h, (214, 186, 132), 0.06, 0.10, 0.18, fibres=500)
    yy, xx = np.mgrid[0:h, 0:w]
    alpha = edge_mask(w, h, {}, 0)
    cut = 150
    alpha[(yy < cut - xx)] = 0
    alpha[(yy < cut - (w - 1 - xx))] = 0
    cx, cy = w / 2, 120
    ring = ((xx - cx) ** 2 + (yy - cy) ** 2 < 62 ** 2)
    rgb[ring] = rgb[ring] * 0.85 + np.array([0.75, 0.68, 0.52]) * 0.15
    im, dr = print_layer(w, h)
    dr.ellipse((cx - 62, cy - 62, cx + 62, cy + 62), outline=(150, 120, 80, 160), width=6)
    alpha[(xx - cx) ** 2 + (yy - cy) ** 2 < 26 ** 2] = 0
    finish("tag", rgb, alpha, to_layer(im, 0.2), crease_height(w, h, 0, 0, 0.6), 0.6)


def newsprint() -> None:  # a newspaper clipping: grey-yellow newsprint, scissor-cut ragged edges, column rules
    w, h = 1024, 1400
    rgb = base_paper(w, h, (222, 218, 200), 0.09, 0.08, 0.16)
    im, dr = print_layer(w, h)
    dr.line((50, 46, w - 50, 46), fill=(40, 40, 40, 200), width=4)
    dr.line((50, 56, w - 50, 56), fill=(40, 40, 40, 160), width=1)
    alpha = edge_mask(w, h, {"top": 6, "bottom": 6, "left": 5, "right": 5})
    finish("newsprint", rgb, alpha, to_layer(im, 0.3), crease_height(w, h, 0, 1, 0.7), 0.8)


def notice() -> None:  # a printed A4 notice: two strips of tape across the top corners, a pin hole
    w, h = 1024, 1448
    rgb = base_paper(w, h, (243, 243, 240), 0.04, 0.05, 0.10)
    im, dr = print_layer(w, h)
    for cx, ang in ((70, -40), (w - 70, 40)):
        tp = Image.new("RGBA", (230, 70), (236, 232, 205, 120))
        td = ImageDraw.Draw(tp)
        td.rectangle((0, 0, 229, 69), outline=(255, 255, 255, 90), width=2)
        tp = tp.rotate(ang, expand=True, resample=Image.BICUBIC)
        im.alpha_composite(tp, (int(cx - tp.width / 2), int(40 - tp.height / 2)))
    alpha = edge_mask(w, h, {}, 2)
    finish("notice", rgb, alpha, to_layer(im, 0.05), crease_height(w, h, 1, 2, 0.4), 0.6)


def ema() -> None:  # a wooden prayer plaque: pentagon (roof-shaped top), wood grain, a hole for the cord
    w, h = 1024, 700
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    warp = noise(w, h, 128, 3) * 40
    grain = np.sin((yy + warp * 0.5 + 3 * np.sin(xx / 260.0)) / 3.2 + noise(w, h, 32, 2) * 2.0) * 0.5 + 0.5
    grain = grain ** 3
    base = np.array([196, 160, 112], np.float32) / 255
    rgb = np.ones((h, w, 3), np.float32) * base[None, None, :]
    rgb -= grain[..., None] * 0.10 * np.array([1.0, 1.1, 1.3])
    rgb += (noise(w, h, 64, 3)[..., None] - 0.5) * 0.10
    alpha = np.ones((h, w), np.float32)
    roof = 190
    alpha[yy < roof - xx * roof / (w / 2)] = 0
    alpha[yy < roof - (w - 1 - xx) * roof / (w / 2)] = 0
    alpha[(xx - w / 2) ** 2 + (yy - 110) ** 2 < 20 ** 2] = 0
    rgb = np.clip(rgb, 0, 1)
    im = Image.fromarray((alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
    hm = grain * 4 + noise(w, h, 64, 2) * 6
    finish("ema", rgb, np.asarray(im, np.float32) / 255, None, hm, 0.8)


# ----------------------------------------------------------------------------------------------- stains

def stain_png(name: str, size: int, painter) -> None:
    a = np.zeros((size, size), np.float32)
    painter(a)
    return a


def save_stain(name: str, a: np.ndarray, col: tuple) -> None:
    h, w = a.shape
    rgb = np.ones((h, w, 3), np.uint8) * np.array(col, np.uint8)[None, None, :]
    Image.fromarray(np.concatenate([rgb, (np.clip(a, 0, 1) * 255).astype(np.uint8)[..., None]], -1), "RGBA").save(
        os.path.join(OUT, "stain_" + name + ".png"), optimize=True)
    print("stain_" + name)


def stains() -> None:
    s = 512
    yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
    r = np.sqrt((xx - s / 2) ** 2 + (yy - s / 2) ** 2)
    ang = np.arctan2(yy - s / 2, xx - s / 2)
    wob = 1 + 0.03 * np.sin(ang * 5 + 1) + 0.02 * np.sin(ang * 11)
    # coffee ring: a dark rim, a pale inside, a gap where the cup was lifted
    rim = np.exp(-((r - 180 * wob) / 7.0) ** 2) * 0.75 + np.clip(1 - r / (180 * wob), 0, 1) * 0.10
    rim *= (0.55 + 0.45 * noise(s, s, 32, 3))
    rim *= np.clip((np.cos(ang - 2.0) + 1.1), 0, 1)
    save_stain("coffee", rim, (110, 70, 35))
    # water blot: an irregular pale-brown tide mark
    blob = noise(s, s, 128, 3)
    edge = np.clip(1 - r / 230, 0, 1) * 1.6 * blob
    tide = (np.abs(edge - 0.45) < 0.04).astype(np.float32) * 0.5 + (edge > 0.45) * 0.12
    save_stain("water", np.asarray(Image.fromarray((tide * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2)), np.float32) / 255, (120, 95, 60))
    # blood smear: a dragged streak with a dark rim, thinning out
    sm = np.zeros((s, s), np.float32)
    im = Image.new("L", (s, s), 0)
    dr = ImageDraw.Draw(im)
    for k in range(7):  # a hand dragged across: uneven finger streaks, breaking up
        y = 170 + k * 26 + RNG.normal(0, 9)
        pts, x = [], 50.0 + RNG.random() * 40
        while x < 300 + RNG.random() * 160:
            pts.append((x, y))
            x += 14 + RNG.random() * 10
            y += RNG.normal(1.6, 2.5)
        dr.line(pts, fill=int(200 - k * 18), width=int(10 + RNG.random() * 22))
    sm = np.asarray(im.filter(ImageFilter.GaussianBlur(4)), np.float32) / 255
    sm *= 0.45 + 0.8 * noise(s, s, 12, 3)
    sm *= np.clip(1.5 - xx / s * 1.4, 0, 1)
    save_stain("blood_smear", sm, (92, 12, 10))
    # blood drops: round splashes with satellites
    im = Image.new("L", (s, s), 0)
    dr = ImageDraw.Draw(im)
    for _ in range(9):
        x, y = RNG.random() * s * 0.8 + s * 0.1, RNG.random() * s * 0.8 + s * 0.1
        rr = 8 + RNG.random() * 34
        dr.ellipse((x - rr, y - rr, x + rr, y + rr), fill=200)
        for _ in range(6):
            a = RNG.random() * 6.28
            d = rr * (1.2 + RNG.random())
            q = 2 + RNG.random() * 5
            dr.ellipse((x + math.cos(a) * d - q, y + math.sin(a) * d - q, x + math.cos(a) * d + q, y + math.sin(a) * d + q), fill=190)
    dp = np.asarray(im.filter(ImageFilter.GaussianBlur(1.2)), np.float32) / 255
    dp *= 0.75 + 0.35 * noise(s, s, 16, 2)
    save_stain("blood_drops", dp, (86, 10, 8))
    # a bloody fingerprint: concentric ridges in an oval
    ov = np.sqrt(((xx - s / 2) / 120) ** 2 + ((yy - s / 2) / 165) ** 2)
    swirl = ov * 55 + (yy - s / 2) / 165 * 6 + noise(s, s, 48, 3) * 9
    ridges = (np.sin(swirl) * 0.5 + 0.5) ** 2 * np.clip(1.1 - ov, 0, 1) * 1.3
    ridges *= (noise(s, s, 20, 3) > 0.38).astype(np.float32) * 0.8 + 0.2  # it did not press evenly
    ridges = np.asarray(Image.fromarray((np.clip(ridges, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5)), np.float32) / 255
    save_stain("blood_print", np.clip(ridges, 0, 0.8), (95, 14, 12))
    # grease / damp: a soft dark translucent patch
    gp = np.clip(1 - r / 220, 0, 1) ** 1.5 * noise(s, s, 96, 3) * 0.6
    save_stain("damp", gp, (90, 80, 60))
    # rust from a paper clip
    im = Image.new("L", (s, s), 0)
    dr = ImageDraw.Draw(im)
    dr.rounded_rectangle((200, 60, 300, 400), radius=48, outline=170, width=14)
    dr.rounded_rectangle((225, 110, 280, 330), radius=26, outline=150, width=12)
    rs = np.asarray(im.filter(ImageFilter.GaussianBlur(4)), np.float32) / 255 * (0.5 + 0.6 * noise(s, s, 16, 2))
    save_stain("rust", rs, (120, 60, 25))
    # a strip of clear tape
    tp = np.zeros((128, 512), np.float32) + 0.28
    tp *= 0.8 + 0.4 * noise(512, 128, 16, 2)
    tp[:4] = tp[-4:] = 0.5
    h, w = tp.shape
    rgb = np.ones((h, w, 3), np.uint8) * np.array([238, 234, 210], np.uint8)
    Image.fromarray(np.concatenate([rgb, (tp * 255).astype(np.uint8)[..., None]], -1), "RGBA").save(os.path.join(OUT, "tape.png"), optimize=True)
    print("tape")


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    for f in (notebook, folded, diary, letter, chart, ledger, washi, receipt, memo, tag, newsprint, notice, ema):
        f()
    stains()


if __name__ == "__main__":
    main()
