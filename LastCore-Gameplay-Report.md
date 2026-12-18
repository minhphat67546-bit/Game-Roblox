# LastCore 0.9 · Kiểm tra gameplay GP-01 đến GP-06

> Báo cáo này ghi lại bản 0.9. Xem [kết quả P0 trên 0.10](docs/LastCore-P0.md) để kiểm tra bản sửa bổ sung khi lưu hồ sơ bị gián đoạn.

**Hai lỗi đã sửa trên máy chủ.** Người vừa nhặt pin rơi không thể chiếm thêm rương lõi khi lấy món đầu tiên. Người mở rương hoặc vào trận ngay lúc chuyển đợt nhận được trạng thái đợt mới. Bản đồ, giao diện, giá, xác suất, dữ liệu lưu và tên trường của `LastCoreEvents` giữ nguyên.

## GP-01 và GP-02 · Một chuyến đi

- **Tranh pin.** Bản cũ thất bại ở bước nhận pin thứ hai. Trong `tests/inventory.luau`, hai người có 2 mảnh cùng mở `Core_01` ở giây 1.801. Một người nhặt pin rơi bằng `Loot.pickup`, rồi dùng đúng `seq` hiện tại để kéo hoặc nhặt nhanh ở giây 1.830. Sau sửa, cả 3 món vẫn ở rương, rương chưa có chủ, ba lô và Index không đổi. Người còn lại lấy được pin, đóng và mở lại để lấy nốt đồ. Mỗi người giao được đúng một lần.
- **Tình huống qua sự kiện máy chủ.** Trong `tests/journey.luau`, người thứ ba giữ pin qua hai đợt, chết cạnh rương đang được soi. Người nhặt pin thấy thông báo khi cố lấy món đầu tiên. Đối thủ vẫn lấy được. Người đã mất đồ vào lại không có món đó trong ba lô.
- **Đường đi.** Ba lô trống → lấy 1 món từ Outer_01 và 2 món từ Outer_02 → 1 món phòng máy → 1 món và 1 pin lõi → kho A nhận 5 món, số pin giao tăng 1. Soi rồi đóng, lấy thêm cùng rương và thất bại vì đầy túi đều không cộng mảnh. Quầy E và gửi từ khoảng cách 13,1 stud đều bị từ chối. Gửi lại lệnh cũ hoặc gửi mới khi không còn pin đều không tăng số pin. Khi kho kín cả 60 ô, 6 món ở nguyên trong ba lô và pin vẫn được giao.
- **Vào vùng và mở rương.** PvP có hiệu lực ngay khi X² + Z² ≤ 120², bất kể độ cao, giờ hay số mảnh. Bốn nắp rương phòng máy đều ở khoảng 102 stud, đã nằm trong vùng PvP. Rương ngoài không cần mảnh. Phòng máy cần ít nhất 2 mảnh. Lõi cần ít nhất 2 mảnh và nằm trong 5 phút đầu mỗi chu kỳ 30 phút, từ phút 30. Ví dụ cửa sổ đầu là [1.800, 2.100) giây từ lúc máy chủ khởi động. Người đang mang pin chỉ được tiếp tục lấy đồ ở rương lõi mình đã nhận trong đợt. Giữ nguyên lối vào tự do.

## GP-03 · Mất đồ và lưu hồ sơ

`tests/server.luau` nạp mã máy chủ và vị trí quầy, nắp rương, điểm hồi sinh từ tệp game. Bài thử thay đồng hồ, nhân vật, mạng, tín hiệu và DataStore bằng mô phỏng. Dữ liệu gửi và ghi được sao chép để tránh dùng chung tham chiếu.

