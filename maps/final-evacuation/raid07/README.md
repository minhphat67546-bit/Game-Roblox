# Final Evacuation · Raid 07 và Lobby Orbit

Nhánh `truongthiphung/final-evacuation-raid07-orbit-l1` tiếp nối [QA L1](../../../docs/final-evacuation/QA-L1.md) tại `1dbe59d0455eb3f3eaa511d60c071afa05e2ce30`. Hai place dùng chung mã gameplay và HUD L1. Đây là bản phát triển cục bộ, chưa publish.

## Chơi thử

Trong Roblox Studio, chọn **File → Open from File** rồi **Play** trên bản sao của từng file. Để đi xem công trình, mở Raid trực tiếp. Lobby chỉ có một cổng Vành phố. Khi Play đơn, HUD Raid có thể hiện “Đang tải dữ liệu...” và nút triển khai ở Lobby hiện “Chưa khả dụng”. Xem giới hạn bên dưới.

| Place | Byte | SHA-256 |
|---|---:|---|
| [Raid 07 · 560 × 490](Raid-560-07-Orbit-L1.rbxlx) | 23 098 366 | `ae32df78993c043134b77fcef1be0036c338a56c04b24005687c77f82f46c3ea` |
| [Lobby Orbit](Lobby-Orbit-L1.rbxlx) | 11 921 913 | `47ec109f257fc276f30d0c3cc607998cd115b68760e99d755fd82a69f3c3e0a8` |

![Ngoại thất trong Studio](evidence/PC.jpg)

## Bàn giao cho nhóm

- Trong Raid, vào `Workspace.Map.Geometry.<khu>.FE-06-<khu>` để sửa chín công trình. Các phần tường, mái, đồ đạc và địa danh đã chuyển từ thiết kế Blender sang hình khối Roblox có thể sửa trực tiếp. Có sáu mặt dốc ẩn cho cầu thang. Các chi tiết nhỏ, bo cạnh và vật liệu đã giản lược. Bản chơi không cần tải lên chín mesh mới.
- [Blender](Blender) và [Buildings](Buildings) chứa 9 cảnh nguồn và FBX. [Loot](Loot) chứa 10 bộ rương. Các file được bỏ đường dẫn cá nhân ở metadata. Một số chữ trong Blender dùng font hệ thống Windows, font không nằm trong gói. Đừng chèn FBX chồng lên công trình đang có. [Layout.json](Layout.json) ghi gốc khu X/Z, số part, vị trí trước/sau và hash bản Blender đã làm sạch. Tên FE-06 giữ theo đợt tạo asset.
- Mười model tại `Map.Aftermath.<khu>` có viền Occluded. Giữ nguyên ID gameplay. Rương và marker tại JUNK lên sàn cao thêm 9,8 studs, HOSP lên 11,34 và Z tăng 0,70, BASE dịch Z −0,53. Bảy vị trí khác giữ nguyên theo sai số số thực. [markers.csv](markers.csv) là bảng của cặp place này.
- [Camera](../../../evacuation/src/client/RaidCameraClearance.client.luau) kiểm tra tường với ray và spherecast, chỉ làm mờ avatar cục bộ khi sát camera hoặc nhìn vào góc rương tầng hai trường học. Không chỉnh FOV, ngắm bắn hay độ trong suốt của tường.
- Lobby giữ sàn kính nhìn xuống Trái Đất, spawn, cổng và các quầy. Sáu vùng tương tác dịch +4 studs theo Z ra trước bàn để nhân vật đứng trên sàn. Tên, kích thước, thuộc tính và logic trạm giữ nguyên.

## Kiểm thử

