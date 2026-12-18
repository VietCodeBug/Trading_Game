# Khu B · Nghiên cứu dựng bờ biển, bầu trời và phố đêm

[Ảnh mẫu cho từng hạng mục](DISTRICT_AB_VISUAL_REFERENCES_VI.md) · [Quy ước chung A và B](DISTRICT_AB_STYLE_GUIDE_VI.md)

[Triển khai theo buổi](DISTRICT_B_ROADMAP_VI.md) · [Quy trình Blender](PLAN_2026-12-14_DISTRICT_B_BLENDER_VI.md) · [Nghiệm thu](DISTRICT_B_ACCEPTANCE_VI.md)

Câu hỏi đầu tiên khi đứng ở bến là liệu người chơi có nhìn ra nước xanh, phân biệt được bờ xa với trời và thấy một điểm đáng ghé. Làm ba điều này trước khi thêm tàu, hạt bụi hoặc nhiều bóng đèn.

## 1. Đo tài sản trước khi dựng thêm

Đọc trực tiếp phần JSON của 5 GLB trong `game/assets/district_b` tại bản làm việc `32c2798`. Mỗi file có một mesh. Các primitive đều là tam giác có chỉ số. Cộng số index chia ba cho từng primitive và kiểm tra thuộc tính `TEXCOORD_0`. Kết quả chỉ nói về dữ liệu nguồn, không đo số tam giác thực vẽ trong một khung hình, tốc độ GPU hay số lệnh vẽ.

| File | Tam giác | Primitive | Vật liệu | Primitive có UV0 |
|---|---:|---:|---:|---:|
| HarborFront.glb | 65 260 | 42 | 42 | 0 |
| PierShops.glb | 23 208 | 21 | 21 | 0 |
| LanternGate.glb | 41 540 | 8 | 8 | 0 |
| BayPark.glb | 86 912 | 22 | 22 | 0 |
| ChartwellLights.glb | 91 568 | 30 | 30 | 0 |
| **Tổng** | **308 488** | **123** | **123** | **0** |

Tổng vật liệu là tổng mục theo từng file, có thể trùng màu giữa các file. Các panel cửa sổ gắn riêng trong Godot không nằm trong phép đo này.

**Hệ quả.** Thêm ảnh gạch vào material đòi tọa độ vân. Thử hai phương án trên đúng một khoang casino. A tạo UV0 trong Blender, kiểm bằng ô vuông 1 m rồi chuyển sang vân thật. B dùng world triplanar cho phần đá tĩnh ở Godot. So góc vát, độ liên tục, độ nhòe ở xa và thời gian GPU. Dùng UV rõ ràng cho chữ, khung có hướng, cửa và đồ chuyển động. Giữ material theo chức năng, tránh tạo một material cho mỗi sắc cửa. Chỉ gộp màu bằng vertex color sau khi xác minh xuất và đọc màu đỉnh đúng.

## 2. Bầu trời và ánh sáng

Bản mở rộng tạo `WorldEnvironment` trong `game/city/district_a_world.gd`, hàm `_setup_sky_and_lighting()`. Shader dùng chung ở `game/assets/district_a/sky_district_a.gdshader` đã có thông số thiên đỉnh, đường chân trời, sương và mây. Trước tiên tìm nơi cập nhật theo giờ trong game. Thay đổi đúng nguồn giá trị đang ghi mỗi khung hình. Nếu sửa trực tiếp material rồi giá trị bị ghi đè, kiểm tra nơi cập nhật trước khi thêm một môi trường nữa.

| Giờ thử | Dải màu gợi ý từ cao xuống thấp | Độ sâu và chi tiết | Lỗi phải nhìn |
|---|---|---|---|
| 06:00 | Xanh xám → đào nhạt | Mép mây ấm, sương nhẹ che chân nhà, mặt biển xanh ngắt quãng | Tường ở phía khuất tối mất cửa |
| 12:00 | Xanh lam → xanh sữa | Mây cao trôi chậm, bóng mây thấp nhạt hơn. Mái hiên tạo bóng đọc được | Trắng cháy, vật liệu đồng giống nhựa |
| 19:00 | Chàm → tím xám → hổ phách mỏng | Đường chân trời giữ màu sau khi đèn phố bật. Vòng quay là điểm sáng xa | Dải cam ngang thẳng, cửa sổ và chữ hòa vào nhau |
| 03:00 | Xanh đen → lam bụi | Vẫn thấy viền mây và bóng xa. Sao mờ hơn đèn phố, ít sao gần mặt nước | Nền đen đặc, sao xuyên mái, casino đóng mà toàn phố tắt |

