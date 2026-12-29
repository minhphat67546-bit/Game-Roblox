# Báo cáo thực thi #82 — v0.1, 29/12/2026

**Kết luận: PASS pipeline Blender trên fixture synthetic; BLOCKED production R15/Studio/runtime.**
Không checkout Git. Baseline pins: base `68f2777ca85a9270217a4f4096ca92ddf74e41bb`; #79 head `1849ad6879481a45e32c5ddcec8c15a56f169f9f`; #80 reference `c0588d7b61cc70abe75b4efd0bfaf3e79ea7c46f`. Không phải head mới; không PR, merge, publish, asset ID, credit hoặc change gameplay.

## Kết quả kiểm thực tế
| Test | Kết quả | Exit | Log |
|---|---|---:|---|
| Blender 4.3.2 tạo .blend synthetic với 10 Action | PASS (demo only) | 0 | 01_demo.log |
| Blender export armature-only ban đầu | PASS export only | 0 | 02a_export_no_bind.log |
| Reimport armature-only ban đầu | **FAIL**: bind pose đã dùng first pose; idle rotation delta sai ~1.68 rad | 1 | 03a_reimport_no_bind_FAIL.log |
| Fix: xuất tiny skinned bind witness cùng rig, re-run exporter | PASS (demo only) | 0 | 02_export.log |
| Blender reimport từng FBX, full sample & bind/rest hierarchy checks | PASS (demo only, 10/10) | 0 | 03_reimport.log |
| Blender inventory source | PASS (demo only) | 0 | 04_inventory.log |
| Python unittest 16 tests | PASS | 0 | 05_unit_tests.log |
| Blank production gate | **BLOCKED đúng kỳ vọng**, rig.blend.path thiếu | 2 | 06_production_gate.log |
| FFmpeg silent 60fps diagnostic video | PASS (439 frames, 7.316667s, 1 video stream only) | 0 | 07_preview.log |
| Blender tạo negative fixture có root motion 0.2 units | PASS fixture | 0 | 08_drift_fixture.log |
| Blender export negative fixture (root drift > 0.0001) | **FAIL đúng kỳ vọng**; không sửa root motion | 1 | 09_drift_expected_FAIL.log |

Lỗi thử nghiệm ban đầu không bị che. FBX final có bind witness tự tạo, không có model game; cần Studio xác nhận editor chấp nhận file có witness. Các output lỗi/trung gian đã loại khỏi ZIP để tránh nhầm. Source script hiện là phiên bản đã sửa. Không tuyên bố Studio PASS.

Lệnh thực tế (run từ gốc gói; khi tái chạy dùng output mới):
```sh
blender -b -t 2 --python-exit-code 1 --python tools/make_demo.py -- --out DEMO_ONLY
python3 tools/make_templates.py
blender -b -t 2 --python-exit-code 1 --python tools/blender_pipeline.py -- inventory --blend DEMO_ONLY/DEMO_ONLY_poses.blend --out DEMO_ONLY/inventory.json
blender -b -t 2 --python-exit-code 1 --python tools/blender_pipeline.py -- export --manifest DEMO_ONLY/DEMO_manifest.json --out DEMO_ONLY/exports
blender -b -t 2 --python-exit-code 1 --python tools/blender_pipeline.py -- verify --manifest DEMO_ONLY/DEMO_manifest.json --exports DEMO_ONLY/exports --out DEMO_ONLY/verify.json
python3 tests/test_contracts.py
python3 tools/contracts.py manifests/production.template.json
python3 tools/preview_samples.py --demo DEMO_ONLY --out DEMO_ONLY/DEMO_joint_preview_silent.mp4
ffprobe -v error -show_entries stream=codec_type,r_frame_rate,nb_frames -show_entries format=duration -of json DEMO_ONLY/DEMO_joint_preview_silent.mp4
blender -b -t 2 --python-exit-code 1 --python tests/make_drift_fixture.py -- --demo DEMO_ONLY --out negative82
blender -b -t 2 --python-exit-code 1 --python tools/blender_pipeline.py -- export --manifest negative82/drift.json --out negative82/export
```

## Số liệu demo (không áp dụng Kiếm Sao thật)

