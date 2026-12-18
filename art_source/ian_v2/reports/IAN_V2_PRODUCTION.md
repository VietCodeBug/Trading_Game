# IAN V2 · Quy trình tạo và chạy thử

**Version A · Original Enhanced** giữ rig, bộ animation và tỉ lệ gốc. Mở [bảng so sánh](../references/review.html) bằng trình duyệt trong thư mục đã giải nén. Có thể chuyển góc bằng hai nút mũi tên và bấm ảnh để mở kích thước đầy đủ. [Bản Blender](../blender/ian_v2.blend) đóng gói ba ảnh và có 14 shape key thử nghiệm.

![Ảnh so sánh IAN gốc và V2](../references/comparison.png)

## Chạy trong game

Từ thư mục có `project.godot`, dùng Godot 4.7.2. Chỉ cần import ở lần đầu hoặc khi asset thay đổi.

```sh
godot --headless --editor --import
godot -- --ian=ian_v2
```

Không truyền cờ hoặc dùng `-- --ian=ian_original` để dùng bản gốc. Khi đang chạy V2, mở Esc và chọn **Ian V2 → Về bản gốc** trong phần đổi model. Từ GDScript dùng `player.load_character("ian_v2")` và `player.load_character("ian_original")`. Lựa chọn không ghi vào save. Khóa cũ `ian` vẫn là PBR và `ian_shaded` vẫn chọn được như trước.

Game luôn tạo nhân vật gốc trước. [ian_mesh.gd](../../../game/rig_test/ian_mesh.gd) kiểm tra đường dẫn, transform, mesh duy nhất, các kênh skin, texture, skeleton, pose nghỉ, thứ tự bind, ma trận và các track đang phát. Chỉ thay thuộc tính `MeshInstance3D.mesh` khi đạt. Lỗi trả về cảnh báo và giữ bản gốc. Không thay skeleton đang chạy, camera, IK, socket, capsule, hoạt ảnh hay cách lưu. Để đổi lại tức thì, game vẫn giữ tham chiếu mesh gốc. Vì vậy dung lượng GLB nhỏ hơn không đồng nghĩa RAM giảm.

## Quyết định tạo hình

- Nạp và kiểm tra PBR gốc trong Blender. Dùng script Python để chọn đỉnh theo độ cong, UV và vùng cần giữ. Đặt mẫu bảo vệ ở mặt, tóc và ngón tay, giữ cực trị chiều cao. Loại mặt suy biến và các cặp đối nhau bị trùng ở biên UV. Chỉnh cục bộ các tam giác hẹp, tính normal theo góc qua đường nối UV và nắn lại các mặt UV bị đảo. Dịch chuyển sửa nếp gập lớn nhất xấp xỉ 2,82 mm.
- Tạo chiều sâu ở mí, hốc mắt, sống và đầu mũi, môi, chân mày và hàm. Thêm nếp gấp nhỏ ở khuỷu và gối. Giữ nguyên dáng cụm tóc, cấu trúc ngón và lớp áo liền thân gốc. Đây vẫn là một mesh, chưa thể thay trang phục độc lập. Không subdivision toàn thân.
- [enhance.py](../blender/enhance.py) chiếu tọa độ nghỉ lên atlas để sửa các vệt ở mặt, giảm độ trắng mắt, thêm điểm sáng, nếp khớp, móng cái, vải dệt, chỉ may, miếng vá và chi tiết đế giày. Một material dùng ba PNG 2048² gồm màu, normal tiếp tuyến +Y và ORM. R là xấp xỉ hốc tối theo độ sáng cục bộ, G là roughness, B giữ kim loại ở đồng hồ. AO chưa bake bằng ray tracing. Godot trích ảnh cạnh GLB theo cấu hình import của dự án.
- [skin.py](../blender/skin.py) giữ trọng số ở các đỉnh nguồn được chọn. Làm mượt theo cạnh tại vai, hông và bàn tay. Giảm lan ảnh hưởng ngón cái lên cổ tay và lan giữa các ngón bên dưới kẽ. Chỉ giữ bốn ảnh hưởng lớn nhất và chuẩn hóa. Với mỗi đỉnh trùng vị trí ở đường nối, xử lý vùng làm mượt theo cùng điểm.
- Lưu toàn bộ node gốc và sao chép ma trận bind trực tiếp từ GLB. Không xuất ngược rig qua trình xuất Blender. Dùng [Blender Python](../blender/render.py) để tạo file chỉnh sửa, tư thế, render và thử biểu cảm. Không có Blender MCP trong phiên.
- 14 shape key trong [expressions.py](../blender/expressions.py) gồm Blink Left, Blink Right, Smile, Angry, Sad, Surprised, Sleepy, Worried, Confused, Mouth A, Mouth E, Mouth O, Brow Up và Brow Down. Đây là biến dạng bề mặt. Mí và đồng tử dùng chung atlas, chưa có khoang miệng riêng, không đủ cho nháy mắt hoặc khẩu hình hoàn chỉnh. Không đưa shape key vào runtime. Xem [Smile](../references/ian_v2/smile.webp), [Sleepy](../references/ian_v2/sleepy.webp) và [Worried](../references/ian_v2/worried.webp).