1. Dùng dữ liệu giờ mặt trời hiện có để nội suy các mốc màu và sương qua nửa đêm. Tạo một đoạn thử tăng tốc từ 17:30 đến 19:30 và từ 23:50 đến 00:10. Theo dõi cả hướng nhìn về và ngược mặt trời.
2. Lớp mây lớn định dáng, lớp nhỏ chỉ làm mềm viền. Cho cả hai cùng hướng gió, tốc độ lệch. Khi mưa, giảm tương phản ngôi sao và bờ xa. Nếu chưa có mưa ở bản chơi, dùng thông số thử riêng. Không mở thêm một hệ thống thời tiết trong buổi đầu.
3. Giữ nguồn sáng mặt trời chung cho A và B. Tách màu đèn phố khỏi độ sáng trời. Thử ánh hắt cục bộ ở cửa, quầy trà và đầu bến. Với từng đèn, bật tắt để xác nhận tác dụng lên mặt người và sàn. Tắt đổ bóng ở đèn phụ trước khi bỏ chi tiết.
4. Khi máy yếu, bỏ chi tiết mây tần số cao và giảm đèn phụ. Giữ chuyển màu theo giờ, độ rõ đường chân trời và ánh sáng ở điểm tương tác.

## 3. Mặt biển, kè và đường chân trời

`game/assets/district_b/tide.gdshader` hiện dùng `unshaded`, có `night` và ba điểm neo `berth_0..2`. Kiểm tra shader thực nhận màu nào khi đổi thời gian. Tăng độ sáng đèn 3D không tự bảo đảm mặt biển này sáng theo. Ưu tiên chỉnh màu và dải phản chiếu ở nguồn shader.

| Lớp từ gần tới xa | Cách dựng thử | Phép thử quyết định |
|---|---|---|
| Mép kè | Màu lục lam ở vùng gần, vệt bọt đứt đoạn dưới chân kè. Dùng vị trí thế giới, không bám camera | Đi ngang 10 m, bọt không chạy theo mắt và không leo lên gỗ |
| Mặt vịnh | Hai lớp gợn khác tần số, cùng chiều gió chính. Giảm biên độ chi tiết xa, giữ xanh đậm ở giữa vịnh | Nhìn từ trên xuống và ngang, không thấy lưới lặp hay hạt nhiễu giật |
| Tàu | Ba neo XZ (24.4,139.4), (10,141), (36,136). Khớp bọt với thân và hướng tàu. Không thêm vệt sóng chạy cho tàu đang neo | Giữ máy 30 giây. Không có thuyền bay khỏi nước hoặc bọt lơ lửng |
| Cá cắn | Gửi vị trí phao, thời điểm và cường độ vào hiệu ứng riêng, vòng gợn phai trong khoảng 1 giây. Chỉ một phiên câu đang hoạt động | Màu phao và chữ vẫn đọc được khi tắt âm hoặc hạ cấu hình |
| Phản chiếu xa | Chia ánh vàng và cyan thành vệt đứt theo gợn. So từ ba điểm, chỉnh theo góc nhìn, giữ khoảng nước tối giữa cụm | Tắt đèn hoặc đổi giờ thì vệt cũng đổi. Không dùng camera phản chiếu thứ hai khi chưa đo |
| Bờ xa | Ba lớp cao độ, độ bão hòa giảm theo khoảng cách. Tách một khoảng trời quanh vành quay. Giữ vùng dưới có mái hiên, ban công, cửa theo cụm | Chụp X=17,25,33 và Z=126. Mép vành không bị nóc nhà sáng cắt ngang |

Gió và thay đổi ánh sáng là tín hiệu nền. Phao chỉ chìm rõ khi cá cắn. Tránh dùng cùng nhịp hoặc cùng màu cho tín hiệu chơi và sóng trang trí. Ở chất lượng thấp, giảm lớp nhiễu xa trước khi tắt dấu hiệu trò chơi.

## 4. Blender, vật liệu và ánh sáng phố

