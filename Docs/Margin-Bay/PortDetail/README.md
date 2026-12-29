# Khu C · Một vòng Bán đảo Cảng

[Video so sánh 6 góc · 19,5 giây](compare.mp4?raw=true) · [Toàn cảnh bán đảo](main.jpg) · [Bản đồ và hai lối vào](../Port/README.md) · [Cách dựng lại](../../../game/assets/harbor/SOURCES.md#port-details)

[![Lối vào LIQUIDITY và la bàn lát nền](mosaic.jpg)](mosaic.jpg)

Từ Phố Trọ, đi theo vỉa hè qua Cầu Sắt. Qua cổng có hình mỏ neo, nhìn thẳng sẽ thấy mái đỏ và biểu tượng thùng hàng. Rẽ phải ở sân la bàn để vào LIQUIDITY. Từ Chartwell có thể đi theo kè gỗ tới khu vườn ven biển.

## Sáu góc trước và sau

Bấm vào từng ảnh để xem đủ kích thước. Ảnh lấy trực tiếp trong Godot ở cùng vị trí, hướng nhìn, góc mở camera và thời tiết quang đãng. Năm cặp đầu ở tầm mắt người chơi, cặp cuối nhìn từ trên vịnh.

| Trước · [a05bb09](https://github.com/VietCodeBug/Trading_Game/commit/a05bb0932155b9cd36375180644d18bd4350aa2e) | Sau |
| --- | --- |
| [![Sân container cũ](before/yard.jpg)](before/yard.jpg) | [![Giàn thép, xe nâng, làn xếp hàng và mái lấy sáng](yard.jpg)](yard.jpg) |
| [![Bến phà cũ](before/terminal.jpg)](before/terminal.jpg) | [![Quầy vé và vạch dẫn đến cầu phà](terminal.jpg)](terminal.jpg) |
| [![Quán cũ](before/coffee.jpg)](before/coffee.jpg) | [![Tủ bánh, bàn ghế, máy pha và sàn gỗ](coffee.jpg)](coffee.jpg) |
| [![Lối dạo cũ](before/park.jpg)](before/park.jpg) | [![Cây cam, ghế nghỉ và giàn hoa](park.jpg)](park.jpg) |
| [![Đuôi tàu cũ](before/dock.jpg)](before/dock.jpg) | [![Cửa buồng lái, dây neo, phao cứu sinh và đệm chống va](dock.jpg)](dock.jpg) |
| [![Bờ vịnh cũ](before/south.jpg)](before/south.jpg) | [![Sân quán và vườn ven vịnh](south.jpg)](south.jpg) |

## Dọc bờ vịnh

[![Giàn hoa bên quán](garden.jpg)](garden.jpg)

| Nhà đấu giá | Chỗ chờ phà |
| --- | --- |
| [![Toàn cảnh sân hàng](hall.jpg)](hall.jpg) | [![Biểu tượng phà, phao cứu sinh và xe hành lý](wharf.jpg)](wharf.jpg) |
| **Chiều muộn** | **Đèn dưới mái che** |
| [![Nắng qua giàn hoa](sunset.jpg)](sunset.jpg) | [![Lối đi buổi tối](evening.jpg)](evening.jpg) |

## Phạm vi và kiểm tra

Mái che, quầy vé và quầy bánh là phần trang trí. Phiên đấu giá, mua vé và gọi món chưa được triển khai. Đường xe, hai lối nối khu A và B, IAN, mây và hệ thống giao dịch giữ nguyên.

- [Đi bộ và kiểm tra mô hình](../../../tests/district_c_qa.gd) đạt 213/213 kiểm tra. IAN đi từ nhà trọ đến các điểm ở cảng, rẽ vào hàng chờ đấu giá, tới chỗ ngồi dưới giàn hoa và đi qua Chartwell rồi trở về nhà trọ.
- [Giao thông](../../../tests/port_traffic_qa.gd) chạy 14.400 bước ở 60 Hz. Bốn xe đều quay về, có nhường người đi bộ, không ghi nhận va chạm hoặc nhảy vị trí.
- [Bản đồ và lưu game](../../../tests/port_map_qa.gd) đạt 5/5 kiểm tra, gồm tải lại vị trí bến phà và điểm ghim GPS.
- Blender kiểm tra 67 vùng va chạm mới với đường xe, bờ biển và tám lối đi. Khoảng cách từ mỗi vùng đến tim các lối đi đạt tối thiểu 0,9 m.

Ảnh 1280 × 800 trên Godot 4.7.2, Linux, OpenGL Compatibility, Mesa llvmpipe. Clip ghép ảnh trước và sau ở 24 hình/giây. Chưa đo FPS trên Windows.
