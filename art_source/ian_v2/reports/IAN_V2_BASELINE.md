# IAN V2 · Mốc so sánh

Bản game kiểm tra nằm ở `feat/district-b-night-market`, commit `e63c84af3647e93113f03798daff8cc72dc82d5d`. Nhánh `main` tại `3f8001b` chỉ có tài liệu. Nhánh thử nghiệm `feat/ian-character-v2` tách từ bản có cả hai khu và casino. Các file 3D gốc, hình mẫu, thư viện chuyển động và script source giữ nguyên.

## Mô hình thực sự chạy

1. [project.godot](../../../project.godot) dùng Godot 4.7, Forward Plus, vào `game/city/margin_bay_city.tscn`. [margin_bay_scene.gd](../../../game/city/margin_bay_scene.gd) khởi tạo `RigTestPlayer` ở Khu A.
2. [rig_player.gd](../../../game/rig_test/rig_player.gd) gọi `load_character("ian")`, trỏ tới [base_basic_pbr.glb](../../../3D/base_basic_pbr.glb). `ian_shaded` là lựa chọn cũ trong menu. [build_ian.py](../../build_ian.py) dựng một IAN khác với ba clip cơ bản. Chạy lại script đó không phải cách cập nhật nhân vật đang chơi.
3. [retarget_to_original_ian.py](../../retarget_to_original_ian.py) căn chỉnh T-pose tạm thời để chuyển chuyển động lên A-pose gốc. [ian_orig_anims.glb](../../../game/characters/ian_orig_anims.glb) có 85 clip và một tam giác phụ để mang skin. Không dùng tam giác này làm hình học nhân vật.
4. [studio_anim_rig.gd](../../../game/rig_test/studio_anim_rig.gd) nạp clip, chuẩn hóa tên và thay phần đường dẫn trước tên xương. [ian_anim_catalog.gd](../../../game/rig_test/ian_anim_catalog.gd) liệt kê thao tác gameplay, nhiều thao tác dùng chung một clip. Các chế độ camera là `FIRST_PERSON`, `THIRD_PERSON`, `HAND_CLOSEUP`. Ở FPS mặc định, GreenboundViewmodel dựng đạo cụ riêng và cơ thể có thể bị ẩn.
5. [player_motion_qa.gd](../../../tests/player_motion_qa.gd) đã qua 12/12 trước khi tích hợp. Kết quả và giới hạn về tốc độ khung hình ở [báo cáo hiệu năng](IAN_V2_PERFORMANCE.md).

## Tọa độ glTF và số liệu nguồn

| Chỉ tiêu | Gốc PBR | Gốc Shaded | V2 · A |
|---|---:|---:|---:|
| Dung lượng GLB, byte | 73.304.108 | 68.697.812 | 11.035.184 |
| Tam giác mức cao nhất | 1.200.000 | 1.200.000 | 34.974 |
| Đỉnh xuất gồm đường nối UV và normal | 704.339 | 704.339 | 21.418 |
| Xương | 52 | 52 | 52 |
| Ô trọng số mỗi đỉnh | 8 | 8 | 4 |
| Mesh / material | 1 / 1 | 1 / 1 | 1 / 1 |
| Ảnh nhúng 2048 × 2048 | 3 | 1 | 3 |
| Chiều cao A-pose, mét | 1,901051 | 1,901051 | 1,901051 |

- Hai bản gốc có hộp bao từ `(-0.508441, 0, -0.223314)` đến `(0.508849, 1.901051, 0.226801)`. Bản A từ `(-0.508441, 0, -0.222828)` đến `(0.508654, 1.901051, 0.226540)`. Trục Y hướng lên, mặt nhìn về +Z. Chiều cao thực tế là mốc giữ nguyên, kể cả tóc.
- PBR gốc có 600.000 vị trí hình học duy nhất. Bản A có 17.487 vị trí. Tỉ lệ giảm số tam giác LOD0 là 97,09%. Giá trị này không suy ra mức tăng FPS.
- [rig.json](rig.json) chứa toàn bộ cây xương theo thứ tự skin. Mỗi phần tử có chỉ số node, node cha, tên, TRS cục bộ, node con và ma trận inverse bind 4 × 4 theo cột. `Hips` là gốc dưới `Armature`. Hai tay mỗi bên có năm chuỗi ba đốt. Đường dẫn mesh là `Armature/Skeleton3D/model`. Đường dẫn track là `Armature/Skeleton3D:Hips` cho vị trí và `Armature/Skeleton3D:<tên xương>` cho 51 phép xoay mỗi clip. [Báo cáo animation](IAN_V2_ANIMATION_REPORT.md) giải thích track hằng của Spine.
- Ảnh [chính diện A-pose](../references/base_basic_pbr/front.webp), [T-pose tạm](../references/base_basic_pbr/t_pose.webp), [tám hướng và chi tiết](../references/review.html) dùng Blender Cycles với camera trực giao. Các camera chi tiết dùng khung riêng, trùng khớp giữa hai bản.

## Nhận diện

[Ảnh mẫu](../../reference/ian.png) và tài liệu nhân vật trên main mô tả IAN, 24 tuổi, người gầy, mặt dài, da ngăm, tóc đen nâu dựng thành cụm, chân mày dày, mí nặng, mắt tối và râu lún phún. Giữ áo hoodie xanh xám, hai dây kem, vết bẩn ở túi, quần nâu một bên rách một bên vá, đồng hồ tay trái và giày đế kem. Bản A vẫn giữ bất đối xứng nhẹ ở trán, cổ tay và hai giày của mesh ban đầu.
