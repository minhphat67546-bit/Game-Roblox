# Final Evacuation / LastCore — #83 · GPT-6 Laptop 2 · R1

**29/12/2026 | Gói module độc lập để Phụng review. Không phải patch tích hợp LIVE.**

- Issue: https://github.com/minhphat67546-bit/Game-Roblox/issues/83
- Base phát triển: `68f2777ca85a9270217a4f4096ca92ddf74e41bb`.
- Base đối chiếu QA #80: `c0588d7b61cc70abe75b4efd0bfaf3e79ea7c46f` (chưa duyệt).
- PR #68 review: head `deded18226b6146646f7ab0e83024ae107947bf9`; không merge, không copy code PR.
- Head mới: **N/A** (ZIP, chưa commit, không có Git mutation). Branch đề xuất của Phụng: `phung/gpt6-melee-vfx-sfx`, chỉ sau chốt base với Phát.
- Chủ sở hữu #83: Phụng, GPT-6; GPT-5 sở hữu #82; Phát/Astra duyệt. Không có credential, không publish, không sửa place.
- Trạng thái: **CÓ CODE + fixture PASS ngoài Roblox; BLOCKED tích hợp #82 / authority / SoundId / Studio.**

## Nội dung
| Tệp | Công việc |
|---|---|
| src/client/MeleeFX83.luau | Client renderer, trail, burst, audio bank, lifecycle, shake offset, options, telemetry |
| src/client/MeleeFX83CueCore.luau | Admission/manifest/cue/outcome, replay, lifecycle; không dùng Roblox API |
| src/client/MeleeFX83Pool.luau | Pool có cap, cancel/expire/reuse |
| src/client/MeleeFX83CueManifest.luau | BLOCKED rỗng (không tên marker/frame/AnimationId giả) |
| src/client/MeleeFX83SoundManifest.luau | Rỗng (không SoundId giả) |
| tests/core83.luau, mock_manifest.luau | Fixture riêng; 56 assertions |
| demo/MockStudio.client.luau | Demo cue tự tạo, CHỈ cài trong place thử trắng; chưa chạy Studio |
| demo/Offline-Concept-MOCK.mp4 | Clip 2D minh họa 10 hiệu ứng và chính WAV gốc; không phải quay Studio |
| assets/sfx/ | 10 PCM WAV riêng, manifest quyền/hash; không nhạc |
| docs/ | Source audit, schema/mapping, test report, license; SHA256SUMS ở root |

## Source thật và ranh giới
Source cả hai mốc đã truy cập read-only, xem docs/SOURCE-REVIEW.md. Source hiện tại có đường `net.OnClientEvent` trong LootHUD: accepted strike/miss/whiff chỉ animate khi `character`, `actor`, `ready` hợp lệ; animation dùng `swingWeapon or weapon or 0`. Animation có dedup riêng, nhưng nhánh VFX/SFX cũ nằm ngoài kết quả dedup đó. Khái niệm `ready` mới được chứng minh là giá trị số tăng được dùng cho dedup ở client, **chưa chứng minh là action sequence duy nhất toàn phiên**. Không biến `ready` thành thời lượng, không dùng timestamp delay của PR #68.

Pilot này không tự subscribe remote, không gọi `FireServer`, không thay damage/hitbox/cooldown/state, rig/animation, UI, map, camera controller, asset ID, playlist. Không tự suy từ `weapon==-1` rằng là overlap; source dùng jostle, cần owner xác nhận. Không suy `block/parry/heavy` từ khoảng cách, phím, animation, dot product hoặc màu hiệu ứng. Outcome cần authority tường minh. Không tạo target thay thế nếu thiếu impact position.

