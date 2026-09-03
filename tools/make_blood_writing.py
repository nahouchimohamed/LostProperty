"""Writing in blood, as images: each text below, in Japanese and in English, as if written on a wall with a
finger dipped in blood. The words come from game/data/text/strings.csv; this script only draws them.

What it draws (procedural, no image AI): the letters in a handwritten font (Yomogi, OFL; Klee One if Yomogi
lacks a character), thickened and wobbled like a fingertip, thinner and broken where the finger ran dry;
darker dried edges and a wetter core; drips that start at the feet of the letters and end in a bead;
a smear or two, a few spatter dots; the words a little tilted.

Each text gives two PNGs in game/assets/made_here/blood/:
  <key>_<lang>.png       the colour (RGBA, straight alpha)
  <key>_<lang>_data.png  R = when that pixel appears as the writing "runs" (letters left to right, then the
                         drips run down: game/shaders/blood_writing.gdshader), G = how wet it is (gloss),
                         B = a soft height for light catching the edges
and blood_index.json says, per image, its size and where the middle of the words is (pixels), and the em
(font size in pixels) the builders scale by.

Run:  python -I tools/make_blood_writing.py
"""
import csv
import json
import math
import os
import zlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game", "assets", "made_here", "blood")
YOMOGI = os.path.join(ROOT, "game", "assets", "googlefonts", "yomogi", "Yomogi-Regular.ttf")
KLEE = os.path.join(ROOT, "game", "assets", "googlefonts", "klee_one", "KleeOne-SemiBold.ttf")
EM = 160  # font size in pixels

# every text written in blood in the five dreams; the value = how far its drips may run (in ems)
KEYS = {
    "tape_scrawl_clock": 1.6, "tape_scrawl_watch": 1.8, "tape_scrawl_sleep": 1.4, "tape_scrawl_rounds": 1.8,
    "tape_scrawl_dontlook": 1.8, "tape_scrawl_down": 1.6, "tape_scrawl_kenji": 1.6, "tape_scrawl_arrow": 1.2,
    "tape_scrawl_behind": 1.8, "tape_scrawl_kept": 1.8, "tape_blood_saw": 2.0, "tape_blood_keep": 1.8,
    "booth_blood_1": 1.7, "booth_blood_2": 1.7, "booth_blood_3": 1.7, "watch_blood_open": 2.2,
    "cassette_blood_ready": 2.4, "cassette_blood_ready_q": 2.6, "cassette_chalk_found": 2.6,
    "binoculars_blood_lookback": 1.3, "binoculars_blood_giveback": 2.4,
}

FRESH = np.array([112, 9, 7], np.float32) / 255.0  # the body of a stroke
DRIED = np.array([44, 5, 4], np.float32) / 255.0  # its edges, gone dark
CORE = np.array([78, 2, 2], np.float32) / 255.0  # the thick wet middle
THIN = np.array([128, 30, 20], np.float32) / 255.0  # a dry, thin film
SMEAR = np.array([92, 18, 12], np.float32) / 255.0


def strings() -> dict:
    with open(os.path.join(ROOT, "game", "data", "text", "strings.csv"), encoding="utf-8", newline="") as f:
        return {r["keys"]: r for r in csv.DictReader(f)}


def has_glyphs(path: str, text: str) -> bool:
    """Whether the font draws every character (a missing one comes out as the same box as a private-use one)."""
    f = ImageFont.truetype(path, 40)
    box = f.getmask("\ue000").getbbox(), bytes(f.getmask("\ue000"))
    for ch in text:
        if ch.isspace():
            continue
        m = f.getmask(ch)
        if (m.getbbox(), bytes(m)) == box:
            return False
    return True


def wrap(text: str, lang: str) -> list:
    """One line, or two for a long text (split at its space, or in the middle)."""
    limit = 7 if lang == "ja" else 16
    if len(text) <= limit:
        return [text]
    spaces = [i for i, c in enumerate(text) if c in " \u3000"]
    if spaces:
        mid = min(spaces, key=lambda i: abs(i - len(text) / 2))
        return [text[:mid].strip(), text[mid + 1:].strip()]
    h = len(text) // 2
    return [text[:h], text[h:]]


