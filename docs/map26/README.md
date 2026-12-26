# Khảo sát bản đồ #26 · 12 căn cứ LastCore

**Phạm vi** — [main 18984c4](https://github.com/minhphat67546-bit/Game-Roblox/commit/18984c42e39ed91798ec81781a9ee9f94b611c12), tệp LastCore.rbxlx. Đây là khảo sát tĩnh của bản Git, chưa nghiệm thu F/GF05. Chưa thay đổi đối tượng, vị trí tiếp tế, mã gameplay hoặc giao diện. Không bật sự kiện.

## Ưu tiên rà tuyến J → Nhà kính

I–L cùng cách tâm điểm tiếp tế đối diện 117 stud theo đường thẳng. Cả bốn đường thẳng đều cắt tường sau của khu. Cự ly dưới đây kết thúc khi vào vùng tương tác. Thời gian chỉ tính di chuyển, cộng riêng 0,15 s giữ nút. Không tính thời gian xuất hiện, tìm đồ hay chờ mở cửa.

| Tuyến | Vật cản đầu tiên dưới 05_Districts | X, Z tiếp cận | Stud | 16 stud/s | 25 stud/s | 40 stud/s |
|---|---|---|---:|---:|---:|---:|
| I → 01 Bệnh viện | Hospital/Interior/Back | 82, −178 | 129,04 | 8,07 s | 5,16 s | 3,23 s |
| J → 03 Nhà kính | Orchard/Interior/Back | 170, 82 | 173,12 | 10,82 s | 6,92 s | 4,33 s |
| K → 05 Trạm xăng | FuelStop/Interior/Back | −62, 178 | 143,31 | 8,96 s | 5,73 s | 3,58 s |
| L → 07 Trạm sóng | Radio/Interior/Back | −184, −69 | 128,65 | 8,04 s | 5,15 s | 3,22 s |

Trên nhóm bốn tuyến này, chênh lệch lớn nhất là **34,6%** (dài nhất / ngắn nhất − 1). Nếu lấy L làm chuẩn, mốc +10% là 141,52 stud. J vượt khoảng 31,60 và K vượt khoảng 1,79 stud. Sai số lưới có thể ảnh hưởng kết luận ở K. Đối chiếu J trước, nhất là đoạn vòng từ (220, 117) qua (199, 135) đến (160, 110). Rà lối bên hông và khoảng trống ở góc nhà kính trước khi cân nhắc sửa hình học. Không suy ra cần tháo tường hay dời kiện từ phép đo này.

## Đường chính, lối phụ và quay về quầy

Chữ ở cột trục là hướng đường theo căn cứ A–H, tính từ bắc theo chiều kim đồng hồ. Điểm cuối nằm ở bán kính 127, ngoài vùng PvP. Lối phụ giả định chỉ đoạn trục chính từ vòng bán kính 253 vào tâm bị chặn. Đi theo vòng tới trục kề. Đây là phương án nếu đoạn đó bị chặn, không xử lý trường hợp cầu riêng của căn cứ bị cắt. Hai hướng bằng nhau thì chọn trục có chữ đứng trước. Không có cơ chế khóa riêng cho tiếp tế trong [ghi chú gameplay #24](https://github.com/minhphat67546-bit/Game-Roblox/issues/26#issuecomment-7959379384).

| Căn cứ | Trục chính / phụ | Chính / phụ (stud) | Khu tới nhanh nhất | Tới vùng nhặt (stud) | Trung bình kiện đơn | Trung bình gần nhất khi có 3 kiện |
|---|---|---:|---|---:|---:|---:|
| I | A / B | 259,20 / 308,85 | 01 Bệnh viện | 129,04 | 432,00 | 243,41 |
| J | C / D | 259,20 / 308,85 | 12 Vườn san hô | 147,07 | 438,17 | 251,56 |
| K | E / F | 259,20 / 308,85 | 05 Trạm xăng | 143,31 | 433,02 | 246,18 |
| L | G / H | 259,20 / 308,85 | 07 Trạm sóng | 128,65 | 432,07 | 243,37 |
| A | A / B | 178 / 376,63 | 09 Đài thiên văn | 153,68 | 438,62 | 256,62 |
| B | B / A | 178 / 376,63 | 01 Bệnh viện | 149,74 | 438,20 | 255,68 |
| C | C / B | 178 / 376,63 | 11 Xưởng tàu | 153,68 | 439,02 | 257,50 |
| D | D / C | 178 / 376,63 | 12 Vườn san hô | 152,64 | 439,93 | 259,02 |
| E | E / D | 178 / 376,63 | 13 Đài dẫn tàu | 153,68 | 437,84 | 255,79 |
| F | F / E | 178 / 376,63 | 06 Chung cư | 152,23 | 437,60 | 255,30 |
| G | G / F | 178 / 376,63 | 07 Trạm sóng | 149,58 | 437,18 | 252,79 |
| H | H / A | 178 / 376,63 | 07 Trạm sóng | 149,74 | 438,33 | 255,48 |

- Lưới không ghi nhận vật cản cắt đường tâm của 12 tuyến chính và 12 phương án vòng. Tuyến chính I–L dài hơn A–H khoảng 45,6%. Đích trên các trục khác nhau, phải xác nhận nhóm tuyến cạnh tranh tương đương trước khi áp tiêu chí 10%.
- Khi quay về, đi ngược tuyến đã chọn đến spawn. Từ đó tới điểm đứng trước quầy bán là 16 stud, nâng cấp 22,36, kho 16 và máy tập 17,24 ở cả 12 nhà. Lưới chưa phát hiện đường cụt trên các đoạn nối. Điểm đứng cách tâm quầy 5 stud theo +Z cục bộ, trước kho 6, sau băng chạy 3. Vẫn cần đối chiếu vùng tương tác 3D.
- 12 máy tập đều có màn hình phía trước và hướng chạy từ nhà về phía thành phố. Các phần nâng cấp trong [BaseAppearance](../../src/server/BaseAppearance.luau) đặt CanCollide=false. Chưa đánh giá che khuất tầm nhìn, mép vỉa hè, chồng mặt đường hay va chạm động theo cấp.
- Chênh lệch trung bình giữa căn cứ cao nhất và thấp nhất là 1,84% với 16 khu đồng xác suất, 6,43% với 560 tổ hợp ba khu. Các giá trị trung bình che khuất trường hợp J ở trên.

## Dữ liệu cho #25 và Astra

- [routes.csv](routes.csv) chứa các điểm X Z theo thứ tự của mỗi đường chính và đường phụ, cách nhau bằng dấu /. Điểm đầu là spawn, điểm sau là chỗ vào vòng. Với I–L dùng thêm mốc Junction tương ứng trong 09_ArkCity. Các điểm theo bán kính là mốc tính toán, chưa phải đối tượng có tên trong game.
- [markers.csv](markers.csv) có 72 mốc theo đường dẫn tương đối từ Workspace.LastCore, tọa độ tâm và điểm tiếp cận. Dùng đường dẫn để tìm đối tượng trong bản mới. Không gắn cố định tọa độ này vào minimap.
- [supplies.csv](supplies.csv) có 192 tuyến, ba tốc độ, vị trí vào vùng nhặt, vật cản đầu tiên trên đường thẳng và đường đi mẫu. [summary.csv](summary.csv) tổng hợp theo căn cứ. Mã khu lấy theo District trong bảng gameplay, không dùng số thứ tự Drop_ làm mã cố định. Khi chạy, đối chiếu tên khu trong thuộc tính District của LostPack với bảng khu. Không gộp LC79 vào tiếp tế.
- Cần xác nhận trên F/GF05 khi có bản bàn giao riêng: tên bản, mốc lưu, ảnh trước/sau, đường thực khi mất cửa, các lần nhặt xuyên tường, độ cao vỉa hè và hướng hiển thị minimap. Chưa chốt marker và chưa xác nhận đạt P0.

## Tái tạo dữ liệu

Từ thư mục gốc, dùng Python 3.10+ và tệp place gốc của commit trên. Chạy `python scripts/map26.py` để xuất bốn CSV vào thư mục survey-26. Script chỉ đọc place, kiểm tra mã blob để tránh áp công thức của bản cũ vào bản mới.

Dùng lưới XZ 1 stud, 8 hướng, không cắt góc chéo, làm tròn spawn về ô gần nhất. Giả định mặt CityDeck liên tục tới bán kính 500 và bỏ vùng PvP ≤120. Chiếu hộp bao của vật thể có va chạm cắt dải cao 1–5,5 stud, chừa 2 stud mỗi phía. Mô hình phẳng có thể bỏ sót chênh cao, tính dư vật cản cong và cho phép đi ngoài đường lát. Tuyến chính theo [studio_exits](../../scripts/studio_exits.luau), lấy mẫu mỗi 0,25 stud. Tuyến tiếp tế dùng Dijkstra riêng, không buộc đi theo chỉ dẫn. Ước lượng gốc nhân vật Y=3, tâm kiện Y=2, bán kính hiển thị 11 stud, máy chủ kiểm tra 12. Không bắt buộc nhìn thẳng nên một số ô có thể nằm sau tường. Các số liệu là ước tính, không phải thời gian chạy thực.

