# LastCore · Đề xuất cho chủ game

Tài liệu này tách khỏi bản sửa lỗi gameplay. Nền không gian và chuyển động rời Trái Đất của bản 0.9 vẫn chạy độc lập trên từng máy. Các con số dưới đây là mức thử. Chưa thay đổi luật chơi, hồ sơ, giao diện hay phần thưởng.

## GP-07 · Giao pin để làm gì?

Mỗi đợt 30 phút có một rương lõi chung. Nhóm 8 người không tạo ra 8 pin. Vì vậy, nếu muốn một người chơi đơn có thể trải nghiệm chuyến bay đầu tiên, nên thử ngưỡng **1 pin cho cả máy chủ**.

| Hướng | Cách tính | Khi chơi đơn | Khi chơi nhóm | Điều cần quan sát |
|---|---|---|---|---|
| Danh hiệu cá nhân | Dựa trên số pin đã giao `delivered`. Mốc 1, 5, 15 mở lần lượt Người vận chuyển, Người giữ lõi, Hoa tiêu | Có mục tiêu dài hạn qua nhiều phiên. Mốc đầu đạt ngay khi giao lần đầu | Người hộ tống có thể thấy công sức của mình không được ghi nhận | Theo dõi tỷ lệ người giao lần hai và số người khác nhau giao pin mỗi máy chủ |
| Nạp chung cho đĩa bay | Một lần giao hợp lệ tại quầy riêng nạp 1 đơn vị cho máy chủ và mở một chuyến. Chỉ trừ khi cất cánh | Có thể tự mở chuyến. Chờ ngắn sau khi giao | Cả nhóm có lý do bảo vệ người cầm pin. Người không tham gia vẫn có thể đi cùng | Theo dõi tỷ lệ lên tàu, số người tới trễ và việc chặn đường về quầy |

**Khuyến nghị thử trước** là danh hiệu vì có thể suy ra trực tiếp từ số pin đã lưu. Nếu thử nạp chung sau đó, vẫn giữ số pin cá nhân. Chỉ cộng năng lượng khi máy chủ đổi trạng thái từ đang mang pin sang đã giao. Gửi lặp, tải hồ sơ và mở lại quầy không sinh năng lượng. Pin giao trong lúc đã có chuyến được xếp cho chuyến sau. Năng lượng chưa dùng thuộc phiên máy chủ, không chuyển sang máy chủ khác.

## GP-08 · Một chuyến sơ tán thử nghiệm

Đĩa bay lớn đã rời Trái Đất trong bản 0.9. Đề xuất dùng một tàu con để sơ tán người từ boong ngoài về căn cứ. Nạp pin cho hệ thống vận chuyển trên đĩa bay không làm đặt lại cảnh bầu trời.

Mốc 0 là lúc máy chủ nhận đủ năng lượng và chưa có chuyến chạy. Chọn bãi đáp ngoài bán kính 120 stud. Giữ luật va chạm ở vòng ngoài trong lúc di chuyển. Khoang đã lên tàu tách khỏi giao tranh.

| Thời gian sau mốc 0 | Giai đoạn | Xử lý của máy chủ |
|---|---|---|
| 0–15 giây | Cảnh báo | Giữ chỗ cho một đơn vị năng lượng. Công bố bãi đáp và thời điểm đóng cửa |
| 15–75 giây | Tập kết | Hiện hướng dẫn. Người chơi có thể quay lại căn cứ gửi đồ trước khi tới bãi |
| 75–90 giây | Nạp năng lượng | Xác nhận bãi đáp và chuyến còn hợp lệ. Nếu bị hủy, trả năng lượng, không thay đổi đồ |
| 90–120 giây | Mở cửa | Nhận tối đa 8 người còn sống trong vùng cửa. Máy chủ chốt một chỗ mỗi người, ngừng nhặt, giao dịch và chiến đấu khi đã lên tàu |
| Từ giây 120 | Cất cánh | Chốt danh sách trước khi tính thưởng. Có hành khách thì tiêu 1 năng lượng và đưa họ về căn cứ riêng. Nếu tàu trống, giữ năng lượng và cho phép gọi lại tại quầy sau 60 giây |

