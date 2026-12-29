"""Create (never overwrite) a negative test copy to verify root-motion rejection."""
import argparse, sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
import bpy
from contracts import read,write,digest
p=argparse.ArgumentParser(); p.add_argument("--demo",required=True); p.add_argument("--out",required=True)
a=p.parse_args(sys.argv[sys.argv.index("--")+1:]); root=Path(a.demo).resolve(); out=Path(a.out).resolve(); out.mkdir(parents=True,exist_ok=False)
d=read(root/"DEMO_manifest.json")
bpy.ops.wm.open_mainfile(filepath=str(root/"DEMO_ONLY_poses.blend"),load_ui=False)
obj=bpy.data.objects[d["rig"]["armature"]]; obj.animation_data.action=bpy.data.actions["DEMO_idle"]
b=obj.pose.bones["FX_root"]
for f,x in [(1,0),(37,.2),(73,0)]:
    b.location=(x,0,0); b.keyframe_insert(data_path="location",frame=f,group=b.name)
blend=out/"drift.blend"; bpy.ops.wm.save_as_mainfile(filepath=str(blend)); d["rig"]["blend"]={"path":blend.name,"sha256":digest(blend)}
write(out/"drift.json",d)
