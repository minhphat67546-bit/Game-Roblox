# LastCore · Đánh giá dự án và thứ tự làm tiếp

Ngày 19/12/2026 · Bản thử tích hợp, chưa phát hành

**Đề xuất cho đợt thử kín:** Người chơi rời căn cứ, chọn mang thêm đồ hay quay về, rồi thấy căn cứ thay đổi nhờ chuyến đi. Sau lần gửi đầu, họ có lý do để đi tiếp ngay cả khi lõi đóng. Ưu tiên kiểm chứng quyết định đi chuyến thứ hai trước khi thêm boss, bản đồ mới hay nhánh nâng cấp khác.

## 1. Chơi thử theo ba chuyến

| Lúc chơi | Việc chính | Người chơi nhận được | Điều cần quan sát |
|---|---|---|---|
| Phút 0–1 | Theo mũi tên, mở rương, chờ soi, nhặt một món | Mảnh thứ nhất và đồ mang về | Có hiểu mảnh pin khác pin lõi không? |
| Phút 1–5 | Qua khu khác, lấy mảnh thứ hai, mở kho nhà và gửi | Đèn căn cứ sáng, đồ còn trong kho, phòng máy được mở khóa | Có tìm đúng kho, phân biệt gửi và bán không? |
| Phút 5–10 | Đi trạm, chọn hòm, mang cầu chì, bật nguồn hoặc về thẳng | Thưởng trạm, dấu mới và XP thể lực | Có chủ động đi chuyến hai? Có hiểu cách giúp người khác không? |
| Về sau | Chọn phòng máy, tranh pin lõi khi mở hoặc hoàn thành bộ sưu tập | Món hiếm, nâng cấp, thành tích | Người chơi có chấp nhận rủi ro khi đang mang đồ quý không? |

Máy chạy là hoạt động ngắn lúc chờ. Một người chỉ tập máy có thể đạt trần sau 825 giây tập, cần bắt đầu ít nhất 28 lượt. Giữ 10 cấp và trần 40 stud/giây. Đo tỷ lệ thời gian tập và thời gian đi tìm đồ. Nếu đa số người thử chọn đứng máy thay vì đi trạm, thử giới hạn XP tập liên tiếp, giữ XP từ khám phá. Chưa áp dụng giới hạn đó.

## 2. Các nhánh và quyết định tích hợp

