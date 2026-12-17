# LastCore • Tiến độ giao diện Space Adventure

**Đã triển khai và kiểm tra tự động 0/12 mục · P0 0/6 · P1 0/3 · P2 0/3**

Mỗi dòng được tính một lần. Dấu tích có nghĩa là mã đã có trên `main` và qua kiểm tra tự động. Thử trong Studio, trên điện thoại thật và quan sát người chơi là các bước riêng ở cuối trang.

## P0 • Người chơi mới biết đi đâu và làm gì

- [ ] **UI-01 · Phong cách chung.** Đồng bộ màu, chữ, bo góc và biểu tượng trên màn hình chơi, giữ dấu hiệu bằng chữ cho từng trạng thái.
- [ ] **UI-02 · Màn hình chính.** Tách số xu, sức chứa ba lô, Index và nhiệm vụ. Chỉ rõ căn cứ, rủi ro mất đồ và lúc vào PvP.
- [ ] **UI-03 · Điện thoại.** Đặt nút chính trong vùng sử dụng được, tránh các nút điều khiển di chuyển và nhảy. Ẩn gợi ý phím khi dùng cảm ứng.
- [ ] **UI-04 · Rương đầu tiên.** Chỉ đường tới rương ngoài gần người chơi, cập nhật khoảng cách, hướng dẫn mở rương và lấy món đầu tiên.
- [ ] **UI-05 · Tiến độ.** Phản ánh 0/2, 1/2, đủ pin, mang pin về nhà. Tránh chỉ lại rương vừa cấp pin và ưu tiên vật phẩm đã ghim.
- [ ] **UI-06 · Kiểm tra.** Đóng gói vào LastCore.rbxlx, kiểm tra các kích thước màn hình, luồng chỉ dẫn và hồi quy thao tác ba lô.

## P1 • Nhặt đồ và sưu tập

- [ ] **UI-07 · Ba lô và rương.** Hiển thị tổng giá trước, cho phép xem giá mỗi ô. Tăng độ rõ của trạng thái khóa và độ hiếm.
- [ ] **UI-08 · Album Index.** Thẻ vật phẩm, bóng hình chưa khám phá, nhãn mới và tiến độ từng khu. Giữ tính năng ghim.
- [ ] **UI-09 · Phản hồi nhặt đồ.** Phân biệt hiệu ứng theo độ hiếm, giảm chuyển động, tắt âm và giữ ngắm 3D cho đồ vàng hoặc đỏ đủ điều kiện.

## P2 • Cá nhân hóa

- [ ] **UI-10 · Lumi.** Robot đồng hành tùy chọn, có thể tắt lời nhắc.
- [ ] **UI-11 · Cửa hàng.** So sánh nâng cấp, số xu cần và số dư sau mua.
- [ ] **UI-12 · Thành tích.** Danh hiệu và đồ trang trí căn cứ, phối hợp với nhóm gameplay về quyền sở hữu.

## Kiểm chứng thực tế sau khi triển khai

| Phép thử | Dấu hiệu đạt | Kết quả |
|---|---|---|
| Studio với hai người | Mỗi người nhận chỉ dẫn đúng với căn cứ và rương của mình | Chưa thử |
| Điện thoại ngang, dọc và có tai thỏ | Đọc được chữ, bấm được nút, vẫn đi và nhảy bình thường | Chưa thử |
| Lần chơi đầu trên thiết bị thật | Ghi thời gian tới lúc nhặt món đầu tiên, số lần cần trợ giúp và chỗ bị lạc | Chưa đo |

Chạy `python3 scripts/build.py` và `bash scripts/check.sh` sau mỗi lần sửa. Khi đánh dấu xong, cập nhật số mục ở đầu trang và ghi bằng chứng kiểm tra.
