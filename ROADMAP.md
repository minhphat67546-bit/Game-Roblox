# LastCore • Tiến độ thiết kế

**26/31 mục kiếm · 17/36 mục môi trường**

PR #6 đã được hợp nhất. Đợt tiếp theo trên `astra/sword-district-polish` dựa trên `f8921f2`. Chủ dự án duyệt và hợp nhất. Các ô trống gồm cả những phần đã làm một phần nhưng còn cần kiểm tra trong Studio.

## 0.14 • Tiến hóa kiếm

[Ảnh so sánh hình học trong game dựng bằng Blender](docs/Swords.png). Mẫu dùng 40–72 khối Roblox, dùng chung gốc cầm. Ảnh tham chiếu theo thứ tự cấp là 6, 1, 2, 3, 4, 5. Màu, vật liệu và ánh sáng trong Studio có thể khác. Các mục giao diện và hình học được kiểm tra ở mức mã hoặc mô phỏng.

Quầy **Nâng cấp → Kiếm 3D** cho xem và xoay 6 mẫu. Đếm vật liệu chưa khóa ở ba lô và kho. Đây là bảng dự kiến, không trừ xu, không ghi dữ liệu. Khi trang bị Kiếm sao (ID 1), hình dáng mặc định là Phế Liệu. Kiếm đeo sau lưng, chuyển vào tay phải khi có sự kiện vung kiếm và cất lại sau 1,6 giây. Tắt vệt chém bằng Giảm chuyển động.

**SW-09, 14, 17** · Kiếm chuyển từ lưng sang tay trong 0,12 giây và cất trong 0,24 giây. Một đòn đánh mới hủy lịch cất cũ. Giảm chuyển động bỏ qua hai chuyển cảnh này. `tests/swords.luau` kiểm tra biên khung xem ở 1.008 tư thế, mô phỏng R6/R15, rút và cất kiếm, chuyển sang khoe LC76, thay cấp, xóa nhân vật và hồi sinh. Cần xem lại vệt chém và chuyển động khớp với người chơi thật trong Studio.

**Bàn giao gameplay** · Cần máy chủ cấp thuộc tính người chơi `LastCoreSwordLevel` từ 1 tới 6, định nghĩa công thức chính thức và giao dịch có kiểm tra phiên bản kho trước khi mở nâng cấp thật. Giữ các ID cũ và hệ thống sửa chữa. Chưa xác minh tư thế, đồng bộ nhiều người và hiệu năng trên máy thật.

- [x] SW-01 · Chuẩn hóa tỉ lệ 6 ảnh tham chiếu
- [x] SW-02 · Phế Liệu
- [x] SW-03 · Hợp Kim
- [x] SW-04 · Plasma
- [x] SW-05 · Hư Không
- [x] SW-06 · Thái Dương
- [x] SW-07 · Tận Thế
- [x] SW-08 · Tối ưu hình học cho điện thoại
- [x] SW-09 · Kiểm tra các góc nhìn
- [x] SW-10 · Ảnh so sánh 6 mẫu
- [x] SW-11 · Thay ngoại hình Kiếm sao
- [x] SW-12 · Căn tay phải
- [x] SW-13 · Đeo sau lưng
- [x] SW-14 · Rút và cất
- [ ] SW-15 · Đồng bộ ngoại hình
- [x] SW-16 · Xoay và phóng to
- [x] SW-17 · Thử hồi sinh và khoe đồ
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

[Phòng khám](docs/Hospital.png) · [Nhà kính](docs/Orchard.png) · [Cảng hàng](docs/Harbour.png). Ảnh dựng bằng Blender từ hình học bản đồ. Ánh sáng và góc máy trong Studio cần được kiểm tra riêng.

Tám khu ngoài dùng nền 86 × 52 stud và sàn chính 47 × 29. Mỗi khu giữ hai rương tại X ±16,5 và Z −14,4 theo trục nền. Bản thử đã thay đổi hướng bàn ở 6 khu, trang trí 8 phòng, thêm 8 cụm turbine và vòng đèn lõi. Đèn, cửa và chi tiết mới nằm trong `Workspace.LastCore.DistrictArt`. Máy chủ giữ nguyên luật tìm kiếm, giá, độ bền và chiến đấu.

