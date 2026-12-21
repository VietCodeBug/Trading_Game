# Margin Bay · Từ mặt phố vào cửa hàng

[**Đổi tiếng Việt và tiếng Anh trong cửa hàng**](Language/README.md) · [So sánh bốn bảng giá và biển hiệu](Language/signs.jpg) · [Hội thoại ở Bếp Rita](Language/dialogue.jpg)

[**Phóng to bốn mặt tiền**](outside.jpg) · [**Phóng to bốn nội thất**](inside.jpg) · [Bưu cục và kho](#bưu-cục-và-kho-big-al) · [Chợ ven vịnh](#chợ-ven-vịnh)

Theo chiều đọc từ trái sang phải, hàng trên là Margin Brew và Bếp Rita. Hàng dưới là Mina và Tech 24/7.

![Bốn mặt tiền nhìn từ phố](outside.jpg)

![Bốn cửa hàng nhìn từ phía cửa vào](inside.jpg)

## So sánh trực tiếp trong Godot

**Bên trái là bản quảng trường `a349734`. Bên phải là bản cửa hàng `a365f4f`.** Bấm vào từng ảnh để xem chi tiết. Các cặp dùng cùng camera góc nhìn thứ nhất, góc quay, vị trí, FOV 72°, thời tiết quang đãng và giờ trong game. Mỗi bên 960 × 600, chụp trên Linux với Godot 4.7.2, OpenGL Compatibility, Mesa llvmpipe. Ảnh ban ngày lúc 15h17.

### Margin Brew

Cửa vòm viền đồng, bồn hoa ở bệ cửa, kệ dưới kính và tấm biển nhỏ cạnh lối vào. Trong quán có ghế gỗ uốn, đèn treo trên bàn, cây và tranh vịnh.

![Mặt tiền Margin Brew](roaster.jpg)
![Không gian từ cửa vào](cafe.jpg)
![Góc bàn nhìn về quầy](table.jpg)
![Mặt phố lúc 19h15](evening.jpg)

### Bếp Rita

Rèm ngắn đánh dấu ô phục vụ. Bàn ăn có đũa, khay gia vị, ghế đẩu chân gỗ và đèn lồng. Lối giữa dẫn thẳng tới bếp.

![Ô phục vụ từ phố](noodles.jpg)
![Phòng ăn](dining.jpg)
![Góc nhìn từ cuối dãy bàn](bowl.jpg)
![Hàng đèn lồng lúc 19h01](red.jpg)

### Mina Market

Quầy thanh toán nhanh có mái nối vào cửa hàng. Sau kính là các khay trái cây. Bên trong, từng dãy kệ có bao bì, nhãn, nẹp giá và tranh ở đầu kệ.

![Nhìn từ góc phố](corner.jpg)
![Mái quầy và hàng trưng bày](mina.jpg)
![Từ cửa vào siêu thị](aisles.jpg)
![Nhìn gần các kệ hàng](stock.jpg)

### Tech 24/7

Các bộ máy có quạt, bàn phím và màn hình chạy hình mẫu. Đây là đồ họa trang trí độc lập với dữ liệu giao dịch của người chơi. Laptop ở bàn kỹ thuật trong nhà.

![Sau kính mặt phố](tech.jpg)
![Không gian cửa hàng](shop.jpg)
![Dãy máy trưng bày](rig.jpg)
![Cửa ra phố và bệ kính](exit.jpg)

### Bưu cục và kho Big Al

Mái bưu cục che khu lấy hàng. Cửa kho có ô lấy sáng, đèn và vạch dừng. Các điểm nhận hàng và nhận việc giữ nguyên vị trí.

![Bưu cục](post.jpg)
![Kho Big Al](warehouse.jpg)

### Chợ ven vịnh

Hai quầy có ốp gỗ ở đầu hồi, huy hiệu mặt quầy và đèn dưới mái. Vẫn nhìn được đồng hồ qua cổng chợ từ hướng bến.

![Từ bến nhìn về quảng trường](boardwalk.jpg)

## Kiểm tra và nguồn

| Bài thử | Kết quả |
| --- | --- |
| [Đi trong cửa hàng](../../../tests/shop_walk_qa.gd) | 29/29. Đi từ cửa vào khu phục vụ và quay ra ở bốn cửa hàng. Kiểm tra riêng phím E để ngồi và đứng tại ba ghế cà phê và bốn ghế quán ăn. |
| [Quầy hàng](../../../tests/shop_counters_qa.gd) | 35/35. Đối chiếu riêng 257 hình va chạm tĩnh với bản trước, không có khác biệt. |
| [Quảng trường](../../../tests/clock_plaza_qa.gd) và [tuyến bến](../../../tests/district_b_walk_qa.gd) | 16/16 và 12/12. |
| Khu A, Khu B, thời tiết và bến | 24/24, 24/24 và 11/11. |
| Forex offline | Không có bài thất bại. Khi đóng bài thử, Godot báo còn giữ hai tài nguyên âm thanh `land.wav` và `city_ambient_loop.wav`. |

Chưa đo FPS hoặc thời gian khung hình trên Windows. Các ảnh là ảnh tĩnh trong game, ẩn HUD.

[Nguồn mẫu và cách dựng lại](../../../game/assets/counters/SOURCES.md) · [Mã Blender](../../../art_source/shop_streets.py) · [Bố trí trong Godot](../../../game/city/shop_dressing.gd) · [Bản quảng trường trước đó](../Plaza/README.md)
