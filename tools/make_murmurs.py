"""Makes the wordless murmur clips characters "speak" with while their subtitle is up.

No recordings and no AI voice model: each clip is built from sound maths (a buzzing "voice box"
tone shaped by mouth resonances, plus breath noise), mumbled and muffled so no words come out.
Every character gets their own pitch, mouth size, breathiness and pace. The user allowed us to
make a voice ourselves (22 Dec 2026) after turning down text-to-speech.

Usage:  python tools/make_murmurs.py      (writes game/assets/made_here/murmurs/<voice>/*.wav)
Same seed, same files: running it again changes nothing unless this script changes.
"""

from __future__ import annotations

import wave
from pathlib import Path

import numpy as np

SR = 22050
OUT = Path(__file__).resolve().parent.parent / "game" / "assets" / "made_here" / "murmurs"

# Mumbled vowel shapes (formant frequencies F1..F4 in Hz, for an adult man's mouth).
VOWELS = {
    "uh": (520, 1250, 2450, 3400),
    "o": (460, 850, 2500, 3300),
    "u": (330, 950, 2250, 3200),
    "a": (680, 1150, 2500, 3400),
    "e": (450, 1700, 2450, 3300),
    "m": (260, 1050, 2200, 3100),  # lips closed: hum
}
BANDWIDTH = (90.0, 120.0, 180.0, 260.0)

# Who sounds how.
#   f0: speaking pitch (Hz)      mouth: formant scale (bigger number = smaller mouth)
#   breath: share of breath noise   pace: syllables faster (>1) or slower (<1)
#   lowpass: muffling (Hz)   band: phone line (low, high) or None   creak: crackly old voice 0..1
VOICES = {
    "sasaki": dict(f0=118.0, mouth=1.0, breath=0.10, pace=1.0, lowpass=2600.0, band=None, creak=0.0, seed=11),
    "customer_m": dict(f0=98.0, mouth=0.97, breath=0.12, pace=0.85, lowpass=2200.0, band=None, creak=0.05, seed=23),
    "customer_f": dict(f0=212.0, mouth=1.15, breath=0.20, pace=1.05, lowpass=3000.0, band=None, creak=0.0, seed=37),
    "kuroda": dict(f0=108.0, mouth=1.0, breath=0.05, pace=1.1, lowpass=3200.0, band=(380.0, 3000.0), creak=0.0, seed=41),
    "sonoda": dict(f0=172.0, mouth=1.1, breath=0.55, pace=0.62, lowpass=2600.0, band=None, creak=0.75, seed=53),
}
MUMBLES = 8  # phrase clips per voice
HUMS = 3     # short "hm" / "mm" clips per voice


def smooth_steps(times: np.ndarray, knots: list[float], values: np.ndarray) -> np.ndarray:
    """Cosine glide between values held at knot times (one row per knot)."""
    out = np.zeros((times.size, values.shape[1]))
    for i in range(len(knots) - 1):
        a, b = knots[i], knots[i + 1]
        sel = (times >= a) & (times < b)
        u = (times[sel] - a) / max(b - a, 1e-6)
        w = 0.5 - 0.5 * np.cos(np.pi * u)
        out[sel] = values[i] * (1 - w)[:, None] + values[i + 1] * w[:, None]
    out[times >= knots[-1]] = values[-1]
    return out


def resonance(f: np.ndarray, centre: np.ndarray, bw: float) -> np.ndarray:
    """Gain of one mouth resonance at frequency f (1.0 at 0 Hz, peaks at the centre)."""
    c2 = centre * centre
    return c2 / np.sqrt((c2 - f * f) ** 2 + (bw * f) ** 2 + 1e-9)


def voiced(f0: np.ndarray, formants: np.ndarray, rng: np.random.Generator) -> np.ndarray:
    """Voice-box buzz shaped by the mouth, built harmonic by harmonic (no aliasing)."""
    phase = 2 * np.pi * np.cumsum(f0) / SR
    out = np.zeros(f0.size)
    kmax = int(5500 / max(float(f0.min()), 50.0))
    for k in range(1, kmax + 1):
        fk = k * f0
        gain = (1.0 / k ** 1.1) * np.where(fk < SR * 0.45, 1.0, 0.0)
        for j in range(formants.shape[1]):
            gain = gain * np.minimum(resonance(fk, formants[:, j], BANDWIDTH[j]), 12.0)
        out += gain * np.sin(k * phase + rng.uniform(0, 2 * np.pi))
    return out


