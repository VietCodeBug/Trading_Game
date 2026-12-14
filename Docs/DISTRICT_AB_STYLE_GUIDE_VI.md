# Hướng dẫn đồng bộ hình ảnh và code khu A – B

[Ảnh mẫu và nguồn](DISTRICT_AB_VISUAL_REFERENCES_VI.md) · [Lộ trình](DISTRICT_B_ROADMAP_VI.md) · [Nghiệm thu](DISTRICT_B_ACCEPTANCE_VI.md)

**Quyết định mỹ thuật.** Lấy phố khu A làm chuẩn. B là tuyến phố tiếp tục từ quảng trường ra biển. Khác biệt bằng công năng, chiều sâu mái và ánh sáng cục bộ. Khung hình kiểm tra khó nhất là lúc nhìn thấy cả hai khu cùng lúc. Nếu phải đổi camera, phơi sáng hoặc tỷ lệ người để B trông đẹp, sửa cảnh B trước.

Tài liệu đối chiếu bản game mở rộng `32c2798`. Trên `forexnew` có thể đọc [mã dựng khu A](../game/city/district_a_world.gd). Phần mã B nêu dưới đây nằm trên bản mở rộng, xem [mốc nguồn](PLAN_2026-12-14_DISTRICT_B_BLENDER_VI.md). Các tên API mới chỉ là đề xuất. Tài liệu chưa triển khai thay đổi runtime.

## 1. Đọc code hiện tại trước khi thêm chức năng

| Phần | Hiện trạng kiểm tra được | Yêu cầu khi triển khai |
|---|---|---|
| World | `DistrictAWorld` tạo B. `DistrictB.build(world)` giữ tham chiếu `city` và thêm node vào world | Giữ một WorldEnvironment, camera người chơi, mặt trời và hệ giờ. Đổi nội thất theo cơ chế hiện hành |
| Vòng cập nhật | `_process` gọi `_update_day_night_and_weather` rồi `_update_plaza_clock` rồi `district_b.tick` | Tạo dữ liệu dùng chung trước khi B đọc trong cùng frame. Không thêm bộ đếm giờ riêng trong B |
| Công trình | A dùng `g2b`, B dùng `surface`. Cùng đổi (x,y,z) thành (x,−z,y), B cộng thêm offset theo cụm | Kiểm tra khối 1 m, hướng trước và pivot sau import. Không áp offset hai lần hoặc scale toàn quận để chữa một model |
| Mặt đất | `SIDEWALK_Y = 0.14` ở A. `BayWalk` có tâm Y=0.07, cao 0.14 ở B | Dùng cùng mốc mặt đi bộ cho nền, chân cột, ghế, chân NPC và điểm đứng tương tác |
| Đạo cụ | A và B đều dùng `ParkBench`. A có `StreetLampModern`, B thêm đèn bến và đèn phố | Dùng mẫu ghế A ở đầu B. Đổi đèn theo công năng sau cổng. Giữ chiều cao tay vịn và mặt ngồi hợp với cùng rig |
| Vật liệu | A có `_mat` và `_textured_mat`. B gọi `city._mat` và có bộ nhớ đệm theo màu | Nếu hai vật liệu cùng màu nhưng khác độ nhám hoặc phát sáng, khóa cache cần phân biệt chúng. Không chỉnh tài nguyên dùng chung trong lúc đổi màu một quầy |
| Chữ | `_label3d` đặt pixel_size 0.004, outline_size 6, màu viền #080d14. B gọi `city._add_glowing_sign` qua `_sign` | Dùng hàm chung cho bảng chỉ hướng. Biển thương hiệu có thể khác kiểu chữ, không thay toàn bộ font UI khi vào B |
| Tương tác | `_point` của B thêm ID có tiền tố `bay:` vào `city.interactables` | Dùng cùng luồng chọn mục tiêu, nhãn phím, HUD và quyền điều khiển. Không thêm trình bắt phím riêng cho từng đạo cụ |
| Đường đi | `Plan.configure(self)` sau ngoại cảnh và trước `_hall()` | Đăng ký va chạm ngoài trời trước bước đó. Không đưa collider nội thất vào lưới GPS đường phố |

## 2. Sửa sai khác ngày đêm mà vẫn giữ không khí chợ

