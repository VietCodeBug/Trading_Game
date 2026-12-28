# Bưu cục Margin Bay

**P → Việc làm → Bưu cục → Chỉ đường** để ghim quầy ở khu A. Tới quầy phân loại, nhấn **E** để xem tiền công và chọn **Nhận ca**. Quầy nhận đồ đặt mua ở bên cạnh vẫn hoạt động riêng.

![Phiếu nhận ca](offer.jpg)

## Làm việc

Mỗi đợt có 8 kiện, cách nhau 4 giây. Nhìn chữ trên kiện và bấm vào ô tương ứng trước khi kiện trôi hết băng trong 7 giây. Nếu có hai kiện, xử lý kiện đi trước. Kiện đang bay vẫn được tính khi mở điện thoại.

![Băng chuyền](sort.jpg)

Mỗi kiện đúng được $3. Ném trượt hoặc để trôi chỉ mất cơ hội kiếm $3 của kiện đó. Nút **Kết ca sớm** chốt công đã làm. Đợt mới có sau 60 phút trong game tính từ lúc nhận ca.

## Khi có tin

Tin chạy theo giờ trong thành phố. Có thể làm hết ca mà không gặp tin hoặc không mở máy. Dòng phía dưới cho biết giá và thay đổi kể từ khi phát tin.

![Tin Butin trong lúc phân loại](alert.jpg)

**N** mở MarginNews để xem nguồn tin. Với tám chủ đề địa phương mới, bản tin tiếp theo có thể xác nhận hoặc đính chính sau 12–23 phút game. Mã bị ảnh hưởng có thể liên quan gián tiếp, như đơn vận chuyển cà phê qua cảng tác động đến DOCK. Câu chuyện Butin và Rumb có lịch riêng.

![Bản tin trên điện thoại](news.jpg)

**P** tại quầy mở TradeX. Mua trừ tiền trong ví cá nhân. Bán cần có hàng đang nắm giữ. Lệnh và giá vẫn chạy sau khi cất máy. **P** hoặc **Esc** khi đang xem điện thoại đưa bạn về quầy. Khi đang làm việc, **Esc** kết ca sớm.

![TradeX và băng chuyền cùng chạy](trade.jpg)

## Ví dụ trong game

Ảnh chụp từ một lượt kiểm tra tự động trên Godot 4.7.2, dùng seed thị trường 22. Nhân vật bắt đầu với $420, mua một đơn vị OIL với giá khớp $56. Khi quay lại bàn, một kiện đã trôi qua.

![Trượt một kiện](late.jpg)

Bảy kiện đúng mang lại $21. Ví cuối ca còn $385 và người chơi vẫn giữ một đơn vị OIL. Tiền công chỉ cộng một lần, kể cả khi hết ca trong lúc mở điện thoại. Ca đang làm và thời gian chờ đợt hàng tiếp theo được [lưu cùng tiến trình](../Save/README.md).

![Phiếu công](pay.jpg)

## Kiểm tra

Chạy từ thư mục gốc sau khi Godot import tài nguyên.

```sh
godot --headless --fixed-fps 60 --script tests/itch_shift_qa.gd
godot --headless --fixed-fps 60 --script tests/spot_market_qa.gd
```

[Luật băng chuyền](../../../game/itch/shift.gd) · [Quầy](../../../game/itch/counter.gd) · [Thị trường](../../../game/trading/spot_market.gd) · [Kho tin gốc](../../../game/itch/news_cards.json)
