# TradeX trên điện thoại của IAN

[![Chọn mã, mua, xoay ngang và bán trong Godot](tradex.gif)](tradex.mp4?raw=true)

[Video 15,5 giây](tradex.mp4?raw=true) · [Biểu đồ toàn màn hình](wide.jpg) · [Giao diện tiếng Anh](english.jpg) · [Thử cửa sổ 854 × 480](small.jpg)

Nhấn **P**, mở **TradeX** rồi chọn một dòng trong bảng giá. Biểu đồ, giá khớp và hai nút mua bán cùng chuyển sang mã đó. Trong clip, IAN mua một cổ phiếu NVDA-X với $71 và bán với $65. Tiền khả dụng từ $420 xuống $349 rồi lên $414.

## Cùng góc máy, cùng giá

Hai ảnh chụp lúc 17:10 ở Khu A. Giá BTC-M là $112,10 và ví có $420. Mở từng ảnh để xem đủ kích thước.

| Trước | Sau |
| --- | --- |
| [![Bảng cũ có thanh cuộn](before.jpg)](before.jpg) | [![Cả ba mã và hai nút giao dịch trong một màn hình](market.jpg)](market.jpg) |

## Đọc biểu đồ

Chọn **10** hoặc **20** để đổi số mốc giá gần nhất. Mỗi nến ứng với một lần thị trường mô phỏng cập nhật. Rê chuột lên nến để xem giá mở, cao nhất, thấp nhất và đóng. **MA 5** là trung bình năm giá đóng gần nhất. Phần trăm cạnh tên mã so với giá tham chiếu của mã trong game.

Bấm biểu tượng **bốn góc** bên phải thanh biểu đồ để xoay ngang. Bảng giá và vị thế nằm cạnh biểu đồ. Bấm lại để về màn hình dọc.

![BTC-M và đường chốt lời $120 trong vùng giá đang xem](wide.jpg)

Chọn biểu tượng đường gấp khúc để xem chuỗi giá đóng. Dấu chữ thập cho biết mốc đang xem.

![Biểu đồ đường và vị trí con trỏ](line.jpg)

## Quản lý tiền cá nhân

- **Khả dụng** là tiền mặt dùng chung với sinh hoạt và [Second Chance](../Second-Chance/Games/Wallet/README.md). **Cổ phiếu** là giá trị thị trường của số cổ phiếu đang giữ.
- Bảng giá hiển thị hai chữ số thập phân. Trước khi bấm **Mua 1** hoặc **Bán 1**, xem **Giá khớp / CP**. Game vẫn khớp theo USD nguyên.
- Trong **Vị thế**, nhập mức cắt lỗ hoặc chốt lời rồi nhấn **Lưu**. Đổi mã giữ riêng phần nhập dở trong phiên. Mức chưa lưu không kích hoạt lệnh. Xóa giá và lưu để bỏ mức. Khi chạm ngưỡng, game bán toàn bộ vị thế theo báo giá khớp.
- **EUR/USD DEMO** dùng tài khoản tập riêng. Điện thoại hiển thị Bid, Ask, các mốc tin và biên nhận. Vào PC ở Phòng 101 để đặt lệnh.

![Nhật ký sau hai bản tin ở Phòng 101](quotes.jpg)

## Kiểm tra

Ảnh chụp trực tiếp trong Godot 4.7.2 trên Linux, Compatibility, llvmpipe. Video ghi thao tác tự động với dữ liệu trong game ở 1280 × 800, lấy 6 hình mỗi giây và không thu tiếng. Chưa đo FPS Windows. Giá không lấy từ sàn giao dịch bên ngoài.

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/tradex_mobile_qa.gd
godot --headless --fixed-fps 60 --script tests/district_a_qa.gd
godot --headless --fixed-fps 60 --script tests/district_forex_qa.gd
godot --headless --fixed-fps 60 --script tests/club_cash_qa.gd
```