| Nguồn | Tình trạng khi rà soát | Quyết định |
|---|---|---|
| [main tại f8921f2](https://github.com/minhphat67546-bit/Game-Roblox/commit/f8921f2b609aa22e4b3b6b65d951b30c39ef1796) | Vũ khí, giao dịch, độ bền, tình trạng, chạy, trượt, Bodycam, Index. [#8](https://github.com/minhphat67546-bit/Game-Roblox/pull/8) đã lấy phần sửa máy chủ của #1 | Dùng nền này. Không đưa toàn bộ [#1](https://github.com/minhphat67546-bit/Game-Roblox/pull/1) cũ đè lên giao diện mới |
| [#13](https://github.com/minhphat67546-bit/Game-Roblox/pull/13) và [#14](https://github.com/minhphat67546-bit/Game-Roblox/pull/14) | Cùng sửa file place. Một nhánh có 8 trạm, máy chạy và giá. Nhánh kia có rút/cất kiếm và đặc điểm 16 vật chứa | Đã kết hợp mã, dựng lại một file place. Nếu nhận bản này, không cần nhận hai file place riêng |
| [#3](https://github.com/minhphat67546-bit/Game-Roblox/pull/3) | Hướng dẫn chuyến đầu trên nền gameplay cũ | Đã chuyển có chọn lọc các thao tác nhặt, tự xếp, chỉ đường về nhà, đèn, vùng an toàn và mốc thử Studio. Không bật phân tích trực tuyến |
| [#2](https://github.com/minhphat67546-bit/Game-Roblox/pull/2) và [#4](https://github.com/minhphat67546-bit/Game-Roblox/pull/4) | Tài liệu thiết kế và bản thử có nhiệm vụ 8 khu, mốc giao pin, nạp chung, tàu sơ tán | Giữ để đối chiếu. Chuyển từng mô-đun sau khi thử bản này, ưu tiên một nhiệm vụ bệnh viện trước |
| [#12](https://github.com/minhphat67546-bit/Game-Roblox/pull/12) | Robot, nâng cấp và trang trí trên nhánh P2 với kho LastCore_Playtest_P3_01 | Tách khỏi bản tích hợp dùng LastCore_Player_04. Không chép đè lược đồ kho hoặc nạp hồ sơ thử vào game chính |

Không PR cũ nào bị đóng hay hợp nhất vào main trong lần rà soát. Bảng [giao diện](../UI-TODO.md) ghi 11/12, còn UI-12 về thành tích. [Kiếm và môi trường](../ROADMAP.md) ghi 43/67, gồm 26/31 và 17/36. Đây là ba danh sách có phần giao nhau. Không cộng tỷ lệ với 43 mục gameplay.

## 3. Những phần nên gộp, bỏ hoặc hoãn

Các dòng dưới đây là đề xuất để duyệt. Chưa xóa tính năng hoặc tài sản từ các nhánh cũ.

| Phần đang có hoặc thử riêng | Đề xuất | Giữ lại điều gì và vì sao |
|---|---|---|
| Sửa trạm ở rương của Lumi (#12) và sửa nguồn ngoài khơi | Bỏ nhiệm vụ sửa trạm tại rương khi đưa Lumi sang | Dùng cùng số lần sửa nguồn để mở màu Lumi. Người chơi có lý do rời nhà và không phải canh hai đồng hồ 5 phút |
| Robot chỉ đường, radar robot, mũi tên nhiệm vụ và ghim Index | Gộp về một đích trên HUD | Ghim có chủ đích và giao pin được ưu tiên. Lumi chỉ giải thích lúc kẹt. Radar về sau có thể tìm vật liệu cụ thể |
| Tay gắp robot, nhặt nhanh, Nhặt tất cả | Hoãn tay gắp tự nhặt | Giữ nhặt từng món cho người chọn đồ, nhặt hàng loạt cho món đã soi. Tự nhặt có thể lấy mất quyền quyết định dành ô cho món quý |
| Mẫu kiếm xem trước và giao dịch vũ khí | Chưa thêm quầy hay cây nâng kiếm thứ hai | Giữ sáu mẫu để xem. Ghi rõ mẫu nào chỉ để xem, mẫu nào đã mua được. Ưu tiên so chỉ số và xác nhận giá |
| Huy hiệu Index, trang trí robot, mốc giao pin | Dùng chung một kệ và một chức danh đang chọn | Giữ thành tích từng nguồn, tránh ba bảng cạnh nhau. Khách chỉ được xem |
| Đợt rương, trạm, lõi, thiên tai và tàu | Giữ rương 5 phút, lõi 5/30 và thiên tai 60 phút trong đợt thử này | Tàu nên là kết quả của giao pin chung, không thêm một đồng hồ bắt buộc mới |
| Boss, kỹ năng đánh mới, hành tinh, phòng bí mật, thêm hiệu ứng | Hoãn | Hoàn thiện đường đi, phản hồi chiến đấu và hiệu năng điện thoại trước. Giữ Bodycam tùy chọn và Giảm chuyển động |

## 4. Kiểm tra động lực và kinh tế

Mô phỏng [routes.luau](../tests/routes.luau) dùng 2.000 chuyến mỗi phương án, ba lô mới, tự xếp, soi xong hai rương, nhặt tất cả rồi bán đồ đã nhặt. Không tính thời gian di chuyển, tranh chấp, thưởng quét, đồ lưu sẵn hoặc thiên tai.

| Hai rương | Xu trung bình | Đủ hai mảnh | Có món không vừa | Mua được cả kiếm và nâng túi |
|---|---:|---:|---:|---:|
| Một tòa nhà | 1.800,8 | 0/2.000 | 15 | 0 |
| Hai khu trên đảo | 1.807,4 | 2.000/2.000 | 13 | 0 |
| Hai trạm ngoài khơi | 3.319,0 | 2.000/2.000 | 2 | 0 |

Đi hai khu trên đảo chỉ thêm khoảng 7 xu trong mẫu. Lý do đi xa ở đây là quyền vào phòng máy. Hai trạm trả nhiều hơn khoảng 84% tiền đồ so với hai khu. Cộng 360 xu nếu giao tín hiệu thành công thì trung bình khoảng 3.679 xu. Chưa đủ bằng chứng rằng người chơi thấy thời gian đi trạm xứng đáng. Nên đo xu mỗi phút và số lần tự chọn quay lại trạm trước khi tăng thưởng.

Bài [economy.luau](../tests/economy.luau) có giả định khác. Mỗi nhóm 8 người mới bật tự xếp đi tối đa 4 rương, dừng khi món kế tiếp không vừa và có thể bị va chạm. Trung bình ròng vòng ngoài 2.524 xu, phòng máy 3.710 xu và lõi 5.720 xu mỗi người mỗi chuyến. Tỷ lệ dừng vì không vừa ở vòng ngoài 94,5%, tỷ lệ kín hết ô 42,9%. Không suy diễn tỷ lệ bỏ chơi từ hai số này. Giữ Kiếm sao 4.500 xu và ba lô đầu 6.500 xu trong đợt thử. Số 11.357 xu trong đánh giá 0.12.2 dùng phiên bản cũ. Không dùng hai mô hình khác nhau để kết luận rằng một nút mới đã giảm tỷ lệ kẹt.

## 5. Theo dõi đủ 43 mục gameplay

Đối chiếu LastCore-TODO.xlsx, Danh-gia-gameplay.md, LastCore-QA.html và trạng thái từng PR. “Qua mô phỏng” không thay cho kiểm thử Roblox thật.

| Mục | Đã có | Còn làm theo thứ tự |
|---|---|---|
| 01–07 · P0 | Bản chung, kiểm tra pin, quầy, chết, rơi, lưu giả lập và LC79. HUD tránh vùng khuyết và danh sách người chơi trong mô phỏng | Thử một bản duy nhất trên hai tài khoản, đo cửa sổ 1.096 px và cả hai chiều ngang. Chặn phát hành nếu có đồ nhân đôi hoặc mất ngoài luật |
| 08–12 | Mốc Studio, hai khu riêng, chỉ rương, bật đèn bằng gửi đồ | Ghi đúng lần gửi, không tính chỉ mở kho. Kiểm tra có nhầm kho và quầy bán |
| 13–16 | Tự xếp cho người mới, giữ lựa chọn cũ, nhặt hàng loạt, về nhà, chặn va chạm hai chiều ở sân đáp và quầy | Quan sát khi món lớn không vừa, khi đồ quý đã khóa và khi ba lô đầy |
| 17–18 | Có bài mô phỏng giao diện và luồng gửi đầu | Thử điện thoại yếu và 5 người mới độc lập |
| 19–24 | Đường vòng, sửa nguồn, lịch sự kiện, vùng an toàn và đấu trong lõi | Đo thời gian thực đi hết tuyến và đánh ở cấp chạy 0/5/10. Chưa giảm thời gian làm mới rương |
| 25–27 | Hai mô hình kinh tế và mốc mở rương tiếp theo trong Studio | Thu thời gian mua lần đầu, tỷ lệ gửi và đi tiếp. D1/D7 chưa có dữ liệu thật |
| 28–30 | Bản thử #4 có danh hiệu và tám nhiệm vụ | Chuyển nhiệm vụ Băng cuộn trước, tránh tiêu vật phẩm khóa, thử gửi lại và đổi nhiệm vụ |
| 31–35 | Bản thử #12 có robot, vật liệu, căn cứ và sưu tập | Chọn một nâng cấp mang lại tác dụng khác với HUD, gộp kệ và kiểm tra quyền khách |
| 36 | Đã thử sửa nguồn một người và hai người, không cần chat | Thử hai người thật chưa được hướng dẫn. Kiểm tra có hiểu kích hoạt, hết hạn và nhận thưởng không |
| 37–38 | Chưa có boss trong bản này. Có XP, dấu và số lần sửa | Chỉ thử boss sau khi thấy phối hợp có ích. Ưu tiên thành tựu từ hệ thống đã có |
| 39–40 | Nạp và sơ tán đã có ở #4 | Chuyển riêng sau khi giao pin ổn định, kiểm tra chuyến rỗng, vào muộn, chết và thoát |
| 41–43 | Chưa đưa kỹ năng, Mặt Trăng và các thế giới khác vào bản thử | Tiếp tục hoãn |

## 6. Cách ra quyết định sau đợt thử

1. **P0 trước.** Dùng trải nghiệm thử riêng, tách dữ liệu thật. Hai tài khoản đổi vai khi giành pin rơi lúc soi Core_01. Thử chết trong và ngoài lõi, thoát lúc giữ pin, nhặt cùng lúc, gửi lặp rồi vào lại. Đối chiếu một chủ mỗi món và tối đa một lần giao mỗi pin. Thử cả giới hạn 120 giây và phút 30, 35, 60. Studio cục bộ không ghi hồ sơ thật.
2. **P1 tiếp theo.** Cho 5 người mới chơi riêng, không nhắc bài, không tua giờ hay tạo mẫu. Trong Output của Studio lọc `[LC18]`. Ghi theo từng phiên và ghi thiết bị thủ công. Open là mở rương, Take là lấy món, Locker là mở kho, Cargo là đã chuyển đồ vào kho, NextOpen là mở rương sau lần gửi. Blocked là có món không vừa. Loại lượt Assisted. Log này không gắn tên tài khoản và không đo D1/D7.
3. **Ngưỡng đề xuất.** Ít nhất 4/5 mở rương trong 60 giây và gửi đồ trong 300 giây ở cùng lượt, ít nhất 3/5 tự mở rương tiếp theo trong 120 giây sau lần gửi. Nếu trượt mốc đầu, sửa chỉ dẫn trước. Nếu trượt mốc hai, thử gợi ý nhiệm vụ bệnh viện ngay khi đèn sáng. Đây là thử định tính nhỏ, chưa chứng minh giữ chân dài hạn.
4. **Sau khi đạt ngưỡng.** Thử một nhiệm vụ khu vực và một chuyến sơ tán từ #4, sau đó chọn phần trang trí từ #12. Theo dõi riêng tỷ lệ chọn trạm và thời gian di chuyển. Không tăng giá hoặc mở rộng bản đồ chỉ vì người chơi đã đạt cấp cao.

| Lượt | Thiết bị | Open (s) | Cargo (s) | NextOpen − Cargo (s) | Kẹt ở đâu? | Người chơi tự chọn gì? |
|---|---|---:|---:|---:|---|---|
| 1 | | | | | | |
| 2 | | | | | | |
| 3 | | | | | | |
| 4 | | | | | | |
| 5 | | | | | | |
