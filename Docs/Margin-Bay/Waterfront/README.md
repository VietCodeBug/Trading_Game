# Khu B · Hai lối xuống vịnh

![Bờ vịnh nhìn từ ngoài khơi](sweep.jpg)

Từ tháp đồng hồ, qua cổng chợ đêm rồi đi về phía mặt nước. Đến Chartwell, rẽ phải ở cuối dãy quầy. Qua Chợ Vòm và Chòi Gió, đi men theo mép nước tới Vườn Cảng. Rẽ về phía thuyền buồm để ra cầu tàu Tây hoặc qua cổng phía bắc vườn để về Đường Cây, sau Tech 24/7.

## Sổ tay

Nhấn **M** hoặc **Esc**. Chọn **Xem khu B** để phóng to bến cảng. Nhấn **Xem A + B** để xem cả hai khu. Khi mở bản đồ ở bến, các điểm dừng khu B xuất hiện đầu danh sách. GPS so sánh hai lối qua cổng chợ đêm và cổng Đường Cây.

![Đường từ chợ đêm đến cầu tàu Tây](detail.jpg)

| Trước | Sau |
| --- | --- |
| [![Bản đồ cũ](before-map.jpg)](before-map.jpg) | [![Bản đồ A và B](map.jpg)](map.jpg) |
| [![Đoạn lan can cũ ở Chartwell](before-board.jpg)](before-board.jpg) | [![Lối mới nối hai bến](board.jpg)](board.jpg) |
| [![Nền phía nam cũ](before-aerial.jpg)](before-aerial.jpg) | [![Đường bờ mới](aerial.jpg)](aerial.jpg) |

Khu B trước đây nằm trong ô 16 × 14 m. Đường bao mới trải rộng 79 m từ tây sang đông, sâu tối đa 38 m. Diện tích bên trong đường bao tăng từ 224 m² lên khoảng 1.619 m², tính cả công trình, bồn cây và lan can. Bến cũ, quầy Barry, Second Chance và tháp đồng hồ giữ vị trí.

## Góc nhìn người chơi

| Chợ Vòm lúc chiều | Chợ Vòm buổi tối |
| --- | --- |
| [![Quầy trái cây dưới mái vòm](market.jpg)](market.jpg) | [![Đèn chiều tối ở chợ](night.jpg)](night.jpg) |
| **Vườn Cảng** | **Chòi Gió** |
| [![Đài phun nước và ghế nghỉ](garden.jpg)](garden.jpg) | [![Chòi nhìn ra hải đăng](stand.jpg)](stand.jpg) |
| **Cầu tàu Tây** | **Nhìn về bờ lúc 18:15** |
| [![Lối đi lát gỗ](pier.jpg)](pier.jpg) | [![Thuyền buồm và đường bờ](sails.jpg)](sails.jpg) |

Các quầy trái cây mới là cảnh trí. Bạn có thể đi bộ, ghim GPS và tham quan. Chưa có giao dịch mới, nhiệm vụ hay NPC mới. Ảnh chụp trong Godot 4.7.2 trên Linux, renderer Compatibility, 1440 × 900. Ảnh trước và sau dùng cùng góc máy, giờ chiều và trời quang. Chưa đo FPS trên Windows.

## Kiểm tra đường đi

Bài thử dùng điều khiển góc nhìn thứ nhất, xuất phát một lần ở tháp rồi đi hai chiều qua các mốc, kiểm tra mặt sàn, chặn mép cầu tàu, hai chế độ bản đồ và vị trí ghim. Chạy từ thư mục gốc của dự án đã nhập tài nguyên.

```sh
godot --headless --fixed-fps 60 --script tests/south_quay_qa.gd
godot --headless --fixed-fps 60 --script tests/district_b_walk_qa.gd
```

[Hình học và đường GPS](../../../game/city/quay_layout.gd) · [Dựng cảnh trong Godot](../../../game/city/south_quay.gd) · [Nguồn model Blender](../../../art_source/south_quay.py)
