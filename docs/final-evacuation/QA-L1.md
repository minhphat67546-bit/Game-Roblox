# Final Evacuation · QA L1 · 30/12

Bản QA riêng trên #80 `c0588d7b61cc70abe75b4efd0bfaf3e79ea7c46f` với bài hồi quy gốc `bb15eb78825e06f2842f82bfac7adb18d8156f6b`. Giữ nguyên manifest.json, sha256.txt và QA.md của đợt #80 để đối chiếu. Dùng hash bên dưới cho bản vá.

## Phạm vi

- Ptpt #75 `7de1d5e85d138f1ede52b9317c381fa6c4495a1d`. Ghép thay đổi bảng trạm vào cây evacuation, giữ chiều rộng prompt của #80. Thu hẹp hoặc chặn bảng nhả input. Giữ vị trí cuộn khi chọn và xác nhận. Trạng thái cũ, đổi phase và nút đã bị hủy không được gửi lệnh. Bản cập nhật revision không phải xác nhận giao dịch. V2 chỉ gửi sync và inspectStation.
- Pmy #74 `e913cead15050e15e242d0dc4254d474776c83c4`. Thêm Admission vào host và packer. Raid cần bootstrap server gọi `session.start({manifest=record, receive=verify})`. Hàm verify nhận Player và chỉ trả raidId sau khi xác nhận vé phía server. Host mặc định không có adapter nên giữ Raid ở missing_admission, không tự xếp đội. Chỉ phiên có đủ 16 người kết nối đúng ghế được chạy. Quá hạn theo manifest sẽ ngừng chờ trong trạng thái prestart_expired. Không tự chọn người thay thế, xử lý mất đồ hoặc trả về Lobby.
- Pmy #74 `0b18a8e099dbcd83466123bae42447f8362d3d34` và `9294b3cbb3a1ff0d0ff2c3040fe41156f4a4e5b1`. Transport và Settlement chỉ kiểm tra trong bộ nhớ, không đóng gói. Khi thử lại, thay đổi mã truy cập hay hạn vé cũng bị chặn. Không có ledger bền vững, quyền bảo hiểm hay luật thưởng mới.

## Tái lập

Chạy tại thư mục gốc, với OUT là đường dẫn mới bên ngoài repo.

```sh
python scripts/pack_evacuation.py "$OUT"
luau-compile --null evacuation/src/*/*.luau tests/evacuation*.luau tests/finalEvacuation*.luau
for suite in finalEvacuation finalEvacuationMarkers finalEvacuationAdmission finalEvacuationSettlement evacuation_ui evacuation_mount evacuation_wire evacuation_contract; do
  lune run "tests/$suite.luau" || exit 1
done
lune run tests/finalEvacuationTransport.luau evacuation evacuation evacuation
lune run tests/evacuation_l1.luau --handoff
lune run tests/evacuation_map.luau maps/final-evacuation evacuation
for f in "$OUT"/*.rbxlx; do lune run tests/ui.luau --evacuation-place "$f" || exit 1; done
```

| Bản Windows | SHA256 |
|---|---|
| Lobby-Orbit-UIverse-QA.rbxlx | 50c8e710beff43386615b9ea93f0d80d4e1c4b1c09f563fc818677a39329a3d2 |
| Raid-AC-BD-Mini-QA.rbxlx | b18c3929df8ded327fcaa682fb07378ec94fe098abc7c381606318903d0ae3fc |

PASS trên 13 lệnh Lune và compile. Hai place khớp 27/27 Source mỗi bản, giữ byte ngoài Source so với #80 sau khi tách module Admission. 54/54 marker, 7 trạm. Đảo thứ tự đến từ 12/16 sai đội xuống 0/16. Kiểm 256 tổ hợp người, trạm và thời điểm. Transport 16 vòng mô phỏng. Settlement 32 tổ hợp bảo hiểm và kết quả minh họa. GUI mô phỏng PC và điện thoại.

Studio solo trên hai bản sao. Lobby mở Chợ, kiểm khi vùng bảng hẹp rồi mở lại, đóng, nút giao dịch khóa. Raid chặn khi thiếu danh sách, nhận đúng ghế B3 khi cấp fixture server tạm trong Play, quá hạn giữ pending, cleanup một lần. Không lưu fixture vào place.

BLOCKED cho trận liên server, giao dịch, khôi phục sau restart và quyết toán thật. Chưa có staging, PlaceId và GameId đều 0. Chưa xác nhận hai client khác đội trong Studio, 16 client thật hoặc A06 thật. Không merge hay publish.