| Tình huống | Kết quả bằng Lune |
|---|---|
| Chết trong lõi, gỡ nhân vật, hồi sinh, nhận lại tín hiệu chết cũ rồi thoát | Một gói. Kiếm sao giữ món rủi ro đắt nhất. Không mất lần hai |
| Gỡ nhân vật trước khi rời hoặc rời trước khi gỡ, tín hiệu chết đến cuối | Mỗi thứ tự chỉ tạo một gói và lưu phần còn lại |
| Hai người nhặt cùng thời điểm | Người còn 1 ô lấy món 1 × 1 và pin. Người sau lấy LC73. Gọi lại không nhân bản |
| Chết ngoài lõi | Giữ 6 món, rơi pin. Nhặt được ở 119,999 giây. Từ đúng 120 giây bị từ chối kể cả khi gói chưa bị dọn |
| Vào lại | Ba lô, khóa, túi an toàn, kho, xu, vũ khí, Index và số pin đã giao khớp bản lưu. Pin đang mang và mảnh trở về 0. Mảnh được giữ qua hồi sinh trong cùng phiên |
| Hồ sơ v1 thiếu trường | Dùng mặc định của `Loot.new` và khôi phục Index theo vật phẩm đang có. Không suy ra món đã bán trước khi có Index |

## GP-04 · Giao tranh

`tests/field.luau` gọi mã chọn mục tiêu và xử lý đòn của máy chủ. Bài thử dùng 100 HP, không hồi máu, đứng đối mặt, đòn đầu ở giây 0, đánh tiếp ngay khi hết hồi. Mỗi hàng có cùng kết quả tại 2 stud và tầm tối đa. Xa hơn tầm tối đa 1 stud thì không trúng. Cột cuối tính khi **người bị hạ** trang bị vũ khí tương ứng và mang 4 món rủi ro.

| Vũ khí | Tầm tối đa (stud) | Đòn trúng | Giây đến khi hạ | Món đắt nhất giữ lại |
|---|---:|---:|---:|---:|
| Đấm | 6 | 9 | 6,80 | 0 |
| Kiếm sao | 10 | 5 | 3,40 | 1 |
| Trượng băng | 22 | 4 | 3,30 | 2 |
| Cung nhật thực | 40 | 4 | 4,35 | 3 |

Ngoài lõi, ba lô trống không tạo gói. Với một hoặc nhiều món, rơi đúng món gần giá trung bình nhất, ưu tiên rẻ hơn khi hòa kể cả món đã khóa. HP giữ nguyên. Đã thử sát mốc và đúng mốc hồi 3 giây, bảo vệ 10 giây. Vị trí 119 và 120 stud ở trong lõi, 121 ở ngoài. Hai phía ranh giới, tường chắn, nhân vật đã chết và lá chắn hồi sinh đều chặn đòn trong mô phỏng.

## GP-05 · Rương đỏ và tiếp tế

Trước sửa, mở rương đúng giây 1.800 giữa hai lần cập nhật cách nhau 0,08 giây có thể mở rương cá nhân thường. Máy chủ giờ xét đợt trước khi xử lý mở rương hoặc đưa hồ sơ mới vào trận. Các lần gọi trong cùng đợt dùng chung trạng thái.

- Đã thử cả 16 vị trí LC79. Trước khi mở chỉ công bố khu vực qua `redArea`. Hai người tranh một món, người đến sau khi đã lấy không còn thấy tín hiệu. Đúng giây 2.100 rương trở về chế độ cá nhân.
- Phút 60 có đồng thời lõi, LC79 và 3 kiện ở 3 khu khác nhau. Đã thử cả hai loại thời tiết bằng lựa chọn ngẫu nhiên cố định. Người vào giữa đợt nhận trạng thái hiện hành. Kiện còn một phần hết hiệu lực ở giây 3.900, sau đó được dọn. Phút 120 có 3 kiện mới và có thể lấy LC79 lần nữa.

## GP-06 · Kinh tế

**Vòng ngoài đáng chú ý nhất khi đông người.** Trong nhóm 8 người mới, mỗi người thu 10.274 xu mỗi chuyến vòng ngoài, 4.404 ở phòng máy và 7.468 ở lõi theo giả định rủi ro dưới đây. Kể cả trước tổn thất, giá trị trung bình vòng ngoài đã cao hơn phòng máy ở nhóm 8. Với 2 người, phòng máy cho nhiều xu mỗi phút theo chu kỳ nhất. Không nên tăng đồng loạt phần thưởng các rương chung chỉ dựa vào nhóm đông.

### Cách đọc số liệu

