"""Blender 4.3.2 tested with synthetic data only. Never edits source blend."""
import argparse, json, math, sys, traceback
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy
from mathutils import Matrix, Vector
from contracts import validate, read, write, digest, Blocked, Invalid, require

def args():
    p=argparse.ArgumentParser()
    p.add_argument("mode",choices=["inventory","export","verify"])
    p.add_argument("--blend"); p.add_argument("--manifest"); p.add_argument("--out",required=True)
    p.add_argument("--exports")
    return p.parse_args(sys.argv[sys.argv.index("--")+1:])

def hierarchy(obj):
    return {bone.name:bone.parent.name if bone.parent else None for bone in obj.data.bones}
def inventory(blend,out):
    bpy.ops.wm.open_mainfile(filepath=str(Path(blend).resolve()),load_ui=False)
    scene=bpy.context.scene
    data={"blend_sha256":digest(blend),"blender_version":bpy.app.version_string,
          "scene_fps":scene.render.fps/scene.render.fps_base,
          "armatures":[{"name":o.name,"hierarchy":hierarchy(o),"bone_rest_matrices":{b.name:[list(row) for row in b.matrix_local] for b in o.data.bones}} for o in scene.objects if o.type=="ARMATURE"],
          "actions":[{"name":a.name,"range":list(a.frame_range),"pose_markers":[{"name":m.name,"frame":m.frame} for m in a.pose_markers]} for a in bpy.data.actions],
          "notice":"Inventory only; Blender pose markers are not Roblox gameplay evidence."}
    write(out,data)

def frame(scene,f):
    i=math.floor(f); scene.frame_set(i,subframe=f-i); bpy.context.view_layer.update()
def world(obj):
    return obj.matrix_world.copy()
def snapshot(obj):
    # Joint positions and armature-relative world rotation deltas (rest -> posed).
    # The rotation delta avoids comparing importer-specific local bone roll bases.
    return {p.name:{"head":list(p.head),"delta":list((p.matrix.to_quaternion() @ p.bone.matrix_local.to_quaternion().inverted()).normalized())} for p in obj.pose.bones}
def angle(a,b):
    from mathutils import Quaternion
    q=Quaternion(a).rotation_difference(Quaternion(b)); return min(q.angle,abs(2*math.pi-q.angle))
def dist(a,b): return math.sqrt(sum((x-y)**2 for x,y in zip(a,b)))
def matdiff(a,b): return max(abs(x-y) for ar,br in zip(a,b) for x,y in zip(ar,br))
def activate(obj,action):
    obj.animation_data_create()
    ad=obj.animation_data
    require(not ad.use_tweak_mode,"NLA tweak mode unsupported")
    require(not any(not t.mute for t in ad.nla_tracks),"active NLA tracks: bake explicit action first")
    require(not ad.drivers,"armature drivers: bake explicit action first")
    require(not obj.constraints and not any(p.constraints for p in obj.pose.bones),"constraints: provide baked deform rig (do not silently strip)")
    ad.action=None
    for p in obj.pose.bones: p.matrix_basis=Matrix.Identity(4)
    ad.action=action
    if hasattr(action,"slots") and len(action.slots):
        require(len(action.slots)==1,"multi-slot Action unsupported; supply single target slot")
        ad.action_slot=action.slots[0]
    ad.action_blend_type="REPLACE"; ad.action_influence=1
    ad.use_nla=False

def collect(scene,obj,start,end,anchors,tol):
    poses=[]; initial=None; world0=None; maxdrift=0
    for f in range(start,end+1):
        frame(scene,f)
        if world0 is None: world0=world(obj)
        require(matdiff(world(obj),Matrix.Identity(4))<=tol,"animated armature world transform is not identity")
        require(matdiff(world0,world(obj))<=tol,"armature object transform moves")
        for p in obj.pose.bones:
            require(dist(p.matrix.to_scale(),(1,1,1))<=tol,"bone scale/shear not supported: "+p.name)
        pose=snapshot(obj)
        if initial is None: initial=pose
        for b in anchors: maxdrift=max(maxdrift,dist(pose[b]["head"],initial[b]["head"]))
        poses.append(pose)
    require(maxdrift<=tol,f"root translation drift {maxdrift} > {tol}; reject, no motion removal")
    return poses,maxdrift

