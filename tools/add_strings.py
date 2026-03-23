"""Append player-facing text to game/data/text/strings.csv (keys,en,ja,_review).

Usage:  python tools/add_strings.py <file.tsv>
Each line of the input: key<TAB>English<TAB>Japanese. Keys already in strings.csv are updated in place.
Japanese lines are marked needs_native_review. Use \\n inside a field for a line break.
"""
from __future__ import annotations

import csv
import io
import sys
from pathlib import Path

CSV = Path(__file__).resolve().parent.parent / "game" / "data" / "text" / "strings.csv"


def main() -> None:
    rows = list(csv.reader(io.StringIO(CSV.read_text(encoding="utf-8"))))
    index = {r[0]: i for i, r in enumerate(rows) if r}
    added = updated = 0
    for line in Path(sys.argv[1]).read_text(encoding="utf-8").splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) < 3:
            raise SystemExit("bad line (need key<TAB>en<TAB>ja): " + line)
        key, en, ja = parts[0].strip(), parts[1].replace("\\n", "\n"), parts[2].replace("\\n", "\n")
        row = [key, en, ja, "needs_native_review"]
        if key in index:
            rows[index[key]] = row
            updated += 1
        else:
            index[key] = len(rows)
            rows.append(row)
            added += 1
    out = io.StringIO()
    csv.writer(out, lineterminator="\n").writerows(rows)
    CSV.write_bytes(out.getvalue().replace("\r\n", "\n").encode("utf-8"))  # keep Unix line endings
    print(f"strings: {added} added, {updated} updated")


if __name__ == "__main__":
    main()
