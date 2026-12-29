# Nguồn và quyền phân phối (truy xuất 29/12/2026)
Không tải pack, không tài nguyên bên thứ ba trong ZIP; synthetic demo do gói tạo nguyên bản. Code là gói bàn giao do người dùng yêu cầu cho dự án; project owner quyết định license code/asset khi đưa Git. Không tự cấp license thay owner. Tên role/id demo internal, không mapping gameplay.

| Nguồn | Trạng thái | Quyết định |
|---|---|---|
| [Issue #82](https://github.com/minhphat67546-bit/Game-Roblox/issues/82) | Đọc trực tiếp public | Scope + pins. |
| [AGENTS.md tại base](https://github.com/minhphat67546-bit/Game-Roblox/blob/68f2777ca85a9270217a4f4096ca92ddf74e41bb/AGENTS.md) | BLOCKED | Blob/raw/API không trả nội dung. |
| [TEAM-HANDOFF tại base](https://github.com/minhphat67546-bit/Game-Roblox/blob/68f2777ca85a9270217a4f4096ca92ddf74e41bb/docs/TEAM-HANDOFF.md) | BLOCKED | Như trên. |
| [PR #79](https://github.com/minhphat67546-bit/Game-Roblox/pull/79), [head](https://github.com/minhphat67546-bit/Game-Roblox/commit/1849ad6879481a45e32c5ddcec8c15a56f169f9f) | BLOCKED | Không xem diff/file. |
| [PR #80](https://github.com/minhphat67546-bit/Game-Roblox/pull/80), [head](https://github.com/minhphat67546-bit/Game-Roblox/commit/c0588d7b61cc70abe75b4efd0bfaf3e79ea7c46f) | BLOCKED | Không xem diff/file. |
| folk-combat-animation (internal) | BLOCKED | Không có path/catalog/license; không lấy. |
| [Quaternius UAL2](https://quaternius.com/packs/universalanimationlibrary2.html), [itch.io](https://quaternius.itch.io/universal-animation-library-2) | Trang tác giả ghi CC0, bản free là phần kit; source/all clips có thể thuộc tier paid | Candidate ưu tiên khi reviewer có Standard free và license bản cụ thể, kiểm file/hash trước; không tải/không rehost. Không đoán Action name. |
| [KayKit Character Animations](https://kaylousberg.itch.io/kaykit-character-animations) | Tác giả ghi CC0, animation free; source .blend có bản mua; rig khác cần retarget | Candidate, kiểm license/version/file cụ thể; không trả phí, không tải, không rehost. |
| [Human Melee Animations FREE](https://assetstore.unity.com/packages/3d/animations/human-melee-animations-free-165785) | Store ghi Standard Unity Asset Store EULA; free không đồng nghĩa CC0 | BLOCKED redistribution, không tải/không rehost. |
| [Blender FBX Manual](https://docs.blender.org/UATEST/manual/en/dev/addons/import_export/scene_fbx.html) | Đọc tham khảo exporter | Một current action, bake settings; kiểm thật bằng Blender 4.3.2. |
| [Roblox custom character animation import](https://create.roblox.com/docs/resources/beyond-the-dark/custom-characters) | Đọc | Import FBX vào rig đúng target; lưu ý warning frame alignment. |
| [Roblox Animation packs](https://create.roblox.com/docs/avatar/animation-packs) | Đọc tham khảo | Import/save local; không publish. |
| [Roblox animation events](https://create.roblox.com/docs/animation/events) | Đọc | Events chỉnh trong editor, parameter, GetMarkerReachedSignal. |
| [AnimationPriority](https://create.roblox.com/docs/reference/engine/enums/AnimationPriority), [AnimationTrack](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack), [Use animations](https://create.roblox.com/docs/animation/using) | Đọc | Enum/track observer; không mặc định mapping cho production. |

Không asset pack, nhạc, effect, target game mesh, AnimationId hoặc dữ liệu credential nào được đưa vào gói.
