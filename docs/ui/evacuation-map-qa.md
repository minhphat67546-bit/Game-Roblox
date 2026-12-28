# #75 · Kiểm thử UI trên bản sao Orbit và AC–BD

Tiếp nối #77 `f9997caf953be5ff6cc6390fca8ac19292e24b59`. Lấy code tại commit chứa log này.
Map của Phụng `45d7be4661bf1fddae5ea76a6066eb055f2deb85`, thư mục `maps/final-evacuation`. Đã đọc README và QA. Đã đối chiếu hai SHA256 với README trước khi đóng gói.

| Tệp đầu vào | SHA256 |
|---|---|
| Lobby-Orbit-UIverse.rbxlx | 46ad3c534dcc9570bb9c6b411571943fff7b7bf499651a8f8031c41e1f8bf662 |
| Raid-AC-BD-Mini.rbxlx | 3968f7da74efe8f3fa3d916a17bf2a0e7728aa9c4f1ddd1b837860a9eabc91ea |
| markers.csv | ae7722e9ae0a78e751154c14044f8a47844db14ce90173987eac972ee2fb4a95 |

## Chạy lại từ gốc nhánh UI

Dùng thư mục riêng tư ngoài Git. Đặt MAP trỏ tới thư mục trên, PMY tới checkout #76 `4fef90f602640bf03d94c5fdef697e060b4a8521`, OUT và PREVIEW trỏ tới hai đường dẫn chưa tồn tại. Giữ byte gốc khi checkout.

```sh
python3 scripts/pack_evacuation_ui.py "$MAP" "$OUT"
python3 scripts/pack_evacuation_ui.py "$MAP" "$PREVIEW" --studio-fixture
(cd "$PMY" && lune run tests/finalEvacuation.luau && lune run tests/finalEvacuationMarkers.luau)
lune run tests/evacuation_contract.luau "$PMY"
lune run tests/evacuation_map.luau "$MAP" "$PMY"
for file in "$OUT"/*.rbxlx; do lune run tests/ui.luau --evacuation-place "$file" || exit 1; done
for suite in drag feedback evacuation_mount evacuation_ui; do lune run tests/$suite.luau || exit 1; done
```

Mỗi thư mục nhận hai bản sao và manifest.json chứa SHA256 từng source. Không chồng hai bản pack, không đưa place lên Git. Packer chỉ nhận map gốc, giữ FirstView, bỏ RaidRouteDemo trong bản Raid và chèn UI vào StarterPlayerScripts cùng module dùng chung ở ReplicatedStorage. Khi ghép nhánh gameplay, đối chiếu module trùng tên trước khi nhập, giữ nguyên transport và marker của Pmy.

## Log rút gọn · Lune 0.11.2

```text
PASS cleanup #76 ae221323b4d924e5b94f32241d4699ca52e42c06 và 4fef90f
PASS v2 4x4 squads, 4 opposite exits, wrong-exit denied, 90/150/180/360, scope, reconnect, cleanup
PASS 54/54 markers vs CSV: type, position, dimensions and rotation
PASS #76 real marker binding: 8+46, seven actions, 16 squad-specific interaction IDs
PASS 7 real stations, 4 squad pins, 64 map projections, denied early/expired/mismatch/no team
PASS 20/20 Source mỗi map, 22/22 có fixture, unchanged bytes outside UI/demo
PASS Lobby-Orbit-UIverse-UI.rbxlx 6e06c99ec08a35ca1dd24c27b7c81408c4a073b7249e15602c74acd72e79f2d9
PASS Raid-AC-BD-Mini-UI.rbxlx 78cf76084d9b02358bebddeb1a525d1e6ff77eab66619d59933b2a832b9a0429
PASS place UI mock Lobby + Raid 1366x768 / 705x338 / 874x402
PASS drag, feedback, evacuation_mount, evacuation_ui, Python UI contract 3/3
PASS CHECK_INDEX_PRESS=1 lune run tests/ui.luau (baseline LastCore riêng, gồm lần bấm Index đầu)
WARN rbx_xml bỏ qua Terrain.VoxelGridAssetContentMap khi đọc. Packer giữ nguyên byte XML Terrain.
```

64 phép chiếu là kiểm tra tọa độ, không đo đường đi. GUI, thiết bị, thời gian, ItemModels và người chơi được mô phỏng. Không có Studio trong phiên này. Chưa kiểm chứng hình thực, cutout, streaming, teleport, 16 client hay giao dịch. Bản sao dùng PackArt và fallback, chưa nhập thư viện ảnh riêng.

## Ghép adapter và QA Studio

- Client lấy EvacuationBridge trong PlayerScripts/FinalEvacuationUI. Gọi `Bridge.push(snapshotV2, extension, live)` khi nhận dữ liệu, dùng false khi đồng bộ lại. Extension phải trùng raidId và revision. V2 riêng đủ cho HUD đội. Từ 180 đến trước 360 giây phải có công bố và activeMarkerId đúng assignedMarkerId theo A→C, C→A, B→D, D→B. Không suy ra điểm từ vị trí nhân vật.
- Bridge.StationOpened phát ID và action khi mở trạm. Bridge.Requested phát ý định cục bộ. Adapter cần chuyển tiếp và nhận lại revision từ server. Không cấp quyền, tính tiền hay tự teleport. Không có adapter thì chờ dữ liệu. Gallery mở Index, Leaderboard chỉ đọc, Return xem biên nhận. Market hiện hỗ trợ chọn và xác nhận bán, không tự đặt danh mục mua.
- Extension dùng allowed, balance, inventory (level, items), chest, stations theo ID (rows, ready, description) và receipt (id, raidId, outcome, kept, lost, insured, estimated, credited, balance). Xem tests/evacuation_preview.luau và tests/evacuation_fixture.luau để đối chiếu hình dạng dữ liệu mẫu. Cần payload thật để kiểm chứng đầu cuối.
- Chỉ mở bản PREVIEW trong Studio Play cục bộ. Đi vào cả bảy vùng, kiểm tra thoát vùng, chọn lại sau refresh và chặn nâng cấp thiếu xu. Trong PlayerScripts/FinalEvacuationUI/StudioPreview ở client đổi thuộc tính Squad (A–D), Elapsed (0, 90, 150, 179, 180, 360), Revealed (boolean), Outcome (success/failure). Kiểm tra ghim riêng đội, che món thứ sáu, B mở riêng túi, Index và kết quả không lặp. Fixture chỉ in thao tác, không gửi mạng. Không publish.
