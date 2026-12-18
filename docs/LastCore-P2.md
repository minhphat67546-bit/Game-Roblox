# LastCore P2 · Chuyến tiếp theo

Bản thử trên `gameplay-p2` kế thừa [P1 tại 1b2e035](https://github.com/minhphat67546-bit/Game-Roblox/commit/1b2e035c73917ac3db16b45b3e2eb20dfb1b5fcf). Mở [LastCore.rbxlx](../LastCore.rbxlx) bằng Studio. Chưa phát hành lên Roblox.

## Tiến độ sáu mục

| Ưu tiên | Việc | Trạng thái |
|---|---|---|
| P0 | Tranh pin, chết, rơi đồ và lưu hồ sơ | Mô phỏng đã qua. Chờ hai tài khoản thật trong trải nghiệm riêng có DataStore. |
| P0 | Đồng bộ bảng nhiệm vụ | [PR #3](https://github.com/minhphat67546-bit/Game-Roblox/pull/3) đã có lề phải 216 px tại 1.096 × 605. Đã kiểm tra lại trong P2. |
| P1 | Năm phút đầu | Đã kiểm tra đường từ 8 căn cứ, rương đầu, mảnh thứ hai, quầy riêng và đèn. Cần 5 lượt người mới chơi tự nhiên trên P1. |
| P1 | Thu nhập, vũ khí, ba lô | Giữ giá P1. Đã đo lại cả khi nhận thưởng khu vực. |
| P2 | Năng lượng và sơ tán | Đã lập trình, đóng gói và thử mô phỏng với tối đa 8 người. Chờ xem chuyển động, mạng và điều khiển trong Roblox. |
| P2 | Nhiệm vụ khu vực | Cả 8 khu đã qua mô phỏng nhận việc, nhặt đúng món và nộp. Cần quan sát người chơi có tự tìm thấy bảng và muốn nhận chuyến thứ hai. |

## Sau khi bật đèn

Ở quầy nhà mình, mở **Kho → Nhiệm vụ**. Chọn một khu, đi theo mũi tên, nhặt đúng món rồi trở về chọn **Nộp → Xác nhận**. Món đã gửi vào kho vẫn nộp được. Các món cũ, đồ nhặt lại từ gói rơi và món cùng tên ở rương khác không tính. Vật phẩm đang khóa cần được mở khóa trước.

Mỗi khu trả thưởng một lần trong ngày, làm mới lúc **07:00 giờ Việt Nam**. Đến giờ làm mới, món chưa nộp vẫn thuộc người chơi và cần nhặt món mới cho nhiệm vụ ngày mới. Đổi việc tại quầy không xóa đồ. Rương có thể thiếu món ngẫu nhiên. Khi đã soi hết, bảng chỉ rõ khu nào phải chờ đợt mới. Để thử lần đầu, chọn **Cảng hàng** ở đợt rương thường.

| Khu | Rương | Nộp 1 món | Giá bán | Thưởng thêm | Tổng nhận |
|---|---|---|---:|---:|---:|
| Bệnh viện | Tủ cấp cứu | Băng cuộn | 100 | 150 | 250 |
| Cảng hàng | Kiện hàng | Bộ tời cáp | 820 | 200 | 1.020 |
| Nhà kính | Tủ hạt giống | Hộp hạt giống | 540 | 180 | 720 |
| Nhà máy điện | Tủ biến áp | Cầu dao | 540 | 250 | 790 |
| Trạm xăng | Tủ nhiên liệu | Phễu châm dầu | 135 | 180 | 315 |
| Chung cư | Tủ đồ cá nhân | Vali chống sốc | 1.100 | 280 | 1.380 |
| Trạm sóng | Tủ ăng-ten | Bộ phát vệ tinh | 4.400 | 440 | 4.840 |
| Bãi phế liệu | Thùng linh kiện | Quạt tản nhiệt | 820 | 220 | 1.040 |

Giá tính bằng xu. Tổng thưởng thêm tối đa 1.900 xu/ngày khi nộp đủ 8 khu. Máy chủ đổi đúng một món lấy tổng tiền hiển thị. Trong phiên lưu thật, máy chủ ghi vật phẩm, xu và mốc ngày trong cùng bản cập nhật hồ sơ, chặn thao tác xen ngang và chỉ báo thành công sau khi có xác nhận.

## Chuyến sơ tán

Chọn **Gửi + pin** ở quầy nhà mình khi đang giữ pin lõi. Mỗi pin giao thành công mở một chuyến cho cả máy chủ. Danh hiệu dựa trên số pin đã giao trong hồ sơ, với ba mốc **Người vận chuyển** (1), **Người giữ lõi** (5), **Hoa tiêu** (15). Pin đang cầm, gửi lại lệnh và vào lại máy chủ đều không nạp thêm.

| Từ khi gọi | Trạng thái | Người chơi |
|---|---|---|
| 0–15 giây | Cảnh báo | Bấm **Đến tàu** để ghim bãi đáp ở vòng ngoài. |
| 15–75 giây | Tập kết | Tàu hiện ở phía bắc, cửa tại x = 0, z = −193. Có thể đi nhặt thêm đồ. |
| 75–90 giây | Nạp | Theo dõi đồng hồ mở cửa. |
| 90–120 giây | Lên tàu | Giữ nút ở cửa. Tối đa 8 người còn sống, mỗi người 1 chỗ. Trên tàu ngừng nhặt, giao dịch và giao tranh. |
| Từ giây 120 | Khởi hành | Đóng cửa, trừ 1 pin nếu có khách. Sau 6 giây về điểm xuất hiện riêng với đồ đang giữ. |

Pin nạp tiếp trong lúc có chuyến sẽ chờ chuyến sau. Nếu tàu trống, giữ năng lượng và mở **Gọi lại tàu** tại quầy sau 60 giây. Năng lượng dùng trong phiên máy chủ. Lỡ tàu vẫn tiếp tục chơi. Chết hoặc rời trước khi cất cánh sẽ hủy chỗ và áp dụng luật đồ rơi hiện có. Hành khách tự gửi đồ và pin sau khi hạ cánh.

## Thu nhập khi có nhiệm vụ

Mỗi dòng dùng 250 nhóm × 8 hồ sơ mới, ba lô 30 ô, tự xếp bật. Kiếm sao giá **4.500 xu**, nâng lên 36 ô giá **6.500 xu**. Thu nhập tính sau rủi ro mô phỏng, nộp món nếu đủ điều kiện rồi bán phần còn lại. Tự gửi đồ vào kho không tạo xu.

| Kịch bản | Trung bình/chuyến | Đủ tiền mua cả hai từ số dư 0 |
|---|---:|---:|
| Quay về sau 2 rương đầu | 3.859 xu | 0,2% |
| Tuyến vòng ngoài tối đa 4 rương | 5.679 xu | 0,5% |
| Cùng tuyến và hạt giống, nhận nhiệm vụ đầu tiên trên đường | 5.798 xu | 0,6% |

Trong 2.000 chuyến có nhận nhiệm vụ, 1.134 chuyến nộp được món (56,7%). Tổng thưởng thêm là 238.820 xu. Ngay cả khi giả định cộng thêm 440 xu cho mọi chuyến trên tuyến gốc, 1% đủ 11.000 xu. Đây là phép thử với cùng hành trình, chưa đo tác động của việc người chơi tự đổi tuyến, thời gian chọn việc hay tỷ lệ quay lại ngày hôm sau.

## Kiểm tra trước khi gộp

1. Chạy [kịch bản P0](LastCore-P0.md#việc-còn-cần-thử) trong trải nghiệm thử riêng. Studio tắt lưu hồ sơ. Hai tài khoản thật cần cùng tranh một pin, đổi vai sau khi chết, nhặt gói rơi trước và sau 120 giây, thoát và vào lại để đối chiếu từng món, xu và số pin. Thử thêm nộp nhiệm vụ đúng lúc mất kết nối. Ghi số dư trước và sau để phát hiện mất đồ hoặc trả hai lần.
2. Giữ [bản P1](https://github.com/minhphat67546-bit/Game-Roblox/tree/gameplay-p1) làm mốc. Theo [phiếu LC18](LastCore-P1.md), cần ít nhất 4/5 người mới tự mở rương trong 60 giây và về đúng quầy với đồ trong 300 giây. Một người phải đạt cả hai mốc. Không hướng dẫn hoặc tua giờ khi đo.
3. Thử P2 riêng với người mới. Sau khi đèn sáng, ghi lại có tự nhận nhiệm vụ, đi chuyến thứ hai và nộp thành công không. Quan sát cả người chơi không giành được pin. Theo dõi tỷ lệ ở lại 5 phút và quay lại hôm sau theo thiết bị, tách P1 và P2.
4. Kiểm tra bãi đáp với hai khách cùng lên, người đến đúng giây đóng cửa, thoát giữa chuyến và mạng chậm. Thử mở bảng, đổi trang, nộp đồ và bấm chỉ đường trên điện thoại. Kiểm tra danh sách người chơi dài có che mục tiêu hay không.

Các mốc `LC_JobAccepted`, `LC_JobDone`, `LC_Charge` và `LC_Evacuate` đánh dấu lần đầu trong từng phiên, không phải số lần lặp. Analytics dùng biến thể P2. Lune dùng tín hiệu, đồng hồ, nhân vật và DataStore mô phỏng, không đo hành vi người chơi thật.

## Chạy lại

```sh
bash scripts/check.sh
lune run tests/economy.luau 8311 250 first
lune run tests/economy.luau 8311 250 auto
lune run tests/economy.luau 8311 250 jobs
lune run tests/soak.luau 8311 128 protect
```

Đã qua 19 bộ kiểm tra trong `check.sh`. Lượt thử bổ sung thực hiện 20.003 yêu cầu trên 128 hồ sơ mô phỏng, gồm 241 lần Cất & nhặt thành công. Bài thử mới nằm trong [retention.luau](../tests/retention.luau), [journey.luau](../tests/journey.luau) và [ui.luau](../tests/ui.luau).
