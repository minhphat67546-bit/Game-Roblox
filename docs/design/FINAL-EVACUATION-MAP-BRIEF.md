# PROMPT GIAO CHO PHỤNG – DỰNG MAP LASTCORE: FINAL EVACUATION

**Người phụ trách:** Phụng — Level Designer / Environment Artist  
**Ngày:** 27/12/2026  
**Mốc kỹ thuật tham chiếu:** [main `68f2777`](https://github.com/minhphat67546-bit/Game-Roblox/commit/68f2777ca85a9270217a4f4096ca92ddf74e41bb). Chỉ tham chiếu hợp đồng kỹ thuật và tài nguyên được phép, không lấy bố cục map cũ.  
**Phạm vi:** concept, greybox, environment, marker và kiểm thử bản đồ. Chưa duyệt art hoàn chỉnh hoặc thay đổi runtime.

**Cập nhật 28/12 — Phát chốt:** 4 điểm xuất phát và 4 điểm sơ tán đối diện. A → C, C → A, B → D, D → B; mỗi đội được rút ở điểm đối diện spawn của mình. Bỏ quy tắc cũ chọn ngẫu nhiên 1 trong 3 điểm. Map thực tế Phát đang dựng chưa lên Git, vì vậy giữ marker và đo trên map đó khi nhận bàn giao; không yêu cầu dựng lại.

## 1. Nhiệm vụ

Bạn là kỹ sư Level Designer và Environment Artist của dự án LastCore. Hãy dựng **hai bản đồ mới hoàn toàn** trong Roblox Studio:

1. **Lobby tàu không gian** – nơi người chơi chuẩn bị, giao dịch và nâng cấp.
2. **Raid Map Trái Đất** – nơi 16 người chơi chia thành 4 đội thu hồi vật phẩm trong 6 phút.

Không sử dụng map LastCore cũ làm mẫu, không sao chép hình dạng, đường đi, tọa độ, công trình hoặc bố cục. Bắt đầu từ scene trống.

Phạm vi công việc của bạn là kiến trúc, địa hình, bố cục, model, ánh sáng, collision và vị trí gameplay marker. **Chưa lập trình lại gameplay, loot, UI, kinh tế, chiến đấu hoặc DataStore.** Những phần đó thuộc các kỹ sư khác.

Bối cảnh: Trái Đất chịu hậu quả của chiến tranh hạt nhân hư cấu. Nhân loại sơ tán lên vũ trụ; các Scavenger trở xuống đất trong những phút cuối để tìm đồ, cạnh tranh tài nguyên và quay về tàu. Game lấy cảm hứng từ cơ chế mở/soi rương của dòng extraction game như Delta Force nhưng phải có thiết kế riêng, không sao chép map hoặc tài nguyên của game khác.

---

# PHẦN A – LOBBY TÀU KHÔNG GIAN

## 2. Ý tưởng thiết kế

Tạo một con tàu sơ tán của nhân loại, vừa là nơi trú ẩn vừa là trung tâm giao thương. Bên trong tàu có công nghệ tương lai, kho vật tư, máy móc và cửa kính lớn hướng về Trái Đất.

Người chơi cần có cảm giác mình đang ở nơi trú ẩn an toàn, chuẩn bị cho chuyến trở lại mặt đất.

Phong cách:

- Science fiction stylized Roblox.
- Tông trắng kim loại, xanh đậm, tím nhẹ, đèn chỉ dẫn cyan.
- Trái Đất là điểm nhấn thị giác qua cửa kính.
- Không xây lobby quá lớn, hành lang dài hoặc cầu thang không cần thiết.
- Lobby không có PvP, mất đồ hay phóng xạ; thiết kế luồng tới Deploy nhanh, không bắt buộc đi qua mọi khu.

## 3. Các khu vực chức năng

**Khu xuất hiện:** người chơi xuất hiện trong sảnh trung tâm, nhìn thấy Trái Đất và cổng xuống đất.

**Chợ:** quầy giao dịch, màn hình giá vật phẩm, thùng hàng thu hồi và khu người bán.

**Xưởng nâng cấp:** bàn chế tạo sci-fi, giá trang bị, bàn nâng cấp súng stylized, ba lô và thiết bị.

**Kho cá nhân:** các tủ lưu trữ, container và trạm quản lý vật phẩm.

**Phòng trưng bày:** các tủ kính để trưng bày những món đồ quý và bộ sưu tập.

**Bảng xếp hạng:** khu màn hình thành tích và thông tin nhiệm vụ.

**Cổng triển khai:** cửa dẫn tới khoang phóng hoặc phương tiện đưa người chơi xuống đất. Đây là khu vực nổi bật nhất, dễ tìm từ spawn.

**Khu tiếp nhận:** nơi người chơi trở về sau chuyến thu hồi và xem tổng kết.

### Sơ đồ lobby tham khảo

```
          CỬA KÍNH NHÌN TRÁI ĐẤT
           PHÒNG TRƯNG BÀY
                  │
   CHỢ ───── SẢNH TRUNG TÂM ───── XƯỞNG
                  │
   KHO ───────── SPAWN ───── BẢNG XẾP HẠNG
                  │
          CỔNG TRIỂN KHAI
          KHU TIẾP NHẬN
```

Đây là sơ đồ chức năng, không bắt buộc kiến trúc phải có hình dạng y hệt. Có thể tạo thiết kế thẩm mỹ hơn miễn là các khu chức năng dễ tìm. Bố trí diện tích cho tương tác UI/trạm, người chơi đi qua và camera cả PC lẫn mobile.

---

# PHẦN B – RAID MAP TRÁI ĐẤT

## 4. Yêu cầu đã chốt

| Hạng mục | Yêu cầu |
|---|---|
| Kích thước | 400 × 350 studs |
| Người chơi | 16 người, 4 đội × 4 người |
| Thời lượng | 6 phút |
| Spawn | 4 nhóm, mỗi nhóm 4 vị trí |
| Sơ tán | 4 điểm A/B/C/D; mỗi đội rút tại điểm đối diện spawn (A↔C, B↔D), không chọn ngẫu nhiên |
| 1:30 | Tiếp tế xuất hiện |
| 2:30 | Phóng xạ bắt đầu |
| 3:00 | Mốc công bố/mở điểm sơ tán đối diện của từng đội; điều kiện lên tàu chi tiết chờ contract |
| 6:00 | Kết thúc trận |
| Đồ Đỏ | Người sở hữu bị đánh dấu bằng hệ thống gameplay |
| Hầm ngân hàng | Vị trí mở hầm và cảnh báo còi |

Không tạo map phụ thuộc vào hệ thống căn cứ hoặc lõi cũ của LastCore. Phụng chỉ dựng không gian và marker phục vụ các quy tắc; không tự thay đổi thời lượng, số người hoặc lịch sự kiện.

## 5. Phong cách Raid Map

Một khu đô thị vừa được sơ tán trước thảm họa. Người dân đã rời đi vội vàng, để lại công trình, vật tư và tài sản.

Thế giới nên có:

- Đường phố bị bỏ trống, biển sơ tán, xe hỏng và công trình đóng cửa.
- Cây cối, bụi, vật liệu hư hỏng có chọn lọc.
- Ánh sáng hoàng hôn hoặc bầu trời bất thường mang cảm giác thời gian đang cạn.
- Phong cách Roblox stylized, không mô phỏng bạo lực chân thực hay cảnh thương vong.

Mỗi khu vực phải có silhouette, biển hiệu và màu nhận diện riêng để người chơi nhìn từ xa biết mình đang ở đâu.

## 6. Phân chia 3 vùng

### VÒNG NGOÀI – Khu thu hồi khởi đầu

Bố trí gần bốn nhóm spawn.

**Khu nhà dân**
- Nhà nhỏ, sân, nội thất đơn giản, tủ chứa đồ.
- Không gian mở rương dễ tiếp cận.

**Trạm xăng**
- Biển hiệu cao, cửa hàng tiện lợi, khu bảo trì và kho phụ tùng.
- Tạo landmark dễ nhìn.

**Bãi phế liệu**
- Container, máy móc, kệ kim loại và vật liệu tái chế.
- Bố trí thành cụm có nhiều lối đi.

**Trường học**
- Một dãy lớp học, sân trường, sảnh và kho vật tư.
- Không làm công trình quá lớn để tránh kéo dài thời gian tìm đồ.

### VÒNG GIỮA – Khu khám phá và cạnh tranh

**Siêu thị**
- Các quầy hàng, khu thu ngân và kho hàng.
- Nội thất cần có lối đi rộng, camera không bị mắc.

**Bệnh viện**
- Sảnh, phòng khám và khu chứa thiết bị y tế.
- Nhận diện bằng màu và biển hiệu đặc trưng.

**Ga tàu điện**
- Sảnh bán vé, sân ga, đường nối ngắn giữa các khu.
- Không xây hệ thống hầm quá dài hoặc nhiều tầng phức tạp.

**Chung cư**
- Một vài tầng hoặc căn hộ có thể khám phá.
- Không làm hàng chục tầng trong map 6 phút.

### LÕI – Vùng vật phẩm giá trị cao

**Hầm ngân hàng**
- Mặt tiền nổi bật và kho bảo mật sci-fi.
- Vị trí cửa hầm, rương quý, đèn cảnh báo và còi báo được đặt thành marker riêng.

**Căn cứ quân sự hư cấu**
- Khu hậu cần stylized gồm nhà kho, trạm thiết bị và vật tư công nghệ.
- Không sao chép cơ sở quân sự có thật.

Lõi không phải là khu vực bắt buộc để sống sót. Người chơi có thể thu hồi đồ vòng ngoài hoặc vòng giữa rồi về tàu.

## 7. Cách tổ chức bố cục

Thiết kế một thành phố có cấu trúc rõ, không nhất thiết dùng vòng tròn đối xứng. Bố trí vòng ngoài ở bốn phía, vòng giữa hướng về trung tâm, lõi nằm ở vùng có giá trị khám phá cao.

Ví dụ sơ đồ chức năng ban đầu:

```
                  A (spawn / exit)
                        │
             Vòng ngoài / giữa
 D (spawn / exit) ─── LÕI ─── B (spawn / exit)
             Vòng ngoài / giữa
                        │
                  C (spawn / exit)

A → C • C → A • B → D • D → B
```

Sơ đồ chỉ mô tả quan hệ giữa các khu vực. Phụng phải tự thiết kế tuyến đường, hình khối, địa hình và kiến trúc mới theo kích thước quy định. Bổ sung công trình phụ nếu cần bản sắc nhưng không biến chúng thành khu vực gameplay mới chưa duyệt.

**Trình bày 3 phương án top-down thực sự khác nhau** cho cùng 10 khu vực, 4 nhóm spawn và 4 điểm sơ tán đối diện. Mỗi phương án nêu ưu/nhược điểm về công bằng, nhịp 6 phút, điều hướng, bản sắc và hiệu năng mobile. Chọn phương án khuyến nghị để Phát duyệt. Chỉ dựng greybox một phương án được chọn, không dựng cả ba thành bản art.

## 8. Thiết kế đường đi và spawn

- Mỗi đội có 4 spawn cùng vùng nhưng đủ khoảng trống.
- Mỗi nhóm spawn có ít nhất hai hướng khám phá hợp lý.
- Người chơi mới cần gặp rương đầu tiên sau khoảng 20–40 giây (mục tiêu thử nghiệm).
- Đo chênh lệch thời gian tới loot đầu tiên giữa bốn nhóm spawn, mục tiêu không vượt 10–15%.
- Tránh ngõ cụt dài, khoảng trống lớn, nhiều cửa không mở được và tuyến đường không có lý do khám phá.
- Các khu vực kết nối tự nhiên, có biển chỉ dẫn và landmark.
- Có đường đi thay thế tới điểm sơ tán đang hoạt động; không để một tuyến duy nhất trở thành điểm nghẽn.
- Đo thời gian bằng đường đi thực tế với tốc độ nhân vật trong prototype, không chỉ đo khoảng cách thẳng.

## 9. Bốn khu sơ tán đối diện

Tạo bốn điểm khác nhau về hình ảnh nhưng công bằng về khả năng tiếp cận:

- **Extraction A:** bãi đáp sơ tán ngoài trời.
- **Extraction B:** trạm vận tải hoặc nhà ga sơ tán.
- **Extraction C:** khu tiếp nhận tàu khẩn cấp.
- **Extraction D:** bệ vận chuyển sơ tán.

Mỗi nơi có đủ diện tích cho nhiều người chơi, hướng tiếp cận rõ, vị trí tàu, điểm tương tác và vùng sơ tán được đánh dấu riêng.

Chỉ đặt marker. Pmy sẽ xử lý mapping cố định theo squad spawn: A → C, C → A, B → D, D → B. Mỗi đội chỉ rút ở điểm đối diện của chính đội mình; không rút ở điểm spawn hoặc hai điểm bên cạnh. Giữ mốc 3:00 đã chốt; chi tiết điều kiện boarding do Pmy/Phát xác định. Không tự lập trình hoặc thay đổi map theo tọa độ cũ.

Kiểm bốn cặp spawn → exit đối diện và các cụm loot tới điểm được phép của từng đội; đo tuyến chính và ít nhất một tuyến thay thế, so chênh lệch thời gian thực tế. Người chơi có thể né người khác hoặc tranh loot, không bị buộc đi một tuyến duy nhất. Từ phương án phóng xạ thử nghiệm, kiểm xem người chơi có đủ thời gian đến điểm hợp lệ trước phút 6 hay không. Phóng xạ bắt đầu lúc 2:30, nhưng mức độ và cách lan do gameplay owner quyết định sau kiểm thử.

---

# PHẦN C – QUY TRÌNH DỰNG MAP

## 10. Greybox trước, làm đẹp sau

**Giai đoạn 1:** dựng sơ đồ top-down hai map. Cho thấy kích thước, vị trí spawn, các khu vực, rương, đường đi, điểm tiếp tế và điểm sơ tán; trình 3 concept raid để Phát chọn.

**Giai đoạn 2:** dựng greybox phương án được duyệt trong Studio với khối đơn giản. Đặt gameplay marker và đo thời gian di chuyển. Gửi bản xem thử trước khi làm art.

**Giai đoạn 3:** sau khi Phát duyệt bố cục, tạo modular kit gồm tường, sàn, cửa, cửa sổ, mái, cầu thang, nội thất, rương, biển báo và landmark.

**Giai đoạn 4:** hoàn thiện ánh sáng, vật liệu, trang trí và bối cảnh sơ tán. Kiểm camera, collision và FPS.

## 11. Cấu trúc model và marker

Tách hai file place riêng, ví dụ `FinalEvacuation-Lobby-Greybox.rbxlx` và `FinalEvacuation-Raid-Greybox.rbxlx`. Trong mỗi place, tổ chức nhất quán:

```
Map
├── Geometry
├── Interiors
├── Decorations
├── Collision
├── Landmarks
├── GameplayMarkers
│   ├── SquadSpawns
│   ├── LootSpawns
│   ├── ExtractionPoints
│   ├── SupplyPoints
│   ├── RadiationZones
│   ├── VaultPoints
│   └── InteractPoints
└── Lighting
```

Đặt tên thống nhất, ví dụ `SquadA_01`, `Loot_Hospital_01`, `Extraction_A`, `Supply_01`. Tạo manifest ghi ID, loại marker, khu vực, vị trí/CFrame, kích thước vùng và ý nghĩa để Pmy và Astra tích hợp, tránh hardcode tọa độ. ID phải ổn định giữa các bản greybox và art.

Lobby đặt marker tương tác riêng cho chợ, xưởng, kho, trưng bày, bảng xếp hạng, triển khai và tiếp nhận. Raid đặt đủ 16 spawn, 4 điểm tàu, marker tiếp tế, vùng phóng xạ, rương và hầm. Không gán loot rate, thưởng, damage hoặc giờ sự kiện trong các model trang trí.

## 12. Sử dụng Blender và tài nguyên sẵn có

- Đọc `AGENTS.md`, [docs/RESOURCE-CATALOG.md](../RESOURCE-CATALOG.md) và kho tài nguyên chung trước khi tạo mới.
- Ưu tiên Roblox Studio cho blockout và kiểm thử.
- Dùng Blender để tạo modular mesh, landmark hoặc nội thất nếu tài nguyên hiện có không đáp ứng.
- Dùng skill Blender đã được chia sẻ đúng phạm vi; không tự tạo lại những model đã có và thích hợp. Skill Blender Creature chủ yếu hỗ trợ mesh, không mặc định tạo cả map hoặc rig.
- Tận dụng Obsidian/LihFolk khi cần kiến thức level design và mobile optimization. Chỉ đọc tài liệu liên quan.
- Không tự tiêu credit Meshy, không dùng asset không rõ nguồn hoặc nhập toàn bộ kit chứa script chưa kiểm tra. Không chia sẻ tài nguyên hạn chế phân phối ra ngoài phạm vi được phép.
- Không bắt buộc dùng tất cả plugin; chọn công cụ phù hợp nhu cầu.

## 13. Tiêu chuẩn hiệu năng

- Mesh đơn giản, ít vật liệu thừa, tái sử dụng module.
- Hạn chế transparent layers, ánh sáng động và particle dày đặc.
- Collision đơn giản phù hợp hình dạng.
- Đảm bảo camera và nhân vật di chuyển được trong nội thất, cầu thang và cửa.
- Kiểm Studio PC và mobile giả lập, thiết bị thật nếu có.
- Mục tiêu ≥30 FPS trên Galaxy A06; chưa đo thật thì ghi BLOCKED, không tự khẳng định đạt.

## 14. Bàn giao bắt buộc

1. Một sơ đồ top-down Lobby.
2. Ba concept sơ đồ Raid Map 400 × 350 studs, đề xuất một để duyệt.
3. Bản phối cảnh toàn cảnh hai map.
4. Hai file greybox Roblox Studio riêng, có thể mở độc lập sau khi chọn concept.
5. Manifest vị trí 16 spawn, rương, tiếp tế, phóng xạ, hầm và 4 điểm sơ tán.
6. Bảng đo thời gian di chuyển từ bốn đội spawn tới các khu loot và điểm tàu đối diện được phép của từng đội.
7. Danh sách asset tái sử dụng và asset tạo mới.
8. Báo cáo kiểm thử collision, camera, mobile và các phần cần Pmy tích hợp, ghi PASS / FAIL / BLOCKED với SHA hoặc phiên bản file, ảnh/log và điều kiện thử.

## 15. Quy trình bàn giao và phạm vi kỹ sư

Phụng phụ trách map/greybox, các marker và kiểm thử liên quan. Pmy phụ trách server gameplay, Ptpt UI, Hoàng trình bày sự kiện, Astra tích hợp. Phụng làm nhánh riêng dựa trên mốc đã thống nhất; không chỉnh runtime hay đẩy trực tiếp vào main. Đặt file map mới độc lập, không overwrite `LastCore.rbxlx` hiện hành. Không cần publish place hoặc truy cập DataStore thật để dựng greybox.

**Làm thiết kế top-down trước, trình Phát chọn concept; sau đó dựng greybox để duyệt. Chưa dựng art chi tiết toàn bộ map, chưa chỉnh code hiện tại, chưa merge main hoặc publish Roblox.**

Mục tiêu là tạo hai map có bản sắc riêng, đáp ứng gameplay săn đồ và sơ tán 6 phút. Đừng tạo một map đẹp nhưng người chơi phải chạy quá lâu mới có thứ để làm.
