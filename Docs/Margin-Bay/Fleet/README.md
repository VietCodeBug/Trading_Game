# Xe đường phố Margin Bay

**Bên trái** là bản [3697948](https://github.com/VietCodeBug/Trading_Game/commit/369794853aaf7936e4c6fc5afeeee1bc428195f2). **Bên phải** là bản thay xe. Bấm vào từng ảnh để xem lớn.

## Nhìn từ mặt đường

Hai góc này giữ tất cả xe ở vị trí xuất phát. Trước Mina Market, xe hatchback xanh bạc hà đỗ bên lề, xe thể thao đỏ đi ở làn bên cạnh. Phía đối diện có chiếc SUV màu cát với giá nóc.

![Trước và sau tại Mina Market](mina.jpg)

![Xe đỗ phía bên kia đại lộ](park.jpg)

## Bảy xe lưu thông

Để so dáng từng xe, mình tạm dừng xe trên làn và ẩn các xe đang chạy khác khi chụp. Vẫn giữ các xe đỗ và cảnh phố. Bố trí này chỉ dùng cho ảnh so sánh.

### Taxi và xe trung chuyển

![Taxi vàng trước Mina Market](gold.jpg)

![Xe trung chuyển trên đường xuống bến](shuttle.jpg)

### Giao hàng

![Xe giao hàng có người lái đội mũ bảo hiểm](scoot.jpg)

![Bán tải với thùng gỗ và dây chằng](truck.jpg)

![Xe tải nhẹ chở kiện](cargo.jpg)

### Xe cá nhân

![Sedan xanh và cửa kính phản chiếu](hero.jpg)

![Xe thể thao đỏ](sport.jpg)

## Xe thuê

![Từ chỗ ngồi của IAN nhìn về Bếp Rita](ride.jpg)

| Xe thuê tại vạch qua đường | Xe giao hàng đỗ cạnh quầy |
| --- | --- |
| ![Xe thuê xanh ngọc](rental.jpg) | ![Xe giao hàng đỗ trên hè](side.jpg) |

Gương dùng hiệu ứng phản chiếu cách điệu. Mặt đồng hồ là chi tiết trang trí. Xe giao hàng chỉ có người lái khi lưu thông.

## Khi trời tối

![Xe thể thao chạy qua xe đỗ lúc 19 giờ 30](night.jpg)

![Xe trung chuyển lúc 19 giờ 15](dusk.jpg)

![Sedan xanh lúc 19 giờ 30](lights.jpg)

## Nguồn và kiểm tra

- Ảnh chụp trực tiếp trong Godot 4.7.2 trên Linux, OpenGL Compatibility với Mesa llvmpipe. Mỗi cặp dùng cùng vị trí, hướng nhìn, FOV 72°, ảnh gốc 1280 × 800, trời quang và cùng giờ. Ảnh ban ngày chụp lúc 15 giờ 17. Ẩn HUD khi chụp.
- Tám thân ô tô được chỉnh từ bộ CC0 của Rgsdev. Hai mẫu xe máy và người giao hàng được dựng riêng bằng Blender. Xem [giấy phép, nguồn và cách dựng lại](../../../game/assets/district_a/FLEET.md).
- [Kiểm tra model](../../../tests/bay_fleet_qa.gd) đạt 46/46. [Kiểm tra giao thông](../../../tests/district_a_traffic_qa.gd) chạy 4.800 bước, đủ 7 xe rời và quay lại, đủ 6 pha đèn, 0 vi phạm. [Kiểm tra khu A](../../../tests/district_a_qa.gd) đạt 24/24.
- Chưa đo FPS trên Windows.
