# #66 / #53 · Thử nhịp nâng cấp Ngoài

Pmy · Mô phỏng, chờ Phát duyệt. Base main `224ed0588ef919328337d03a754dd8773ccdbee8`. Không thay runtime, tài sản, lịch, giá hoặc phần thưởng.

## Quyết định đề xuất

Ưu tiên **A để thử tiếp có kiểm soát**, giữ nguyên bản đang chạy. Mục tiêu chính là thu hẹp chênh xu/người và rút ngắn chờ trong phòng đông mà không đẩy nhanh phòng 4. Cả hai phương án đều chưa đạt đồng thời hai mốc trung vị 8–12 và 12–18 phút cho phòng 12.

- **A** chỉ rút hồi rương Ngoài thường từ 150 xuống 105 giây nếu bị vét trước phút 15 ở phòng cố định 8/12 người. Không hồi rương chưa hết, không tạo bản riêng. Không áp dụng cho rương đỏ. Biến đổi duy nhất nằm ở resetAt của rương mock.
- **B** chỉ đổi tối đa hai hợp đồng tự động chưa tiến triển loại dùng đồ hoặc tiếp tế sang mục tiêu nhặt 2 món hạng 2+ qua chooseContract sẵn có. Kiểm tra lúc xuất phát trước phút 15 khi chưa mua túi. Không tăng mức thưởng. Đây là mô hình người chơi chọn mục tiêu, không đề nghị tự đổi hợp đồng của họ.
- **base** giữ hợp đồng tự động ngay cả khi mục tiêu không khớp tuyến. Vì không đi tiếp tế hoặc dùng đồ, hợp đồng loại đó sẽ ngừng tiến triển. So sánh đo đúng giả định hành vi này.

## Kiểm tra mốc cũ

`lune run tests/economy.luau 8311 250 --packaged` trả đúng 2.412 / 1.699 / 1.071 xu mỗi chuyến Ngoài cho 4 / 8 / 12 người. Với 12 người, 21,10 và 30,54 phút là kỳ vọng tính riêng từng món bằng waitFor với chu kỳ 300 giây. Không dùng các con số đó làm phân vị. Bài dưới giữ hồ sơ, tiền, túi, hợp đồng và thế giới chung xuyên suốt một giờ. Đây cũng là khác biệt với #59 và #69.

## Quy tắc đo

- Lune 0.11.2, seed 8311. 100 phòng mỗi tổ hợp, 400/800/1.200 hồ sơ mỗi dòng. Tổng 14.400 lượt hồ sơ, ghép cùng số lần chạy, nhà, nhóm và cỡ phòng qua ba phương án. Vị trí nhà xoay vòng. Dòng ngẫu nhiên độc lập theo thế hệ từng rương, hợp đồng từng người và sự cố từng chuyến. Các cá nhân cùng phòng có tương quan.
- Cả hai nhóm xuất phát với 0 xu, dao găm và 30 ô. new giả định chưa quen, không tự xếp, thêm 6 giây mỗi điểm và lúc về. old giả định quen thao tác, tự xếp, 2 giây. Không so với tài khoản đã mua kiếm. Đi thẳng 16 stud/s từ quầy kho qua 4 rương gần nhất trong 16 rương chính theo thứ tự tham lam. Không mô phỏng đường vật lý, chạy nhanh hay đổi tuyến. Xuất phát đầu lệch 0–4 giây.
- Tại nhà, nếu dưới hai điểm dự kiến còn đồ thì chờ tới mốc có thể đủ hai, kiểm tra lại khi thức dậy. Cộng chính các đoạn chờ này, cắt ở giây 3600. Không cộng di chuyển, thao tác, soi hoặc phần giờ còn lại giả định. Tới rương sau đối thủ có thể hụt. Soi hết mới lootAll, dừng nếu không xếp vừa, xác minh seq và không nhận lại khi phát lại lệnh. Giữ rương đỏ phút 30, do đó đuôi trên thu nhập 60 phút có thể rất lớn.
- Theo giả định economy, mỗi chuyến có tối đa một lần xô xác suất 1 − 0,9^(n−1) trước bán. Chỉ ghi mất khi Loot.jostle làm rơi thật, không nhặt lại. Encounter ngoài vùng dùng xô, không gây sát thương. Cột chết bằng 0 theo thiết kế tuyến, không phải ước lượng tử vong toàn game. Không có combat Trong/Lõi, sửa chữa hay khai thác tiếp tế.
- Bán từng món khi về, không gửi kho. Kiểm tiền bán + giá rơi bằng giá trong túi trước xô. Xu ròng là tiền bán sau mất đồ + hợp đồng, trước mua sắm. Xu mỗi chuyến chia theo tất cả chuyến đã về kể cả 0 xu. Phân phối thu nhập ghi số xu thực nhận trước giây 1800/3600 gồm hợp đồng đang đi, không quy đổi đồ chưa bán. Số dư cuối + chi phí đã mua phải bằng thu nhập.
- Mua kiếm 4.500 trước, sau đó túi cấp 2 giá 6.500. Đủ tiền túi luôn dành riêng tiền kiếm nếu chưa mua. Mua qua Loot.manage tại lần về đủ tiền, không thêm thời gian đi từ quầy bán sang nâng cấp. Không đếm thiếu tiền là giao dịch. Phân vị lấy hạng làm tròn lên trên toàn bộ mẫu. Chưa mua lúc hết giờ xếp sau người đã mua. Dấu — nghĩa là chưa đủ tỷ lệ đạt để đo, không loại người chưa đạt.

