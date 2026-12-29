"""Offline strict manifest gate. Never infers production metadata."""
import argparse, hashlib, json, math, re, sys
from pathlib import Path

PILOT = ("idle","equip","light_1","light_2","light_3","heavy","block","parry","dodge","hit_reaction")
PRIORITIES = {"Core","Idle","Movement","Action","Action2","Action3","Action4"}
PROTECTED = {"ST01","BW01","DG01","UN01"}
BASE = "68f2777ca85a9270217a4f4096ca92ddf74e41bb"
HEAD79 = "1849ad6879481a45e32c5ddcec8c15a56f169f9f"
REF80 = "c0588d7b61cc70abe75b4efd0bfaf3e79ea7c46f"
class Blocked(Exception): pass
class Invalid(Exception): pass

def require(cond, msg):
    if not cond: raise Invalid(msg)
def need(value, msg):
    if value is None or value == "" or value == [] or value == {}: raise Blocked(msg)
    return value
def digest(path):
    with open(path,"rb") as f: return hashlib.file_digest(f,"sha256").hexdigest()
def read(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))
def write(path, obj):
    Path(path).write_text(json.dumps(obj,indent=2,ensure_ascii=False,allow_nan=False)+"\n",encoding="utf-8")
def finite(x): return type(x) in (int,float) and math.isfinite(x)
def file_ref(base, ref, label):
    need(ref,label+" missing")
    require(isinstance(ref,dict),label+" must be object")
    path = (base / need(ref.get("path"),label+".path")).resolve()
    if not path.is_file(): raise Blocked(label+" missing file: "+str(path))
    sha = need(ref.get("sha256"),label+".sha256")
    require(isinstance(sha,str) and re.fullmatch("[0-9a-f]{64}",sha),label+" invalid SHA256")
    require(digest(path)==sha,label+" SHA256 mismatch")
    return path

def marker_list(markers, n, mode):
    need(markers if markers is None else {"present":True},"marker list unknown; use [] only if source proves no events")
    require(isinstance(markers,list),"markers must be list")
    seen=set()
    last=-1
    for m in markers:
        require(isinstance(m,dict),"marker must be object")
        name=m.get("name"); frame=m.get("frame_60"); secs=m.get("time_seconds")
        require(isinstance(name,str) and bool(name.strip()),"invalid marker name")
        require(type(frame) is int and 0<=frame<=n,"marker outside clip")
        require(finite(secs) and abs(secs-frame/60)<1e-9,"marker time != frame_60/60")
        require(isinstance(m.get("parameter"),str),"marker parameter required (empty string allowed)")
        require(frame>=last,"marker order must follow frame")
        require((name,frame,m["parameter"]) not in seen,"duplicate marker tuple")
        require(name.startswith("DEMO_") == (mode=="demo"),"demo/runtime marker namespace violation")
        seen.add((name,frame,m["parameter"])); last=frame

