# LastCore 0.10 · Kiểm tra P0 trước khi gộp

**Chờ thử trong Roblox Studio và một trải nghiệm riêng có DataStore.** Các kết quả dưới đây là mô phỏng bằng Lune 0.11.2. Chưa gộp PR hoặc phát hành game.

## Bản được thử

Đã chạy bộ kiểm tra của [PR #1](https://github.com/minhphat67546-bit/Game-Roblox/pull/1) tại `e6ea184` trên nền 0.9. Cả hai lỗi của PR đều tái hiện trên `main` 0.10 tại `02f4737` trước khi sửa. Bản thử dùng tệp bản đồ của 0.10, áp dụng mã và bài thử gameplay rồi dựng lại bằng `scripts/build.py`. So với 0.10, chỉ phần mã của Loot, LootServer, Career và Encounter trong XML thay đổi. Orbit, Outposts và các tài nguyên giữ nguyên.

| STT | Kết quả mô phỏng | Bài thử trong thư mục `tests/` |
|---|---|---|
| 01 | Hai hồ sơ xuất hiện ở A và E. Giao diện xử lý phản hồi của từng người, mở và đóng được ba lô và rương. | `ui.luau`, `outposts.luau` |
| 02 | Sau khi nhặt pin rơi lúc soi, cả kéo tay và nhặt nhanh đều bị từ chối trước khi trừ món hoặc chiếm rương. Người hồi sinh lấy đủ 3 món. Hai bên giao được mỗi người 1 pin. | `journey.luau`, `inventory.luau` |
| 03 | Mảnh chỉ tăng khi lấy món đầu thành công. Sai quầy, cách quầy 13,1 stud và lệnh cũ đều bị từ chối. Kho đầy vẫn nhận pin. Khi còn 1 ô, chỉ món vừa ô được gửi. | `journey.luau` |
| 04 | Chết, gỡ nhân vật rồi thoát theo các thứ tự khác nhau chỉ tạo 1 gói. Hai người chia được gói khi một ba lô gần đầy. Nhặt được trước 120 giây, bị từ chối từ đúng 120 giây. | `journey.luau`, `field.luau` |
| 05 | Tải lại hồ sơ v1, đồ khóa, kho, túi an toàn, xu, vũ khí, Index và số pin đã giao. Pin đang cầm và mảnh trở về 0. Đã thử mất kết nối, lưu chậm, mất phản hồi sau khi ghi và vào lại lúc đang thử ghi lại. | `inventory.luau`, `journey.luau`, `persistence.luau` |
| 06 | LC79 có một chủ mỗi đợt. Từ phút 35 không thể nhận món cũ kể cả khi đã soi. Phút 60 mở lõi và có 3 kiện ở 3 khu. Đã thử vào muộn và hết hạn khi còn đồ. | `hour.luau`, `timeline.luau` |
| 07 | Build, biên dịch, phân tích tĩnh và 15 bộ kiểm tra đều qua. Timeline nhanh có 8 hồ sơ, 2 LC79, 2 pin giao, 1 đợt tiếp tế trong 9 chu kỳ. Thử ngẫu nhiên bổ sung có 20.235 lệnh trên 128 hồ sơ. | `scripts/check.sh`, `soak.luau` |

## Lỗi khi gián đoạn lưu

Trước khi sửa, người mang món rủi ro đã lưu thoát trong lõi. Ba lần ghi liên tiếp thất bại. Người bên cạnh nhặt món rồi lưu thành công. Sau khi khóa hồ sơ cũ hết hạn, hai người vào lại đều có món đó.

Máy chủ giờ chỉ cho nhặt gói có vật phẩm của người chơi khi bản lưu đã xác nhận trừ đồ. Mỗi lần ghi xác nhận đúng phiên bản ba lô tại thời điểm bắt đầu ghi. Hồ sơ v1 có thêm trường tùy chọn `lastRelease` (chuỗi, mặc định `nil`). Máy chủ ghi mã phiên vào trường này khi trả khóa hồ sơ để nhận ra lần ghi đã thành công nhưng mất phản hồi. Trường này chỉ dùng trên máy chủ. Khi thoát, máy chủ thử tối đa 6 lần. Gói chỉ chứa pin, kiện thời tiết và lượt Studio không cần đợi ghi.

Nếu dịch vụ ngừng suốt các lần thử, gói vẫn hết hạn sau 120 giây. Khi đó người khác không nhận được bản sao, chủ cũ có thể trở lại với bản lưu gần nhất. Những thay đổi chưa ghi vẫn có thể mất. Hai hồ sơ không được ghi trong một giao dịch chung.

## Việc còn cần thử

1. Mở `LastCore.rbxlx` trong **Server & Clients** với 2 người. Kiểm tra cửa sổ Output, điểm xuất hiện, phím B, mở cùng rương ngoài, di chuyển tới quầy và thao tác khi có độ trễ.
2. Mỗi người lấy đồ ở 2 rương ngoài. Một người lấy pin ở đợt đầu, giữ tới đợt sau và bị hạ bên cạnh Core_01. Thử tranh gói, mở lại rương, giao pin, thử sai quầy và hồi sinh. Khi cửa sổ rương mở, HUD tắt lời nhắc tương tác. Ca nhặt pin giữa lúc soi trong Lune gọi trực tiếp tín hiệu máy chủ để kiểm tra thứ tự sự kiện. Cần xác minh thứ tự thực tế trong Studio.
3. Kiểm tra LC79 ở phút 30, 35 và 60 tính từ khi máy chủ bắt đầu. Cho một người vào muộn và để lại một phần kiện tới phút 65. Nút tua thời gian chỉ hoạt động trong lượt Studio một người.
4. Dùng một trải nghiệm thử riêng đã xuất bản với dữ liệu thử. Chơi ngoài Studio vì `Career` chủ động tắt lưu trong Studio. So sánh cả hai hồ sơ trước và sau khi rơi đồ, giao pin, thoát và vào lại. Kiểm tra cả lúc ghi chậm. Tránh dùng dữ liệu người chơi thật.

## Phối hợp với AI phụ trách UI

Giao diện dùng các trường hiện có của `LastCoreEvents`. Không cần thêm trường mạng cho bản sửa này.

- **Rương lõi** — Kiểm tra `event="notice"` và `msg` khi máy chủ từ chối pin thứ hai. Lời nhắc “Hãy giao pin lõi trước.” cần đọc được khi đang mở ba lô, cả lúc kéo thả và nhặt nhanh.
- **Gói rơi** — Kiểm tra lời nhắc `Salvage.ActionText` chuyển từ “Đang lưu đồ rơi…” sang “Nhặt đồ rơi”. Khi bấm sớm, máy chủ gửi `msg` yêu cầu thử lại mà không kèm `event`. Giữ đồng hồ hết hạn trên `ObjectText`. Thử trên màn hình nhỏ khi đồng thời có thông báo tiếp tế.
- **LC79** — Kiểm tra nhãn khu vực theo `redArea` khi vào muộn và khi có người nhận đồ. Xóa tín hiệu cũ lúc giá trị trở về `nil`, kể cả khi bảng Index đang mở.

## Chạy lại trên bản thử

```sh
python3 scripts/build.py
bash scripts/check.sh
lune run tests/timeline.luau
lune run tests/soak.luau 8311 128
```
