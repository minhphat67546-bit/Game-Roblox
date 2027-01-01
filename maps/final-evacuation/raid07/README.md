# Final Evacuation · Lobby → Raid → Lobby · 4 đội × 3

**Chơi thử ngay** · Tải [Studio-Loop-4x3.rbxlx](Studio-Loop-4x3.rbxlx) rồi mở trong Roblox Studio và bấm **Play**. Nếu mở qua GitHub, chọn **Download raw file** trước.

1. Từ sàn kính đi tới cổng **Vành phố**. Bấm **Triển khai → Vào trận → Xác nhận**.
2. Server đưa người chơi tới điểm xuất phát của đội. Sau khoảng 5 giây, theo minimap đến trạm rút. Bấm **Lên tàu** để về sảnh.
3. Lặp lại trong cùng phiên Play để lần lượt thử A, B, C và D. Dừng Play sẽ bắt đầu lại từ A.

Bản thử dùng một người, 11 ghế mô phỏng và hai cảnh trong cùng file. Bộ đếm bắt đầu ở giây 175 của trận 360 giây. Tàu mở tại giây 180. Hai file riêng bên dưới dùng mốc thời gian đầy đủ. Bản thử không gọi dịch vụ chuyển máy chủ, không ghi dữ liệu người chơi và không được dùng để publish.

| File | Byte | SHA-256 |
|---|---:|---|
| [Studio Loop](Studio-Loop-4x3.rbxlx) | 34 381 785 | `131270f9b281a28c97074950de9e4cbe8b9c2ca4e9eb2c3bab300f8a4107b7a3` |
| [Lobby Orbit](Lobby-Orbit-L1.rbxlx) | 11 946 033 | `a1a8660b7c8a62979bb0cfa2f17745a082a2c1efb8d746e5c5d1555be855aa8a` |
| [Raid 07 · 560 × 490](Raid-560-07-Orbit-L1.rbxlx) | 23 122 880 | `b5ccad55c517a48f4b2912a72dee76d26a1231db5cfc7dd0c83be261a1aa68b3` |

## Kết quả kiểm tra phiên bản này

| Studio Play | Spawn do server đặt | Đúng trạm, về sảnh | Yêu cầu sai bị chặn |
|---|---|---|---|
| [PC](evidence/travel/DeployA.jpg) | [SquadA_01](evidence/travel/RaidA.jpg) | [C](evidence/travel/ShipC.jpg) · [Sảnh](evidence/travel/BackA.jpg) | B |
| PC | [SquadB_01](evidence/travel/RaidB.jpg) | [D](evidence/travel/ShipD.jpg) | A |
| [Giả lập A06](evidence/travel/DeployC.jpg) | [SquadC_01](evidence/travel/RaidC.jpg) | [A](evidence/travel/ShipA.jpg) | D |
| Giả lập A06 | [SquadD_01](evidence/travel/RaidD.jpg) | [B](evidence/travel/ShipB.jpg) · [Sảnh](evidence/travel/BackD.jpg) | C |

- **PASS** · [Dữ liệu bốn lượt Play](evidence/travel/Play.json). Đi bộ từ spawn Lobby đến cổng, bấm nút thật. Tại Raid, đặt nhân vật cách từng trạm 9 studs rồi cho đi bộ đoạn cuối. Gửi yêu cầu rút sai qua RemoteEvent với mã trận và phiên bản hợp lệ. Bấm nút lên tàu ở điểm đúng. Cả bốn lượt trở về Lobby, HUD hiện Sảnh và ẩn minimap. Chưa đo lại toàn tuyến chạy bộ.
- **PASS** · [Log kiểm thử](evidence/travel/Tests.txt). Lune chạy 12 bộ kiểm thử cùng 3 lượt UI mô phỏng. Dùng module Session, Travel, Admission và Transport của game với dịch vụ giả lập. Mười hai người đến ngược thứ tự vẫn đúng ghế. Chặn 36 lượt sai đội, 36 lượt ngoài phạm vi và 12 lượt khi nhân vật đã chết. Kiểm cả vé trùng, chưa đủ người, trở về khi hết giờ và hủy phiên thiếu người. Lune bỏ qua trường Terrain.VoxelGridAssetContentMap khi đọc XML.
- **BLOCKED** · Hai file local có PlaceId bằng 0. Chưa xác minh chuyển máy chủ Roblox, MemoryStore thật, 12 người đồng thời hay FPS máy A06 thật. Chưa thêm trao vật phẩm, ví hoặc quyết toán. Đưa người chơi về sảnh không xác nhận đã nhận loot.

## Cấu hình hai place để nhóm phát triển tiếp

[Hướng dẫn vận chuyển](../../../docs/final-evacuation/TRAVEL-4x3.md) · [Cấu hình server](../../../evacuation/src/server/FinalEvacuationConfig.luau) · [Kiểm thử tích hợp](../../../tests/evacuation_travel.luau)

