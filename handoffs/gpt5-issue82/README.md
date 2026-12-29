# LastCore / Final Evacuation — #82, bàn giao v0.1 (29/12/2026)
**Scope:** Laptop 2 / GPT-5, isolated engineering artifact for Phụng review. Không phải PR, không phải production assets. Không sửa repo, place, server, damage, hitbox, cooldown, timing gameplay, map, UI, VFX/SFX; không publish AnimationId, không tiêu credit. Không có nhạc/audio.

## Tình trạng nguồn
- Issue public: https://github.com/minhphat67546-bit/Game-Roblox/issues/82 — đọc được yêu cầu.
- Base được chỉ định: `68f2777ca85a9270217a4f4096ca92ddf74e41bb`.
- PR #79 head: `1849ad6879481a45e32c5ddcec8c15a56f169f9f`. Bốn clip ST01/BW01/DG01/UN01 đã có theo issue/điều phối; không tải, sửa hay tạo lại.
- PR #80 tham chiếu tích hợp: `c0588d7b61cc70abe75b4efd0bfaf3e79ea7c46f`. Không ghi đè map hoặc place.
- AGENTS.md, docs/TEAM-HANDOFF.md tại base, diff/head PR #79 & #80: **BLOCKED source access**. Đã thử GitHub blob/PR/files/commit, raw.githubusercontent.com và API contents không đăng nhập; web retrieval không trả nội dung. Các SHA trên là pin từ issue/điều phối, không phải checkout hoặc xác minh nội dung commit. Không có Obsidian/internal catalog. Không tạo nhánh hay commit.
- Đọc nguồn kỹ thuật/license trong `SOURCES.md`.

## Phân vùng
| Mục | Ý nghĩa |
|---|---|
| `tools/contracts.py` | Gate offline: file hash, source evidence, hierarchy, đủ 10 Action, 60 Hz, priority/loop, marker names/time/parameter, namespace, clip cũ không đụng. |
| `tools/blender_pipeline.py` | Inventory .blend; export một Action/FBX; kiểm drift; kiểm reimport độc lập từng FBX với sample pose mỗi frame. |
| `tools/make_demo.py` | Tạo 10 pose sketches nguyên bản trên FX synthetic skeleton, không phải Roblox R15, không phải nghệ thuật Kiếm Sao đã duyệt. |
| `DEMO_ONLY/` | .blend, 10 FBX, metadata, sample JSON, verify JSON và silent joint preview. Tuyệt đối không đưa vào production/game. |
| `manifests/production.template.json` | Tất cả mapping/timing gameplay chưa biết = null. Copy template để điền sau review; đừng sửa demo thành production. |
| `manifests/marker_evidence.template.json` | Khuôn chứng cứ marker từ source có thật; không suy ra marker từ cue demo. |
| `manifests/cue_manifest_gpt6.json` | Handoff độc lập cho GPT-6; runtime BLOCKED; demo cue riêng. |
| `studio/` | Script Command Bar đọc inventory / audit KeyframeSequence; observer track QA tùy chọn. Chưa chạy Studio. |
| `tests/`, `evidence/`, `REPORT.md`, `SHA256SUMS` | Test, log cả lỗi ban đầu, báo cáo và hashes. |

## 1. Chạy kiểm tra demo
Đã chạy Blender **4.3.2** và Python 3.12.16 trên môi trường artifact. Không cần plugin, Git, Roblox account, network hay credit. Windows: thay `blender` bằng đường dẫn Blender.exe (đặt trong dấu nháy nếu có khoảng trắng), `python3` bằng `py -3`; chạy từ thư mục gốc gói. Sử dụng thư mục output mới vì exporter từ chối ghi đè.

