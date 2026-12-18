# LastCore • Tiến độ giao diện Space Adventure

**Tiến độ 11/12 (92%) · P0 6/6 · P1 3/3 · P2 2/3**

Mỗi dòng được tính một lần. Dấu tích có nghĩa là mã đã có trên `main` và qua kiểm tra tự động. Thử trong Studio, trên điện thoại thật và quan sát người chơi là các bước riêng ở cuối trang.

## P0 • Người chơi mới biết đi đâu và làm gì

- [x] **UI-01 · Phong cách chung.** Đồng bộ màu, chữ, bo góc và biểu tượng trên màn hình chơi, giữ dấu hiệu bằng chữ cho từng trạng thái.
- [x] **UI-02 · Màn hình chính.** Tách số xu, sức chứa ba lô, Index và nhiệm vụ. Chỉ rõ căn cứ, rủi ro mất đồ và lúc vào PvP.
- [x] **UI-03 · Điện thoại.** Đặt nút chính trong vùng sử dụng được, tránh các nút điều khiển di chuyển và nhảy. Ẩn gợi ý phím khi dùng cảm ứng.
- [x] **UI-04 · Rương đầu tiên.** Chỉ đường tới rương ngoài gần người chơi, cập nhật khoảng cách, hướng dẫn mở rương và lấy món đầu tiên.
- [x] **UI-05 · Tiến độ.** Phản ánh 0/2, 1/2, đủ pin, mang pin về nhà. Tránh chỉ lại rương vừa cấp pin và ưu tiên vật phẩm đã ghim.
- [x] **UI-06 · Kiểm tra.** Đóng gói vào LastCore.rbxlx, kiểm tra các kích thước màn hình, luồng chỉ dẫn và hồi quy thao tác ba lô.

## P1 • Nhặt đồ và sưu tập

- [x] **UI-07 · Ba lô và rương.** Hiển thị tổng giá trước, cho phép xem giá mỗi ô. Tăng độ rõ của trạng thái khóa và độ hiếm.
- [x] **UI-08 · Album Index.** Thẻ vật phẩm, bóng hình chưa khám phá, nhãn mới và tiến độ từng khu. Giữ tính năng ghim.
- [x] **UI-09 · Phản hồi nhặt đồ.** Phân biệt hiệu ứng theo độ hiếm, giảm chuyển động, tắt âm và giữ ngắm 3D cho đồ vàng hoặc đỏ đủ điều kiện.

## P2 • Cá nhân hóa

- [x] **UI-10 · Lumi.** Robot đồng hành tùy chọn, có thể tắt lời nhắc.
- [x] **UI-11 · Gian hàng 3D.** Tách quầy bán và quầy nâng cấp tại căn cứ A–L, hiển thị số dư sau giao dịch và yêu cầu xác nhận trước khi trừ xu hoặc bán món.
- [ ] **UI-12 · Thành tích.** Danh hiệu và đồ trang trí căn cứ, phối hợp với nhóm gameplay về quyền sở hữu.

## Giao diện chính và chỉ dẫn từ bản 0.11

- **UI-01–03** · [Máy tính](docs/UI-Desktop.png) · [Điện thoại ngang](docs/UI-Landscape.png). Ảnh minh họa ghép giao diện từ bài kiểm tra với cảnh dựng căn cứ A, chưa có nút hệ thống Roblox.
- **UI-04–05** · `tests/ui.luau` mô phỏng hai rương ngoài, xoay camera, mở rương, chuyển mục tiêu sau khi nhận pin, thay đổi vùng, ghim, bỏ ghim và đưa pin về căn cứ. Mũi tên chỉ hướng thẳng đến mục tiêu, người chơi vẫn cần tìm cửa vào.
- **UI-06** · `scripts/check.sh` kiểm tra gói Studio và chạy 12 nhóm kiểm tra. Phần giao diện thử 14 cấu hình màn hình, gồm iPhone 874 × 402, Galaxy 800 × 360 và hai phía tai thỏ ở 844 × 390, và 4 cấp ba lô.

## Điện thoại trong bản 0.12.1

Đã đặt `StarterGui.ScreenOrientation` thành `LandscapeSensor` trong tệp game. Bài thử xoay máy qua lại khi đang kéo xác nhận rương nằm bên trái ba lô, bố cục đổi theo tai thỏ và không gửi lệnh di chuyển vật phẩm khi người chơi thả tay sau khi xoay. Cửa sổ hẹp vẫn có bố cục dự phòng.

## Ba lô và sưu tập trong bản 0.12

Ảnh dưới đây mô phỏng giao diện từ các đối tượng mà Luau tạo trong bài kiểm tra. Font chữ, khoảng cách và hiệu ứng trên thiết bị thật có thể khác.