## Lắp đặt (chỉ sau review)
1. Checkout bản QA cách ly do Phát chốt; verify SHA, chọn **đúng cây source runtime** (`src/client` vs `evacuation/src/client`). #80 có cả hai cây. Không chép đè place cũ. Năm module phẳng này phù hợp pattern `src/client/*.luau` của build.py root. Chưa kiểm build/pack trên checkout thật.
2. Đưa năm module vào cùng container StarterPlayerScripts với tên basename như trên. Không chép tests/demo vào runtime. Không thay router cũ trong R1. Manifest live mặc định không có action nào nên không có playback.
3. GPT-5 cung cấp clip/version, **tên marker chính xác + frame60** thực, clip mapping action nhẹ/nặng/equip/tay không, nguồn SHA và quyền clip. Convert sang schema docs/cue-manifest.schema.json rồi duyệt với GPT-3/Phát. Frame60 chỉ metadata kiểm toán; renderer **không hẹn giờ theo frame**. Runtime adapter gọi cue đúng callback marker đã xác minh (hoặc tín hiệu tương đương đã duyệt).
4. GPT-3 xác nhận identity action/seq/actor/character/map scope, outcome (hit/miss/block/parry/overlap), impact position chính xác và equip acceptance từ luồng thật. Khi chưa có explicit outcome, không render impact. Không thêm remote/server payload trong #83. Nếu contract chưa có, giữ nhánh tương ứng BLOCKED.
5. Chọn duy nhất một owner cho cosmetic. PR #68 đã có tách launch/contact; source `WeaponMotion` và ItemModels hiện có trail kiếm. `ownTrail=false` mặc định để giữ trail hiện tại. Chỉ bật nếu #82/owner đã ngắt trail cũ đúng pilot và cung cấp **hai Attachment thật** theo grip/fist (không thêm vào rig thật từ module). Reviewer cần ngắt đường VFX/SFX combat cũ tương ứng nếu chuyển sang pilot mới, tránh double sound/impact; **giữ nguyên animation, UI hitmarker, cooldown và say**. Ngoài pilot vẫn giữ hành vi cũ. R1 không patch LootHUD/FieldView/LootFeedback/ItemModels. Không bật cả hai đường đồng thời, kể cả fallback.
6. Âm thanh: kiểm quyền Roblox trên bản test của Phát, upload/import chỉ khi được phép. WAV không tự phát được bằng SoundId local; sau duyệt mới map key tới `{approved=true, uri="rbxassetid://<ID thật>", provenance="<manifest/quyền/owner>"}` trong manifest. Placeholder chỉ trong README, không trong module. Voice unloaded/denied bỏ qua tại cue, không retry phát muộn. Không phát BGM hay động vào playlist.
7. Owner camera lấy `fx:sampleShake()` rồi ghép vào **base CFrame mới mỗi frame**, không tích lũy. Mặc định tắt; không dùng binding riêng tranh chấp bodycam. Nếu chưa có điểm ghép an toàn giữ tắt. Owner setting truyền `setOptions`; không sửa UI. Khi destroy/reset/cancel scene nhớ gọi lifecycle. Chạy gate test trước khi mở draft PR, không merge/publish.

## Hợp đồng API nội bộ đề xuất (KHÔNG phải payload server hiện có)
- `Client.new({epoch, mapRoot, manifest?, sounds?, enabled?, sound?, reduced?, mobile?, shake?, ownTrail?})`: một instance duy nhất/client. Mode mặc định live; `mode="mock"` chỉ demo. Cần LocalPlayer có humanoid sống, root thuộc Workspace. Nếu local spawn chưa sẵn sàng, reset với scope mới khi spawn xong.
- `accept({epoch, actor, character, seq, action, outcome?})`: chỉ gọi từ ingress đã xác nhận. actor là UserId, character phải là Character hiện tại còn sống, seq finite tăng nghiêm ngặt mỗi actor trong scope; action key chính xác theo manifest; outcome optional nhưng enum phải rõ. Không dùng input local.
- `resolve({epoch,actor,character,seq,outcome})`: nguồn gameplay xác thực, đến trước marker outcome; lần đầu bất biến, conflict/replay bị từ chối. Nếu outcome thiếu khi marker tới, marker tiêu thụ nhưng không phát; late result không phát lại.
- `cue({epoch,actor,character,seq,phase,marker,context?})`: adapter marker gắn identity đã chấp nhận; phase thuộc whitelist manifest. `context.position` là Vector3 vị trí contact xác thực đối với hit/block/parry/overlap. Miss/swing/equip chỉ vị trí tay actor. Trail cần `context.attachment0`, `attachment1` thật thuộc character. Không thực thi cue từ client input. Mỗi phase một lần/attack; marker sai/old/scope mismatch không play. Nếu animation lặp nhiều valid marker cùng phase cần version hợp đồng mới, không tự tăng số lần.
- `cancelActor(actor,character?)`: animation interruption/unequip; death/stale character được detect trong heartbeat. `reset(epochMới,mapRootMới)`: gọi ngay đổi map/map revision/respawn kể cả root giữ nguyên; scope token không được tái sử dụng. Adapter phải giữ epoch gắn lúc ingress, **không retag callback trễ sang epoch mới**. Không suy map scope từ time/client proximity. `destroy()`: disconnect, stop audio, clear/destroy folder; gọi khi owner teardown.
- `setOptions({enabled?,sound?,reduced?,shake?,gain?})`: enabled tắt toàn bộ FX, sound mute tức thì, reduced xoá trail/giảm burst, gain 0..1 (chỉ voice tiếp theo). `stats()`: accepted/played/rejected/capacity, burst/trail active/peak, audioPlayed/audioDropped/audioPeak. `played` nghĩa sink được gọi, không chứng minh render/load thành công.
- `sampleShake()`: CFrame offset nhỏ, chỉ local hit/parry hợp lệ, không ghi camera.

