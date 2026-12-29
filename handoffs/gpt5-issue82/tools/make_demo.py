"""Original, synthetic mannequin and ten pose sketches; NOT Roblox R15, NOT gameplay."""
import argparse, math, sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy
from mathutils import Vector
from contracts import BASE, HEAD79, REF80, digest, write
p=argparse.ArgumentParser(); p.add_argument("--out",required=True)
a=p.parse_args(sys.argv[sys.argv.index("--")+1:]); out=Path(a.out).resolve(); out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene; scene.render.fps=60; scene.render.fps_base=1
data=bpy.data.armatures.new("SyntheticDemoSkeleton"); obj=bpy.data.objects.new("DEMO_Mannequin_NOT_R15",data)
scene.collection.objects.link(obj); bpy.context.view_layer.objects.active=obj; obj.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
spec=[
("FX_root",None,(0,0,0),(0,0,.25)),("FX_hips","FX_root",(0,0,1),(0,0,1.22)),
("FX_spine","FX_hips",(0,0,1.22),(0,0,1.57)),("FX_head","FX_spine",(0,0,1.57),(0,0,1.86)),
("FX_arm_R","FX_spine",(.20,0,1.52),(.53,0,1.35)),("FX_fore_R","FX_arm_R",(.53,0,1.35),(.75,0,1.20)),("FX_hand_R","FX_fore_R",(.75,0,1.20),(.86,0,1.12)),
("FX_arm_L","FX_spine",(-.20,0,1.52),(-.53,0,1.35)),("FX_fore_L","FX_arm_L",(-.53,0,1.35),(-.75,0,1.20)),("FX_hand_L","FX_fore_L",(-.75,0,1.20),(-.86,0,1.12)),
("FX_thigh_R","FX_hips",(.13,0,1),(.15,0,.55)),("FX_shin_R","FX_thigh_R",(.15,0,.55),(.15,0,.12)),("FX_foot_R","FX_shin_R",(.15,0,.12),(.15,-.18,.08)),
("FX_thigh_L","FX_hips",(-.13,0,1),(-.15,0,.55)),("FX_shin_L","FX_thigh_L",(-.15,0,.55),(-.15,0,.12)),("FX_foot_L","FX_shin_L",(-.15,0,.12),(-.15,-.18,.08))]
for name,parent,head,tail in spec:
    b=data.edit_bones.new(name); b.head=head; b.tail=tail
    if parent: b.parent=data.edit_bones[parent]
bpy.ops.object.mode_set(mode="OBJECT"); obj.show_in_front=True; data.display_type="OCTAHEDRAL"
obj.animation_data_create()
def pose(**kw): return {"FX_"+k:v for k,v in kw.items()}
guard=pose(spine=(0,0,-8),arm_R=(28,-18,-35),fore_R=(12,0,-55),hand_R=(0,10,-8),arm_L=(12,0,34),fore_L=(0,0,48),thigh_R=(0,0,5),thigh_L=(0,0,-5))
def variant(**kw):
    result=guard.copy(); result.update(pose(**kw)); return result
