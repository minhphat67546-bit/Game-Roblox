# LastCore P3 · Cứu Lumi và phát triển căn cứ

Nhánh thử `gameplay-p3` kế thừa [bản P2](https://github.com/minhphat67546-bit/Game-Roblox/commit/f4fab09f52bc53f4959ce61e8a04c8ff5936a076). Mở [LastCore.rbxlx](../LastCore.rbxlx) trong Studio. Các kết quả dưới đây đến từ mô phỏng Lune. Chưa phát hành lên Roblox.

**Hồ sơ thử tách biệt.** Nhánh main đã có các thay đổi về vũ khí, độ bền, giá theo tình trạng và di chuyển trong [PR #8](https://github.com/minhphat67546-bit/Game-Roblox/pull/8), [PR #10](https://github.com/minhphat67546-bit/Game-Roblox/pull/10) và [PR #11](https://github.com/minhphat67546-bit/Game-Roblox/pull/11). P3 đóng gói từ P2 nên chưa bao gồm các thay đổi này. Khi chơi trên máy chủ thử, P3 đọc và ghi `LastCore_Playtest_P3_01`, không đọc hay sao chép `LastCore_Player_04`. Lần đầu sẽ tạo hồ sơ riêng. Cần tích hợp và kiểm tra tương thích dữ liệu trước khi phát hành. Trong Studio không gọi DataStore.

## Chơi thử

1. Mở một rương riêng ở vòng ngoài. Chờ soi xong món đầu tiên, chọn **Cứu Lumi**. Có thể cứu khi ba lô đã đầy. Không cần lấy món, vào lõi hay tranh rương đỏ.
2. Mở **Ba lô → An toàn → Robot**. Chọn tên và màu, cho robot về trạm, gọi lại hoặc ẩn. Robot chỉ hiện với chủ và tự ẩn khi che nhân vật, ở góc nhìn thứ nhất, gặp vật cản, lên tàu hoặc mở ba lô.
3. Sau 5 phút, quay lại một rương ngoài để **Sửa trạm**. Mốc 3 lần mở màu Tím, 8 lần mở màu Mặt trời. Thu thập 8 mã Index khác nhau mở màu Cực quang. Nghỉ chơi không mất mốc.
4. Giữ lại các món bên dưới nếu muốn nâng robot. Trước khi xác nhận, xem tên món, nơi đang cất và tác dụng. Vật phẩm đã khóa bị loại khỏi lựa chọn. Nếu phải dùng món có dấu nhiệm vụ, bảng hiện cảnh báo. Sau khi dùng, không thể nộp hay bán lại món đó.

| Món tiêu hao | Nơi dùng | Kết quả |
|---|---|---|
| Băng cuộn | Bảng Robot khi đang thiếu máu | Hồi tối đa 25 HP. Không dùng nếu đầy máu. |
| Pin plasma | Quầy nhà mình khi đã cứu Lumi | Robot cấp 2 có radar chỉ đường tới rương ngoài chưa lấy đồ. Radar không tiết lộ món trong rương. |
| Cầu dao | Quầy nhà mình | Cấp điện cho trạm. Giữ trạng thái khi vào lại. |
| Cảm biến | Quầy nhà mình khi có điện và robot cấp 2 | Mở tay gắp cấp 3. Bấm **Nhặt giúp** để chọn một món đã soi vừa ba lô, ưu tiên giá trị trên mỗi ô. |

**Dò rương** và **Nhặt giúp** cần robot đang đi theo. Không thể dùng tay gắp với rương đỏ, phòng máy, lõi, rương đã hết hạn hoặc ngoài tầm. Lệnh phải khớp phiên bản túi. Máy chủ kiểm tra lại sức chứa và thời gian soi trước khi chuyển đồ.

## Căn cứ và khách tham quan

Lần gửi đồ đầu tiên bật đèn. Nâng căn cứ lên cấp 2 có bàn chế tạo trang trí, cấp 3 có bệ và dụng cụ robot, cấp 4 thêm kệ cúp. Lắp Cầu dao có thể mở bệ sớm. Các thay đổi này đi theo hồ sơ khi người chơi đổi căn cứ.

Khách thấy danh hiệu và số pha lê tương ứng 1, 8, 16 hoặc 32 mục đã khám phá. Máy chủ chỉ công bố bậc 0–4 qua thuộc tính `Gallery_A` đến `Gallery_H`, xóa khi chủ rời. Không công bố danh sách món, số dư hoặc nội dung kho. Khách không thao tác được quầy người khác.

## Kết quả và quyết định

**Mục 19.** 64/64 hồ sơ theo kịch bản cứu được Lumi ở 8 thời điểm vào máy chủ, trong đó 32 hồ sơ có ba lô đầy. Tổng phát thêm 0 xu. Bài thử đặt nhân vật tới vị trí rương rồi gửi lệnh theo thời gian định sẵn. Kết quả chỉ xác nhận hoạt động khả dụng, chưa cho biết người chơi có tự phát hiện hoặc muốn quay lại.

**Mục 22.** Giữ lịch thời tiết 60 phút. Bài thử riêng chạy 100 giờ mô phỏng cho mỗi cấu hình. Ba người lần lượt nhận đủ 3 kiện ở đợt lẻ và 2 kiện ở đợt chẵn, sau đó bán hết. Số xu là tổng của cả nhóm mỗi giờ. Kiện quá hạn không thể nhận lại, LC79 vẫn có hai đợt mỗi giờ.

| Khoảng cách giữa các đợt | Giá mỗi món | Kiện mở / hết hạn trong 100 giờ | Xu/giờ |
|---|---|---:|---:|
| 60 phút | Như P2 | 250 / 50 | 34.902 |
| 20 phút | Như P2 | 750 / 150 | 106.077 |
| 20 phút | 1/3 giá | 750 / 150 | 35.358 |
| 15 phút | Như P2 | 1.000 / 200 | 140.706 |
| 15 phút | 1/4 giá | 1.000 / 200 | 35.176 |

Giảm giá theo tần suất giữ thu nhập gần mức ban đầu nhưng làm cùng một món có nhiều giá bán. Cần quan sát người chơi có bỏ tuyến rương để săn tiếp tế trước khi đổi lịch thật.

**Mục 24.** Giữ thông số vũ khí. Dùng máy chủ đóng gói, 120 vị trí bắt đầu cho mỗi vũ khí và cự ly, sau đó đổi vai và chạy lại. Mỗi lượt dài tối đa 20 giây. Hai nhân vật di chuyển liên tục, hướng ngắm trễ 0,2 giây, mục tiêu có 100 HP, không hồi máu hoặc phản công. Bảng ghi một chiều vì khi đảo vai kết quả trùng nhau. Thời gian trung bình chỉ tính các lượt hạ được mục tiêu.

| Vũ khí | Trúng / thử ở cự ly gần (5 stud) | Hạ được / 120 | Giây để hạ | Trúng / thử ở cự ly xa (25 stud) | Số món rủi ro giữ lại khi chết |
|---|---:|---:|---:|---:|---:|
| Đấm | 1.053 / 4.099 | 94 | 17,59 | 0 / 5.400 | 0 |
| Kiếm sao | 600 / 902 | 120 | 4,53 | 0 / 5.400 | 1 |
| Trượng băng | 480 / 508 | 120 | 3,40 | 0 / 5.400 | 2 |
| Cung nhật thực | 480 / 619 | 120 | 4,87 | 480 / 480 | 3 |

Khi thử thật, kiểm tra lùi khỏi tầm 6 stud với đấm, 10 stud với kiếm và 22 stud với trượng. Với cung, thử cắt tầm nhìn bằng tường và di chuyển ngang để thoát góc ngắm. Mục tiêu xa luôn ở ngoài tầm ba loại đầu trong kịch bản này. Chưa thể suy ra tỷ lệ thắng giữa người mới và người đã có đồ.

**Mục 27 và 38.** Tách dữ liệu P3 bằng trường biến thể. Ghi lần đầu có thể cứu (`LC_RescueOffer`), lần cứu (`LC_Rescue`), sửa trạm (`LC_Repair`), gửi món đầu tiên trong phiên (`LC_FirstDeposit`) và mở rương ngoài sau lần gửi đó (`LC_SecondTrip`). Một mốc chỉ ghi một lần mỗi phiên. Tách theo loại điều khiển và hồ sơ mới/cũ. Mốc D1 và D7 ghi một lần vào ngày UTC thứ 1 và 7 sau ngày tạo hồ sơ có ngày bắt đầu. Chưa có kết quả D1/D7 từ người chơi thật.

## Kiểm thử tiếp theo

- **Hai tài khoản thật** chạy [kịch bản P0](LastCore-P0.md#việc-còn-cần-thử) trong trải nghiệm riêng. Thử dùng Băng cuộn đang có dấu nhiệm vụ, ngắt kết nối khi lắp linh kiện, đổi chủ quầy và đối chiếu sau khi vào lại. Studio tắt lưu hồ sơ.
- **Năm người mới** thử [P1](LastCore-P1.md) riêng. Mục tiêu 4/5 người vừa mở rương trong 60 giây vừa mang đồ về quầy trong 300 giây. Không tua giờ hoặc chỉ cách chơi. Sau đó thử P3 trên nhóm riêng để đo việc tự cứu Lumi, gửi đồ rồi đi tiếp.
- **Thiết bị thật** kiểm tra robot lúc xoay góc nhìn, qua cửa, đi sát tường, bật giảm chuyển động, chạy trên điện thoại cấu hình thấp và lúc có 8 người. Kiểm tra các nút khi có bão và danh sách người chơi đang mở.

## Chạy lại

```sh
python3 scripts/build.py --check
bash scripts/check.sh
lune run tests/soak.luau 8311 128 protect
lune run tests/economy.luau 8311 250 jobs
```

Bộ kiểm tra gồm [máy chủ robot](../tests/robot.luau), [mô hình 3D và camera](../tests/companion.luau), [bảng điều khiển](../tests/ui.luau), [căn cứ](../tests/outposts.luau), [thời tiết](../tests/weather.luau), [giao tranh](../tests/field.luau) và các bài hồi quy P0–P2.