def blur(a: np.ndarray, r: float) -> np.ndarray:
    if r <= 0:
        return a
    im = Image.fromarray(np.clip(a * 255.0, 0, 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(r)), np.float32) / 255.0


def noise(shape, scale: float, rng: np.random.Generator) -> np.ndarray:
    """Smooth value noise in 0..1, features about `scale` pixels across."""
    h, w = shape
    gh, gw = int(h / scale) + 3, int(w / scale) + 3
    g = rng.random((gh, gw)).astype(np.float32)
    im = Image.fromarray((g * 255).astype(np.uint8)).resize((int(gw * scale), int(gh * scale)), Image.BICUBIC)
    a = np.asarray(im, np.float32)[:h, :w] / 255.0
    a = (a - a.min()) / max(a.max() - a.min(), 1e-5)
    return a


def disc(arr: np.ndarray, cx: float, cy: float, rx: float, ry: float, v: float = 1.0) -> None:
    """Stamp a soft-edged ellipse (max with what is there)."""
    h, w = arr.shape
    x0, x1 = max(int(cx - rx - 2), 0), min(int(cx + rx + 3), w)
    y0, y1 = max(int(cy - ry - 2), 0), min(int(cy + ry + 3), h)
    if x0 >= x1 or y0 >= y1:
        return
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    d = np.sqrt(((xx + 0.5 - cx) / max(rx, 0.3)) ** 2 + ((yy + 0.5 - cy) / max(ry, 0.3)) ** 2)
    a = np.clip((1.0 - d) * min(rx, ry) + 0.5, 0.0, 1.0) * v
    arr[y0:y1, x0:x1] = np.maximum(arr[y0:y1, x0:x1], a)


def draw_letters(lines: list, font_path: str, rng: np.random.Generator, max_drip: float):
    f = ImageFont.truetype(font_path, EM)
    tmp = ImageDraw.Draw(Image.new("L", (8, 8)))
    line_h = int(EM * 1.12)
    widths = [tmp.textbbox((0, 0), ln, font=f) for ln in lines]
    tw = max(b[2] - b[0] for b in widths)
    th = line_h * len(lines)
    mx = int(EM * 0.7)
    top = int(EM * 0.55)
    bottom = int(EM * (max_drip + 0.45))
    W = tw + 2 * mx
    H = top + th + bottom
    im = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(im)
    y = top
    for i, ln in enumerate(lines):
        b = widths[i]
        # each line a little off, as a hand would put it
        x = mx + (tw - (b[2] - b[0])) / 2 - b[0] + rng.uniform(-0.12, 0.12) * EM
        d.text((x, y - widths[0][1]), ln, font=f, fill=255)
        y += line_h
    bb = im.getbbox()
    cx, cy = (bb[0] + bb[2]) / 2.0, (bb[1] + bb[3]) / 2.0
    # a slight tilt of the words (the drips are added later, and run straight down)
    ang = rng.uniform(1.5, 4.0) * (1 if rng.random() < 0.5 else -1)
    im = im.rotate(ang, resample=Image.BICUBIC, center=(cx, cy))
    return np.asarray(im, np.float32) / 255.0, (cx, cy)


def fingered(m: np.ndarray, rng: np.random.Generator) -> np.ndarray:
    """The font's strokes made into finger strokes: fatter, wobbling, uneven."""
    h, w = m.shape
    k = int(EM * 0.055) | 1
    fat = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(k)), np.float32) / 255.0
    # wobble: move every pixel by a smooth random offset
    amp = EM * 0.025
    dx = (noise((h, w), EM * 0.35, rng) - 0.5) * 2 * amp
    dy = (noise((h, w), EM * 0.35, rng) - 0.5) * 2 * amp
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    sx = np.clip(xx + dx, 0, w - 1).astype(np.int32)
    sy = np.clip(yy + dy, 0, h - 1).astype(np.int32)
    wob = fat[sy, sx]
    soft = blur(wob, EM * 0.02)
    # thickness that comes and goes along the strokes
    thr = 0.32 + 0.36 * noise((h, w), EM * 0.3, rng)
    return np.clip((soft - thr) * 6.0 + 0.5, 0.0, 1.0)


