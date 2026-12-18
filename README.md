# LastCore

[Theo dõi tiến độ giao diện Space Adventure](UI-TODO.md)

Mở [LastCore.rbxlx](LastCore.rbxlx) bằng Roblox Studio và nhấn **Play** (F5). Tệp này chứa bản đồ, mã, ảnh thu nhỏ và dữ liệu dựng vật phẩm. Không cần nhập GLB hay chạy Rojo để chơi thử.

**Bản thử riêng P3.** Nhánh này nối tiếp P2. Các thay đổi mới về vũ khí, tình trạng vật phẩm và di chuyển trên main chưa được tích hợp. Studio tắt lưu. Trên máy chủ thử, P3 dùng kho riêng `LastCore_Playtest_P3_01`. Lần đầu vào sẽ tạo hồ sơ thử mới. Không chuyển đồ từ main hoặc P2.

## P3 · Cứu Lumi khi lõi đóng

- Mở rương vòng ngoài riêng, đợi soi một món rồi chọn **Cứu Lumi**. Vào **Ba lô → An toàn → Robot** để đổi tên, chọn màu hoặc nâng cấp. Sau 5 phút có thể sửa trạm để mở thêm màu.
- Giữ Pin plasma để lắp radar. Dùng Cầu dao cấp điện rồi lắp Cảm biến cho tay gắp. Băng cuộn hồi tối đa 25 HP. Luôn xem món sắp dùng trước khi xác nhận.
- [Hướng dẫn và số liệu thử P3](docs/LastCore-P3.md) · [Tiến độ 43 mục](LastCore-Gameplay-TODO.md). Chưa phát hành lên Roblox.

## P2 · Chọn chuyến tiếp theo

- Bật đèn căn cứ rồi mở **Kho → Nhiệm vụ** ở quầy của mình. Chọn một trong 8 khu, tìm đúng món, về nộp và nhận thêm xu. Mỗi khu làm mới lúc 07:00 giờ Việt Nam.
- **Gửi + pin** mở một chuyến sơ tán chung. Bấm **Đến tàu** và lên trong 30 giây mở cửa. Tàu đưa bạn về nhà cùng đồ đang mang.
- [Xem tiến độ P0–P2, kết quả mô phỏng và các bước còn chờ người chơi thật](docs/LastCore-P2.md). Bản này chưa phát hành lên Roblox.

## Mục tiêu mua sắm trong bản thử

Ở quầy nhà mình, mở **Mua đồ** để xem số xu còn thiếu cho vũ khí chưa sở hữu và cấp ba lô tiếp theo. Chọn giá để xem số dư sau khi mua, rồi bấm **Xác nhận**. Hai mục tiêu cùng dùng số xu đang có. Gửi đồ vào kho chỉ cất đồ. Muốn nhận xu, chọn món rồi bấm **Thêm → Bán**.

| Vũ khí | Giá mua | Nâng ba lô | Phí nâng |
|---|---:|---|---:|
| Kiếm sao | 4.500 xu | 30 → 36 ô | 6.500 xu |
| Trượng băng | 18.000 xu | 36 → 42 ô | 20.000 xu |
| Cung nhật thực | 60.000 xu | 42 → 48 ô | 55.000 xu |

Vật phẩm mới có giá bán bằng một nửa mức cũ. Số dư, trang bị, cấp đã nâng và giá bán của món đã lưu được giữ nguyên. Index hiển thị giá của vật phẩm mới. Hãy xem giá bán trên từng món trong ba lô hoặc kho khi bán đồ cũ. Phí nâng căn cứ, xác suất rơi và thời gian làm mới rương giữ nguyên.

