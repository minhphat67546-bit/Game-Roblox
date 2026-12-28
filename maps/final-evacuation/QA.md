# Kiểm thử Final Evacuation · 2026-12-28

Áp dụng cho đúng hai SHA-256 trong [README](README.md). Đã lưu và mở lại từng bản trong Roblox Studio. Kết quả dưới đây đến từ bản đồ độc lập. Không có bản server, HUD hoặc QA ghép trong commit này.

## Checklist

| Hạng mục | Kết quả | Bằng chứng và giới hạn |
|---|---|---|
| Giữ dữ liệu gốc | PASS | Lobby giữ 8 marker và 52 khối va chạm. Raid giữ 46 marker và 153 khối va chạm. [54 marker trích trực tiếp từ XML](markers.csv). |
| Lobby PC và A06 | PASS | [14 lượt đi](evidence/Lobby-Walk.csv) tới 7 điểm, không nhảy, sai số XZ tối đa 0,224 stud. [Cổng trên PC](evidence/KitPCGate.jpg) · [Sàn kính trên A06](evidence/KitMobGlass.jpg). |
| Biển và camera Lobby | PASS | 116 mẫu đoạn nhìn tới nhân vật không cắt hộp bao của 49 khối mới. [Sơ đồ cận cảnh](evidence/A06Detail.jpg). Chữ nhỏ cần xem gần trên A06. Không bảo đảm mọi góc xoay. |
| Tải tài nguyên Lobby | PASS | 4 mesh, texture Trái Đất và 6 ảnh tham chiếu UIverse tải được khi mở lại bằng tài khoản kiểm thử. |
| Spawn ẩn và điều hướng Raid | PASS | [20 lượt kiểm](evidence/Raid-Spawns.csv) gồm 16 vị trí PC và 4 trên A06, sai số XZ tối đa 0,89 stud. Không còn biển hay vạch xuất phát. [Không có đội](evidence/NoTeam.jpg). |
| Minimap thử trong Studio | PASS | Một ghim vàng ở điểm tương tác của đội thử. [A→C](evidence/A06A.jpg) · [B→D](evidence/A06B.jpg) · [C→A](evidence/A06C.jpg) · [D→B](evidence/A06D.jpg). Trung lập, thiếu mã hoặc mã X đều ẩn đích. |
| Đường và camera Raid | PASS | [64/64 đường](evidence/Raid-Routes.csv) tới tâm bãi hoặc điểm tương tác, có và không có chướng ngại. 1.152 tia dài 13 stud tại 16 spawn không trúng phần nhìn thấy có thể raycast. |
| Dùng demo như HUD v2 | FAIL | Demo dựa vào Team.SquadId thử và có thể hiện đích ngay. Nó không kiểm thời điểm công bố 180 giây hay phiên bản snapshot. Không dùng trong bản ghép. |
| Phân đội, công bố và rút đúng/sai | BLOCKED | Thiếu bản ghép chạy qua server, luồng lên tàu và kết quả thực. Marker, ảnh ghim và khoảng cách bằng 0 chỉ chứng minh hiển thị. |
| Dùng quầy và chuyển Lobby → Raid | BLOCKED | Chưa có bộ xử lý tương tác hoặc chuyển place trong file bàn giao. |
| Kiểm thực địa | BLOCKED | Chưa thử hai client, đủ 16 người, FPS máy A06 thật, điều khiển cảm ứng thật hoặc quyền tải asset bằng tài khoản khác. Chưa kiểm các tuyến từ mọi cụm loot khi phóng xạ lan. |

## Cách đo

Studio Play solo, PC và giả lập Samsung Galaxy A06 ngang 800 × 360, viewport client ghi nhận 705 × 338. Dùng PathfindingService với bán kính 2, cao 5 và không nhảy. Dùng Humanoid:MoveTo để đi trong Play. Với Lobby, đặt lại nhân vật tại tâm spawn trước mỗi lượt. Đo đến tâm cổng hoặc phía trước quầy 5 stud theo quy ước greybox. KPC là PC, KMob là giả lập.

Raid 400 × 350 stud. Bốn tâm A (−170, −139), B (170, −139), C (−170, 139), D (170, 139) theo XZ. Cặp A/C ở trục tây, B/D ở trục đông. Mỗi trục đi giữa hai mép bắc và nam. Các bãi cách nhau 278 stud trong từng cặp. Sơ đồ hình chữ thập trong brief là ví dụ chức năng. Khi tích hợp, tra ID, không suy cặp theo hướng bản đồ.