def drips(m: np.ndarray, rng: np.random.Generator, max_drip: float, text_box):
    """Blood running down from the feet of the letters: the drip mask, and how far along its drip each pixel is
    (0 at the letter, 1 at the end of the longest drip)."""
    h, w = m.shape
    on = m > 0.5
    below = np.zeros_like(on)
    below[:-4, :] = on[4:, :] | on[3:-1, :] | on[2:-2, :]
    feet = on & ~below
    ys, xs = np.nonzero(feet)
    mask = np.zeros_like(m)
    dist = np.full_like(m, 2.0)
    if len(xs) == 0:
        return mask, dist
    x0, x1 = text_box
    n = max(4, int((x1 - x0) / (EM * 0.3) * rng.uniform(0.85, 1.15)))
    longest = EM * max_drip
    # the lower a foot, the more blood pools there
    wgt = (ys - ys.min() + EM * 0.15).astype(np.float64) ** 2
    wgt /= wgt.sum()
    picks = rng.choice(len(xs), size=min(n * 4, len(xs)), replace=False, p=wgt)
    used = []
    for i in picks:
        x, y = float(xs[i]), float(ys[i])
        if any(abs(x - u) < EM * 0.08 for u in used):
            continue
        used.append(x)
        if len(used) > n:
            break
        r = rng.random()
        ln = longest * (rng.uniform(0.6, 1.0) if r < 0.3 else (rng.uniform(0.25, 0.6) if r < 0.6 else rng.uniform(0.04, 0.22)))
        ln = min(ln, h - y - EM * 0.12)
        w0 = EM * rng.uniform(0.016, 0.042)
        # a little pool where it gathered, at the top of the drip
        disc(mask, x, y - w0 * 0.3, w0 * 1.5, w0 * 1.2)
        steps = max(int(ln * 2), 2)
        px = x
        wig = rng.uniform(0, 6.28)
        bulge = rng.uniform(0.3, 0.8) if rng.random() < 0.3 else -1.0
        for s in range(steps):
            t = s / steps
            yy = y + t * ln
            px = x + math.sin(t * 5.0 + wig) * EM * 0.006 + t * rng.uniform(-0.2, 0.2)
            # thinner as it runs, a little uneven, sometimes a bulge where it stopped and went on
            ww = w0 * (1.0 - 0.5 * t) * (0.9 + 0.2 * math.sin(t * 13.0 + x))
            if bulge > 0 and abs(t - bulge) < 0.03:
                ww *= 1.5
            disc(mask, px, yy, ww, ww * 1.2)
            seg = dist[max(int(yy - ww - 1), 0):max(int(yy + ww * 1.2 + 2), 0), max(int(px - ww - 1), 0):max(int(px + ww + 2), 0)]
            np.minimum(seg, (t * ln) / longest, out=seg)
        if ln > EM * 0.08:
            # the bead at the end
            rb = w0 * rng.uniform(0.7, 1.0)
            ey = y + ln + rb * 0.5
            disc(mask, px, ey, rb, rb * 1.35)
            seg = dist[max(int(ey - rb * 1.5), 0):int(ey + rb * 1.5 + 2), max(int(px - rb - 2), 0):int(px + rb + 3)]
            np.minimum(seg, ln / longest, out=seg)
    return mask, dist


def ridges(shape, ang: float, period: float, rng: np.random.Generator) -> np.ndarray:
    """Fine parallel streaks (a fingertip's ridges dragged through blood) running at angle `ang`."""
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    across = -xx * math.sin(ang) + yy * math.cos(ang)
    wob = noise(shape, EM * 0.2, rng) * 5.0
    r = 0.5 + 0.5 * np.sin((across + wob) * (2 * math.pi / period))
    return np.clip(r * 1.6 - 0.3, 0.0, 1.0) * (0.6 + 0.4 * noise(shape, EM * 0.05, rng))