[Kết quả mô phỏng thu nhập và sức mua](docs/LastCore-P1.md#kinh-tế-và-mục-tiêu-mua-sắm)

## Bản thử P1 • Chuyến đầu tiên

[Tiến độ mục 08–18 và phiếu chơi thử](docs/LastCore-P1.md) · [Bản đo trước thay đổi](https://github.com/minhphat67546-bit/Game-Roblox/tree/53c61e81e6bc2f52b5d13b58693c9061a49e765f)

- Bấm **Bỏ qua** để tự khám phá hoặc **Chỉ đường** để bật lại. Khi đủ hai mảnh pin, mũi tên gợi ý về quầy nếu bạn chưa bật đèn. Chọn **Tìm tiếp** để đi tiếp.
- Ở quầy nhà mình, chọn **Gửi + đèn**. Chỉ cần một món gửi thành công để đèn vàng trên quầy sáng. Món đồ vẫn ở trong kho.
- Hai mảnh pin mở rương phòng máy. Qua vạch đỏ, bạn có thể mất máu. Khi ba lô thiếu chỗ hoặc đang giữ pin lõi, dùng nút **Về nhà** để xem đường đến quầy.
- Nếu một món chưa vừa, xem món ba lô viền vàng. **Cất & nhặt** cất món đó vào túi an toàn rồi lấy món đã chọn từ rương. Khi không có gợi ý, thử món nhỏ hơn hoặc chọn **Về nhà**. Nút này chỉ đường, bạn vẫn tự di chuyển.

## 0.12.2 • Sửa lỗi giao diện sau kiểm thử Studio

- Ba lô, rương và chỉ đường dùng vùng an toàn của Roblox ở cả hai chiều ngang. [Xem bố cục rương](docs/UI-Bag.png) và [lời nhắc rương tiếp theo](docs/UI-Notch.png).
- Khi ba lô hoặc Index mở, game tạm ẩn danh sách người chơi. Nếu danh sách đã tắt từ trước thì game giữ nguyên.
- Tại quầy, khi mang pin lõi, chọn **Gửi + pin** để [giao pin và cất đồ](docs/UI-Delivery.png).
- Nút [Đóng Index](docs/UI-Album-Phone.png) trên điện thoại cao tối thiểu 44 điểm trong các cấu hình đã thử.

Ảnh trên được dựng từ bài kiểm tra giao diện. [Kết quả mô phỏng và các bước cần thử lại trong Studio](UI-TODO.md#qa-0122).

## 0.12.1 • Điện thoại chơi ngang

[![Ba lô khi cầm điện thoại ngang](docs/UI-Bag.png)](docs/UI-Bag.png)

Game dùng `StarterGui.ScreenOrientation = LandscapeSensor`. Có thể cầm máy ngang về bên trái hoặc bên phải. Khi đổi bên, giao diện cập nhật vùng an toàn và hủy thao tác kéo đang dở để tránh đặt nhầm ô.

## 0.12 • Ba lô và album Index

[![Túi an toàn và ba lô](docs/UI-Pack.png)](UI-TODO.md)

[Rương](docs/UI-Loot.png) · [Ba lô ngang](docs/UI-Bag.png) · [Album](docs/UI-Album.png) · [Album ngang](docs/UI-Album-Phone.png) · [Cửa hàng](docs/UI-Shop.png) · [Tùy chọn](docs/UI-Options.png)

Ảnh minh họa được dựng từ mã giao diện trong bài kiểm tra. Để thử trong Studio, mở tệp game và nhấn **F5**.

1. Nhấn **B** để mở ba lô. Số xu cạnh đồng tiền là số dư chi tiêu. Giá trị trong túi là tổng giá các món trong ba lô. Chạm hoặc kéo món đồ vào ô trống, chọn **Thêm** để khóa món.
2. Mở **Tùy chọn** để bật giá mỗi ô, tự xếp khi nhặt nhanh, chỉnh âm thanh, ánh sáng, giảm chuyển động hoặc tắt lời nhắc của Lumi.
3. Nhấn **J** để xem Index. Chạm thẻ để ghim nơi tìm món đồ. Mỗi mốc 1, 8, 16 và 32 món khác nhau mở thêm một pha lê tại quầy kho. Hiện chỉ chủ căn cứ thấy phần trang trí.
4. Ở quầy căn cứ, chọn **Mua đồ**. Chạm giá để xem số dư dự kiến rồi **Xác nhận** nếu muốn mua.

Khi sửa biểu tượng trong `assets/ui/Pack.svg`, dùng `node scripts/pack_icons.cjs` với `@napi-rs/canvas` và Python `zstandard` để tạo lại `Pack.zst`. Sau đó chạy `python3 scripts/build.py`. Bản dựng bình thường dùng tệp nén có sẵn.

## 0.11 • Space Adventure

[![Giao diện điện thoại ngang](docs/UI-Landscape.png)](UI-TODO.md)

[Tiến độ và kiểm thử](UI-TODO.md) · [Máy tính](docs/UI-Desktop.png) · [Điện thoại ngang](docs/UI-Landscape.png) · [Rương và ba lô](docs/UI-Loot.png)

Ảnh trên minh họa bố cục từ mã giao diện và cảnh dựng căn cứ A. Mở tệp game trong Studio, nhấn **F5** để thử.

1. Theo mũi tên vàng đến rương ngoài. Đứng phía trước và giữ **E** hoặc nút **Lục tìm** trên màn hình cảm ứng.
2. Chờ kính lúp soi xong. Chạm vào một món hoặc kéo vào ba lô để nhận mảnh pin. Lấy thêm đồ từ cùng rương sẽ không cho thêm pin trong đợt đó.
3. Để đủ **2/2**, lấy đồ ở rương ngoài khác ngay hoặc quay lại rương cũ khi có đồ mới. Rương làm mới theo từng đợt 5 phút của máy chủ. Khi đã lấy được pin lõi, đi theo chỉ dẫn về quầy kho của mình và gửi pin.
4. Muốn tìm một món cụ thể, mở **Index** và ghim món đó. Bỏ ghim để tiếp tục tìm rương gần nhất. Khi mang pin lõi, giao diện ưu tiên đường về căn cứ.

**Ba lô** hiện tổng giá từng món. Bật **Tùy chọn → Giá mỗi ô** để so giá theo diện tích. Mức độ hiếm thể hiện bằng màu viền. Ổ khóa vàng báo món đã khóa bán và bỏ.

Trong lượt thử một người, bấm **Studio** phía dưới màn hình để mở nhóm nút tua thời gian và thử vật phẩm.

## 0.10 • Khoang cứu hộ và động cơ đuôi tàu

[![Căn cứ A nhìn từ cầu dẫn](docs/LastCore-Dock-A.png)](docs/LastCore-Dock-A.png)

[Xem vành Sao Thổ](docs/LastCore-Saturn.png) · [Xem một đợt nổ trên Trái Đất](docs/LastCore-Earth.mp4)

Ảnh và video là bản dựng ngoài Studio từ dữ liệu trò chơi. Ánh sáng và chất lượng hiển thị thực tế tùy thiết bị.

- **Căn cứ A–H** có hai tháp với cánh quay, biển chữ phát sáng theo màu riêng, vòng đáp, đèn dẫn đường và màn hình quỹ đạo ở quầy kho. Nhãn chỉ đường tự ẩn trong phạm vi 65 stud quanh quầy. Đồ trang trí không tham gia va chạm. Vị trí kho và điểm hồi sinh giữ nguyên.
- **Sao Thổ** nằm cùng lớp với nền sao phía đông. Nhìn từ tâm tàu về khoảng giữa căn cứ C và D, chếch lên khoảng 26°. Khi tạo ảnh, bộ dựng kiểm tra toàn bộ vành nằm gọn trong một mặt nền.
- **Trái Đất** có một đợt nổ khi máy chủ bắt đầu và mỗi 15 phút sau đó. Bốn điểm cháy bùng lên cách nhau ba giây, có sóng xung kích và tắt dần sau tổng cộng 21 giây. Người vào muộn nhìn thấy đúng giai đoạn đang diễn ra trên máy chủ. Hiệu ứng không gây sát thương và không thay đổi lịch vật phẩm.
- **Bốn động cơ** đặt ở mép sau tàu, thành hai cặp hai bên căn cứ A. Đứng sát lan can bên trái hoặc bên phải căn cứ A rồi nhìn chéo ra sau về phía Trái Đất để thấy các luồng sáng xanh tím và hạt sáng bay ra xa.

### Xem nhanh trong Studio

Nhấn **F5** để chạy cảnh. Để xem lại vụ nổ khi thử một mình, hướng camera lên trên căn cứ A rồi bấm **Thử sự kiện 1 giờ**. Nút này cũng tua đồng hồ thử nghiệm tới sự kiện tiếp tế. Để kiểm tra riêng mốc 15 phút, bắt đầu một lượt mới rồi bấm **Tua 1 đợt** ba lần. Mỗi đợt kéo dài năm phút.

Mã trang trí căn cứ nằm trong `src/client/Outposts.luau`. Hiệu ứng động cơ và các vụ nổ nằm trong `src/client/Orbit.luau`. Vị trí Sao Thổ được tính trong `scripts/orbit_art.py`. Chạy `python3 scripts/build.py` sau khi thay đổi mã hoặc tài nguyên, sau đó chạy `bash scripts/check.sh`.

## 0.9 • Rời quỹ đạo Trái Đất

Nhấn **Play** trong Studio để khởi động nền không gian. Bầu trời và thân tàu được dựng trên từng máy người chơi. Trong chế độ chỉnh sửa, bản đồ gốc vẫn có mặt biển. Khi vào game, biển và bọt sóng được ẩn, phần đá được phủ vật liệu kim loại và vành đĩa bay sáng xanh bao quanh tám căn cứ.

[Toàn cảnh Hệ Mặt Trời](docs/LastCore-Solar.png) · [Hướng nhìn về Trái Đất](docs/LastCore-Departure.png). Hai ảnh là bản dựng minh họa nền từ dữ liệu đồ họa, chưa gồm boong tàu và giao diện Roblox.

- Cốt truyện là một đĩa bay sơ tán khỏi thảm họa hạt nhân. Các vùng cháy, vệt sáng và khói trên Trái Đất là hư cấu. Kích thước và vị trí các thiên thể được bố trí cho góc nhìn của người chơi.
- Khi mới vào game, nhìn từ tâm boong về phía căn cứ A (hướng −Z) và ngẩng lên khoảng 23 độ để thấy Trái Đất. Hành tinh nhỏ dần trong vài phút đầu rồi duy trì ở xa. Mặt Trời nằm theo hướng sáng của Roblox. Chuyển động này độc lập với đồng hồ mở lõi, hồi sinh và PvP.
- Thử trên thiết bị thật bằng cách xoay một vòng qua đường chân trời, nhìn lên đỉnh, đứng ở vành ngoài và thử cả hai sự kiện thời tiết. Trên thiết bị thiếu bộ nhớ hoặc thiếu quyền EditableImage, game dùng các hình vẽ đơn giản.
- Chỉnh `src/client/Orbit.luau` để đổi tốc độ bay, vị trí hành tinh và màu vành tàu. Các tệp RGBA nén Zstandard trong `assets/space` được nhúng tự động khi chạy `python3 scripts/build.py`. Muốn tạo lại các lớp hình, chạy `python3 scripts/orbit_art.py` trước khi build, cần NumPy, SciPy, Pillow và zstandard.
- Dữ liệu đường bờ biển [Natural Earth 1:110m Land](https://www.naturalearthdata.com/downloads/110m-physical-vectors/110m-land/) thuộc phạm vi công cộng, lấy từ [Natural Earth Vector](https://github.com/nvkelso/natural-earth-vector/blob/master/geojson/ne_110m_land.geojson).

## Ba lô và Index trong bản 0.8

Bấm **Index** màu xanh bên trái màn hình hoặc nhấn **J** để xem 32 món LC48–LC79 và ghim nơi tìm trên đảo. Đóng Index sẽ đưa bạn về đúng màn hình vừa mở sổ.

**B** mở ba lô. Ở rương, khi chưa chọn món, **Nhặt tất cả** xuất hiện cạnh **Xếp gọn** và **Tùy chọn** ngay khi có món đã soi. Món chưa soi hoặc chưa vừa vẫn ở rương. Chọn một món để hiện các nút phù hợp. **Thêm** chứa thao tác khóa, bán hoặc bỏ và nút **Bỏ chọn**. Khi ở quầy, bạn có thể gửi cả ba lô nếu chưa chọn món.

Trong **Tùy chọn**, bạn có thể bật hoặc tắt tự xếp, giá mỗi ô, âm thanh và ánh sáng đồ hiếm. Nút **Index** ở cuối bảng hiển thị tiến độ sưu tập. Xem thêm [ghi chú phiên bản](CAP-NHAT-0.8.md).

| Thao tác | Cách dùng |
|---|---|
| Đặt đúng ô | Kéo bằng chuột hoặc ngón tay. Góc trên bên trái của vật phẩm bám ô dưới con trỏ. Nhấn **R** để đổi chiều. |
| Nhặt nhanh | Giữ **E** rồi rê qua món đã soi, hoặc chạm một lần trên điện thoại. |
| Xếp theo kích thước | **G** xếp gọn. Bấm lại để hoàn tác khi trạng thái đồ chưa đổi. **Tự xếp khi nhặt nhanh** bật sẵn cho hồ sơ mới. Đổi trong **Tùy chọn**. Kéo tay vẫn đặt đúng ô. |
| Bảo vệ món | **L** khóa bán và bỏ. **Q** chuyển giữa ba lô và túi an toàn 2 × 2. Khóa không ngăn rơi đồ trong PvP. |
| Tìm chỗ | Nếu hiện **Cất & nhặt**, kiểm tra tên hai món rồi bấm nút hoặc **Q**. Máy chủ chỉ chuyển đồ khi cả hai món đều vừa. Khóa bán và bỏ được giữ nguyên. |
| So giá | Bật **Giá mỗi ô** để đổi từ tổng giá sang xu/ô. Chọn món để xem cả giá bán và giá mỗi ô. |
| Ngắm đồ quý | Đồ vàng và đỏ đủ 25.000 xu có nút **Ngắm 3D** trong ba lô và túi an toàn. Xoay bằng cách kéo, thu phóng bằng con lăn, hai ngón hoặc nút **− / +**. |

## Tranh tài nguyên và PvP

Quay nhân vật về phía người chơi gần nhất rồi nhấn **F**, **R2** trên tay cầm hoặc nút hành động bên phải màn hình. Máy chủ kiểm tra khoảng cách, hướng nhìn, vật cản và vị trí của cả hai người. Đóng ba lô trước khi hành động.

**Căn cứ.** Vạch xanh bao quanh điểm hồi sinh và quầy. Khi một trong hai người ở trong hoặc trên vạch, va chạm bị chặn. Chỉ chủ căn cứ dùng được quầy.

**Vòng ngoài.** Va chạm trong 7 stud làm rơi một món từ ba lô đối thủ mà không trừ máu. Game chọn giá gần trung bình cộng nhất. Nếu hai mức giá cách đều, món rẻ hơn sẽ rơi. Vị trí các món khác, túi an toàn, kho và pin lõi giữ nguyên. Người ra đòn cần đợi 3 giây. Người bị rơi đồ được bảo vệ trong 10 giây trước mọi va chạm ngoài vòng. Ai cũng có thể nhặt món đó trong 120 giây nếu còn chỗ.

**Vùng lõi.** Vạch đỏ ở tám cổng và chữ **LÕI • PVP** báo vùng giao tranh trong bán kính 120 stud. Khi đánh trúng, nhân vật cất món đang khoe và hiện vũ khí trang bị. Lúc bị hạ trong lõi, người chơi rơi pin lõi và những món có đánh dấu rủi ro trong ba lô. Vũ khí giữ lại một số món rủi ro đắt nhất.

| Đòn đánh | Tầm (stud) | Sát thương | Hồi đòn | Món giữ lại |
|---|---:|---:|---:|---:|
| Đấm | 6 | 12 HP | 0,85 giây | 0 |
| Kiếm sao | 10 | 24 HP | 0,85 giây | 1 |
| Trượng băng | 22 | 27 HP | 1,1 giây | 2 |
| Cung nhật thực | 40 | 32 HP | 1,45 giây | 3 |

**Sự kiện theo giờ.** Cứ mỗi giờ kể từ khi máy chủ khởi động sẽ có **Mưa thiên thạch** hoặc **Bão điện từ** trong 5 phút. Ba khu vòng ngoài khác nhau có cột sáng tiếp tế. Mỗi kiện có một món đặc trưng của khu vực và một món ngẫu nhiên từ lam đến vàng. Món nào chưa vừa ba lô sẽ ở lại kiện đến hết đợt. Hai hiệu ứng thời tiết không gây sát thương. Sự kiện diễn ra cùng đợt rương đỏ và mở lõi.

## Thử trong Studio

- Để thử giao tranh, chọn **Server & Clients** với hai người chơi. Cho một người lấy đồ từ rương, cất một món vào túi an toàn rồi đóng ba lô. Đứng đối mặt ở vòng ngoài và thử **F**. Đưa hai nhân vật qua vạch đỏ để thử sát thương. Có thể mua vũ khí tại quầy căn cứ.
- Để thử sự kiện một mình, chọn **Thử sự kiện 1 giờ** rồi tìm cột sáng. Bấm **Tua 1 đợt** để kiểm tra việc thu hồi kiện khi sự kiện kết thúc.

### Kiểm tra vật phẩm

1. Chạy một người. Bấm **Thử LC76–79** để nhận lần lượt La bàn thời gian, Trụ nhật hoa, Lò phản ứng sao và Lõi Xích Nhật. Mỗi lần bấm thêm một món vào ba lô nếu còn chỗ. Nút chỉ hoạt động khi thử một mình trong Studio và không lưu đồ thử vào hồ sơ thật.
2. Kéo trong khung **Ngắm 3D** để xoay. Bấm **Cầm trên tay** rồi mở **B** và chọn lại món để cất. Đồ vẫn chiếm ô trong túi. Khi bán, bỏ, cất vào kho hoặc chết, mô hình trên tay biến mất.
3. Đến bệnh viện và giữ **E** để mở tủ. Sau khi soi xong, kéo món từ bất kỳ ô nào của nó. Góc trên trái sẽ vào ô dưới con trỏ. Kiểm tra bằng món cao hai ô, đặc biệt khi cầm nửa dưới. Khung xanh cho biết vị trí sẽ nhận đồ, khung đỏ báo không vừa.
4. Bấm **R** khi chọn để xoay. Nếu chỉ chiều kia vừa, game tự xoay. Giữ **E** và rê qua các món đã hiện để lấy nhanh, hoặc chạm để lấy trên điện thoại. Chuột phải hủy chọn. Theo mặc định, nhặt nhanh giữ nguyên vị trí đồ cũ. Khi bật **Tự xếp khi nhặt nhanh**, game có thể xoay và xếp lại các món trong ba lô. Nếu không vừa, đồ vẫn ở rương.
5. Mở **B**, chuyển qua **An toàn** và kéo món từ ba lô vào túi 2 × 2. Món quá lớn vẫn ở ba lô. Kiểm tra chuyển đồ qua các trang kho tại quầy căn cứ.

## Vật phẩm

[Bảng vật phẩm](assets/items.csv) liệt kê mã, kích thước, giá, màu và thời gian soi. Nhóm LC48–LC78 sử dụng mô hình và ảnh nền trong của dự án. Mỗi lượt tạo rương tại bệnh viện, nhà máy điện, trạm xăng, trạm sóng và lõi có 75% cơ hội thêm một món của nhóm tương ứng. Món đặc trưng cũ vẫn có mặt. Trước khi soi xong chỉ hiện bóng của món đồ.

LC79 là vật phẩm đỏ mới. Sau mỗi 30 phút tính từ lúc máy chủ bắt đầu, một trong 16 rương ngoài được chọn ngẫu nhiên để chứa riêng một Lõi Xích Nhật trong 5 phút. Mọi người tranh cùng một món. Sau đợt, rương trở về chế độ cá nhân. Bấm **Studio / Tua 1 đợt** sáu lần từ lúc bắt đầu để đến mốc đầu tiên.

| Mã | Vật phẩm | Ô | Giá bán | Soi |
|---|---|---|---:|---:|
| LC76 | La bàn thời gian | 2 × 2 | 52.480 xu | 4,6 giây |
| LC77 | Trụ nhật hoa | 1 × 3 | 43.520 xu | 4,6 giây |
| LC78 | Lò phản ứng sao | 3 × 3 | 97.280 xu | 4,6 giây |
| LC79 | Lõi Xích Nhật | 3 × 2 | 162.500 xu | 6,5 giây |

Mốc ngắm và cầm là 25.000 xu cho đồ vàng hoặc đỏ, chỉnh tại `cfg.showcaseMin` trong `src/shared/Gear.luau`. Khi Roblox không cho phép EditableImage hoặc EditableMesh, game dùng biểu tượng pixel và mô hình ghép từ Part. Để dùng ảnh và mô hình chi tiết khi phát hành, xem **Experience Settings → Security → Allow Mesh / Image APIs** trong Studio và [điều kiện của Roblox](https://create.roblox.com/docs/reference/engine/classes/EditableMesh).

## Phát triển

Chỉnh Luau trong `src/` rồi chạy từ thư mục gốc. Giữ một bản riêng nếu chỉnh bản đồ bằng Studio vì công cụ đồng bộ dùng cấu trúc XML của tệp kèm theo.

```sh
python3 scripts/build.py
bash scripts/check.sh
```

- `scripts/build.py` đồng bộ mã vào tệp LastCore hiện có, giữ nguyên phần bản đồ và ánh sáng. Các bài kiểm tra dùng Lune 0.11.2 để đọc tệp, chạy logic máy chủ và mô phỏng sự kiện của giao diện.
- Đặt `lune`, `luau-compile` và `luau-analyze` trong `PATH` trước khi chạy kiểm tra. Chạy `lune run tests/timeline.luau --realtime` để theo dõi tám hồ sơ mô phỏng theo đồng hồ thực trong 37 phút 50 giây.
- Khi đổi dữ liệu vật phẩm, chạy `python3 scripts/assets.py` trước lệnh build. Cần ImageMagick 7. Bộ đóng gói dùng ảnh PNG nền trong và cấu trúc GLB một mesh với bảng màu của bộ LC76–79. Nó tạo lại `Collection.luau` và các bộ đệm trong `ReplicatedStorage/ItemArt`.
- Bản mẫu Đảo Mây trước đây nằm ở `examples/race/`, tách khỏi LastCore.