- **UI-07** · [Túi an toàn](docs/UI-Pack.png) · [Rương và ba lô](docs/UI-Loot.png) · [Ba lô trên điện thoại ngang](docs/UI-Bag.png). Bài kiểm tra xác nhận giá La bàn thời gian đổi từ 104.960 xu sang 26.240 xu/ô, khóa món và chặn thao tác bán nhầm.
- **UI-08** · [Album](docs/UI-Album.png) · [Album ngang](docs/UI-Album-Phone.png). Có 32 thẻ trong 6 nhóm. Nhãn Mới xuất hiện khi máy chủ ghi nhận khám phá trong phiên và mất sau khi rời trang đã xem. Thử cả ghim, đổi mục tiêu và bỏ ghim.
- **UI-09** · [Tùy chọn](docs/UI-Options.png). Kiểm tra 6 giai điệu, 6 thời gian soi và thông báo nhặt đồ theo kết quả máy chủ. Giảm chuyển động giữ thanh tiến độ, dừng kính lúp, tắt lóe sáng và dừng tự xoay khi ngắm 3D. Người chơi vẫn có thể xoay bằng tay. Điều kiện ngắm vẫn giới hạn ở đồ vàng và đỏ đủ điều kiện.
- **UI-10** · Lumi xuất hiện cạnh nhiệm vụ khi có mẹo và nhường chỗ cho thông báo sự kiện. Đã thử công tắc lời nhắc. Lựa chọn này và giảm chuyển động chỉ áp dụng trong phiên.
- **UI-11** · [Gian hàng 3D](docs/Trade-Pavilion.png) · [Bán đồ](docs/UI-Sell.png) · [Nâng cấp](docs/UI-Shop.png) · [Vũ khí](docs/UI-Weapons.png). Nâng ba lô từ 30 lên 36 ô với 374.020 xu sẽ còn 372.020 xu. Nếu có 100 xu thì báo thiếu 1.900 xu. Chọn giá khác hủy lựa chọn cũ. Chỉ gửi yêu cầu mua khi xác nhận đủ tiền.

## UI-12 • Trưng bày thành tích tại căn cứ