```sh
python3 tests/test_contracts.py
python3 tools/contracts.py DEMO_ONLY/DEMO_manifest.json
blender -b -t 2 --python-exit-code 1 --python tools/blender_pipeline.py -- inventory --blend DEMO_ONLY/DEMO_ONLY_poses.blend --out inventory_local.json
blender -b -t 2 --python-exit-code 1 --python tools/blender_pipeline.py -- export --manifest DEMO_ONLY/DEMO_manifest.json --out local_demo_export
blender -b -t 2 --python-exit-code 1 --python tools/blender_pipeline.py -- verify --manifest DEMO_ONLY/DEMO_manifest.json --exports local_demo_export --out local_demo_verify.json
python3 tools/contracts.py manifests/production.template.json
```

Lệnh cuối **phải exit 2 BLOCKED**. Python gate: 0 PASS, 1 FAIL (invalid or mismatch), 2 BLOCKED (missing inputs). Blender script cũng chủ động báo PASS/FAIL/BLOCKED; coi log + exit code cùng nhau, không lấy sự tồn tại FBX dở dang làm PASS. Sau FAIL không tái sử dụng output cũ; dùng thư mục mới. Không gọi export trên file chưa được review.

Tái sinh fixture demo ở thư mục mới (sẽ có demo timing/priority/loop riêng):
```sh
blender -b -t 2 --python-exit-code 1 --python tools/make_demo.py -- --out fresh_demo
blender -b -t 2 --python-exit-code 1 --python tools/blender_pipeline.py -- export --manifest fresh_demo/DEMO_manifest.json --out fresh_demo/exports
blender -b -t 2 --python-exit-code 1 --python tools/blender_pipeline.py -- verify --manifest fresh_demo/DEMO_manifest.json --exports fresh_demo/exports --out fresh_demo/verify.json
```
Video chẩn đoán (tùy chọn; cần Pillow + FFmpeg đã cài): `python3 tools/preview_samples.py --demo fresh_demo --out fresh_demo/preview.mp4`. Video là hai projection các joint samples, không render avatar/mesh hoặc Studio và không minh chứng độ đẹp/foot planting. Không audio.

## 2. Input production còn thiếu — gửi đúng file, không gửi credential
1. **AGENTS.md**, **docs/TEAM-HANDOFF.md** từ pin base; PR #79 file list/diff hoặc snapshot chứa rig .blend gốc có thể chỉnh sửa, danh sách Action (chỉ inventory 4 clip cũ), FBX metadata/export preset, report import/permission hiện có. PR #80 file list/diff hoặc trích phần animation integration và rig target; chỉ cần phần liên quan. Gửi thêm 1–3 ghi chú Obsidian liên quan nếu có.
2. **Baked target R15 .blend thật**, armature object name, bone hierarchy và rest matrices, scale/axis, danh sách root/translation anchors được reviewer xác nhận; file source action/rig nếu retarget từ kit khác; vị trí grip / handedness / weapon attachment và test target. Nếu rig có constraints/IK/NLA/drivers, cung cấp bản baked deform Actions, giữ source original riêng; chưa tự retarget.
3. **R15 target rig snapshot** .rbxm/.rbxmx hoặc Studio inventory JSON từ `studio/inventory_r15.command.lua` (chỉ Output). Cần Motor6D Name, Part0, Part1, C0/C1, rest pose, exact bone→Motor6D/pose mapping; liệt kê Pose names riêng cho audit. Chỉ rig test copy, không place chuẩn.
4. **Nguồn gameplay/timeline hiện có** từ GPT-3: file Lua/Luau cấu hình animation và nơi sử dụng marker, mapping animation role/ID/loop/priority, tên marker đúng từng ký tự, parameter, frame/time gốc, action source range. Nếu có marker trong KeyframeSequence/AnimSaves, cung cấp local export/trích xuất. Cần SHA/revision và file source, không chỉ screenshot; nếu source timing không đúng lưới 60 Hz, dừng xin mapping chính xác, không làm tròn. **Không giả marker, không dùng SW01 khi chưa có source**.
5. Xác nhận license/các file được phép phân phối: bản license local, URL nguồn, version, SHA256; reviewer duyệt Action/clip. Đối với Studio: quyền dùng AnimationId đã được cấp để QA sau này (không upload/publication trong gói này).