**Phát hiện từ code.** A tính `night_factor` từ độ cao mặt trời, đèn đường tăng thêm khi mưa. B dùng hai khoảng smoothstep theo phút 05:00–07:00 và 16:40–18:40, rồi truyền `night` cho nước, nền và độ sáng đèn. Hai cách này có cùng giờ đầu vào nhưng khác đáp ứng. Ví dụ lúc 06:00, hệ số tối của A xấp xỉ 0,667 và B bằng 0,5. Đây là phép tính từ công thức, chưa phải phép đo độ sáng màn hình.

A còn đổi độ nhám asphalt từ 0,86 xuống 0,24 khi mưa. Shader `paving/promenade.gdshader` của B nhận `night` trong bản kiểm tra. Khi rà mưa, thử cùng đường nối từ phía A lẫn phía B. Mặt gạch và nhựa đường có thể phản sáng khác nhau, nhưng phải cùng cho thấy trạng thái mưa.

### Đề xuất thay đổi nhỏ nhất

1. Ghi ảnh và log bản cũ ở 06:00, 12:00, 17:30, 18:00, 19:00 và 03:00. Ghi rõ liệu đèn B bật sớm do chủ ý hay do công thức.
2. Tận dụng `DistrictAWorld` làm chủ dữ liệu. Cho B đọc cùng giá trị `night_factor`, `weather_mode` và hệ số ướt đã được tính ở world. Nếu chưa có hệ số ướt, thử ánh xạ trời khô = 0, mưa = 1 rồi chuyển tiếp có kiểm soát. Không tính lại mặt trời trong shader từng khu.
3. Để đèn đường công cộng theo giờ và mưa chung. Biến riêng `market_open_blend` chỉ dùng cho đèn lồng, đèn hàng quán. Biển casino dựa vào logic mở cửa hiện có. Không dùng lịch casino điều khiển trời hoặc màu nước.
4. Nếu B vẫn cập nhật theo ngưỡng `0.005` của `last_light_level`, phải phát hiện cả thay đổi mưa khi giờ đứng yên. Thử đảo mưa vào trưa, sau đó đổi lại trời khô. Nền không được mắc ở trạng thái ướt. Mỗi đèn có duy nhất một nơi cập nhật.
5. Đọc kỹ `build()`. Vòng thu thập đèn chỉ thấy OmniLight3D là con trực tiếp trước `_casino()`. Khi thêm đèn dưới node của GLB hoặc sau bước này, đăng ký rõ vào nhóm thích hợp và giữ năng lượng gốc. Tránh áp hệ số nhiều lần lên giá trị khung hình trước.
6. Tách thay đổi dữ liệu, vật liệu và lịch shop thành ba phần có thể kiểm tra riêng. So lại ánh sáng khu A tại quán cà phê sau mỗi lượt. Khi cần hoàn tác, bỏ lớp thay đổi của B trước, giữ hoạt động thị trường và giờ game.

| Dữ liệu đề xuất | Chủ sở hữu | Nơi đọc | Điều phải đúng |
|---|---|---|---|
| `night_factor` trong 0–1 | World, tính một lần | Trời, sương, đèn công cộng, đầu vào chung của nước và nền | A và B đọc cùng giá trị đầu vào trong một frame. Có thể ánh xạ khác nhau theo vật liệu |
| `wetness` trong 0–1 | World, từ thời tiết | Nhựa đường A, gạch B, vệt phản sáng kè | Mưa đổi được khi giữ nguyên giờ. Không áp lên sàn có mái hoặc trong phòng |
| `market_open_blend` | B, theo lịch chợ | Biển quầy, đèn lồng | Không ghi đè ambient, mặt trời hay bóng đổ chung |
| `clock_open` hiện có | Logic Second Chance | Chữ và trạng thái cửa | Qua 03:00 cửa đóng, đèn đường và bến còn hoạt động |
| `wind_xz` nếu cần | Một nguồn ở world | Mây, vải, gợn nước | Cùng hướng chính, khác biên độ. Giảm chất lượng không đổi hướng |

## 3. Bảng màu và quy tắc phân khu

| Vai trò | Mốc tham chiếu từ code | Cách dùng |
|---|---|---|
| Nền A | #3a404a nhựa đường, #c6c1b7 vỉa, #9a978f bó vỉa | Đây là tham số màu trong hàm tạo vật liệu, không phải giá trị pixel sau chiếu sáng. Lấy vật liệu và ảnh đã render làm chuẩn |
| Dấu đường | #ebe7dd trắng, #ebb834 vàng | Giữ cùng ý nghĩa, bề rộng và độ nhám của vạch dẫn đường hai phía |
| Đèn | #ffd99e đèn phố A, #ffbc88 hắt ban công B | Giữ trắng ấm trên mặt người. Đèn màu chỉ nhấn khu vực nhỏ, không nhuộm da toàn tuyến |
| Biển B | INK #1c3043, GOLD #ffcf72, MINT #78edce, ROSE #ff6580 | Nền tối, vàng cho lối chính, xanh cho chỉ dẫn, hồng cho điểm nhấn casino. Giữ nội dung chữ và hình dạng để phân biệt khi mất màu |