def smears(m: np.ndarray, rng: np.random.Generator) -> np.ndarray:
    """A wipe or two (the letters dragged on by a finger, streaked) and maybe the side of a hand."""
    h, w = m.shape
    out = np.zeros_like(m)
    ys, xs = np.nonzero(m > 0.5)
    if len(xs) == 0:
        return out
    for _ in range(rng.integers(1, 3)):
        i = rng.integers(len(xs))
        cx, cy = int(xs[i]), int(ys[i])
        r = int(EM * 0.3)
        box = np.zeros_like(m)
        box[max(cy - r, 0):cy + r, max(cx - r, 0):cx + r] = m[max(cy - r, 0):cy + r, max(cx - r, 0):cx + r]
        ang = rng.uniform(-0.4, 0.4) + (math.pi if rng.random() < 0.5 else 0.0)
        ln = EM * rng.uniform(0.25, 0.5)
        acc = np.zeros_like(m)
        steps = 30
        for s in range(1, steps):
            t = s / steps
            sx, sy = int(math.cos(ang) * ln * t), int(math.sin(ang) * ln * t)
            acc = np.maximum(acc, np.roll(np.roll(box, sy, 0), sx, 1) * (1.0 - t) ** 1.2)
        out = np.maximum(out, acc * ridges(m.shape, ang, EM * 0.03, rng) * rng.uniform(0.45, 0.7))
    if rng.random() < 0.4:
        # the side of a hand, dragged down past the end of the words
        x1 = int(xs.max())
        cy = int(np.median(ys))
        hand = np.zeros_like(m)
        hx = x1 + EM * rng.uniform(0.0, 0.2)
        for s in range(30):
            t = s / 30
            disc(hand, hx + t * EM * 0.05, cy - EM * 0.1 + t * EM * 0.6, EM * 0.09 * (1 - t * 0.5), EM * 0.09, 1.0 - t * 0.8)
        out = np.maximum(out, blur(hand, 2.0) * ridges(m.shape, math.pi / 2, EM * 0.035, rng) * 0.5)
    return out


def spatter(shape, rng: np.random.Generator, box) -> np.ndarray:
    out = np.zeros(shape, np.float32)
    x0, y0, x1, y1 = box
    for _ in range(rng.integers(8, 22)):
        x = rng.uniform(x0 - EM * 0.5, x1 + EM * 0.5)
        y = rng.uniform(y0 - EM * 0.4, y1 + EM * 0.3)
        r = rng.uniform(0.8, 1.0) * EM * rng.choice([0.008, 0.012, 0.02, 0.03])
        disc(out, x, y, r, r, rng.uniform(0.75, 0.95))
        if rng.random() < 0.35:
            # a tail, away from the middle of the words
            ang = math.atan2(y - (y0 + y1) / 2, x - (x0 + x1) / 2)
            for s in range(1, 5):
                disc(out, x + math.cos(ang) * r * s * 0.9, y + math.sin(ang) * r * s * 0.9, r * (1 - s * 0.2), r * (1 - s * 0.2), 0.85)
    return out


