# UI shared contract — LastCore

Mốc thiết kế đã duyệt: HUD V4 Ptpt, `a9dd03be1913539fbb858101083c290d2eaeac58:docs/Ark-City-HUD-v4.html`. Mốc runtime lúc thiết lập: `2e2daf7` (#63). HTML/CSS không chạy trực tiếp trong Roblox; **patch Luau là bàn giao bắt buộc**, không phải ảnh demo.

## Component registry (tái sử dụng, không viết lại)
| Component/module | Phạm vi |
|---|---|
| `src/client/FlightHUD.luau` | HUD, minimap, mục tiêu, compass, vitals, toolbar; bảng `FlightHUD.theme` là palette runtime. |
| `src/client/PackStyle.luau` | `Style.button`, `Style.surface`, `Style.picture`, `Style.itemRenderer` và fallback khi EditableImage không dùng được. |
| `src/client/PackLayout.luau` | `Layout.mode`, `Layout.apply`, `Layout.commands`; vị trí và kích thước responsive. |
| `src/client/PackMenu.luau` | `Menu.new`: tùy chọn/Điều khiển. |
| `src/client/Journal.luau` | `Journal.new`, `Journal.progress`, `Journal.award`; Index/tiến độ. |
| `src/client/TradeUI.luau` | `TradeUI.new`: quầy/kho/mua/nâng cấp. |
| `src/client/LootHUD.client.luau` | Kết nối màn hình/client state/input + callbacks; không chuyển luật server vào UI. |

## Tokens và asset
- [tokens.json](tokens.json) là **snapshot sinh từ** bảng `FlightHUD.theme`: tám màu đang dùng, không thay palette lúc thiết lập. Với thay đổi màu đã duyệt, sửa bảng runtime rồi chạy `python3 scripts/check_ui_contract.py --write-tokens`. Dùng snapshot đó cho HTML/Figma. Script kiểm tra chống lệch palette, không kiểm tra mọi màu cục bộ.
- Font runtime hiện có BuilderSans, BuilderSansBold, BuilderSansExtraBold; PackStyle có FredokaOne cho chữ phù hợp và font tiếng Việt fallback. Giữ chữ dễ đọc; theo mẫu Ptpt, toolbar biến thể có nhãn 119 × 44, 3 nút thực là PackButton/IndexButton/HudOptions. Chạm tối thiểu 44 px khi khả thi, không che nút nhảy/joystick; kiểm tra cả landscape trái/phải.
- Ptpt giữ mã gốc SVG/CSS và version trong repo nếu thiết kế mới được duyệt; atlas sinh từ nguồn có checksum, không chỉnh ảnh bằng mắt. `scripts/ptpt-toolbar.cjs` hiện khóa đúng blob V4; không phải trình chuyển Figma toàn bộ. Chỉ cập nhật generator/asset cho đúng thiết kế được duyệt; báo rõ nếu thiếu source, dependency hoặc quyền. Không tự sửa chuỗi atlas nhúng bằng tay.
- Mục tiêu, xu, thể lực, inventory và tiến độ là dữ liệu thật từ server; preview có mẫu fixture ghi rõ. Không thêm hardcode dữ liệu ví dụ vào Lua.

## Bàn giao và QA
- Ptpt tạo PR gồm mã Luau thay đổi, token snapshot hoặc asset nếu có, nguồn thiết kế/commit, ảnh trước/sau PC và mobile, các states và test thật trong khả năng. Pmy gửi schema/callback fixtures; không dùng giá trị giả.
- Kiểm tra: `python3 tests/test_ui_contract.py`, `python3 scripts/check_ui_contract.py`; chạy `lune run tests/ui.luau --packaged` trên place đã pack, `lune run tests/drag.luau`, `lune run tests/feedback.luau` và bộ liên quan. Không có Studio thì ghi BLOCKED, không ghi PASS.
- Astra kiểm tra đúng SHA và `python3 scripts/check_ui_contract.py --place <artifact.rbxlx>`; chạy strict gate rồi dừng Play. Phụng test thực tế sau khi mở lô: PC 1366×768, iPhone 874×402 hai chiều ngang, Galaxy A06 705×338, real mouse và 2 clients.
- Chỉ sửa component bị ảnh hưởng; nếu demo chưa có runtime patch, chuyển ngược cho Ptpt thay vì dựng lại HUD. Không đưa R1/R3 chưa duyệt vào HUD, không thay map/nhạc/balance.
