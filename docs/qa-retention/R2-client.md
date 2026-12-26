# Quầy nâng cấp · #54

Base #59 `c4ba695`. Dùng lại quầy và cột giá, thêm Tập luyện chỉ đọc. Nguồn duy nhất cho mốc tiếp theo và giá nâng cấp là snapshot cùng lượt. Không ước tính phần thưởng, không gửi giá. Sửa đồ vẫn dùng kế hoạch cũ. Dữ liệu thiếu hiển thị “Chưa ghi nhận”.

Lune 0.11.2 trên bản sao đồng bộ Source. Trước khi sửa, ui dừng tại Upgrade3. Sau sửa, chạy `CHECK_INDEX_PRESS=1 lune run tests/ui.luau --packaged`, drag, feedback, progression, training, inventory. Kiểm thử quầy dùng báo giá giả lập khác cấu hình, đổi seq, từ chối, thiếu xu, cấp tối đa, trang bị đã có và tập luyện. Kiểm tra 44 px theo tỷ lệ tính toán ở chiều cao hữu dụng 282 px chỉ áp dụng ba thẻ và nút hành động của trang sức chứa. Không coi là số đo Studio. Kiểm tra build nghiêm ngặt dừng ở LastCore.rbxlx. Không bàn giao place.

## Backlog QA sau tích hợp

- [ ] PC 1366×768, Galaxy 705×338 và iPhone 874×402 cả hai phía notch. Xoay khi đang xác nhận, kiểm tra TextBounds, cạnh dưới, nút đóng, tab, nút sửa và khoảng cách vùng chạm.
- [ ] Hai client, lệch số dư một xu, cập nhật seq trước xác nhận, trả lời muộn, rời quầy, mở lại, từ chối. Đối chiếu số dư và cấp với server. Không thưởng khi xem XP hoặc đóng.
- [ ] Không bắn xuyên quầy, nhấn một lần sau redraw, tắt tiếng, trả tâm ngắm khi đóng. Đo khả năng hiểu giá và lợi ích.