def validate(path):
    path=Path(path).resolve(); d=read(path); base=path.parent
    require(d.get("schema_version")==1,"unsupported schema")
    mode=d.get("mode"); require(mode in ("demo","production"),"unknown mode")
    require(d.get("fps")==60,"only 60 Hz source; do not change scene fps to retime")
    require(d.get("baseline")=={"base":BASE,"pr79_head":HEAD79,"pr80_reference":REF80},"pinned baseline mismatch")
    rig=need(d.get("rig"),"rig config missing")
    blend=file_ref(base,rig.get("blend"),"rig.blend")
    require(blend.suffix.lower()==".blend","source must be .blend")
    arm=need(rig.get("armature"),"exact armature name missing")
    require(isinstance(arm,str),"armature name invalid")
    hierarchy=need(rig.get("hierarchy"),"exact bone hierarchy missing")
    require(isinstance(hierarchy,dict) and all(isinstance(k,str) and (v is None or isinstance(v,str)) for k,v in hierarchy.items()),"invalid hierarchy")
    for name,parent in hierarchy.items():
        chain={name}
        while parent is not None:
            require(parent in hierarchy and parent not in chain,"invalid/cyclic bone hierarchy")
            chain.add(parent); parent=hierarchy[parent]
    anchors=need(rig.get("translation_anchors"),"in-place translation anchors missing")
    require(isinstance(anchors,list) and len(set(anchors))==len(anchors) and all(a in hierarchy for a in anchors),"unknown or duplicate anchor")
    require(all(k in anchors for k,v in hierarchy.items() if v is None),"all top-level bones must be translation anchors")
    tol=rig.get("translation_tolerance")
    require(finite(tol) and 0<tol<=0.001,"translation tolerance must be positive <= .001 Blender units")
    pose_tolerance=rig.get("pose_tolerance")
    require(finite(pose_tolerance) and 0<pose_tolerance<=0.002,"pose tolerance must be positive <= .002 Blender units/radians")
    source=need(d.get("asset_provenance"),"asset provenance missing")
    require(source.get("license") in ("CC0-1.0","ORIGINAL_PROJECT_AUTHORIZED","ORIGINAL_SYNTHETIC_DEMO"),"source license not verified")
    require(bool(need(source.get("description"),"source description missing")),"invalid source")
    if mode=="production":
        require(source["license"]!="ORIGINAL_SYNTHETIC_DEMO","demo cannot be production")
        need(source.get("source_url_or_origin"),"origin missing")
        file_ref(base,source.get("license_evidence"),"license evidence")
        need(d.get("reviewer"),"explicit project reviewer required")
        need(d.get("source_revision"),"actual source revision missing")
        evidence_path=file_ref(base,d.get("marker_evidence"),"marker evidence")
        evidence=read(evidence_path)
        require(evidence.get("source_revision")==d["source_revision"],"marker source revision mismatch")
        need(evidence.get("source_files"),"marker source files required")
        for i,ref in enumerate(evidence["source_files"]): file_ref(evidence_path.parent,ref,f"marker source[{i}]")
        require(isinstance(evidence.get("clips"),dict),"marker evidence clips missing")
        studio=need(rig.get("studio"),"R15 target evidence missing")
        require(studio.get("rig_type")=="R15","R15 required")
        file_ref(base,studio.get("export_or_inventory"),"Studio rig inventory/export")
        need(studio.get("bone_to_motor_or_pose"),"explicit Studio bone/pose mapping required")
        mapping=studio["bone_to_motor_or_pose"]
        require(isinstance(mapping,dict) and set(mapping)==set(hierarchy) and all(isinstance(v,str) and v.strip() for v in mapping.values()) and len(set(mapping.values()))==len(mapping),"mapping must cover every exported bone uniquely")
    clips=d.get("clips")
    require(isinstance(clips,list) and len(clips)==len(PILOT) and {c.get("id") for c in clips}==set(PILOT),"need precisely ten pilot roles")
    actions=set()
    for c in clips:
        ident=c["id"]; action=need(c.get("action"),ident+": exact Action name missing")
        require(isinstance(action,str) and action not in actions,"invalid/reused Action")
        require(action.upper() not in PROTECTED and not any(p in action.upper() for p in PROTECTED),"reserved #79 action")
        require(action.startswith("DEMO_") == (mode=="demo"),"demo/action namespace mismatch")
        actions.add(action)
        start=need(c.get("start_frame"),ident+": start frame missing"); end=need(c.get("end_frame"),ident+": end frame missing")
        require(type(start) is int and type(end) is int and 0<=start<end<=100000 and end-start<=3600,"invalid frame bounds (limit 60s)")
        require(type(c.get("loop")) is bool,"loop must be explicit bool")
        priority=need(c.get("priority"),ident+": priority missing")
        require(priority in PRIORITIES,"unknown Roblox priority")
        markers=c.get("demo_cues" if mode=="demo" else "runtime_markers")
        marker_list(markers,end-start,mode)
        if mode=="demo":
            require(c.get("runtime_markers") is None,"demo must not declare gameplay markers")
        else:
            require(c.get("demo_cues") in (None,[]),"demo cues not allowed in production")
            record=need(evidence["clips"].get(ident),ident+": source record absent")
            fields={k:c[k] for k in ("id","action","start_frame","end_frame","priority","loop","runtime_markers")}
            require(record==fields,ident+": evidence differs from manifest")
    return d,blend

def cli():
    a=argparse.ArgumentParser(); a.add_argument("manifest"); args=a.parse_args()
    try: d,b=validate(args.manifest); print("PASS manifest structural and file-hash gate:",d["mode"],b); return 0
    except Blocked as e: print("BLOCKED:",e); return 2
    except (Invalid,ValueError,TypeError,KeyError,OSError) as e: print("FAIL:",e); return 1
if __name__=="__main__": sys.exit(cli())
