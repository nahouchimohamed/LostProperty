"""Story editor: a page that shows the whole story, night by night, and lets you change it.

Run  tools\\story_editor.cmd  (or  python -I tools/story_editor.py)  and the page opens in your browser at
http://127.0.0.1:8766.

What it shows: every story moment (beat) in each night, in the order they happen, with who says what, the choices
the player gets, what each person answers, and whether a choice changes anything later or is only flavour.

What you can change:
  * Words. Saved straight into game/data/text/strings.csv, so the game uses them next time it runs.
    Changing the English marks the Japanese as needing an update; every change is also logged as a draft so
    Claude can check whether the story still fits.
  * Drafts: notes, new choices, new lines, things to remove, whole new scenes. Saved in docs/story_drafts.json.
    These are requests: tell Claude "I changed the story" and the drafts get built into the game and marked done.

Reads the game's .tres/.tscn/.gd files, so it always shows the game as it is now. Only listens on this computer.
Python standard library only.
"""
import csv
import glob
import io
import json
import os
import re
import sys
import time
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAGE = os.path.join(ROOT, "tools", "story_editor", "index.html")
STRINGS = os.path.join(ROOT, "game", "data", "text", "strings.csv")
DRAFTS = os.path.join(ROOT, "docs", "story_drafts.json")
VOICE = os.path.join(ROOT, "game", "assets", "made_here", "voice")
PORT = 8766
KEY_RE = re.compile(r"^[a-z0-9_]+$")
REVIEW = "needs_native_review"
STALE = "needs_translation_update"  # English changed in the story editor; the Japanese has not caught up yet

SCRIPTS = {
    "story_beat.gd": "beat", "choice.gd": "choice", "choice_option.gd": "option", "dialogue_line.gd": "line",
}
STYLE_NAMES = {0: "thought", 1: "speech", 2: "phone"}
SCENES = {"apartment.tscn": "home", "night_walk.tscn": "shift"}
# beats whose night is decided in game code, not by their flags
NIGHT_HINTS = {"alone": "1", "kuroda_walk": "1", "vending": "1",
               "cust1_bye": "every night from 1", "cust2_bye": "every night from 1"}


# --- reading Godot text resources --------------------------------------------------------------

def _value(v: str):
    v = v.strip()
    if v.startswith("PackedStringArray("):
        return re.findall(r'"((?:[^"\\]|\\.)*)"', v)
    if v.startswith("Array["):
        v = v[v.index("](") + 2:] if "](" in v else v  # skip the typed-array label, e.g. Array[ExtResource("1")]
        return [("sub", m) if t == "SubResource" else ("ext", m)
                for t, m in re.findall(r'(SubResource|ExtResource)\("([^"]+)"\)', v)]
    m = re.match(r'^(SubResource|ExtResource)\("([^"]+)"\)$', v)
    if m:
        return ("sub" if m.group(1) == "SubResource" else "ext", m.group(2))
    m = re.match(r'^&?"((?:[^"\\]|\\.)*)"$', v)
    if m:
        return m.group(1)
    try:
        return float(v) if "." in v else int(v)
    except ValueError:
        return v


def parse_tres(path: str) -> dict:
    """{'ext': {id: (path, script_kind)}, 'sub': {id: props}, 'main': props}."""
    with open(path, encoding="utf-8", errors="replace") as f:
        text = f.read()
    ext, subs, main = {}, {}, None
    cur = None
    for line in text.splitlines():
        if line.startswith("["):
            cur = None
            m = re.match(r'\[ext_resource [^\]]*path="([^"]+)"[^\]]*id="([^"]+)"', line)
            if m:
                ext[m.group(2)] = m.group(1)
                continue
            m = re.match(r'\[sub_resource [^\]]*id="([^"]+)"', line)
            if m:
                cur = subs.setdefault(m.group(1), {})
                continue
            if line.startswith("[resource]"):
                main = cur = {}
            continue
        if cur is not None and " = " in line:
            k, v = line.split(" = ", 1)
            cur[k] = _value(v)
    return {"ext": ext, "sub": subs, "main": main or {}}


def _kind(doc: dict, props: dict) -> str:
    s = props.get("script")
    if isinstance(s, tuple) and s[0] == "ext":
        return SCRIPTS.get(os.path.basename(doc["ext"].get(s[1], "")), "")
    return ""


def res_path(p: str) -> str:
    return os.path.join(ROOT, p[len("res://"):]) if p.startswith("res://") else p


# --- building the story model --------------------------------------------------------------------

