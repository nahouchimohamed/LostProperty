"""Voice studio: a small page for recording the game's spoken lines yourself.

Run  tools\\voice_studio.cmd  (or  python -I tools/voice_studio.py)  and the page opens in your browser at
http://127.0.0.1:8765. Every take is saved straight into game/assets/made_here/voice/<line key>.wav, which the game
plays the next time that line comes up. The old take is kept in _inbox/voice_backup/ first.

Only listens on this computer (127.0.0.1). Python standard library only.
"""
import csv
import glob
import json
import os
import re
import shutil
import sys
import time
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAGE = os.path.join(ROOT, "tools", "voice_studio", "index.html")
VOICE = os.path.join(ROOT, "game", "assets", "made_here", "voice")
BACKUP = os.path.join(ROOT, "_inbox", "voice_backup")
STRINGS = os.path.join(ROOT, "game", "data", "text", "strings.csv")
FURIGANA = os.path.join(ROOT, "game", "data", "text", "furigana.txt")
PORT = 8765
KEY_RE = re.compile(r"^[a-z0-9_]+$")
RUBY_RE = re.compile(r"([\u4e00-\u9fff\u3005\u3006\u30f6]+)\[([^\]]+)\]")
LINE_SCRIPT = "res://addons/jhorror_core/dialogue/dialogue_line.gd"
STYLES = {1: "speech", 2: "phone"}
# story order of the files the lines live in; anything else comes after
ORDER = ["beat_store_hello", "beat_kuroda_walk", "beat_clock_explain", "beat_handover1", "beat_handover2",
         "beat_handover3", "beat_sonoda_lines", "beat_cust1_hello", "choice_cust1", "choice_cust1b", "beat_cust1_bye",
         "beat_cust2_hello", "choice_cust2", "choice_cust2b", "beat_cust2_bye"]


def read_csv(path: str) -> dict:
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8", newline="") as f:
        return {r["keys"]: r for r in csv.DictReader(f)}


def scan_lines() -> list:
    """Every spoken (speech or phone) dialogue line in the game's .tres/.tscn files, in story order."""
    found = {}
    files = glob.glob(os.path.join(ROOT, "game", "**", "*.tres"), recursive=True) + \
        glob.glob(os.path.join(ROOT, "game", "**", "*.tscn"), recursive=True)
    for path in files:
        with open(path, encoding="utf-8", errors="replace") as f:
            text = f.read()
        ids = re.findall(r'\[ext_resource type="Script"[^\]]*path="%s"[^\]]*id="([^"]+)"\]' % re.escape(LINE_SCRIPT), text)
        if not ids:
            continue
        stem = os.path.splitext(os.path.basename(path))[0]
        n = 0
        for block in re.split(r"\n(?=\[)", text):
            if not any('script = ExtResource("%s")' % i in block for i in ids):
                continue
            m_style = re.search(r"\nstyle = (\d)", block)
            style = int(m_style.group(1)) if m_style else 0
            m_key = re.search(r'\ntext_key = &"([^"]*)"', block)
            m_spk = re.search(r'\nspeaker_key = &"([^"]*)"', block)
            m_dur = re.search(r"\nduration = ([\d.]+)", block)
            if style not in STYLES or not m_key or m_key.group(1) in found:
                continue
            found[m_key.group(1)] = {"key": m_key.group(1), "speaker": m_spk.group(1) if m_spk else "", "style": STYLES[style],
                                     "duration": float(m_dur.group(1)) if m_dur else 3.5, "file": stem, "n": n}
            n += 1
    strings, ruby = read_csv(STRINGS), read_csv(FURIGANA)
    out = []
    for ln in found.values():
        row = strings.get(ln["key"])
        if row is None:
            continue  # a line with no text in strings.csv is not used in the game
        ja = row.get("ja", "")
        r = ruby.get(ln["key"], {}).get("ruby", "")
        ln.update({"ja": ja, "en": row.get("en", ""), "speaker_en": strings.get(ln["speaker"], {}).get("en", ""),
                   "speaker_ja": strings.get(ln["speaker"], {}).get("ja", ""),
                   "ruby": r if r and RUBY_RE.sub(r"\1", r) == ja else "", "ruby_stale": bool(r) and RUBY_RE.sub(r"\1", r) != ja,
                   "recorded": os.path.exists(os.path.join(VOICE, ln["key"] + ".wav"))})
        out.append(ln)
    out.sort(key=lambda l: (ORDER.index(l["file"]) if l["file"] in ORDER else len(ORDER), l["file"], l["n"]))
    return out


