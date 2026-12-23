"""Offline #35 audit. Run from the repo root. --write only updates the QA CSV."""
import argparse
from base64 import b64decode
from collections import Counter
import csv
from hashlib import sha256
import io
import json
from pathlib import Path
import struct
import subprocess
import sys
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
from assets import ASSETS, PLACE, fallback, raster

REPORT = ROOT / "docs" / "item-2d.csv"


def check(condition, message):
    if not condition:
        raise ValueError(message)


def read_place():
    root = ET.parse(PLACE)
    modules = {p.name.split(".")[0]: p for p in (ROOT / "src").glob("*/*.luau")}
    buffers = {}
    checked = set()
    for obj in root.iter("Item"):
        name = obj.findtext('Properties/string[@name="Name"]')
        if obj.get("class") in ("ModuleScript", "Script", "LocalScript") and name in modules:
            source = obj.findtext('Properties/ProtectedString[@name="Source"]')
            check(source == modules[name].read_text(encoding="utf8"), f"Stale packaged script: {name}")
            checked.add(name)
        if name == "ItemArt" and obj.get("class") == "Folder":
            for child in obj.findall("Item"):
                code = child.findtext('Properties/string[@name="Name"]')
                if code.endswith("Mesh"):
                    continue
                check(code not in buffers, f"Repeated ItemArt key: {code}")
                raw = child.findtext('Properties/string[@name="Value"]')
                buffers[code] = b64decode("".join(raw.split()), validate=True)
    required = {"Gear", "Collection", "Career", "Loot", "Journal", "ItemModels", "LootHUD"}
    check(required <= checked, f"Missing packaged scripts: {required - checked}")
    return buffers


def audit():
    rows = json.loads(subprocess.check_output(
        ["lune", "run", "tests/itemCatalog.luau", "--json"], cwd=ROOT))
    with (ASSETS / "items.csv").open(encoding="utf-8-sig", newline="") as f:
        records = list(csv.DictReader(f))
    manifest = {r["Mã"]: r for r in records}
    codes = [row["code"] for row in rows if row.get("code")]
    buffers = read_place()
    check(len(codes) == len(set(codes)) == len(records) == len(manifest), "Duplicate or missing LC code")
    check(set(codes) == set(manifest) == set(buffers) == {f"LC{i}" for i in range(48, 80)},
          "Gear, CSV and ItemArt must cover LC48–79 exactly")
    icons = Counter(r["icon"] for r in rows)
    out = io.StringIO()
    writer = csv.writer(out, lineterminator="\n")
    writer.writerow(["group", "gear_key", "lc_code", "name", "icon", "same_icon_count",
                     "source_png", "roblox_image_asset_id", "runtime_2d", "source_status", "png_sha256"])
    used, fingerprints = set(), {}
    for row in rows:
        code, icon = row.get("code"), row["icon"]
        path, digest = "", ""
        runtime = f"Gear.pix[{icon}]"
        status = "NO_CATALOG_PNG"
        if code:
            meta = manifest[code]
            for key, column in [("name", "Tên"), ("w", "Rộng"), ("h", "Cao"),
                                ("grade", "Độ hiếm"), ("chest", "Mã rương"), ("value", "Giá bán (xu)")]:
                check(str(row[key]) == meta[column], f"{code}: catalog mismatch in {column}")
            name = meta["Ảnh nền trong"]
            check(Path(name).name == name and name.startswith(code + "-") and name.endswith("-Alpha.png"),
                  f"{code}: incorrect Alpha filename {name}")
            image = ASSETS / "items" / name
            check(image.is_file() and image not in used, f"{code}: missing or reused file {name}")
            used.add(image)
            raw = image.read_bytes()
            check(raw.startswith(b"\x89PNG\r\n\x1a\n") and struct.unpack(">II", raw[16:24]) == (1024, 1024),
                  f"{code}: expected a 1024 by 1024 PNG")
            pixels = raster(raw, 80)
            check(len(pixels) == 80*80*4 and min(pixels[3::4]) == 0 and max(pixels[3::4]) == 255,
                  f"{code}: invalid coverage or missing transparency")
            check(pixels not in fingerprints, f"{code}: duplicate thumbnail of {fingerprints.get(pixels)}")
            fingerprints[pixels] = code
            check(pixels == buffers[code], f"{code}: stale or mismatched packed pixels")
            check(fallback(raw) == row["pix"], f"{code}: wrong 8x8 fallback")
            path, digest = image.relative_to(ROOT).as_posix(), sha256(raw).hexdigest()
            runtime, status = "ItemArt." + code, "MATCH"
        writer.writerow([row["group"], row["key"], code, row["name"], icon, icons[icon],
                         path, "", runtime, status, digest])
    extra = set((ASSETS / "items").glob("*.png")) - used
    check(extra <= {ASSETS / "items" / "LC79-loi-xich-nhat-White.png"}, f"Unmapped PNGs: {extra}")
    print(f"PASS: {len(codes)} unique packed images and fallbacks, {len(rows)} catalog rows")
    print("Shared icon IDs:", sorted(i for i, n in icons.items() if n > 1))
    print("Excluded:", sorted(p.name for p in extra))
    return out.getvalue()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    result = audit()
    if args.write:
        REPORT.write_text(result, encoding="utf8", newline="")
    else:
        check(REPORT.read_text(encoding="utf8") == result, "Review catalog drift and regenerate with --write")