## Số đo

Thời gian mua và đủ tiền tính bằng phút từ đầu phiên. Hai cột “Chưa” đếm hồ sơ chưa mua mỗi món sau 60 phút. Mở, về và chờ ghi p50/p90. Lượt là bình quân mỗi hồ sơ. Kín là dùng hết ô trước xô, kẹt là có món không vừa khi nhặt. Hai tỷ lệ có thể chồng nhau. Rơi là tỷ lệ chuyến bị mất món. Mất/lượt tính cả chuyến không rơi.

| Phòng | Nhóm | PA | Kiếm p50/p90 | Chưa | Túi p50/p90 | Chưa | 30′ p10/50/90 | 60′ p10/50/90 |
|---:|---|---|---:|---:|---:|---:|---:|---:|
| 4 | new | base | 4.4/7.3 | 0 | 11.1/16.7 | 0 | 19082/28169/36243 | 37871/58763/220778 |
| 4 | new | A | 4.4/7.3 | 0 | 11.1/16.7 | 0 | 19082/28169/36243 | 37871/58763/220778 |
| 4 | new | B | 4.3/7.0 | 0 | 9.1/13.4 | 0 | 21955/31010/39635 | 40039/61369/224966 |
| 4 | old | base | 4.0/6.8 | 0 | 9.9/17.7 | 0 | 19454/30984/39221 | 37774/63298/221137 |
| 4 | old | A | 4.0/6.8 | 0 | 9.9/17.7 | 0 | 19454/30984/39221 | 37774/63298/221137 |
| 4 | old | B | 3.9/6.5 | 0 | 8.2/13.0 | 0 | 22210/33877/42608 | 40229/66273/228726 |
| 8 | new | base | 7.1/12.9 | 31 | 18.3/32.6 | 35 | 10439/19555/27100 | 20307/38539/55692 |
| 8 | new | A | 5.6/11.5 | 30 | 13.8/26.1 | 32 | 12975/21389/29499 | 22304/39256/60554 |
| 8 | new | B | 4.4/10.0 | 31 | 12.9/26.9 | 34 | 12239/22350/30072 | 23027/41293/59066 |
| 8 | old | base | 6.6/12.2 | 31 | 15.2/34.1 | 35 | 9719/19980/28349 | 20376/39959/60349 |
| 8 | old | A | 5.2/10.9 | 32 | 11.4/28.0 | 35 | 11473/23565/32123 | 19925/43626/65770 |
| 8 | old | B | 4.0/9.4 | 31 | 12.3/28.5 | 34 | 12054/22810/30599 | 22186/42652/64150 |
| 12 | new | base | 10.0/29.7 | 100 | 26.9/— | 162 | 4439/12634/21782 | 8974/22991/41279 |
| 12 | new | A | 7.8/20.8 | 100 | 20.8/— | 132 | 6135/14293/23768 | 10536/24243/44779 |
| 12 | new | B | 9.7/18.3 | 100 | 23.9/— | 124 | 6142/14163/24519 | 10574/24887/44262 |
| 12 | old | base | 9.4/28.5 | 99 | 28.6/— | 139 | 4798/12113/21836 | 9769/24711/42603 |
| 12 | old | A | 7.2/22.5 | 100 | 22.6/58.8 | 120 | 5834/13412/25810 | 10951/25052/47836 |
| 12 | old | B | 9.1/17.6 | 99 | 23.0/53.6 | 111 | 6914/13913/24340 | 12224/26571/45485 |

