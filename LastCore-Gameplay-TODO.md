# LastCore • Checklist cho AI phụ trách gameplay

[Bảng Excel kiểm thử P0](LastCore-TODO-P0.xlsx) · [Hướng dẫn thử trong Studio và kiểm tra lưu hồ sơ](docs/LastCore-P0.md#việc-còn-cần-thử)

[Bản thử P3 và cách chơi](docs/LastCore-P3.md) · [Sáu ưu tiên trước P3](docs/LastCore-P2.md)

## Tiến độ 43 mục ngày 18/12/2026

Số thứ tự theo LastCore-TODO.xlsx. “Đã thử tự động” chỉ xác nhận hành vi trong mô phỏng. Chưa có kết quả từ người chơi thật. Nhánh gameplay-p3 giữ bộ nhiệm vụ, tàu và giá bán của P2.

| Mục | Trạng thái | Kết quả và bước còn lại |
|---|---|---|
| 01–06 | Chờ thử thật | Đã thử tranh pin, quầy, rơi đồ, hồ sơ và sự kiện bằng Lune. Cần hai tài khoản trong trải nghiệm riêng có lưu. |
| 07 | Đang làm | Tệp game, build và timeline đều qua. Đã tách kho thử P3. Cần ghép các cập nhật vũ khí, giá theo tình trạng và di chuyển trên main trước khi phát hành. |
| 08 | Đang đo | Đã có các mốc theo loại điều khiển. Chưa có số nền thực tế. |
| 09–16 | Đã thử tự động | Đường đi từ A đến H, hai mảnh pin, soi và nhặt, bật đèn, ba lô, quầy và vạch an toàn. |
| 17–18 | Chờ thử thật | Kiểm tra điện thoại cấu hình thấp và 5 người mới không được hướng dẫn trên P1. |
| 19 | Đã thử tự động | Cứu Lumi, sửa trạm mỗi 5 phút. 64/64 lượt theo kịch bản thành công, 0 xu phát thêm. |
| 20 | Đã so lịch | Giữ lõi 30/5 phút. Lịch 10/3 chỉ dùng để so trong bài thử. |
| 21 | Chờ quan sát | Rương ngoài vẫn làm mới sau 5 phút. Chưa có số liệu quay lại rương trống để thử rút ngắn. |
| 22 | Đã so lịch | Thử 60, 20 và 15 phút. Giữ 60 phút để tránh tăng mạnh xu từ tiếp tế. |
| 23 | Chờ thử | Đã thử ranh giới và tường. Chưa thử thay va chạm ngoài lõi bằng thử thách môi trường. |
| 24 | Đã thử tự động | Đổi vai, 4 vũ khí, cự ly gần và xa, 120 vị trí khởi đầu. Giữ thông số hiện hành, chờ đấu thật. |
| 25–26 | Đã mô phỏng | Kiếm 4.500 xu, ba lô 6.500 xu. Cần số liệu thực theo thiết bị và tỷ lệ bỏ cuộc. |
| 27 | Chờ dữ liệu | Đo riêng lần gửi đầu, mở rương tiếp theo, mốc 5 phút, D1 và D7. |
| 28–30 | Đã thử tự động | Danh hiệu 1/5/15 pin và 8 nhiệm vụ khu vực. Đã kiểm tra lưu, nộp lặp và đổi việc. |
| 31–33 | Đã thử tự động | Robot, tên và màu, hồi máu, cấp điện, radar và tay gắp. Kiểm tra góc nhìn và thao tác chạm trên máy thật. |
| 34–35 | Đã thử tự động | Trang trí theo cấp, quyền xem danh hiệu và màu Index. Chờ kiểm tra đồng bộ giữa hai máy. |
| 36 | Tiếp theo | Nhiệm vụ sửa nguồn phối hợp, có đường chơi đơn và thưởng riêng cho người đóng góp. |
| 37 | Chưa làm | Boss robot sau khi kiểm chứng giao tranh và nhiệm vụ phối hợp. |
| 38 | Đang làm | Có màu kiếm bằng chơi và mốc D1/D7. Chưa có dữ liệu người chơi để đánh giá. |
| 39–40 | Đã thử tự động | Giao pin, nạp chung và sơ tán đã được đưa lên P2 theo ưu tiên mới. |
| 41–43 | Tạm hoãn | Kỹ năng cá nhân, Mặt Trăng và các thế giới tiếp theo. |


**Mục tiêu** — Người chơi đi từ vòng ngoài vào lõi, tranh tài nguyên và mang pin về căn cứ. Mỗi chuyến đi cần có một quyết định đáng cân nhắc giữa cất đồ an toàn, tiếp tục tìm đồ và mạo hiểm vào vùng PvP.

**Điểm bắt đầu** — [Nhánh gameplay](https://github.com/minhphat67546-bit/Game-Roblox/tree/gameplay) · LastCore 0.8 · [commit 1cff690](https://github.com/minhphat67546-bit/Game-Roblox/commit/1cff690). Nếu nhánh đã tiến xa hơn, đọc thay đổi mới trước khi làm. Ưu tiên GP-01 trong pull request đầu tiên.

**Đợt P1 trong LastCore-TODO.xlsx** — [Mục 08–18, cách thử và phần cần xác nhận](docs/LastCore-P1.md). Nhánh thử dựa trên gameplay đã đồng bộ main 0.12.1 tại `f5095db`. Số thứ tự trong bảng Excel tách riêng với mã GP dưới đây.

**Lịch sử** — [PR #1](https://github.com/minhphat67546-bit/Game-Roblox/pull/1) đã đồng bộ nền 0.10 và bổ sung kiểm tra gián đoạn lưu. Xem [kết quả P0 trên 0.10](docs/LastCore-P0.md) và [báo cáo GP-01 đến GP-06 trên 0.9](LastCore-Gameplay-Report.md). Các ô đã đánh dấu về gameplay là kết quả bằng Lune. Phần Studio vẫn chờ thử. [PR #2](https://github.com/minhphat67546-bit/Game-Roblox/pull/2) chỉ chứa đề xuất GP-07 đến GP-09 để chủ game chọn.

## 1. Phân công

- AI gameplay làm việc trên nhánh `gameplay`, chủ yếu trong `src/server/` và `tests/`. Phần quy tắc dùng chung nằm ở `src/shared/Field.luau` và `src/shared/Gear.luau`.
- Chủ game và AI giao diện phụ trách `src/client/`, ba lô, Index, nút điều khiển, bố cục và hiệu ứng hiển thị. Nếu cần thay đổi giao diện, ghi dữ liệu cần hiển thị vào phần bàn giao của pull request.
- Giữ tương thích với `LastCoreEvents` và các hồ sơ hiện có. Khi bổ sung dữ liệu, ghi rõ kiểu, đơn vị, giá trị mặc định và thời điểm cập nhật. Đồng bộ với nhóm UI trước khi đổi tên hoặc xóa trường cũ.
- Chỉnh Luau trong `src/`. Dùng `python3 scripts/build.py` để cập nhật `LastCore.rbxlx`. Khi hai nhánh cùng thay đổi tệp game, hợp nhất mã nguồn và kiểm tra phần bản đồ trước khi dựng lại. Giữ các thay đổi của cả hai nhóm.

## 2. P0 — Chốt đường đi và quyền sở hữu vật phẩm

### GP-01 · Tránh nhận chồng hai pin lõi

**Đã tái hiện bằng Lune ở tầng logic máy chủ trước khi sửa.** Trong một lượt thử, nhân vật mở rương lõi khi chưa mang pin, nhận một pin rơi rồi lấy món đầu tiên trong rương. Rương giảm từ 3 món xuống 2, game báo cộng thêm pin nhưng khi về căn cứ chỉ ghi nhận được một lần giao. Cần kiểm tra khả năng xảy ra qua thao tác thực tế trong Studio.

- [x] Thêm bài kiểm tra vào `tests/inventory.luau` hoặc `tests/timeline.luau`. Tạo người chơi có 2 mảnh pin và mở `Core_01` ở giây 1.801. Cho người chơi nhận pin rơi bằng `Loot.pickup`. Sau khi soi xong, thử nhặt món đầu tiên ở giây 1.830 bằng phiên bản trạng thái hiện hành.
- [x] Kiểm tra lại điều kiện mang pin tại thời điểm lấy món đầu tiên trong `transfer` của `src/server/Loot.luau`. Hiện `Loot.open` kiểm tra điều kiện này lúc mở rương.
- [x] Kiểm tra cả kéo thả và nhặt nhanh, kể cả khi hai người cùng chờ một rương.

**Đạt khi** người đang mang pin không tiêu thụ lượt cấp pin mới, không làm mất đồ trong rương và không chiếm quyền rương chưa có chủ. Người đã nhận pin của chính rương đó vẫn lấy được đồ còn lại. Một pin chỉ được tính một lần khi giao.

### GP-02 · Kiểm tra trọn chuyến đi đầu tiên

- [x] Mô phỏng người mới với ba lô trống. Lấy đồ từ hai rương ngoài, ghé phòng máy, đợi lõi mở, tranh pin và về quầy của mình.
- [x] Kiểm tra các trạng thái 0, 1 và 2 mảnh pin. Chỉ cộng mảnh sau khi lấy thành công món đầu tiên. Soi rồi đóng rương, lấy thêm món cùng rương hoặc nhặt thất bại vì đầy túi đều không được cộng thêm.
- [x] Ghi rõ trong báo cáo lúc nào người chơi có thể đi vào vùng PvP và lúc nào có thể mở rương. Bản 0.8 xác định PvP theo vị trí, còn mảnh pin và giờ mở quyết định quyền lục rương. Đề xuất riêng nếu muốn khóa cả lối vào.
- [x] Kiểm tra giao pin khi kho đầy, đứng nhầm căn cứ, gửi lặp và rời quầy giữa thao tác.

**Đạt khi** người chơi hoàn thành được một chuyến đi với đúng số pin và số món. Kho đầy vẫn giữ các món chưa gửi được trong ba lô. Chỉ quầy của chủ căn cứ nhận giao.

### GP-03 · Kiểm tra chết, rời trận và lưu hồ sơ

- [x] Chặn nhặt gói chứa vật phẩm trước khi lưu được việc trừ đồ. Kiểm tra ghi lỗi, tự lưu cũ hoàn tất muộn, mất phản hồi và trường hợp người chơi đã vào phiên mới trong `tests/persistence.luau`.

- [x] Kiểm tra khi bị hạ trong lõi, chết ngoài lõi, hồi sinh, rời máy chủ khi đang mang pin và vào lại sau khi lưu.
- [x] Kiểm tra thứ tự gọi `Humanoid.Died`, `CharacterRemoving` và `PlayerRemoving`. Một lần mất đồ chỉ tạo một gói rơi.
- [x] Đối chiếu ba lô, túi an toàn, kho, khóa món, xu, vũ khí, Index và số pin đã giao trước và sau khi tải lại. Thử cả hồ sơ cũ chưa có một số trường.
- [x] Thử hai người cùng nhặt một gói, chỉ nhặt vừa một phần và nhặt ở mốc hết hạn 120 giây.

**Đạt khi** mỗi món còn tồn tại chỉ nằm ở một nơi. Đồ đã nhặt không xuất hiện lại khi tải hồ sơ. Túi an toàn và kho giữ nguyên. Pin đang mang và mảnh pin thuộc phiên chơi, còn số pin đã giao được lưu.

## 3. P1 — Cân bằng trải nghiệm nhiều người

### GP-04 · Vòng ngoài và vùng lõi

- [x] Kiểm tra va chạm ngoài lõi với ba lô rỗng, một món, nhiều món, món bị khóa và hai món cách đều giá trung bình.
- [x] Kiểm tra ranh giới lõi ở 119, 120 và 121 stud, hai nhân vật ở hai phía ranh giới, đứng sau tường và vừa hồi sinh.
- [x] So sánh đấm, Kiếm sao, Trượng băng và Cung nhật thực ở cự ly gần và xa. Ghi thời gian hạ mục tiêu, số lần đánh trúng và số món giữ được khi bị hạ.

**Đạt khi** ngoài lõi không mất máu. Một va chạm hợp lệ làm rơi đúng một món gần giá trung bình nhất, ưu tiên món rẻ hơn khi hòa. Hồi đòn 3 giây, bảo vệ 10 giây. Khóa chống bán hoặc bỏ vẫn tuân theo luật rơi đồ. Trong lõi, sát thương chỉ áp dụng cho mục tiêu hợp lệ cùng vùng.

### GP-05 · Đồ đỏ và sự kiện tận thế

- [x] Kiểm tra trước, đúng và sau mốc 30 phút. Một trong 16 rương ngoài chứa LC79 trong 5 phút. Hai người cùng lấy thì chỉ một người sở hữu món đó.
- [x] Tại phút 60, kiểm tra đồng thời rương đỏ, mở lõi và một trong hai sự kiện Mưa thiên thạch hoặc Bão điện từ. Có ba điểm tiếp tế ở ba khu khác nhau.
- [x] Kiểm tra người vào giữa sự kiện, rương đã bị lấy, kiện còn một phần và thu hồi khi sang đợt mới. Bên UI chỉ nhận khu vực được công bố của đồ đỏ.

**Đạt khi** thời gian tính từ lúc máy chủ khởi động, cùng một đợt chỉ phát thưởng một lần và đợt kế tiếp hoạt động bình thường.

### GP-06 · Cân bằng loot và kinh tế

- [x] Thống kê giá trị trung bình mỗi chuyến, xu mỗi phút, tỷ lệ đầy ba lô, thời gian mua vũ khí đầu tiên và thời gian nâng ba lô. Tách vòng ngoài, phòng máy và lõi.
- [x] So sánh người mới và người đã có trang bị trong nhóm 2, 4 và 8 người. Kiểm tra xem có khu vực nào lời vượt trội dù hầu như không có rủi ro.
- [x] Đưa ra bảng số liệu hiện tại, mức đề xuất và tác động dự kiến. Giữ bảng giá và tỷ lệ hiện tại trong lúc đo.

**Đạt khi** có thể chạy lại mô phỏng với cùng hạt giống ngẫu nhiên và giải thích được từng thay đổi đề xuất.

## 4. P2 · Chuyến tiếp theo

Đã đóng gói trên nhánh `gameplay-p2` dựa trên P1. [Bảng nhiệm vụ, phần thưởng và cách thử](docs/LastCore-P2.md). Các dấu hoàn thành dưới đây áp dụng cho mã và mô phỏng.

- [x] **GP-07 · Nạp năng lượng.** Giao một pin ở quầy riêng để mở chuyến chung. Danh hiệu cá nhân theo mốc 1, 5, 15.
- [x] **GP-08 · Chuyến sơ tán.** Kiểm tra năm giai đoạn, lên muộn, chết, rời trận, đủ 8 chỗ, hủy chuyến, gọi lại và nạp thêm trong lúc có chuyến.
- [x] **GP-09 · Nhiệm vụ khu vực.** Nhận và hoàn thành ở cả 8 khu. Kiểm tra nguồn đồ, khóa, xác nhận, giới hạn ngày, mất kết nối và thu nhập.
- [ ] Chơi thử trên Roblox với tài khoản thật và quan sát việc nhận chuyến thứ hai. Giữ riêng số liệu P1 và P2.
- [ ] **GP-10 · Kỹ năng cá nhân.** Để sau theo định hướng chủ game. Khi làm, xác định điều kiện chọn kỹ năng, thời gian hồi và cách đối phó trong lõi. Duy trì luật không gây sát thương ngoài lõi.

## 5. Hoàn tất từng pull request

- [x] Ghi mã GP đã làm, tình huống trước và sau, tệp thay đổi và các mục còn mở.
- [x] Chạy hai lệnh dưới đây từ thư mục gốc. Nếu thêm module, cập nhật kiểm tra số script trong `tests/lastcore.luau` cùng kiểm tra module mới.

```sh
python3 scripts/build.py
bash scripts/check.sh
```

- [x] Dùng `lune run tests/timeline.luau` để kiểm tra nhanh tám người qua hai đợt đồ đỏ.
- [ ] Khi có Studio, thử **Server & Clients** với hai người cho các thao tác tranh rương, nhặt gói rơi và giao pin.
- [x] Ghi riêng phần đã chạy bằng Lune, phần đã chơi thử trong Studio và phần chưa kiểm chứng.
- [x] Nếu cần UI mới, điền bảng bàn giao. Đẩy thay đổi lên `gameplay` và mở pull request về `main` để hai bên cùng rà soát.

| Tình huống | Trường hoặc sự kiện | Kiểu và đơn vị | Khi nào gửi | UI cần thể hiện |
|---|---|---|---|---|
| GP-01 | `event="notice"`, `msg` | Chuỗi | Đang mang pin và cố nhận pin mới | Dùng thông báo hiện có để nhắc về quầy giao pin |
| GP-03 | `Salvage.ActionText`, `msg` | Chuỗi, `msg` có thể vắng | Khi gói rơi chờ máy chủ ghi hồ sơ | Kiểm tra “Đang lưu đồ rơi…” và thông báo thử lại trên điện thoại, giữ đồng hồ hết hạn 120 giây |
| GP-05 | `redArea` | Tên khu vực, mặc định `nil` | Khi rương đỏ đang mở và chưa có chủ | Giữ thông báo khu vực hiện có |
| GP-07/08 | `delivered`, `flights`, `evac` | Số pin cá nhân, số chuyến và trạng thái chung. Thời gian theo đồng hồ máy chủ | Khi đồng bộ, chuyển giai đoạn, đổi hành khách và giao pin | Danh hiệu, năng lượng, hướng đến cửa và đồng hồ |
| GP-09 | `jobs`, `jobAccepted`, `jobDone` | Ngày UTC, mã khu, tiến độ, nguồn đồ và vị trí | Khi nhận, nhặt, đổi túi, nộp hoặc qua ngày | Hiện mục tiêu, tổng tiền và nút xác nhận tại quầy |
| 19, 31–33 | `bot`, `robot`, `radar`, `assist` | Hồ sơ robot, thời gian máy chủ, vị trí rương, phiên bản túi | Khi cứu, sửa, đổi lựa chọn hoặc dùng vật phẩm | Bảng Robot, chi phí, đường đi và nút Nhặt giúp |
| 34–35 | `baseLv`, `bot.power`, `Gallery_A` đến `Gallery_H` | Cấp căn cứ riêng, trạng thái điện, bậc công khai 0–4 | Khi đổi chủ hoặc đạt mốc Index | Bàn, trạm, kệ và danh hiệu khách có thể xem |
