"""Side-by-side editing of the language files.

  python lang/table.py add rows.txt    merge lines of  KEY | English | Filipino | Hiligaynon  into the three files
  python lang/table.py check           list missing lines, stray keys and placeholders that do not match

An empty or missing Hiligaynon column means "not translated yet"; the game then shows English.
"""
import json
import pathlib
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")
HERE = pathlib.Path(__file__).parent
CODES = ["en", "fil", "hil"]


def load(code):
    f = HERE / f"{code}.json"
    return json.loads(f.read_text("utf-8")) if f.exists() else {}


def save(code, table):
    (HERE / f"{code}.json").write_text(json.dumps(table, ensure_ascii=False, indent="\t") + "\n", "utf-8", newline="\n")


def holes(text):
    return sorted(re.findall(r"\{(\w+)\}", text))


def check(tables):
    bad = []
    for code in CODES[1:]:
        for key, line in tables["en"].items():
            if key not in tables[code]:
                bad.append(f"{code}: no line for {key}")
            elif holes(line) != holes(tables[code][key]):
                bad.append(f"{code}: placeholders differ in {key}")
        bad += [f"{code}: {key} is not in en.json" for key in tables[code] if key not in tables["en"]]
    return bad


if __name__ == "__main__":
    tables = {c: load(c) for c in CODES}
    if sys.argv[1:2] == ["add"]:
        for n, row in enumerate(pathlib.Path(sys.argv[2]).read_text("utf-8").splitlines(), 1):
            if not row.strip() or row.startswith("#"):
                continue
            key, *lines = [c.strip().replace("\\n", "\n") for c in row.split(" | ")]
            assert len(lines) in (2, 3), f"line {n}: {row}"
            for code, line in zip(CODES, lines):
                if line:
                    tables[code][key] = line
        for c in CODES:
            save(c, tables[c])
    bad = check(tables)
    print("\n".join(bad) or f"{len(tables['en'])} lines, all three languages complete")
    sys.exit(1 if bad else 0)
