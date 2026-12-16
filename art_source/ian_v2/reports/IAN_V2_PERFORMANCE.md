# IAN V2 · Hiệu năng và kiểm tra trực tiếp trong Margin Bay

**Trạng thái thử nghiệm.** Godot 4.7.2 Linux chạy cảnh thật `margin_bay_city.tscn` qua Xvfb, OpenGL Compatibility và Mesa 25.0.7 llvmpipe trên CPU. Máy có hạn mức 4 lõi, không có thiết bị GPU. Cần đo lại trên phần cứng đích với Forward Plus để nghiệm thu hiệu năng GPU và độ mượt khi đổi camera. SHA-256 của V2 được ghi trong [báo cáo chuyển động](IAN_V2_ANIMATION_REPORT.md).

## Thời gian dựng khung hình

| Góc nhìn | FPS gốc → V2 | Trung vị gốc → V2 (ms) | Chênh lệch | P95 gốc → V2 (ms) | Chênh lệch |
|---|---:|---:|---:|---:|---:|
| Thứ nhất | 1,31 → 1,29 | 759,26 → 759,95 | 0,09% | 815,23 → 891,19 | 9,32% |
| Thứ ba | 1,02 → 1,06 | 978,97 → 933,69 | -4,63% | 1019,27 → 1002,04 | -1,69% |
| Cận tay | 0,71 → 1,37 | 1403,53 → 728,68 | -48,08% | 1467,70 → 786,38 | -46,42% |
| Tổng cộng | 0,95 → 1,22 | 978,97 → 763,86 | -21,97% | 1456,46 → 974,75 | -33,07% |

Các mẫu của cả ba camera nằm trong ngưỡng đề xuất trên cấu hình thử này (tăng tối đa 5% ở trung vị và 10% ở P95). Mức giảm lớn nhất thuộc về chế độ cận tay. P95 ở góc thứ nhất tăng 9,32%, sát ngưỡng 10%. Góc này thường ẩn thân IAN nên không thể quy toàn bộ chênh lệch cho mesh.

Hai lần chạy nối tiếp dùng cùng cấu hình, seed 121, điểm xuất phát ở Khu A và cửa sổ 640 × 400. Mỗi lần khởi động nạp lại thành phố trong một hồ sơ QA mới. Sau bốn khung hình đầu, mỗi góc nhìn có thêm sáu khung hình ổn định rồi mới đo 30 khoảng thời gian giữa hai tín hiệu `RenderingServer.frame_post_draw` liên tiếp. Đã yêu cầu tắt V-Sync. Trình điều khiển Xvfb báo không hỗ trợ đổi chế độ đồng bộ. Không dùng `--fixed-fps` trong phép đo này. FPS trung bình bằng 1.000 chia cho thời gian trung bình tính theo ms. P95 được nội suy tuyến tính. [Mẫu gốc](../references/godot/metrics/ian_original.csv) · [Mẫu V2](../references/godot/metrics/ian_v2.csv).

Tốc độ kết xuất phần mềm rất thấp. Số mẫu nhỏ và tải CPU của máy dùng chung có thể làm thay đổi kết quả. Cảnh có NPC và xe cộ chuyển động. Phép đo bỏ qua thời gian tải và không tách riêng chi phí của mesh.

## Độ ổn định

V2 chạy liên tục **605,08 giây theo đồng hồ thực**, gồm ghi ảnh, ghi hai đoạn di chuyển, đổi góc nhìn và nạp lại thành phố. Có 550 khung hình được dựng, 72 lần đổi camera có đo thời gian và 7 lần nạp lại cảnh. Không có lỗi kiểm tra, lỗi thực thi hay sự cố thoát đột ngột. Do kết xuất bằng CPU ở bước mô phỏng cố định 1/12 giây, 550 khung tương ứng khoảng 45,8 giây mô phỏng, tính cả lúc nạp cảnh. Cần chạy lại trên máy đích để xác nhận 10 phút chơi ở tốc độ thực.

| Mốc | Node | Node mồ côi | Resource | Bộ nhớ tĩnh Godot (MiB) | RSS (MiB) |
|---|---:|---:|---:|---:|---:|
| Ban đầu | 3.709 | 49 | 502 | 180,6 | 1.732,1 |
| Sau lần nạp lại đầu tiên | 3.709 | 49 | 502 | 182,6 | 2.046,8 |
| Sau lần nạp lại thứ bảy | 3.709 | 49 | 502 | 182,6 | 2.070,1 |

