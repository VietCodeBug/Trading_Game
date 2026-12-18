# Khu B · Kế hoạch nghiệm thu và mẫu biên bản

[Lộ trình](DISTRICT_B_ROADMAP_VI.md) · [Đặc tả hoạt động](DISTRICT_B_ACTIVITIES_VI.md) · [Nghiên cứu đồ họa](RESEARCH_DISTRICT_B_RENDERING_VI.md)

**Trạng thái ban đầu của tất cả ca dưới đây là CHƯA CHẠY.** Bộ kiểm tra cũ đạt 91/91 trên bản mở rộng `32c2798` trong lần kiểm tra nền. Con số đó không xác nhận chất lượng hình ảnh, hiệu năng hay hoạt động mới.

## 1. Chuẩn bị

1. Ghi mã commit game, phiên bản Godot, hệ điều hành, CPU, GPU, RAM, độ phân giải, renderer, VSync, mức đồ họa, FOV và thiết bị nhập. Không chạy thử bằng save thật.
2. Chuẩn bị bản A chưa sửa và bản B cần duyệt. Dùng cùng save đầu vào, seed, giờ và thời tiết. Tạo hồ sơ ví 0, hồ sơ có vị thế mở và lịch tin biết trước, hồ sơ cũ chưa có dữ liệu hoạt động. Chừa bản sao gốc cho từng lượt.
3. Tách chức năng có thể kiểm tự động khỏi bài chơi bằng mắt. Sau khi Godot import, chạy tại thư mục có `project.godot` trong bản game mở rộng.

~~~powershell
godot --headless --editor --import
if ($LASTEXITCODE -ne 0) { throw "Import failed" }
godot --headless --fixed-fps 60 --script res://tests/district_b_qa.gd
if ($LASTEXITCODE -ne 0) { throw "District B QA failed" }
~~~

Đọc log, so số ca và tên ca. Nếu thiếu script, ghi BỊ CHẶN kèm phiên bản. Nếu có thay đổi va chạm, đi lại hoặc giờ thị trường, chạy thêm các bộ district_a_qa, district_a_traffic_qa, player_motion_qa và district_forex_qa tương ứng nếu có. Đề xuất viết thêm `district_b_activities_qa.gd` cho chuyển trạng thái và ghi dữ liệu. Không coi script đề xuất là đã có trong repo.

## 2. Kiểm hình và chuyển cảnh

Chụp từng cặp cùng tọa độ ở [sáu góc cố định](PLAN_2026-12-14_DISTRICT_B_BLENDER_VI.md). Chụp không HUD để nhìn hình, bật HUD để thử tương tác. Bổ sung một clip đi liên tục từ cổng tới bến ở cả hai góc camera. Ghi ảnh dạng `B03_1900_pier_after.png` và gắn với đúng commit.

| ID | Cách làm | Đạt khi |
|---|---|---|
| B01 | Đi A → B → A ở 06:00, 12:00, 19:00, 03:00. Xoay 360° ở cổng | Một bầu trời liên tục. Không đổi màu đột ngột hoặc xuất hiện hai mặt trời |
| B02 | Tăng giờ qua 17:30–19:30 và 23:50–00:10. Đứng yên rồi di chuyển | Mây không nhảy, chân trời không thành dải đen, đèn không chớp giữa hai trạng thái |
| B03 | Nhìn ra biển từ X=17,25,33 tại Z=126, giữa trưa và 19:00 | Thấy xanh gần và xa, hình dáng vòng quay rõ. Vệt sáng không bám camera. Tàu không mất tiếp xúc với bọt chân tàu |
| B04 | Đi dọc kè, nhìn sát chân và thử tiến thẳng ra biển ở vị trí câu | Lan can, nền, va chạm khớp nhau. Không rơi khỏi bản đồ, không đi xuyên tường biển |
| B05 | Đứng bên kia sân, đi sát mái và vòng qua góc casino. Thử 17:59, 18:00, 02:59, 03:00 | Biển và cửa cùng giờ. Đóng, mở, mở, đóng theo thứ tự. Không mất chữ, không xuyên mái. Người trong phòng được đưa ra khi đóng |
| B06 | Đi qua Z=39,68,99 rồi la bàn (40,59), bật camera thứ ba | Mạch lát không nhấp nháy hoặc đứt tại mép 20 m, chân không chìm hoặc bật cao |
| B07 | Tắt GPS, nhờ người chưa biết tuyến tìm cửa và bến từ cổng. Sau đó bật GPS đi tới Barry, casino và sổ | Ghi chỗ lạc. Mục tiêu thử 2/3 người tự tìm được hai đích trong 90 giây. Route không cắt vật cản hoặc kết thúc trong quầy |
| B08 | Kiểm tra 15:00, 19:00, 03:00 và vào, ra nội thất hai lần | Đếm riêng lớp khách chợ theo lịch nền 20 / 37 / 3 nếu lịch không đổi. Không nhân đôi người, không phát tiếng ngoài phố quá lớn trong phòng |
| B09 | Kiểm tra ảnh từ 2 m, 10 m và 25 m, so LOD khi đi tới và lùi lại | Tường không lộ khe, kính không đảo thứ tự, cửa không biến mất, dáng nhà xa không giật |
| B10 | Dựng GLB từ source trong bản sao sạch, nhập Godot, so hai lần | Chỉ nhóm dự kiến thay đổi. Đúng độ lớn, hướng, vị trí và vật liệu. Không mất phần đã làm tay |