| Phòng | Nhóm | PA | Mở (s) | Về (phút) | Lượt | Ròng/lượt | Chờ (phút) | Kín % | Kẹt % | Rơi % | Mất/lượt | Chết |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 4 | new | base | 16/18 | 1.4/1.6 | 26.3 | 3158 | 24.0/30.5 | 6.02 | 19.61 | 26.6 | 61 | 0 |
| 4 | new | A | 16/18 | 1.4/1.6 | 26.3 | 3158 | 24.0/30.5 | 6.02 | 19.61 | 26.6 | 61 | 0 |
| 4 | new | B | 16/18 | 1.4/1.6 | 25.9 | 3322 | 24.2/30.6 | 6.09 | 19.75 | 26.6 | 61 | 0 |
| 4 | old | base | 12/14 | 1.1/1.3 | 26.4 | 3281 | 33.1/36.7 | 15.17 | 18.98 | 26.5 | 60 | 0 |
| 4 | old | A | 12/14 | 1.1/1.3 | 26.4 | 3281 | 33.1/36.7 | 15.17 | 18.98 | 26.5 | 60 | 0 |
| 4 | old | B | 12/14 | 1.1/1.3 | 26.0 | 3440 | 33.3/36.7 | 15.71 | 19.56 | 26.5 | 60 | 0 |
| 8 | new | base | 15/18 | 1.4/1.5 | 21.2 | 2507 | 30.5/33.0 | 0.84 | 4.37 | 50.1 | 109 | 0 |
| 8 | new | A | 15/18 | 1.4/1.5 | 26.0 | 2058 | 26.5/29.7 | 0.91 | 4.04 | 49.0 | 181 | 0 |
| 8 | new | B | 15/18 | 1.4/1.5 | 21.2 | 2613 | 30.4/33.0 | 0.81 | 4.00 | 50.0 | 124 | 0 |
| 8 | old | base | 11/14 | 1.1/1.2 | 22.1 | 2490 | 36.5/39.2 | 2.22 | 2.39 | 50.0 | 127 | 0 |
| 8 | old | A | 11/14 | 1.1/1.2 | 24.1 | 2438 | 34.3/37.4 | 2.17 | 2.29 | 50.1 | 109 | 0 |
| 8 | old | B | 11/14 | 1.1/1.2 | 22.1 | 2612 | 36.5/39.2 | 2.02 | 2.22 | 50.0 | 127 | 0 |
| 12 | new | base | 15/18 | 1.3/1.5 | 21.0 | 1529 | 31.7/34.6 | 0.04 | 0.44 | 62.0 | 279 | 0 |
| 12 | new | A | 15/18 | 1.3/1.5 | 23.5 | 1448 | 28.4/31.7 | 0.03 | 0.38 | 62.1 | 254 | 0 |
| 12 | new | B | 15/18 | 1.3/1.5 | 21.0 | 1633 | 31.7/34.6 | 0.03 | 0.34 | 62.0 | 278 | 0 |
| 12 | old | base | 11/14 | 1.0/1.1 | 22.0 | 1520 | 37.9/40.3 | 0.11 | 0.09 | 62.1 | 262 | 0 |
| 12 | old | A | 11/14 | 1.0/1.1 | 24.0 | 1466 | 36.1/38.6 | 0.09 | 0.06 | 62.6 | 268 | 0 |
| 12 | old | B | 11/14 | 1.0/1.1 | 22.0 | 1621 | 37.9/40.3 | 0.08 | 0.07 | 62.1 | 262 | 0 |