Nhánh `truongthiphung/final-evacuation-raid07-orbit-l1` tiếp nối [ce5220f](https://github.com/minhphat67546-bit/Game-Roblox/commit/ce5220f30b0a0b7be2a5daba5baeda428c2cd5aa). Chưa publish. Dùng 3 vị trí 01–03 mỗi đội. Các marker 04 vẫn có trong file để giữ tương thích và đã tắt. Mỗi máy chủ Lobby có một hàng chờ riêng, đủ 12 mới chuyển. Người chơi có thể ra khỏi hàng tại cùng cổng.

![Ngoại thất trong Studio](evidence/PC.jpg)

## Bàn giao cho nhóm

- Trong Raid, vào `Workspace.Map.Geometry.<khu>.FE-06-<khu>` để sửa chín công trình. Các phần tường, mái, đồ đạc và địa danh đã chuyển từ thiết kế Blender sang hình khối Roblox có thể sửa trực tiếp. Có sáu mặt dốc ẩn cho cầu thang. Các chi tiết nhỏ, bo cạnh và vật liệu đã giản lược. Bản chơi không cần tải lên chín mesh mới.
- [Blender](Blender) và [Buildings](Buildings) chứa 9 cảnh nguồn và FBX. [Loot](Loot) chứa 10 bộ rương. Các file được bỏ đường dẫn cá nhân ở metadata. Một số chữ trong Blender dùng font hệ thống Windows, font không nằm trong gói. Đừng chèn FBX chồng lên công trình đang có. [Layout.json](Layout.json) ghi gốc khu X/Z, số part, vị trí trước/sau và hash bản Blender đã làm sạch. Tên FE-06 giữ theo đợt tạo asset.
- Mười model tại `Map.Aftermath.<khu>` có viền Occluded. Giữ nguyên ID gameplay. Rương và marker tại JUNK lên sàn cao thêm 9,8 studs, HOSP lên 11,34 và Z tăng 0,70, BASE dịch Z −0,53. Bảy vị trí khác giữ nguyên theo sai số số thực. [markers.csv](markers.csv) là bảng của cặp place này.
- [Camera](../../../evacuation/src/client/RaidCameraClearance.client.luau) kiểm tra tường với ray và spherecast, chỉ làm mờ avatar cục bộ khi sát camera hoặc nhìn vào góc rương tầng hai trường học. Không chỉnh FOV, ngắm bắn hay độ trong suốt của tường.
- Lobby giữ sàn kính nhìn xuống Trái Đất, spawn, cổng và các quầy. Sáu vùng tương tác dịch +4 studs theo Z ra trước bàn để nhân vật đứng trên sàn. Tên, kích thước, thuộc tính và logic trạm giữ nguyên.

## Kiểm tra kiến trúc ở bản gốc ce5220f

Phần này chỉ lưu kết quả trước khi chuyển sang 4 × 3. Các kết quả chuyển cảnh và sức chứa hiện tại nằm đầu trang.

| Kết quả | Phạm vi và bằng chứng |
|---|---|
| PASS | Studio mở lại có 9 khu, 10 rương và viền, 16 spawn. Sai số từ tâm hộp đến marker ≤ 0,021 stud. [Số đo](evidence/StudioQA.json) · [Rương](evidence/Inside.jpg) |
| PASS | Play PC đi từ 30/30 cửa của 9 khu đến chỗ thấy rương. Giả lập Samsung Galaxy A06 ngang 705 × 338 đi 9/9 cửa mẫu. Mỗi lần đặt nhân vật tại cửa rồi dùng Humanoid.MoveTo theo điểm dẫn và kiểm tra tia nhìn tới hộp hoặc nắp. Khoảng cách cuối tối đa 6,23 và 6,30 studs. [A06](evidence/A06.jpg) · [Thang bãi phế liệu](evidence/JunkWalk.jpg) |
| FAIL | Tìm đường tự động đến đích chỉ đạt 26/30 cửa. Bốn cửa JUNK cần điểm dẫn trên cầu thang. Lượt PC đầu ở MARKET1 kẹt kệ, lượt đi vòng qua kệ đạt. Không suy rộng thành kiểm thử điều hướng NPC hay mọi đường từ spawn. |
| PASS | Camera trường học sau đoạn đi 5,07 studs còn thấy rương ở khoảng cách 3,30 trên [PC](evidence/PCAlcove.jpg) và 3,28 trên [A06](evidence/A06Alcove.jpg). Sát nhất có thể cắt mép dưới rương. [Ra khỏi góc](evidence/Away.jpg) nhân vật hiện lại. |
| PASS | Cả hai cấu hình hiện nút đúng ở 7/7 trạm khi đi tới gần. Mở bảng [Chợ trên PC](evidence/PCMarket.jpg) và [Triển khai trên A06](evidence/A06Deploy.jpg). Ảnh Chợ cho thấy nút tiếp cận. |

## Phát triển tiếp

Chạy tại gốc repo với Python 3 và Lune 0.11.2. Xem [bộ kiểm tra L1](../../../docs/final-evacuation/QA-L1.md) để chạy lại các bài kiểm tra cũ.

```sh
git rev-parse HEAD
python scripts/pack_raid07.py
lune run tests/evacuation_travel.luau
lune run tests/evacuation_map.luau maps/final-evacuation/raid07 evacuation
lune run tests/ui.luau --evacuation-place maps/final-evacuation/raid07/Raid-560-07-Orbit-L1.rbxlx
lune run tests/ui.luau --evacuation-place maps/final-evacuation/raid07/Lobby-Orbit-L1.rbxlx
python scripts/pack_raid07.py ../FE-07-new
python scripts/pack_studio_loop.py ../FE-07-new ../FE-07-new/Studio-Loop-4x3.rbxlx
```

Lệnh đóng gói cặp place yêu cầu thư mục mới. Lệnh cuối tạo file chơi thử riêng. Packer lấy bố cục từ bản Raid 07 trong thư mục này, ghép mã từ repo, tạo Lobby từ bản Orbit UIverse gốc và áp dụng dịch chuyển vùng quầy. Packer không tự chuyển FBX, tạo lại công trình hay nhập các thay đổi hình học Lobby ngoài quy tắc trên. Khi đổi bố cục, cập nhật bản mẫu tương ứng, CSV và kiểm lại trong Studio trước khi thay file bàn giao.
