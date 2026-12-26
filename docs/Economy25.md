# LastCore · Mục 25 · Kinh tế chuyến đầu

**Đề xuất cho mục 26** — Giữ nguyên giá trong lượt đo này. Khi thử giá, tách nhóm 2 và 8 người, tính thêm phí sửa, nhiệm vụ và thời gian chờ giữa các chuyến. Với 8 người, thu nhập trung vị tuyến Trong và Lõi bằng 0. Chỉ dùng số trung bình sẽ đánh giá quá cao khả năng mua đồ của người chơi điển hình.

## Người mới trên bản 224ed05

Ba lô cấp 1, tắt tự xếp theo mặc định. Xu ghi theo mỗi người mỗi chuyến, sau rơi đồ và cộng thưởng giao pin. Thời gian tính từ khi rời quầy đến khi về, gồm cả soi rương.

| Tuyến | Người | Xu đi bộ | Xu chạy | Trung vị đi bộ | Giây đi bộ → chạy | Kẹt hình / thiếu ô khi đi bộ |
|---|---:|---:|---:|---:|---:|---:|
| Ngoài | 2 | 2.479 | 2.479 | 2.219 | 58,2 → 48,3 | 227 / 247 |
| Ngoài | 4 | 2.248 | 2.248 | 2.009 | 56,9 → 47,4 | 287 / 326 |
| Ngoài | 8 | 1.689 | 1.689 | 1.512 | 54,2 → 45,8 | 104 / 35 |
| Trong | 2 | 27.545 | 27.252 | 23.216 | 80,7 → 69,0 | 25 / 4 |
| Trong | 4 | 11.714 | 11.714 | 8.797 | 71,7 → 62,1 | 0 / 0 |
| Trong | 8 | 3.839 | 3.823 | 0 | 68,4 → 59,3 | 0 / 0 |
| Lõi | 2 | 50.345 | 50.345 | 0 | 50,5 → 43,1 | 0 / 0 |
| Lõi | 4 | 22.095 | 21.708 | 0 | 47,3 → 40,1 | 0 / 0 |
| Lõi | 8 | 7.275 | 6.924 | 0 | 45,8 → 38,7 | 0 / 0 |

Mỗi hàng có 500, 1.000 hoặc 2.000 chuyến cho từng cách di chuyển. Chạy nhanh rút ngắn cả 9 hành trình. Thứ tự đến rương có thể thay đổi, nên xu mỗi chuyến đôi khi giảm. Với 8 người ở Lõi, cả phân vị 90 cũng bằng 0. Chỉ một người lấy được pin mỗi lượt và còn có thể mất pin trên đường về.

## Tự xếp giúp được gì?

Ở tuyến Ngoài, 8 người đi bộ, 139/2.000 chuyến gặp món không vừa. Trong đó 104 chuyến còn đủ diện tích nhưng thiếu khoảng trống đúng hình, 35 chuyến thiếu diện tích. Khi tự xếp, hai số lần lượt là 0 và 72. Tỷ lệ bị chặn giảm từ 6,95% còn 3,60%, xu trung bình tăng từ 1.689 lên 1.710. Với 2 người, bật tự xếp vẫn còn 460/500 chuyến thiếu ô. Có thể thử gợi ý tự xếp ngay khi món không vừa và còn đủ diện tích.

Mỗi chuyến dừng ở lần từ chối đầu. Cột `capacity` đếm khi diện tích món lớn hơn số ô trống, `shape` đếm khi vẫn đủ ô nhưng cách xếp hiện tại không nhận được món. `packed` đếm túi kín hoàn toàn, có thể trùng với `capacity`. Bật tự xếp cho phép di chuyển cả đồ cũ, tắt vẫn cho phép xoay món mới.

## So sánh cùng điều kiện

Tuyến Ngoài, 8 người, đi bộ, bật tự xếp. Cột cuối đo khả năng mua cả kiếm và ba lô cấp 2 sau một chuyến theo giá của từng bản.

| Bản | Xu trung bình | Trung vị | Giá cả hai | Đủ tiền |
|---|---:|---:|---:|---:|
| main cũ f8921f2 | 9.453 | 8.779 | 3.400 | 100% |
| P1 1b2e035 | 5.691 | 5.205 | 11.000 | 0,65% |
| PR 13 1b1f045 | 2.553 | 2.370 | 11.000 | 0% |
| main 224ed05 | 1.710 | 1.515 | 11.000 | 0,10% |

Khác số liệu cũ trong TODO vì lần này cố định lượt sinh đồ theo từng rương, giữ chung tám điểm xuất phát A–H và ghép cùng lượt giữa các nhóm. Các phiên bản khác nhau cả về luật rương và giá trị món, nên không thể quy toàn bộ chênh lệch cho giá cửa hàng.

## Chạy lại

Tại thư mục gốc có Git, Python 3, Lune và ba commit lịch sử, chạy `python scripts/economy25.py LastCore-25.csv`. Mỗi bản dùng bản đồ và logic máy chủ tương ứng, dùng chung cách tính di chuyển hiện tại kể cả P1 chưa có chạy nhanh. Hai lệnh nhanh cho bản hiện tại là `lune run tests/economy.luau 8311 250 manual` và `lune run tests/economy.luau 8311 250 paired`.

90 cấu hình, 250 lượt nhóm mỗi cấu hình, 105.000 chuyến cá nhân mô phỏng. Dùng cấp thể lực 0, giữ chạy khi di chuyển, hồi sức khi soi rương qua Movement.stepState. Mỗi người đi thẳng đến tối đa 4 rương gần nhất hoặc 1 rương Lõi. Giả định đã có 2 mảnh khi vào Trong và Lõi, Lõi đang mở. Mỗi chuyến có tối đa một lần va chạm hoặc bị hạ với xác suất 1 − 0,9^(số người − 1). Không tính thời gian mở khóa, chờ hồi rương, địa hình, hợp đồng, mua sắm hoặc sửa chữa. Đây là mô phỏng bằng Lune, chưa đo người chơi thật.

Tham khảo LihFolk V2 · Balancing with Spreadsheets and Data.