def bind_proxy(obj):
    # FBX armature-only exports can reimport with first-frame pose as rest.
    # Generate a tiny, skinned bind-pose witness; it is not gameplay mesh.
    verts=[]; faces=[]; groups={}
    for b in obj.data.bones:
        h=b.head_local; i=len(verts); eps=.002
        verts.extend([tuple(h),tuple(h+Vector((eps,0,0))),tuple(h+Vector((0,eps,0))),tuple(h+Vector((0,0,eps)))])
        faces.extend([(i,i+1,i+2),(i,i+1,i+3),(i,i+2,i+3),(i+1,i+2,i+3)])
        groups[b.name]=list(range(i,i+4))
    mesh=bpy.data.meshes.new("LC82_BIND_WITNESS"); mesh.from_pydata(verts,[],faces); mesh.update()
    proxy=bpy.data.objects.new("LC82_BIND_WITNESS",mesh); bpy.context.scene.collection.objects.link(proxy)
    for name,indices in groups.items(): proxy.vertex_groups.new(name=name).add(indices,1.0,"REPLACE")
    mod=proxy.modifiers.new("BindWitness","ARMATURE"); mod.object=obj
    return proxy

def export(manifest,out):
    d,blend=validate(manifest); out=Path(out).resolve(); out.mkdir(parents=True,exist_ok=False)
    bpy.ops.wm.open_mainfile(filepath=str(blend),load_ui=False)
    scene=bpy.context.scene; rig=d["rig"]
    require(abs(scene.render.fps/scene.render.fps_base-60)<1e-9,"source scene must already be 60 Hz; no retiming")
    obj=scene.objects.get(rig["armature"])
    require(obj is not None and obj.type=="ARMATURE","armature missing")
    require(hierarchy(obj)==rig["hierarchy"],"bone hierarchy mismatch")
    require(obj.parent is None,"armature must be top-level baked export rig")
    require(matdiff(obj.matrix_world,Matrix.Identity(4))<1e-6,"armature world transform must be identity; normalize explicitly")
    tol=rig["translation_tolerance"]
    proxy=bind_proxy(obj)
    records=[]
    for clip in d["clips"]:
        action=bpy.data.actions.get(clip["action"])
        require(action is not None,"missing Action "+clip["action"])
        start,end=clip["start_frame"],clip["end_frame"]
        require(abs(action.frame_range[0]-start)<1e-5 and abs(action.frame_range[1]-end)<1e-5,"Action bounds differ: "+action.name)
        if d["mode"]=="demo":
            require(sorted((m.name,m.frame) for m in action.pose_markers)==sorted((m["name"],start+m["frame_60"]) for m in clip["demo_cues"]),"demo pose-note mismatch")
        activate(obj,action)
        scene.frame_start=start; scene.frame_end=end
        poses,drift=collect(scene,obj,start,end,rig["translation_anchors"],tol)
        if clip["loop"]:
            for b in rig["hierarchy"]:
                require(dist(poses[0][b]["head"],poses[-1][b]["head"])<=rig["pose_tolerance"] and angle(poses[0][b]["delta"],poses[-1][b]["delta"])<=rig["pose_tolerance"],"loop seam mismatch "+clip["id"]+" "+b)
        bpy.ops.object.select_all(action="DESELECT"); obj.select_set(True); proxy.select_set(True); bpy.context.view_layer.objects.active=obj
        name=("DEMO_" if d["mode"]=="demo" else "PILOT_")+clip["id"]
        fbx=out/(name+".fbx")
        status=bpy.ops.export_scene.fbx(filepath=str(fbx),use_selection=True,object_types={"ARMATURE","MESH"},
            global_scale=1.0,apply_unit_scale=True,axis_forward="-Z",axis_up="Y",
            add_leaf_bones=False,use_armature_deform_only=False,bake_anim=True,
            bake_anim_use_all_bones=True,bake_anim_use_nla_strips=False,bake_anim_use_all_actions=False,
            bake_anim_force_startend_keying=True,bake_anim_step=1.0,bake_anim_simplify_factor=0.0)
        require("FINISHED" in status and fbx.is_file(),"FBX exporter failed")
        sample=out/(name+".samples.json"); write(sample,poses)
        records.append({"id":clip["id"],"action":action.name,"file":fbx.name,"sha256":digest(fbx),
            "samples":sample.name,"samples_sha256":digest(sample),"duration_seconds":(end-start)/60,
            "sample_count":len(poses),"max_anchor_drift":drift,"priority":clip["priority"],"loop":clip["loop"],
            "bind_witness":"Synthetic skinned witness, not a gameplay mesh",
            "marker_transport":"SIDECAR_ONLY; Studio events must be independently verified",
            "runtime_markers":clip.get("runtime_markers"),"demo_cues":clip.get("demo_cues")})
    write(out/"export_report.json",{"status":"PASS","scope":d["mode"]+" Blender export only","blender":bpy.app.version_string,
        "manifest_sha256":digest(manifest),"blend_sha256":digest(blend),"rest_heads":{b.name:list(b.head_local) for b in obj.data.bones},"records":records,"studio":"BLOCKED"})

