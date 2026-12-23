# Ảnh vật phẩm 2D · bàn giao #35 cho #34

Mốc kiểm tra là `main` tại `2065570ee773e9ee692128050eb155ad8242509e`. [Bảng 76 dòng](item-2d.csv) lấy từ danh mục đang chạy trong `LastCore.rbxlx`. Cột `gear_key` là vị trí tra cứu tại SHA này. Chỉ 32 món Index có mã LC ổn định. Không tự cấp mã LC cho các món còn lại.

| Nhóm | Số món | Ảnh trong kho mã |
|---|---:|---|
| Index | 32 | LC48–LC79 có PNG Alpha riêng, khớp `ItemArt` |
| Gear.items | 22 | PNG 01–22 |
| Gear.spec | 18 | PNG 23–40, gồm 8 món Khu phố |
| Gear.weapons | 4 | PNG 41–44 |

[44 PNG nền trong suốt](../assets/items/extra) đã có trong nhánh này. Cả 76 dòng đều có `source_png` tương đối từ gốc repo và `png_sha256`. Ba món tiêu hao đã nằm trong các nhóm trên. Bản nền trắng của LC79 không dùng.

- `MATCH` (32 dòng) là ảnh đã đối chiếu với dữ liệu trong place.
- `PNG_READY` (44 dòng) là ảnh nguồn 1024 × 1024 chờ #34 tích hợp. Cột `runtime_2d` vẫn chỉ tới biểu tượng pixel hiện hành. Các số 01–44 chỉ dùng đặt tên tệp. Không đổi mã khám phá, không tự thêm vào Index.
- Khi tích hợp, ghép bằng `group` và `name`, đối chiếu `gear_key` theo phiên bản Gear. Ví dụ Bộ lọc khí và Mô-tơ nhỏ cùng dùng icon 7 nhưng lần lượt cần `07-bo-loc-khi-Alpha.png` và `08-mo-to-nho-Alpha.png`. Giữ biểu tượng cũ làm dự phòng.

## Ghép dữ liệu cho Ba lô và Index

- Ba lô dùng `it.icon`. Index dùng `entry.row[5]` và trạng thái `discovered[entry.code]`. Ví dụ `48` trỏ tới `ItemArt.LC48`, còn khóa khám phá là chuỗi `LC48`. Giữ nguyên mã khi xoay món trong túi.
- Ảnh 2D nội bộ đi từ PNG qua `scripts/assets.py`, bộ đệm RGBA 80 × 80 trong `ReplicatedStorage.ItemArt` và `ItemModels.thumbnail`. Không tìm thấy Roblox image asset ID tương ứng nên cột này để trống. Không lấy ID mesh, texture 3D, âm thanh hay `Gear.displayId` để điền. Chưa xác minh quyền dùng lại hoặc tải lên ảnh ngoài dự án.
- Khi không tạo được EditableImage, món đã biết có thể dùng các dải màu. Với món chưa khám phá, Journal dùng bóng pixel nếu không có ImageLabel. Không để lộ ảnh màu khi tái sử dụng bộ nhớ đệm.
- Có 25 món dùng chung 8 số icon. Dùng riêng số icon làm khóa cho ảnh mới sẽ khiến nhiều món đổi ảnh cùng lúc.

| Icon | Món dùng chung |
|---:|---|
| 1 | Dây đồng, Bộ tời cáp |
| 3 | Tấm hợp kim, Bản đồ vệ tinh, Vali chống sốc |
| 5 | Mạch nguồn, Chip giải mã |
| 6 | Cảm biến, Kính quang học, Bộ điều áp |
| 7 | Bộ lọc khí, Mô-tơ nhỏ, Bộ ổn áp, Quạt tản nhiệt |
| 8 | Pin plasma, Pin phản vật chất, Ắc quy công nghiệp, Ổn định lõi |
| 9 | Máy quét, Máy bộ đàm |
| 10 | Mắt bão, Tinh thể nhật thực, Hạt sao băng, Di vật Mặt Trời, Trái tim cực quang |