## 3. Kiểm hoạt động

Dùng đồng hồ thử có thể bước từng tick nếu đã triển khai. Trong từng ca đếm cả số lần phát sự kiện và giá trị đã ghi vào save. Ghi số đầu và cuối, không chỉ nhìn thông báo.

| ID | Cách làm | Đạt khi |
|---|---|---|
| F01 | Ví 0, mượn cần, bấm đúng lúc phao chìm, thả xong | Tăng đúng 1 cá đã thả, ví và kho không đổi. Cần trả về giá |
| F02 | Giữ E liên tục từ lúc mượn. Lượt khác bấm trước khi cắn. Lượt cuối không bấm | Không tự thắng. Phân biệt bấm sớm và hết giờ. Số cá không tăng |
| F03 | Ép thời gian chờ 3 s. Bấm khi còn một tick, sau đó thử đúng tick hết hạn. Lặp ở 30, 60, 120 FPS | Trước hạn thành công, tại hạn trượt. Cùng quy tắc ở ba tốc độ. Chế độ hỗ trợ dùng 3 s thay vì 1,5 s |
| F04 | Hủy khi quăng, chờ, cắn, kéo, sau thả. Hủy và giật cùng tick | Hủy ưu tiên. Trước mốc thả tăng 0, sau thả giữ 1. Không còn dây, phao, âm lặp hoặc camera tạm |
| F05 | Chơi lại liên tục 10 lần, bấm nhanh ở màn kết quả | Không tạo hai phiên. Mỗi phiên tăng tối đa 1. Không sinh thêm cần, callback hoặc prompt |
| F06 | Tắt âm, đặt chất lượng thấp và nhìn phao trước vùng phản chiếu | Đọc được dấu hiệu chìm và chữ; không phụ thuộc âm hoặc màu riêng lẻ |
| P01 | Tới vườn lúc 06:59, 07:00, 17:59, 18:00, thử rắc sát giờ đóng | Đúng lịch, không tạo đàn mới ban đêm. Phiên đang rắc kết thúc một lần |
| P02 | Hủy trước lúc hạt rời tay rồi thử lại. Hủy sau lúc rắc, lưu và tải | Lần đầu còn quyền, lần sau chỉ quan sát. Không hoàn khẩu phần sau tải |
| P03 | Rắc rồi đứng yên, tiếp đó chạy ngang đàn. Chặn một điểm đáp | Chim tới lệch nhịp, bay tránh, không xuyên người, đáp ở nền hợp lệ hoặc rời vùng. Hạt được dọn |
| P04 | Dùng hết lượt, đổi giờ máy, sau đó qua ngày trong game và quay lại lúc 07:00 | Đổi giờ máy không cấp lượt. Ngày game mới cho đúng một lượt miễn phí |
| I01 | Đứng giữa ghế, giá hạt và người đi qua, lia nhẹ camera và nhấn E một lần | Chỉ một prompt phù hợp, không vừa ngồi vừa rắc, không chọn xuyên tường |
| I02 | Ngồi ghế, chặn một hướng đứng dậy. Dùng ống nhòm 10 lần, mở điện thoại lúc đang zoom | Đứng lại ở nền hợp lệ. FOV, chuột và chế độ camera trả đúng. Không zoom cộng dồn |
| I03 | Nói chuyện chủ vựa trước và sau khi thả cá. Xem sổ và thực đơn | Lời thoại đúng dữ kiện, không tự bán cá hoặc trừ ví, không ghi kết quả chỉ vì đã xem |
| I04 | Mở save cũ, lưu giữa hoạt động nếu cho phép, tải lại và đi ra khỏi khu | Không lỗi thiếu khóa, không khôi phục phiên treo. Giữ kết quả đã ghi trước lúc lưu |
| I05 | Tạm dừng 10 giây lúc cá cắn, chuyển cửa sổ rồi quay lại | Cửa sổ phản xạ không mất thời gian tạm dừng. Không có lần bấm ảo khi lấy lại focus |
| I06 | Đang có lệnh, một lượt đứng yên và một lượt câu cá hoặc cho chim ăn. Giữ cùng seed, đầu vào giao dịch và thời điểm kết thúc | Cùng chuỗi giá, ID tin và thời điểm công bố. Không dừng thị trường vì hoạt động. Mở điện thoại trong một thao tác |
| I07 | Rời khu hoặc chuyển cảnh cưỡng bức giữa từng hoạt động rồi quay lại | Không có camera mồ côi, thao tác trễ, chim hoặc vật phẩm bị nhân đôi. Có thể tương tác ngay với NPC khác |