- Chạy `lune run tests/economy.luau 8311 250` tại thư mục gốc bằng Lune 0.11.2. Có 250 lượt nhóm cho mỗi tổ hợp, tổng 21.000 lượt người. Hạt giống cố định cho từng đợt. Mỗi nhóm cùng cấu hình, **Mới** dùng 30 ô và đấm, **Cung** dùng 48 ô và Cung nhật thực. Cả hai tắt tự xếp.
- Mỗi người đi từ quầy theo vị trí trong bản đồ đến tối đa 4 rương gần nhất lần lượt, quay về khi hết tuyến hoặc món kế tiếp không vừa. Tốc độ giả định 16 stud/giây theo đường thẳng, xuất phát lệch 0–4 giây. Dùng thời gian soi, quyền sở hữu và quy tắc xếp thật. Vòng ngoài dùng rương cá nhân thường, phòng máy có 4 rương chung, lõi có 1. Tính cả người về tay trắng.
- Để tách từng vùng, phòng máy và lõi bắt đầu có 2 mảnh, không cộng tiền hay thời gian lấy mảnh. Loại LC79, tiếp tế, vật cản, nhặt lại, túi an toàn và đổi tuyến khỏi mô hình. **Gộp** là giá trị nhặt được trước rủi ro. **Thu** là xu sau khi bán hết phần giữ được. Trước khi về, giả định nhiều nhất một lần va chạm ngoài hoặc bị hạ trong lõi với xác suất 1 − 0,9^(số người − 1), khoảng 10%, 27% và 52%. Đây là giả định để đo độ nhạy, chưa có thống kê từ người chơi thật.
- **Phút đi** chỉ tính thời gian hoạt động. **Phút chu kỳ** giả định đúng một chuyến mỗi 5 phút, riêng lõi mỗi 30 phút. **Kín** là tỷ lệ chuyến hết sạch ô. **Kẹt** là tỷ lệ chuyến dừng vì món tiếp theo không vừa, kể cả khi còn ô trống. Đo trước tổn thất.
- **Kiếm** và **Túi** là số phút kỳ vọng từ 0 xu đến khi đủ 1.400 hoặc 2.000 xu, tính độc lập theo phân phối thu từng chuyến. Tính cả chuyến trắng và chờ đợt đầu 30 phút với lõi. Hai mốc trùng nhau trong mẫu vì chuyến có thu đều đủ cả hai ngưỡng riêng lẻ. Với nhóm Cung đây là mốc so sánh thu nhập. Các thời gian rất dài ở lõi giả định người chơi chỉ chờ rương này và bỏ qua mọi nguồn thu khác.

| Tuyến | Người | Bộ | Gộp/chuyến | Thu/chuyến | Xu/phút đi | Xu/phút chu kỳ | Kín % | Kẹt % | Kiếm (phút) | Túi (phút) |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Ngoài | 2 | Mới | 11.020 | 10.933 | 10.956 | 2.187 | 14,6 | 95,6 | 1,00 | 1,00 |
| Ngoài | 2 | Cung | 15.957 | 15.863 | 14.065 | 3.173 | 1,8 | 13,8 | 1,13 | 1,13 |
| Ngoài | 4 | Mới | 10.923 | 10.628 | 10.696 | 2.126 | 12,9 | 96,1 | 0,99 | 0,99 |
| Ngoài | 4 | Cung | 15.782 | 15.484 | 13.693 | 3.097 | 1,9 | 12,9 | 1,13 | 1,13 |
| Ngoài | 8 | Mới | 10.783 | 10.274 | 10.358 | 2.055 | 13,5 | 95,8 | 0,99 | 0,99 |
| Ngoài | 8 | Cung | 15.755 | 15.241 | 13.483 | 3.048 | 1,4 | 13,2 | 1,13 | 1,13 |
| Máy | 2 | Mới | 35.230 | 31.703 | 23.103 | 6.341 | 0,6 | 7,2 | 1,93 | 1,93 |
| Máy | 2 | Cung | 36.351 | 35.429 | 25.662 | 7.086 | 0,0 | 0,0 | 1,38 | 1,38 |
| Máy | 4 | Mới | 18.435 | 13.948 | 11.371 | 2.790 | 0,0 | 0,0 | 3,09 | 3,09 |
| Máy | 4 | Cung | 18.435 | 18.201 | 14.838 | 3.640 | 0,0 | 0,0 | 1,23 | 1,23 |
| Máy | 8 | Mới | 9.564 | 4.404 | 3.753 | 881 | 0,0 | 0,0 | 16,84 | 16,84 |
| Máy | 8 | Cung | 9.564 | 9.287 | 7.915 | 1.857 | 0,0 | 0,0 | 6,22 | 6,22 |
| Lõi | 2 | Mới | 64.480 | 57.646 | 66.079 | 1.922 | 0,0 | 0,0 | 68,52 | 68,52 |
| Lõi | 2 | Cung | 64.480 | 63.601 | 72.905 | 2.120 | 0,0 | 0,0 | 60,95 | 60,95 |
| Lõi | 4 | Mới | 30.259 | 22.326 | 27.163 | 744 | 0,0 | 0,0 | 162,22 | 162,22 |
| Lõi | 4 | Cung | 30.259 | 29.228 | 35.561 | 974 | 0,0 | 0,0 | 120,93 | 120,93 |
| Lõi | 8 | Mới | 16.436 | 7.468 | 9.400 | 249 | 0,0 | 0,0 | 518,17 | 518,17 |
| Lõi | 8 | Cung | 16.436 | 15.172 | 19.097 | 506 | 0,0 | 0,0 | 240,93 | 240,93 |