## Bằng chứng

| Ca | Trạng thái | Kết quả |
|---|---|---|
| Ảnh bổ sung | PASS | 44/44 tên khớp, đủ số 01–44, nền trong suốt, không trùng hình khi thu về 80 × 80. |
| Danh mục và ảnh | PASS | 32/32 khóa, tên, ô, độ hiếm, rương và giá khớp CSV. Không thiếu ảnh, trùng bộ đệm hay sai byte RGBA. Cả 32 bản pixel 8 × 8 khớp. |
| Nhận, lưu và vào lại bằng Lune | PASS | 72/72 món qua pickup, từ chối nhặt lại cùng túi, lưu và đọc lại hồ sơ JSON giả lập. 31 món tạo theo lượt rương xác định, LC79 từ RedDrop, 40 món thường và đặc trưng từ dòng Gear. Index chỉ tăng đúng mã LC. Bốn vũ khí kiểm tra riêng số icon. |
| Tạo ảnh và che món chưa biết | PASS | Cả 32 mã khi cho phép hoặc từ chối EditableImage giả lập. Thử hai hướng xoay, hai kích thước Index, chuyển từ bóng sang màu, bộ nhớ đệm và mã ngoài phạm vi. |
| Hồi quy | PASS | 30/30 bộ Lune trong `scripts/check.sh` chạy riêng, gồm inventory, persistence, journey, field, hour, thumbnail và ui. Bộ ui dùng đối tượng giao diện giả lập. |
| `bash scripts/check.sh` | FAIL | Dừng ở `build.py --check` trên bản gốc. Sai khác đầu tiên khi dựng lại trong bộ nhớ là giá trị kích thước X từ 2.358094308300555 thành 2.3580943083005526. Không ghi lại place. |
| Studio, desktop và mobile | BLOCKED | Máy chạy Linux không có Roblox Studio. Chưa có bằng chứng hiển thị thực, quyền EditableImage của trải nghiệm hay lưu qua DataStore thử. Không dùng dữ liệu thật. |

Chạy tại thư mục gốc với Lune 0.11.2, Python 3.10+ và ImageMagick 7.1.1-43 Q16. Kiểm tra RGBA so sánh từng byte nên phiên bản công cụ đổi kích thước có thể ảnh hưởng kết quả.

```sh
python3 tests/item_art.py
lune run tests/itemCatalog
lune run tests/thumbnail
lune run tests/inventory
lune run tests/ui
```

Lệnh Python cũng chạy bộ itemCatalog. Khi danh mục thay đổi có chủ đích, chạy `python3 tests/item_art.py --write` rồi rà diff CSV. Không cần chạy trình đóng gói ghi vào map.

## Ca còn chờ trên bản sao Studio

1. Mở bản sao riêng, chạy Play và chọn Client. Chạy [script kiểm tra](../tests/studioItemArt.luau) trong Command Bar sau khi nhân vật tải xong. Ghi số ImageLabel, fallback và mã nào dùng dải màu. Script dùng Frame tách rời, không xác nhận được hình ảnh cuối trên màn hình.
2. Với hồ sơ thử, xem bóng LC48 trong Index, nhận món thật từ rương rồi đối chiếu Ba lô và thẻ LC48. Thử xoay, kéo và xem lại trên hai kích thước màn hình. Thử thêm hai món dùng chung icon 7 để rà nhầm tên.
3. Chạy solo, dùng nút **Thử LC76–79** để kiểm tra hình và tỷ lệ. Mẫu thử không mở khóa Index. Muốn kiểm tra khám phá LC79, tua sáu đợt tới phút 30 và lấy từ rương đỏ trong năm phút.
4. Career tắt ghi hồ sơ ở Studio. Chỉ kiểm tra vào lại qua môi trường thử có lưu trữ tách biệt khi sẵn có. Ghi SHA, mã, thiết bị, ảnh trước và sau, kết quả từng ca cho #35. Giữ BLOCKED nếu chưa có kho thử.