def verify(manifest,exports,out):
    d,blend=validate(manifest); root=Path(exports).resolve()
    report=read(root/"export_report.json")
    require(report["manifest_sha256"]==digest(manifest) and report["blend_sha256"]==digest(blend),"report source mismatch")
    require(report["status"]=="PASS" and len(report["records"])==len(d["clips"]) and {r["id"] for r in report["records"]}=={c["id"] for c in d["clips"]},"incomplete export")
    checks=[]
    for c in d["clips"]:
        rec=next(r for r in report["records"] if r["id"]==c["id"])
        path=root/rec["file"]; sample=root/rec["samples"]
        require(digest(path)==rec["sha256"] and digest(sample)==rec["samples_sha256"],"export artifact changed")
        bpy.ops.wm.read_factory_settings(use_empty=True)
        scene=bpy.context.scene; scene.render.fps=60; scene.render.fps_base=1
        status=bpy.ops.import_scene.fbx(filepath=str(path),use_anim=True,anim_offset=1.0,automatic_bone_orientation=False)
        require("FINISHED" in status,"FBX import failed")
        rigs=[o for o in scene.objects if o.type=="ARMATURE"]
        require(len(rigs)==1,"expected exactly one reimported armature")
        obj=rigs[0]; require(hierarchy(obj)==d["rig"]["hierarchy"],"roundtrip hierarchy mismatch")
        for b in obj.data.bones:
            require(dist(obj.matrix_world @ b.head_local,report["rest_heads"][b.name])<=d["rig"]["pose_tolerance"],"bind rest head mismatch "+b.name)
        ad=obj.animation_data; require(ad is not None and ad.action is not None,"missing reimport action")
        start,end=ad.action.frame_range
        n=c["end_frame"]-c["start_frame"]
        require(abs((end-start)-n)<0.01,"roundtrip duration mismatch: "+str((start,end,n)))
        expected=read(sample); require(len(expected)==n+1,"source sample count mismatch")
        max_pos=max_rot=0.; anchor_drift=0.; baseline=None; world0=None
        for i in range(n+1):
            frame(scene,start+i)
            # FBX import may apply a constant armature-object basis; convert to world space.
            # Source armature matrix was required identity.
            if world0 is None: world0=world(obj)
            require(matdiff(world0,world(obj))<=d["rig"]["translation_tolerance"],"reimport object motion")
            for p in obj.pose.bones:
                head=obj.matrix_world @ p.head
                rot=obj.matrix_world.to_quaternion()
                delta=(rot @ p.matrix.to_quaternion() @ p.bone.matrix_local.to_quaternion().inverted() @ rot.inverted()).normalized()
                ex=expected[i][p.name]
                max_pos=max(max_pos,dist(head,ex["head"])); max_rot=max(max_rot,angle(delta,ex["delta"]))
            heads={b:list(obj.matrix_world @ obj.pose.bones[b].head) for b in d["rig"]["translation_anchors"]}
            if baseline is None: baseline=heads
            anchor_drift=max(anchor_drift,*(dist(heads[b],baseline[b]) for b in heads))
        tol=d["rig"]["pose_tolerance"]
        require(max_pos<=tol and max_rot<=tol and anchor_drift<=d["rig"]["translation_tolerance"],f"roundtrip pose/anchor mismatch {c['id']} pos={max_pos} rot={max_rot} drift={anchor_drift}")
        checks.append({"id":c["id"],"status":"PASS","samples":n+1,"max_position_error":max_pos,"max_rotation_error_rad":max_rot,"max_anchor_drift":anchor_drift,"duration_seconds":n/60})
    write(out,{"status":"PASS","scope":d["mode"]+" Blender FBX reimport only","blender":bpy.app.version_string,"checks":checks,"studio":"BLOCKED"})

def main():
    a=args()
    try:
        if a.mode=="inventory": inventory(a.blend,a.out)
        elif a.mode=="export": export(a.manifest,a.out)
        elif a.mode=="verify": verify(a.manifest,a.exports,a.out)
        print("PASS",a.mode)
    except Blocked as e:
        print("BLOCKED",e); sys.exit(2)
    except Exception:
        traceback.print_exc(); print("FAIL",a.mode); sys.exit(1)
if __name__=="__main__": main()