## 4. Hiệu năng và điều kiện duyệt

Đo trong bản chạy có hình, không dùng FPS của lệnh headless hay fixed-fps làm bằng chứng. Khởi động lại một lượt để ghi khựng lần đầu. Sau đó làm nóng cùng tuyến, đo 3 lượt 30 giây ở cửa casino 19:00, bến 19:00 và đàn chim lúc 15:00. Dùng cùng cấu hình và giới hạn khung hình. Nếu VSync che khác biệt, ghi thời gian CPU và GPU riêng khi đo được.

| Cảnh | Máy và chế độ | Trung vị ms A/B | p95 ms A/B | Draw calls A/B | Tam giác A/B | Ghi chú |
|---|---|---|---|---|---|---|
| Casino | — | — | — | — | — | — |
| Bến | — | — | — | — | — | — |
| Vườn | — | — | — | — | — | — |

p95 là mốc mà 95% khung hình có thời gian nhỏ hơn hoặc bằng nó. Tính theo thời gian mỗi khung hình, lấy trung vị của ba kết quả từng cảnh. Mốc thử là trung vị không tăng quá 10% và p95 không tăng quá 15% so với A. Nếu A đã chậm, ghi riêng mục tiêu máy đích, không kết luận mượt chỉ vì tỷ lệ thay đổi nhỏ. 16,7 ms tương ứng khoảng 60 FPS, 33,3 ms khoảng 30 FPS.

- **Chặn bàn giao** nếu crash, mất save, đổi ví hoặc kết quả forex ngoài ý muốn, kẹt điều khiển, rơi bản đồ, không thể thoát, nhân đôi thưởng hay không tới được đích chính.
- **Sửa trước khi duyệt hạng mục** nếu lỗi ánh sáng che biển, mất tín hiệu cá, lệch va chạm, sai lịch, hoạt động không hoàn thành hoặc vượt ngưỡng hiệu năng chưa có quyết định chấp nhận.
- **Có thể ghi nợ** với lỗi nhỏ có ảnh, người phụ trách và buổi xử lý, như một vệt vật liệu lặp xa không ảnh hưởng thao tác.
- Mỗi buổi chỉ duyệt phạm vi đã làm. Chưa làm tính năng thì đánh dấu NGOÀI PHẠM VI của buổi, vẫn giữ CHƯA CHẠY trong biên bản toàn khu. Không đủ thiết bị hoặc dữ liệu ghi BỊ CHẶN. Chỉ chốt toàn khu khi mọi ca bắt buộc đã chạy đạt và không còn lỗi chặn.

## 5. Mẫu biên bản để sao chép

~~~text
Ngày / người thử / commit A và B / cấu hình máy
Phạm vi buổi / hồ sơ / seed / thời điểm
Ca thử | ĐẠT / LỖI / BỊ CHẶN / CHƯA CHẠY | Thực tế | Ảnh hoặc log
Lỗi | Cách tái hiện | Mong đợi | Mức độ | Người sửa | Ngày thử lại
Bảng hiệu năng / clip đi bộ / ảnh trước sau
Kết luận | Duyệt hạng mục / Sửa rồi thử lại / Chưa đủ dữ liệu
Phần hoãn / lý do / kế hoạch quay lại
Cách hoàn tác riêng nhóm thay đổi và kết quả thử sau hoàn tác
~~~

