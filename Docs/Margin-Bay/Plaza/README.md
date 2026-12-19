# Margin Bay · Quảng trường đồng hồ

[**Mở hoặc tải MP4**](Clock-Plaza.mp4?raw=true) · [Ảnh nhìn từ trên cao](plan.jpg) · [Ảnh ban đêm](night.jpg) · [Tuyến Chartwell ở bản trước](../Walk/README.md)

[![Đi bộ từ cổng chợ qua dãy ghế, vòng qua Bay Wire rồi về cổng](Clock-Plaza.gif)](Clock-Plaza.mp4?raw=true)

Từ cổng chợ có thể đi vòng hai bên chân tháp. Rẽ phải là góc đọc tin và hai ghế nhìn vào sân. Bên trái có một ghế dưới tán cây, sát lối về phố. Lối phía bắc dẫn về phía Mina Mart.

![Quảng trường nhìn từ cổng chợ](cover.jpg)

## Trước và sau

**Trái là `93b7058`, phải là `6d2090a`.** Bấm vào ảnh để phóng to. Phía dưới ảnh toàn cảnh là cổng chợ. Bảng tin mái xanh cạnh tháp vẫn nằm ở điểm đọc Bay Wire cũ.

![Toàn cảnh quảng trường, lối phố phía trái, cổng chợ phía dưới](plan.jpg)

### Từ cổng chợ · 15h25

![Góc nhìn từ cổng, khoảng trống giữa tháp và các cụm ghế](gate.jpg)

### Lối phía bắc và phía tây · 15h25

![Nhìn về cổng chợ từ phía bắc](north.jpg)

![Từ đường cây phía tây vào quảng trường](west.jpg)

### Đứng sát sân tháp · 16h10

![Chân tháp, dải khảm 12 vạch giờ và dãy ghế phía đông](foot.jpg)

### Hướng ra chợ và chiều về từ bến · 16h00

![Lối dẫn từ sân tháp qua cổng chợ](market.jpg)

![Đồng hồ nhìn từ bến Chartwell qua cổng chợ](return.jpg)

### Trở lại cổng lúc 19h30

![Ánh sáng ở bồn cây và mái che bảng tin](night.jpg)

## Kiểm tra trong game

Godot 4.7.2 trên Linux, OpenGL Compatibility, Mesa llvmpipe. Mỗi ảnh có kích thước 960 × 600 trước khi ghép. Các cặp ảnh dùng cùng vị trí, góc, giờ, trời quang và thiết lập ánh sáng. Camera người chơi ở góc nhìn thứ nhất, FOV 72°. Riêng ảnh toàn cảnh dùng camera trực giao trên tâm tháp. [Ảnh bến lúc 17h16](sunset.png) có cùng SHA-256 trước và sau.

Video dài 15,08 giây, gồm 181 khung hình ở 672 × 420. Từ 15h25 trong game, nhân vật đi 30,88 m quanh tháp theo mặt phẳng XZ. Nhân vật xuất phát một lần tại cổng, dùng điều khiển đi bộ và đi ngang, tắt HUD. [Tọa độ theo khung hình](route.csv) ghi số khung, X, Y, Z và góc quay theo radian. Tốc độ ghi cố định 12 hình/giây. Chưa đo FPS hoặc frame time trên Windows.

| Hạng mục | File hoặc node | Bằng chứng |
| --- | --- | --- |
| Nền sân và đường vào | [DistrictAWorld](../../../game/city/district_a_world.gd) · [shader lát đá](../../../game/assets/harbor/clock_square.gdshader) · [bản đồ](../../../game/ui/gta_hud.gd) | [Sân tròn nối hai lối](plan.jpg). Giữ bệ và bốn mặt đồng hồ. |
| Ghế, bồn cây và đèn | [Nguồn Blender](../../../art_source/clock_square.py) · [cách dựng lại](../../../game/assets/harbor/SOURCES.md) | Ba bồn, ba ghế, bốn cây. 247 khối va chạm cũ giữ nguyên, thêm 10 khối ngắn theo mép bồn. Kiểm tra 9 đoạn đường của mèo và cáo bằng quả cầu bán kính 14 cm. |
| Bay Wire | [District B](../../../game/city/district_b.gd) · WireCanopy | [Mái che và đèn đọc tin](night.jpg). Giữ tọa độ, phạm vi đọc và nội dung tin. |
| Đi bộ | [Vòng quanh tháp](../../../tests/clock_plaza_qa.gd) · [tuyến Chartwell](../../../tests/district_b_walk_qa.gd) | 16/16 tại quảng trường, gồm lối bắc, lối tây, ba mép bồn và Bay Wire. Tuyến chợ và bến hai chiều đạt 12/12. |
| Hồi quy | Khu A, Khu B, quầy hàng, thời tiết, forex và giao thông | 24/24, 24/24, 35/35, 11/11. Forex không có bài thất bại. Giao thông không ghi nhận vi phạm. Một số lượt kiểm tra Khu A và forex báo còn tài nguyên khi đóng Godot. Log chi tiết của forex ghi nhận hai tệp âm thanh `land.wav` và `city_ambient_loop.wav`. |

<details>
<summary>Chạy lại từ thư mục dự án</summary>

```sh
godot --headless --editor --import
godot --headless --fixed-fps 60 --script tests/clock_plaza_qa.gd
godot --headless --fixed-fps 60 --script tests/district_b_walk_qa.gd
frames=$(mktemp -d)
godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 12 --resolution 672x420 --script tests/clock_plaza_qa.gd -- "$frames"
```

</details>