| Khu | Màu nhấn | Điểm nhận diện đã dựng |
|---|---|---|
| Bệnh viện | Ngọc | Giường quét, robot trang trí, điện tâm đồ |
| Cảng hàng | Cam | Băng tải, kiện hàng, kẹp nâng |
| Nhà kính | Xanh lá | Bồn thủy canh và giá ươm |
| Nhà máy điện | Vàng | Biến áp và bảng công suất |
| Trạm nhiên liệu | Đỏ cam | Tàu con đang bảo dưỡng |
| Chung cư | Đào | Sofa, vali và đồ chơi |
| Liên lạc | Tím | Quả cầu ba chiều, dãy máy chủ |
| Tái chế | Xanh bạc hà | Cánh tay nam châm |
| Phòng máy | Cam hổ phách | Hai rotor mỗi buồng |
| Lõi | Đỏ | Vòng đèn quay quanh lõi |

Mỗi khu ngoài thêm tối đa 80 đối tượng, một đèn không đổ bóng. Chi tiết động cập nhật khoảng 15 lần/giây trong 95 stud. Giảm chuyển động giữ cửa mở và dừng máy trang trí. Đây là ngân sách thiết kế, chưa đo FPS trên thiết bị thật.

**ENV-12, 28, 31** · [Tám kiểu vật chứa được dựng từ các khối trong game](docs/DistrictCases.png). Cả 16 rương ngoài có tên riêng theo khu kèm số thứ tự, giữ nút Lục tìm, vị trí nắp và luật loot. Biểu tượng trên hộp cho biết khu vực, không bảo đảm loại vật phẩm rơi ra. `tests/districts.luau` kiểm tra hình học theo tuyến từ cửa qua lối giữa tới mỗi rương với khối nhân vật 3 × 5 × 3 stud và ba điểm nhìn tại chỗ dừng. Các kết quả này chỉ áp dụng cho tuyến đã đo. Còn cần thử camera tự do, chuyển động và va chạm vật lý trong Studio.

**Cần thử trong Studio** · Đi qua cả hai phía mỗi cửa, kiểm tra camera khi áp sát vách, mở cả hai rương và thử bật Giảm chuyển động. Các mục thiết kế khu vực còn mở cho tới khi hoàn thiện kiến trúc và tương tác. Robot hiện là mô hình tĩnh. Tương tác mở riêng từng loại, phòng bí mật và sự kiện ngẫu nhiên cần phối hợp gameplay.

**Dựng lại** · Chạy `python3 scripts/build.py` và `bash scripts/check.sh`. Có thể xuất dữ liệu hình học bằng `lune run tests/swords.luau swords.json` và `lune run tests/districts.luau rooms.json`. Khi hợp nhất, giữ bản đồ và thay đổi gameplay mới nhất rồi dựng lại từ mã nguồn.

- [x] ENV-01 · Kiểm kê bản đồ
- [x] ENV-02 · Đo vị trí và kích thước
- [x] ENV-03 · Bảng màu từng khu
- [ ] ENV-04 · Bộ cửa, kính, tường và cầu thang
- [x] ENV-05 · Đèn nội thất
- [x] ENV-06 · Biển chỉ dẫn
- [x] ENV-07 · Ngân sách hiệu năng
- [ ] ENV-08 · Bệnh viện
- [ ] ENV-09 · Nhà kính
- [ ] ENV-10 · Cảng hàng
- [x] ENV-11 · Nội thất 3 mẫu
- [x] ENV-12 · Kiểm tra góc người chơi
- [x] ENV-13 · Ảnh so sánh
- [ ] ENV-14 · Trạm điện
- [ ] ENV-15 · Trạm nhiên liệu
- [ ] ENV-16 · Chung cư
- [ ] ENV-17 · Liên lạc
- [ ] ENV-18 · Tái chế
- [ ] ENV-19 · Phòng máy
- [ ] ENV-20 · Lõi
- [ ] ENV-21 · Robot phục vụ
- [x] ENV-22 · Máy móc chuyển động
- [x] ENV-23 · Cửa tự động
- [x] ENV-24 · Màn hình và hologram
- [ ] ENV-25 · Âm thanh khu vực
- [ ] ENV-26 · Hơi nước và ánh sáng
- [x] ENV-27 · Chi tiết sơ tán
- [x] ENV-28 · Vật chứa đặc trưng
- [ ] ENV-29 · Trạng thái ngẫu nhiên
- [ ] ENV-30 · Phòng bí mật
- [x] ENV-31 · Va chạm
- [x] ENV-32 · Vị trí rương
- [ ] ENV-33 · Tầm nhìn
- [ ] ENV-34 · Hiệu năng điện thoại
- [ ] ENV-35 · Tương thích gameplay
- [x] ENV-36 · Đóng gói và kiểm thử
