# Margin Bay · Hội thoại và nhà phố khu A, B

## Gọi phở ở Bếp Rita

Lời thoại nằm cạnh người bán. Màu bảng tên lấy theo từng tiệm. Thẻ mua hiện giá và các chỉ số được cộng từ chính dữ liệu của món. Chọn bằng chuột hoặc phím số, nhấn **Space** để đọc cả câu và **Esc** để đóng.

![Bếp Rita bằng tiếng Việt](chat-pho.jpg)

Đổi tiếng ở **Esc → Cài đặt → Ngôn ngữ cửa hàng**. Bốn tiệm khu A dùng chung lựa chọn này cho cả bảng trong tiệm và hội thoại.

![Rita’s Diner in English](chat-rita.jpg)

| Mina Market | Margin Brew |
| --- | --- |
| ![Mua mì và nước ở Mina](chat-mina.jpg) | ![Gọi cà phê đá](chat-cafe.jpg) |
| **Tech 24/7** | **Quầy Barry ở chợ** |
| ![Mua nước tăng lực](chat-tech.jpg) | ![Xem tủ hàng của Barry](chat-barry.jpg) |

Ở khu B, quầy Barry, báo Margin Prints, bảng tin Bay Wire và sổ tay Chartwell dùng chung cài đặt ngôn ngữ. Tại quầy không có người đứng nói, ô chữ không có đuôi chỉ vào khoảng trống. [Xem cùng góc tại quầy Barry bằng tiếng Anh](chat-barry-en.jpg).

## Từ mặt đường nhìn lên

**Trái** là bản [e13cf51](https://github.com/VietCodeBug/Trading_Game/commit/e13cf51914b12a9f65cfc03b5c1efd79b0f4e9f2). **Phải** là bản có nhà phố mới. Mỗi cặp giữ cùng vị trí, hướng camera góc nhìn thứ nhất, FOV 72°, trời quang và cùng giờ trong game. Các ảnh chụp trực tiếp ở 1280 × 800 trong Godot 4.7.2 trên Linux, OpenGL Compatibility với Mesa llvmpipe. Ẩn HUD khi chụp đường phố. Bấm vào từng ảnh để phóng to.

### Khu A · 15 giờ 17

Mina Market và Margin Brew có số tầng khác nhau. Hai nhà nối nhau bằng đường dây phía trên biển tiệm. Ban công lùi vào, có chỗ cho chậu cây và điều hòa.

![Phố Mina Market và Margin Brew trước và sau](brew.jpg)

![Mặt đứng Mina Market nhìn qua đường](mina.jpg)

Ở phía đối diện, tầng trên Bếp Rita dùng tông đất nung, còn Tech 24/7 dùng viền xanh xám.

![Bếp Rita và Tech 24/7 trước và sau](diner.jpg)

### Khu A · 19 giờ 15

Cửa kính chuyển từ phản chiếu trời ban ngày sang ánh sáng từng phòng theo chu kỳ có sẵn.

![Đèn phòng phía trên các cửa hàng](night.jpg)

### Khu B · 15 giờ 17

Hai căn sau chợ dùng cùng kiểu ban công và mái với khu A. Tranh ở hai đầu dãy nhà lấy từ bộ tranh địa phương của game. Các quầy và lối đi giữ nguyên vị trí.

![Nhìn từ phía bến về chợ](west.jpg)

![Dãy nhà sau hai quầy](stalls.jpg)

![Đường trở về từ bến](return.jpg)

## Kiểm tra

Sáu bộ kiểm tra trên Linux đạt 281/281, gồm 95 kiểm tra giao diện và model, 97 kiểm tra ngôn ngữ, 48 kiểm tra hoạt động khu A và B, 41 kiểm tra đi bộ ở các tiệm và tuyến quảng trường – chợ – bến.

Kịch bản [street_dialogue_qa.gd](../../../tests/street_dialogue_qa.gd) kiểm tra hiển thị song ngữ, góc đứng lệch, chọn bằng chuột và bàn phím, mua đúng một lần, đóng thoại và các model mới. [Nguồn model và cách dựng lại bằng Blender](../../../game/assets/harbor/SOURCES.md#flats-above-the-shops-and-market). Chưa đo FPS trên Windows.
