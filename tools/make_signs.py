"""Print the konbini's signs and posters as images (Yoake Mart is made up, so is every design here).

The words come from game/data/text/strings.csv (Japanese column, English column as the small line);
this script only lays them out. Fonts: Noto Sans JP and Klee One (OFL, in game/assets/googlefonts).
Run:  python -I tools/make_signs.py      ->  game/assets/made_here/signs/*.png
"""
import csv
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game", "assets", "made_here", "signs")
NOTO = os.path.join(ROOT, "game", "assets", "googlefonts", "noto_sans_jp", "NotoSansJP-wght.ttf")
KLEE = os.path.join(ROOT, "game", "assets", "googlefonts", "klee_one", "KleeOne-SemiBold.ttf")
YOMOGI = os.path.join(ROOT, "game", "assets", "googlefonts", "yomogi", "Yomogi-Regular.ttf")

TEAL = (31, 112, 104)
NAVY = (22, 34, 64)
WHITE = (250, 250, 246)


def strings() -> dict:
    with open(os.path.join(ROOT, "game", "data", "text", "strings.csv"), encoding="utf-8", newline="") as f:
        return {r["keys"]: r for r in csv.DictReader(f)}


S = strings()


def ja(key: str) -> str:
    return S[key]["ja"]


def en(key: str) -> str:
    return S[key]["en"]


def font(path: str, px: int, weight: int = 0) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(path, px)
    if weight:
        f.set_variation_by_axes([weight])
    return f


def fit_font(draw, text, path, weight, max_w, max_h) -> ImageFont.FreeTypeFont:
    px = max_h
    while px > 8:
        f = font(path, px, weight)
        l, t, r, b = draw.textbbox((0, 0), text, font=f)
        if r - l <= max_w and b - t <= max_h:
            return f
        px -= 2
    return font(path, 8, weight)


def center_text(draw, cx, cy, text, f, fill) -> None:
    l, t, r, b = draw.textbbox((0, 0), text, font=f)
    draw.text((cx - (l + r) / 2, cy - (t + b) / 2), text, font=f, fill=fill)


def split(key: str, parts: list) -> list:
    """Cut the CSV string into poster lines; the lines must add back up to the CSV text."""
    text = ja(key)
    out, i = [], 0
    for n in parts:
        out.append(text[i:i + n])
        i += n
    out.append(text[i:])
    assert "".join(out) == text, key
    return [p for p in out if p]


def save(im: Image.Image, name: str) -> None:
    im.save(os.path.join(OUT, name + ".png"), optimize=True)
    print(name, im.size)


def store_sign() -> None:
    w, h = 4096, 164
    im = Image.new("RGB", (w, h), TEAL)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, w - 1, 7), fill=(18, 80, 74))
    d.rectangle((0, h - 8, w - 1, h - 1), fill=(18, 80, 74))
    f = fit_font(d, ja("store_sign"), NOTO, 800, 900, 104)
    l, t, r, b = d.textbbox((0, 0), ja("store_sign"), font=f)
    tw = r - l
    sun = 120
    gx = (w - (sun + 34 + tw)) // 2
    # the mark: a dawn sun rising over a line
    cy = h // 2 + 14
    d.ellipse((gx, cy - sun // 2, gx + sun, cy + sun // 2), fill=(240, 140, 40))
    d.rectangle((gx - 6, cy + 4, gx + sun + 6, cy + sun // 2 + 4), fill=TEAL)
    d.rectangle((gx - 6, cy + 12, gx + sun + 6, cy + 20), fill=WHITE)
    center_text(d, gx + sun + 34 + tw / 2, h / 2, ja("store_sign"), f, WHITE)
    # the opening hours plate at the right-hand end
    bx = w - 330
    d.rounded_rectangle((bx, 26, bx + 250, h - 26), 10, fill=WHITE)
    center_text(d, bx + 125, h / 2, "24H", font(NOTO, 86, 900), TEAL)
    save(im, "store_sign")


HANG = {"shop_sign_drinks": (30, 110, 190), "shop_sign_noodles": (210, 70, 40), "shop_sign_bento": (40, 140, 70),
        "shop_sign_snacks": (235, 140, 30), "shop_sign_daily": (120, 80, 160)}


def hanging(key: str) -> None:
    w, h = 768, 224
    col = HANG[key]
    im = Image.new("RGB", (w, h), WHITE)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, w - 1, 30), fill=col)
    d.rectangle((0, 0, w - 1, h - 1), outline=(150, 152, 150), width=4)
    f = fit_font(d, ja(key), NOTO, 800, w - 90, 112)
    center_text(d, w / 2, 108, ja(key), f, NAVY)
    center_text(d, w / 2, 187, en(key).upper(), font(NOTO, 30, 500), (110, 114, 120))
    save(im, "hang_" + key.removeprefix("shop_sign_"))


def poster(name: str, bg, lines: list, small: str, small_col, border=None) -> None:
    """lines: (text, colour, font path, weight, max height)"""
    w, h = 480, 680
    im = Image.new("RGB", (w, h), bg)
    d = ImageDraw.Draw(im)
    if border:
        d.rectangle((14, 14, w - 15, h - 15), outline=border, width=10)
    total = sum(ln[4] for ln in lines) + 26 * (len(lines) - 1)
    y = (h - 70 - total) / 2 + 10
    for text, colour, path, weight, mh in lines:
        f = fit_font(d, text, path, weight, w - 80, mh)
        center_text(d, w / 2, y + mh / 2, text, f, colour)
        y += mh + 26
    center_text(d, w / 2, h - 62, small, font(NOTO, 30, 600), small_col)
    save(im, name)


def posters() -> None:
    a = split("shop_poster_24h", [4])  # 24時間 / 営業
    poster("poster_24h", (200, 30, 36), [(a[0], WHITE, NOTO, 900, 150), (a[1], WHITE, NOTO, 900, 150)],
           en("shop_poster_24h").upper(), (255, 215, 200))
    b = split("shop_poster_onigiri", [4, 4])  # おにぎり / 100円 / セール
    poster("poster_onigiri", WHITE, [(b[0], NAVY, NOTO, 800, 104), (b[1], (205, 30, 30), NOTO, 900, 150), (b[2], NAVY, NOTO, 800, 96)],
           en("shop_poster_onigiri").upper(), (90, 95, 110), border=(30, 90, 170))
    c = split("shop_poster_oden", [3])  # おでん / 始めました
    poster("poster_oden", (250, 214, 60), [(c[0], (170, 30, 20), KLEE, 0, 170), (c[1], (40, 30, 20), KLEE, 0, 96)],
           en("shop_poster_oden").upper(), (120, 80, 20), border=(170, 30, 20))
    e = split("shop_poster_atm", [3])  # ATM / あります
    poster("poster_atm", (24, 120, 70), [(e[0], WHITE, NOTO, 900, 170), (e[1], WHITE, NOTO, 800, 110)],
           en("shop_poster_atm").upper(), (200, 240, 215))


def plate(key: str, name: str, size: tuple, colour) -> None:
    w, h = size
    im = Image.new("RGB", (w, h), WHITE)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, w - 1, h - 1), outline=(120, 120, 118), width=5)
    f = fit_font(d, ja(key), NOTO, 800, w - 50, int(h * 0.52))
    center_text(d, w / 2, h * 0.4, ja(key), f, colour)
    center_text(d, w / 2, h * 0.82, en(key).upper(), font(NOTO, int(h * 0.16), 600), (90, 90, 90))
    save(im, name)


