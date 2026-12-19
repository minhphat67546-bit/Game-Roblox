# LastCore

**[Bản P1–P4 và đường đi đến Vệ binh Mặt Trăng](docs/LastCore-P1-P4.md)** · Gửi đồ lần đầu để đánh thức Lumi. Chọn việc tại kho hoặc đi tàu sơ tán để mở cổng. Sao Hỏa và Europa chỉ mở trong Studio.

[Đánh giá ngày 19/12, tiến độ 43 mục và kế hoạch chơi thử](docs/LastCore-Review-2026-12-19.md)

[Tiến độ thiết kế kiếm và môi trường](ROADMAP.md) · [Xem sáu mẫu kiếm](docs/Swords.png)

[Theo dõi tiến độ giao diện Space Adventure](UI-TODO.md)

Mở [LastCore.rbxlx](LastCore.rbxlx) bằng Roblox Studio và nhấn **Play** (F5). Tệp này chứa bản đồ, mã, ảnh thu nhỏ và dữ liệu dựng vật phẩm. Không cần nhập GLB hay chạy Rojo để chơi thử.

## Chuyến đầu và nhiệm vụ sửa nguồn

- Nhặt đồ ở **hai khu khác nhau** để mở phòng máy. Hai rương cùng một tòa nhà chỉ cho một mảnh, kể cả sau khi làm mới. Mỗi trạm ngoài khơi là một khu. Mảnh pin đặt lại khi vào phiên mới.
- Hồ sơ mới bật tự xếp. **Nhặt tất cả** chỉ lấy món đã soi và còn chỗ. Món không vừa ở lại rương. Người chơi vẫn có thể kéo thả để chọn ô hoặc cất món vào túi an toàn.
- Đủ hai mảnh hoặc kẹt ba lô thì đi theo chỉ dẫn về kho. Lần gửi đồ đầu tiên bật đèn vàng phía trên kho riêng. Lấy đồ trong kho ra bán ở quầy nếu cần xu. Sân đáp và quầy ở tám căn cứ được bảo vệ khỏi va chạm cả hai chiều.
- Khi nhiệm vụ sửa nguồn sẵn sàng, lần quét đầu lấy cầu chì, lần hai ở trạm khác tự lắp nếu trạm trống. Dùng lại bảng đó trong 60 giây để **Bật nguồn**, hoặc để một người chưa bắt đầu chuyến trạm hỗ trợ. Mỗi người tham gia nhận một lần sửa và tối đa 10 XP, không thêm xu. Hồi 5 phút mỗi người. Có thể bỏ qua, hết hạn vẫn được giao tín hiệu. Rời máy chủ, chết hoặc giao trước khi bật nguồn sẽ hủy cầu chì.
- Trong Studio, lọc Output theo `[LC18]` để xem các mốc chuyến đầu. Lượt dùng nút thử được đánh dấu riêng. Hồ sơ đã lưu giữ lựa chọn tự xếp. Các trường mới trong LastCore_Player_04 gồm baseLit (đã bật đèn), fitness (XP), stamps (mặt nạ 8 dấu), repairs (số lần sửa), relayReady và repairReady (giây theo đồng hồ máy chủ). Giá trị mặc định là false hoặc 0. Dùng trải nghiệm thử riêng khi kiểm tra lưu.

## Đường vòng ngoài khơi và máy chạy bộ

**Đi xa hơn sau rương đầu tiên.** Mũi tên ưu tiên rương ở một khu khác khi bạn đã có một mảnh pin. Bạn vẫn có thể mở cả hai rương trong cùng một nhà. Chọn **Trạm ›** trên bảng mục tiêu để chuyển sang đi quét tín hiệu, **Tập ›** để tìm máy chạy, **Nhà ›** để về nhà hoặc **Pin ›** để quay lại tuyến rương. Giao pin lõi và vật phẩm bạn ghim trong sổ được ưu tiên chỉ đường.

### Một chuyến ngoài khơi

