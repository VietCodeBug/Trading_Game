# IAN V2 · Kết luận nghiệm thu

**Giữ nguyên IAN gốc làm mặc định.** Bản A được phép bật để đánh giá trong dự án. Chưa đề xuất thay thế chính thức. Các mục chưa đạt gồm biến dạng cận cảnh, xác minh hiệu năng trên GPU mục tiêu và quyền thương mại. Bản B chưa dựng vì chưa có quyền gửi dữ liệu sang Tripo.

[So sánh 44 góc và trạng thái](../references/review.html) · [Cách bật và dựng lại](IAN_V2_PRODUCTION.md) · [Số liệu gốc](IAN_V2_BASELINE.md) · [Rig và animation](IAN_V2_ANIMATION_REPORT.md) · [Hiệu năng](IAN_V2_PERFORMANCE.md) · [Giấy phép](IAN_V2_LICENSES.md)

## Kiểm tra tự động

Godot 4.7.2 trên Linux. Chạy từ gốc dự án. Mỗi bài kiểm tra phải kết thúc với mã 0 và các kết quả dưới đây. Cần đọc cả cảnh báo khi thoát.

```sh
godot --headless --editor --import
godot --headless --script res://tests/ian_v2_selector_qa.gd
godot --headless --fixed-fps 60 --script res://tests/ian_v2_qa.gd
for model in ian_original ian_v2; do
  for test in player_motion district_a district_b; do
    godot --headless --fixed-fps 60 --script "res://tests/${test}_qa.gd" -- "--ian=$model" || exit 1
  done
done
```

| Phép kiểm | Kết quả |
|---|---|
| Import | Thành công. Không cần VRM trong runtime. |
| Bộ chọn | 16/16 đạt. Mặc định gốc, đổi mesh thật, giữ đối tượng rig, skin, socket, thời gian phát, camera và collider. Phục hồi ngay. Từ chối cả mesh phụ, lệch transform và thiếu texture. |
| Lỗi giả lập | Đã thử riêng trường hợp tài nguyên trống, thiếu mesh, xương hoặc skin, sai track, sai thứ tự bind. Có cảnh báo và vẫn dùng mesh gốc. |
| Animation | 85/85 clip, 4.420 cặp track, 425 cặp mẫu và 4 tư thế tay. Root khớp, độ lệch góc AABB tối đa 3,289 mm. [Nhật ký](animation_samples.txt). |
| Chuyển động | 12/12 đạt ở mỗi bản, gồm lên lề 14 cm, tường, camera và tương tác chổi. |
| Khu A | 24/24 ở mỗi bản. Cả hai lần đều báo hai đối tượng âm thanh và một resource chưa giải phóng lúc thoát. Chạy lại với `--verbose` xác định `city_ambient_loop.wav` và playback của nó. Chưa xử lý trong phạm vi thay mesh. |
| Khu B | 24/24 ở mỗi bản, gồm đường đi, đóng mở và hoạt động tại sảnh. |
| Lưới | 17.487 vị trí, 52.461 cạnh, 34.974 mặt. Blender BMesh báo 0 cạnh và 0 đỉnh non-manifold trên model đã gộp đường nối. Không phát hiện cạnh hở, sai winding, normal trung bình ngược mặt, mặt suy biến, UV đảo hoặc đỉnh thừa. UV vẫn có biến dạng cục bộ. P05 / trung vị / P95 là 771 / 986 / 1.186 texel mỗi mét. |
| Chạy liên tục | 605,08 giây thực, 550 khung hình, 72 lần đổi camera và 7 lần tải lại. Không crash. Bài này dùng bước mô phỏng cố định, không dùng làm benchmark. |
| Mô phỏng bổ sung | 600 giây vật lý, 36.000 tick và 10 lượt nạp thành phố. 140/140 điều kiện đạt trong chế độ headless. |

## Kiểm tra trực quan

