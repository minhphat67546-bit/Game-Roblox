"""Summarize checked UI tasks. With --write, refresh just the score in UI-TODO.md."""
import argparse
import re
from pathlib import Path

path = Path(__file__).resolve().parents[1] / "UI-TODO.md"


def score(text):
    groups = {}
    seen = set()
    for line in text.splitlines():
        heading = re.match(r"## (P\d+) ", line)
        if heading:
            level = heading[1]
            groups[level] = []
        item = re.match(r"- \[([ xX])\] \*\*(UI-\d+) ", line)
        if item:
            if item[2] in seen:
                raise ValueError(f"Duplicate {item[2]}")
            seen.add(item[2])
            groups[level].append(item[1].lower() == "x")
    total = len(seen)
    done = sum(map(sum, groups.values()))
    lines = [f"{k} {sum(v)}/{len(v)}" for k, v in groups.items()]
    return " · ".join([f"**Tiến độ {done}/{total} ({done/total:.0%})", *lines]) + "**"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    text = path.read_text(encoding="utf-8")
    result = score(text)
    print(result)
    if args.write:
        path.write_text(re.sub(r"^\*\*Tiến độ .+$", result, text, count=1, flags=re.M), encoding="utf-8")
