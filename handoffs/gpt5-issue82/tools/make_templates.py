"""Build blank production contract and isolated GPT-6 cue handoff."""
import sys
from pathlib import Path
from contracts import *
root=Path(__file__).resolve().parent.parent
demo=read(root/"DEMO_ONLY/DEMO_manifest.json")
base={"base":BASE,"pr79_head":HEAD79,"pr80_reference":REF80}
prod={"schema_version":1,"mode":"production","fps":60,"baseline":base,"reviewer":None,"source_revision":None,
"rig":{"blend":{"path":None,"sha256":None},"armature":None,"hierarchy":None,"translation_anchors":None,"translation_tolerance":None,"pose_tolerance":None,
"studio":{"rig_type":"R15","export_or_inventory":{"path":None,"sha256":None},"bone_to_motor_or_pose":None}},
"asset_provenance":{"license":None,"description":None,"source_url_or_origin":None,"license_evidence":{"path":None,"sha256":None}},
"marker_evidence":{"path":None,"sha256":None},
"clips":[{"id":i,"action":None,"start_frame":None,"end_frame":None,"loop":None,"priority":None,"runtime_markers":None,"demo_cues":None} for i in PILOT]}
write(root/"manifests/production.template.json",prod)
write(root/"manifests/marker_evidence.template.json",{"source_revision":None,"source_files":[],"clips":{}})
cue={"schema_version":1,"issue":82,"baseline":base,"status":"BLOCKED_RUNTIME_SOURCE","fps":60,
     "time_origin":"frame_60=Blender action frame-start_frame; seconds=frame_60/60",
     "runtime_policy":"No verified gameplay events. Null means unknown, not empty. Do not wire demo cues into VFX/SFX/gameplay.",
     "demo_policy":"Only synthetic pose-note timeline; no semantic contact, no integration. Priority/loop/duration are demo-only.",
     "runtime":[{"id":i,"status":"BLOCKED","action":None,"duration_seconds":None,"priority":None,"loop":None,"runtime_markers":None,"source":None,"animation_id":None} for i in PILOT],
     "demo_only":[{"id":c["id"],"action":c["action"],"duration_seconds":(c["end_frame"]-c["start_frame"])/60,"priority":c["priority"],"loop":c["loop"],"cue":c["demo_cues"],"source":"original synthetic demo","license":"ORIGINAL_SYNTHETIC_DEMO","studio_verified":False} for c in demo["clips"]]}
# Include test artifact provenance only if generated exporter/reimport reports exist.
export_path=root/"DEMO_ONLY/exports/export_report.json"
verify_path=root/"DEMO_ONLY/verify.json"
if export_path.is_file() and verify_path.is_file():
    export=read(export_path); verify=read(verify_path)
    if export.get("status")=="PASS" and verify.get("status")=="PASS":
        byid={r["id"]:r for r in export["records"]}
        for row in cue["demo_only"]:
            record=byid[row["id"]]
            row.update({"rig":demo["rig"]["armature"],"blend_sha256":demo["rig"]["blend"]["sha256"],
                "fbx_file":record["file"],"fbx_sha256":record["sha256"],"blender_roundtrip":"PASS_SYNTHETIC_ONLY"})
write(root/"manifests/cue_manifest_gpt6.json",cue)