Các ảnh game bên dưới đến từ hai lượt chạy với cùng kịch bản. Ảnh studio của rig không gắn đạo cụ và không thay cho bằng chứng tiếp xúc trong game.

| Tình huống | Quan sát và giới hạn |
|---|---|
| Đứng, đi, chạy, nhảy, đi khom | [Chuyển động studio](../references/videos/clips.mp4) và [cảnh game](../references/godot/v2/run.webp) có thân người, tóc và giày. Không thấy mất chi hay rig bung ở các mẫu. Chưa định lượng trượt chân ngang theo nền. |
| Ngồi và đổi hướng | [Bàn PC](../references/godot/v2/desk.webp), [góc nhìn thứ nhất](../references/godot/v2/desk_first.webp). Đã kiểm tra xoay camera. Mã xoay trái/phải trong catalog dùng lại Walk Formal. Chưa tách phép đo trượt chân khi quay tại chỗ. |
| Tương tác và xe máy | [Điện thoại](../references/godot/v2/phone_third.webp), [lái xe](../references/godot/v2/motorbike.webp), thao tác chổi và ngồi bàn đã chạy. Không khẳng định các đầu ngón tiếp xúc chính xác với điện thoại, phím, chuột hay tay lái. Cầm cần câu là **NOT IMPLEMENTED** trong source game đã kiểm tra. |
| FPS và TPS | [Đi bộ FPS](../references/godot/first.mp4) và [TPS](../references/godot/third.mp4). Không thấy mặt trong đầu ở các khung FPS đã chụp. FPS thường dùng viewmodel riêng nên không chứng minh chất lượng ngón tay IAN. |
| Cận tay | Chưa đạt. Ở cả hai bản, [camera cận](../references/godot/v2/right_hand.webp) ưu tiên thân áo và cắt mất một phần bàn tay. V2 còn góc nhọn gần nếp ngón cái. Cần kiểm tra kẽ ngón, nếp khuỷu, hông và biến dạng bàn tay dưới góc nhìn khác trước khi duyệt. |
| Cửa, lề đường, chuyển khu | Đã qua cổng [A–B](../references/godot/v2/district_b_gate.webp), [xuống](../references/godot/v2/curb_down.webp) và [lên](../references/godot/v2/curb_up.webp) lề. Kiểm tra cửa casino qua tương tác vào và ra. Chưa khảo sát clipping khi đi bộ qua mọi khung cửa. |
| Địa điểm, ánh sáng, NPC | [Khu A](../references/godot/v2/district_a_day.webp), Khu B [ngày](../references/godot/v2/district_b_day.webp), [đêm](../references/godot/v2/district_b_night.webp), [mưa](../references/godot/v2/district_b_rain.webp), [casino](../references/godot/v2/casino.webp), [ra ngoài](../references/godot/v2/return.webp), [HypeKid](../references/godot/v2/npc.webp). Chưa loại trừ mọi trường hợp xuyên áo, nhất là ở tư thế tay. |
| Save và khôi phục | Không thay schema, không lưu lựa chọn mesh, test thành phố dùng hồ sơ riêng. Chưa kiểm chứng với bộ save dài hạn của người chơi. |

## Điều kiện mở lại nghiệm thu

1. Tách kiểm tra lớp điều khiển tay khỏi phép thay mesh. Chỉnh biến dạng ngón cái, hông, khuỷu và thử lại camera cận, thao tác có đạo cụ và khớp chân ở các đoạn chuyển hướng.
2. Chạy lại trên GPU mục tiêu với renderer và độ phân giải phát hành. So sánh mức tăng trung vị tối đa 5%, P95 tối đa 10% và độ giật khi đổi góc. Theo dõi cấp phát sau nhiều lượt tải lại và điều tra âm thanh còn giữ lúc thoát.
3. Xác minh quyền thương mại, kiểm tra save và có đánh giá hình ảnh của người phụ trách art. Trong lúc chờ, lựa chọn an toàn là `ian_original`.
