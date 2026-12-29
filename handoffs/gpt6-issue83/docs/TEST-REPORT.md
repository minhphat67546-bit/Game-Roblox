# Test report #83 R1 — 29/12/2026
Base reference 68f2777ca85a9270217a4f4096ca92ddf74e41bb; #80 comparison c0588d7b61cc70abe75b4efd0bfaf3e79ea7c46f. No new Git head; archive SHA supplied separately. 
## Ran in isolated execution environment
| Command | Exit | Result / evidence |
|---|---:|---|
| python3 tools/run_fixture.py | 0 | PASS Lua 5.4 syntax parse (including client/demo), executed exact pure core/pool and 56 fixture assertions; tests/fixture.log |
| python3 tools/generate_sfx.py | 0 | PASS 10 original PCM WAVs generated |
| python3 tools/render_preview.py | 0 | PASS offline 2D + original audio MP4 generated |
| ffprobe -v error -show_entries format=duration,size -show_entries stream=codec_name,codec_type,width,height -of json demo/Offline-Concept-MOCK.mp4 | 0 | PASS H264 640x360, AAC, duration 10 seconds; not Studio |
| python3 tools/validate_package.py | 0 | PASS artifact integrity incl. decoded MP4; tests/artifact.log |
## Fixture scope
PASS for exact marker gate, inert production defaults, mock rejected in live, acceptance + phase dedup, all five explicit outcomes, heavy/equip, invalid/missing/late/unmapped event, conflicts, reorder trail off/on, death/character replacement, explicit cancel, watchdog, stale map, capacity/reuse. Synthetic 4/8/16/40 actor cases with Pool cap 4 and Core cap 32; no frame timing, real avatar, networking, FPS or Roblox engine simulated. Lua 5.4 parse is not Luau typecheck. Renderer not executed by these fixture tests.
## BLOCKED — do not count as pass
| Gate | Status | Required evidence |
|---|---|---|
| Exact #82 clip marker/frame manifest | BLOCKED | GPT-5 reviewed export |
| Live authority result adapter (esp. block/parry/overlap/equip/heavy) | BLOCKED | GPT-3/Phát exact contract |
| Luau/Lune runtime tests | BLOCKED | lune/luau absent from this environment; no attempt to download |
| Roblox Studio R15 trail/flash, actual SFX, bodycam | BLOCKED | local test place, licensed approved SoundIds, verified runtime integration |
| PC/mobile emulator, camera settings | BLOCKED | Studio QA, actual owner camera composition |
| 2 clients actor/observer sound and outcome dedup | BLOCKED | Studio two clients, actual server events |
| 4/8/16 real players, FPS before-after | BLOCKED | Studio/device measurement; fixture counts are NOT player or FPS results |
| Real mobile A06/other hardware | BLOCKED | device run, frame logs |
| Build + source/place match + full repo suite | BLOCKED | coordinator checkout and exact QA place SHA; no place edited |
| Independent GPT-1/Astra QA, asset permission/upload | BLOCKED | reviewer and owner approval |
No FAIL in the executed fixture/asset commands. No Studio PASS claimed. Clip preview is concept, not captured from a real game. No merge, publish, no Git write, no actual gameplay test, no credit and no DataStore use.
