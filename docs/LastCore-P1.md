# LastCore • Năm phút đầu

**Bản thử ngày 18/12/2026.** Các mục dưới đây dùng số thứ tự trong LastCore-TODO.xlsx. Đã ghép các thay đổi [QA 0.12.2](../UI-TODO.md#qa-0122) vào bản P1. Chưa phát hành. Chưa có kết quả từ người chơi thật.

## Sửa theo đánh giá gameplay 0.12.2

- **Bảng nhiệm vụ.** Ở vùng hiển thị 1.096 × 605 px, lề phải tăng từ 16 lên 216 px. Bài thử kiểm tra cả Bỏ qua, Chỉ đường, Về nhà và Tìm tiếp khi hiện danh sách. Màn hình hẹp dành phần còn lại sau ví và các nút bên trái. Cần kiểm tra lại trong Studio khi danh sách dài.
- **Mảnh pin.** Mỗi rương ngoài cho một mảnh khi lấy món đầu thành công trong đợt. Lời nhắc ở rương, trên đảo và ở phòng máy đã khớp nhau. Có thể đổi rương ngay hoặc chờ rương cũ làm mới. Đã thử lấy hai món tại Outer_01 trong một đợt, rồi lấy lại ở chính rương này sau mốc 300 giây và mở phòng máy.
- **Ba lô.** Sau khi nhặt nhanh hoặc Nhặt tất cả gặp món chưa vừa, kiểm tra món viền vàng rồi bấm **Cất & nhặt** hoặc **Q**. Máy chủ kiểm tra cả túi an toàn và ba lô trước khi chuyển. Nếu một bên không vừa, cả hai món ở nguyên chỗ. Nếu không có gợi ý, thử món nhỏ hơn hoặc chọn Về nhà. Giá, dung lượng, lịch làm mới và tỷ lệ rơi giữ nguyên.

### Thử lại lần đầu gặp món không vừa

Chạy `lune run tests/economy.luau 8311 250 auto`. Mỗi nhóm chạy 250 lượt. Bảng lấy tuyến vòng ngoài, ba lô 30 ô, tự xếp bật, nhặt từng món và túi an toàn ban đầu trống. Khi gặp món đầu tiên không vừa, mô phỏng thử đúng một lần Cất & nhặt trên bản sao. Thu nhập và thời gian trong kết quả gốc vẫn tính tới lúc dừng.

| Số người | Chuyến | Gặp món không vừa | Lấy được món đó với Cất & nhặt | Tỷ lệ trên số lần kẹt đầu tiên |
|---:|---:|---:|---:|---:|
| 2 | 500 | 464 | 354 | 76,3% |
| 4 | 1.000 | 939 | 713 | 75,9% |
| 8 | 2.000 | 1.868 | 1.408 | 75,4% |
| Tổng | 3.500 | 3.271 | 2.475 | 75,7% |

Kết quả đo số trường hợp có cách lấy thêm món đang chọn. Chưa đo người chơi có dùng nút hay gặp kẹt lại sau đó. Gợi ý cất thủ công đã có ở bản trước. Bản này gộp cất và nhặt thành một lần xác nhận.

Đã qua 18 bộ kiểm tra trong `bash scripts/check.sh`. Lệnh `lune run tests/soak.luau 8311 128 protect` kiểm tra 20.003 yêu cầu, gồm 241 lần Cất & nhặt thành công. Chạy lại không thêm `protect` được 19.614 yêu cầu. Các bài thử dùng bản đóng gói với máy chủ và lưu trữ mô phỏng. Cần kiểm tra hai tài khoản trên trải nghiệm riêng và quan sát 5 người mới trước khi kết luận.

## Tiến độ

| Mục | Trạng thái | Thay đổi và bằng chứng |
|---|---|---|
| 08 | Chờ dữ liệu | [Bản đo trước khi đổi hướng dẫn](https://github.com/minhphat67546-bit/Game-Roblox/tree/53c61e81e6bc2f52b5d13b58693c9061a49e765f) và bản P1 cùng ghi sáu mốc. Đã thử ghi lặp, vào lại hôm sau, lỗi dịch vụ và chế độ Studio. |
| 09 | Qua mô phỏng | Đủ hai mảnh mở rương phòng máy. Từ 152 stud đến trước bán kính 120 stud có cảnh báo PvP. Vào lõi thì hiện nguy cơ mất máu. |
| 10 | Qua mô phỏng | Giữ ghim Index. Ở cả A–H có rương ngoài gần điểm xuất hiện. Rương đã bị lấy được thay bằng đích khác. Bỏ qua và bật lại được. |
| 11 | Qua mô phỏng | Chạm một món đã soi để nhận mảnh đầu. Chuyển sang rương khác cho mảnh thứ hai. Lấy thêm cùng rương trong một đợt không tăng tiến độ. |
| 12 | Chờ lưu thật | Gửi thành công ít nhất một món vào kho lần đầu sẽ bật đèn vàng. Kéo vào kho hoặc gửi cả túi đều được. Không trừ mảnh, không thêm xu. Đã thử rời và vào lại bằng kho mô phỏng. |
| 13 | Qua mô phỏng | Bật tự xếp cho hồ sơ mới và lượt thử Studio. Giữ lựa chọn của hồ sơ cũ. Hồ sơ cũ thiếu trường này vẫn tắt. Đã thử tắt rồi vào lại và kéo tay đúng ô. |
| 14 | Qua mô phỏng | Nhặt tất cả chỉ lấy đồ đã soi ở thời điểm bấm và còn vừa. Thử túi còn một ô, lệnh trùng, hết đợt, sai rương, hai người tranh pin và nhặt pin rơi giữa lúc soi. |
| 15 | Qua mô phỏng | Chỉ đường về đúng quầy khi đủ hai mảnh trong chuyến bật đèn, túi kẹt hoặc có pin lõi. Có thể chọn Tìm tiếp. Mũi tên chỉ hướng thẳng, người chơi tự di chuyển và tránh vật cản. |
| 16 | Chờ thử hai máy | Máy chủ chặn va chạm nếu người ra đòn hoặc người nhận ở trong vạch xanh, kể cả trên vạch. Đã kiểm tra cả hai phía và va chạm bình thường bên ngoài. |
| 17 | Chờ điện thoại thật | Đã thử 14 cấu hình màn hình, 4 cấp túi, hai phía tai thỏ và nút đổi đường. Với 8 hồ sơ lúc có bão, thử lần lượt phản hồi HUD ở 568 × 320 và trường hợp ảnh thu nhỏ lẫn mô hình 3D không tải. |
| 18 | Đã có phiếu, chờ 5 lượt | Chưa có người tham gia. Dùng phiếu bên dưới sau khi kiểm tra trên máy thật. |

## Trình tự thử

1. Hoàn tất phần [Studio và lưu thật của P0](LastCore-P0.md#việc-còn-cần-thử) trong môi trường thử riêng. Kiểm tra phiên có hai người, ba lô, rương, kho, rơi đồ và vào lại.
2. Đo bản `53c61e8` trước, rồi thử P1 trong các điều kiện tương đương. Dùng các nhóm người mới độc lập. Chọn đúng [tệp game trước thay đổi](https://github.com/minhphat67546-bit/Game-Roblox/blob/53c61e81e6bc2f52b5d13b58693c9061a49e765f/LastCore.rbxlx) hoặc [tệp game P1](../LastCore.rbxlx). Dùng dữ liệu thử riêng cho từng phiên bản để tránh bản cũ ghi đè các trường mới.
3. Trên điện thoại cấu hình thấp, thử cầm ngang hai chiều, tắt ảnh 3D, thử cả túi cấp 1 và 4. Ghi độ trễ khi mở rương, nút khuất, chữ bị cắt, tốc độ khung hình và bộ nhớ lúc bình thường và lúc 8 người gặp bão. Kiểm tra vạch xanh ở cầu, quầy và hai cạnh căn cứ. Thử đi ngược hướng lúc mang pin.
4. Quan sát năm người mới tự chơi. Nếu có trẻ tham gia, phối hợp với phụ huynh. Chỉ ghi thời gian tương đối, loại thiết bị và bước vướng. Không cần tên, tuổi, tài khoản hay bản ghi hình. Dừng khi người tham gia muốn nghỉ.

### Phiếu chơi thử mục 18

Bắt đầu tính khi điều khiển được nhân vật. Để người chơi tự khám phá. Ghi phút và giây từ lúc bắt đầu. Nếu bỏ dở, ghi bước cuối và lý do quan sát được. Mục tiêu đề xuất là ít nhất **4 trong 5 người cùng đạt cả hai mốc**, mở rương đầu trong 60 giây và mang đồ về quầy riêng trong 300 giây.

| Lượt | Máy | Mở rương | Nhặt món | Đủ 2 mảnh | Về quầy có đồ | Gửi đồ | Túi đầy hay còn ô | Cách xử lý hoặc lý do dừng |
|---|---|---|---|---|---|---|---|---|
| 1 | | | | | | | | |
| 2 | | | | | | | | |
| 3 | | | | | | | | |
| 4 | | | | | | | | |
| 5 | | | | | | | | |

Nếu hụt mục tiêu, ưu tiên sửa bước nhiều người kẹt nhất rồi thử lại. Chờ kết quả này trước khi đổi nhịp lõi, sự kiện hoặc giá cửa hàng theo P2.

## Cách đọc dữ liệu mục 08

Máy chủ chỉ gửi sự kiện cho hồ sơ đã tải thành công ngoài Studio. Mỗi mốc gửi tối đa một lần mỗi lượt, giá trị 1. Không gửi tên, nội dung trò chuyện, tọa độ hay mã hồ sơ trong trường tùy chỉnh. Nếu dịch vụ đo gián đoạn, trò chơi tiếp tục và có thể thiếu số liệu.

| Sự kiện | Điều kiện |
|---|---|
| `LC_Join` | Tải xong hồ sơ và có căn cứ. |
| `LC_Open` | Máy chủ chấp nhận mở rương lần đầu trong lượt. |
| `LC_Take` | Chuyển thành công ít nhất một món từ rương vào ba lô. |
| `LC_Return` | Sau khi nhặt, người chơi tới trong 13 stud tính từ quầy riêng. Mốc này đo đến quầy, kể cả khi đã mất món. Phiếu 18 kiểm tra riêng việc mang đồ về. |
| `LC_FiveMinutes` | Vẫn trong phiên sau 300 giây thực tính từ lúc vào máy chủ. |
| `LC_D1` | Hồ sơ mới kể từ khi bật đo, quay lại vào ngày UTC kế tiếp. Đánh dấu một lần trên hồ sơ khi lấy khóa. |

Ba trường phân loại lần lượt là loại điều khiển (`Touch`, `Keyboard`, `Other`, `Unknown`), phiên bản (`Baseline`, `P1`) và hồ sơ (`New`, `Returning`). Thiết bị lai có thể nhận nhãn cảm ứng. Ghi loại máy thật vào phiếu khi cần phân biệt điện thoại và máy tính. Với nhóm New, chia từng số lượt đạt mốc cho số lượt Join cùng nhóm. D1 thuộc phiên quay lại, có thể khác thiết bị hoặc phiên bản. Khi so D1, giữ nguyên bản thử qua hết ngày kế tiếp và dùng nhóm hồ sơ mới của ngày trước làm mẫu số.

## Bàn giao mã

| Thành phần | Kiểu và vòng đời |
|---|---|
| `sync` | Thêm đối số chuỗi loại điều khiển, tùy chọn. Mặc định Unknown sau 10 giây. Không dùng để cấp đồ. |
| `takeAll` | Lệnh mới gồm bảng `{key, slot, found}` và số phiên bản `seq`. Máy chủ kiểm tra khoảng cách, thời gian, quyền rương, số thứ tự đã soi, chỗ trống và pin ở từng lượt chuyển. |
| `blockedThrough` | Chỉ có trong phản hồi Nhặt tất cả khi thiếu chỗ. Giới hạn gợi ý ở món đã soi tới số thứ tự người chơi bấm. |
| `move` | Khi xác nhận Cất & nhặt, lệnh nhặt nhanh từ rương thêm `protect` là chỉ số món trong ba lô và `order` là thứ tự soi món cần nhặt. Máy chủ xác thực cả hai và chỉ tăng `seq` một lần. |
| `baseLit` | Boolean, mặc định tắt, lưu cùng hồ sơ v1 sau lần gửi món đầu. Đèn chỉ hiện cho chủ ở căn cứ hiện tại. |
| `bagBlocked`, `counter` | Cờ thiếu chỗ mặc định tắt, chỉ trong phiên. Tọa độ quầy là Vector3 theo stud, dùng chỉ đường kể cả khi mô hình chưa tải. |
| `firstDay`, `returnedD1` | Ngày UTC nguyên tính từ Unix epoch và cờ đã quay lại, chỉ trên máy chủ. Hồ sơ có sẵn trước khi bật đo không vào nhóm D1. |
| Vạch xanh | Tâm ở 316 stud tính từ tâm đảo, rộng 40 và sâu 56 stud, xoay theo tám căn cứ. Kiểm tra mặt phẳng ngang, kể cả khi nhảy. |

## Kiểm tra kỹ thuật

- `python3 scripts/build.py` và `bash scripts/check.sh` kiểm tra bản đóng gói. Tệp XML ngoài phần mã giữ nguyên so với main `a859ea2`.
- `tests/milestones.luau`, `tests/onboarding.luau`, `tests/journey.luau`, `tests/outposts.luau` và `tests/ui.luau` kiểm tra các tình huống trên bằng Lune. Thử vị trí dùng tọa độ bản đồ thật và di chuyển giả lập. Chưa đo thời gian tự tìm đường của người chơi.
- `lune run tests/soak.luau 1209 128` đã qua 19.593 lệnh ngẫu nhiên trên 128 hồ sơ, gồm cả nhặt hàng loạt. `tests/timeline.luau` chạy chín chu kỳ với tám người, hai LC79, hai lần giao pin và một đợt tiếp tế.

## Mục 18 · Đọc thời gian trong Studio

Mở Output phía máy chủ và lọc `[LC18]`. Chạy một phiên mới cho mỗi lượt, không hướng dẫn trong khi chơi. Ghi vào phiếu ở trên. Mỗi dòng có căn cứ, loại điều khiển, mốc, số giây từ lúc nhân vật xuất hiện và kết quả tạm tính. Thời gian bắt đầu điều khiển được có thể muộn hơn lúc xuất hiện. Nếu có độ trễ tải, ghi thêm thời gian quan sát thực tế.

- Spawn đánh dấu xuất hiện. Open là lần mở rương thành công đầu tiên. Take là lần lấy được đồ từ rương. TwoCells là lúc đủ hai mảnh.
- BagFull là lần đầu nhặt nhanh hoặc nhặt hàng loạt bị kẹt khi kín ô. NoFit là lần đầu kẹt khi còn ô trống. ProtectTake là lần đầu Cất & nhặt thành công. Ghi thêm nếu người chơi chọn món nhỏ hơn, quay về hoặc dừng chơi.
- Cargo là lần đầu tới đúng quầy sau khi nhặt và còn vật phẩm trong ba lô hoặc túi an toàn. Deposit là lúc kho nhận được món. Exit ghi kết quả khi rời phiên.
- pass yêu cầu cùng một người mở trong 60 giây và về có đồ trong 300 giây. late là quá hạn, incomplete là thoát khi chưa đủ mốc. Bỏ các lượt excluded do tua giờ hoặc nhận đồ mẫu, kể cả khi trước đó đã hiện pass. Nếu dừng Studio trước khi có Exit, dùng các mốc đã quan sát. Không tính thao tác tự di chuyển nhân vật bằng lệnh là lượt chơi tự nhiên.
- Chỉ in ở Studio. Không lưu tên, tài khoản hay gửi các dòng này lên Analytics. Đếm 5 lượt độc lập, ghi riêng điện thoại và máy tính. Chưa có dữ liệu quan sát để kết luận đạt 4/5.

## Mô phỏng chuẩn bị cho mục 20, 25 và 26

[Bảng kết quả](LastCore-economy.csv) gồm 36 tổ hợp, mỗi tổ hợp 250 đợt với 2, 4 hoặc 8 hồ sơ. Tổng cộng 42.000 chuyến giả lập. Chạy `lune run tests/economy.luau 8311 250` và thêm đối số `batch` cho lần thứ hai.

| Vòng ngoài, 8 người mới | Nhặt từng món | Tự xếp và nhặt tất cả |
|---|---:|---:|
| Xu ròng mỗi chuyến | 10.274 | 11.671 |
| Thời gian chuyến, giây | 59,5 | 63,9 |
| Kẹt khi vẫn còn ô trống | 83,5% | 27,9% |
| Kẹt khi kín mọi ô | 12,2% | 65,5% |
| Đủ tiền mua cả kiếm và ba lô | 100% | 100% |

Nhặt từng món dừng ở lần đầu không vừa. Chế độ batch chờ soi cả rương, tự xếp và thử các món còn lại trước khi dừng. Đây là hai chiến lược khác nhau, chưa tách riêng hiệu quả từng tính năng. packed_pct tính tất cả túi kín, hai cột blocked tính tỷ lệ chuyến bị từ chối vì thiếu chỗ. walk_s dùng đường thẳng, wait_s là thời gian còn lại tới đợt sau, zero_income_pct tính chuyến không có xu bán đồ. Mô hình bán hết đồ và giả định rủi ro theo số người. Chưa có dữ liệu hành vi mua hoặc khác biệt thiết bị. Giữ giá 1.400 và 2.000 xu để đối chiếu.

`lune run tests/windows.luau` thử riêng đồng hồ lõi 30/5 và 10/3 phút, lệnh đến sát giờ đóng và hết hạn. Trong khoảng sau phút 0 tới hết phút 60 có 2 hoặc 6 lần mở, LC79 vẫn xuất hiện 2 lần và thời tiết 1 lần. Với 8 người mới ở tuyến lõi, batch cho trung bình 0,464 pin giao mỗi đợt và 7.468 xu mỗi người mỗi đợt. Nếu các đợt độc lập và ai cũng kịp tham gia từ đầu, ước tính mỗi giờ lần lượt là 0,928 hoặc 2,784 pin cả nhóm và 14.936 hoặc 44.808 xu mỗi người. Đây là phép nhân theo tần suất, chưa mô phỏng người vào muộn trong số liệu thu nhập. Chưa đổi lịch thật. Chờ mục 18 trước khi thử trong game.
