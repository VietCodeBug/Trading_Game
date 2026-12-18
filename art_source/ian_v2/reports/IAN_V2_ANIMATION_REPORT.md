# IAN V2 · Kiểm thử chuyển động

**Godot 4.7.2 · Linux · Version A.** Đạt 85/85 clip, 0 lỗi. Thời gian chạy bài kiểm thử là 48,63 giây.

## Chạy lại

Từ thư mục chứa `project.godot`, chạy lần lượt

```sh
godot --headless --editor --import
godot --headless --fixed-fps 60 --script res://tests/ian_v2_qa.gd
```

Bài kiểm thử nạp trực tiếp hai GLB và gọi `StudioAnimRig.bind_model()` cho mỗi bản. Nếu V2 hỏng, bài kiểm thử sẽ báo lỗi thay vì âm thầm dùng lại IAN gốc. Mỗi clip có một dòng kết quả. Mã thoát khác 0 khi có lỗi.

| Phép kiểm | Kết quả |
|---|---|
| Hai skeleton | 52 xương trùng tên, thứ tự, quan hệ cha con và rest transform. Đối chiếu GLB cũng cho thấy toàn bộ 52 ma trận inverse bind giống hệt. |
| Skin nhập vào Godot | 704.339 đỉnh gốc với 8 ô trọng số, 21.418 đỉnh V2 với 4 ô. Cả 52 bind đều có ảnh hưởng. Không phát hiện đỉnh thiếu trọng số, chỉ số ngoài giới hạn hoặc tổng trọng số sai quá dung sai lượng tử hóa UNORM16. |
| Track | 4.420 cặp track. Đường dẫn, đích xương, kiểu, số key, thời điểm và giá trị key khớp nhau. |
| Pose | 425 cặp mẫu, tại 0%, 25%, 50%, 75% và 100% từng clip. Kiểm thêm 4 cặp tư thế bàn tay khi mở, nắm, gõ phím và cầm chổi. |
| Transform | So sánh cả 52 xương trong hệ tọa độ thế giới ở từng mẫu, kiểm tra giá trị hữu hạn và định thức gần 1. Sai lệch vị trí `Hips` tối đa 0,000 mm. |
| Biên mesh | Skinning bằng CPU trên toàn bộ đỉnh ở từng mẫu. Chênh lệch lớn nhất giữa hai góc min hoặc hai góc max của AABB là 3,289 mm. Ngưỡng cảnh báo của bài thử là 60 mm, đường chéo tối đa 3 m. |

Thư viện GLB có 85 clip × 156 kênh TRS, tổng cộng 13.260 kênh và 144.939 key. Kiểm tra riêng dữ liệu GLB cho thấy các mốc thời gian tăng dần, mọi giá trị hữu hạn và quaternion có độ dài đơn vị. Khi nhập, Godot loại track bất biến theo `animation/remove_immutable_tracks`. Mỗi clip còn 1 track vị trí `Hips` và 51 track xoay trên `Armature/Skeleton3D`. Xương `Spine` vẫn nằm trong rig nhưng phép xoay gốc của nó chỉ dao động dưới 0,0000004 trên mỗi thành phần quaternion.

## Kiểm tra bổ sung cho bàn tay và bàn chân

Đo riêng bằng Python trên tọa độ và trọng số GLB với ma trận skinning từ Godot. Dùng 31 mốc cách đều cho mỗi clip `Walk`, `Sprint`, `Crouch_Fwd`, `Idle_TalkingPhone`, `Driving`, `Sitting_Idle`, `Interact` và 4 tư thế bàn tay ở trên. Ghép mỗi đỉnh V2 với đỉnh gần nhất ở tư thế nghỉ trong bán kính 0,1 mm. Các số dưới đây là độ lệch hình học giữa hai phiên bản.

| Vùng | Đỉnh V2 ghép được | P95 trên 221 tư thế | Tối đa |
|---|---:|---:|---:|
| Tay trái | 1.828/1.861 | 1,81 mm | 13,25 mm |
| Tay phải | 1.653/1.653 | 1,64 mm | 10,40 mm |

Cả 30 đốt ngón đều có đỉnh nhận trọng số chính từ xương tương ứng. Chênh lệch lớn nhất khi nắm tay nằm gần kẽ ngón cái và ngón trỏ, nơi giảm ảnh hưởng của `Thumb1`. Nên xem lại vùng này ở cự ly gần, nhất là khi cầm vật. Với tư thế gõ phím, chênh lệch lớn nhất là 4,24 mm.

