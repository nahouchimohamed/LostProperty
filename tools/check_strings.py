"""List text keys used by levels and data that have no row in the string tables.

Run: python -I tools/check_strings.py   (exit 1 when keys are missing)
"""
import csv, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
have = set()
for t in ["game/data/text/strings.csv", "addons/jhorror_core/ui/core_strings.csv"]:
    with open(ROOT / t, encoding="utf-8", newline="") as f:
        for row in csv.reader(f):
            if row:
                have.add(row[0])
KEY_PROPS = r'(?:text_key|prompt_key|thought_key|title_key|translation_key|speaker_key|field_key|item_key|label_keys|note_title_key|objective_key|hint_key|key)'
used = {}
pat = re.compile(KEY_PROPS + r'\s*=\s*&"([a-z0-9_]+)"')
arr = re.compile(r'label_keys\s*=\s*Array\[StringName\]\(\[([^\]]*)\]\)')
for f in list((ROOT / "game").rglob("*.tres")) + list((ROOT / "game").rglob("*.tscn")):
    s = f.read_text(encoding="utf-8", errors="ignore")
    for k in pat.findall(s):
        used.setdefault(k, f.name)
    for a in arr.findall(s):
        for k in re.findall(r'&"([a-z0-9_]+)"', a):
            used.setdefault(k, f.name)
# keys named in game scripts: tr(&"x"), thought_requested.emit(&"x"), _say(&"x"
code = re.compile(r'(?:tr|_say|thought_requested\.emit|show_card|ask)\(\s*&"([a-z0-9_]+)"')
for f in (ROOT / "game/scripts").glob("*.gd"):
    s = f.read_text(encoding="utf-8")
    for k in code.findall(s):
        used.setdefault(k, f.name)
    for k in re.findall(r'&"((?:end_|ending_|tag_|phone_ui|speaker_|day_card|thought_|cam_label)[a-z0-9_]*)"', s):
        used.setdefault(k, f.name)
missing = sorted(k for k in used if k not in have)
for k in missing:
    print(k, "<-", used[k])
print(len(missing), "missing of", len(used), "used")
sys.exit(1 if missing else 0)