1. Từ bến nhà, đi về phía đảo rồi theo vạch sáng đến cổng **RA TRẠM**. Tám cầu dẫn đến tám sân trạm cách tâm đảo 510 stud. Các trạm nối thành một vòng khép kín.
2. Giữ **E** hoặc chạm giữ **Quét tín hiệu** trên bảng điều khiển. Mỗi trạm còn có một hòm riêng theo chu kỳ rương 5 phút. Giá gốc của cùng một món ở hòm trạm cao hơn ở rương gần nhà.
3. Qua cầu ngang để quét một trạm khác. Không cần chỗ trống trong ba lô. Mở **kho của mình** để nhận 360 xu và 30 XP thể lực. Mỗi trạm chưa từng giao cho thêm 15 XP, tối đa 8 dấu. XP dừng ở cấp 10. Phải chờ 5 phút sau khi nhận thưởng để bắt đầu chuyến mới.
4. Chết hoặc rời máy chủ sẽ mất tín hiệu chưa giao. Dấu trạm đã giao, thời điểm được đi tiếp và XP được lưu cùng hồ sơ khi chơi trên máy chủ có lưu dữ liệu.

### Tập tại căn cứ

Tìm máy chạy cạnh sân đáp, phía đối diện quầy giao dịch. Giữ **E** hoặc chạm giữ **Bắt đầu tập**. Mỗi giây trọn vẹn được 1 XP, tối đa 30 giây mỗi lượt. Dùng máy lần nữa để dừng sớm. Máy chỉ hoạt động cho chủ căn cứ.

| Cấp | XP tích lũy | Tốc độ chạy (stud/giây) | Thể lực |
| --- | --- | --- | --- |
| 0 | 0 | 25 | 100 |
| 1 | 15 | 26,5 | 110 |
| 2 | 45 | 28 | 120 |
| 3 | 90 | 29,5 | 130 |
| 4 | 150 | 31 | 140 |
| 5 | 225 | 32,5 | 150 |
| 6 | 315 | 34 | 160 |
| 7 | 420 | 35,5 | 170 |
| 8 | 540 | 37 | 180 |
| 9 | 675 | 38,5 | 190 |
| 10 | 825 | 40 | 200 |

Đi bộ giữ ở 16 stud/giây. Chạy nhanh tối đa 2,5 lần tốc độ đi bộ. Lướt và trượt giữ thông số riêng. Thể lực tiêu hao 20 điểm/giây khi chạy nhanh.

### Giá và kiểm thử

- Rương ngoài trên đảo áp dụng 27% giá danh mục, hòm trạm áp dụng 55%, sau đó tính tình trạng. Rương đỏ, phòng máy, lõi và đồ đã lưu giữ cách định giá cũ.
- Kiếm sao, Trượng băng và Cung nhật thực lần lượt tốn 4.500, 18.000 và 60.000 xu. Ba lần nâng ba lô tốn 6.500, 20.000 và 55.000 xu.
- Chạy `lune run tests/economy.luau 8311 250` để mô phỏng nhóm 2, 4 và 8 người bật tự xếp. Với nhóm 8 người mới, mỗi người đi tối đa 4 rương gần nhà. Thu nhập ròng trung bình của 2.000 chuyến giảm từ 9.342 xu trên bản `f8921f2` bật tự xếp xuống 2.524 xu. Tỷ lệ đủ tiền mua cả Kiếm sao và nâng ba lô lần đầu giảm từ 100% xuống 0% trong mẫu. Phép đo dùng quãng đường thẳng, chưa tính chuyến trạm, luyện tập hoặc hành vi người chơi thật.
- Chạy `lune run tests/circuit.luau` để kiểm tra cầu, hòm, máy, mốc XP, phần thưởng và mô phỏng lưu hồ sơ. Trong Studio, dùng hai người chơi thử để đổi vai chủ và khách, chạy thử ở cả hai hướng quanh vòng, kiểm tra thao tác dừng trên màn hình cảm ứng. Studio giữ hồ sơ thử riêng trong phiên chơi.

## Di chuyển và tình trạng vật phẩm

