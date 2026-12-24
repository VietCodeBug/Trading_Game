# Ai vừa khóa van dầu?

Đang quét phố thì điện thoại báo **“Butin nhắc van dầu… KÉT! Ai khóa đấy?”**. IAN vẫn cầm chổi và Big Al vẫn đếm từng vệt rác. Ba giây sau, thẻ tin cập nhật giá dầu ngay ở góc trái.

[![Ca quét phố, họp báo Butin và một lệnh dầu trong Godot](tradex.gif)](tradex.mp4?raw=true)

[**Xem clip 25 giây có tiếng**](tradex.mp4?raw=true) · [Tin đầy đủ](wire.jpg) · [Biểu đồ ngang](wide.jpg) · [Tiếng Anh](english.jpg) · [Màn hình nhỏ](small.jpg)

## Một ca làm ở Margin Bay

[![Phím tương tác và tiến độ ca quét phố trong Godot](prompts.png)](shift-hud.jpg)

Thanh tương tác hiện phím chính màu vàng và phím phụ màu xanh nhạt. Mỗi vệt đã quét làm sáng một vạch. Ảnh thứ ba minh họa bố cục hai phím bằng lời nhắc của bàn PC.

| 16:44 · Tin đầu | 16:47 · Vẫn quét được 1/3 vệt |
| --- | --- |
| [![Tin về van dầu và giá lúc ra tin](before.jpg)](before.jpg) | [![Giá dầu biến động và tiến độ quét phố](response.jpg)](response.jpg) |

- **16:44** — Ba báo đồn van dầu bị khóa. Giá lúc ra tin là **$56,76** mỗi thùng.
- **16:47** — Dầu lên **$59,27**, tăng **4,42%** từ lúc ra tin. Tỷ lệ trên bảng giá vẫn âm vì giá mở ngày là **$76,11**.
- **16:50** — IAN mua một thùng với giá khớp **$59**. Ví từ **$420** còn **$361**.
- **16:58** — “Van vẫn mở. Cái ghế xin nhận lỗi.” Lúc này dầu ở **$60,66**. [Xem phản ứng sau đính chính](correction.jpg).
- **17:05** — Giá trên biểu đồ là **$56,57**. IAN bán với giá khớp **$57**, còn **$418**. Lệnh lỗ **$2**.

Đây là lượt thử với seed 22. Ở lượt khác, tiếng két vẫn từ chiếc ghế nhưng trạm Bắc xác nhận lượng dầu giảm do bảo trì. Mỗi ngày còn có thể gặp tin tàu vào cảng sớm, tàu trễ, thay đổi tồn kho, đơn vi mạch hoặc chuyện tô mì ở căng tin.

## Xem tin khi rảnh

[![Bảng OIL trên điện thoại](market.jpg)](market.jpg)

Mở **P → TradeX** và chọn mã. Bấm dòng tin vàng dưới biểu đồ để nhảy tới bài liên quan trong **MarginNews**. Mỗi bài có giờ đăng, các mã liên quan, giá của mã chính lúc phát tin và chi tiết từ nguồn tin. Mở **P → MarginNews** để đọc lại tối đa tám tin thị trường gần nhất. Khi ngủ qua một bản tin, người chơi xem lại ở đây.

| Giao dịch | Tin có thể ảnh hưởng |
| --- | --- |
| **OIL** · Dầu thô Vịnh Lam, USD mỗi thùng | Đường ống, tàu dầu, lượng dự trữ |
| **CHIP** · Vi mạch Cồn Mây | Đơn hàng, thuế nhập hàng |
| **NOODLE** · Mì Mina | Nguyên liệu, nhu cầu bữa trưa |
| **DOCK** · Bốc dỡ Chartwell | Lịch tàu, hàng qua cảng |

## Đọc giá và đặt lệnh

Mỗi phút game tạo một nến từ giá đóng trước đó. Giá chạy theo biến động chung, lực mua bán kéo dài ngắn hạn, nhiễu từng mã và sự kiện trong game. Giá mở ngày chỉ dùng để tính **% ngày**. Ví tiền và vị thế của IAN không tác động đến đường giá.

Tin xuất hiện vào phút ngẫu nhiên trong từng khung giờ. Sau ba phút game, ảnh hưởng của tin bắt đầu và giảm dần. Một tàu dầu chậm có thể khiến dầu khan hơn và bến mất doanh thu cùng lúc. Biến động nền vẫn chạy, nên giá có thể đi ngược dự đoán. Người chơi được tự do bỏ qua tin.

- Dấu tròn vàng đánh dấu thời điểm tin phát. Rê chuột để đọc tiêu đề và giá mở, cao, thấp, đóng. Chọn 10 hoặc 20 nến, MA 5 hay [biểu đồ đường](line.jpg). Bấm biểu tượng bốn góc để xoay ngang.
- Mua và bán từng đơn vị. Xem **Giá khớp** theo USD nguyên trước khi đặt lệnh. Tiền khả dụng dùng chung với sinh hoạt và [Second Chance](../Second-Chance/Games/Wallet/README.md).
- Vào **Vị thế** để lưu mức cắt lỗ hoặc chốt lời. Khi giá khớp chạm mức đã lưu, game bán cả vị thế một lần. Xóa giá và nhấn lưu để bỏ mức. Giá giao ngay và vị thế hiện chỉ tồn tại trong lượt chơi.
- [EUR/USD demo](quotes.jpg) dùng số dư tập và bản lưu riêng. Bắt đầu phiên Rumb trên PC Phòng 101. Tin phát trong phiên này cũng ảnh hưởng các mã giao ngay. EUR/USD giữ kịch bản giá riêng.

## Kiểm tra bản dựng

Clip dùng 100 khung hình trực tiếp trong Godot 4.7.2, Linux, OpenGL Compatibility, Mesa llvmpipe, 1280 × 800. Lấy mẫu 4 hình/giây mô phỏng, xuất MP4 24 hình/giây và ghép tiếng phố, chổi, điện thoại từ thư mục âm thanh game. Clip không dùng để đo FPS. Chưa đo trên Windows.

[Logic thị trường](../../../game/trading/spot_market.gd) · [Thẻ tin](../../../game/ui/market_flash.gd) · [Nội dung Việt và Anh](../../../game/i18n/shops.csv) · [Kiểm thử](../../../tests/spot_market_qa.gd)

Chạy từ gốc dự án với Godot 4.7.2.

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/spot_market_qa.gd
godot --headless --fixed-fps 60 --script tests/tradex_mobile_qa.gd
```