## 3. Điền cấu hình / xuất production sau khi có đủ input
- Chạy inventory .blend trước, so khớp exact names và parent names với target. Inventory hiển thị pose markers nhưng không tự hiểu chúng là gameplay events.
- Copy `production.template.json` thành file riêng ở thư mục review. Paths tương đối với thư mục manifest (có thể dùng absolute path trên máy chạy); file hash là SHA256 byte chính xác. Tạo evidence JSON riêng theo template, paths trong source_files tương đối với evidence JSON. `source_revision` phải khớp ở cả hai. Mỗi evidence.clips[id] phải có đúng bảy trường: id, action, start_frame, end_frame, priority, loop, runtime_markers. Các giá trị phải được reviewer đối chiếu trực tiếp với source file, không tự suy diễn.
- `runtime_markers: null` = chưa biết; `[]` chỉ khi chứng cứ xác nhận clip không có marker. Marker record gồm `name`, `frame_60` nguyên (0-based relative), `time_seconds=frame_60/60`, `parameter` string nguyên văn (có thể rỗng). Frame Blender = start_frame + frame_60; duration=(end-start)/60; sample count=end-start+1. Không cue demo nào có nghĩa contact.
- `rig.hierarchy`: object map bone→parent bone hoặc null. `translation_anchors`: all top-level bones + các bone locomotion anchor theo reviewer; không đoán tên. `translation_tolerance` (Blender units <= .001), `pose_tolerance` (position units + radians <= .002) phải được reviewer chọn phù hợp. `rig.studio.bone_to_motor_or_pose` map exact bone names tới exact unique target identifier; tool gate không thể chứng minh semantic mapping. File inventory thật & reviewer phải xác nhận. Hạn chế: tool hiện yêu cầu 1-1 mapping toàn bộ xương xuất; nếu rig có helper không map được thì cung cấp deform-only bake hoặc thiết kế adapter sau review, không tự bỏ xương.
- `asset_provenance`: CC0-1.0 hoặc ORIGINAL_PROJECT_AUTHORIZED, mô tả, origin và file license evidence có hash. Tool kiểm hashes/bằng chứng cơ học, không tự chứng minh license/legal permission hoặc reviewer thực sự đã đối chiếu source. Duyệt người là bắt buộc.
- Exporter chỉ nhận rig top-level, matrix object identity, 60Hz đã có, single Action slot, không active NLA / armature drivers / bone constraints; reject scale motion. Không đổi fps (đổi fps mà không scale keys sẽ đổi timing). Không tự bỏ root displacement; **reject drift** vượt tolerance ở tất cả mẫu, không sửa motion. Không hỗ trợ retarget khác skeleton tự động. Cần bake rõ ràng trên bản sao target rig, hiệu chỉnh bind axes và rig scale dưới review.
- FBX: một animation take/clip, lấy selected armature + generated LC82_BIND_WITNESS (tiny skinned tetra per bone to preserve bind pose), global_scale=1, axis -Z forward/Y up, no leaf bones, bake all bones, no all-actions/NLA, one frame step, simplify=0, forced endpoints. Witness là synthetic kỹ thuật, không import làm mesh game. Vì tool chỉ kiểm Blender roundtrip, Studio có thể yêu cầu preset khác; nếu reject witness hoặc orientation, báo FAIL/BLOCKED, không đổi timing hoặc map. Không sửa original blend.
- Kiểm Blender reimport: parent hierarchy, action duration, bind rest heads, joint heads từng mẫu, rest-relative world quaternion deltas mỗi frame, root translation anchors, loop endpoints; không là chứng minh foot contact/collider/animation weight/mesh deformation. Hạn chế: scale check không phải shear decomposition; exact FBX fidelity ngoài các sample 60 Hz không được bảo đảm. Pose rotation metric dùng Blender float quaternion, sai số rất nhỏ có thể làm tròn 0. Đây không phải retarget proof.
- Dùng cùng lệnh export/verify ở trên nhưng với production manifest được review, output mới. Nếu bất kỳ gate nào FAIL/BLOCKED, stop và đưa log cho Phụng. Không copy demo FBX sang production.