Số lượng đối tượng sau mỗi lần nạp lại giữ ở 11.211. RSS tăng khoảng 23,3 MiB giữa lần nạp lại đầu và cuối. Chưa thấy node hoặc tài nguyên tích lũy theo số lần tải. Cần theo dõi dài hơn để loại trừ rò rỉ bộ nhớ. Dòng cuối tệp CSV lặp lại lần đo thứ bảy vì kết thúc ngay sau khi nạp lại cảnh.

Ở 960 × 600, thời gian tới khung hình đầu sau khi đổi camera có trung vị 1.210,69 ms, P95 1.674,04 ms và tối đa 3.599,34 ms. Một phần lần chạy này trùng với tác vụ khác trên CPU. Các số đo cho thấy khựng trên máy thử, chưa xác định riêng chi phí đổi camera hay ảnh hưởng của V2 trên GPU.

Xem [bộ nhớ](../references/godot/metrics/memory.csv) và [khung hình đầu sau khi chuyển camera](../references/godot/metrics/switches.csv). RSS bao gồm trình điều khiển phần mềm và bộ nhớ đệm. Cột `vram_bytes` là số liệu Godot báo cho trình kết xuất này. Máy không có VRAM vật lý riêng. So sánh các lần vừa nạp xong thành phố giúp giảm nhiễu từ khác biệt về trạng thái trò chơi.

## Đối chiếu hình ảnh

[So sánh 20 cặp ảnh](../references/godot/comparison.mp4) · [Ảnh gốc](../references/godot/original/) · [Ảnh V2](../references/godot/v2/) · [Góc thứ nhất](../references/godot/first.mp4) · [Góc thứ ba](../references/godot/third.mp4)

Bộ ảnh xuất từ viewport 960 × 600. Hai clip chơi game dài bốn giây mỗi clip, gồm 48 khung hình liên tiếp, không nội suy. Kịch bản đặt IAN trước cổng, điều khiển đi bộ, chạy, quay người và dừng. Video đối chiếu ghép các ảnh cùng cảnh với hai giây mỗi cặp. Tốc độ phát 12 hình/giây được cố định khi ghi hình. Chỉ số FPS trên HUD của bản ghi không đại diện cho máy chơi game.

| Tình huống | Quan sát |
|---|---|
| Đứng yên, đi, chạy, nhảy, khom người, xoay | Các ảnh di chuyển của hai bản có cùng vị trí. Đoạn phim V2 có thao tác quay người. Dáng người và trang phục dễ nhận diện. Đường chỉ ở túi áo V2 rõ hơn. Chưa đủ mẫu để loại trừ mọi trường hợp trượt chân. |
| Xuống và lên vỉa hè Khu A | Đạt trên V2. IAN [đi xuống](../references/godot/v2/curb_down.webp) từ 0,1406 m đến 0,0008 m rồi [lên lại](../references/godot/v2/curb_up.webp) 0,1401 m. Cả hai mốc cuối đều tiếp đất. |
| Khu A → Khu B | IAN tự di chuyển qua cổng chợ đêm sau khi được đặt ở phía Khu A. Cả hai góc nhìn đều đến phía Khu B. |
| Sòng bài, NPC | Đặt IAN tại điểm tương tác. Kiểm tra vào và ra Second Chance bằng lệnh tương tác trong game, xác nhận hộp thoại HypeKid. Không đi liên tục từ nhà trọ đến sòng bài. |
| Ban ngày, ban đêm, trời mưa | Đối chiếu cùng vị trí trước Second Chance. Đường viền tóc và áo tối khó đọc vào ban đêm ở cả hai phiên bản. |
| Điện thoại, bàn PC, xe máy | Đã kiểm tra tư thế gọi điện, ngồi tại bàn và xe chạy. Ảnh góc thứ nhất không cho thấy rõ ngón tay tiếp xúc với điện thoại, bàn phím hay chuột. Góc phía sau xe che tay lái. Chưa xác nhận được tiếp xúc hoặc độ xoắn cổ tay ở các thao tác này. |
| Góc thứ nhất | Không thấy mặt trong đầu trong các khung đã xem. Khi đi bộ bình thường game ẩn thân thật và dùng `GreenboundViewmodel` riêng. |
| Cận tay | **Chưa đạt.** Cả hai bản đều có lúc camera tập trung vào túi áo, bàn tay nằm sát rìa khung. Trong [ảnh V2](../references/godot/v2/right_hand.webp) thấy góc cạnh ở kẽ ngón và không đọc rõ từng ngón. Xem [ảnh gốc](../references/godot/original/right_hand.webp). |
| Cần câu | **NOT IMPLEMENTED**. Không tìm thấy thao tác câu cá trong luồng điều khiển đã kiểm tra. |