def shaped_noise(n: int, formants: np.ndarray, rng: np.random.Generator) -> np.ndarray:
    """Breath: white noise passed through the same moving mouth shape (frame by frame)."""
    hop, size = 256, 1024
    noise = rng.standard_normal(n + size)
    win = np.hanning(size)
    out = np.zeros(n + size)
    freqs = np.fft.rfftfreq(size, 1 / SR)
    for start in range(0, n, hop):
        idx = min(start + size // 2, n - 1)
        spec = np.fft.rfft(noise[start:start + size] * win)
        gain = np.ones_like(freqs)
        for j in range(formants.shape[1]):
            gain *= np.minimum(resonance(freqs, np.full_like(freqs, formants[idx, j]), BANDWIDTH[j] * 1.6), 10.0)
        out[start:start + size] += np.fft.irfft(spec * gain, size) * win
    return out[:n] * 0.5


def spectral_shape(x: np.ndarray, lowpass: float, band: tuple[float, float] | None) -> np.ndarray:
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(x.size, 1 / SR)
    g = 1.0 / np.sqrt(1.0 + (f / lowpass) ** 6)
    if band is not None:
        lo, hi = band
        g *= 1.0 / np.sqrt(1.0 + (lo / np.maximum(f, 1.0)) ** 8) / np.sqrt(1.0 + (f / hi) ** 8)
    return np.fft.irfft(spec * g, x.size)


def small_room(x: np.ndarray, rng: np.random.Generator, mix: float = 0.14) -> np.ndarray:
    n = int(0.28 * SR)
    t = np.arange(n) / SR
    ir = rng.standard_normal(n) * np.exp(-t / 0.07)
    ir[0] = 0.0
    wet = np.fft.irfft(np.fft.rfft(x, x.size + n) * np.fft.rfft(ir, x.size + n), x.size + n)[: x.size]
    wet /= max(np.abs(wet).max(), 1e-9)
    return x + mix * wet * np.abs(x).max()


def phrase(v: dict, rng: np.random.Generator, hum: bool) -> np.ndarray:
    # the syllables: mouth shapes held at knot times
    if hum:
        names = ["m", "m", "m"] if rng.random() < 0.5 else ["uh", "m", "m"]
        lengths = [rng.uniform(0.12, 0.2), rng.uniform(0.18, 0.35), rng.uniform(0.12, 0.2)]
    else:
        count = int(rng.integers(3, 8))
        names = [str(rng.choice(["uh", "o", "u", "a", "e", "uh", "m"])) for _ in range(count)]
        lengths = [rng.uniform(0.09, 0.2) / v["pace"] for _ in range(count)]
    knots = [0.0]
    for length in lengths:
        knots.append(knots[-1] + length)
    total = knots[-1] + 0.12
    n = int(total * SR)
    t = np.arange(n) / SR
    shapes = np.array([VOWELS[nm] for nm in names] + [VOWELS[names[-1]]], dtype=float) * v["mouth"]
    formants = smooth_steps(t, [k + 0.5 * (lengths[i] if i < len(lengths) else 0.0) for i, k in enumerate(knots)], shapes)

    # pitch: a slow fall over the phrase, a little rise and fall per syllable, tiny wobble
    base = v["f0"] * (1.0 + 0.08 * rng.standard_normal())
    fall = 1.0 + 0.10 * (1.0 - t / total) - 0.05
    if hum:
        fall = 1.0 + 0.12 * np.sin(np.pi * t / total) - 0.04 * t / total
    syll = np.ones(n)
    for i in range(len(lengths)):
        sel = (t >= knots[i]) & (t < knots[i + 1])
        u = (t[sel] - knots[i]) / lengths[i]
        syll[sel] = 1.0 + rng.uniform(-0.04, 0.06) * np.sin(np.pi * u)
    wobble = np.cumsum(rng.standard_normal(n)) / np.sqrt(SR) * 0.004
    f0 = base * fall * syll * (1.0 + wobble)

    # loudness: each syllable swells and dips smoothly into the next (the dips stand in for consonants)
    lk: list[float] = [0.0]
    lv: list[float] = [0.0]
    for i, length in enumerate(lengths):
        lk.append(knots[i] + 0.5 * length)
        lv.append(1.0)
        if i < len(lengths) - 1:
            lk.append(knots[i + 1])
            lv.append(0.75 if names[i + 1] == "m" else float(rng.uniform(0.15, 0.6)))
    lk.append(knots[-1])
    lv.append(0.0)
    env = smooth_steps(t, lk, np.array(lv)[:, None])[:, 0]

    voice = voiced(f0, formants, rng)
    voice /= max(np.abs(voice).max(), 1e-9)
    if v["creak"] > 0.0:
        # an old, crackly voice: the buzz comes in irregular bursts at a low rate
        rate = rng.uniform(34.0, 52.0)
        jitter = np.cumsum(1.0 + 0.45 * rng.standard_normal(n)) * rate / SR
        crack = 0.5 + 0.5 * np.cos(2 * np.pi * jitter)
        voice *= (1.0 - v["creak"]) + v["creak"] * crack ** 3 * 1.6
    breath = shaped_noise(n, formants, rng)
    breath /= max(np.abs(breath).max(), 1e-9)
    x = (1.0 - v["breath"]) * voice + v["breath"] * breath * 1.3
    x *= env
    x = spectral_shape(x, v["lowpass"], v["band"])
    if v["band"] is not None:
        x = np.tanh(x / max(np.abs(x).max(), 1e-9) * 1.6)  # a cheap phone speaker
        x += spectral_shape(0.004 * rng.standard_normal(n), v["lowpass"], v["band"]) * np.minimum(env * 4.0, 1.0)
    x = small_room(x, rng)
    fade = int(0.012 * SR)
    x[:fade] *= np.linspace(0.0, 1.0, fade)
    x[-fade:] *= np.linspace(1.0, 0.0, fade)
    return x / max(np.abs(x).max(), 1e-9) * 0.7


def write_wav(path: Path, x: np.ndarray) -> None:
    pcm = (np.clip(x, -1.0, 1.0) * 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def main() -> None:
    for name, v in VOICES.items():
        rng = np.random.default_rng(v["seed"])
        folder = OUT / name
        folder.mkdir(parents=True, exist_ok=True)
        for i in range(MUMBLES):
            write_wav(folder / f"{name}_mumble_{i:02d}.wav", phrase(v, rng, hum=False))
        for i in range(HUMS):
            write_wav(folder / f"{name}_hum_{i:02d}.wav", phrase(v, rng, hum=True))
        print(f"{name}: {MUMBLES} mumbles, {HUMS} hums -> {folder}")


# Hachishaku-sama (the shrine dream): not speech, one low syllable "po" said over and over, slow and flat.
# A lip pop (a click of breath noise after a short silence) and a short round "o" from a deep, wide voice.
PO_VOICE = dict(f0=92.0, mouth=0.9, breath=0.18, lowpass=1900.0, seed=67)
PO_CLIPS = [  # (count, gap between them in seconds, pitch factor)
    (3, 0.55, 1.0), (3, 0.62, 0.96), (4, 0.5, 1.02), (2, 0.7, 0.94), (1, 0.0, 1.0), (5, 0.45, 0.98),
]


def po_syllable(v: dict, rng: np.random.Generator, pitch: float) -> np.ndarray:
    length = rng.uniform(0.2, 0.26)
    n = int((0.05 + length) * SR)
    t = np.arange(n) / SR
    start = int(0.05 * SR)  # lips closed: silence, then the pop
    out = np.zeros(n)
    pop = int(0.012 * SR)
    out[start:start + pop] = rng.standard_normal(pop) * np.exp(-np.arange(pop) / (0.003 * SR)) * 0.6
    m = n - start
    tt = t[:m]
    f0 = v["f0"] * pitch * (1.05 - 0.12 * tt / length) * (1.0 + 0.004 * rng.standard_normal())
    formants = np.tile(np.array(VOWELS["o"], dtype=float) * v["mouth"], (m, 1))
    voice = voiced(f0, formants, rng)
    voice /= max(np.abs(voice).max(), 1e-9)
    breath = shaped_noise(m, formants, rng)
    breath /= max(np.abs(breath).max(), 1e-9)
    env = np.minimum(tt / 0.018, 1.0) * np.exp(-tt / (length * 0.55))
    out[start:] += ((1.0 - v["breath"]) * voice + v["breath"] * breath) * env
    return out


def po_clip(v: dict, rng: np.random.Generator, count: int, gap: float, pitch: float) -> np.ndarray:
    parts = []
    for i in range(count):
        parts.append(po_syllable(v, rng, pitch * (1.0 + rng.uniform(-0.015, 0.015))))
        if i < count - 1:
            parts.append(np.zeros(int(gap * rng.uniform(0.9, 1.1) * SR)))
    parts.append(np.zeros(int(0.35 * SR)))
    x = np.concatenate(parts)
    x = spectral_shape(x, v["lowpass"], None)
    x = small_room(x, rng, mix=0.3)
    fade = int(0.012 * SR)
    x[-fade:] *= np.linspace(1.0, 0.0, fade)
    return x / max(np.abs(x).max(), 1e-9) * 0.7


def make_po() -> None:
    rng = np.random.default_rng(PO_VOICE["seed"])
    folder = OUT / "hachishaku"
    folder.mkdir(parents=True, exist_ok=True)
    for i, (count, gap, pitch) in enumerate(PO_CLIPS):
        write_wav(folder / f"hachishaku_po_{i:02d}.wav", po_clip(PO_VOICE, rng, count, gap, pitch))
    print(f"hachishaku: {len(PO_CLIPS)} po clips -> {folder}")


if __name__ == "__main__":
    main()
    make_po()
