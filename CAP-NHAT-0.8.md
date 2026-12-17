# LastCore 0.8 — Ba lô gọn và nút Index

## Thay đổi giao diện

- Giảm thanh dưới từ 11 nút xuống hai nút khi mở ba lô ngoài căn cứ và chưa chọn món. **Xếp gọn** đổi thành **Hoàn tác** sau khi xếp thành công.
- Gom bốn công tắc vào **Tùy chọn** gồm tự xếp, giá mỗi ô, âm thanh và ánh sáng đồ quý.
- Chọn vật phẩm để hiện các thao tác phù hợp, tối đa bốn nút trên thanh dưới. Chỉ hiện **Ngắm 3D** với đồ vàng hoặc đỏ đủ điều kiện. Ẩn **Cất** nếu món quá lớn cho túi an toàn.
- Mở **Thêm** để khóa, mở khóa, bán ở quầy, bỏ đồ ngoài căn cứ hoặc bỏ chọn. Món đã khóa sẽ ẩn thao tác bán và bỏ. Đóng bảng rồi mở lại sẽ hủy xác nhận trước đó.
- Chỉ hiện **Gửi cả balo** hoặc **Gửi + pin** ở quầy khi có đồ cần gửi và chưa chọn món. **Kho** vẫn cho phép xem và lật trang từ xa.
- Đặt nút **Index** xanh dương với biểu tượng quyển sổ bên trái màn chơi. Bấm trực tiếp hoặc dùng **J**. Trong ba lô, vào **Tùy chọn → Index**. Đóng sổ để trở về màn hình vừa dùng.
- Phối lại tiêu đề, thanh tiến độ và thẻ khu vực trong Index. Giữ tiến độ của 32 món và chức năng ghim vị trí rương.
- Giữ phím tắt **B, E, G, J, L, Q, R** và thao tác kéo thả. Mã máy chủ, dữ liệu người chơi và bản đồ giữ nguyên từ [bản 0.7](CAP-NHAT-0.7.md).

## Kiểm tra

Đã chạy 10 nhóm kiểm tra tự động bằng Luau và Lune. Các tình huống giao diện gồm mở Index trực tiếp và từ ba lô, đổi thẻ, ghim rương, sử dụng các công tắc, xác nhận bán hoặc bỏ, chuyển trang kho và kéo thả trên bảy kích thước màn hình với bốn cấp ba lô. Vị trí nút Index được kiểm tra khi có hoặc không có nút Studio và thông báo sự kiện.

Ảnh minh họa được dựng từ bố cục giao diện mô phỏng. Cần kiểm tra thêm phông chữ và thao tác chạm trực tiếp trong Roblox Studio.
