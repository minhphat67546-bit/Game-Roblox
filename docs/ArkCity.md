# Ark City • Thành phố cuối cùng trên UFO

[Toàn cảnh](ArkCity.jpg) · [Lõi nhìn từ khu dân cư](ArkSun.jpg) · [Đại lộ](ArkStreet.jpg) · [Sân ga](ArkSquare.jpg)

Ở bản cũ, từ căn cứ đã nhìn thấy cây cầu, cụm rương và đường quay về. Thay vật phẩm ở cuối đường ít làm thay đổi quyết định của người chơi. Khi Trái Đất ở sau lưng mà dưới chân vẫn là những hòn đảo biệt lập, người chơi cũng khó cảm thấy mình đang ở trên chuyến tàu sơ tán.

## Tuyến chơi thử

1. Ra khỏi nhà A, tìm mặt trời vàng trên tháp. Cánh cổng màu cam dưới tháp đánh dấu đường vào khu tranh chấp. Hãy để dành chuyến vào lõi đến khi đã nhặt đủ mảnh pin.
2. Mở **Index → Khu phố → Đài thiên văn**. Đóng Index, theo biển đại lộ 01 ra ngoài, vào cửa chính và tìm Tủ quang học cùng Hộp thị kính phía sau hai quầy. Đi dọc vành đai để đến xưởng tiếp theo hoặc cắt qua phố để về nhà.
3. Từ quảng trường trước nhà ga, lên dốc theo biển **Nhật ký**. Máy đọc ở sân ga cho biết gia đình An đã chọn mang thứ gì trong chuyến đi cuối. Tìm ba trang còn lại ở các ga khác.

Các phố, công xưởng, ga và khu ở cùng nằm trên một boong. Mặt trời nhân tạo giúp tìm lõi từ xa. Đoàn tàu trên cao đang chạy để tạo chuyển động cho cảnh. Chưa thể lên tàu, đa số tầng cao chỉ có mặt ngoài. Các trang nhật ký không phát vật phẩm và chỉ ghi nhận trong phiên chơi.

## Ba hướng mở rộng có thể thử

| Hướng | Cách chơi | Điều cần kiểm chứng |
|---|---|---|
| **Thành phố hai tầng** | Mở một tầng hầm bảo trì từ ga đến bệnh viện. Đường phố sáng và dễ nhìn. Dưới hầm có lối tắt, cửa cần điện và chỗ nghe bước chân. | Người chơi có đổi đường khi mang đồ quý không? Hai đường đều đi qua cổng PvP khi vào lõi. |
| **Thành phố mất điện** | Một khu tắt đèn khi lõi quá tải. Người chơi có thể dùng pin mở phòng cứu hộ, còn người giữ pin đi thẳng tới lõi. Biển thoát hiểm vẫn sáng. | Có ai tự nguyện đổi pin lấy cơ hội mở căn phòng không? Người mới vẫn có thể rời khu vực. |
| **Thành phố di tản** | Cho đoàn tàu nhận khách, dùng loa ga báo toa hàng cứu trợ. Đi tàu nhanh nhưng người khác biết bạn sẽ xuống ở đâu. | Có xuất hiện phục kích quá nhiều ở một ga không? Lối đi bộ phải luôn dùng được. |

Ưu tiên thử tầng hầm ở một khu phố. Cho một nhóm người tự tìm hai rương và quay lại nhà mà không ghim đường, rồi hỏi họ nhận ra địa điểm nhờ điều gì. Nếu ai cũng chỉ nhớ số rương, hãy thêm dấu hiệu cho từng khu trước khi tăng diện tích.

## Cây và kho hàng

[Hàng cây tại mép tàu](ArkTrees.jpg) · [Quảng trường ga Tây](ArkWest.jpg) · [Mặt tiền Đài thiên văn](ArkFacade.jpg) · [Bên trong kho](ArkInterior.jpg) · [Góc nhìn người chơi](ArkChest.jpg)

Khi Play, các tán cây dùng chung một mẫu cành lá. Nếu máy không tạo được EditableMesh, game giữ các cụm lá có sẵn trong bản đồ. Tám cửa hàng ở vành ngoài có hai rương mỗi nơi. Đi vào cửa chính, qua lối giữa rồi rẽ trái hoặc phải sau quầy. Theo dõi mũi tên trong bảng nhiệm vụ. Khi đến gần, giữ E hoặc chạm nút Lục tìm.

## Kiểm tra bản thử

- Tệp cục bộ báo giới hạn 12 người. Phiên Studio chạy một người. Mô phỏng kiểm tra 12 người nhận căn cứ riêng, mở rương cá nhân và đổi chủ căn cứ.
- [Đo đường đi trên Server trong Play](../scripts/studio_paths.luau) đã đạt 92/92 tuyến khi tắt nhảy. Có 60 tuyến từ các nhà, 16 tuyến tới rương, 8 tuyến vành đai và 8 lối lên ga. Đã sửa đường dốc khiến hệ thống tìm đường chọn vòng qua ga khác. Lối dốc dài nhất trong lần thử này là 74 stud.
- Nhân vật đi bộ lên cả 8 đường dốc. Đã mở máy đọc ở 4 ga và kiểm tra tiến độ từ 1/4 đến 4/4. Đặt nhân vật trước từng rương, kích hoạt tương tác và kiểm tra bảng lục tìm ở đủ 16 rương phố 17–32. Cả 18 nhóm kiểm thử bằng Lune đều qua.
- Chưa đo hiệu năng trên điện thoại vật lý, thử 12 máy khách đồng thời hoặc kết nối dữ liệu bản phát hành.
