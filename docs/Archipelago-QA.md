# Kiểm thử LastCore • 12 căn cứ và 8 đảo xa

[Toàn cảnh](Archipelago.jpg) · [Chọn đảo trong Index](IslandGuide.jpg) · [Màn hình điện thoại mô phỏng](IslandPhone.jpg) · [Xưởng tàu](Harbour12.jpg) · [Hải đăng](Tower12.jpg)

## Trong Roblox Studio

Bản cục bộ có `Players.MaxPlayers = 12` ở cả Edit và Play. Phiên Play dùng một người chơi. Place chưa kết nối với trải nghiệm đã phát hành.

| Nội dung | Kết quả |
|---|---|
| Từ điểm hồi sinh đến kho, quầy bán, quầy nâng cấp, rương cũ gần nhất và lối lên cầu gần nhất | 60/60 tuyến |
| Từ đầu cầu phía đảo chính đến trước từng rương mới | 16/16 tuyến |
| Từ mỗi đảo đến đảo kế tiếp theo vòng ngoài | 8/8 tuyến |
| Đứng trước rương và kích hoạt tương tác, nhận đúng tên từ máy chủ và mở bảng lục tìm | 16/16 rương từ Outer_17 đến Outer_32 |
| Ghim Đài thiên văn rồi nhặt ở cả hai rương | Đạt 2/2 mảnh pin. [Lần nhặt đầu](LensBag.jpg) cho Thấu kính sao 80% trị giá 1.312 xu, lần sau cho Thấu kính sao 100% trị giá 1.640 xu |
| Luồng sáng động cơ | Đã dời ra sau vành đảo và [kiểm tra lại khu rương](CleanBay.jpg) |

Để lặp lại phép đo, nhấn Play, chọn Server và chạy nội dung [studio_paths.luau](../scripts/studio_paths.luau) trong Command Bar. `PathfindingService` dùng bán kính nhân vật 2 stud, cao 5 stud, tắt nhảy. Sau khi nâng mái, cả 84 tuyến đều có đường đi. Tuyến dài nhất khoảng 510 stud, điểm thấp nhất ở Y = 0. Bài đo chỉ tính đường. Lượt thử mở rương đặt nhân vật trước từng nắp để kiểm tra riêng luồng tương tác.

## Mô phỏng máy chủ

- Cả 18 nhóm kiểm thử đều đạt. Kiểm tra bản dựng ghi nhận 12.264 đối tượng và 24 script. Biên dịch Luau và phân tích ba mô-đun SlotGrid, Packing và Inspection đều thành công.
- 12 hồ sơ nhận 12 căn cứ khác nhau, hồi sinh đúng điểm, dùng đúng quầy và cùng lấy đồ riêng ở một rương. Máy chủ từ chối người thứ 13. Khi đổi chủ căn cứ L, người mới nhận kho trống. Chủ cũ đăng nhập lại vẫn có ba món đã cất.
- Trong 9 đợt, 12 hồ sơ hoàn thành 2 lần giao pin lõi, 2 lần nhận rương đỏ độc quyền và gặp 1 đợt thiên tai. Mô phỏng tải riêng với 128 hồ sơ hoàn thành 36.845 yêu cầu với seed 8311.

## Phạm vi còn lại

Chưa chạy đồng thời 12 máy khách thật, chưa đo hiệu năng trên điện thoại vật lý và chưa dùng DataStore của game đã phát hành. Trước khi phát hành, cần kiểm tra giới hạn người chơi của place đích và thử 12 máy khách cùng vào, mở rương rồi đổi người tại một căn cứ.