| Đội → bãi | Tới điểm tương tác, stud | Ước tính ở 16 stud/s | Đường vòng, stud |
|---|---:|---:|---:|
| A → C | 270,03 | 16,88 s | 278,49 |
| B → D | 270,03 | 16,88 s | 273,30 |
| C → A | 270,03 | 16,88 s | 286,52 |
| D → B | 270,03 | 16,88 s | 273,30 |

Mỗi dòng là trung bình 4 spawn. Điểm tương tác cách tâm bãi 8 stud về phía trong. Tạm chặn hai trục ở X = ±170, Z = 0 bằng hai khối 36 × 14 × 12 trong Play, sau đó gỡ. Đường vòng C dài hơn B/D khoảng 13,2 stud. Hai lượt đi thật bằng nhân vật trong Play mất khoảng 17,10 giây mỗi lượt, [D→B trên PC](evidence/WalkPC.jpg) và A→C trên giả lập.

Để tái hiện riêng UI trong Play solo, tạo một Team tạm ở Server, đặt AutoAssignable thành false, gán thuộc tính chuỗi SquadId bằng A, B, C hoặc D, gán người chơi vào Team đó và đặt Neutral thành false. Đặt RespawnLocation là spawn tương ứng rồi gọi LoadCharacterAsync trên Server. Quan sát Client, thử thiếu SquadId hoặc mã X. Dừng Play để bỏ dữ liệu thử. Đội và script phân đội không được lưu vào file.

## Bàn giao tích hợp

- [Brief ngày 28/12 tại 47938b6](https://github.com/minhphat67546-bit/Game-Roblox/blob/47938b6e44278e73afb3eb57b10c207ee77762cf/docs/design/FINAL-EVACUATION-MAP-BRIEF.md) chốt A↔C, B↔D. Dùng 4 marker Extraction_A tới Extraction_D, phân biệt hậu tố _Ship và _Interact. Không đếm mọi phần tử trong ExtractionPoints như một bãi.
- Pmy và Astra cần kiểm [contract v2 tại ae22132](https://github.com/minhphat67546-bit/Game-Roblox/blob/ae221323b4d924e5b94f32241d4699ca52e42c06/docs/final-evacuation/CONTRACT-v2.md) khi ghép. Server sở hữu squad, thời điểm và quyền rút. Thử trước 180 giây, khi công bố, sai đội, cuối trận và rejoin.
- Ptpt dùng [HUD tại f9997ca](https://github.com/minhphat67546-bit/Game-Roblox/blob/f9997caf953be5ff6cc6390fca8ac19292e24b59/docs/ui/final-evacuation.md). Bỏ RaidRouteDemo khi ghép. Chỉ cấp đích cho minimap V4 khi server công bố và activeMarkerId trùng assignedMarkerId trong cửa sổ hợp lệ. Hai nhánh này chỉ được đối chiếu tài liệu, chưa kiểm Play trong hai file ở đây.
- Kiểm trên checkout tách riêng từ main 68f2777. `python tests/test_ui_contract.py` đạt 3 test và `python scripts/check_ui_contract.py` khớp 8 token, cả hai exit 0. Không chạy guard Source của LastCore lên hai map độc lập. Đối chiếu XML riêng xác nhận mỗi map có 1 LocalScript của dự án, không có Script server, ModuleScript hay remote.

## Nguồn và phạm vi sử dụng

Lobby dùng ảnh tham chiếu ID từ mẫu UIverse do Phụng cung cấp, gồm 113787458971952, 127340691158101, 85665801894979, 70407889117797, 134900205685364 và 115939019308960. [Trái Đất của blokav](https://create.roblox.com/store/asset/7039070162) và các mesh theo ID cần Roblox tải tài nguyên. Các đạo cụ gốc dùng quy trình Blender và Hunyuan3D-2mini. Không kèm file kit, mã bên thứ ba, texture rời, FBX hoặc trọng số mô hình.

**BLOCKED** cho việc tái phân phối tài nguyên gốc bên thứ ba khi chưa xác nhận quyền. Việc tham chiếu ID trong place không cấp quyền tái sử dụng độc lập. Cần đối chiếu điều khoản UIverse, Creator Store và Hunyuan trước khi phát hành thương mại.
