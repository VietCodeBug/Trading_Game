# Cloud asset pipeline

Dựng asset 3D bằng Blender trên GitHub Actions. Máy cá nhân không cần cài Blender hay Python.

## Chạy lại

**Bằng push.** Sửa file trong `tools/asset_pipeline/` trên `feat/cloud-asset-pipeline` hoặc nhánh `asset/<tên>` rồi push. Bản này luôn dựng `harbor_cafe`.

**Bằng nút Run workflow.** GitHub chỉ hiện nút này khi `.github/workflows/blender-assets.yml` đã có trên nhánh mặc định `main`. Sau đó mở **Actions → Blender assets → Run workflow**, chọn nhánh, tên asset và số sample.

**Chạy lại một run cũ.** Mở run đó rồi chọn **Re-run all jobs**.

## Lấy kết quả

Đăng nhập GitHub, mở run, kéo xuống **Artifacts** và tải file zip. Artifact được giữ 30 ngày.

| File | Nội dung |
|---|---|
| `model.glb` | Model cho Godot, texture nhúng sẵn |
| `model.blend` | File nguồn có ánh sáng và camera |
| `front`, `back`, `left`, `right`, `perspective`, `wireframe`, `eye_level` (`.png`) | Ảnh render Cycles |
| `quality_report.json` | Số đo, lỗi hình học, ngân sách, giấy phép |

Run chỉ xanh khi mọi mục trong báo cáo đạt. `verify_output.py` đọc lại GLB mà không dùng Blender, rồi so số tam giác và kích thước với báo cáo.

## Thêm asset

1. Tạo `assets/<tên>.py` gồm `META` và `build(k)`. Lấy `assets/harbor_cafe.py` làm mẫu.
2. Dựng theo mét, +Y hướng lên, mặt tiền hướng +Z, đáy ở Y = 0.
3. Mở đầu mỗi object bằng `k.begin("Tên", pivot)`. Đặt pivot cửa tại bản lề.
4. Chọn bề mặt có sẵn trong `factory/surfaces.py`. `paint` và `metal` nhận màu theo từng mặt.
5. Ghi ngân sách, kích thước mong đợi và giấy phép vào `META`.

| File | Việc |
|---|---|
| `factory/kit.py` | Hình học, UV và chữ nổi. Không cần Blender |
| `factory/surfaces.py` | Vật liệu và texture tự sinh |
| `factory/scene.py` | Tạo object Blender, xuất GLB |
| `factory/studio.py` | Ánh sáng, camera, render |
| `factory/validate.py` | Đo và kiểm tra |

## An toàn

- Blender 4.3.2 tải từ `download.blender.org`, đối chiếu SHA-256 trong `blender.env` ở mỗi lần chạy.
- Workflow chỉ có quyền `contents: read`: không thể commit, merge hay tạo release.
- Các action được ghim theo mã commit. Mỗi run bị dừng sau 30 phút.
- `.gdignore` khiến Godot bỏ qua thư mục này. Pipeline không ghi vào `game/`.

## Đưa vào game

Chỉ làm sau khi chủ dự án duyệt ảnh và model. Khi tích hợp:

- Chép `model.glb` vào `game/assets/` và ghi nguồn vào `SOURCES.md` cùng thư mục.
- Tự thêm collision trong Godot; GLB không kèm collision. Bậc lên sàn cao 0,15 m.
- `DoorLeft`, `DoorRight` và `ServiceDoor` là object riêng, xoay quanh trục đứng tại bản lề.
