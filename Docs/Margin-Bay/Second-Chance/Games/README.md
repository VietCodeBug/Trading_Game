# Second Chance · Chơi thử bằng điểm cùng Miu

[**Chơi bằng tiền cá nhân và xem lãi lỗ trên sáu bàn**](Wallet/README.md)

Nhấn **B** khi chọn cửa để chuyển sang chơi thử. Ảnh và clip bên dưới ghi lại luật tính điểm trước khi thêm chế độ dùng tiền cá nhân.

[![Chơi thử trong Godot](play.gif)](play.mp4?raw=true)

[Xem video đủ sáu bàn](play.mp4?raw=true) · [Mặt tiền và đường vào sảnh](../README.md) · [Máy quay tiếng Anh](held-en.jpg) · [Kết quả tài xỉu](dice.jpg)

Miu là chú mèo tam thể đội mũ thủy thủ ở góc trái bàn. Miu nháy mắt khi bạn có thể giữ trục, nghiêng đầu khi trượt và nhảy mừng khi bạn ghi điểm. Dấu chân khoanh tròn chỉ ván hiện tại. Sau mỗi ván, điểm hiện ngay dưới dấu chân.

Ghé chợ đêm Khu B từ **18:00 đến trước 03:00**, vào Second Chance, đến gần bàn và nhấn **E**. Dùng chuột hoặc phím số hiển thị trên nút. Nhấn **Esc** để rời bàn kể cả khi đang quay.

Mỗi lượt gồm **5 ván**. Một lần trong lượt, nếu trượt, bạn có thể chọn **Cơ hội thứ hai** để thử lại đúng lựa chọn vừa rồi. Kết quả thay cho ván 0 điểm. Máy quay có luật giữ trục riêng. Kỷ lục của từng bàn tồn tại trong phiên chơi hiện tại. Điểm và danh hiệu không quy đổi thành tiền hay vật phẩm.

## Bên trái sảnh

**Bầu cua** · Chọn một trong sáu hình. Mỗi viên khớp được 100 điểm.

![Bầu cua](lucky.jpg)

**Tài xỉu** · Xỉu từ 4 đến 10, tài từ 11 đến 17. Mỗi cửa đúng được 100 điểm. Ba viên giống nhau chỉ tính cho cửa bộ ba, trị giá 600 điểm.

![Tài xỉu sau năm ván](final.jpg)

## Bên phải sảnh

**Roulette** · Bánh xe châu Âu có 18 ô đỏ, 18 ô đen và một số 0 xanh. Đúng màu đỏ hoặc đen được 100 điểm. Đúng số 0 được 1.000 điểm.

![Bi dừng ở ô số 5](roulette.jpg)

**Bộ ba may mắn** · Đọc hàng ngang chính giữa. Giữ tối đa hai trục bằng phím 1–3, nhấn 4 để quay lại một lần hoặc 5 để chốt. Một đôi được 40 điểm. Ba hình giống nhau tự chốt 250 điểm.

![Giữ trục và quay lại](slots.jpg)

## Sân khấu

**Bingo** · Xem hai ô đã sáng rồi chọn một hàng. Bốn số tiếp theo được rút không lặp. Đủ cả hàng được 150 điểm. Khi thử lại, hai số đầu được giữ nguyên.

![Bingo trước khi chọn hàng](bingo.jpg)

**Vòng danh hiệu** · Tám ô chia đều cho bốn biểu tượng. Vòng quay trao một danh hiệu theo ô dừng. Đoán đúng biểu tượng được thêm 200 điểm.

![Vòng danh hiệu](prize.jpg)

## Cách kiểm tra

Mỗi bàn mở một góc cận cảnh 3D riêng. Thuật toán rút kết quả một lần, hoạt ảnh đưa mô hình về đúng kết quả đó. Các vật trang trí trong sảnh vẫn ở vị trí cũ.

Ảnh và video ghi trực tiếp trong Godot 4.7.2 trên Linux, Compatibility, llvmpipe. Clip dùng thao tác tự động và seed cố định để kiểm tra, không thu âm. Bản chơi dùng bộ sinh số ngẫu nhiên riêng. [Ảnh thử trên màn hình nhỏ bằng tiếng Anh](small-en.jpg) dùng khung hình game 768 × 480 trong cửa sổ 854 × 480. Chưa đo FPS Windows.

[Luật và điểm](../../../../game/city/second_chance.gd) · [Mô hình chuyển động](../../../../game/ui/club_stage.gd) · [Nguồn Blender](../../../../art_source/club_games.py)

```sh
godot --headless --import
godot --headless --script tests/club_rules_qa.gd
godot --headless --fixed-fps 60 --script tests/district_b_qa.gd
godot --headless --fixed-fps 60 --script tests/street_dialogue_qa.gd
godot --headless --fixed-fps 60 --script tests/district_a_qa.gd
```
