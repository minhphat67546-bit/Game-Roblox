#!/usr/bin/env python3
"""Read-only handoff guard; optional --write-tokens exports palette from Luau."""
import argparse
import hashlib
import json
import re
import sys
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path("src/client/FlightHUD.luau")
TOKENS = Path("docs/ui/tokens.json")

def parse_palette(source):
    m = re.search(r"\bFlightHUD\.theme\s*=\s*\{([^{}]*)\}", source)
    if not m:
        raise ValueError("FlightHUD.theme palette not found")
    pairs = re.findall(r'\b([A-Za-z_]\w*)\s*=\s*hex\("([0-9A-Fa-f]{6})"\)', m[1])
    remainder = re.sub(r'\b[A-Za-z_]\w*\s*=\s*hex\("[0-9A-Fa-f]{6}"\)', "", m[1])
    if not pairs or re.sub(r"[\s,]", "", remainder):
        raise ValueError("unparsed palette token; update the exporter explicitly")
    if len(dict(pairs)) != len(pairs):
        raise ValueError("duplicate palette token")
    return {key: value.upper() for key, value in pairs}

def check_palette(expected, source):
    actual = parse_palette(source)
    if expected != actual:
        raise ValueError(f"palette drift: expected {expected}, source {actual}; review and regenerate")

def source_map(root):
    expected = {}
    for directory in ("client", "shared", "server"):
        for item in sorted((root / "src" / directory).glob("*.luau")):
            name = item.name.split(".")[0]
            if name in expected:
                raise ValueError(f"duplicate source basename: {name}")
            expected[name] = item.read_text(encoding="utf-8")
    if not expected:
        raise ValueError("no Luau source files found")
    return expected

def check_place(path, expected):
    actual = {}
    for item in ET.parse(path).getroot().iter("Item"):
        if item.get("class") not in ("Script", "LocalScript", "ModuleScript"):
            continue
        properties = item.find("Properties")
        if properties is None:
            raise ValueError("script missing Properties")
        name = properties.findtext('string[@name="Name"]')
        source = properties.find('ProtectedString[@name="Source"]')
        if name is None or source is None or name in actual:
            raise ValueError(f"missing/duplicate packed script: {name}")
        actual[name] = source.text or ""
    missing = sorted(set(expected) - set(actual))
    extra = sorted(set(actual) - set(expected))
    stale = sorted(name for name in set(actual) & set(expected) if actual[name] != expected[name])
    if missing or extra or stale:
        raise ValueError(f"place source mismatch: missing={missing}; extra={extra}; stale={stale}")
    return len(actual)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--place", type=Path, help="Exact private packed .rbxlx to verify; never use an old committed place")
    parser.add_argument("--write-tokens", action="store_true", help="Regenerate palette snapshot from FlightHUD.theme after an approved palette change")
    args = parser.parse_args()
    try:
        source = (ROOT / SOURCE).read_text(encoding="utf-8")
        tokens_path = ROOT / TOKENS
        if args.write_tokens:
            tokens_path.write_text(json.dumps({"schema": 1, "palette": parse_palette(source)}, indent=2) + "\n", encoding="utf-8")
        tokens = json.loads(tokens_path.read_text(encoding="utf-8"))
        if tokens.get("schema") != 1:
            raise ValueError("unsupported UI token schema")
        check_palette(tokens["palette"], source)
        print(f"PASS palette: {len(tokens['palette'])} tokens match FlightHUD.theme")
        if args.place:
            count = check_place(args.place, source_map(ROOT))
            h = hashlib.sha256()
            with args.place.open("rb") as file:
                for chunk in iter(lambda: file.read(1024 * 1024), b""):
                    h.update(chunk)
            print(f"PASS packed Source {count}/{count}; SHA256 {h.hexdigest().upper()}")
        else:
            print("SKIP packed Source (provide --place for a handoff)")
        return 0
    except (OSError, ValueError, KeyError, ET.ParseError) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 1

if __name__ == "__main__":
    sys.exit(main())
