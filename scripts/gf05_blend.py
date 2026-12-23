"""Blender 4.5 background import of the private GF05 surface study."""
import bpy
import json
from pathlib import Path
import sys

src,dst = map(Path,sys.argv[sys.argv.index("--")+1:])
if dst.exists() or dst.with_suffix(".glb").exists() or not bpy.app.background or bpy.data.filepath:
    raise RuntimeError("Use a fresh background process and new output names")
data = json.loads(src.read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
materials = []
for name,hexcolor in zip(["Asphalt","Walk","Paint","Lot study"],["26374B","91A7B3","FFEEC8","37766F"]):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = tuple((int(hexcolor[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
    materials.append(mat)
for key,layers in data.items():
    col = bpy.data.collections.new(key)
    scene.collection.children.link(col)
    for tris,mat,y in zip(layers,materials,[.36,.61,.376,.30]):
        verts,faces = {},[]
        for tri in tris:
            ids = tuple(verts.setdefault((x,-z,y),len(verts)) for x,z in tri)
            faces.append(ids)
        geom = bpy.data.meshes.new(key+" - "+mat.name)
        geom.from_pydata(list(verts),[],faces)
        geom.update()
        if geom.validate() or any(p.normal.z<.9 for p in geom.polygons):
            raise ValueError("Check triangulation "+geom.name)
        geom.materials.append(mat)
        obj = bpy.data.objects.new(geom.name,geom)
        col.objects.link(obj)
        obj.select_set(key=="After")
    col.hide_render = col.hide_viewport = key=="Before"
for area in bpy.context.screen.areas:
    if area.type=="VIEW_3D":
        space = area.spaces.active
        space.clip_end = 4000
        space.region_3d.view_distance = 1120
        space.region_3d.view_rotation = (1,0,0,0)
        space.region_3d.view_perspective = "ORTHO"
        space.shading.color_type = "MATERIAL"
        space.overlay.show_overlays = False
bpy.ops.wm.save_as_mainfile(filepath=str(dst.resolve()),compress=True)
bpy.ops.export_scene.gltf(filepath=str(dst.resolve().with_suffix(".glb")),export_format="GLB",
                          use_selection=True,export_yup=True)
