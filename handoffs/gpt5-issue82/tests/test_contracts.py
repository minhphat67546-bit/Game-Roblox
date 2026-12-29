import copy, json, shutil, tempfile, unittest, sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"tools"))
from contracts import *

class ContractTests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(); self.addCleanup(self.tmp.cleanup)
        self.root=Path(self.tmp.name); self.d=read(ROOT/"DEMO_ONLY/DEMO_manifest.json")
        shutil.copy2(ROOT/"DEMO_ONLY/DEMO_ONLY_poses.blend",self.root/"DEMO_ONLY_poses.blend")
        self.path=self.root/"manifest.json"
    def validate(self):
        write(self.path,self.d); return validate(self.path)
    def test_valid_demo(self): self.assertEqual(self.validate()[0]["mode"],"demo")
    def test_blank_production_blocked(self):
        self.d=read(ROOT/"manifests/production.template.json")
        with self.assertRaises(Blocked): self.validate()
    def test_hash_mismatch(self):
        self.d["rig"]["blend"]["sha256"]="0"*64
        with self.assertRaises(Invalid): self.validate()
    def test_fps(self):
        self.d["fps"]=30
        with self.assertRaises(Invalid): self.validate()
    def test_marker_frame_outside(self):
        self.d["clips"][0]["demo_cues"][0]["frame_60"]=1000
        with self.assertRaises(Invalid): self.validate()
    def test_wrong_time(self):
        self.d["clips"][0]["demo_cues"][0]["time_seconds"]=0
        with self.assertRaises(Invalid): self.validate()
    def test_demo_cannot_be_runtime(self):
        self.d["clips"][0]["runtime_markers"]=[]
        with self.assertRaises(Invalid): self.validate()
    def test_marker_namespace(self):
        self.d["clips"][0]["demo_cues"][0]["name"]="UnverifiedMarker"
        with self.assertRaises(Invalid): self.validate()
    def test_cycle(self):
        self.d["rig"]["hierarchy"]["FX_root"]="FX_hips"
        with self.assertRaises(Invalid): self.validate()
    def test_protected_action(self):
        self.d["clips"][0]["action"]="DEMO_ST01"
        with self.assertRaises(Invalid): self.validate()
    def test_missing_action(self):
        self.d["clips"][0]["action"]=None
        with self.assertRaises(Blocked): self.validate()
    def test_missing_clip(self):
        self.d["clips"].pop()
        with self.assertRaises(Invalid): self.validate()
    def test_priority(self):
        self.d["clips"][0]["priority"]="Imaginary"
        with self.assertRaises(Invalid): self.validate()
    def test_unverified_marker_null(self):
        with self.assertRaises(Blocked): marker_list(None,30,"production")
    def test_explicit_empty_markers(self): marker_list([],30,"production")
    def test_production_demo_namespace(self):
        with self.assertRaises(Invalid): marker_list([{"name":"DEMO_NOTE","frame_60":0,"time_seconds":0,"parameter":""}],30,"production")
if __name__=="__main__": unittest.main(verbosity=2)
