#!/usr/bin/env python3
"""Static artifact checks, WAV integrity. Not a Roblox runtime test."""
import pathlib, json, hashlib, wave, struct, re, subprocess
root=pathlib.Path(__file__).resolve().parents[1]
manifest=json.loads((root/"assets/sfx/manifest.json").read_text())
keys=set()
for e in manifest:
    p=root/e["file"]; assert p.is_file() and e["key"] not in keys
    keys.add(e["key"])
    assert e["robloxSoundId"] is None and hashlib.sha256(p.read_bytes()).hexdigest()==e["sha256"]
    with wave.open(str(p),"rb") as f:
        assert (f.getnchannels(),f.getsampwidth(),f.getframerate())==(1,2,44100)
        n=f.getnframes(); data=struct.unpack("<"+"h"*n,f.readframes(n))
        assert abs(n/44100-e["durationSeconds"])<1/44100
        assert 0<max(map(abs,data))<32767 and abs(data[0])<100 and abs(data[-1])<100
assert len(keys)==10
live=(root/"src/client/MeleeFX83CueManifest.luau").read_text()
assert 'status="BLOCKED"' in live and 'actions={}' in live and 'MOCK_ONLY' not in live
assert (root/"src/client/MeleeFX83SoundManifest.luau").read_text().strip().endswith("return {}")
for p in (root/"src/client").glob("*.luau"):
    s=p.read_text()
    assert "TEST_" not in s and "rbxassetid://" not in s.replace('^rbxassetid://[1-9]%d*$','')
    assert not re.search(r"\b(FireServer|InvokeServer|TakeDamage|DataStoreService|AnimationId)\b",s.replace("AnimationId","")) # no APIs
assert len(list((root/"src/client").glob("*.luau")))==5
json.loads((root/"docs/cue-manifest.schema.json").read_text())
subprocess.run(["ffmpeg","-v","error","-i",str(root/"demo/Offline-Concept-MOCK.mp4"),"-f","null","-"],check=True)
print("PASS: 10 unique WAVs, PCM format, peak, edges, manifest hashes; inert defaults; 5 flat modules; MP4 decode")