| Role | Samples | Duration demo (s) | Priority demo | Loop demo | Max joint head error | Max rotation difference (rad) | Root drift |
|---|---:|---:|---|---|---:|---:|---:|
| idle | 73 | 1.200000 | Idle | True | 8.22e-07 | 0 | 0 |
| equip | 41 | 0.666667 | Action | False | 6.43e-07 | 0 | 0 |
| light_1 | 33 | 0.533333 | Action | False | 6.3e-07 | 0 | 0 |
| light_2 | 35 | 0.566667 | Action | False | 6.4e-07 | 0 | 0 |
| light_3 | 40 | 0.650000 | Action | False | 7.57e-07 | 0 | 0 |
| heavy | 59 | 0.966667 | Action | False | 8.13e-07 | 0 | 0 |
| block | 61 | 1.000000 | Action | True | 6.22e-07 | 0 | 0 |
| parry | 27 | 0.433333 | Action | False | 6.75e-07 | 0 | 0 |
| dodge | 39 | 0.633333 | Action | False | 7.08e-07 | 0 | 0 |
| hit_reaction | 31 | 0.500000 | Action | False | 6.78e-07 | 0 | 0 |

Total: 439 samples. Max joint-head error 8.221336736758782e-07 Blender units; rotation metric returned 0.0 rad (float precision, not proof of zero physical error); max anchor drift 0.0. Sample verification tolerance .002 units/radians; translation tolerance .0001 units.

## FBX SHA256 (synthetic only)

- DEMO_idle.fbx: `43e0d6b650843c0b25ed019ff12275093ac11921e9a411d9d4323f59c737c1ed`
- DEMO_equip.fbx: `65b22d97120b3fed91cff50260d4edfbfe7459b029dce7d7d093efeadc899012`
- DEMO_light_1.fbx: `6d0bc02e902b525efc75b6401e4cad269b4fdec782cec8df31d03ca0e0dfc1be`
- DEMO_light_2.fbx: `8e663bece94baf91fb925f46cfa8ef18fc59cc8468ea26549085bec9d2141ea5`
- DEMO_light_3.fbx: `3cf1883d6b375988918fb6ac545a9b55f52eb4d7c8e61dd6d4a0249e6755d734`
- DEMO_heavy.fbx: `a9a852de18980175e00e27f915a2ffd7e0e98e0bd985e9ce64133fe527879ceb`
- DEMO_block.fbx: `09a34a9be6845666df245d12301a8eb6ce05ed22c3fb34dd38dddd50f65d5557`
- DEMO_parry.fbx: `206ac066b176d3c21d4421acc0f2f0422b8591463199c6274bf9ce3795dafcb5`
- DEMO_dodge.fbx: `9a3e27c456e37d4332d8e2f4e88f1abca96888fb07e20a8ecbc9eb77d9d36fc2`
- DEMO_hit_reaction.fbx: `fbee0bc616dba8d43ab5b2464ec75fd1beb4b9613afe4610a0c5e8f3deb43920`
- Source .blend: `a75879042c0db5cb341761504c39d93f53ba8219ab21dc1b4cae22daabd05be8`

## Production / integration acceptance
| Acceptance | Status | Missing evidence / action |
|---|---|---|
| AGENTS.md, TEAM-HANDOFF, pinned PR79/80 read | BLOCKED | Public issue read, blob/raw/API/PR not accessible; ask exact files. |
| Preserve existing ST01/BW01/DG01/UN01 | PASS scope-only | Not modified or recreated; no repo checksum comparison possible without sources. |
| R15 project rig match/reimport | BLOCKED | Need actual rig target, mapping, Studio import. Synthetic rig not R15. |
| Pilot actual Kiếm Sao (all ten) grading, retarget, in-game animation behavior | BLOCKED | Need actual rig, source motion, grip, accepted timing/priority/loop. |
| Gameplay marker mapping (incl. any SW01), event import | BLOCKED | Source files + approval; all runtime null. |
| Blender pipeline checks on actual project asset | BLOCKED | Only fixture tested. |
| Studio priority / exact keyframe markers / event signals | BLOCKED | Scripts prepared, no Studio execution. |
| Input unlocked, transitions, foot slide, clipping, 2 clients, Bodycam/mobile | BLOCKED | Studio QA and source required. |
| Preview | PASS limited | Silent synthetic diagnostic joint video, not a character/weapon gameplay demo. |
| License review | PASS scope-only | Origin synthetic; no 3rd party files included. Internal catalog and specific pack files unverified. |
| AnimationId, publish or merge | BLOCKED / out of scope | Owner authorization and later QA; no actions taken. |

## Files and verification
All delivered files appear in SHA256SUMS (relative to package root). This is a review artifact, not repo diff. In Linux run `sha256sum -c SHA256SUMS`. On Windows use Get-FileHash (SHA256) individually or compare with Python hashlib. Archive hashes supplied separately in handoff. No actual project config or asset was copied. Keep DEMO_ONLY isolated. Review README for exact file requests and steps.