| Phòng | Nhóm | PA | Đủ kiếm p50/p90 | Đủ túi p50/p90 | Lượt 0 xu | Tổng lượt | 0 xu % |
|---:|---|---|---:|---:|---:|---:|---:|
| 4 | new | base | 4.4/7.3 | 11.1/16.7 | 111 | 10507 | 1.1 |
| 4 | new | A | 4.4/7.3 | 11.1/16.7 | 111 | 10507 | 1.1 |
| 4 | new | B | 4.0/6.0 | 8.9/13.2 | 115 | 10379 | 1.1 |
| 4 | old | base | 4.0/6.8 | 9.9/17.7 | 80 | 10541 | 0.8 |
| 4 | old | A | 4.0/6.8 | 9.9/17.7 | 80 | 10541 | 0.8 |
| 4 | old | B | 3.8/5.8 | 8.1/13.0 | 74 | 10385 | 0.7 |
| 8 | new | base | 7.1/12.9 | 18.3/32.6 | 820 | 16927 | 4.8 |
| 8 | new | A | 5.6/10.6 | 13.8/26.1 | 1363 | 20810 | 6.5 |
| 8 | new | B | 4.4/9.9 | 12.9/26.9 | 824 | 16936 | 4.9 |
| 8 | old | base | 6.6/12.2 | 15.2/34.1 | 865 | 17679 | 4.9 |
| 8 | old | A | 5.2/10.2 | 11.4/28.0 | 877 | 19294 | 4.5 |
| 8 | old | B | 4.0/9.4 | 12.2/28.5 | 842 | 17651 | 4.8 |
| 12 | new | base | 10.0/29.7 | 26.9/— | 2547 | 25200 | 10.1 |
| 12 | new | A | 7.8/20.8 | 20.8/— | 2793 | 28251 | 9.9 |
| 12 | new | B | 8.8/18.3 | 23.9/— | 2538 | 25200 | 10.1 |
| 12 | old | base | 9.4/28.5 | 28.6/— | 2642 | 26400 | 10.0 |
| 12 | old | A | 7.2/22.5 | 22.6/58.8 | 2668 | 28802 | 9.3 |
| 12 | old | B | 8.5/17.6 | 23.0/53.6 | 2632 | 26400 | 10.0 |

## Vì sao đề xuất A

- 12 người mới, A đưa chờ p50 cả giờ từ 31,7 xuống 28,4 phút, mua kiếm từ 10,0 xuống 7,8 và túi từ 26,9 xuống 20,8. Kiếm hơi sớm và túi vẫn muộn. 132/1.200 chưa mua được túi nên p90 vượt cửa sổ đo. Với người cũ p50 túi giảm từ 28,6 xuống 22,6. Phòng 4 không đổi.
- Chênh p50 xu/người sau 60 phút giữa phòng 4 và 12 ở nhóm mới lần lượt là 35.772 / 34.520 / 36.482 xu (base/A/B), nhóm cũ 38.587 / 38.246 / 39.702. Chênh trung bình cũng cùng chiều, nhóm mới 50.840 / 48.858 / 51.908 và nhóm cũ 53.020 / 51.273 / 53.659. Chênh vẫn rất lớn. Riêng xu/chuyến nhóm mới, A làm khoảng cách xấu hơn từ 1.629 lên 1.710 vì tăng số chuyến, nên không kết luận mọi thước đo công bằng đều cải thiện.
- B tốt hơn A ở đuôi chậm. 12 người mới còn 124 chưa mua túi, p90 kiếm 18,3 phút. 259 người đủ tiền kiếm trước khi trở về mua, p50 đủ 8,8 so với mua 9,7. Tuy nhiên B không cắt chờ và phòng 4 cũng được lợi. Chưa ghép A+B hoặc tăng thưởng.
- Rủi ro A ở phòng 8 mới là tỷ lệ chuyến 0 xu tăng 4,8% → 6,5%. Cần Phát duyệt thử tiếp, chốt cách xử lý người rời/vào quanh ngưỡng 8 và kiểm tra lợi dụng đổi server trước khi xét runtime. Không dùng số liệu này suy ra D1.

