# Final Evacuation · QA tích hợp ngày 28/12/2026

**BLOCKED cho main.** Có thể review lớp đồng bộ chỉ đọc và UI. Hai place chạy độc lập. Chưa có đường chuyển Lobby → Raid → Lobby đủ điều kiện chạy một trận thật.

## Phiên bản

| Phần | SHA |
|---|---|
| Main giữ nguyên LastCore, src và assets | 68f2777ca85a9270217a4f4096ca92ddf74e41bb |
| Bản đồ #78 | 45d7be4661bf1fddae5ea76a6066eb055f2deb85 |
| UI #75 / #77 | da961d585bad583ba88f25d79844b643f9b31043 |
| Core #74 / #76 | 4fef90f602640bf03d94c5fdef697e060b4a8521 |
| Mã tích hợp đã đóng gói | 14c1a70950d70c17598ea8c42b0f7af9af6e1342 |

Nhánh cloud 41d3216eacda9e5327ddd3dec1b824fb8f36e852 được kiểm riêng. Ba bài Lune của nhánh đó và kiểm tra tương thích UI sau khi sửa fixture đạt. Chưa thấy PR hoặc bàn giao xác nhận thay #76, nên không nhập commit này. Không đưa #79 vào. Hai place gốc của #78 vẫn là đầu vào, không mở bản Raid gốc để xác nhận gameplay vì nó còn demo.

## Tái lập

Dùng Python 3, Lune và Luau từ thư mục gốc. OUT phải là một thư mục mới ở ngoài repo. Bản UI riêng phục vụ kiểm thử thiết kế. Dùng pack_evacuation.py để có cả máy chủ và giao diện.

```sh
MAP=maps/final-evacuation
python3 scripts/pack_evacuation.py "$OUT"
luau-compile --null evacuation/src/*/*.luau tests/*.luau
for t in finalEvacuation finalEvacuationMarkers evacuation_ui evacuation_mount evacuation_contract; do
  lune run "tests/$t.luau" || exit 1
done
lune run tests/evacuation_map.luau "$MAP" evacuation
for f in "$OUT"/*.rbxlx; do lune run tests/ui.luau --evacuation-place "$f" || exit 1; done
bash scripts/check.sh
```

[Manifest](manifest.json) và [SHA256](sha256.txt) ghi nhận bản Windows. Hai lần đóng gói ra cùng byte. Đã đối chiếu 26/26 Source mỗi place với commit, 54/54 marker với CSV và kiểm tra phần ngoài mã chèn. FirstView gốc được giữ trong Lobby. Raid loại RaidRouteDemo. Không đóng gói StudioPreview hay dữ liệu thử. Lune cảnh báo về AssetContentMap khi đọc Terrain nên không dùng nó để ghi lại bản đồ.

## Kết quả

| Môi trường | Thao tác và kết quả |
|---|---|
| PASS kiểm tra tự động | Các lệnh trên đạt. 30 nhóm kiểm thử cũ, 29/29 Source LastCore giữ nguyên. Kiểm thử giao diện trên place với 1366×768, 705×338, 874×402 dùng môi trường giả lập. |
| PASS kiểm tra module trực tiếp trong Studio | Cả hai place có PlaceId 0. ServerScriptService nạp được Raid và Markers, lấy Contract trong ReplicatedStorage. Bind đủ 8 điểm Lobby và 46 điểm Raid. |
| PASS phạm vi Lobby | Đặt nhân vật tại từng điểm để kiểm 7 trạm. Server từ chối Kho ở xa và điểm tàu sai bản đồ. Nút Chợ trên PC mở bảng, server xác nhận tuyến shop và lệnh mua bị khóa. Công cụ truy cập client Lobby cuối mất kết nối, kiểm lại trực tiếp qua cửa sổ Studio. Không kiểm giao dịch thật. |
| PASS phạm vi Raid F7 | Hai máy khách Studio cùng ở đội A, 14 vị trí còn lại được bổ sung tạm trong bộ nhớ máy chủ thử. Hai bên mở/đóng Ba lô, Index. Tua đồng hồ máy chủ để kiểm 90/150. Chưa hiện pin ở 179,38 và 179,50 giây. Tàu C hiện ở 180,33 và 181,13. Thử vị trí sai B, đúng C, ngắt/kết nối lại trong bộ nhớ. Chỉ nhận trạng thái chờ quyết định lên tàu. Mốc 360 xóa pin và hiện kết quả chờ. Đã ép thông báo cũ hiện trước mốc 360, cả hai máy đều ẩn khi mở bảng. Dừng hai lần chỉ cleanup một lần, giữ 16 biên nhận chờ. |
| PASS mô phỏng | Bốn đội × bốn vị trí, A↔C và B↔D, sai đội, không đội, trùng revision, 179/180 và 360, hủy và dọn phiên. Không suy rộng thành 16 client thật. |
| PASS giới hạn điện thoại | Studio A06 705×338 trên e572136. Nút đánh cũ không hiện lại khi đổi sang cảm ứng. Đã thu nhỏ lời nhắc trạm để tránh thanh trạng thái. Bản cuối bổ sung ẩn thông báo khi bảng chiếm quyền nhập và chạy lại kiểm thử giao diện giả lập cùng F7 PC. Chưa thử máy thật. |

Lỗi đã tái hiện và sửa gồm fixture phụ thuộc cây module cũ, nút đánh hiện khi đổi thiết bị, HUD trống ở sảnh, người đã ngắt kết nối vẫn được xét cửa thoát, mốc hết giờ trước nhịp cập nhật và thông báo che kết quả. Studio cũng báo lỗi plugin ForgeGUIConnect và Assistant. Chúng không nằm trong cây script đóng gói. Không thay đổi plugin trên máy.

## Điều kiện còn thiếu

- Pmy cần bàn giao đường chuyển hai place trong môi trường cách ly và xác nhận danh sách người chơi do máy chủ cấp. Chưa có luồng ghép trận, xử lý người vào muộn đầy đủ hoặc tái kết nối qua máy chủ mới. Raid đợi đủ 16 người. Bài thử thêm vị trí không phải chế độ chơi.
- Snapshot v2 chỉ đọc. Cần nối dữ liệu kho, hành trang, đồ nhặt và quyền giao dịch thật, khóa lệnh sai trạm, thử yêu cầu trùng và phản hồi từ chối. Các nút bị khóa không xác nhận giao dịch thành công.
- Phát cần chốt điều kiện lên tàu, bảo hiểm và cách tính thưởng. Chưa ghi tiền hoặc vật phẩm. Chưa kiểm Teleport, lưu/đọc lại hồ sơ cách ly, điện thoại thật và 16 người thật. Không dùng DataStore thật, không publish.
- Chạy lại trên cùng manifest sau mỗi thay đổi rồi mới xét gộp. Giữ bản đồ gốc, cấp quyền cho hai place thử riêng khi có môi trường phù hợp.
