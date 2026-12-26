# LastCore · Checklist gameplay

**Bắt đầu với 01–06 trên bản dựng mới nhất từ main.** Chạy 2 máy khách trước, kiểm tra lưu ở môi trường riêng, ghi bằng chứng rồi quyết định phát hành ở 07. Song song, nhóm cân bằng có thể đo 25–26 và nhóm UI kiểm tra 09, 11, 17, 35.

Giữ mã và ưu tiên trong LastCore-TODO.xlsx, trang Việc cần làm, hàng 9–51. Mỗi ô đánh dấu phần việc tiếp theo, kể cả khi mô phỏng đã qua. Không dùng trạng thái cũ để kết luận mã đã có trong main.

## Các bản đã kiểm tra

| Bản | Mã nguồn | Nhóm Lune đạt | Yêu cầu với 128 hồ sơ | Tệp xung đột nếu ghép trực tiếp vào main |
|---|---|---:|---:|---:|
| main | [f8921f2](https://github.com/minhphat67546-bit/Game-Roblox/commit/f8921f2b609aa22e4b3b6b65d951b30c39ef1796) | 17 | 20325 | — |
| [gameplay · PR #1](https://github.com/minhphat67546-bit/Game-Roblox/pull/1) | [73ea8a9](https://github.com/minhphat67546-bit/Game-Roblox/commit/73ea8a98b66277157eed7aff6d91a5449d22699d) | 15 | 20235 | 8 |
| [gameplay-p1 · PR #3](https://github.com/minhphat67546-bit/Game-Roblox/pull/3) | [1b2e035](https://github.com/minhphat67546-bit/Game-Roblox/commit/1b2e035c73917ac3db16b45b3e2eb20dfb1b5fcf) | 18 | 19614 | 18 |
| [gameplay-p2 · PR #4](https://github.com/minhphat67546-bit/Game-Roblox/pull/4) | [f4fab09](https://github.com/minhphat67546-bit/Game-Roblox/commit/f4fab09f52bc53f4959ce61e8a04c8ff5936a076) | 19 | 19614 | 20 |
| [gameplay-p3 · PR #12](https://github.com/minhphat67546-bit/Game-Roblox/pull/12) | [0de26cb](https://github.com/minhphat67546-bit/Game-Roblox/commit/0de26cbb18ec244e53f7f1383acdc14e3407acee) | 22 | 19614 | 20 |
| [feature/outer-trails-training · PR #13](https://github.com/minhphat67546-bit/Game-Roblox/pull/13) | [1b1f045](https://github.com/minhphat67546-bit/Game-Roblox/commit/1b1f0459bb10f5a3e3ac17e2bac23ca2c8ca9da7) | 18 | 20325 | 0 |
| ui-local | f8921f2 + thay đổi cục bộ | 17 | 20325 | — |

Mỗi bản đã qua kiểm tra bản dựng, biên dịch và phân tích ba tệp theo scripts/check.sh. Bài thử bổ sung dùng seed 8311. Số nhóm có phần lặp giữa các nhánh. Xung đột tính bằng git merge-tree với main f8921f2, không phải trạng thái của PR so với nhánh đích riêng. Nhật ký chi tiết nằm trong thư mục evidence của gói bàn giao.

## Thứ tự tích hợp đề xuất

1. Giữ nền main với quầy riêng, dao găm, độ bền, tình trạng đồ, chạy nhanh, trượt và camera. Các sửa lỗi chọn lọc của PR #1 đã vào qua #8. Không nhập lại toàn bộ #1 hoặc chép đè tệp game.
2. Tách các thay đổi P1 về nhặt đồ và bảo vệ căn cứ. Ghép từng phần vào mã máy chủ và dùng UI hiện tại làm nền. Kiểm tra lại từng bước trước khi thêm nhiệm vụ P2 và robot P3. Dựng lại LastCore.rbxlx từ mã nguồn.
3. PR #12 dùng hồ sơ thử LastCore_Playtest_P3_01. Chưa có kiểm chứng chuyển đổi sang LastCore_Player_04. Không đổi kho dữ liệu chính. UI-12 cục bộ đã triển khai riêng phần biển thành tích theo quy ước P3.
4. PR #13 có thể ghép sạch về mặt Git trên f8921f2. Đo kinh tế riêng trước khi chọn giá hoặc mở rộng bản đồ. Các mục 39–40 có bản thử P2 nhưng vẫn chờ quyết định theo [đề xuất #2](https://github.com/minhphat67546-bit/Game-Roblox/pull/2).

## Hai kết quả cần lưu ý

- **Mảnh pin** · Hai lần lấy cùng Outer_01 trong cùng đợt vẫn là 1. Sau khi qua giây 300, lấy lại ở Outer_01 hoặc đổi sang Outer_02 đều lên 2 và mở được Inner_01. Đã sửa hướng dẫn cục bộ và thêm kiểm tra ở journey và ui.
- **Cân bằng** · Mô phỏng Outer, 8 người, bộ đồ mới, seed 8311, 250 lượt. Main thu ròng trung bình 8.443 xu, tỷ lệ đủ tiền mua cả kiếm và ba lô trong một chuyến 100%. P1 là 5.137 xu và 0,3%. PR #13 là 2.524 xu và 0%. Giá hai món trên main là 1.400 và 2.000 xu, trên hai bản thử là 4.500 và 6.500 xu. Kịch bản có nhiều biến thay đổi và không đo hành vi người thật.

## Phiếu kiểm tra

Ghi người phụ trách, mã bản dựng, máy thử, bước tái hiện, mong đợi, kết quả thực tế và ảnh hoặc nhật ký cho từng mục. Gặp lỗi thì bỏ đánh dấu và ghi cách thử lại.

## P0 · Ổn định trước phát hành

- [ ] **01 · Studio 2 máy khách** — Dùng bản dựng từ main mới nhất. Ghi lại tài khoản thử, căn cứ và đường đi của cả hai người. Xác nhận từng người mở được rương riêng, ba lô, Index và đóng bảng khi PlayerList dài.
  _journey, ui · còn thiếu Studio nhiều người._

- [ ] **02 · Pin lõi** — Trong lúc soi Core_01, nhặt pin rơi rồi thử lấy pin trong rương bằng kéo và nhặt nhanh. Người thứ hai vẫn lấy được pin còn lại, người thứ nhất chỉ giao được một lần.
  _journey · mô phỏng đạt._

- [ ] **03 · Quầy nhà** — Đi vòng ngoài → phòng máy → lõi → quầy nhà. Kiểm tra từ xa, nhầm nhà, kho đầy và kho vừa một món. Đối chiếu đồ chưa gửi và số pin giao.
  _journey, hour · mô phỏng đạt._

- [ ] **04 · Chết và đồ rơi** — Hai người tranh một túi, chết trong và ngoài lõi, thoát lúc giữ pin. Kiểm lại sau hồi sinh và tại mốc 120 giây. Không có hai bản cùng món.
  _journey, persistence · mô phỏng đạt._

- [ ] **05 · Hồ sơ** — Trên bản thử riêng với kho dữ liệu tách biệt, vào lại sau bán, sửa kiếm, mất đồ và rớt kết nối. So sánh số xu, đồ khóa, tình trạng, độ bền và Index. Không ghi vào dữ liệu thật.
  _persistence, inventory · chưa thử DataStore thật._

- [ ] **06 · LC79 và sự kiện** — Vào muộn, lấy một phần tiếp tế. Kiểm tra 30, 35, 60 phút, đồ hết hạn và dọn kiện. Ghi riêng thời gian thật và tua giờ.
  _hour, timeline · mô phỏng đạt._

- [ ] **07 · Quyết định phát hành** — Đính kèm kết quả 01–06, mã commit, lỗi và cách tái hiện. Chạy lại bộ kiểm tra của bản ghép. Chỉ đề xuất phát hành sau khi các mục chặn đã đạt.
  _Chờ 01–06._

## P1 · Chuyến đầu và điều khiển

- [ ] **08 · Đo chuyến đầu** — Giữ số liệu mở rương, nhặt đồ, về quầy, phút 5 và 10 của P1. Đối chiếu từng mốc với video hoặc nhật ký của 5 người mới.
  _P1 · cần dữ liệu người thật._

- [ ] **09 · Chỉ dẫn pin** — Đồng bộ câu nhắc với 1 mảnh mỗi rương mỗi đợt, sau đó phân biệt mở phòng máy với rủi ro PvP. Thử 0/2, 1/2, 2/2 và khi giao.
  _UI cục bộ đã sửa lời nhắc · còn thử PvP._

- [ ] **10 · Chỉ đường** — Kiểm tra cả 8 điểm xuất phát. Ghim đồ phải ưu tiên đúng rương và bỏ ghim phải trả về chỉ dẫn chuyến đầu.
  _main có chỉ đường · ui._

- [ ] **11 · Nhặt món** — Vừa nhận mảnh thì đổi mục tiêu. Thử lại rương cũ sau 300 giây, xác nhận mảnh thứ hai và mở phòng máy.
  _journey, ui cục bộ đạt · còn thử cảm ứng._

- [ ] **12 · Đèn căn cứ** — Chuyển riêng sự kiện gửi đồ lần đầu. Kiểm tra chỉ bật một lần và vẫn sáng sau khi đổi căn cứ.
  _P1 và P3 · chưa ghép._

- [ ] **13 · Tự xếp** — So sánh hồ sơ mới và cũ, giữ tùy chọn người cũ, thử hoàn tác sau khi túi kẹt. Không tự thay mặc định trước khi đo.
  _main có tùy chọn · P1 có thử nghiệm._

- [ ] **14 · Nhặt tất cả** — Ghép xử lý máy chủ cho đồ đã soi. Kiểm tra túi đầy, rương chung, yêu cầu lặp, đồ khóa và giá theo tình trạng.
  _P1 · chưa ghép._

- [ ] **15 · Về căn cứ** — Thử chỉ đường về đúng quầy khi túi kẹt hoặc mang pin. Giữ vùng trống cho PlayerList và nút di chuyển.
  _P1 · kiểm tra RouteChoice riêng._

- [ ] **16 · Vùng an toàn** — Kiểm tra hai phía ranh giới lúc hồi sinh và tại quầy. Đối chiếu va chạm, chạy, trượt và thông báo rủi ro.
  _P1 · cần ghép với di chuyển trên main._

- [ ] **17 · Điện thoại** — Thử máy thật ngang hai chiều, thao tác kéo khi xoay, đóng Index ở bốn góc, mở túi lúc chạy và ghi mức mượt.
  _Studio mô phỏng một phần._

- [ ] **18 · 5 người mới** — Không hướng dẫn trước. Ghi từng người có mở rương trong 60 giây và về đúng quầy với đồ trong 300 giây. Mục tiêu đề xuất là cùng 4/5 người đạt cả hai.
  _Chờ nhóm chơi thử._

## P2 · Nhịp chơi và kinh tế

- [ ] **19 · Nhịp chơi** — Đo tần suất tự tìm thấy Lumi và hoạt động lặp sau 5 phút. Ghi lúc người chơi bỏ dở.
  _P3 · mô phỏng có kịch bản._

- [ ] **20 · Cửa sổ lõi** — So sánh 30/5 và 10/3 phút trong bản thử, giữ các biến khác cố định. Đo lượt vào và giao pin.
  _P1 · không đổi lịch main._

- [ ] **21 · Làm mới rương** — Chỉ thử 3 phút nếu nhiều người quay lại rương trống ở mốc 5 phút. Ghi thu nhập và thời gian chờ.
  _Chờ 18._

- [ ] **22 · Thời tiết** — So sánh mốc 60 phút và 15–20 phút trong bản thử. Kiểm tra tổng phần thưởng mỗi giờ.
  _Chờ 18._

- [ ] **23 · Phân vùng** — Thử vòng trạm PR 13 với đường về nhà, vùng an toàn, độ dài tuyến và máy chạy bộ. Đo lại đường đi bộ trước khi bật thưởng.
  _PR 13 · circuit đạt._

- [ ] **24 · Vũ khí** — Thử đấm, kiếm, trượng, cung và dao găm khi chạy hoặc trượt. Đối chiếu tầm, độ bền, sửa chữa và che khuất.
  _main có hệ vũ khí · cần hai người._

- [x] **25 · Kinh tế** — Đã mô phỏng 3 tuyến với 2, 4, 8 người, đi bộ và chạy nhanh, tách kẹt hình dạng và thiếu ô.
  _[Kết quả và cách chạy lại](docs/Economy25.md) · seed 8311, 250 lượt mỗi cấu hình, so sánh main cũ, P1, PR 13 và bản hiện tại._

- [ ] **26 · Cửa hàng** — Chọn duy nhất một bộ giá thử. Tính cả tình trạng vật phẩm và phí sửa. Đo số chuyến đến kiếm đầu tiên và ba lô cấp 2.
  _Dùng số liệu mục 25 làm mốc, tránh giảm giá hai lần._

- [ ] **27 · Chốt nhịp chơi** — So sánh chuyến đầu, phút 5 và lần quay lại. Ghi lựa chọn giữ hoặc bỏ từng điều chỉnh và dữ liệu đi kèm.
  _Chờ 18, 25, 26._

## P3 · Nhiệm vụ, Lumi và căn cứ

- [ ] **28 · Giao pin** — Tách danh hiệu giao pin khỏi danh hiệu Index. Kiểm tra 1, 5, 15 lần giao và vào lại.
  _P2 · chưa ghép._

- [ ] **29 · Nhiệm vụ đầu** — Dùng LC49 đúng nguồn. Thử món đã khóa, đã rơi, sai ngày và gửi hai lần. Chỉ trả thưởng một lần.
  _P2 · retention._

- [ ] **30 · Tám khu** — Kiểm tra từng nguồn đồ và tổng thưởng. Qua 07 giờ Việt Nam làm mới đúng ngày, không trả lại thưởng hôm trước.
  _P2 · retention._

- [ ] **31 · Cứu Lumi** — Thử ba lô đầy, cứu một lần, đặt tên và ẩn hiện. Kiểm tra góc nhìn thứ nhất với camera trên main.
  _P3 · robot._

- [ ] **32 · Tiêu hao** — Thử Băng cuộn, Pin plasma, Cầu dao và Cảm biến. Không dùng đồ khóa, kiểm tra món đã dùng không bán hay nộp lại được.
  _P3 · robot._

- [ ] **33 · Nâng robot** — Thử radar và tay gắp. Không hiện đồ chưa soi, không nhặt ngoài tầm, không trừ vật liệu hai lần.
  _P3 · robot._

- [ ] **34 · Căn cứ** — Kiểm tra đèn, bàn, bệ và kệ theo cấp, quyền chủ và trạng thái khi chuyển nhà.
  _P3 · chưa ghép._

- [ ] **35 · Trưng bày** — Dùng cùng Gallery_A…H cho UI-12. Khách chỉ thấy bậc 0–4, chủ rời thì xóa, chủ mới không nhận danh hiệu cũ. Thử hai máy khách thật.
  _UI cục bộ và P3 có cùng quy ước · tránh thêm bộ hiển thị thứ hai._

- [ ] **36 · Hợp tác** — Thử nhiệm vụ sửa nguồn có ba vai trò, quy định chia thưởng và trường hợp một người thoát.
  _Chờ 27._

- [ ] **37 · Boss** — Làm thử một đòn báo trước, điểm yếu và vai trò hỗ trợ. Đo cơ hội tránh đòn và đóng góp.
  _Chờ 36._

- [ ] **38 · Giữ chân** — Đo quay lại vì nhiệm vụ, thành tích và ngoại hình. So sánh với dữ liệu 08.
  _Chờ dữ liệu nhiều ngày._

## P4 · Tạm hoãn hoặc chờ quyết định

- [ ] **39 · Năng lượng chung** — Chốt có sử dụng cơ chế chung hay không. Nếu chọn, đối soát một pin hợp lệ cộng đúng một lần.
  _Đang hoãn theo kế hoạch · P2 đã có mẫu._

- [ ] **40 · Tàu sơ tán** — Thử hết chỗ, rời ghế, lên muộn, chết và chuyến trống. Chỉ tiêu năng lượng khi có chuyến hợp lệ.
  _Đang hoãn theo kế hoạch · P2 đã có mẫu._

- [ ] **41 · Kỹ năng** — Sau khi chốt cân bằng, thử một kỹ năng và đo ảnh hưởng trong PvP.
  _Tạm hoãn._

- [ ] **42 · Mặt Trăng** — Chỉ thử trọng lực thấp khi chuyến đầu ổn định. Xác nhận có thể quay về nguyên vẹn.
  _Tạm hoãn._

- [ ] **43 · Mở rộng** — Dùng dữ liệu bản thử Mặt Trăng để chọn khu tiếp theo.
  _Tạm hoãn._
