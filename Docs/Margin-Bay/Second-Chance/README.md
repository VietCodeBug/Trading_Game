# Second Chance · Từ chợ đêm vào sảnh

[Clip so sánh 36 giây từ ảnh tĩnh](compare.mp4)

Mỗi ảnh ghép đặt **bản cũ ở trên, bản mới ở dưới**. Chụp trực tiếp ở góc nhìn thứ nhất trong Godot 4.7.2 trên Linux, Compatibility, llvmpipe, 1280 × 800. Giữ cùng góc máy và giờ trong từng cặp, ẩn HUD. Ngoài phố dùng trời quang.

## Nhìn từ phố

Biểu tượng hình thoi giúp nhận ra cửa từ phía chợ. Hai ô trang trí lấy hình xúc xắc và vòng quay trong sảnh. Đèn hiên bật theo giờ hoạt động.

![Mặt tiền lúc 19:40](evening.jpg)
![Mặt tiền lúc 15:00](day.jpg)
![Từ chợ lúc 18:35](market.jpg)
![Dưới mái hiên lúc 19:40](door.jpg)

## Trong sảnh

Thảm đỏ dẫn từ cửa đến sân khấu. Viền đồng, đèn tường và mặt bàn xanh lặp lại màu mặt tiền. Các biểu tượng trên máy là trang trí. Kết quả trò chơi vẫn hiển thị trong giao diện cũ.

![Lối giữa](aisle.jpg)
![Bàn xúc xắc](dice.jpg)
![Roulette](wheel.jpg)
![Máy quay thưởng](reels.jpg)
![Sân khấu](stage.jpg)

## Kiểm tra và dựng lại

Bảng giờ, biển ra chợ và lời nhắc tương tác dùng tiếng Việt hoặc Anh theo ngôn ngữ game. Hộp thoại trò chơi giữ nguyên. Bộ kiểm tra Khu B đạt 33/33. Chưa đo FPS trên Windows.

Chạy từ thư mục gốc với Blender 4.3 và Godot.

```sh
blender -b --python-exit-code 1 -P art_source/second_chance.py
blender -b --python-exit-code 1 -P art_source/club_front.py
godot --headless --import
godot --headless --fixed-fps 60 --script tests/district_b_qa.gd
```
