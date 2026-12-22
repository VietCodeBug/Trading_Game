# Margin Bay · Từ tháp đồng hồ đến bến Chartwell

[**Quảng trường hiện tại · Ảnh trước/sau và video đi vòng quanh tháp**](../Plaza/README.md)

Video Chartwell và ảnh bên dưới ghi lại tuyến đi bộ trước khi làm lại sân tháp và [Second Chance](../Second-Chance/README.md). Mặt đồng hồ, cổng và ba điểm trên tuyến vẫn giữ vị trí cũ.

[**So sánh quầy tại Barry, Mina, Margin Brew, Bếp Rita và Tech 24/7**](Shops.md)

[**Xem hoặc tải video đi bộ hai chiều · MP4**](Chartwell.mp4?raw=true) · [Sơ đồ tuyến](Route.png) · [Quầy Khu A](#quầy-khu-a) · [Nguồn 19 model](../../../game/assets/counters/SOURCES.md)

[![Đi bộ từ quảng trường qua chợ, ra bến Chartwell rồi quay về](Walk.gif)](Chartwell.mp4?raw=true)

Video dài gần 25 giây. Bắt đầu cạnh tháp, đi qua cổng, ghé quầy Barry ở giây thứ 6, tới bến ở giây thứ 13 rồi quay về quảng trường. Đây là một tuyến thử tự do. Người chơi có thể bỏ qua chợ hoặc đi thẳng ra biển.

![Dãy nhà phía sau hai quầy nhìn từ sân chợ](shops.jpg)

## Đường đi và các mốc

[Dữ liệu tọa độ](route.csv) · 297 khung hình · Nhân vật đi 36,7 m tính theo mặt phẳng XZ.

![Tọa độ người chơi trong video, lượt đi màu cam, lượt về màu xanh](Route.png)

- **Quảng trường.** Từ chân tháp nhìn qua cổng, thấy thuyền ở cuối trục đi bộ. Cây nằm trong hai bồn có sẵn.
- **Chợ.** Quầy đồ cũ dùng mái xanh, quầy báo dùng mái đỏ. Hoa gió lát trên sân nằm giữa hai dãy mặt tiền.
- **Bến.** Dừng cạnh ghế, phía trong lan can. Quay về theo mặt đồng hồ hiện dưới mái cổng. Lúc thử mái thấp, mặt đồng hồ bị che. Bản này đã nâng mái và dây đèn gần cổng. Không cần thêm biển chỉ hướng.

| Cổng nhìn từ quảng trường | Bến nhìn chếch sang hàng dừa |
| --- | --- |
| ![Cổng chợ](portico.jpg) | ![Bồn dừa sát bến](palm.jpg) |

## Quầy Khu B và lối ra bến

**Mỗi ảnh ghép có bản trước bên trái và bản mới bên phải.** Bấm vào ảnh để xem ở kích thước đầy đủ.

![Từ quảng trường qua cổng chợ](gate.jpg)

![Hai sạp Barry’s Used Tech và Margin Prints](market.jpg)

![Tủ trưng bày ngoài chợ và kệ màn hình phía trong](counter.jpg)

![Lối xuống bến và ghế cạnh lan can](pier.jpg)

![Chiều về từ bến, mặt đồng hồ hiện bên dưới cổng](return.jpg)

![Nhìn về quảng trường từ giữa chợ](tower.jpg)

| Bay Wire cạnh tháp | Bến lúc 17h16 |
| --- | --- |
| ![Bảng tin và tủ tại quảng trường](wire.jpg) | ![Ảnh khóa bến Chartwell](sunset.jpg) |

![Lối ra biển lúc 19h40](night.jpg)

## Quầy Khu A

Hai đợt trước trên `dev` (`1ce39a9` và `19be863`) đã làm mặt tiền Mina, tường kho và nhà cảng. Ở mốc `d2b8bde`, các hàm tạo quầy vẫn dựng thân quầy bằng hộp. Những ảnh sau so cùng vị trí trước và sau khi thay phần thân bằng model có vật liệu PBR.

### Mina Mart

![Quầy ngoài Mina và máy quét](outside.jpg)

![Quầy thanh toán trong cửa hàng](checkout.jpg)

### Cà phê, quán phở và Tech 24/7

![Quầy cà phê với bộ pha và tủ bánh](espresso.jpg)

![Quầy bếp với nồi, tủ kính và ngăn kéo](kitchen.jpg)

![Quầy dịch vụ Tech với bàn sửa máy](repairs.jpg)

### Big Al và bưu cục

![Bàn nhận việc và sổ giao ca](jobs.jpg)

![Sàn nhận hàng ở bưu cục](post.jpg)

## Kiểm tra trong Godot

Chạy trên Linux với Godot 4.7.2, OpenGL Compatibility, Mesa llvmpipe. Ảnh chụp trực tiếp ở 960 × 600 mỗi bên, camera người chơi góc nhìn thứ nhất, FOV 72°, trời quang. Giữ cùng vị trí, hướng nhìn, giờ, độ phơi sáng và thiết lập renderer trong từng cặp. Ảnh Khu A lúc 15h17, Khu B lúc 16h00 trừ nơi có ghi giờ khác. Ảnh khóa hoàng hôn trước và sau có cùng SHA-256.

Video dùng camera góc nhìn thứ nhất, 672 × 420, FOV 72°, bắt đầu lúc 16h10. Script đặt nhân vật ở điểm xuất phát một lần, điều khiển hướng nhìn và gửi lệnh đi bộ qua bộ điều khiển thật với vật lý 60 Hz. Ẩn HUD và minimap. Tốc độ ghi 12 hình/giây do thiết lập xuất video. **Chưa đo FPS hoặc frame time trên Windows.**

| Bài thử | Kết quả |
| --- | --- |
| Đi và về | 12/12 trước và sau. Đến đúng `bay:barry` và `bay:quay`, trở về chân tháp. Không kẹt cột, thùng hoặc lan can. Lan can chặn hướng ra biển. |
| Model và va chạm | 35/35. Gồm 19 model, 10 loại điểm phục vụ, 4 cụm nội thất, vị trí laptop và khoảng lùi của tủ kính. |
| Hồi quy | Khu A 24/24, Khu B 24/24, bến và thời tiết 11/11. Giao thông không ghi nhận vi phạm, bài thử forex không có mục thất bại. |
| Khi đóng Godot | Một số lần chạy có cảnh báo còn giữ tài nguyên âm thanh mưa, tiếp đất và môi trường thành phố. Hai bài thử mới đã thoát sạch ở lần kiểm tra lại. |

### Phạm vi và file thay đổi

Mốc đầu là `dev` tại `d2b8bdeb2052fb1f7643282af46aefd0276a7c6d`. Diff và danh sách untracked đều trống. Đã sao lưu trước khi sửa. Tài liệu Khu B được đọc từ `archive/pre-cleanup/forexnew` tại `a99f2ebc`. Không tìm thấy bản mở rộng `32c2798` mô tả bến ở Z≈128. Tuyến này dùng bến đang chạy ở Z≈42. Không đổi IAN, tháp, mây Cumulus, thời tiết, điều khiển hay trading. Chưa triển khai ca giao hàng và câu cá.

| Hạng mục | File và node | Thay đổi và bằng chứng |
| --- | --- | --- |
| Tầm nhìn hai chiều | [district_b.gd](../../../game/city/district_b.gd) · Portico, LanternString, BayWalk | Cổng cao, nhịp đèn, bồn cây và sân lát đá. Xem [chiều về](return.jpg). |
| Sạp và nhà phố | [market_walk.py](../../../art_source/market_walk.py), [harbor_details.py](../../../art_source/harbor_details.py), [market_walk.glb](../../../game/assets/harbor/market_walk.glb), [market_paving.gdshader](../../../game/assets/harbor/market_paving.gdshader) | Tách hàm xuất Blender, thêm mái vải, ban công, cây hoa và dừa. Xem [toàn dãy](shops.jpg). |
| Quầy và hàng trưng bày | [district_a_world.gd](../../../game/city/district_a_world.gd) · [shop_counters.py](../../../art_source/shop_counters.py), [shop_kit.glb](../../../game/assets/counters/shop_kit.glb) | Dùng chung bộ model CC0 cho các tủ, bàn, giá và hàng. Giữ vị trí máy quét, mua nhanh, bàn nhận việc, điểm nhận kiện và tương tác chợ. Xem [Mina](outside.jpg) và [Barry](counter.jpg). |
| Nội thất bốn tiệm | [shop_interiors.py](../../../art_source/shop_interiors.py), [shop_interiors.glb](../../../game/assets/harbor/shop_interiors.glb), [shop_trim.gdshader](../../../game/assets/counters/shop_trim.gdshader), [shop_floor.gdshader](../../../game/assets/counters/shop_floor.gdshader) | Kệ, bảng giá, đèn và bóng tiếp xúc trên sàn. Xem [ảnh từng tiệm](Shops.md). |
| Kiểm tra | [district_b_walk_qa.gd](../../../tests/district_b_walk_qa.gd), [shop_counters_qa.gd](../../../tests/shop_counters_qa.gd) | Lặp lại hành trình bằng input, kiểm tra model nhập vào scene. |
| Tài liệu | [Nguồn đồ họa bến](../../../game/assets/harbor/SOURCES.md), [nguồn model quầy](../../../game/assets/counters/SOURCES.md), [README gốc](../../../README.md), thư mục này | Danh mục CC0, cách dựng lại, ảnh và video. File .import và .uid đi kèm tài nguyên Godot. |

Đối chiếu trước và sau cho cùng 247 hình va chạm tĩnh trong `DistrictAWorld`. Kiểu hình, kích thước hoặc tập đỉnh, phép biến đổi, lớp và mặt nạ va chạm đều khớp.

Phần game nằm trong hai commit riêng. [Lượt đầu](https://github.com/VietCodeBug/Trading_Game/commit/0ba347902c4625f164cb5c99634a742c4c06ebd8) dựng tuyến và thay quầy. [Lượt sau](https://github.com/VietCodeBug/Trading_Game/commit/750431809bedd8529bb8349c7a941e8718c71791) dời máy khỏi quầy ngoài trời và làm nội thất. Dùng `git revert 7504318` để hoàn tác riêng lượt sau, giữ lại ảnh và video.

### Chạy lại từ thư mục dự án

```sh
godot --headless --editor --import
godot --headless --fixed-fps 60 --script tests/district_b_walk_qa.gd
godot --headless --fixed-fps 60 --script tests/shop_counters_qa.gd
```

Để ghi lại clip, tạo thư mục trống ở ngoài dự án và truyền đường dẫn tuyệt đối cho script. Script ghi cả tọa độ vào `route.csv`.

```sh
frames="$(mktemp -d)"
godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 12 --resolution 672x420 --script tests/district_b_walk_qa.gd -- "$frames"
ffmpeg -framerate 12 -i "$frames/%04d.jpg" -an -c:v libx264 -pix_fmt yuv420p -crf 20 -movflags +faststart "$frames/Chartwell.mp4"
```