**Đã làm và kiểm tra cục bộ** trên nhánh `ui/collection-gallery-f8921f2` từ [main f8921f2](https://github.com/minhphat67546-bit/Game-Roblox/commit/f8921f2b609aa22e4b3b6b65d951b30c39ef1796). Áp dụng quy ước trưng bày trong [PR #12 của gameplay](https://github.com/minhphat67546-bit/Game-Roblox/pull/12). Không ghép hệ robot, dữ liệu thử hay giao diện khác của P3.

- Hồ sơ cá nhân vẫn giữ `discovered`. Máy chủ chỉ đếm mã hợp lệ LC48–79 có giá trị `true`. Các mốc 1, 8, 16, 32 mở danh hiệu và 1–4 pha lê. Bán đồ không giảm mốc.
- Máy chủ gửi bậc 0–4 qua thuộc tính `Gallery_A` đến `Gallery_H` của `Workspace.LastCore`. Bản [quần đảo 12 người](docs/Archipelago-QA.md) mở rộng đến `Gallery_L`. Chủ và khách thấy cùng một biển. Không gửi kho, mã đã khám phá hoặc xu cho khách. Chủ rời thì xóa bậc trước khi giao căn cứ cho người khác.
- Khi tải lại khu vực, máy khách đọc bậc hiện tại. Biển và pha lê không có va chạm, không tăng chỉ số. Khi ghép P3, giữ một nơi tính bậc và một bộ dựng biển cho mỗi căn cứ.

**Bằng chứng** · `tests/inventory.luau` đối chiếu 32 mốc đếm, mã lạ và giá trị sai. `tests/journey.luau` thử hai hồ sơ, đổi chủ và giữ kín danh sách. `tests/outposts.luau` thử đồng thời hai căn cứ và đổi bậc trong lúc căn cứ vắng khỏi máy khách. Studio một người thử đặt bậc B trên máy chủ, thấy đúng 3 và 4 pha lê, xóa bậc thì còn 0 và biển trống. [Ảnh iPhone 17 Pro mô phỏng](docs/UI12-GalleryIphone.jpg).

**Chưa đánh dấu hoàn tất trên main** · Cần xác nhận phạm vi công khai với nhóm gameplay và tích hợp vào main. Kiểm tra thực tế hai máy khách là bước QA riêng.

## Kiểm tra UI cục bộ sau f8921f2

Bản dựng có 9.287 đối tượng và 24 script. Đã chạy kiểm tra bản dựng, biên dịch, phân tích ba tệp theo `scripts/check.sh`, 17 nhóm Lune và thử 128 hồ sơ với seed 8311. Bộ UI chạy 14 cấu hình, 4 cấp ba lô. Các kết quả Studio dưới đây dùng dữ liệu tạm trong Play một người, Galaxy A06 và iPhone 17 Pro đều là mô phỏng.

- **UI-05 / UI-10** · Cùng rương, cùng đợt chỉ nhận một mảnh. Sau 300 giây có thể nhận mảnh thứ hai tại rương cũ. Lời nhắc, chỉ đường và hướng dẫn trong túi đã khớp với máy chủ.
- **UI-03 / UI-08** · iPhone ngang trái và phải có 750 điểm ngang khả dụng. Galaxy có nút Đóng Index khoảng 59 × 44 điểm. Bốn lần chạm sát bốn góc đều đóng bảng và trả PlayerList về trạng thái bật. [Ảnh Index](docs/UI12-IndexPhoneFinal.jpg).
- **UI-11** · Thử khóa La bàn thời gian, lọc Dưới đỏ. Xem trước 87.040 + 194.560 = 281.600 xu. Sau khi bán còn đúng một La bàn đã khóa và 281.600 xu. [Xác nhận](docs/UI12-BulkConfirm.jpg) · [Sau giao dịch](docs/UI12-BulkResult.jpg).
- **UI-11** · Mua ba lô cấp 2 tăng 30 → 36 ô, còn 279.600 xu. Đổi dao găm sang Kiếm sao, còn 278.200 xu. Rời quầy trước khi xác nhận vẫn giữ Lõi Xích Nhật. Quay lại bán đúng một lần được 325.000 xu, số dư 603.200 xu.
- **UI-11** · Sửa lỗi cộng giá món khóa vào số dư dự kiến và thông báo rời quầy có chiều rộng âm. Lượt thử sau sửa có hai món, số dư 0 xu. Sau khi rời quầy, đồ và xu giữ nguyên, thông báo 386 × 48 hiện đủ chữ. [Món khóa](docs/UI12-LockedFinal.jpg) · [Rời quầy](docs/UI12-NoticeFinal.jpg).
- [ ] Thử lại với hai máy khách, danh sách người chơi dài, đổi chủ căn cứ và quầy của người khác. Thử trên điện thoại thật, kéo khi xoay, giao pin và đo chuyến đầu. Các lần di chuyển nhanh tới quầy trong QA chưa kiểm chứng toàn bộ đường đi từ sàn đáp.

## QA 0.12.2

Đã sửa theo báo cáo Studio ngày 18/12/2026. Bản gốc thử trên main `7b4428a` và gameplay `965da48`. Các ảnh bên dưới là mô phỏng sau sửa. Cần xác nhận lại trong Studio và trên máy thật. Bốn dòng này là kiểm tra hồi quy của các mục đã có, không cộng thêm vào điểm tiến độ.

| Mục | Đã kiểm tra bằng Lune | Cần thử lại trong Studio |
|---|---|---|
| 01 · Tai thỏ | [Rương](docs/UI-Bag.png) và [chỉ đường](docs/UI-Notch.png) ở 874 × 402 với 750 điểm ngang khả dụng, ngay cả khi `GetGuiInset()` trả 0 ở hai bên. Thử xoay trong lúc kéo, hủy lượt cũ và đặt đúng ô sau xoay. | Mở iPhone 17 Pro và chụp cả khung máy ở hai chiều. Kiểm tra nút Ba lô, cột đầu rương và cuối lời nhắc. |
| 02 · Danh sách người chơi | Tạm ẩn riêng `PlayerList` khi mở ba lô và Index. Kiểm tra trạng thái ban đầu bật/tắt, chuyển lớp, nút đóng, bị hạ và hủy HUD. | Vào Server & Clients với 2 người rồi danh sách dài. Bấm nửa trên và dưới nút ×, kiểm tra không bật thẻ người chơi và danh sách trở lại đúng trạng thái. |
| 03 · Nhắc giao pin | [Tại quầy A](docs/UI-Delivery.png), thử 2 túi cứu thương và Khóa pha đã khóa, tổng 10 ô. Khi `home` và `core` cùng đúng, hướng dẫn khớp nút Gửi + pin. Sau khi giao, hướng dẫn biến mất. | Mang pin đến quầy A, đổi sang Kho, gửi pin và đối chiếu số lần giao. |
| 04 · Kích thước nút Index | [Galaxy A06](docs/UI-Album-Phone.png) ở 800 × 360. Vùng chạm Đóng khoảng 65 × 44 điểm. Nút nằm trên hàng chọn khu vực và không che thẻ. | Chạm sát bốn góc nút, kiểm tra không chuyển khu vực. |

`bash scripts/check.sh` đã qua 12 nhóm kiểm tra trên main. Bản dựng tạm dùng mã gameplay `f5095db` và gameplay-p1 `f097dd6` đều qua `tests/ui.luau` với hai hồ sơ mô phỏng. Khi ghép P1, giữ `RouteChoice` trong danh sách nút và trong phép thử kích thước chạm, dùng giới hạn `screen.AbsoluteSize` của main cho cả hai phép thử vị trí. Ghép mã nguồn rồi dựng lại bằng `python3 scripts/build.py`. Hai nhánh gameplay giữ nguyên.

## Kiểm chứng thực tế sau khi triển khai

| Phép thử | Dấu hiệu đạt | Kết quả |
|---|---|---|
| Studio với hai người | Mỗi người nhận chỉ dẫn đúng với căn cứ và rương của mình | Chưa thử |
| Điện thoại ngang, xoay trái và phải | Nút tránh tai thỏ, xoay giữa lúc kéo không làm đồ nhảy ô, vẫn đi và nhảy bình thường | Chưa thử |
| Lần chơi đầu trên thiết bị thật | Ghi thời gian tới lúc nhặt món đầu tiên, số lần cần trợ giúp và chỗ bị lạc | Chưa đo |

Chạy `python3 scripts/build.py` và `bash scripts/check.sh` sau mỗi lần sửa. Sau khi đánh dấu và ghi bằng chứng kiểm tra, dùng `python3 scripts/ui_progress.py --write` để tính lại tiến độ. Tỉ lệ này tính theo số mục, mỗi mục có trọng số như nhau.

<a id="ui-11-013"></a>
## UI-11 · 0.13

**Đã kiểm tra tự động** bằng `bash scripts/check.sh`. Bản đồ có 8 gian hàng và 16 điểm tương tác. Mô phỏng kiểm tra quyền chủ căn cứ, khoảng cách, đúng loại quầy, bán món bị khóa, yêu cầu gửi lặp và số dư. Giao diện được thử với cả màn hình máy tính và điện thoại ngang, gồm phân trang kho, túi an toàn, thiếu xu và cấp tối đa.

**Cần thử trong Roblox Studio và trên điện thoại**

- [ ] Đi từ sàn đáp đến hai quầy, đọc biển từ hướng đi vào và kiểm tra lối ra cầu. Đổi bên cầm máy ngang rồi thử chạm giữ từng nút.
- [x] Đã thử trong Studio trên Galaxy A06 mô phỏng. Chọn một món ở quầy cam, đi ra xa trước khi xác nhận và kiểm tra món vẫn còn. Quay lại bán một lần, đối chiếu số xu và số lượng trong túi.
- [x] Nâng ba lô tại quầy xanh, kiểm tra số ô mới và đổi vũ khí trong Studio.
- [ ] Quay về quầy kho để cất đồ và giao pin.
- [ ] Chạy hai người chơi ở hai căn cứ, kiểm tra từng người chỉ dùng được quầy của mình.

**Khi hợp nhất với gameplay** giữ kiểm tra tại `src/server/LootServer.server.luau`. Sự kiện `market` mở `TradeUI`. Trường tạm `s.stall` nhận `sell` hoặc `upgrade` và trở về `nil` khi đóng. Quầy cam xử lý `sell` và `sellAll`, quầy xanh xử lý `pack`, `base` và `weapon`. Trường `s.home` vẫn chỉ vùng quầy kho. Sau khi hợp nhất mã nguồn và bản đồ, chạy `python3 scripts/build.py` để dựng lại các quầy bằng `scripts/market.py`, rồi chạy `bash scripts/check.sh`.

### UI-11 · 0.13.1 · Bán tất cả

- [x] [Lọc theo 5 ngưỡng](docs/UI-Bulk.png), mặc định dưới tím. Xem trước số lượng, tổng xu và số dư, [cảnh báo nếu có vàng](docs/UI-Bulk-Gold.png).
- [x] Kiểm tra ba ngăn, kho nhiều trang, loại đồ khóa, giữ đúng cấp ngưỡng, hủy xác nhận khi đổi lọc hoặc khi đồ thay đổi. Chặn giao dịch sai quầy, ở xa, gửi lặp hoặc sai ngưỡng.
- [x] Trong Studio, thử khóa một món vàng, chọn **Dưới đỏ** rồi so sánh những món còn lại và số dư với bảng xem trước.
- [ ] Thử lại trên điện thoại thật ở chế độ ngang.

Khi hợp nhất, giữ `Gear.salePlan` dùng chung cho giao diện và máy chủ. Lệnh `sellAll` gửi `{src, below}` kèm `seq`. Máy chủ tính lại tổng giá và cập nhật ngăn được chọn trong một lần. Các ngưỡng hợp lệ là số nguyên từ 2 đến 6.
