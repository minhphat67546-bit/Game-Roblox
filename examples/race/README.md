# Đảo Mây

Game vượt chướng ngại vật trên Roblox với 5 cổng và 18 cú nhảy. Qua vạch trắng để bắt đầu tính giờ. Đi theo mũi tên và băng qua vùng sáng bên dưới từng cổng theo thứ tự. Nếu rơi, bạn trở lại cổng gần nhất và đồng hồ vẫn chạy. Khi về đích, chọn **Chơi lại** để thử phá kỷ lục của mình trong phiên hiện tại.

## Chơi thử trong Roblox Studio

Nếu đã có tệp `DaoMay.rbxlx`, mở tệp bằng **File → Open from File** và bấm **Play** (F5). Trên máy tính, dùng WASD để di chuyển và phím cách để nhảy. Trên điện thoại, dùng cần điều khiển và nút nhảy mặc định của Roblox.

## Tạo tệp từ mã nguồn

Dùng [Rojo 7.8.0](https://github.com/rojo-rbx/rojo/releases/tag/v7.8.0) và [Lune 0.11.2](https://github.com/lune-org/lune/releases/tag/v0.11.2) trong PATH. Chạy từ thư mục gốc của kho mã.

```sh
lune run scripts/build.luau
lune run tests/course.luau
```

Mở `build/DaoMay.rbxlx` để thấy sẵn bản đồ trong Studio. Tạo lại tệp sau khi thay đổi mã. Thư mục `build/` chứa kết quả được tạo tự động nên hãy lưu các chỉnh sửa thủ công ở nơi khác.

Nếu chỉ có Rojo, chạy `rojo build -o DaoMay.rbxlx`. Bản này dựng đảo khi bấm **Play**. Để đồng bộ mã khi phát triển, chạy `rojo serve` rồi kết nối plugin Rojo với một dự án trống trong Studio, không có Baseplate hay SpawnLocation khác.

## Chỉnh sửa và kiểm thử

- `src/server/Course.luau` chứa tọa độ bệ nhảy và hình dáng các đảo. Phần tử cuối của mỗi hàng trong `stages` là đảo có cổng.
- `src/server/Main.server.luau` theo dõi vị trí nhân vật, hồi sinh và xử lý yêu cầu chơi lại.
- `src/server/Race.luau` quản lý thứ tự cổng, thời gian và kỷ lục riêng của từng người. Chạy `luau tests/race.luau` bằng [Luau CLI](https://github.com/luau-lang/luau/releases/tag/0.750) để kiểm thử.
- `src/client/Hud.client.luau` hiển thị thời gian, tiến độ và bảng kết quả.

Bài kiểm tra bản đồ ước tính tầm nhảy với tốc độ chạy 16 và vận tốc nhảy 50. Khi thử trong Studio, hãy đi hết đường đua, thử rơi sau cổng đầu và kiểm tra đồng hồ khi chơi lại. Dùng chế độ **Server & Clients** với hai người để kiểm tra tiến độ riêng.
