"""Add #37 UI buffers to a separate source-synced place copy. Requires ImageMagick or Pillow."""
import argparse
import csv
from base64 import b64encode
from collections import Counter
from hashlib import sha256
from pathlib import Path
import re
from struct import unpack
from xml.sax.saxutils import escape

from assets import raster, ref
from io import BytesIO
from shutil import which
from build import ROOT, _service_span

START = "<!--EXTRA_ITEM_ART-->"
END = "<!--END_EXTRA_ITEM_ART-->"


def pack(root):
    with (root / "docs/item-2d.csv").open(encoding="utf-8-sig", newline="") as manifest:
        rows = list(csv.DictReader(manifest))
    if Counter(r["group"] for r in rows) != {"Index": 32, "items": 22, "spec": 18, "weapons": 4}:
        raise ValueError("Expected the 76-row #37 catalog")
    keys, names, images = set(), set(), set()
    parts = [START, f'<Item class="Folder" referent="{ref("ExtraItemArt")}"><Properties>'
             '<string name="Name">ExtraItemArt</string></Properties>']
    for row in rows:
        key, group, name = row["gear_key"], row["group"], row["name"]
        if group == "Index":
            continue  # Existing ItemArt.LC48–79 and discovery flags are authoritative.
        index = r"\[[1-9]\d*\]"
        if not re.fullmatch(r"Gear\." + group + index * (2 if group == "items" else 1), key):
            raise ValueError(key)
        source = (root / row["source_png"]).resolve()
        source.relative_to((root / "assets/items/extra").resolve())
        data = source.read_bytes()
        if row["source_status"] != "PNG_READY" or sha256(data).hexdigest() != row["png_sha256"]:
            raise ValueError(f"Unverified PNG for {key}")
        if data[:8] != b"\x89PNG\r\n\x1a\n" or unpack(">II", data[16:24]) != (1024, 1024):
            raise ValueError(f"Unexpected source size for {key}")
        if which("magick"):
            rgba = raster(data, 80)
        else:
            from PIL import Image
            with Image.open(BytesIO(data)) as image:
                rgba = image.convert("RGBA").resize((80, 80), Image.Resampling.LANCZOS).tobytes()
        alpha = rgba[3::4]
        if len(rgba) != 25600 or min(alpha) != 0 or max(alpha) == 0:
            raise ValueError(f"Invalid alpha for {key}")
        identity = (name, int(row["icon"]))
        if key in keys or identity in names or rgba in images or "|" in name:
            raise ValueError(f"Ambiguous image for {key}")
        keys.add(key)
        names.add(identity)
        images.add(rgba)
        value = f'{group}|{name}|{identity[1]}|{b64encode(rgba).decode("ascii")}'
        parts.append(f'<Item class="StringValue" referent="{ref(key)}"><Properties>'
                     f'<string name="Name">{key}</string><string name="Value">{escape(value)}</string>'
                     '</Properties></Item>')
    return "".join(parts) + "</Item>" + END


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--assets-root", type=Path, default=ROOT)
    args = parser.parse_args()
    xml = args.source.read_bytes().decode()
    start, end = _service_span(xml, "ReplicatedStorage")
    service = xml[start:end]
    if START in service or END in service or 'name="Name">ExtraItemArt<' in service:
        raise ValueError("Use a fresh copy without ExtraItemArt")
    slot = end - len("</Item>")
    result = xml[:slot] + pack(args.assets_root) + xml[slot:]
    with args.output.open("xb") as output:
        output.write(result.encode())
    print("Packed 44 verified UI images into", args.output)


if __name__ == "__main__":
    main()
