# LastCore

Mở [LastCore.rbxlx](LastCore.rbxlx) bằng Roblox Studio và nhấn **Play** (F5). Tệp này chứa bản đồ, mã, ảnh thu nhỏ và dữ liệu dựng vật phẩm. Không cần nhập GLB hay chạy Rojo để chơi thử.

## Thử trong Studio

1. Chạy một người. Bấm **Thử LC76–79** để nhận lần lượt La bàn thời gian, Trụ nhật hoa, Lò phản ứng sao và Lõi Xích Nhật. Mỗi lần bấm thêm một món vào ba lô nếu còn chỗ. Nút chỉ hoạt động khi thử một mình trong Studio và không lưu đồ thử vào hồ sơ thật.
2. Kéo trong khung **Ngắm 3D** để xoay. Bấm **Cầm trên tay** rồi mở **B** và chọn lại món để cất. Đồ vẫn chiếm ô trong túi. Khi bán, bỏ, cất vào kho hoặc chết, mô hình trên tay biến mất.
3. Đến bệnh viện và giữ **E** để mở tủ. Sau khi soi xong, kéo món từ bất kỳ ô nào của nó. Góc trên trái sẽ vào ô dưới con trỏ. Kiểm tra bằng món cao hai ô, đặc biệt khi cầm nửa dưới. Khung xanh cho biết vị trí sẽ nhận đồ, khung đỏ báo không vừa.
4. Bấm **R** khi chọn để xoay. Nếu chỉ chiều kia vừa, game tự xoay. Giữ **E** và rê qua các món đã hiện để lấy nhanh, hoặc chạm để lấy trên điện thoại. Chuột phải hủy chọn. Nhặt nhanh chỉ tìm chỗ trống cho món mới. Nếu không vừa, đồ vẫn ở rương.
5. Mở **B**, chuyển qua **An toàn** và kéo món từ ba lô vào túi 2 × 2. Món quá lớn vẫn ở ba lô. Kiểm tra chuyển đồ qua các trang kho tại quầy căn cứ.

## Vật phẩm

[Bảng vật phẩm](assets/items.csv) liệt kê mã, kích thước, giá, màu và thời gian soi. Nhóm LC48–LC78 sử dụng mô hình và ảnh nền trong của dự án. Mỗi lượt tạo rương tại bệnh viện, nhà máy điện, trạm xăng, trạm sóng và lõi có 75% cơ hội thêm một món của nhóm tương ứng. Món đặc trưng cũ vẫn có mặt. Trước khi soi xong chỉ hiện bóng của món đồ.

LC79 là vật phẩm đỏ mới. Sau mỗi 30 phút tính từ lúc máy chủ bắt đầu, một trong 16 rương ngoài được chọn ngẫu nhiên để chứa riêng một Lõi Xích Nhật trong 5 phút. Mọi người tranh cùng một món. Sau đợt, rương trở về chế độ cá nhân. Bấm **Studio / Tua 1 đợt** sáu lần từ lúc bắt đầu để đến mốc đầu tiên.

| Mã | Vật phẩm | Ô | Giá bán | Soi |
|---|---|---|---:|---:|
| LC76 | La bàn thời gian | 2 × 2 | 104.960 xu | 4,6 giây |
| LC77 | Trụ nhật hoa | 1 × 3 | 87.040 xu | 4,6 giây |
| LC78 | Lò phản ứng sao | 3 × 3 | 194.560 xu | 4,6 giây |
| LC79 | Lõi Xích Nhật | 3 × 2 | 325.000 xu | 6,5 giây |

Mốc ngắm và cầm là 50.000 xu cho đồ vàng hoặc đỏ, chỉnh tại `cfg.showcaseMin` trong `src/shared/Gear.luau`. Khi Roblox không cho phép EditableImage hoặc EditableMesh, game dùng biểu tượng pixel và mô hình ghép từ Part. Để dùng ảnh và mô hình chi tiết khi phát hành, xem **Experience Settings → Security → Allow Mesh / Image APIs** trong Studio và [điều kiện của Roblox](https://create.roblox.com/docs/reference/engine/classes/EditableMesh).

## Phát triển

Chỉnh Luau trong `src/` rồi chạy từ thư mục gốc. Giữ một bản riêng nếu chỉnh bản đồ bằng Studio vì công cụ đồng bộ dùng cấu trúc XML của tệp kèm theo.

```sh
python3 scripts/build.py
python3 scripts/build.py --check
lune run tests/lastcore.luau
lune run tests/drag.luau
```

- `scripts/build.py` đồng bộ mã vào tệp LastCore hiện có, giữ nguyên phần bản đồ và ánh sáng. Các bài kiểm tra dùng Lune 0.11.2 để đọc tệp, chạy logic máy chủ và mô phỏng sự kiện của giao diện.
- Khi đổi dữ liệu vật phẩm, chạy `python3 scripts/assets.py` trước lệnh build. Cần ImageMagick 7. Bộ đóng gói dùng ảnh PNG nền trong và cấu trúc GLB một mesh với bảng màu của bộ LC76–79. Nó tạo lại `Collection.luau` và các bộ đệm trong `ReplicatedStorage/ItemArt`.
- Bản mẫu Đảo Mây trước đây nằm ở `examples/race/`, tách khỏi LastCore.
