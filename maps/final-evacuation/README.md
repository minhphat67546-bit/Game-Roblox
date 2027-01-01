# Final Evacuation · Bàn giao map 2026-12-28

**Bản phát triển mới trên nhánh này** · [Chơi thử Lobby → Raid → Lobby với 4 đội × 3 người](raid07/README.md). Phần bên dưới mô tả hai bản gốc ngày 28/12.

Phụng · Bản Studio độc lập · Base `main` tại [68f2777](https://github.com/minhphat67546-bit/Game-Roblox/commit/68f2777ca85a9270217a4f4096ca92ddf74e41bb). Mở từng file bằng **File → Open from File** trong Roblox Studio, rồi chọn **Play**. Nếu xem trên GitHub, chọn **Download raw file** trước. Hãy làm việc trên bản sao. Hai place chưa ghép với server và HUD v2, chưa publish.

| Bản đã kiểm thử | Byte | SHA-256 |
|---|---:|---|
| [Lobby Orbit · UIverse](Lobby-Orbit-UIverse.rbxlx) | 11 311 867 | `46ad3c534dcc9570bb9c6b411571943fff7b7bf499651a8f8031c41e1f8bf662` |
| [Raid Fallout · AC-BD Mini](Raid-AC-BD-Mini.rbxlx) | 18 719 504 | `3968f7da74efe8f3fa3d916a17bf2a0e7728aa9c4f1ddd1b837860a9eabc91ea` |

Kiểm tra trong thư mục này bằng `Get-FileHash -Algorithm SHA256 *.rbxlx`. Lấy SHA commit bằng `git rev-parse HEAD`.

- **Lobby** có sàn kính nhìn xuống Trái Đất, bảy trạm và một cổng Vành phố. `FirstView` chỉ đặt hướng camera ban đầu. Các bảng sơ đồ là hình tĩnh. Chưa có xử lý quầy hay chuyển place.
- **Raid** giữ 16 spawn ẩn. Play mặc định không có đội nên không có đích. `RaidRouteDemo` chỉ chạy trong Studio với dữ liệu thử. Khi ghép, bỏ demo và dùng một minimap V4 nhận dữ liệu server. Không suy ra đội từ tọa độ.
- **Dữ liệu tích hợp** nằm ở [markers.csv](markers.csv). Tra `Workspace.Map.GameplayMarkers/<folder>/<MarkerId>` theo tên hoặc tag `FinalEvacuationMarker`. Vị trí và kích thước tính bằng stud. Chín cột R là ma trận quay theo hàng. Đọc quy tắc v2 và các giới hạn trong [báo cáo kiểm thử](QA.md).

Đã kiểm Play solo trên PC và giả lập A06. Rút đúng/sai, vào trận thật, 16 người và FPS A06 vật lý còn **BLOCKED**. Hai file này không thay `LastCore.rbxlx` hay runtime ở `src/`.
