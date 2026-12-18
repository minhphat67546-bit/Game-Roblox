# LastCore • Tiến độ thiết kế

Nhánh `ui` dựa trên `54e79d1`. Chủ dự án duyệt và hợp nhất. Các ô trống gồm cả những phần đã làm một phần nhưng còn cần kiểm tra trong Studio.

## 0.14 • Tiến hóa kiếm

[Ảnh so sánh hình học trong game dựng bằng Blender](docs/Swords.png). Mẫu dùng 40–72 khối Roblox, dùng chung gốc cầm. Ảnh tham chiếu theo thứ tự cấp là 6, 1, 2, 3, 4, 5. Màu, vật liệu và ánh sáng trong Studio có thể khác. Các mục giao diện và hình học được kiểm tra ở mức mã hoặc mô phỏng.

Quầy **Nâng cấp → Kiếm 3D** cho xem và xoay 6 mẫu. Đếm vật liệu chưa khóa ở ba lô và kho. Đây là bảng dự kiến, không trừ xu, không ghi dữ liệu. Khi trang bị Kiếm sao (ID 1), hình dáng mặc định là Phế Liệu. Kiếm đeo sau lưng, chuyển vào tay phải khi có sự kiện vung kiếm và cất lại sau 1,6 giây. Tắt vệt chém bằng Giảm chuyển động.

**Bàn giao gameplay** · Cần máy chủ cấp thuộc tính người chơi `LastCoreSwordLevel` từ 1 tới 6, định nghĩa công thức chính thức và giao dịch có kiểm tra phiên bản kho trước khi mở nâng cấp thật. Giữ các ID cũ và hệ thống sửa chữa. Chưa xác minh tư thế, đồng bộ nhiều người và hiệu năng trên máy thật.

- [x] SW-01 · Chuẩn hóa tỉ lệ 6 ảnh tham chiếu
- [x] SW-02 · Phế Liệu
- [x] SW-03 · Hợp Kim
- [x] SW-04 · Plasma
- [x] SW-05 · Hư Không
- [x] SW-06 · Thái Dương
- [x] SW-07 · Tận Thế
- [x] SW-08 · Tối ưu hình học cho điện thoại
- [ ] SW-09 · Kiểm tra các góc nhìn
- [x] SW-10 · Ảnh so sánh 6 mẫu
- [x] SW-11 · Thay ngoại hình Kiếm sao
- [x] SW-12 · Căn tay phải
- [x] SW-13 · Đeo sau lưng
- [ ] SW-14 · Rút và cất
- [ ] SW-15 · Đồng bộ ngoại hình
- [x] SW-16 · Xoay và phóng to
- [ ] SW-17 · Thử hồi sinh và khoe đồ
- [x] SW-18 · Mục tiến hóa kiếm
- [x] SW-19 · Kiếm 3D tại quầy
- [x] SW-20 · Dải 6 cấp
- [x] SW-21 · Xem cấp kế tiếp
- [ ] SW-22 · So sánh chỉ số
- [x] SW-23 · Theo dõi vật liệu
- [x] SW-24 · Gợi ý nơi tìm
- [ ] SW-25 · Xác nhận giao dịch nâng cấp
- [x] SW-26 · Kiểm tra điện thoại ngang
- [x] SW-27 · Hiệu ứng lõi
- [x] SW-28 · Vệt chém
- [ ] SW-29 · Âm thanh từng cấp
- [ ] SW-30 · Hiệu ứng nâng cấp
- [x] SW-31 · Giảm hiệu ứng

## 0.15 • Thành phố sơ tán

- [ ] ENV-01 · Kiểm kê bản đồ
- [ ] ENV-02 · Đo vị trí và kích thước
- [ ] ENV-03 · Bảng màu từng khu
- [ ] ENV-04 · Bộ cửa, kính, tường và cầu thang
- [ ] ENV-05 · Đèn nội thất
- [ ] ENV-06 · Biển chỉ dẫn
- [ ] ENV-07 · Ngân sách hiệu năng
- [ ] ENV-08 · Bệnh viện
- [ ] ENV-09 · Nhà kính
- [ ] ENV-10 · Cảng hàng
- [ ] ENV-11 · Nội thất 3 mẫu
- [ ] ENV-12 · Kiểm tra góc người chơi
- [ ] ENV-13 · Ảnh so sánh
- [ ] ENV-14 · Trạm điện
- [ ] ENV-15 · Trạm nhiên liệu
- [ ] ENV-16 · Chung cư
- [ ] ENV-17 · Liên lạc
- [ ] ENV-18 · Tái chế
- [ ] ENV-19 · Phòng máy
- [ ] ENV-20 · Lõi
- [ ] ENV-21 · Robot phục vụ
- [ ] ENV-22 · Máy móc chuyển động
- [ ] ENV-23 · Cửa tự động
- [ ] ENV-24 · Màn hình và hologram
- [ ] ENV-25 · Âm thanh khu vực
- [ ] ENV-26 · Hơi nước và ánh sáng
- [ ] ENV-27 · Chi tiết sơ tán
- [ ] ENV-28 · Vật chứa đặc trưng
- [ ] ENV-29 · Trạng thái ngẫu nhiên
- [ ] ENV-30 · Phòng bí mật
- [ ] ENV-31 · Va chạm
- [ ] ENV-32 · Vị trí rương
- [ ] ENV-33 · Tầm nhìn
- [ ] ENV-34 · Hiệu năng điện thoại
- [ ] ENV-35 · Tương thích gameplay
- [ ] ENV-36 · Đóng gói và kiểm thử