def make(key: str, lang: str, text: str, max_drip: float) -> dict:
    rng = np.random.default_rng(zlib.crc32(f"{key}:{lang}".encode()))
    font_path = YOMOGI if has_glyphs(YOMOGI, text) else KLEE
    raw, centre = draw_letters(wrap(text, lang), font_path, rng, max_drip)
    h, w = raw.shape
    letters = fingered(raw, rng)
    ys, xs = np.nonzero(letters > 0.5)
    box = (int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max()))
    # where the finger ran dry: thin, broken film
    dry = np.clip(noise((h, w), EM * 0.7, rng) * 1.7 - 0.95, 0.0, 1.0)
    dry = np.clip(dry + 0.25 * np.clip((np.arange(w)[None, :] - box[0]) / max(box[2] - box[0], 1) - 0.6, 0, 1), 0, 1)
    # the first letters were written with a freshly dipped finger
    dry *= np.clip((np.arange(w)[None, :] - box[0]) / max(box[2] - box[0], 1) * 4.0, 0.25, 1.0)
    grain = noise((h, w), EM * 0.018, rng)
    # dry strokes break into streaks along the stroke (bands at the same depth inside it, like ridges)
    depth = blur(letters, EM * 0.03)
    streak = 0.5 + 0.5 * np.sin(depth * 24.0 + noise((h, w), EM * 0.08, rng) * 7.0)
    streak = np.maximum(streak, np.clip(noise((h, w), EM * 0.04, rng) * 2.2 - 1.0, 0.0, 1.0))
    broken = np.clip((streak - dry * 0.65) * 3.0 + 0.5, 0.0, 1.0)
    letters_a = letters * (1.0 - dry * 0.4) * (1.0 - dry + dry * broken)
    dm, dist = drips(letters, rng, max_drip, (box[0], box[2]))
    sm = smears(letters, rng) * (1.0 - letters)
    sp = spatter((h, w), rng, box)
    body = np.maximum(letters_a, np.maximum(dm, sp))
    # dried dark edges, a wet dark core
    shape = np.maximum(letters, np.maximum(dm, sp))
    inner = blur(shape, EM * 0.018)
    edge = np.clip((shape - inner) * 5.0, 0.0, 1.0) * (shape > 0.3) * (0.35 + 0.65 * noise((h, w), EM * 0.12, rng))
    core = np.clip((blur(shape, EM * 0.03) - 0.8) * 5.0, 0.0, 1.0)
    col = FRESH[None, None, :] * np.ones((h, w, 1), np.float32)
    col = col * (1 - dry[..., None] * 0.6) + THIN[None, None, :] * dry[..., None] * 0.6
    col = col * (1 - core[..., None]) + CORE[None, None, :] * core[..., None]
    col = col * (1 - edge[..., None] * 0.7) + DRIED[None, None, :] * edge[..., None] * 0.7
    col *= (0.85 + 0.3 * noise((h, w), EM * 0.1, rng))[..., None]
    # smears under the rest
    a = np.maximum(body, sm)
    smear_only = (sm > body).astype(np.float32)
    col = col * (1 - smear_only[..., None]) + SMEAR[None, None, :] * smear_only[..., None]
    a = np.clip(a * 0.97, 0.0, 1.0)
    rgba = np.dstack([np.clip(col, 0, 1), a])
    # data: when it appears (letters left to right, then the drips run down), how wet, a soft height
    span = max(box[2] - box[0], 1)
    xr = np.clip((np.arange(w)[None, :] - box[0]) / span, 0, 1) * np.ones((h, 1), np.float32)
    t_letters = 0.13 * xr + 0.01 * grain
    t_drip = 0.17 + 0.08 * xr + 0.72 * np.clip(dist, 0, 1)
    when = np.where((dm > 0.05) & (letters < 0.5), t_drip, t_letters)
    when = np.where((sm > body), 0.12 + 0.03 * xr, when)
    when = np.where((sp > 0.05) & (letters < 0.5) & (dm < 0.05), 0.05 + 0.1 * xr, when)
    wet = np.clip(0.55 + 0.45 * core - 0.4 * edge - 0.5 * dry - 0.4 * smear_only, 0.05, 1.0)
    height = blur(a, EM * 0.012)
    data = np.dstack([when, wet, height])
    # cropped to what is drawn, with a little room
    ys2, xs2 = np.nonzero(a > 0.01)
    pad = 6
    c0, c1 = max(int(xs2.min()) - pad, 0), min(int(xs2.max()) + pad + 1, w)
    r0, r1 = max(int(ys2.min()) - pad, 0), min(int(ys2.max()) + pad + 1, h)
    rgba, data = rgba[r0:r1, c0:c1], data[r0:r1, c0:c1]
    name = f"{key}_{lang}"
    Image.fromarray((rgba * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".png"), optimize=True)
    Image.fromarray((np.clip(data, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(OUT, name + "_data.png"), optimize=True)
    return {"w": c1 - c0, "h": r1 - r0, "cx": round(centre[0] - c0, 1), "cy": round(centre[1] - r0, 1), "em": EM,
            "font": os.path.basename(font_path)}


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    s = strings()
    index = {}
    for key, max_drip in KEYS.items():
        for lang in ("ja", "en"):
            text = s[key][lang]
            index[f"{key}_{lang}"] = make(key, lang, text, max_drip)
            print(key, lang, index[f"{key}_{lang}"])
    with open(os.path.join(OUT, "blood_index.json"), "w", encoding="utf-8") as f:
        json.dump(index, f, ensure_ascii=False, indent=1, sort_keys=True)


if __name__ == "__main__":
    main()