class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):  # quiet
        pass

    def _send(self, code: int, body: bytes, ctype: str) -> None:
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def _json(self, obj, code: int = 200) -> None:
        self._send(code, json.dumps(obj, ensure_ascii=False).encode("utf-8"), "application/json; charset=utf-8")

    def _key(self, keys: set):
        k = parse_qs(urlparse(self.path).query).get("key", [""])[0]
        return k if KEY_RE.match(k) and k in keys else None

    def do_GET(self) -> None:
        url = urlparse(self.path)
        if url.path in ("/", "/index.html"):
            with open(PAGE, "rb") as f:
                self._send(200, f.read(), "text/html; charset=utf-8")
        elif url.path == "/api/lines":
            self._json(scan_lines())
        elif url.path.startswith("/voice/") and url.path.endswith(".wav"):
            k = url.path[len("/voice/"):-4]
            p = os.path.join(VOICE, k + ".wav")
            if KEY_RE.match(k) and os.path.exists(p):
                with open(p, "rb") as f:
                    self._send(200, f.read(), "audio/wav")
            else:
                self._send(404, b"no take", "text/plain")
        else:
            self._send(404, b"not found", "text/plain")

    def _backup(self, key: str) -> None:
        p = os.path.join(VOICE, key + ".wav")
        if os.path.exists(p):
            os.makedirs(BACKUP, exist_ok=True)
            shutil.copy2(p, os.path.join(BACKUP, "%s_%s.wav" % (key, time.strftime("%Y%m%d-%H%M%S"))))

    def do_POST(self) -> None:
        url = urlparse(self.path)
        keys = {l["key"] for l in scan_lines()}
        key = self._key(keys)
        if key is None:
            return self._json({"error": "unknown line"}, 400)
        if url.path == "/api/save":
            n = int(self.headers.get("Content-Length", "0"))
            if n <= 44 or n > 30 * 1024 * 1024:
                return self._json({"error": "bad size"}, 400)
            data = self.rfile.read(n)
            if data[:4] != b"RIFF" or data[8:12] != b"WAVE":
                return self._json({"error": "not a WAV file"}, 400)
            os.makedirs(VOICE, exist_ok=True)
            self._backup(key)
            tmp = os.path.join(VOICE, key + ".wav.part")
            with open(tmp, "wb") as f:
                f.write(data)
            os.replace(tmp, os.path.join(VOICE, key + ".wav"))
            # a stale import of an older take would shadow nothing (the raw file is read first), but drop it
            # so Godot re-imports the new one next time
            for old in glob.glob(os.path.join(ROOT, ".godot", "imported", key + ".wav-*")):
                os.remove(old)
            return self._json({"ok": True})
        if url.path == "/api/delete":
            self._backup(key)
            for ext in (".wav", ".wav.import"):
                p = os.path.join(VOICE, key + ext)
                if os.path.exists(p):
                    os.remove(p)
            return self._json({"ok": True})
        self._json({"error": "not found"}, 404)


def main() -> int:
    os.makedirs(VOICE, exist_ok=True)
    srv = ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    url = "http://127.0.0.1:%d/" % PORT
    print("Voice studio running at", url, "- close this window to stop it.")
    if "--no-browser" not in sys.argv:
        webbrowser.open(url)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