## Chạy lại

Từ thư mục có `project.godot` trên Linux với máy chủ X11, chạy sau khi nhập tài sản. Có thể thay `xvfb-run -a` bằng màn hình X11 hiện có. Các lệnh dưới đây dùng kết xuất phần mềm để tái lập kiểm tra này. Trên GPU đích hãy bỏ hai biến môi trường, Xvfb và tùy chọn `--rendering-method gl_compatibility`, rồi chọn độ phân giải đích.

```bash
export LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2
for ian in ian_original ian_v2; do
    xvfb-run -a godot --rendering-method gl_compatibility --audio-driver Dummy \
        --resolution 640x400 --disable-vsync --script res://tests/ian_v2_perf.gd \
        -- --ian="$ian" --mode=bench
done
xvfb-run -a godot --rendering-method gl_compatibility --audio-driver Dummy \
    --resolution 960x600 --disable-vsync --fixed-fps 12 --script res://tests/ian_v2_perf.gd \
    -- --ian=ian_original --mode=stills
xvfb-run -a godot --rendering-method gl_compatibility --audio-driver Dummy \
    --resolution 960x600 --disable-vsync --fixed-fps 12 --script res://tests/ian_v2_perf.gd \
    -- --ian=ian_v2 --mode=review
```

Để kiểm tra riêng vỉa hè, đổi `--mode=review` thành `--mode=curb` trong lệnh cuối. Mỗi lần chạy in đường dẫn hồ sơ QA riêng chứa CSV và ảnh PNG. `review` ghi ảnh và chuỗi video rồi tiếp tục đổi camera và tải lại cảnh. Để chỉ thử độ ổn định, dùng `--mode=soak` và bỏ `--fixed-fps 12`. Mỗi lần nạp cảnh đều kiểm tra khóa nhân vật, 52 xương và 85 clip để phát hiện trường hợp game tự chuyển về bản gốc.

## LOD trong Godot

Giữ `meshes/generate_lods=true` theo dự án. Đọc dữ liệu index của ArrayMesh sau khi import, rồi kiểm tra bằng cảnh studio có một mesh IAN và một mặt phẳng hai tam giác. Script `studio.gd` với tùy chọn `detail` thay đổi `mesh_lod_threshold` và đọc số primitive nhìn thấy sau khi dựng từng khung. Bảng đã trừ hai tam giác của mặt phẳng. Phép đo xác nhận engine chọn được các mức chi tiết, chưa xác định mức độ dễ nhận thấy của chuyển tiếp ở mọi khoảng cách.

| Ngưỡng studio | Gốc | V2 |
|---:|---:|---:|
| 0 | 1.200.000 | 34.974 |
| 1 | 75.000 | 34.974 |
| 2,5 | 75.000 | 17.486 |
| 5 | 37.500 | 8.742 |
| 10 | 37.500 | 4.372 |
| 18 | 37.500 | 2.186 |
| 30 | 37.500 | 1.094 |

LOD0 và LOD1 nằm trong khoảng đề xuất. LOD2 tự sinh có 8.742 tam giác, vượt 742 so với mục tiêu 8.000. Giữ nguyên các mức tự sinh trong nhánh thử nghiệm. Không thay ngưỡng LOD của camera game. Đường viền ngón và mặt cần được duyệt trước khi giảm thêm.

## Kiểm tra bổ sung đủ 600 giây mô phỏng

Dùng [bài kiểm tra vật lý](../../../tests/ian_v2_simulation.gd) để bổ sung cho 605,08 giây chạy có dựng hình. Kiểm thử headless chạy thành phố qua 36.000 tick ở 60 Hz. Cứ năm giây mô phỏng đổi camera, sau mỗi phút kết thúc cảnh và khởi tạo lượt kế tiếp. Tổng cộng 10 lượt nạp thành phố, 120 lần kiểm tra camera, 140/140 điều kiện đạt trong 34,32 giây thực. [Nhật ký](physics_samples.txt) cho thấy số node, resource và node mồ côi ở cuối mỗi phút đều giữ nguyên. Bộ nhớ tĩnh tăng khoảng 0,46 MiB từ phút đầu đến phút cuối. Đây là phép thử logic tại điểm xuất phát, không dùng để kết luận về GPU, chất lượng hình ảnh hay tốc độ chơi thực.

```sh
godot --headless --fixed-fps 15 --script res://tests/ian_v2_simulation.gd -- --ian=ian_v2
```