## Tín hiệu cần Phụng đối chiếu trong #26

Tuyến cố định, 12 người mới, cả 100/100 hồ sơ nhà A chưa mua kiếm sau 60 phút ở cả ba phương án. Base còn 46/100 nhà J chưa mua túi. Không quy lỗi map từ mô hình đường thẳng. Chạy thêm 20 lượt nhóm cùng seed, lệch 0–4 giây ở mỗi lần xuất phát lại. Ở nhà A mới, số chưa mua kiếm base/A/B từ 20/20 mỗi phương án thành 19/19/18 trên 20. P50 túi phòng 12 mới của mẫu 20 lượt từ 27,0 / 23,4 / 24,0 thành 32,6 / 24,7 / 24,3 phút. Kết quả nhạy với tranh cùng rương. Nên kiểm tra A và J trước, ghi người đến trước, người lấy được, đường vòng, chuyến không thu xu và điểm rời cuộc chơi. Không đổi map.

## Bàn giao hợp đồng hiện hành cho Ptpt và Hoàng

Giữ nguyên phiên bản theo SHA 224ed05, không thêm trường version hoặc remote. Server là nguồn thật. Xem [R1](R1.md), [R2](R2.md), [R3](R3.md).

- tripSummary dùng id và revision. Fixture tests/tripSummary.luau gồm success, partial, full, empty, loss, sai nhà và replay. Lệnh sai không tạo receipt mới. Không thêm trạng thái failed giả.
- upgrades dùng seq của state, không có revision riêng. tests/progression.luau giữ giá server, thử thiếu 1 xu, đúng tiền và gửi lặp. Client chỉ gửi ý định mua.
- supplyEvent dùng id + phase upcoming/active/expired, startsAt/endsAt theo giờ server. tests/supplyEvents.luau thử 565/600/720 và 3565/3600/3900, đồng bộ trước dọn, vào muộn, hai người, hết từng khu. Không hiển thị khu trước khi có hàng hoặc sau khi hết. Khi notify=false vẫn đọc đồng hồ, không phát lại thông báo.
- R3 hiện có cơ hội đầu ở phút 10, kiện thường sống 2 phút nên còn 8 phút nghỉ trước lần kế. Đợt thời tiết kéo dài 5 phút khiến nghỉ sau đó chỉ 5 phút. Sau duyệt phương án kinh tế, có thể đối chiếu lịch giả định 8/21/34/47/60 phút với 10/20/30/40/50/60, giữ phút 60 cho thời tiết, không chồng kiện. Chưa chạy thử lịch mới hoặc thay timing.

## Tái hiện và kiểm tra

Từ gốc repo, Lune 0.11.2, Python 3.12. Tất cả dữ liệu thử trong bộ nhớ hoặc CSV tạm, không dùng DataStore thật.

```sh
python3 tests/test_pace.py
lune run tests/pace.luau 8311 100 /tmp/pace.csv --packaged
python3 tests/pace_report.py /tmp/pace.csv
lune run tests/pace.luau 8311 20 /tmp/jitter.csv --packaged --jitter
lune run tests/economy.luau 8311 250 --packaged
```

