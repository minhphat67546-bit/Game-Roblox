# LastCore • Tiến độ giao diện Space Adventure

**Tiến độ 7/12 (58%) · P0 6/6 · P1 1/3 · P2 0/3**

Mỗi dòng được tính một lần. Dấu tích có nghĩa là mã đã có trên `main` và qua kiểm tra tự động. Thử trong Studio, trên điện thoại thật và quan sát người chơi là các bước riêng ở cuối trang.

## P0 • Người chơi mới biết đi đâu và làm gì

- [x] **UI-01 · Phong cách chung.** Đồng bộ màu, chữ, bo góc và biểu tượng trên màn hình chơi, giữ dấu hiệu bằng chữ cho từng trạng thái.
- [x] **UI-02 · Màn hình chính.** Tách số xu, sức chứa ba lô, Index và nhiệm vụ. Chỉ rõ căn cứ, rủi ro mất đồ và lúc vào PvP.
- [x] **UI-03 · Điện thoại.** Đặt nút chính trong vùng sử dụng được, tránh các nút điều khiển di chuyển và nhảy. Ẩn gợi ý phím khi dùng cảm ứng.
- [x] **UI-04 · Rương đầu tiên.** Chỉ đường tới rương ngoài gần người chơi, cập nhật khoảng cách, hướng dẫn mở rương và lấy món đầu tiên.
- [x] **UI-05 · Tiến độ.** Phản ánh 0/2, 1/2, đủ pin, mang pin về nhà. Tránh chỉ lại rương vừa cấp pin và ưu tiên vật phẩm đã ghim.
- [x] **UI-06 · Kiểm tra.** Đóng gói vào LastCore.rbxlx, kiểm tra các kích thước màn hình, luồng chỉ dẫn và hồi quy thao tác ba lô.

## P1 • Nhặt đồ và sưu tập

- [x] **UI-07 · Ba lô và rương.** Hiển thị tổng giá trước, cho phép xem giá mỗi ô. Tăng độ rõ của trạng thái khóa và độ hiếm.
- [ ] **UI-08 · Album Index.** Thẻ vật phẩm, bóng hình chưa khám phá, nhãn mới và tiến độ từng khu. Giữ tính năng ghim.
- [ ] **UI-09 · Phản hồi nhặt đồ.** Phân biệt hiệu ứng theo độ hiếm, giảm chuyển động, tắt âm và giữ ngắm 3D cho đồ vàng hoặc đỏ đủ điều kiện.

## P2 • Cá nhân hóa

- [ ] **UI-10 · Lumi.** Robot đồng hành tùy chọn, có thể tắt lời nhắc.
- [ ] **UI-11 · Cửa hàng.** So sánh nâng cấp, số xu cần và số dư sau mua.
- [ ] **UI-12 · Thành tích.** Danh hiệu và đồ trang trí căn cứ, phối hợp với nhóm gameplay về quyền sở hữu.

## Bằng chứng kiểm tra bản 0.11

- **UI-01–03** · [Máy tính](docs/UI-Desktop.png) · [Điện thoại ngang](docs/UI-Landscape.png) · [Điện thoại dọc](docs/UI-Portrait.png). Ảnh minh họa ghép giao diện từ bài kiểm tra với cảnh dựng căn cứ A, chưa có nút hệ thống Roblox.
- **UI-04–05** · `tests/ui.luau` mô phỏng hai rương ngoài, xoay camera, mở rương, chuyển mục tiêu sau khi nhận pin, thay đổi vùng, ghim, bỏ ghim và đưa pin về căn cứ. Mũi tên chỉ hướng thẳng đến mục tiêu, người chơi vẫn cần tìm cửa vào.
- **UI-06** · `scripts/check.sh` kiểm tra gói Studio và chạy 12 nhóm kiểm tra. Phần giao diện thử 10 cấu hình màn hình, gồm hai cấu hình chừa chỗ cho tai thỏ, và 4 cấp ba lô.
- **UI-07** · [Rương và ba lô](docs/UI-Loot.png) · [Ba lô trên điện thoại](docs/UI-Bag.png). Bài kiểm tra xác nhận giá La bàn thời gian đổi từ 104.960 xu sang 26.240 xu/ô, khóa món và chặn thao tác bán nhầm.

**Tiếp theo** · UI-08, làm album Index. Cần giữ thao tác ghim và trở về đúng màn hình trước đó.

## Kiểm chứng thực tế sau khi triển khai

| Phép thử | Dấu hiệu đạt | Kết quả |
|---|---|---|
| Studio với hai người | Mỗi người nhận chỉ dẫn đúng với căn cứ và rương của mình | Chưa thử |
| Điện thoại ngang, dọc và có tai thỏ | Đọc được chữ, bấm được nút, vẫn đi và nhảy bình thường | Chưa thử |
| Lần chơi đầu trên thiết bị thật | Ghi thời gian tới lúc nhặt món đầu tiên, số lần cần trợ giúp và chỗ bị lạc | Chưa đo |

Chạy `python3 scripts/build.py` và `bash scripts/check.sh` sau mỗi lần sửa. Sau khi đánh dấu và ghi bằng chứng kiểm tra, dùng `python3 scripts/ui_progress.py --write` để tính lại tiến độ. Tỉ lệ này tính theo số mục, mỗi mục có trọng số như nhau.
