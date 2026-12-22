# HypeKid ở Second Chance

Vào **Second Chance, Khu B** từ 18 giờ đến trước 3 giờ sáng. Tìm anh chàng tóc nâu đồng, mặc áo varsity có tia chớp bên bàn roulette. Đến gần rồi nhấn **E**. Anh ta sẽ kể một câu chuyện khác sau khi Bay Wire đính chính tin.

[![Hội thoại khi đến gần HypeKid trong Godot](dialogue.jpg)](dialogue.jpg)

[Đứng cạnh bàn roulette](hall.jpg) · [Nhìn gần](near.jpg) · [Hội thoại tiếng Anh](dialogue-en.jpg) · [Tải clip MP4](HypeKid.mp4)

## Từ bản vẽ đến nhân vật trong Godot

| Ảnh ý tưởng được lưu trong Charakuru | Chuyển động từ Godot |
| --- | --- |
| [![Ý tưởng ngoại hình](concept.jpg)](concept.jpg) | [![Đứng, đi và trò chuyện](motion.gif)](HypeKid.mp4) |

![Chân dung và toàn thân dựng trong Godot](studio.jpg)

Ảnh trong quán dùng camera người chơi lúc 20 giờ. Clip 6,85 giây và hai ảnh trên dùng ánh sáng riêng trong cảnh thử model. Clip đi bộ dùng để kiểm tra khớp. Trong game HypeKid vẫn đứng ở bàn cũ. Nhân vật có cử chỉ tay khi trò chuyện, nét mặt hiện giữ nguyên.

## Tệp và cách dựng lại

- [Hồ sơ Charakuru](../../../art_source/residents/HypeKid.charakit) chứa ảnh ý tưởng tạo từ mô tả và ảnh IAN của dự án cùng ghi chú ngoại hình. Đã thử xuất và nhập lại ở bước ảnh nguồn. [Quy trình Charakuru 2.0](https://github.com/nanocle/Charakuru/blob/v2.0.0/docs/getting-started.md) dùng Tripo cho phần dựng 3D. Bản này không gửi dữ liệu tới Tripo và không xuất VRM.
- [Mã Blender](../../../art_source/residents/hypekid.py) dựng lưới, tô màu, tính bóng tiếp xúc và gán trọng số cho bộ xương hiện có. [Model Godot](../../../game/characters/residents/hypekid.glb) có 27.194 đỉnh và 53.804 tam giác ở mức chi tiết cao nhất. Godot đọc màu sRGB qua hậu tố `-vcol` và tạo LOD khi import.
- [NpcResident](../../../game/city/npc_resident.gd) chỉ chọn model này cho ID `hypekid`. [Khu B](../../../game/city/district_b.gd) dùng lại hệ thống hội thoại và chuỗi dịch Việt, Anh. Không đổi vị trí, va chạm hay nội dung giao dịch.
- Bản thử dùng bộ xương IAN và thư viện hoạt ảnh trong game. Xem [nguồn và điều kiện sử dụng thương mại](../../../art_source/ian_v2/reports/IAN_V2_LICENSES.md) trước khi phát hành. Bộ công cụ Charakuru không nằm trong game.

Chạy từ thư mục gốc nếu cần dựng lại GLB bằng Blender 4.3.2 và kiểm tra bằng Godot 4.7.2.

```sh
blender -b -t 2 --python-exit-code 1 -P art_source/residents/hypekid.py
godot --headless --import
godot --headless --fixed-fps 60 --script tests/district_b_qa.gd
godot --headless --fixed-fps 60 --script tests/street_dialogue_qa.gd
```

Đã kiểm tra trên Linux. Godot nạp 52 xương và 85 clip. Ba clip được xem trực tiếp là `Idle`, `Walk` và `Idle_Talking`. Ảnh và video dùng Compatibility, Mesa llvmpipe. Chưa đo FPS trên Windows.

Kết quả thử nghiệm gồm 33/33 mục Khu B và 95/95 mục hội thoại đạt yêu cầu. glTF Validator báo 0 lỗi và 0 cảnh báo. Một lần thoát bài thử hội thoại, Godot còn báo 10 đối tượng và 1 tài nguyên đang được sử dụng. Chạy lại với `--verbose` không tái hiện được.