- **Khoang mẫu.** Chụp cạnh cửa ở 2 m, cả mái đón ở 10 m và dáng tháp ở 25 m. Ở 2 m ưu tiên gờ, góc khuất và mép tiếp xúc. Ở 10 m kiểm tra nhịp cửa. Ở 25 m chỉ giữ hình khối và chữ lớn. Vít, dây điện và ống nước chỉ đặt khi nhìn ra chức năng.
- **Vật liệu.** Bắt đầu từ vật liệu mờ. Kính nhìn vào phòng giả ưu tiên panel nội thất có chiều sâu và bề mặt đục hơi bóng. Dùng alpha thật khi cần nhìn xuyên. Thử alpha scissor cho lá hoặc lưới có ranh giới cứng. Kiểm tra normal map OpenGL +Y dưới nguồn sáng lệch, đặc biệt ở khe lát đường.
- **Vị trí.** Khi dựng module thủ công, đo bằng một khối 1 m. Kiểm tra cạnh dài vào Godot vẫn đúng 1 m, mặt trước nhìn ra phố, pivot ở điểm lắp và chỉ có một bản collider. Blender không quyết định thời điểm bật bảng mở cửa.
- **Nguồn tạo.** `build_district_b.py` ghép mặt theo nhóm màu. Khi muốn tách dãy ở xa, phân nhóm ngay lúc dựng theo ô phố thay vì cố tách GLB cuối bằng tọa độ đỉnh. Dùng seed riêng cho từng dãy để sửa một căn không thay toàn bộ màu cửa sổ bên kia phố.
- **Lặp lại.** So hai lần build bằng kích thước hộp bao, số mesh, material, tam giác và ảnh cùng góc. Nếu hai file khác mã hash, kiểm tra metadata trước khi kết luận hình học đã đổi.

## 5. Chọn cách tối ưu bằng phép thử

| Triệu chứng | Thử từng thay đổi độc lập | Giữ thay đổi khi |
|---|---|---|
| Quay mặt về biển giảm FPS | Ẩn ChartwellLights rồi thử lại. Sau đó hạ riêng chi phí shader nước | Tìm được yếu tố gây chậm, không giảm chất lượng cả hai cùng lúc |
| CPU bận khi nhìn nhiều đèn, ghế | So bản cũ và MultiMesh theo từng cụm phố cho vật tĩnh cùng mesh, material. Giữ tương tác ở node riêng | Giảm chi phí gửi lệnh, khi quay đi cụm khuất không còn cần vẽ. Không gộp cả bến thành một nhóm |
| Nhà xa tốn hình học | Kiểm tra mesh LOD khi import. Thử HLOD thay cụm xa bằng khối có mặt đứng đơn giản. Đặt vùng chuyển rồi đi qua lại | Chi tiết không nhảy rõ, giữ đường mái và váy sáng quanh cửa |
| Đi sau khối nhà vẫn tốn tài nguyên | Thử occluder đơn giản phía sau tường đặc. Đo riêng trong phố hẹp và ở bến mở | Lợi ích ở phố vượt chi phí CPU, không mất nhà khi nhìn qua ô cửa |
| Tải cảnh lần đầu khựng | Tách lần đầu và lượt đã làm nóng. Đo lượt gọi tạo NPC, vật liệu và shader trước khi giảm mô hình | Có số đo thời gian tệ nhất cải thiện, không đưa khựng sang lúc nhấn E |

## 6. Nguồn kỹ thuật và quyết định áp dụng

Các liên kết dưới đây là tài liệu Godot Stable tra ngày 14/12/2026. Đối chiếu phiên bản cài trên máy trước khi dùng tên thuộc tính. Các thông số mỹ thuật, khoảng cách và ngân sách trong kế hoạch là đề xuất của dự án.

1. [Định dạng 3D và Blender](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html) · Giữ GLB cho quy trình xuất tường minh và dùng lại cùng tệp trên máy khác.
2. [StandardMaterial3D, ORM, normal và triplanar](https://docs.godotengine.org/en/stable/tutorials/3d/standard_material_3d.html) · Chọn cách đặt texture cho mesh thiếu UV, kiểm tra alpha và hướng normal.
3. [Mesh LOD](https://docs.godotengine.org/en/stable/tutorials/3d/mesh_lod.html) và [Visibility ranges](https://docs.godotengine.org/en/stable/tutorials/3d/visibility_ranges.html) · Phân biệt giảm chi tiết của một mesh với thay toàn cụm theo tầm nhìn.
4. [MultiMesh](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html) · Chia cụm theo vùng vì việc ẩn hiện không thực hiện độc lập cho từng instance.
5. [Occlusion culling](https://docs.godotengine.org/en/stable/tutorials/3d/occlusion_culling.html) · Đo chi phí truy vấn và phần cảnh thực sự được che trước khi triển khai rộng.
