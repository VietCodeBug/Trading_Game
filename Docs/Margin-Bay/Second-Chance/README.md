# Second Chance · Từ chợ đêm vào sảnh

[**Sáu bàn dùng chung tiền cá nhân với TradeX**](Games/Wallet/README.md) · [Chơi thử bằng điểm](Games/README.md)

[![Từ chợ vào sảnh rồi trở ra phố](tour.gif)](compare.mp4?raw=true)

[Video 10 giây](compare.mp4?raw=true) · [Model duy nhất](../../../game/assets/harbor/second_chance.glb) · [Nguồn Blender](../../../art_source/second_chance.py)

Camera người chơi chạy theo tuyến dựng sẵn trong Godot lúc 19:40. Clip cắt cảnh khi qua cửa và khi quay lại nhìn lối ra. Cả hai phía đều dùng chung cặp cửa viền đồng. Dấu hiệu nhận ra tòa nhà từ xa là hình thoi trên mái và hai cột đèn dọc.

## Từ phía chợ và bến tàu

![Từ chợ đêm](market.jpg)
![Nhìn lại từ bến Chartwell](pier.jpg)

## Một mặt tiền qua hai thời điểm

Lúc 15:00 bảng cửa ghi giờ hoạt động. Lúc 19:40 đèn mái hiên bật và bảng báo mở cửa. Ảnh chụp cùng góc lúc 19:40 trước khi vào và sau khi ra khớp từng pixel.

![Lúc 15:00](day.jpg)
![Lúc 19:40](evening.jpg)

## Hai phía của cửa

![Nhìn từ phố](door.jpg)
![Nhìn từ sảnh ra chợ](exit.jpg)

## Trong sảnh

![Lối giữa](aisle.jpg)
![Bàn xúc xắc](dice.jpg)
![Roulette](wheel.jpg)
![Máy quay thưởng](reels.jpg)
![Sân khấu](stage.jpg)

## Kiểm tra

Ảnh 1280 × 800 và video 800 × 500 được ghi trong Godot 4.7.2 trên Linux, Compatibility, llvmpipe. Ẩn HUD, trời quang. Chưa đo FPS Windows.

Khu A đạt 24/24, Khu B đạt 77/77. Kiểm tra gồm dùng chung lưới cửa, không có mặt tiền phụ trong bộ chợ, giữ nguyên mặt tiền sau khi ra phố và lúc đóng cửa 03:00, cùng quyết toán ván đang chơi khi sảnh đóng cửa.

Chạy từ thư mục gốc với Blender 4.3 và Godot.

```sh
blender -b --python-exit-code 1 -P art_source/second_chance.py
godot --headless --import
godot --headless --fixed-fps 60 --script tests/district_b_qa.gd
godot --headless --fixed-fps 60 --script tests/district_a_qa.gd
```