## 6. Cổng kiểm tra phong cách A ↔ B

Dùng [quy ước đồng bộ](DISTRICT_AB_STYLE_GUIDE_VI.md) và [bộ ảnh V01–V06](DISTRICT_AB_VISUAL_REFERENCES_VI.md). Đây là 8 ca bổ sung cho 27 ca ban đầu. Các ca mới đều CHƯA CHẠY. Phải thử với bản game có hình trước khi kết luận đồng bộ.

**Tuyến chuẩn.** Đứng ở XZ (25,25) nhìn +Z. Đi qua cổng (25,29), qua đường (25,39), dừng ở (25,45), quay về hướng đồng hồ rồi đi lại. Dùng cùng camera, FOV, thời tiết và tốc độ. Dừng để so tại Z=27, 29 và 31. Chụp thêm trước quán ShopCoffee của A để phát hiện hồi quy khi đổi tài nguyên chung.

| ID | Thao tác | Đạt khi | Bằng chứng cần giữ |
|---|---|---|---|
| AB01 | Ghi V01 và V02 vào giữa trưa, đi hai chiều ở góc nhìn thứ nhất và thứ ba | Không có cú cắt camera, bước hụt, thay tỷ lệ nhân vật, màu trời hoặc độ mờ theo vị trí cổng | Clip đi liền mạch và cặp ảnh quay ngược |
| AB02 | Giữ giờ lần lượt ở 06:00, 17:30, 18:00 và 19:00. Đặt đèn A, B và biển vào cùng khung | Đầu vào đêm của hai khu cùng nguồn. Lịch chợ chỉ đổi đèn hàng quán. Mở cửa casino không làm đổi độ sáng toàn phố | Log cùng frame của giờ, hệ số chung, năng lượng đèn và V03 |
| AB03 | Khóa giờ 12:00 rồi chuyển khô → mưa → khô ở Z=29. Đi vào nội thất rồi ra | Hai vật liệu ngoài trời cùng đáp ứng mưa. Không mưa trong phòng, hết mưa cả hai trở về khô. Không cần đổi giờ để cập nhật | Ba ảnh cùng góc và log trạng thái mưa |
| AB04 | Đặt ghế, IAN, quầy mẫu và cửa A cạnh nhau, thử tiếp cận và ngồi | Không đổi tỷ lệ hoặc độ cao camera. Chân chạm nền, tay không xuyên quầy. Vân vật liệu cùng tỷ lệ khi nhìn gần | Ảnh 2 m và 10 m, ghi kích thước thực |
| AB05 | Từ biển A đi tới điểm nhập B rồi quay lại. Thử nút E, đổi phím nếu được hỗ trợ | Cùng kiểu prompt và viền chữ, chỉ một điểm phản hồi. Đổi phím không để hai nhãn mâu thuẫn | Clip bật HUD và ảnh không HUD |
| AB06 | Chụp A trước và sau khi thay tường, đèn hoặc shader B tại cùng giờ và thời tiết | Quán A không bị đổi màu vì sửa material dùng chung. Mọi thay đổi chủ ý đều có ảnh và lý do duyệt | Cặp ảnh ShopCoffee trước và sau |
| AB07 | Đi qua cổng 10 lượt, vào rồi ra casino 2 lần. Kiểm tra cây node và hiệu năng | Không tăng số WorldEnvironment ngoài trời, đèn trùng, HUD lặp hay bộ xử lý input. Không hạ chất lượng riêng lúc qua cổng để che khựng | Số node đầu cuối và p95 đo theo mục 4 |
| AB08 | Che tên khu và HUD. Đưa V01–V06 cho ba người chưa dựng cảnh | Mục tiêu thử ít nhất hai người nhận ra đây là cùng một thành phố, phân biệt được phố ở, chợ và bến qua kiến trúc. Nếu thiếu người, ghi chưa đủ dữ liệu | Ghi lại từ họ dùng mô tả chỗ lệch, tránh gợi ý trước |

Nếu AB01–AB07 có lỗi, chưa duyệt phần liên quan. AB08 là phép thử cảm nhận bổ sung. Khi thiếu người thử, ghi riêng mức tin cậy và kế hoạch lấy phản hồi. Không lấy kết quả chủ quan thay cho kiểm tra code hoặc hình ảnh.
