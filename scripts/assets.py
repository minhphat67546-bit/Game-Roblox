"""Pack game textures and palette-mapped GLBs as local buffers for Roblox Studio."""
from base64 import b64encode
import csv
import json
import struct
import subprocess
from uuid import NAMESPACE_URL, uuid5

from build import PLACE, ROOT

ASSETS = ROOT / "assets"
PALETTE = dict(O="D46B31", Y="FFD064", B="374759", W="F2F7F4", S="99B5BC",
               G="4DB590", C="8CEDE9", R="D34745")
GRADES = ["Thường", "Tốt", "Hiếm", "Sử thi", "Huyền thoại", "Độc bản"]


def raster(source, size):
    # Decode to the exact RGBA layout expected by EditableImage.WritePixelsBuffer.
    return subprocess.check_output(["magick", "png:-", "-resize", f"{size}x{size}!",
                                    "-depth", "8", "rgba:-"], input=source)


def fallback(source):
    data = raster(source, 8)
    chars = []
    for i in range(0, len(data), 4):
        def distance(key):
            rgb = bytes.fromhex(PALETTE[key])
            return sum((a-b)**2 for a, b in zip(rgb, data[i:i+3]))
        chars.append(min(PALETTE, key=distance) if data[i+3] >= 72 else ".")
    return "/".join("".join(chars[i:i+8]) for i in range(0, 64, 8))


def mesh(glb):
    # LC76–79 each use one untransformed primitive and a 128x64 palette texture.
    magic, version, length, size = struct.unpack_from("<4sIII", glb)
    assert (magic, version, length) == (b"glTF", 2, len(glb))
    model = json.loads(glb[20:20+size])
    binary = glb[28+size:]
    assert len(model["nodes"]) == 1 and set(model["nodes"][0]) == {"mesh", "name"}

    def view(i):
        v = model["bufferViews"][i]
        return binary[v["byteOffset"]:v["byteOffset"] + v["byteLength"]]

    prim, = model["meshes"][0]["primitives"]
    points, _, uv, indices = model["accessors"]
    assert prim["indices"] == 3 and indices["componentType"] == 5123
    assert prim["attributes"]["POSITION"] == 0 and prim["attributes"]["TEXCOORD_0"] == 2
    pixels = subprocess.check_output(["magick", "png:-", "-depth", "8", "rgb:-"],
                                     input=view(model["images"][0]["bufferView"]))
    assert len(pixels) == 128 * 64 * 3
    colors = []
    for u, v in struct.iter_unpack("<ff", view(uv["bufferView"])):
        offset = 3 * (int(128*u) + int(64*v)*128)
        colors.append(pixels[offset:offset+3])
    center = [(a+b)/2 for a, b in zip(points["min"], points["max"])]
    factor = 1.65 / max(b-a for a, b in zip(points["min"], points["max"]))
    positions = []
    for xyz in struct.iter_unpack("<fff", view(points["bufferView"])):
        positions.append(tuple(round((a-b)*factor, 5) for a, b in zip(xyz, center)))
    vertices = {}
    faces = bytearray()
    for a, b, c in struct.iter_unpack("<HHH", view(indices["bufferView"])):
        assert colors[a] == colors[b] == colors[c]
        tri = [vertices.setdefault(positions[i], len(vertices)) for i in (a,b,c)]
        if len(set(tri)) == 3:
            faces.extend(struct.pack("<HHH", *tri) + colors[a])
    assert len(vertices) < 65536 and len(faces) % 9 == 0
    return (struct.pack("<H", len(vertices)) +
            b"".join(struct.pack("<fff", *p) for p in vertices) + faces)


def ref(name):
    return "RBX" + uuid5(NAMESPACE_URL, f"LastCore/ItemArt/{name}").hex.upper()


def pack():
    header = (f'<Item class="Folder" referent="{ref("ItemArt")}"><Properties>'
              '<string name="Name">ItemArt</string></Properties>')
    objects = []
    rows = ["-- Generated from assets/items.csv by scripts/assets.py. Weights are basis points per chest.", "return {"]
    def store(name, data):
        encoded = b64encode(data).decode("ascii")
        objects.append(f'<Item class="StringValue" referent="{ref(name)}"><Properties>'
                       f'<string name="Name">{name}</string><string name="Value">{encoded}</string>'
                       '</Properties></Item>')
    with (ASSETS / "items.csv").open(encoding="utf-8-sig") as f:
        reader = csv.reader(f)
        next(reader)
        for row in reader:
            code, name, _, chest, _, grade, _, w, h, value, _, rate, model, icon = row
            image = (ASSETS / "items" / icon).read_bytes()
            store(code, raster(image, 80))
            if grade in ("Huyền thoại", "Độc bản"):
                store(code+"Mesh", mesh((ASSETS / "items" / model).read_bytes()))
            weight = round(100*float(rate.rstrip("%").replace(",", ".")))
            rows.append(f'    {{code="{code}", chest="{chest}", grade={GRADES.index(grade)+1}, '
                        f'weight={weight}, row={{"{name}",{value},{w},{h},{code[2:]}}}, '
                        f'pix="{fallback(image)}"}},')
    rows.append("}")
    src = ROOT / "src/shared/Collection.luau"
    src.write_text("\n".join(rows)+"\n", encoding="utf-8")
    xml = PLACE.read_bytes().decode("utf-8")
    if header in xml:
        head, tail = xml.split(header)
        xml = head + tail.split("</Properties></Item></Item>", 1)[1]
    marker = '<string name="Name">ReplicatedStorage</string></Properties>'
    assert xml.count(marker) == 1
    xml = xml.replace(marker, marker + header + "".join(objects) + "</Item>")
    PLACE.write_bytes(xml.encode("utf-8"))
    print(f"Packed {len(objects)} buffers")


if __name__ == "__main__":
    pack()