## Dựng lại và kiểm tra

Các lệnh sau chạy ở gốc repo. Công cụ đã thử trên Linux với Blender 4.3.2, Python 3.12.14, NumPy 2.3.5, SciPy 1.17.0, Pillow 13.0.0 và meshoptimizer 0.2.30a0. Trên máy đã chuẩn bị, đặt `PYTHONPATH=/workspace/ian-tools/python`. Trên máy khác có thể dùng virtualenv và cài các phiên bản trên với `python -m pip install`. Wrapper meshoptimizer cần trình biên dịch C++ khi dựng từ mã nguồn. Pipeline này chỉ chạy offline sau khi cài.

```sh
export PYTHONPATH=/workspace/ian-tools/python
d=art_source/ian_v2
m=game/characters/ian_v2/ian_v2.glb
tmp=$(mktemp -d)
python "$d/blender/build.py" "$tmp/rebuilt.glb"
cmp "$tmp/rebuilt.glb" "$m"
python "$d/blender/audit.py" > "$tmp/rig.json"
cmp "$tmp/rig.json" "$d/reports/rig.json"
blender -b --factory-startup --python-exit-code 1 -P "$d/blender/stress.py" -- "$m" "$tmp/stress.csv"
python "$d/blender/rig_charts.py" 3D/base_basic_pbr.glb "$m" "$tmp"
```

Script kiểm tra SHA-256 nguồn, chỉ ghi vào đường dẫn GLB mới và dừng khi lưới không qua kiểm tra. Đã dựng lại hai lần, kết quả trùng từng byte với GLB bàn giao trên máy này. Script audit xuất số liệu của V2 và cây xương, TRS cùng inverse bind của bản gốc sau khi xác nhận hai bản khớp nhau.

### Render lại vào thư mục mới

```sh
mkdir -p "$tmp/blender" "$tmp/references" "$tmp/turn" "$tmp/clips" "$tmp/hands"
blender -b --factory-startup --python-exit-code 1 -P "$d/blender/render.py" -- 3D/base_basic_pbr.glb "$tmp/references/base_basic_pbr"
blender -b --factory-startup --python-exit-code 1 -P "$d/blender/render.py" -- "$m" "$tmp/references/ian_v2"
blender -b --factory-startup --python-exit-code 1 -P "$d/blender/render.py" -- "$m" "$tmp/references/ian_v2" study
```

Chế độ `study` ghi file Blender vào `$tmp/blender`. Khi mở file, bật lại Armature trong Outliner để xem xương. Để quay studio, dùng màn hình thật hoặc Xvfb với OpenGL. Chạy hai lệnh Godot lần lượt, sau đó mã hóa ảnh đã ghi.

```sh
godot --rendering-method gl_compatibility --resolution 760x880 --fixed-fps 24 --script res://art_source/ian_v2/blender/studio.gd -- "$tmp"
godot --rendering-method gl_compatibility --resolution 608x704 --fixed-fps 24 --script res://art_source/ian_v2/blender/studio.gd -- "$tmp/hands" detail
for name in turn clips; do
  ffmpeg -framerate 24 -i "$tmp/$name/%04d.png" -c:v libx264 -crf 17 -pix_fmt yuv420p -movflags +faststart "$tmp/$name.mp4"
done
```

## Chọn phương án

| Tiêu chí | Trọng số | A | B |
|---|---:|---|---|
| Nhận diện | 30% | Dựa trên hình gốc, giữ chiều cao, màu, trang phục và tỉ lệ mặt | Chưa có mẫu |
| Hình ảnh | 20% | Có thay đổi vật liệu và hình khối. Góc cận tay vẫn lộ lỗi | Chưa có mẫu |
| Animation | 25% | 85/85 clip đạt kiểm tra máy, còn giới hạn biến dạng cục bộ | Chưa có mẫu |
| Hiệu năng | 15% | Đã đo bằng trình dựng hình phần mềm. Cần GPU mục tiêu | Chưa có mẫu |
| Bảo trì | 10% | Một GLB, không thêm dependency runtime, có script dựng lại | Chưa có mẫu |

Chỉ A đủ dữ liệu để thử. Không chấm điểm giả định cho B hay quyết định thay mặc định. [Phạm vi sử dụng công cụ và tài sản](IAN_V2_LICENSES.md) ghi rõ điều kiện còn thiếu.
