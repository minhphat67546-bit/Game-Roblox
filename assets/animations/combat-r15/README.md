# LastCore · Bốn animation chiến đấu R15

Gói chuyển động chờ duyệt sau SW01 v2. Mở [bản Blender chỉ có rig](LastCore_Combat_R15_Actions.blend) bằng Blender 4.5.18 LTS. Chọn scene theo mã clip ở góc trên bên phải, bấm Space để xem. Mỗi clip dùng 60 FPS, tính cả hai đầu đoạn.

| FBX | Động tác | Weapon / Item | Frame | Mốc hình ảnh |
|---|---|---|---|---|
| [ST01](ST01_R15_60Hz.fbx) | Trượng băng | 2 / 15 | 0–45 | Contact 24 |
| [BW01](BW01_R15_60Hz.fbx) | Cung nhật thực | 3 / 16 | 0–60 | Nock 24, Hold 37, Release 42 |
| [DG01](DG01_R15_60Hz.fbx) | Dao găm | 4 / 17 | 0–21 | Contact 10 |
| [UN01](UN01_R15_60Hz.fbx) | Tay không | 0 / — | 0–16 | ImpactPreview 8 chỉ để duyệt hình |

## Chỉnh sửa và xuất

- Chọn `<mã>_R15_Controls` rồi chuyển sang Pose Mode để chỉnh Action `Editable FK`. Hai target IK giữ cổ chân khi đứng. Bật biểu tượng mắt trong Outliner để xem target và rig `<mã>_R15_Deform` đang ẩn.
- Action `Deform bake 60 Hz` là bản chụp tại lúc xuất. Sau khi sửa FK, làm trên bản sao, bật các constraint `FK transfer (enable for re-bake)` của rig deform, bake pose bằng Visual Keying từng frame rồi tắt constraint để kiểm lại. Chỉ xuất rig deform 16 xương, một take, +Y lên, −Z về trước, bước 1, không thêm leaf bones. Kiểm lại bind và nhập lại FBX trước khi dùng.
- [JointSpace](LastCore_Combat_JointSpace.json) lưu C0, C1 và mẫu Motor6D theo công thức `Part1 = Part0 * C0 * Transform * C1:Inverse()`. Track `swing_weld_C0` đặt chuôi theo tay phải. Track nock của cung chỉ dùng để xem trước. Khi sửa pose cần đồng bộ lại JSON và [manifest SHA-256](LastCore_Combat_Manifest.json).
- Giữ cửa sổ gameplay tay không 0,26 giây. Clip dài 16/60 giây. Mốc hình ảnh không cấp quyền gây sát thương. Đối chiếu cue của [PR #68](https://github.com/minhphat67546-bit/Game-Roblox/pull/68) khi ghép.

## Bằng chứng và giới hạn

| Trạng thái | Phạm vi |
|---|---|
| PASS | Log gói gốc ghi Blender reimport 4/4, exit 0. Lần lượt 46, 61, 22 và 17 mẫu. Sai số vị trí tối đa dưới 0,00005 stud. Bốn FBX và JointSpace khớp SHA-256 gốc. |
| PASS | Đã mở lại bản Blender tách riêng. Cả 146 mẫu tư thế FK và deform, các keyframe và marker khớp bản dựng gốc. |
| BLOCKED | Chưa xác minh trong Studio. Baseline `68f2777c` thiếu `scripts/import_weapon_motion.py`. Chưa ghép runtime, chưa có AnimationId, chưa kiểm Bodycam, mobile hoặc hai client. Mesh override trả HTTP 401 trong lần dựng ban đầu. Chưa xác minh độ khớp của vũ khí thật. |

Nhóm LastCore tự tạo chuyển động. Bản này giữ dữ liệu xương tương thích R15. Đã loại mesh cơ thể, đạo cụ, font, cảnh duyệt, ảnh và video vì chưa xác nhận quyền chia sẻ hình học. Manifest ghi các phép đo với đạo cụ thay thế từ lần dựng gốc. Không kèm kit hoặc script.

Bước kế tiếp sau khi duyệt là thử adapter trên nhánh QA riêng, kiểm nhịp trả về idle, chạy, trượt, đổi vũ khí và hồi sinh ở cả máy tấn công lẫn máy quan sát.