rest=pose(arm_R=(0,0,-20),arm_L=(0,0,20),fore_R=(0,0,-8),fore_L=(0,0,8))
# Deliberate demo-only durations. No assumed hit, contact, cancellation, cooldown, or gameplay mapping.
recipes=[
("idle",72,True,"Idle",[(0,guard),(36,variant(spine=(3,0,-5),fore_R=(16,0,-50),head=(0,0,4))),(72,guard)],36),
("equip",40,False,"Action",[(0,rest),(13,variant(arm_R=(10,0,-65),fore_R=(0,0,-82),spine=(0,0,12))),(28,variant(arm_R=(45,-8,-27),fore_R=(20,0,-46))),(40,guard)],13),
("light_1",32,False,"Action",[(0,guard),(8,variant(spine=(0,0,-32),arm_R=(42,-25,-76),fore_R=(0,0,-48))),(19,variant(spine=(0,0,35),arm_R=(-38,20,10),fore_R=(0,0,-15))),(32,guard)],8),
("light_2",34,False,"Action",[(0,guard),(9,variant(spine=(0,0,27),arm_R=(-35,18,6),fore_R=(8,0,-20))),(20,variant(spine=(0,0,-30),arm_R=(42,-18,-67),fore_R=(15,0,-35))),(34,guard)],9),
("light_3",39,False,"Action",[(0,guard),(11,variant(spine=(-11,0,-20),arm_R=(10,15,-95),fore_R=(5,0,-95))),(24,variant(spine=(17,0,20),arm_R=(-42,-10,-5),fore_R=(12,0,-5))),(39,guard)],11),
("heavy",58,False,"Action",[(0,guard),(19,variant(spine=(-18,0,-28),arm_R=(18,20,-112),fore_R=(0,0,-78),arm_L=(18,0,65))),(34,variant(spine=(24,0,40),arm_R=(-60,10,15),fore_R=(0,0,-10),thigh_R=(12,0,6),shin_R=(-16,0,0))),(58,guard)],19),
("block",60,True,"Action",[(0,variant(arm_R=(48,0,-48),fore_R=(20,0,-80),arm_L=(-18,0,50),fore_L=(0,0,62))),(30,variant(spine=(4,0,-3),arm_R=(50,0,-46),fore_R=(20,0,-80),arm_L=(-18,0,50),fore_L=(0,0,62))),(60,variant(arm_R=(48,0,-48),fore_R=(20,0,-80),arm_L=(-18,0,50),fore_L=(0,0,62)))],30),
("parry",26,False,"Action",[(0,guard),(7,variant(spine=(0,0,-15),arm_R=(45,10,-77),fore_R=(0,0,-92))),(15,variant(spine=(2,0,17),arm_R=(25,-15,-24),fore_R=(10,0,-34))),(26,guard)],7),
("dodge",38,False,"Action",[(0,guard),(10,variant(spine=(25,0,-12),thigh_R=(32,0,11),shin_R=(-45,0,0),thigh_L=(28,0,-10),shin_L=(-48,0,0),arm_R=(15,0,-55))),(23,variant(spine=(15,0,20),thigh_R=(20,0,8),shin_R=(-25,0,0),thigh_L=(20,0,-8),shin_L=(-25,0,0))),(38,guard)],10),
("hit_reaction",30,False,"Action",[(0,guard),(7,variant(spine=(-20,4,17),head=(-12,0,13),arm_R=(-10,0,-65),arm_L=(0,0,58))),(17,variant(spine=(9,0,-7),head=(9,0,-3))),(30,guard)],7)]
clips=[]
for ident,n,loop,priority,keys,cue in recipes:
    action=bpy.data.actions.new("DEMO_"+ident); action.use_fake_user=True
    obj.animation_data.action=action
    for f,rotations in keys:
        for bone in obj.pose.bones:
            bone.rotation_mode="XYZ"
            bone.rotation_euler=tuple(math.radians(x) for x in rotations.get(bone.name,(0,0,0)))
            bone.keyframe_insert(data_path="rotation_euler",frame=f+1,group=bone.name)
    m=action.pose_markers.new("DEMO_POSE_NOTE"); m.frame=cue+1
    clips.append({"id":ident,"action":action.name,"start_frame":1,"end_frame":n+1,"priority":priority,"loop":loop,
                 "runtime_markers":None,"demo_cues":[{"name":"DEMO_POSE_NOTE","frame_60":cue,"time_seconds":cue/60,"parameter":ident}]})
obj.animation_data.action=bpy.data.actions["DEMO_idle"]; scene.frame_start=1; scene.frame_end=73; scene.frame_set(1)
blend=out/"DEMO_ONLY_poses.blend"
if blend.exists(): raise RuntimeError("Refusing overwrite")
bpy.ops.wm.save_as_mainfile(filepath=str(blend))
manifest={"schema_version":1,"mode":"demo","fps":60,"baseline":{"base":BASE,"pr79_head":HEAD79,"pr80_reference":REF80},
          "rig":{"blend":{"path":blend.name,"sha256":digest(blend)},"armature":obj.name,"hierarchy":{k:p for k,p,_,_ in spec},"translation_anchors":["FX_root","FX_hips"],"translation_tolerance":.0001,"pose_tolerance":.002},
          "asset_provenance":{"license":"ORIGINAL_SYNTHETIC_DEMO","description":"Original procedural pose sketches; synthetic FX skeleton, no external asset."},"clips":clips}
write(out/"DEMO_manifest.json",manifest)
print("PASS synthetic demo created")
