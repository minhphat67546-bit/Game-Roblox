# LastCore — một quy trình cho mọi hệ thống

Mục tiêu: mỗi kỹ sư tạo thay đổi có thể tích hợp; Astra không viết lại sản phẩm đã bàn giao. Không thay gameplay hiện có bằng quy trình này.

## Hợp đồng bàn giao
Mỗi issue/PR phải nêu **base SHA → head SHA**, chủ sở hữu, file/symbol, source/asset gốc, trạng thái duyệt, interfaces, test nhỏ nhất, ca còn chờ. Ưu tiên một patch chạy được thay vì chỉ ảnh/demo. Nếu chưa có code/asset dùng được, đánh dấu DESIGN ONLY hoặc BLOCKED, không “hoàn thiện” bằng bản dựng khác.

| Hệ thống | Nguồn chính thức và phần bàn giao | Gate trước tích hợp |
|---|---|---|
| UI/HUD | `src/client/` Luau + palette snapshot + asset gốc có truy vết; Figma/HTML là preview. Owner Ptpt. | UI/drag/feedback, mouse/keyboard/touch, safe areas, fallback. |
| Gameplay | `src/server/` và phần dữ liệu `src/shared/`; Pmy cung cấp state, remote action, validation, fixture; client chỉ render và gửi intent. | Inventory/persistence/journey, contention/replay, quyền, 2 hồ sơ riêng. Không thay loot/cost/balance ngoài yêu cầu. |
| Animation | Module/clip hiện có và asset ID đã xác minh, owner feature tạo patch dùng lại rig/clip, ghi rig, trigger, timing, version và quyền; Hoàng chỉ thực hiện phần được Phát giao. | R6/R15 nếu hỗ trợ, đổi vũ khí, death/respawn, interruption, actor/observer, feedback. |
| 2D | `assets/items/` và bảng item ID/tên/hash; dùng pipeline pack hiện có, không tạo lại ảnh hoặc nhầm icon giữa item. Ptpt + Pmy. | thumbnail/itemCatalog, alpha, ID, fallback, chưa khám phá không lộ màu. |
| 3D | Asset gốc có ID/quyền/số poly/đơn vị/origin/collision/texture; chỉ thay đúng asset đã duyệt. | Import đúng scale/pivot, mobile FPS/mesh collision, kiểm thử trong place riêng. Không tự phát sinh Meshy credit. |
| Âm thanh | Playlist và asset ID được Phát cung cấp/duyệt trong source; không tái thêm ID đã loại, không tải nhạc không được cấp quyền. | Sound lifecycle, âm lượng, playlist; so source với build. |
| Map / Studio | Place QA, source và asset đã khớp SHA; Phụng kiểm thử trong bản sao. Local map/GF05 của Phát không ghi đè. | Route/collision, 12 căn cứ, FPS, hai client; chỉ sửa map khi được Phát mở phạm vi. |

## Tích hợp lặp lại theo lô
1. Phát chốt SHA trên `main` làm mốc phát triển đồng nhất; mỗi owner tạo nhánh từ SHA đó, mở PR vào nhánh QA tích hợp mới do Astra giữ, không tự merge main. #63 đã đồng bộ source/place QA ban đầu; các thay đổi sprint #66 vẫn riêng.
2. Reviewer chỉ xem diff, hợp đồng và test liên quan. Nếu có thể cherry-pick/merge patch trực tiếp thì làm vậy; nếu thiếu runtime code hoặc asset thì trả lại owner, không tự dựng lại. Xử lý xung đột tại đúng file, không copy cả hệ thống.
3. Astra kiểm tra SHA, chạy `python3 scripts/check_ui_contract.py` và test chuyên biệt. Khi đóng build QA trên checkout cách ly, làm theo pipeline của #63: `python3 scripts/build.py` rồi `python3 scripts/pack_item_ui.py LastCore.rbxlx LastCore-QA.rbxlx` (Pillow hoặc ImageMagick); đưa file đã pack vào checkout QA với tên LastCore.rbxlx để full gate; không ghi đè file làm việc của Phát.
4. Chạy `python3 scripts/check_ui_contract.py --place LastCore-QA.rbxlx` trên source đúng head (hoặc dùng tên file đã pack thực tế), `bash scripts/check.sh` và test bổ sung liên quan. Guard đối chiếu tất cả Source, không kiểm chứng gameplay/map/ảnh/thiết bị thật; ghi hash, so non-Source nếu không đổi map/asset.
5. Báo cáo PASS/FAIL/BLOCKED và file QA duy nhất. Phụng chạy ca chưa đủ evidence tại đợt QA chung. Không dùng kết quả SHA cũ làm bằng chứng SHA mới.
6. Phát quyết định merge main/publish sau gate còn thiếu; không bypass bảo vệ.

## Hợp đồng dữ liệu và quản lý thay đổi
- Pmy nêu tên state/field, type, defaults, authority, lifecycle, revision/ID và validation; fixture phải gồm success, partial, failure, stale/replay khi phù hợp. Không đưa giá trị giả vào runtime để giống mockup.
- Ptpt dùng dữ liệu đó, giữ interface callbacks và hit regions; query đúng component. Cần thay interface thì mở issue chung trước, để cả hai review cùng một diff.
- Khi mẫu giao diện đổi, thay component và token/asset tương ứng, không làm lại layout khác. Khi ID/asset đổi, cập nhật mapping/hash và test tương ứng, không dựng lại art. Khi API đổi, cập nhật fixture/test và cả bên cung cấp/tiêu thụ trong cùng hợp đồng.
- Obsidian/LihFolk là kiến thức tham chiếu, không phải nguồn code; plugin hỗ trợ theo nhu cầu, không chạy lại quy trình tạo asset đã có. Dùng log thực để đo token, không hứa mức tiết kiệm cố định.