Ở 93 mốc đi, chạy và đi khom, độ lệch lớn nhất theo chiều cao của điểm thấp nhất trên đế giày là 0,85 mm bên trái và 0,75 mm bên phải. Phép đo dùng tất cả đỉnh có trọng số chính ở `Foot` hoặc `ToeBase`. Cần xem chuyển động ngang trong game để đánh giá trượt chân.

Kiểm thử theo mẫu không loại trừ lỗi giữa các mốc, xuyên bề mặt, biến dạng cục bộ hay sai tiếp xúc với đạo cụ. Clip điện thoại và lái xe chỉ kiểm tra chuyển động của rig. Góc nhìn, va chạm, chất lượng hình ảnh và hiệu năng cần được đánh giá trong cảnh thật.

## Dữ liệu đã đo

| Tệp | SHA-256 |
|---|---|
| `3D/base_basic_pbr.glb` | `f53f19348f1d4bf9ed59c2e5a07449d040c92b9781c3c96e1451c1cedaea861f` |
| `game/characters/ian_orig_anims.glb` | `283ab3f47f9eb9efc3bec1238dcc7539f72d8c03b4d5fb7ac03adc2b65031aa1` |
| `game/characters/ian_v2/ian_v2.glb` | `49085e4f9afa6804c4ca782ed6290697ffa858230afe4f24f1e17fd45121c51a` |

## Thử từng khớp trong Blender

[stress.py](../blender/stress.py) xoay riêng 42 khớp, mỗi khớp hai góc, có đủ 30 đốt ngón. Dữ liệu gồm [84 tư thế V2](stress.csv) và [đối chứng trước khi sửa trọng số](stress_before_weight_correction.csv). Đối chứng dùng cùng lưới giảm chi tiết với trọng số gốc. Mỗi phép đo lấy độ dài cạnh sau biến dạng chia cho độ dài lúc nghỉ. Loại cạnh ban đầu ngắn hơn hoặc bằng 0,1 mm khỏi thống kê. Các tư thế này dùng để tìm giới hạn khớp, không đại diện cho một clip trong game.

- Không có tọa độ vô hạn hay cạnh được xét bị co về 0. Cực đại giảm từ 9,00× xuống 5,38× ở hông. 75 tư thế có hệ số cực đại thấp hơn, 4 bằng nhau và 5 cao hơn.
- Gập đùi phải 85° vẫn kéo một cạnh tới 5,38×. Đùi trái cùng góc có cạnh chỉ còn 1,87% chiều dài. Gập khuỷu trái 90° làm hệ số cực đại tăng từ 1,46× lên 1,56×. Ngón cái trái ở 35° có cạnh giãn 3,04×. Chưa duyệt các vùng này cho góc cận.
- [Ảnh xương](../references/skeleton.png) và [bản đồ trọng số](../references/weight_paint.png) đi kèm [ảnh cận thực tế](../references/hands/). Kiểm tra các phần liên thông dưới cao độ tay 0,8 m cho thấy năm vùng ngón riêng trên mỗi bàn tay ở tư thế nghỉ. Kết quả đó không bảo đảm các ngón không cắt nhau khi nắm.
- Trên cả hai bản, các hàm `_overlay_raise_hands_tpose` và `_overlay_typing_hands_tpose` của `StudioAnimRig` mô tả tư thế T trong khi IAN nghỉ ở tư thế A. Thử nghiệm ở Idle với chế độ mở/nắm tay đặt hai khớp `Middle1` ở Z lần lượt −0,130 m và −0,080 m trong hệ nhân vật nhìn về +Z. Camera studio phải nhìn từ sau để thấy tay. Đây là dấu hiệu cần kiểm tra khi hiệu chỉnh riêng lớp điều khiển tay. Không đổi các phép xoay gốc trong lần thay mesh này.

Để lặp lại phép đo 221 tư thế, chạy các lệnh sau từ gốc dự án sau import. Cần NumPy và SciPy.

```sh
tmp=$(mktemp -d)
godot --headless --script res://art_source/ian_v2/blender/capture.gd -- "$tmp/palette.json"
python art_source/ian_v2/blender/metrics.py "$tmp/palette.json"
```