- **Lên kịp.** Giữ ba lô, túi an toàn và kho. Tàu đưa người chơi về căn cứ, không tự bán hay gửi đồ. Pin đang mang vẫn phải giao tại quầy riêng. Lợi ích của chuyến bay là chặng về an toàn.
- **Vào trận muộn.** Nhận đúng giai đoạn và hạn đóng cửa của máy chủ. Có thể lên nếu được xác nhận trước giây 120. Đúng hạn hoặc sau hạn thì đợi chuyến kế tiếp.
- **Bị hạ trước khi lên.** Áp dụng luật rơi hiện có theo vị trí. Ngoài lõi chỉ rơi pin khi chết. Trong lõi rơi thêm đồ rủi ro sau bảo vệ của vũ khí. Túi an toàn và kho giữ nguyên. Hồi sinh kịp vẫn có thể trở lại cửa.
- **Lỡ tàu.** Tiếp tục trên boong với đồ hiện có, không mất thêm gì. Rời máy chủ trước khi cất cánh thì hủy chỗ và dùng quy trình rời trận hiện hành, không có lần giao pin hay lần thưởng nào từ tàu.

## GP-09 · Ba nhiệm vụ ngắn

Chọn một nhiệm vụ tại quầy của mình, tìm đúng món trong chuyến đi, sau đó mang về quầy. Cho phép dùng túi an toàn. Mỗi món nộp được tiêu thụ và trả **giá bán gốc cộng thưởng**. Thông báo rõ tổng xu trước khi xác nhận. Không tự lấy đồ bị khóa.

| Chuyến | Điều kiện hoàn thành | Tính xu theo bảng giá hiện tại | Lý do chọn |
|---|---|---|---|
| Cứu trợ bệnh viện | Nhận Băng cuộn LC49 từ Tủ cấp cứu `Outer_01`, nộp 1 cuộn | 200 + 200 = **400 xu** | Mục tiêu 1 ô để làm quen với túi an toàn |
| Khôi phục điện | Nhận Cầu dao LC68 từ Tủ biến áp `Outer_07`, nộp 1 chiếc để cấp điện cho căn cứ | 1.080 + 320 = **1.400 xu** | Đủ tiền mua Kiếm sao nếu bắt đầu với 0 xu |
| Nối lại tín hiệu | Nhận Bộ phát vệ tinh LC66 từ Tủ ăng-ten `Outer_14`, mang về lắp tại quầy | 8.800 + 880 = **9.680 xu** | Món 2 × 3 không vừa túi an toàn. Phải cân nhắc về ngay hay tìm thêm |

**Chặn nhận lặp.** Mỗi mã nhiệm vụ được thưởng tối đa một lần mỗi người mỗi ngày UTC. Khi lấy thành công, máy chủ đánh dấu món đúng nguồn sau lúc nhận nhiệm vụ. Soi rương, hàng tồn kho cũ, nhặt từ người khác và mở Index không tính. Nếu món rơi thì hủy dấu. Không bảo đảm rương luôn có món yêu cầu, có thể thử lại ở đợt sau.

Khi nộp, kiểm tra lại ngày, chủ quầy, khoảng cách, phiên bản túi, mã nhiệm vụ, nguồn và khóa. Dùng cùng một lần cập nhật hồ sơ để trừ đúng một món, cộng xu và ghi ngày nhận thưởng theo mã. Dùng khóa phiên hiện có, chặn thao tác song song khi ghi. Gọi lại sau mất kết nối phải đọc kết quả đã lưu trước khi xử lý tiếp. Nếu ghi thất bại thì không công bố thưởng hoặc xóa món khỏi trạng thái đã xác nhận.

## GP-10 · Kỹ năng cá nhân

Để sau theo quyết định của chủ game. Khi mở lại mục này, cần chốt cách chọn, hồi chiêu, cách đối phó trong lõi và kiểm tra luật không gây sát thương ngoài lõi.