- Giữ **Shift** khi di chuyển để chạy nhanh. Nhấn **C** để lướt, hoặc nhấn **C** trong khi chạy nhanh để trượt. Trên màn hình cảm ứng, chạm **Chạy** để bật hoặc tắt chạy nhanh, rồi dùng **Lướt** hoặc **Trượt**. Thể lực tự hồi sau khi nghỉ.
- Bật hoặc tắt **Bodycam** bằng **V** hoặc từ **Ba lô → Tùy chọn**. Khi bật, lăn chuột để zoom, nhấn con lăn để đặt lại, hoặc chạm **Zoom** trên điện thoại. Dấu nhận diện chỉ xuất hiện khi mục tiêu nằm trong tầm nhìn và không bị che khuất.
- Đồ mới tìm được có tình trạng từ 50% đến 100%. Giá bán tính theo tình trạng. Ví dụ, túi cứu thương ở rương ngoài trên đảo có giá gốc 443 xu và bán được 222 xu ở mức 50%. Quyền ngắm vật phẩm 3D vẫn tính theo giá gốc.

## 0.13.1 • Bán tất cả theo độ hiếm

Tại [quầy Bán đồ](docs/UI-Sell.png), chọn **Ba lô**, **Kho** hoặc **An toàn** rồi nhấn **Bán tất cả**. Lưới chỉ hiện các món sẽ bán. Bộ lọc áp dụng cho mọi trang của ngăn đang chọn và luôn giữ đồ khóa.

[![Xem trước các món dưới tím](docs/UI-Bulk.png)](docs/UI-Bulk.png)

| Bộ lọc | Các màu có thể bán |
|---|---|
| Dưới xanh lá | Trắng |
| Dưới xanh dương | Trắng, xanh lá |
| Dưới tím (mặc định) | Trắng, xanh lá, xanh dương |
| Dưới vàng | Trắng, xanh lá, xanh dương, tím |
| Dưới đỏ | Trắng, xanh lá, xanh dương, tím, vàng |

Kiểm tra số món, số xu nhận được và số dư mới. Nếu có đồ vàng, [bảng xác nhận](docs/UI-Bulk-Gold.png) sẽ ghi rõ số món vàng. Nhấn **Bán … món** rồi **Xác nhận bán**. Đổi ngăn sẽ đưa bộ lọc về **Dưới tím**. Nhấn **Bán từng món** để thoát bộ lọc.

## 0.13 • Gian hàng 3D tại tám căn cứ

[![Hai quầy giao dịch trên sàn đáp](docs/Trade-Pavilion.png)](docs/Trade-Pavilion.png)

Từ sàn đáp, nhìn về kho rồi đi sang phải. Đến gần quầy trong căn cứ của mình, giữ **E** hoặc chạm giữ nút tương tác.

- **[Bán đồ · bên trái](docs/UI-Sell.png)** có biển cam và biểu tượng đồng xu. Chọn món trong ba lô, kho hoặc túi an toàn, xem số xu nhận được và số dư mới rồi xác nhận. Muốn bán món đã khóa, hãy mở khóa trong ba lô trước.
- **[Nâng cấp · bên phải](docs/UI-Shop.png)** có biển xanh ngọc và hai mũi tên. So sánh số ô hiện tại và cấp tiếp theo của ba lô hoặc kho. Mục [Vũ khí](docs/UI-Weapons.png) cho mua và trang bị vũ khí.
- **Quầy kho ở giữa** vẫn dùng để cất, rút đồ và giao pin. Rời quầy giao dịch sẽ đóng bảng đang mở.

