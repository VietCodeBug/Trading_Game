# Margin Bay · Bán đảo Cảng

Ảnh dưới đây lưu lại bản dựng đầu tiên. [Xem bản nâng cấp và so sánh cùng góc máy](../PortDetail/README.md).

[Video bay qua cảng · 8 giây](port.mp4?raw=true) · [Mặt bằng 3D](plan.jpg) · [Bản đồ GPS](map.jpg) · [Mô hình GLB](../../../game/assets/harbor/east_port.glb?raw=true) · [Bản phác ban đầu](../PortPlan/README.md)

[![Tàu hàng, hai cần cẩu và đường vòng ở đầu bến](cargo.jpg)](cargo.jpg)

**Trong game**, mở sổ tay bằng **M**, chọn **C · Bán đảo Cảng** để ghim cổng. Từ nhà trọ, qua ngã tư và đi dọc vỉa hè phía sân Big Al đến Cầu Sắt. Từ chợ đêm, xuống Chartwell và rẽ trái khi nhìn ra biển để lên kè gỗ.

[![Bay từ sân quán LIQUIDITY qua bến hàng](port.gif)](port.mp4?raw=true)

## Hai đường vào cảng

| Từ Phố Trọ qua Cầu Sắt | Từ Chartwell theo kè dành cho người đi bộ |
| --- | --- |
| [![Lối đi trên cầu](bridge.jpg)](bridge.jpg) | [![Kè nối B với C](shore.jpg)](shore.jpg) |

Hai làn xe qua cầu dẫn tới ngã tư cảng, bãi vật liệu và vòng quay đầu cạnh tàu. Xe nhường người đi bộ tại lối sang bến phà. Phần đường vòng ngoài Phố Trọ và bãi quay xe ở chợ vẫn thuộc [phương án 2D](../PortPlan/README.md).

[![Toàn cảnh từ phía nam bán đảo](main.jpg)](main.jpg)

## Một vòng quanh bán đảo

| Cổng cảng và radar | Sân khui container |
| --- | --- |
| [![Nhìn qua cổng cảng](radar.jpg)](radar.jpg) | [![Ba dãy container](auction.jpg)](auction.jpg) |
| **Bến phà phía bắc** | **Quán LIQUIDITY bên vịnh** |
| [![Cầu phà](ferry.jpg)](ferry.jpg) | [![Mặt tiền quán](coffee.jpg)](coffee.jpg) |
| **Từ quầy nhìn ra biển** | **Lối về kho 07** |
| [![Nội thất quán](inside.jpg)](inside.jpg) | [![Đường dạo lúc chiều muộn](sunset.jpg)](sunset.jpg) |

[![Quán LIQUIDITY khi đèn bật](evening.jpg)](evening.jpg)

## Năm điểm ghim

Bản đồ có cổng cảng, sân khui, LIQUIDITY, bến phà và ụ tàu hàng. Bản dựng này mở đường đi bộ, xe lưu thông và không gian quán. Sân khui, phà và quầy hàng chưa có hoạt động giao dịch hoặc nhận việc.

[![Sổ tay khu C và đường đến bến phà](map.jpg)](map.jpg)

## Kiểm tra trong Godot

Ảnh và clip lấy trực tiếp từ cảnh game trên Linux với Godot 4.7.2, OpenGL Compatibility, Mesa llvmpipe. Clip ghép từ 96 khung hình camera tự do, phát ở 12 hình/giây. Chưa đo FPS trên Windows.

- [Đi bộ](../../../tests/district_c_qa.gd) đạt 199/199 kiểm tra. Nhân vật đi ở góc nhìn thứ nhất từ cửa nhà trọ đến cảng, qua sân khui và bến phà, vào quán, ra đường dạo, về Chartwell rồi đi ngược lại qua cầu.
- [Giao thông](../../../tests/port_traffic_qa.gd) mô phỏng 14.400 bước ở 60 Hz. Cả bốn xe đi hết tuyến cảng và quay về. Bài thử ghi nhận xe dừng nhường đường, không có lần nhảy vị trí hoặc va chạm trên đoạn kiểm tra.
- [Bản đồ và lưu game](../../../tests/port_map_qa.gd) thử đổi giữa B và C, mở bản đồ tại bến phà, lưu bằng F5 rồi tải bằng F9. Nhân vật về đúng cầu phà và còn điểm ghim cổng cảng.
- [Nguồn và cách dựng lại](../../../game/assets/harbor/SOURCES.md#east-port) gồm script Blender và dữ liệu tọa độ. Godot bổ sung cây, nước, ánh sáng, kho cũ và tàu ở bến phà khi chạy game.

```sh
godot --headless --fixed-fps 60 --script tests/district_c_qa.gd
godot --headless --fixed-fps 60 --script tests/port_traffic_qa.gd
godot --headless --fixed-fps 60 --script tests/port_map_qa.gd
```