## Ngân sách (định mức thiết kế, không phải FPS)
| | Desktop | Mobile hoặc reduced |
|---|---:|---:|
| Burst active | 8 | 4 |
| Part mỗi burst | 6 | mobile 6; reduced tối đa 2 hiển thị |
| Trail đồng thời | 4 | mobile 2; reduced 0 |
| Sound đồng thời | 4 | 2 |
| Fixed audio voices (approved keys) | tối đa 10 | tối đa 10 |
| Emitter / light | 0 / 0 | 0 / 0 |
| Shake (local actor) | tối đa .48° | mobile nhân .35; reduced = 0; mặc định tắt |
| Culling | 90 stud VFX / 60 stud SFX | như desktop |

Desktop tối đa 48 burst Part + 4 trail anchor Part + 8 Attachment + 4 Trail + 10 audio Part/Sound (chỉ nếu đủ ID); mobile 24+2+4+2+10 tương ứng. Pool cố định lúc init, không clone mỗi cue; hết chỗ thì drop mới. Lifetime burst .14–.23s, trail decay .13s, audio watchdog 1s, trail watchdog 2s, attack watchdog 5s — **lifetime an toàn trang trí, không phải timing gameplay/animation**. Render bằng Heartbeat, không per-effect task.delay/tween. Culling/volume/shape là thông số pilot cần cân bằng. Lịch sử 32 actor/scope, fail closed nếu hơn (kể cả actor churn); reset scope có chủ đích, không evict làm lọt replay. Attack mới cùng actor dừng effect sequence cũ, tránh đuôi stale; cần kiểm nghe các combo thật.

## Test
- `python3 tools/run_fixture.py`: dùng liblua5.4; chạy nguyên phần Luau dùng subset Lua, syntax-check cả demo/client. Không phải Luau compiler, Lune hoặc Studio.
- `lune run tests/core83.luau`: đường dùng require cho Lune; chưa có Lune để chạy xác nhận.
- Kiểm checksum: `sha256sum -c SHA256SUMS`. WAV được tái tạo bằng `python3 tools/generate_sfx.py`; preview `python3 tools/render_preview.py` (Pillow+ffmpeg).
- Demo Studio: place trắng cục bộ, đặt 5 ModuleScript tên chính xác và MockManifest (nội dung tests/mock_manifest.luau) cùng MockStudio LocalScript trong StarterPlayerScripts. Không phải place game; không publish. Demo tạo attachment riêng trên rig test, dùng marker TEST_*, không phát âm thanh Roblox vì chưa có ID. Clip offline dùng WAV thực.
- Sau khi cue thật được duyệt: Astra test 2 client hit/miss/block/parry/overlap/heavy/equip; duplicate cue, observer, death/respawn/unequip/map change/streaming, mobile toggle/mute; 4/8/16 người, PC + thiết bị mobile thật. Log FPS frame-time P50/P95 và pool peak/drop trước/sau, không claim nếu chưa chạy. Không test DataStore thật.