**Tuyến chuyển tiếp đề xuất.** Từ đồng hồ Z≈21.8 đến cổng Z=29 giữ ngôn ngữ vỉa hè A. Qua cổng tới đường ngang Z=39 cho gạch B xuất hiện từ đường viền rồi mới mở hết mặt lát. Giữ cao độ 0.14 m. Từ Z=39 trở đi cho phép mái hiên, đồng và biển đứng nổi bật hơn. Không đổ thêm tấm nền trùng mặt. Ở bến, chuyển qua gỗ bằng nẹp có lý do cấu tạo. Kiểm tra khi camera quay ngược để thấy cả hai vật liệu.

## 4. Cách duyệt một bộ model mới

- **Đặt cạnh mẫu chuẩn.** Trong một cảnh thử riêng, đặt IAN, ghế ParkBench, ShopCoffee và một khoang mới. Dùng ánh sáng trưa của game. Nhìn cùng cỡ cửa và tỷ lệ nhân vật. Nếu cần đổi chiều cao camera để cứu một căn, sửa chính căn đó.
- **Kiểm UV.** Đặt texture ô chia mét lên cửa và tường trước. Lấy mật độ vân của vật liệu tương ứng ở A làm mốc. Chênh trên 15% giữa hai mảng cùng vật liệu là tín hiệu xem lại UV, không phải kết luận tự động. Với mesh B thiếu UV0, thử riêng một module theo [hướng dẫn vật liệu](RESEARCH_DISTRICT_B_RENDERING_VI.md).
- **Kiểm độ bóng.** Gạch, vữa và gỗ là nền mờ. Đồng và kính chỉ chiếm vùng nhỏ. Nếu model nhìn như đồ nhựa, xem roughness, normal, kích thước bevel rồi mới xét đổi ánh sáng. Không tăng bloom cả world để cứu biển chữ.
- **Kiểm người.** Tái dùng rig và tỷ lệ NPC hiện có. Để một người đi từ A qua B mà không đổi chiều cao, tốc độ chân, bóng dưới chân hay phong cách trang phục giữa đường. Ảnh ngoài dự án không quyết định tạo hình nhân vật.
- **Kiểm tải.** Tái dùng mesh và material theo vai trò. Không nhân đôi texture trong từng quận. Tách cụm đủ nhỏ để tắt theo tầm nhìn. Đo chi phí khi cả A và B hiện trong một khung hình.

## 5. Điều kiện để duyệt thay đổi

Đính kèm ảnh V01 và V02 trong [bảng ảnh](DISTRICT_AB_VISUAL_REFERENCES_VI.md), ảnh mục tiêu của hạng mục, video đi và quay lại, mã ca AB trong [kế hoạch nghiệm thu](DISTRICT_B_ACCEPTANCE_VI.md), trạng thái từng ca và giới hạn chưa kiểm chứng. Không duyệt đồng bộ chỉ bằng một ảnh Blender hoặc một lần headless QA.

### Prompt cho coder

~~~text
Đọc DISTRICT_AB_STYLE_GUIDE_VI.md, DISTRICT_AB_VISUAL_REFERENCES_VI.md và nhóm AB trong DISTRICT_B_ACCEPTANCE_VI.md trên forexnew. Trên worktree game, tìm các hàm bằng tên thay vì số dòng. Nêu ba thứ lấy từ A, một điểm nhấn riêng của B và mã ảnh V dùng để kiểm tra. Dựng một module trước rồi so với ShopCoffee và ParkBench trong cùng ánh sáng.

Đối chiếu cách tính đêm và mưa của A và B. Dùng lại dữ liệu từ world, chỉ tách lịch đèn thương mại. Không tạo WorldEnvironment, camera đi bộ hoặc HUD mới. Không đổi giờ mở cửa, kết quả forex hay lịch người đi bộ. Nếu cần thêm API, ghi rõ ai tạo và ai chỉ đọc. Chạy các ca AB, báo kết quả thực tế và gửi ảnh cùng tọa độ trước/sau. Thiếu bản mở rộng thì ghi rõ phần bị chặn, không suy ra đạt từ ảnh mẫu.
~~~
