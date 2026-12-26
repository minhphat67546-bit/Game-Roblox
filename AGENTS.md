# LastCore — hướng dẫn chung cho mọi kỹ sư

Đọc tệp này trước khi làm việc. [Quy trình bàn giao](docs/TEAM-HANDOFF.md) · [UI contract](docs/ui/README.md) · [Kho tài nguyên dùng lại](docs/RESOURCE-CATALOG.md). Với nhiệm vụ tái sử dụng tài nguyên hoặc bàn giao, dùng repo-local skill [`lastcore-resource-reuse`](.agents/skills/lastcore-resource-reuse/SKILL.md) nếu môi trường hỗ trợ; AI web đọc file này và issue khi không tự phát hiện skill.

## Một nguồn thật
- GitHub là nguồn code và asset chính thức. Phát chốt một SHA trên `main` làm baseline phát triển; #63 là đợt đồng bộ đầu, runtime Astra đã kiểm thử tại `2e2daf7` cùng place đã khớp. `main` là mốc phát triển, không phải xác nhận release. Mỗi đợt mới, kỹ sư fork từ SHA main đã chốt; Astra đặt tên nhánh QA tích hợp riêng. Không dùng file place cũ trên main làm baseline nếu source đã tiến xa.
- Mỗi issue có một chủ sở hữu, base SHA, phạm vi file và tiêu chí đạt. Tạo nhánh riêng đúng base, PR diff nhỏ; nếu base thay đổi, cập nhật/rebase có kiểm soát và chạy test delta. Không force-push nhánh chung, merge main, publish hay sửa map/GF05 khi chưa có lệnh riêng.
- Luau ở `src/` là runtime. HTML/Figma chỉ là tài liệu duyệt thiết kế; asset gốc, ID, tên và thông số công khai trong repo là dữ liệu dùng chung. Không chép lại code hay tạo song song một hệ thống đã có.
- Place QA được đóng gói riêng từ exact source; ghi SHA commit, SHA256 file và kết quả test. Không commit place dung lượng lớn hay chia file riêng tư ngoài người được phép.

## Trách nhiệm
| Vai trò | Bàn giao bắt buộc |
|---|---|
| Ptpt (UI/UX) | Thiết kế đã duyệt + patch Luau/asset chạy được, dùng component cũ; test giao diện và mock dữ liệu. |
| Pmy (gameplay) | Server là nguồn thật: schema/remote, xử lý, test race/authority; cộng tác UI bằng hợp đồng dữ liệu và fixture. |
| Astra (tích hợp/QA) | Review patch, xác minh SHA, chạy test, build; không dựng lại UI/asset/feature nếu thiếu handoff. Trả issue BLOCKED về chủ sở hữu. Dừng Play và kết thúc sau báo cáo. |
| Phụng (Studio/map QA) | Test thiết bị, hai client, kiểm tra map khi được mở đợt; báo PASS/FAIL/BLOCKED theo SHA. |

## Tiết kiệm tài nguyên
1. Đọc issue, diff/base và 2–5 module liên quan trước; không nạp cả repo/Obsidian hay ảnh nhúng trong prompt. Lọc symbol/diff bằng git/grep; đọc tối đa 1–3 note LihFolk liên quan (ví dụ Safe Areas, Mobile Optimization, Data Loss Prevention hoặc Remote Abuse).
2. Tra kho tài nguyên trước khi tạo bất kỳ asset mới; chỉ đọc đúng manifest/asset/mẫu cần dùng. Tái sử dụng component/hợp đồng/công cụ hiện có; thay đổi nhỏ, test tái hiện trước khi sửa lỗi. Chỉ cập nhật token thiết kế đã được Phát duyệt. Figma/Meshy không cần chạy lại nếu asset/mẫu đã có; không tự tiêu credit.
3. Kiểm tra rẻ bằng Python/Lune/Luau, sau đó mới Studio theo đợt. Dùng test mô phỏng để kiểm tra logic; không coi đó là test thiết bị thật hoặc DataStore thật. Không gửi DataStore thật; rejoin chỉ trong experience thử tách biệt được Phát duyệt.
4. Khi kết thúc: issue, base/head SHA, file thay đổi, phương pháp, lệnh/exit code, ảnh/log nếu có, PASS/FAIL/BLOCKED. Không claim PASS khi chưa chạy. Chỉ đặt một artifact chuẩn mới sau khi đối chiếu Source/place, không nhân bản build cho mỗi PR.

## UI nhanh
- Tái sử dụng `FlightHUD`, `PackStyle`, `PackLayout`, `PackMenu`, `Journal`, `TradeUI`, `LootHUD`; xem registry trong docs/ui.
- `python3 scripts/check_ui_contract.py`: palette snapshot khớp source. `--place <file.rbxlx>`: đối chiếu toàn bộ Source của chính file đó và in SHA256.
- Khi đổi palette đã duyệt: sửa bảng `FlightHUD.theme` rồi chạy `python3 scripts/check_ui_contract.py --write-tokens`; commit cả hai. Thiết kế HTML/Figma phải dùng cùng palette, không giả dữ liệu.
- `python3 tests/test_ui_contract.py` và test Lune mục tiêu; `bash scripts/check.sh` trên checkout QA đóng gói để chạy full gate.