### Đề xuất cho lần thử tiếp theo

| Tham số | Hiện tại | Mức thử | Tác động dự kiến |
|---|---:|---:|---|
| Kiếm sao | 1.400 xu | 4.200 xu | Mọi chuyến vòng ngoài của người mới trong mẫu vẫn đủ mua kiếm riêng |
| Nâng ba lô lần đầu | 2.000 xu | 6.000 xu | 96,6–98,4% chuyến vòng ngoài của người mới đủ nâng riêng. Giá vẫn dưới lần nâng kế tiếp 8.000 xu |
| Mua cả hai | 3.400 xu | 10.200 xu | Tỷ lệ đủ tiền sau một chuyến giảm từ 100% xuống 48,0%, 46,1% và 40,8% ở nhóm 2, 4 và 8. Tạo lựa chọn giữa sức chiến đấu và sức chứa |
| Xác suất và số rương | Theo Gear và bản đồ 0.8 | Giữ nguyên | Đo lại bằng hành trình thật có tường, tiếp tế và giao tranh trước khi điều chỉnh tỷ lệ |

Chưa áp dụng mức thử. Người mới trong nhóm 8 kẹt ở 95,8% chuyến ngoài nhưng chỉ 13,5% kín mọi ô. Nên đo thêm tỷ lệ người xoay đồ, tự xếp hoặc về sớm trước khi tăng giá ba lô.

## Kiểm chứng và bàn giao

Đã chạy `python3 scripts/build.py`, `bash scripts/check.sh`, `lune run tests/timeline.luau` và `lune run tests/soak.luau 8311 128`. Timeline nhanh có 8 người, 2 LC79, 2 lần giao pin và 1 sự kiện qua 9 đợt. Thử ngẫu nhiên bổ sung có 20.235 lệnh. Hai lần đo kinh tế cùng hạt giống cho kết quả trùng khớp. Đã ghép thay đổi của [bản 0.9](https://github.com/minhphat67546-bit/Game-Roblox/commit/98d18d45e49f6fda81e6dcef5798294ed1394c7e) sau khi đối chiếu bản đồ với 0.8. Tệp mới có 7.596 đối tượng, 18 script và đủ 16 ảnh không gian. So với 0.9 trên main, chỉ nội dung của Loot và LootServer trong XML thay đổi. Đã chạy lại toàn bộ kiểm tra, kể cả Orbit. Số liệu kinh tế vẫn khớp.

**Chưa chạy Roblox Studio.** Cần thử Server & Clients với hai người cho thao tác tranh rương, nhặt gói và giao pin. Để tái hiện GP-01 với hai người, một người giữ pin qua đợt tiếp theo rồi bị hạ cạnh rương khi người kia đang soi. Người còn sống nhặt pin, thử nhặt nhanh và kéo món đầu tiên. Kiểm tra thông báo, số món còn lại và quyền lấy của người hồi sinh. Cần xác minh thêm độ trễ, thứ tự tín hiệu thực, tia va chạm với bản đồ và lưu/tải qua DataStore thật trên môi trường thử riêng.
