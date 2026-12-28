# #75 · Sảnh và raid, M1/M2

Ptpt · main `68f2777ca85a9270217a4f4096ca92ddf74e41bb` · đối chiếu #76 `257de472110b49d20cc3d1a6699911bb97f151a5`. [Bản mẫu HTML ngoại tuyến](final-evacuation.html) dùng dữ liệu mẫu và mốc bấm thử. Khi duyệt, chọn đội, kiểm tra 02:30 và 03:00, rồi mở rương, chọn thẻ và chạm ô xám. Các nút V4 trong mẫu chỉ định vị. Kiểm tra kéo thả bằng Luau.

## Phạm vi

Module opt-in. Không tự khởi động trong place cũ. Dùng root riêng đã trừ inset, không dùng ScreenGui chứa HUD làm root. Chủ màn hình chuyển quyền hiển thị theo phase. Dừng nguồn nhiệm vụ và minimap map cũ trước khi nối, giữ cập nhật HP, thể lực, Bodycam và cài đặt của V4. Không chạy hai luồng cập nhật mục tiêu cùng lúc.

- Lobby hiển thị đội, trang bị, vào trận. Chỉ hiện shop, upgrade, trade, persistentStorage khi được phép. Không cấp quyền từ danh sách tên trong gameplayScope. Giao dịch và giá thật chờ dữ liệu.
- Raid dùng đồng hồ và mục tiêu CellGoal có sẵn, số thành viên, đội, sức chứa. Không đụng Index. Minimap cũ ẩn khi chưa có marker. Không đưa danh sách điểm hoặc tọa độ vào callback. Chỉ chấp nhận activeMarkerId của đội đã công bố và trùng assignedMarkerId tại 180–359 giây. Không chọn tuyến hay tự cho lên tàu.
- Rương có 6 phẩm, tên, công dụng, giá trị nếu có và kích thước. Trạng thái chưa soi chỉ có vùng xám và phần trăm máy chủ. Mỗi lần đổi snapshot, xoay, mở Index hay hết thời gian đều hủy kéo. Xem lại khi dữ liệu về. Không phát âm thanh cho ô, không gửi thưởng.
- Nhận biên nhận đã giải quyết qua fixture riêng. Kết quả pending_resolution không phải kết quả cuối. Luật bảo hiểm, vật phẩm và giá trị trong bản mẫu không phải cam kết của server.

## Nối adapter sau duyệt

```luau
local view = EvacuationUI.mount(host)
local state = EvacuationUI.fromV2(packet, isLiveTransition)
if state then view:update(state) end
-- Khi tháo màn hình, trước khi hủy các thành phần V4
view:destroy()
```

| Host | Nguồn / trách nhiệm |
|---|---|
| root, flight, theme | Frame chuyên dụng trong vùng an toàn V4 từ 600×250, instance FlightHUD và FlightHUD.theme. Resize FlightHUD trước khi vẽ. |
| el, text, btn, drawItem | Factory LootHUD, dùng đúng một binder UIClick hiện có. Hình theo tên và icon, không suy danh tính từ số icon. |
| style, colors, grid | PackStyle, Gear.colors, SlotGrid. Không thay token hoặc atlas. |
| bagGrid(revision) | Trả Grid_bag của đúng snapshot từ renderer hiện có, không trả kho. Lưới được mượn trong lúc mở và trả trước khi xóa panel. Chủ lưới giữ parent gốc sống trong lúc mượn. Trả nil nếu chưa sẵn sàng. |
| clock, step, input | Hàm trả workspace:GetServerTimeNow(), RunService.RenderStepped, UserInputService. |
| blocked(), capture(on) | Trả boolean khi Index, Bodycam hoặc modal khác giữ input. Capture đặt trạng thái modal và chặn hành động ngoài UI, không tự coi chính rương là modal khác. |
| raidMap(markers,point) | Tùy chọn. Chỉ trả true khi minimap V4 đã dùng marker thật. point là chữ cái của điểm đã công bố hoặc nil. |
| notice(text), receipt(data), intent(request) | Chủ UI hiển thị cảnh báo và kết quả. Intent là yêu cầu nội bộ, không phải remote. Xác nhận server bằng full snapshot có revision mới. |

Adapter chỉ nhận schemaVersion và markerManifestVersion 2. live chỉ bật cho chuyển trạng thái thực, tắt cho sync/rejoin. Máy chủ #76 chưa nối temporaryLoot, quyền thao tác và kho. Không gắn fixture vào production. Dùng tests/evacuation_fixture.luau để xem shape nội bộ ptpt-preview/2 cho các phần chưa có. Không hiển thị marker chỉ dựa vào đồng hồ.

## Log kiểm tra

Lune 0.11.2, Chromium 131, Python. Từng lệnh dưới đây exit 0 trên source của PR. Checkout #76 đặt riêng tại đường dẫn pmy.

| Lệnh | Kết quả |
|---|---|
| lune run tests/evacuation_ui.luau | PASS 5 nhóm, gồm quyền theo phase, nhầm điểm, clock, replay và chuyển raid |
| lune run tests/evacuation_mount.luau | PASS 8 lượt hình học mock, kể cả vùng hữu dụng 609×258. Style thật, cây GUI, slot V4 và Grid_bag mô phỏng |
| lune run tests/evacuation_contract.luau pmy | PASS 16 hồ sơ mô phỏng qua module #76 tại 0/90/150/180/360 |
| python3 tests/evacuation_preview.py | PASS 6 lượt, 705×338, 874×402, 1366×768 cả hai chiều. Playwright, có thể đặt CHROMIUM tới trình duyệt |
| lune run tests/drag.luau và lune run tests/feedback.luau | PASS 17 và 9 dòng kiểm tra |
| python3 tests/test_ui_contract.py và python3 scripts/check_ui_contract.py | PASS 3 test, 8 token. Không chạy guard Source trên place mới |
| CHECK_INDEX_PRESS=1 lune run tests/ui.luau --packaged | PASS hồi quy 8 module V4 ở place gốc 68f2777 đọc riêng. Không bao gồm module mới |

FAIL ngoài diff tại #76 257de47, lune run tests/finalEvacuation.luau exit 1, dòng 71 gọi cleanup sau toLobby. Đã báo Pmy. Không thay đổi server.

BLOCKED cho Astra sau khi ghép đúng SHA gồm marker/map thật, adapter kho và inventory, đóng gói kiểm tra Source, Studio hai client và 16 người, thao tác thiết bị thật, cắt chữ, chuột và cảm ứng khi xoay. Kiểm tra chặn bắn xuyên bằng Bodycam, lần nhấn Index đầu sau khi đóng rương, hủy kéo khi mất focus và thao tác ngoài vùng an toàn. Không merge, publish hoặc dùng dữ liệu thật.
