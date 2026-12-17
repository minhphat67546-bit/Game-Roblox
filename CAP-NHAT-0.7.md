# LastCore 0.7 — Tìm đồ, xếp ba lô và sưu tập

Mở **LastCore-v0.7.rbxlx** trong Roblox Studio rồi nhấn **F5**. Trong kho mã nguồn, tệp tương ứng là **LastCore.rbxlx**. Bản này tiếp nối bản PvP trên bản đồ của dự án.

## Những việc đã hoàn thành

### Kéo thả và nhặt đồ

- [x] Giữ góc trên bên trái của món ở ô dưới con trỏ, kể cả khi cầm nửa dưới của món cao nhiều ô. Khung báo trước và thao tác thả dùng chung tọa độ.
- [x] Cho hình món đi theo chuột hoặc ngón tay. Khung xanh báo có thể thả, khung đỏ báo không vừa. Hình đổi hướng theo chiều sẽ đặt. Nhấn **R** để xoay.
- [x] Giữ nguyên lưới ba lô khi rương soi tiếp món khác. Hủy kéo khi cửa sổ mất tiêu điểm. Chuột phải hủy lựa chọn.
- [x] Giữ **E** và rê qua các món để nhặt lần lượt. Mỗi lượt chờ máy chủ phản hồi rồi xác định lại vị trí món kế tiếp. Trên màn hình cảm ứng, chạm để nhặt nhanh.
- [x] Đổi bố cục theo màn hình. Khi cầm dọc, rương nằm phía trên ba lô. Khi cầm ngang trên màn hình thấp, các nút nằm bên cạnh. Chừa chỗ cho thanh Roblox.

### Tìm kiếm và độ hiếm

- [x] Kính lúp quét trên bóng vật phẩm, có vệt soi và thanh tiến độ. Giữ thời gian tìm theo độ hiếm từ 0,65 đến 6,5 giây. Máy chủ quyết định thời điểm mở thông tin.
- [x] Tạo sáu chuỗi âm khác nhau bằng cách thay đổi nốt, nhịp và âm lượng của âm có sẵn trong Roblox. Nút **Âm** bật hoặc tắt phát âm khi tìm thấy đồ.
- [x] Đồ vàng và đỏ có viền sáng cùng vệt sáng quét riêng trong ô. Nút **Sáng** tắt hiệu ứng này. Việc vẽ lại giao diện không phát lại âm hay ánh sáng của cùng một lần phát hiện.
- [x] Hiện nhãn **MỚI** khi vừa soi thấy món thuộc bộ sưu tập chưa từng nhặt.

### Ba lô, túi an toàn và kho

- [x] **G / Xếp gọn** ưu tiên món lớn trước, thử cả hai chiều. Chỉ đổi bố cục khi tìm được cách đặt toàn bộ. Túi an toàn và kho giữ nguyên vị trí.
- [x] **G / Hoàn tác** khôi phục cách xếp trước khi người chơi đổi trạng thái đồ hoặc rương. Máy chủ từ chối yêu cầu cũ để tránh thay nhầm vật phẩm.
- [x] **Tự xếp** áp dụng khi nhặt nhanh, nhặt đồ rơi hoặc lấy nhanh từ túi an toàn về ba lô. Mặc định tắt để tôn trọng cách xếp tay. Hồ sơ lưu lựa chọn này. Kéo thả thủ công luôn ưu tiên ô đã chọn.
- [x] **L / Khóa** ngăn bán và bỏ nhầm ở cả giao diện và máy chủ. Biểu tượng khóa theo món qua ba lô, túi an toàn, kho và lần đăng nhập sau. Khóa không miễn rơi đồ khi va chạm hoặc bị hạ.
- [x] **Giá/ô** hiển thị giá bán chia cho số ô, làm tròn đến xu gần nhất. Chọn món để xem cả giá bán và xu/ô. Tắt nút này để xem tên hoặc kích thước trên ô.
- [x] **Q / Cất** chuyển nhanh món đã chọn giữa ba lô và túi an toàn 2 × 2. Nếu không vừa, món ở nguyên chỗ cũ.
- [x] **Cất gợi ý** tìm trường hợp chỉ cần chuyển một món vào túi an toàn là có đủ khoảng trống liền nhau. Nếu có nhiều cách, game viền vàng món có giá bán cao nhất trong các lựa chọn phù hợp. Chỉ khi bấm nút hoặc **Q** mới cất. Nhặt lại món trong rương sau khi cất.
- [x] Giữ nguyên thứ tự các món khi vũ khí đã bảo vệ toàn bộ đồ có nguy cơ rơi. Bỏ qua phản hồi nhặt cũ nếu người chơi đã chuyển lựa chọn hoặc ba lô đã thay đổi.