| Kết quả | Phạm vi và bằng chứng |
|---|---|
| PASS | Studio mở lại có 9 khu, 10 rương và viền, 16 spawn. Sai số từ tâm hộp đến marker ≤ 0,021 stud. [Số đo](evidence/StudioQA.json) · [Rương](evidence/Inside.jpg) |
| PASS | Play PC đi từ 30/30 cửa của 9 khu đến chỗ thấy rương. Giả lập Samsung Galaxy A06 ngang 705 × 338 đi 9/9 cửa mẫu. Mỗi lần đặt nhân vật tại cửa rồi dùng Humanoid.MoveTo theo điểm dẫn và kiểm tra tia nhìn tới hộp hoặc nắp. Khoảng cách cuối tối đa 6,23 và 6,30 studs. [A06](evidence/A06.jpg) · [Thang bãi phế liệu](evidence/JunkWalk.jpg) |
| FAIL | Tìm đường tự động đến đích chỉ đạt 26/30 cửa. Bốn cửa JUNK cần điểm dẫn trên cầu thang. Lượt PC đầu ở MARKET1 kẹt kệ, lượt đi vòng qua kệ đạt. Không suy rộng thành kiểm thử điều hướng NPC hay mọi đường từ spawn. |
| PASS | Camera trường học sau đoạn đi 5,07 studs còn thấy rương ở khoảng cách 3,30 trên [PC](evidence/PCAlcove.jpg) và 3,28 trên [A06](evidence/A06Alcove.jpg). Sát nhất có thể cắt mép dưới rương. [Ra khỏi góc](evidence/Away.jpg) nhân vật hiện lại. |
| PASS | Cả hai cấu hình hiện nút đúng ở 7/7 trạm khi đi tới gần. Mở bảng [Chợ trên PC](evidence/PCMarket.jpg) và [Triển khai trên A06](evidence/A06Deploy.jpg). Ảnh Chợ cho thấy nút tiếp cận. |
| PASS | [Log kiểm thử](evidence/Lune.txt) gồm kiểm mã nguồn 27/28 file tương ứng Lobby/Raid, 14 lượt Lune, 54 marker và UI mô phỏng 3 cỡ cho mỗi place. Lune bỏ qua trường Terrain.VoxelGridAssetContentMap khi đọc, không ghi lại Terrain. [Đối chiếu Blender 4.5.18](evidence/Blender.txt) gồm số mesh, đỉnh, mặt của 19 BLEND và 19 FBX sau mở/nhập lại. |
| PASS | Mô phỏng server với 16 ghế dùng chính module Raid và Markers trong Studio. A↔C, B↔D cho 16 lượt kiểm tra quyền đúng và 48 lượt sai bị từ chối. Đây là kiểm tra quyền, chưa xác nhận lên tàu. |
| BLOCKED | Host L1 yêu cầu manifest, bộ xác thực và đủ 4 đội × 4 người. Play đơn báo `missing_admission`. Chưa có phiên 16 người thực, ghép trận/teleport, mở rương và trao đồ, giao dịch trạm, lên tàu (`boarding_policy_pending`) hoặc quyết toán trực tuyến. Chưa đo FPS A06 thật. |

Ảnh tổng hợp dùng các góc máy đặt trong Play để so sánh. JSON tách kiểm tra di chuyển, các góc camera hẹp, trạm và thử module server. Không tự gán đội, không dùng chế độ bỏ qua xác thực.

## Phát triển tiếp

Chạy tại gốc repo với Python 3 và Lune 0.11.2. Xem đầy đủ bộ kiểm tra L1 trong liên kết đầu trang.

```sh
git rev-parse HEAD
python scripts/pack_raid07.py
lune run tests/evacuation_map.luau maps/final-evacuation/raid07 evacuation
lune run tests/ui.luau --evacuation-place maps/final-evacuation/raid07/Raid-560-07-Orbit-L1.rbxlx
lune run tests/ui.luau --evacuation-place maps/final-evacuation/raid07/Lobby-Orbit-L1.rbxlx
python scripts/pack_raid07.py ../FE-07-new
```

Lệnh cuối yêu cầu thư mục mới. Packer lấy bố cục từ bản Raid 07 trong thư mục này, ghép mã từ repo, tạo Lobby từ bản Orbit UIverse gốc và áp dụng dịch chuyển vùng quầy. Packer không tự chuyển FBX, tạo lại công trình hay nhập các thay đổi hình học Lobby ngoài quy tắc trên. Khi đổi bố cục, cập nhật bản mẫu tương ứng, CSV và kiểm lại trong Studio trước khi thay file bàn giao.
