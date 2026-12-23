"""Create separate editable road strips in a new Blender file from a local survey.
blender -b --factory-startup --python-exit-code 1 -P scripts/gf05_roads.py -- measured.csv result.blend
"""
import csv
import math
from pathlib import Path
import sys


# (approach, departure) in the annotated plan. IDs are logical nodes,
# not per-export Part indexes. Multiple legs share the exact same XYZ.
LINKS = {
    "01A": ("NW", "WN"), "01B": ("WN", "NW_BEND"),
    "02": ("NE", "N_E"), "03": ("NE", "E_N"),
    "04A": ("E_N", "E_TOP"), "04B": ("E_IN", "E_TOP"),
    "05": ("E_TOP", "E_BOTTOM"),
    "06": ("SE", "E_S"), "07": ("SE", "S_E"),
    "08": ("SW", "S_W"), "09A": ("W_S", "W_SPLIT"),
    "09B": ("W_SPLIT", "SW"),
}


def read_survey(path):
    rows = []
    nodes = {}
    seen = set()
    supplied = set()
    with path.open(encoding="utf-8-sig", newline="") as source:
        for row in csv.DictReader(source):
            name = row["id"].strip()
            if name not in LINKS or name in supplied:
                raise ValueError(f"Unexpected or duplicate road ID: {name}")
            supplied.add(name)
            if not any(str(v or "").strip() for k, v in row.items() if k != "id"):
                continue
            if not name or name in seen or not row["revision"].strip():
                raise ValueError(f"{name}: expected unique ID and GF05 revision")
            seen.add(name)
            keys = "ax ay az bx by bz width walkway trim_a trim_b".split()
            values = [float(row[k]) for k in keys]
            if not all(map(math.isfinite, values)):
                raise ValueError(f"{name}: non-finite input")
            x, y, z, bx, by, bz, w, side, ta, tb = values
            for node, xyz in zip(LINKS[name], ((x, y, z), (bx, by, bz))):
                if nodes.setdefault(node, xyz) != xyz:
                    raise ValueError(f"{name}: inconsistent shared node {node}: {nodes[node]} vs {xyz}")
            if name == "05" and (bz <= z or abs(bx-x) >= bz-z):
                raise ValueError("05 must run down the east rim from the upper to the lower junction")
            dx, dy, dz = bx-x, by-y, bz-z
            length = math.hypot(dx, dz)
            if min(w, side) <= 0 or min(ta, tb) < 0 or length <= ta+tb:
                raise ValueError(f"{name}: invalid width or endpoint trims")
            flags = (row["cross_a"], row["cross_b"])
            if any(v not in ("0", "1") for v in flags):
                raise ValueError(f"{name}: set cross_a and cross_b to 0 or 1")
            if (length-ta-tb) <= flags.count("1") * 0.35*w:
                raise ValueError(f"{name}: insufficient length for marked crossings")
            rows.append((name, row["revision"], (x, -z, y), (dx/length, -dz/length, dy/length),
                         w, side, ta, length-tb, flags))
    missing = sorted(set(LINKS) - seen)
    if missing:
        raise ValueError("Missing or unmeasured roads: " + ", ".join(missing))
    if len({r[1] for r in rows}) != 1:
        raise ValueError("Use one measured revision at a time")
    return rows


def build(data, destination):
    import bpy
    # Run in a standalone background process. Never clear a user's open scene.
    if not bpy.app.background or bpy.data.filepath:
        raise RuntimeError("Run with -b --factory-startup, no input blend")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    colors = {"road": (.04, .06, .10), "walk": (.40, .49, .56), "stripe": (.93, .94, .84)}
    mats = {}
    for label, rgb in colors.items():
        mat = bpy.data.materials.new(label)
        mat.diffuse_color = (*rgb, 1)
        mats[label] = mat

    for name, rev, (x, y, z), (tx, ty, slope), w, side, a, b, flags in data:
        mesh = bpy.data.meshes.new(name)
        verts, faces, labels = [], [], []

        def quad(start, end, left, right, height, label):
            base = len(verts)
            for u, v in [(start, left), (end, left), (end, right), (start, right)]:
                verts.append((tx*u-ty*v, ty*u+tx*v, u*slope+height))
            faces.append(tuple(range(base, base+4)))
            labels.append(label)

        half = w/2
        quad(a, b, -half, half, 0, "road")
        quad(a, b, -half-side, -half, .25, "walk")
        quad(a, b, half, half+side, .25, "walk")
        for endpoint, sign, enabled in zip((a, b), (1, -1), flags):
            if enabled == "1":
                p, q = sorted((endpoint+sign*w*.06, endpoint+sign*w*.26))
                for i in range(10):
                    v = (i-4.5)*w*.09
                    quad(p, q, v-.025*w, v+.025*w, .016, "stripe")
        lo = a + (w*.35 if flags[0]=="1" else 0)
        hi = b - (w*.35 if flags[1]=="1" else 0)
        count = max(1, round((hi-lo)/(w*.4)))
        step = (hi-lo)/count
        for i in range(count):
            quad(lo+(i+.25)*step, lo+(i+.75)*step, -.006*w, .006*w, .016, "stripe")
        for sign in (-1, 1):
            v = sign*.48*w
            quad(a, b, v-.005*w, v+.005*w, .016, "stripe")
        mesh.from_pydata(verts, [], faces)
        for mat in mats.values():
            mesh.materials.append(mat)
        for poly, label in zip(mesh.polygons, labels):
            poly.material_index = list(mats).index(label)
        mesh.update()
        obj = bpy.data.objects.new("GF05_"+name, mesh)
        obj.location = (x, y, z)
        obj["revision"] = rev
        obj["source"] = "Measured Roblox XYZ, 1 unit per stud"
        bpy.context.scene.collection.objects.link(obj)
    bpy.ops.wm.save_as_mainfile(filepath=str(destination))


if __name__ == "__main__":
    src, dest = [Path(f).resolve() for f in sys.argv[sys.argv.index("--")+1:]]
    if dest.suffix.lower() != ".blend" or dest.exists():
        raise ValueError("Pick an unused .blend filename")
    build(read_survey(src), dest)