### Ngắm 3D và mục tiêu sưu tập

- [x] Giữ ngưỡng **50.000 xu** của dự án. Chỉ món vàng và đỏ đủ điều kiện có khung 3D và thao tác cầm trên tay. Các món dưới vàng chỉ dùng hình 2D trong giao diện.
- [x] Xoay 360° bằng kéo ngang hoặc dọc. Tự xoay dừng khi người chơi kéo. Có nút bật lại, tạm dừng và đặt lại.
- [x] Thu phóng từ 65% đến 220% bằng con lăn, hai ngón hoặc nút **− / +**. Khung ngắm tự co giãn độc lập với số hàng của ba lô.
- [x] **J / Sổ tay** theo dõi 32 món LC48–LC79 trong sáu nhóm. Mỗi thẻ ghi nguồn, giá, kích thước và tình trạng đã nhặt. Người chơi có thể ghim một rương và xem khoảng cách trên đảo.
- [x] Khi ghim Lõi Xích Nhật, hiển thị thời gian chờ và khu vực được công bố. Vị trí chính xác của rương đỏ vẫn được giữ kín.
- [x] Chỉ ghi nhận sau khi nhặt thành công. Bán hoặc làm rơi món sau đó vẫn giữ dấu sưu tập. Với hồ sơ cũ, ghi nhận những món còn trong ba lô, túi an toàn và kho. Không thể khôi phục lịch sử các món đã bán trước bản này.

## Kết quả kiểm tra

| Hạng mục | Kết quả |
|---|---|
| Đồng bộ mã nguồn và tệp game | 16 script, 7.545 đối tượng. Bản đồ, ánh sáng môi trường và dữ liệu hình ảnh, mô hình giống bản PvP trước đó. |
| Tọa độ và thao tác | 13.200 điểm kiểm tra, 40 lượt kéo bằng chuột hoặc cảm ứng có cập nhật giữa chừng, 28 tổ hợp màn hình và cấp ba lô. |
| Xếp đồ | 100.209 tổ hợp của sáu kích thước hiện có ở bốn cấp ba lô. Xếp vừa 100.125 tổ hợp. Bộ kiểm tra độc lập xác nhận 84 tổ hợp còn lại không thể xếp vừa. |
| Chạy lặp trong quá trình phát triển | 57 đợt trên các bản liên tiếp, 2.280 hồ sơ mô phỏng và 359.834 yêu cầu. |
| Chạy riêng trên bản cuối | 2.280 hồ sơ với 360.696 yêu cầu ngẫu nhiên. Các kiểm tra mất đồ, trùng đồ, chồng ô, tọa độ, giá trị và khóa đều đạt. |
| Tranh tài nguyên | Mô phỏng tám người qua chín đợt rương, hai lần tranh đồ đỏ, hai lần giao pin lõi và một sự kiện tận thế. Chạy theo đồng hồ thực trong quá trình phát triển và chạy lại với đồng hồ tăng tốc ở bản cuối. |
| Hồi quy | Đạt cả 10 nhóm kiểm tra bằng `bash scripts/check.sh`, bao gồm PvP, nhặt đồ rơi, chuyển túi, lưu hồ sơ giả lập, kính lúp, chuỗi âm, ánh sáng và điều khiển 3D. |

## Những phần còn cần thử trong Roblox Studio

Các kiểm tra trên máy đám mây dùng Luau và Lune. Chưa chạy Roblox Studio, nghe âm trên thiết bị thật hoặc kiểm tra DataStore trực tuyến. Trong Studio, hồ sơ thử chỉ tồn tại trong phiên.

1. Mở tủ ở bệnh viện, kéo món cao hai ô bằng nửa dưới của nó trong lúc kính lúp đang quét món kế tiếp.
2. Thử **G** hai lần, bật **Tự xếp**, chuyển món bằng **Q** và kiểm tra khóa bằng **L** ở quầy bán.
3. Chạy một người và bấm **Thử LC76–79** để thử xoay, thu phóng và cầm đồ. Bấm **Tua 1 đợt** sáu lần từ đầu phiên để thử rương đỏ. Nghe các âm và xem ánh sáng khi soi rương thật.
4. Thử bằng hai máy khách trong Studio để kiểm tra thao tác tranh rương và va chạm. Nếu Roblox chưa cho phép API ảnh hoặc mô hình, game dùng biểu tượng pixel và mô hình ghép từ Part.