class Model:
    def __init__(self) -> None:
        self.strings = read_strings()
        self.beats, self.choices = {}, {}   # by res path
        self.flag_setters = {}              # flag -> [where]
        self.flag_readers = {}              # flag -> [where]
        self.code_flags = {}                # flag -> [script file] read or set by game code
        self.scene_of = {}                  # beat path -> "home"/"shift"
        self.scene_index = {}               # beat path -> position in its scene's list (roughly story order)
        self.covered = set()                # text keys shown in beats/choices
        self._scan()

    def _line(self, props: dict) -> dict:
        key = props.get("text_key", "")
        self.covered.add(key)
        return {"key": key, "style": STYLE_NAMES.get(props.get("style", 0), "thought"),
                "speaker": props.get("speaker_key", ""), "duration": props.get("duration", 3.5)}

    def _lines(self, doc: dict, refs, path: str) -> list:
        out = []
        for ref in refs or []:
            props = doc["sub"].get(ref[1]) if ref[0] == "sub" else None
            if props is None and ref[0] == "ext":
                p = res_path(doc["ext"].get(ref[1], ""))
                if os.path.exists(p):
                    props = parse_tres(p)["main"]
            if props:
                out.append(self._line(props))
        return out

    def _choice(self, doc: dict, props: dict, path: str, cid: str) -> dict:
        opts = []
        for i, ref in enumerate(props.get("options", []) or []):
            o = doc["sub"].get(ref[1], {})
            nxt = o.get("next")
            next_path = ""
            if isinstance(nxt, tuple):
                next_path = doc["ext"].get(nxt[1], "") if nxt[0] == "ext" else "%s::%s" % (path, nxt[1])
                if nxt[0] == "sub":
                    self._add_choice(doc, doc["sub"].get(nxt[1], {}), next_path)
            self.covered.add(o.get("text_key", ""))
            flags = o.get("set_flags", []) or []
            where = "choice %s, answer %d" % (cid, i + 1)
            for fl in flags:
                self.flag_setters.setdefault(fl, []).append(where)
            opts.append({"key": o.get("text_key", ""), "flags": flags, "lines": self._lines(doc, o.get("lines"), path),
                         "next": next_path})
        for fl in props.get("end_flags", []) or []:
            self.flag_setters.setdefault(fl, []).append("choice %s (when it ends)" % cid)
        return {"id": cid, "path": path, "options": opts, "end_flags": props.get("end_flags", []) or [],
                "timeout": props.get("timeout_seconds", 0.0)}

    def _add_choice(self, doc: dict, props: dict, path: str) -> None:
        if path in self.choices:
            return
        self.choices[path] = None  # guard against loops
        self.choices[path] = self._choice(doc, props, path, props.get("id", "") or os.path.basename(path))

    def _scan(self) -> None:
        files = glob.glob(os.path.join(ROOT, "game", "**", "*.tres"), recursive=True)
        docs = {}
        for f in files:
            doc = parse_tres(f)
            k = _kind(doc, doc["main"])
            if k in ("beat", "choice"):
                docs["res://" + os.path.relpath(f, ROOT).replace("\\", "/")] = (k, doc)
        for path, (k, doc) in docs.items():
            if k == "choice":
                self._add_choice(doc, doc["main"], path)
        for path, (k, doc) in docs.items():
            if k != "beat":
                continue
            m = doc["main"]
            bid = m.get("id", "")
            ch = m.get("choice")
            choice_path = ""
            if isinstance(ch, tuple):
                choice_path = doc["ext"].get(ch[1], "") if ch[0] == "ext" else "%s::%s" % (path, ch[1])
                if ch[0] == "sub":
                    self._add_choice(doc, doc["sub"].get(ch[1], {}), choice_path)
            beat = {"id": bid, "path": path, "file": os.path.basename(path)[:-5],
                    "require": m.get("require_flags", []) or [], "forbid": m.get("forbid_flags", []) or [],
                    "event": m.get("trigger_event", ""), "delay": m.get("delay_seconds", 0.0),
                    "lines": self._lines(doc, m.get("lines"), path), "set": m.get("set_flags", []) or [],
                    "emit": m.get("emit_events", []) or [], "choice": choice_path}
            self.beats[path] = beat
            for fl in beat["set"] + ["beat:" + bid]:
                self.flag_setters.setdefault(fl, []).append("beat " + bid)
            for fl in beat["require"] + beat["forbid"]:
                self.flag_readers.setdefault(fl, []).append(bid)
        # other data files that set or need flags (chores, interactables): count them as setters/readers
        for f in files + glob.glob(os.path.join(ROOT, "game", "**", "*.tscn"), recursive=True):
            rp = "res://" + os.path.relpath(f, ROOT).replace("\\", "/")
            if rp in docs:
                continue
            with open(f, encoding="utf-8", errors="replace") as fh:
                text = fh.read()
            name = os.path.basename(f)
            if name in SCENES:
                ids = dict((i, p) for p, i in re.findall(r'\[ext_resource type="Resource"[^\]]*path="([^"]+)"[^\]]*id="([^"]+)"', text))
                m = re.search(r'\nbeats = Array\[[^\]]*\]\(\[(.*)\]\)', text)
                order = [ids.get(i, "") for i in re.findall(r'ExtResource\("([^"]+)"\)', m.group(1))] if m else []
                for n, p in enumerate(order):
                    if p in self.beats:
                        self.scene_of[p] = SCENES[name]
                        self.scene_index[p] = n
            for k, v in re.findall(r'\n((?:set|complete|done|grant|give)_?flags?|flag|sets_flag) = (.+)', text):
                for fl in re.findall(r'"([a-z0-9_:]+)"', v):
                    self.flag_setters.setdefault(fl, []).append(name)
            for k, v in re.findall(r'\n((?:require|forbid|needs?|visible|hidden)_?\w*flags?\w*) = (.+)', text):
                for fl in re.findall(r'"([a-z0-9_:]+)"', v):
                    self.flag_readers.setdefault(fl, []).append(name)
        for f in glob.glob(os.path.join(ROOT, "game", "scripts", "*.gd")):
            with open(f, encoding="utf-8", errors="replace") as fh:
                text = fh.read()
            for fl in set(re.findall(r'&"([a-z0-9_:]+)"', text)):
                self.code_flags.setdefault(fl, []).append(os.path.basename(f))

    # what a flag leads to, followed through the beats that need it
    def consequences(self, flags: list) -> dict:
        seen, todo, beats, code = set(), list(flags), [], set()
        while todo:
            fl = todo.pop()
            if fl in seen:
                continue
            seen.add(fl)
            for s in self.code_flags.get(fl, []):
                code.add(s)
            for bid in self.flag_readers.get(fl, []):
                b = next((x for x in self.beats.values() if x["id"] == bid), None)
                if b is None:
                    continue
                if bid not in beats:
                    beats.append(bid)
                todo += b["set"] + ["beat:" + bid]
            if fl.startswith("run_"):
                code.add("remembered for the rest of the game")
        return {"beats": beats, "code": sorted(code), "ending": any(f.startswith("run_") for f in seen)}

    # which night a beat belongs to
    def night_of(self, beat: dict, depth: int = 0) -> str:
        if beat["id"] in NIGHT_HINTS:
            return NIGHT_HINTS[beat["id"]]
        for fl in beat["require"]:
            m = re.match(r"^night_(\d)$", fl)
            if m:
                return m.group(1)
            if fl.startswith("night_ge_"):
                return "every night from %s" % fl[-1]
        m = re.search(r"(?:^|_)n(\d)(?:_|$)", beat["id"])
        if m:
            return m.group(1)
        if depth < 6:
            for fl in beat["require"]:
                for b in self.beats.values():
                    if b is not beat and (fl in b["set"] or fl == "beat:" + b["id"]):
                        n = self.night_of(b, depth + 1)
                        if n:
                            return n
                for c in self.choices.values():
                    if c is None:
                        continue
                    if any(fl in o["flags"] for o in c["options"]) or fl in c["end_flags"]:
                        owner = self.choice_owner(c["path"])
                        if owner is not None and owner is not beat:
                            n = self.night_of(owner, depth + 1)
                            if n:
                                return n
        return ""

    def choice_owner(self, cpath: str, depth: int = 0):
        for b in self.beats.values():
            if b["choice"] == cpath:
                return b
        if depth < 5:
            for c in self.choices.values():
                if c and any(o["next"] == cpath for o in c["options"]):
                    return self.choice_owner(c["path"], depth + 1)
        return None

    def producers(self, beat: dict) -> list:
        out = []
        for fl in beat["require"]:
            for b in self.beats.values():
                if b is not beat and (fl in b["set"] or fl == "beat:" + b["id"]):
                    out.append(b)
            for c in self.choices.values():
                if c and (any(fl in o["flags"] for o in c["options"]) or fl in c["end_flags"]):
                    owner = self.choice_owner(c["path"])
                    if owner is not None and owner is not beat:
                        out.append(owner)
        return out

    @staticmethod
    def own_time(beat: dict) -> int:
        """Minutes after 22:00 this beat waits for (from a time_HHMM flag), or -1."""
        for fl in beat["require"]:
            m = re.match(r"^time_(\d\d)(\d\d)$", fl)
            if m:
                h, mi = int(m.group(1)), int(m.group(2))
                return ((h + 2) % 24) * 60 + mi
        return -1

    def est_time(self, beat: dict, memo: dict, stack=()) -> int:
        if beat["id"] in memo:
            return memo[beat["id"]]
        if beat["id"] in stack:
            return 0
        t = self.own_time(beat)
        for b in self.producers(beat):
            t = max(t, self.est_time(b, memo, stack + (beat["id"],)))
        memo[beat["id"]] = t
        return t

    def depth_of(self, beat: dict, memo: dict, stack=()) -> int:
        if beat["id"] in memo:
            return memo[beat["id"]]
        if beat["id"] in stack:
            return 0
        d = 0
        for fl in beat["require"]:
            for b in self.beats.values():
                if b is not beat and (fl in b["set"] or fl == "beat:" + b["id"]):
                    d = max(d, self.depth_of(b, memo, stack + (beat["id"],)) + 1)
            for c in self.choices.values():
                if c and (any(fl in o["flags"] for o in c["options"]) or fl in c["end_flags"]):
                    owner = self.choice_owner(c["path"])
                    if owner is not None and owner is not beat:
                        d = max(d, self.depth_of(owner, memo, stack + (beat["id"],)) + 1)
        memo[beat["id"]] = d
        return d

    def to_json(self) -> dict:
        memo, tmemo = {}, {}
        beats = []
        for b in self.beats.values():
            b = dict(b)
            b["night"] = self.night_of(b) or "?"
            b["place"] = self.scene_of.get(b["path"], "")
            b["depth"] = self.depth_of(b, memo)
            b["est"] = self.est_time(b, tmemo)
            b["order"] = self.scene_index.get(b["path"], 9999)
            tm = [f for f in b["require"] if re.match(r"^time_\d{4}$", f)]
            t = int(tm[0][5:]) if tm else -1
            b["time"] = ("%02d:%02d" % (t // 100, t % 100)) if t >= 0 else ""
            beats.append(b)
        choices = {}
        for p, c in self.choices.items():
            if c is None:
                continue
            c = json.loads(json.dumps(c))
            nexts = {o["next"] for o in c["options"]}
            for o in c["options"]:
                o["effect"] = self.consequences(o["flags"])
                o["branch"] = len(nexts) > 1
            choices[p] = c
        texts = {k: {"en": r.get("en", ""), "ja": r.get("ja", ""), "review": r.get("_review", ""),
                     "voice": os.path.exists(os.path.join(VOICE, k + ".wav"))} for k, r in self.strings.items()}
        other = [k for k in self.strings if k not in self.covered]
        return {"beats": beats, "choices": choices, "texts": texts, "other": other, "drafts": read_drafts()}


# --- files --------------------------------------------------------------------------------------

def read_strings() -> dict:
    with open(STRINGS, encoding="utf-8", newline="") as f:
        return {r["keys"]: r for r in csv.DictReader(f)}


def write_string(key: str, en: str, ja: str) -> dict:
    with open(STRINGS, encoding="utf-8", newline="") as f:
        raw = f.read()
    rows = list(csv.reader(io.StringIO(raw, newline="")))
    head = rows[0]
    ie, ij, ir = head.index("en"), head.index("ja"), head.index("_review")
    for r in rows[1:]:
        if r and r[0] == key:
            old = {"en": r[ie], "ja": r[ij]}
            if en == r[ie] and ja == r[ij]:
                return {"changed": False, "old": old}
            if ja != r[ij]:
                r[ir] = REVIEW
            elif en != r[ie]:
                r[ir] = STALE
            r[ie], r[ij] = en, ja
            out = io.StringIO(newline="")
            csv.writer(out, lineterminator="\r\n").writerows(rows)
            tmp = STRINGS + ".part"
            with open(tmp, "w", encoding="utf-8", newline="") as f:
                f.write(out.getvalue())
            os.replace(tmp, STRINGS)
            return {"changed": True, "old": old, "review": r[ir]}
    raise KeyError(key)


def read_drafts() -> list:
    if not os.path.exists(DRAFTS):
        return []
    with open(DRAFTS, encoding="utf-8") as f:
        return json.load(f)


def write_drafts(drafts: list) -> None:
    tmp = DRAFTS + ".part"
    with open(tmp, "w", encoding="utf-8", newline="\n") as f:
        json.dump(drafts, f, ensure_ascii=False, indent=2)
        f.write("\n")
    os.replace(tmp, DRAFTS)


DRAFT_KINDS = {"note", "add_option", "add_line", "remove", "new_scene", "text_edit"}
DRAFT_FIELDS = ("target", "where", "text", "option", "haru", "reply", "speaker", "outcome", "night")


# --- server -------------------------------------------------------------------------------------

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

    def _body(self) -> dict:
        n = int(self.headers.get("Content-Length", "0"))
        if n <= 0 or n > 1024 * 1024:
            return {}
        try:
            return json.loads(self.rfile.read(n).decode("utf-8"))
        except (ValueError, UnicodeDecodeError):
            return {}

    def _local(self) -> bool:
        # refuse requests made by other web pages (only this page, served from 127.0.0.1, may write)
        origin = self.headers.get("Origin", "")
        return origin in ("", "http://127.0.0.1:%d" % PORT, "http://localhost:%d" % PORT)

    def do_GET(self) -> None:
        url = urlparse(self.path)
        if url.path in ("/", "/index.html"):
            with open(PAGE, "rb") as f:
                self._send(200, f.read(), "text/html; charset=utf-8")
        elif url.path == "/api/story":
            self._json(Model().to_json())
        else:
            self._send(404, b"not found", "text/plain")

    def do_POST(self) -> None:
        if not self._local():
            return self._json({"error": "not allowed"}, 403)
        url = urlparse(self.path)
        body = self._body()
        if url.path == "/api/text":
            key = str(body.get("key", ""))
            en, ja = body.get("en"), body.get("ja")
            if not KEY_RE.match(key) or not isinstance(en, str) or not isinstance(ja, str):
                return self._json({"error": "bad request"}, 400)
            en, ja = en.strip(), ja.strip()
            if not en:
                return self._json({"error": "the English line cannot be empty"}, 400)
            try:
                res = write_string(key, en, ja)
            except KeyError:
                return self._json({"error": "unknown text"}, 400)
            if res["changed"]:
                drafts = read_drafts()
                # one open log entry per text: keep the very first old wording so Claude sees the whole change
                d = next((x for x in drafts if x["kind"] == "text_edit" and x.get("target") == key and x["status"] == "open"), None)
                if d is None:
                    d = {"id": "d%d" % int(time.time() * 1000), "kind": "text_edit", "target": key, "status": "open",
                         "created": time.strftime("%Y-%m-%d %H:%M"), "old_en": res["old"]["en"], "old_ja": res["old"]["ja"]}
                    drafts.append(d)
                d.update({"en": en, "ja": ja, "where": str(body.get("where", ""))[:200]})
                write_drafts(drafts)
            return self._json({"ok": True, **res,
                               "voice": os.path.exists(os.path.join(VOICE, key + ".wav")) and res["changed"]})
        if url.path == "/api/draft":
            kind = body.get("kind")
            if kind not in DRAFT_KINDS - {"text_edit"}:
                return self._json({"error": "unknown kind"}, 400)
            d = {"id": "d%d" % int(time.time() * 1000), "kind": kind, "status": "open",
                 "created": time.strftime("%Y-%m-%d %H:%M")}
            for k in DRAFT_FIELDS:
                if isinstance(body.get(k), str) and body[k].strip():
                    d[k] = body[k].strip()[:4000]
            drafts = read_drafts()
            drafts.append(d)
            write_drafts(drafts)
            return self._json({"ok": True, "draft": d})
        if url.path == "/api/draft/delete":
            drafts = read_drafts()
            keep = [d for d in drafts if not (d["id"] == body.get("id") and d["status"] == "open" and d["kind"] != "text_edit")]
            if len(keep) == len(drafts):
                return self._json({"error": "only your open drafts can be deleted"}, 400)
            write_drafts(keep)
            return self._json({"ok": True})
        self._json({"error": "not found"}, 404)


def main() -> int:
    if "--check" in sys.argv:  # print a summary without starting the page (used by Claude to test the reader)
        data = Model().to_json()
        nights = {}
        for b in data["beats"]:
            nights.setdefault(b["night"], []).append(b["id"])
        for n in sorted(nights):
            print("night", n, len(nights[n]), ", ".join(sorted(nights[n])))
        print(len(data["beats"]), "beats,", len(data["choices"]), "choices,", len(data["other"]), "other texts")
        return 0
    srv = ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    url = "http://127.0.0.1:%d/" % PORT
    print("Story editor running at", url, "- close this window to stop it.")
    if "--no-browser" not in sys.argv:
        webbrowser.open(url)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