def old_notice() -> None:
    """The Lost Property door's sign: an old sheet of paper, yellowed, water-stained, written by hand in marker
    long ago and faded, the tape at the top corners gone brown."""
    import random
    from PIL import ImageFilter
    rnd = random.Random(7)
    w, h = 520, 380
    im = Image.new("RGB", (w, h), (196, 178, 132))
    px = im.load()
    for y in range(h):  # uneven yellowing, darker towards the edges
        for x in range(w):
            e = min(x, y, w - 1 - x, h - 1 - y) / 60.0
            k = 0.78 + 0.22 * min(e, 1.0) + rnd.uniform(-0.035, 0.035)
            r, g, b = px[x, y]
            px[x, y] = (int(r * k), int(g * k), int(b * k * 0.97))
    stains = Image.new("L", (w, h), 0)
    sd = ImageDraw.Draw(stains)
    for _ in range(7):  # water rings and blotches
        cx, cy, rr = rnd.randint(0, w), rnd.randint(0, h), rnd.randint(25, 90)
        sd.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), outline=rnd.randint(70, 140), width=rnd.randint(3, 8))
        sd.ellipse((cx - rr * 0.6, cy - rr * 0.6, cx + rr * 0.6, cy + rr * 0.6), fill=rnd.randint(20, 60))
    sd.rectangle((0, h - 70, w, h), fill=50)  # damp along the bottom
    stains = stains.filter(ImageFilter.GaussianBlur(6))
    im = Image.composite(Image.new("RGB", (w, h), (120, 92, 50)), im, stains)
    d = ImageDraw.Draw(im)
    for x0 in (14, w - 104):  # old tape, gone brown
        d.rectangle((x0, -6, x0 + 90, 30), fill=(150, 120, 70))
    ink = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    idr = ImageDraw.Draw(ink)
    f = fit_font(idr, ja("lost_property_sign"), YOMOGI, 0, w - 90, 170)
    l, t, r, b = idr.textbbox((0, 0), ja("lost_property_sign"), font=f)
    idr.text(((w - (l + r)) / 2, 175 - (t + b) / 2), ja("lost_property_sign"), font=f, fill=(30, 22, 20, 215))
    ink = ink.rotate(-2.5, resample=Image.BICUBIC, center=(w / 2, h / 2))
    a = ink.split()[3].point(lambda v: int(v * rnd.uniform(0.75, 1.0)))  # faded, uneven marker
    ink.putalpha(Image.composite(a, a.point(lambda v: v // 2), stains.point(lambda v: 255 - v)))
    im.paste(ink, (0, 0), ink)
    # torn bottom-right corner: paint it see-through grey-dark like the door behind
    d = ImageDraw.Draw(im)
    d.polygon([(w, h - 60), (w, h), (w - 75, h)], fill=(58, 50, 44))
    save(im, "notice_lost_property")


def main() -> int:
    os.makedirs(OUT, exist_ok=True)
    store_sign()
    for k in HANG:
        hanging(k)
    posters()
    plate("staff_only_sign", "plate_staff_only", (640, 150), (200, 30, 30))
    plate("staff_room_sign", "plate_office", (400, 150), NAVY)
    old_notice()
    # the white back of a poster taped to glass, a little of the print showing through
    back = Image.open(os.path.join(OUT, "poster_24h.png")).transpose(Image.FLIP_LEFT_RIGHT)
    save(Image.blend(Image.new("RGB", back.size, (236, 234, 226)), back, 0.06).resize((120, 170)), "poster_back")
    return 0


if __name__ == "__main__":
    sys.exit(main())
