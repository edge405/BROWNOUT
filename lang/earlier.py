"""Builds lang/earlier.json, the English and Filipino pairs used by the earlier editions.

  python lang/earlier.py add rows.txt   merge lines of  English | Filipino  or  English | Filipino | Hiligaynon  (\\n for a line break)
  python lang/earlier.py check          list pairs that cannot work

The earlier editions keep their words next to the code that uses them. Either half of a pair finds the other.
"""
import json
import pathlib
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")
FILE = pathlib.Path(__file__).with_name("earlier.json")
KEYS = json.loads(FILE.with_name("en.json").read_text("utf-8"))


def check(table):
    bad, seen = [], {}
    for en, (fil, *hil) in table.items():
        if hil and re.findall(r"%[.\d]*[a-z]", en) != re.findall(r"%[.\d]*[a-z]", hil[0]):
            bad.append(f"Hiligaynon placeholders differ: {en}")
        if re.findall(r"%[.\d]*[a-z]", en) != re.findall(r"%[.\d]*[a-z]", fil):
            bad.append(f"placeholders differ: {en}")
        if en in KEYS or fil in KEYS:
            bad.append(f"also a key of en.json: {en} | {fil}")
        if fil in seen:
            bad.append(f"one Filipino line for two English ones: {fil}")
        seen[fil] = en
    return bad


if __name__ == "__main__":
    table = {r[0]: r[1:] for r in json.loads(FILE.read_text("utf-8"))} if FILE.exists() else {}
    if sys.argv[1:2] == ["add"]:
        for n, row in enumerate(pathlib.Path(sys.argv[2]).read_text("utf-8").split("\n"), 1):
            if row.strip() and not row.startswith("#"):
                halves = [h.replace("\\n", "\n") for h in row.split(" | ")]
                assert len(halves) in (2, 3), f"line {n}: {row}"
                if halves[0] != halves[1]:
                    table[halves[0]] = halves[1:]
        FILE.write_text("[\n" + ",\n".join("\t" + json.dumps(p, ensure_ascii=False) for p in ([k, *v] for k, v in table.items())) + "\n]\n", "utf-8", newline="\n")
    bad = check(table)
    print("\n".join(bad) or f"{len(table)} pairs, all sound")
    sys.exit(1 if bad else 0)