- PASS exit 0 cả năm lệnh. 332.410 chuyến hoàn tất. CSV chính SHA256 `bedfe54ecec386dfaf5dfea9cfb51f2f57352e17d5c51fb662bc3f9d812bb17e`. Đối chiếu 14.400 dòng khớp toàn bộ cột chung trước và sau thêm mốc đủ tiền và chuyến 0 xu. Kiểm tra mẫu ghép, hạng khi chưa đủ người đạt và chạy lặp. Dữ liệu thô không commit.
- PASS exit 0 trên place duyệt cho `python3 tests/test_ui_contract.py`, `python3 scripts/check_ui_contract.py --place LastCore.rbxlx`, 29/29 Source, SHA256 `27f58a169ec80ea07a1366487b88faf806b05b1ea375b1f189534d18b9e517d7`. Từng lệnh `lune run tests/<suite>.luau --packaged` exit 0 với progression, inventory, supplyEvents, supplyAccess, contractChoice, persistence, lootAll, p0Handoff, tripSummary, journey. PASS Luau 0.751 compile và git diff --check.
- FAIL exit 1 trên file gốc cho `python3 scripts/build.py --check` và `bash scripts/check.sh` tại bước build. Linux dựng lại có 5 số thực khác, chênh tối đa 2,665 × 10⁻¹⁵. Trên bản sao cách ly đã có ExtraItemArt, chạy `python3 scripts/build.py` rồi `bash scripts/check.sh` PASS exit 0, Source 29/29, SHA256 tạm `37d4e0f95e2167cfae13279049cfc05124bb0c0ca4a15b5cb63591ed13847a42`. Không đổi place gốc hoặc đưa bản tạm làm chuẩn.
- BLOCKED cho xác nhận Studio, thiết bị, người chơi thật, DataStore cách ly và tích hợp. Astra và Phụng kiểm tra sau khi Phát duyệt. Không cấp quyền áp dụng runtime qua báo cáo này.

## Bổ sung ngày 27/12 · Lựa chọn ở kiện R3 phút 10

Theo cập nhật #66, `lune run tests/paceSupply.luau 8311 100 --packaged` PASS exit 0 và `python3 tests/test_pace.py` PASS 4/4. 100 cặp mỗi dòng, mỗi cặp đảo vai hai nửa phòng trên cùng điểm xuất phát và kiện. Tất cả thử đi, không dự đoán tỷ lệ người chơi chọn tham gia. Bắt đầu từ một trong 16 rương khi khu vực đã công khai, lệch 0–4 giây, đi thẳng 16 stud/s. Nhóm cất vòng qua kho + 4 giây. Túi mô phỏng đã mang 1 hoặc 29 món 1×1 không có thưởng gửi. Dùng Loot.supplyDrop/openDrop và manage trên đồ dùng chung. Soi xong mới nhặt tất cả, chặn replay. Không cộng kết quả này vào bảng thu nhập.

| Phòng | Ô đã dùng | Lượt mở khi còn hàng / lượt đi | Món đi ngay | Món cất trước | Còn |
|---:|---:|---:|---:|---:|---:|
| 4 | 1 | 309/800 | 585 | 15 | 0 |
| 4 | 29 | 637/800 | 152 | 448 | 0 |
| 8 | 1 | 415/1600 | 582 | 18 | 0 |
| 8 | 29 | 1100/1600 | 149 | 451 | 0 |
| 12 | 1 | 510/2400 | 576 | 24 | 0 |
| 12 | 29 | 1484/2400 | 151 | 449 | 0 |

12 người, túi thoáng thì nhóm đi ngay lấy 96% số món. Khi còn 1 ô, nhóm cất trước lấy 74,8%. Đây là tỷ trọng món trong hai tình huống cực trị, không phải xác suất thắng cá nhân. Không suy ra thời gian di chuyển thật từ đường thẳng. Hết hạn giây 720 và vào muộn kiểm riêng qua supplyEvents và supplyAccess. Giữ mốc 10 phút và lựa chọn tự nguyện. Không đổi lịch, contract hay CTA. Trong bảng kinh tế, chờ điều kiện mở Trong/Lõi bằng 0 vì chỉ đi Ngoài. Chờ ghi nhận chỉ là hồi rương để đủ hai điểm, không áp chu kỳ 300 giây hay giả định chờ Lõi.