## 4. Studio R15 — chỉ local QA, chưa chạy
1. Phụng mở **place QA riêng** / bản sao rig R15 đúng target. Dùng inventory script trên selected rig, đối chiếu mapping với Blender và confirm R15 + Animator. Không chạy trên place chuẩn.
2. Animation Editor / Clip Editor: chọn đúng target rig, menu import animation từ FBX. Nếu Studio có prompt root pose, kiểm tra rig source; không chọn tùy tiện. Nếu Studio cảnh báo 60Hz so với timeline 30fps, không snap/retime; đối chiếu mốc giây thực và dừng nếu không giữ được exact marker. Dùng editor preview để kiểm pose, hierarchy và grip, giữ pipeline nguyên.
3. FBX không được coi là carrier Roblox event marker. Sau import, thêm/đối chiếu **chỉ** event đã duyệt trong manifest ở giây chính xác; giữ parameter, priority và loop như source. Không thêm demo cue vào runtime. Save local trong Animation Editor, không Save to Roblox/publish. Nếu local clip là CurveAnimation thay vì KeyframeSequence, audit script này BLOCKED; cần adapter audit chính xác riêng hoặc kiểm thủ công trước khi chuyển đổi.
4. Chọn rig Model và local KeyframeSequence cùng lúc. Copy script `audit_sequence.command.lua`, thay EXPECTED_JSON bằng approved data; `pose_names` là danh sách exact Pose names, không phải tự suy từ Motion. Script read-only: kiểm duration, priority, loop, Pose name coverage, marker count/name/parameter/time <=1ms; không xác minh motor pose transforms, hierarchy runtime; QA manual đối chiếu thêm. Ghi Output. Không chấp nhận rounding 1 frame.
5. Khi owner cung cấp existing permitted AnimationId/track ở QA sandbox, observer có thể gắn vào **existing** AnimationTrack trước khi play (không tự play/load/upload, không thay priority) để ghi event observed. Kiểm track length, priority, loop, marker count/param trên mỗi client; TimePosition tại callback có jitter nên không thay thế audit frame dữ liệu. Sau test disconnect. Không thay input handlers hoặc combat logic. Không test DataStore thật.
6. QA độc lập: idle↔move, equip, light 1→2→3, heavy, block/parry, dodge, hit reaction; grip/feet/transition (no clipping, sliding, jitter), no input lock, priority blending với locomotion, kiểm 2 clients + Bodycam/mobile. Record clip/log/ảnh; nếu chưa có permission/Studio/approved marker source thì BLOCKED. Không merge/publish.

## 5. Handoff GPT-6
File cue riêng có hai mảng `runtime` (tất cả null và BLOCKED) và `demo_only` (frame note cho thử reading/visualization). GPT-6 chỉ được dùng demo cho visualization độc lập; không bind sang VFX/SFX runtime. Sau khi source approved, tạo manifest runtime mới từ source, thống nhất GPT-3/6, giữ đúng frame/time/parameter và ID đã được cấp; không tự đoán.

## 6. Review/PR
Phụng review AGENTS/HANDOFF và SHA, chạy test trên máy phù hợp, tạo nhánh riêng theo issue từ exact #79/approved base (không thực hiện trong gói). Chỉ commit code/license/asset được duyệt; DEMO_ONLY nên giữ làm QA fixture tách biệt, không gộp game runtime. Draft PR riêng để Phát/Astra QA và duyệt; không merge/publish.