Ảnh gian hàng được dựng từ mô hình trong bản đồ. Các ảnh giao diện được dựng từ bài kiểm tra Luau. [Cách kiểm tra trong Studio và lưu ý khi hợp nhất mã](UI-TODO.md#ui-11-013).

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

[Rương](docs/UI-Loot.png) · [Ba lô ngang](docs/UI-Bag.png) · [Album](docs/UI-Album.png) · [Album ngang](docs/UI-Album-Phone.png) · [Bán đồ](docs/UI-Sell.png) · [Nâng cấp](docs/UI-Shop.png) · [Tùy chọn](docs/UI-Options.png)

Ảnh minh họa được dựng từ mã giao diện trong bài kiểm tra. Để thử trong Studio, mở tệp game và nhấn **F5**.

1. Nhấn **B** để mở ba lô. Số xu cạnh đồng tiền là số dư chi tiêu. Giá trị trong túi là tổng giá các món trong ba lô. Chạm hoặc kéo món đồ vào ô trống, chọn **Thêm** để khóa món.
2. Mở **Tùy chọn** để bật giá mỗi ô, tự xếp khi nhặt nhanh, chỉnh âm thanh, ánh sáng, giảm chuyển động hoặc tắt lời nhắc của Lumi.
3. Nhấn **J** để xem Index. Chạm thẻ để ghim nơi tìm món đồ. Mỗi mốc 1, 8, 16 và 32 món khác nhau mở thêm một pha lê tại quầy kho. Hiện chỉ chủ căn cứ thấy phần trang trí.
4. Đến quầy **Nâng cấp** ở gian hàng bên phải sàn đáp. Chọn nâng ba lô hoặc kho để xem chi phí và số dư dự kiến trước khi xác nhận.

Khi sửa biểu tượng trong `assets/ui/Pack.svg`, dùng `node scripts/pack_icons.cjs` với `@napi-rs/canvas` và Python `zstandard` để tạo lại `Pack.zst`. Sau đó chạy `python3 scripts/build.py`. Bản dựng bình thường dùng tệp nén có sẵn.

## 0.11 • Space Adventure

[![Giao diện điện thoại ngang](docs/UI-Landscape.png)](UI-TODO.md)

[Tiến độ và kiểm thử](UI-TODO.md) · [Máy tính](docs/UI-Desktop.png) · [Điện thoại ngang](docs/UI-Landscape.png) · [Rương và ba lô](docs/UI-Loot.png)

Ảnh trên minh họa bố cục từ mã giao diện và cảnh dựng căn cứ A. Mở tệp game trong Studio, nhấn **F5** để thử.

1. Theo mũi tên vàng đến rương ngoài. Đứng phía trước và giữ **E** hoặc nút **Lục tìm** trên màn hình cảm ứng.
2. Chờ kính lúp soi xong. Chạm vào một món hoặc kéo vào ba lô để nhận mảnh pin. Các rương cùng khu không cho thêm mảnh.
3. Lấy đồ ở một khu khác để đủ **2/2**. Khi đã lấy được pin lõi, đi theo chỉ dẫn về quầy kho của mình và gửi pin.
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

**B** mở ba lô. Khi chưa chọn đồ và đang ở ngoài căn cứ, thanh dưới có **Xếp gọn** và **Tùy chọn**. Khi rương có món đã soi, **Nhặt tất cả** thay nút xếp gọn, trừ lúc có thể hoàn tác. Chọn một món để hiện các nút phù hợp. **Thêm** chứa thao tác khóa hoặc bỏ và nút **Bỏ chọn**. Khi ở quầy, bạn có thể gửi cả ba lô nếu chưa chọn món.

Trong **Tùy chọn**, bạn có thể bật hoặc tắt tự xếp, giá mỗi ô, âm thanh và ánh sáng đồ hiếm. Nút **Index** ở cuối bảng hiển thị tiến độ sưu tập. Xem thêm [ghi chú phiên bản](CAP-NHAT-0.8.md).

| Thao tác | Cách dùng |
|---|---|
| Đặt đúng ô | Kéo bằng chuột hoặc ngón tay. Góc trên bên trái của vật phẩm bám ô dưới con trỏ. Nhấn **R** để đổi chiều. |
| Nhặt nhanh | Giữ **E** rồi rê qua món đã soi, hoặc chạm một lần trên điện thoại. |
| Xếp theo kích thước | **G** xếp gọn. Bấm lại để hoàn tác khi trạng thái đồ chưa đổi. Bật **Tự xếp khi nhặt nhanh** nếu muốn xếp lại mỗi lần nhặt nhanh. |
| Bảo vệ món | **L** khóa bán và bỏ. **Q** chuyển giữa ba lô và túi an toàn 2 × 2. Khóa không ngăn rơi đồ trong PvP. |
| Tìm chỗ | Nếu hiện **Cất gợi ý**, xem món được viền vàng rồi bấm nút hoặc **Q** để cất. Chọn lại món trong rương để nhặt. |
| So giá | Bật **Giá mỗi ô** để đổi từ tổng giá sang xu/ô. Chọn món để xem cả giá bán và giá mỗi ô. |
| Ngắm đồ quý | Đồ vàng và đỏ đủ 50.000 xu có nút **Ngắm 3D** trong ba lô và túi an toàn. Xoay bằng cách kéo, thu phóng bằng con lăn, hai ngón hoặc nút **− / +**. |

## Tranh tài nguyên và PvP

**Điều khiển trên máy tính** · Một lần bấm chuột trái ra một đòn theo hướng nhân vật đang nhìn. Đã bỏ phím F. Không cần bấm trực tiếp vào người chơi khác. Chỉ báo vàng dưới mục tiêu cho biết đã vào tầm ngắm trong lõi. Đóng giao diện và quay về phía mục tiêu trước khi đánh.

- Nhân vật vung tay ngay khi bấm. Dấu trúng, số HP mất và thông báo hạ gục chỉ hiện theo xác nhận từ máy chủ. Bấm trong 0,16 giây cuối thời gian hồi sẽ giữ tối đa một đòn tiếp theo. Đổi vùng hoặc mở ba lô sẽ hủy đòn đang chờ.
- **Vệ binh Mặt Trăng** · Quan sát thanh máu và thời gian báo chiêu. Tránh tất cả các vòng đỏ trong 3,5 giây. Khi lõi xanh mở 8 giây, quay về phía lõi và bấm chuột trái, R2 hoặc nút đánh. Có thể giữ E trước lõi ở cự ly gần. Một người chỉ đánh được một lần mỗi đợt, trừ 1 điểm của Vệ binh và không tốn độ bền.
- Trong **Tùy chọn**, tắt âm thanh để tắt cả tiếng ra đòn. Giảm chuyển động giữ lại thông báo bằng chữ, chỉ báo tầm và đồng hồ báo chiêu.

Với tay cầm, nhấn **R2**. Trên điện thoại, dùng nút hành động bên phải màn hình. Máy chủ kiểm tra khoảng cách, hướng nhìn, vật cản và vị trí của cả hai người. Đóng ba lô trước khi hành động.

**Vòng ngoài.** Ngoài sân đáp và quầy an toàn, va chạm trong 7 stud làm rơi một món từ ba lô đối thủ mà không trừ máu. Game chọn giá gần trung bình cộng nhất. Nếu hai mức giá cách đều, món rẻ hơn sẽ rơi. Vị trí các món khác, túi an toàn, kho và pin lõi giữ nguyên. Người ra đòn cần đợi 3 giây. Người bị rơi đồ được bảo vệ trong 10 giây trước mọi va chạm ngoài vòng. Ai cũng có thể nhặt món đó trong 120 giây nếu còn chỗ.

**Vùng lõi.** Vạch đỏ ở tám cổng và chữ **LÕI • PVP** báo vùng giao tranh trong bán kính 120 stud. Khi đánh trúng, nhân vật cất món đang khoe và hiện vũ khí trang bị. Lúc bị hạ trong lõi, người chơi rơi pin lõi và những món có đánh dấu rủi ro trong ba lô. Vũ khí giữ lại một số món rủi ro đắt nhất.

| Đòn đánh | Tầm (stud) | Sát thương | Hồi đòn | Món giữ lại |
|---|---:|---:|---:|---:|
| Đấm | 6 | 12 HP | 0,85 giây | 0 |
| Kiếm sao | 10 | 24 HP | 0,85 giây | 1 |
| Trượng băng | 22 | 27 HP | 1,1 giây | 2 |
| Cung nhật thực | 40 | 32 HP | 1,45 giây | 3 |
| Dao găm | 8 | 17 HP | 0,75 giây | 1 |

### Động tác chiến đấu R15

Bản này có sẵn bốn động tác trong tệp game. Chọn vũ khí, đóng ba lô rồi bấm chuột trái trong lõi. Có thể thử động tác khi đánh hụt. Ở vòng ngoài, nhân vật vẫn dùng va chạm. R6 giữ động tác dự phòng. Tùy chọn giảm chuyển động tắt động tác đánh và hiệu ứng.

| Động tác | Thời lượng | Mốc hiệu ứng |
|---|---:|---:|
| SW01 · Kiếm sao chém chéo | 0,55 giây | 0,217 giây |
| ST01 · Trượng băng phóng phép | 0,75 giây | 0,400 giây |
| BW01 · Cung nhật thực rút tên, kéo dây và bắn | 1,00 giây | 0,700 giây |
| DG01 · Dao găm đâm nhanh | 0,35 giây | 0,167 giây |

Đây là nhịp khi đánh trúng. Khi đánh hụt, nhân vật có thể kết thúc đòn sớm để kịp lượt tiếp theo. Máy chủ xử lý sát thương và hồi đòn như trước. Người đánh thấy chuyển động ngay khi bấm. Người gần đó thấy đòn trúng khi nhận thông tin từ máy chủ. Lúc chạy, hai chân tiếp tục theo nhịp chạy.

Dữ liệu khớp nằm trong `WeaponFrames.luau`. Chỉ chạy `python3 scripts/import_weapon_motion.py THU_MUC_NGUON` khi thay bốn clip và bảng góc cầm. Sau đó chạy `python3 scripts/build.py` và `bash scripts/check.sh`. Kiểm tra trong Studio với hai nhân vật R15 để xem hướng vũ khí từ hai góc nhìn, thử đổi vũ khí trong lúc giương cung và thử đánh tiếp sau khi hồi sinh.

**Sự kiện theo giờ.** Cứ mỗi giờ kể từ khi máy chủ khởi động sẽ có **Mưa thiên thạch** hoặc **Bão điện từ** trong 5 phút. Ba khu vòng ngoài khác nhau có cột sáng tiếp tế. Mỗi kiện có một món đặc trưng của khu vực và một món ngẫu nhiên từ lam đến vàng. Món nào chưa vừa ba lô sẽ ở lại kiện đến hết đợt. Hai hiệu ứng thời tiết không gây sát thương. Sự kiện diễn ra cùng đợt rương đỏ và mở lõi.

## Thử trong Studio

- Để thử giao tranh, chọn **Server & Clients** với hai người chơi. Cho một người lấy đồ từ rương, cất một món vào túi an toàn rồi đóng ba lô. Đứng đối mặt ở vòng ngoài và thử **chuột trái**. Đưa hai nhân vật qua vạch đỏ để thử sát thương. Có thể mua vũ khí tại quầy **Nâng cấp**.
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
| LC76 | La bàn thời gian | 2 × 2 | 104.960 xu | 4,6 giây |
| LC77 | Trụ nhật hoa | 1 × 3 | 87.040 xu | 4,6 giây |
| LC78 | Lò phản ứng sao | 3 × 3 | 194.560 xu | 4,6 giây |
| LC79 | Lõi Xích Nhật | 3 × 2 | 325.000 xu | 6,5 giây |

Mốc ngắm và cầm là 50.000 xu cho đồ vàng hoặc đỏ, chỉnh tại `cfg.showcaseMin` trong `src/shared/Gear.luau`. Khi Roblox không cho phép EditableImage hoặc EditableMesh, game dùng biểu tượng pixel và mô hình ghép từ Part. Để dùng ảnh và mô hình chi tiết khi phát hành, xem **Experience Settings → Security → Allow Mesh / Image APIs** trong Studio và [điều kiện của Roblox](https://create.roblox.com/docs/reference/engine/classes/EditableMesh).

## Phát triển

Chỉnh Luau trong `src/` rồi chạy từ thư mục gốc. Giữ một bản riêng nếu chỉnh bản đồ bằng Studio vì công cụ đồng bộ dùng cấu trúc XML của tệp kèm theo.

```sh
python3 scripts/build.py
bash scripts/check.sh
```

- `scripts/build.py` đồng bộ mã vào tệp LastCore hiện có, dựng lại các trạm, đường vòng, máy chạy, quầy giao dịch và trang trí theo khu. Các bài kiểm tra dùng Lune 0.11.2 để đọc tệp, chạy logic máy chủ và mô phỏng sự kiện của giao diện.
- Đặt `lune`, `luau-compile` và `luau-analyze` trong `PATH` trước khi chạy kiểm tra. Chạy `lune run tests/timeline.luau --realtime` để theo dõi tám hồ sơ mô phỏng theo đồng hồ thực trong 37 phút 50 giây.
- Khi đổi dữ liệu vật phẩm, chạy `python3 scripts/assets.py` trước lệnh build. Cần ImageMagick 7. Bộ đóng gói dùng ảnh PNG nền trong và cấu trúc GLB một mesh với bảng màu của bộ LC76–79. Nó tạo lại `Collection.luau` và các bộ đệm trong `ReplicatedStorage/ItemArt`.
- Bản mẫu Đảo Mây trước đây nằm ở `examples/race/`, tách khỏi LastCore.
