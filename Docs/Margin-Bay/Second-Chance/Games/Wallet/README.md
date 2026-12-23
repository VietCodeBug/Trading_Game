# Second Chance · Một ví cho casino, TradeX và sinh hoạt

[![Ba ván và số dư khả dụng trên TradeX](play.gif)](play.mp4?raw=true)

[Video 20 giây](play.mp4?raw=true) · [Chơi thử bằng điểm](../README.md) · [Đường vào sảnh](../../README.md)

Trong video, IAN có **$420**. Thua $10 ở bàn bầu cua, thắng ròng $10 ở bàn tài xỉu rồi thua $20 ở roulette. Mở TradeX ngay tại bàn, IAN còn **$400** để mua cổ phiếu, trả tiền phòng và ăn uống.

## Cách chơi

Ghé chợ đêm Khu B từ 18:00 đến trước 03:00. Nhấn **E** ở một trong sáu bàn. Chọn cửa để xem xác suất, tiền nhận đã gồm vốn, khoản lỗ trung bình dài hạn và số dư nếu thua. Nhấn **1 / 2 / 3** để chọn **$5 / $10 / $20**, **4** để đổi cửa. Chỉ khi bấm nút cược hoặc nhấn **Enter** ở màn hình xác nhận thì ví mới bị trừ tiền. Hết tiền có thể nhấn **B** lúc chọn cửa để chơi thử bằng điểm.

![Xem xác suất trước khi cược bầu cua](risk0.jpg)

Bấm **Esc** trước khi xác nhận không mất tiền. Sau khi xác nhận, kết quả đã được rút. Rời bàn hoặc đến giờ đóng cửa vẫn tính ván đó đúng một lần. Mỗi cụm năm ván có lịch sử riêng. Đổi bàn, chuyển sang chơi thử hay bắt đầu cụm tiếp theo đều giữ tổng lãi lỗ casino của phiên.

## Thua một ván ảnh hưởng đến sức mua thế nào?

Trong lượt chụp ảnh riêng, IAN đặt $10 ở mỗi bàn. Sau ván đầu, IAN còn $410. Số tiền vừa mất đủ mua một tô phở $8 ở Bếp Rita.

![Mất $10 sau ván đầu](done0.jpg)

Sau sáu bàn, tổng cược $60, nhận lại $40, lỗ $20. Ví còn $400.

![Tổng lãi lỗ sau sáu bàn](done5.jpg)

Cùng số tiền đó hiện trong [TradeX](../../../TradeX/README.md). Trong clip của bản cũ, mua một cổ phiếu giá $108, tiền khả dụng còn $292 và cổ phiếu trị giá $108. Tiền cược chỉ lấy từ tiền mặt. Casino không bán cổ phiếu và không đụng tới số dư tập lệnh EUR/USD.

| Trước khi mua | Sau khi mua |
| --- | --- |
| [![TradeX còn $400](tradex.jpg)](tradex.jpg) | [![Ví còn $292, đang giữ một cổ phiếu](bought.jpg)](bought.jpg) |

## Xác suất và khoản nhận

Bảng dùng tiền trong game. Khoản nhận tính cả vốn. Lỗ kỳ vọng là tỷ lệ tiền cược mất trung bình khi chơi rất nhiều ván cùng cửa. Một ván riêng lẻ có thể thắng hoặc thua nhiều hơn mức trung bình.

| Cửa | Xác suất có lãi | Nhận khi trúng nếu cược $10 | Lỗ kỳ vọng |
| --- | ---: | ---: | ---: |
| Bầu cua, 1 / 2 / 3 viên khớp | 91/216 | $20 / $30 / $40 | 7,87% |
| Tài hoặc xỉu, loại bộ ba | 105/216 | $20 | 2,78% |
| Ba viên giống nhau | 6/216 | $310 | 13,89% |
| Roulette đỏ hoặc đen | 18/37 | $20 | 2,70% |
| Roulette số 0 | 1/37 | $360 | 2,70% |
| Máy quay, ba hình giống nhau | 4/64 | $60 | 6,25% |
| Bingo đủ hàng | 20/84 | $40 | 4,76% |
| Vòng danh hiệu | 2/8 | $38 | 5,00% |

Máy quay có 36/64 trường hợp hoàn vốn và 24/64 trường hợp mất cược. Miu giữ vẻ bình thường khi hoàn vốn. Bingo rút cả sáu số sau khi chốt cửa. Chỉ chế độ chơi thử có giữ trục, quay lại hoặc thử lại khi trượt.

![Một đôi hoàn vốn, chỉ bộ ba có lãi](risk3.jpg)

## Ghi hình và kiểm tra

Ảnh 1280 × 800 và video 960 × 600 ghi trực tiếp trong Godot 4.7.2 trên Linux, Compatibility, llvmpipe. Hai lượt ghi dùng thao tác tự động và cùng seed kiểm thử, chọn các cửa khác nhau. Video không thu âm. Bản chơi khởi tạo bộ sinh ngẫu nhiên riêng. Chưa đo FPS Windows. Ví cá nhân, cổ phiếu và lãi lỗ casino hiện theo phiên, chưa lưu qua lần đóng game.

[Luật chơi](../../../../../game/city/second_chance.gd) · [Bảng trả thưởng](../../../../../game/city/club_odds.gd) · [Kiểm tra dòng tiền](../../../../../tests/club_cash_qa.gd)

```sh
godot --headless --import
godot --headless --script tests/club_rules_qa.gd
godot --headless --fixed-fps 60 --script tests/club_cash_qa.gd
godot --headless --fixed-fps 60 --script tests/district_b_qa.gd
```
