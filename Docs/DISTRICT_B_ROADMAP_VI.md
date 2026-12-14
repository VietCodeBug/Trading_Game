# Khu B · Từ quảng trường tới bến Chartwell

**Kế hoạch phát triển · 14/12/2026 · Broke Trader / Margin Bay**

Đích của bản chơi đầu tiên là người chơi có thể đi từ đồng hồ xuống bờ biển, đọc tin ở chợ, dừng cho chim ăn, câu được một con cá và quay về đúng lúc tin thị trường xuất hiện. Người hết tiền vẫn làm được cả tuyến. Người đang có lệnh có thể rời mọi hoạt động ngay. Casino là một lựa chọn trên đường, không phải cửa bắt buộc.

| Cần làm gì | Mở tài liệu |
|---|---|
| Xem ảnh mẫu cụ thể cho từng hạng mục | [Bảng ảnh và nguồn tham khảo](DISTRICT_AB_VISUAL_REFERENCES_VI.md) |
| Giữ khu A và B đồng bộ khi dựng và viết code | [Quy ước A – B](DISTRICT_AB_STYLE_GUIDE_VI.md) |
| Bắt đầu một buổi dựng hình 4 giờ | [Kế hoạch Blender và lệnh dựng lại](PLAN_2026-12-14_DISTRICT_B_BLENDER_VI.md) |
| Chọn kỹ thuật cho trời, biển, model, vật liệu và hiệu năng | [Nghiên cứu hình ảnh](RESEARCH_DISTRICT_B_RENDERING_VI.md) |
| Viết logic câu cá, cho chim ăn, ghế, ống nhòm và quầy hàng | [Đặc tả hoạt động](DISTRICT_B_ACTIVITIES_VI.md) |
| Quyết định một tính năng đã đủ tốt để nhập nhánh chưa | [Kế hoạch nghiệm thu](DISTRICT_B_ACCEPTANCE_VI.md) |

## 1. Mốc hiện trạng và giới hạn

Các ghi chú hiện trạng dựa trên bản mở rộng cục bộ `32c2798`, không mặc định có trên `forexnew`. Xem [cách kiểm tra phiên bản](PLAN_2026-12-14_DISTRICT_B_BLENDER_VI.md). Đã có phố, quảng trường, bến, ba tàu, shader nước, nhà xa, vòng quay, quầy, khách đi bộ và casino. Có mô hình cá trên đá lạnh, ghế và ống nhòm. Sự có mặt của model không chứng minh người chơi đã dùng được nó.

Các mã B- bên dưới là hạng mục đề xuất. Thời lượng, số lượng, giờ và giá trị mới là giả thuyết để thử. Đợt đầu không thêm nghề kiếm tiền, không đổi kết quả giao dịch hay casino, không mở đảo mới. Mốc nghiệm thu là bản chơi có ảnh, log và kết quả thử.

## 2. Phân vùng theo hành trình

| Đoạn · tọa độ Godot XZ theo mét | Cần nhìn thấy trước | Người chơi có thể làm | Giữ trống |
|---|---|---|---|
| Đồng hồ → cổng (25,29) | Chữ Night Market, bóng mái, một khoảng trời xanh ở cuối đường | Đọc Bay Wire tại (27.35,20.5), quyết định ghé B hay về A | Lối X=22–28. Không đặt quầy mời chào ở giữa |
| Phố tây (10,51.4) đến (10,55.7) | Bốn mái nhà khác nhau, ánh màn hình trong bóng râm | Xem màn hình Barry, đọc báo. Về sau đối chiếu cùng một tin ở hai điểm | Khoảng đứng trước quầy, đường vòng qua người xếp hàng |
| Sân đông (40,59) → (47.5,59) | Khảm la bàn, ánh đồng, biển Second Chance | Đọc giờ, vào khi mở, ra lại phố | Cửa và luồng người đi ngang. Không dựng bậc thật nếu va chạm vẫn phẳng |
| Đường ăn uống (14.85,72.88) → (14.85,77.48) | Hơi nước, vải bạt, quầy trà có bình và cốc | Xem thực đơn, hỏi đường đến bến | Lối ngang Z=68. Giữ nút E cho đúng quầy |
| Vườn và ghế phía tây (16,108) | Vệt nắng, bóng lá và cụm chim bồ câu dưới đất | Ngồi, quan sát, cho chim ăn | Chừa lối đi qua phía đại lộ. Chỉ thử đàn chim tại một điểm |
| Kè phía tây, ứng viên (7,128) | Giá cần, phao màu đỏ trắng ở mặt nước | Mượn cần, câu rồi thả cá | Giữ lan can, tránh kính ngắm X=3 và 14, không chiếm vùng đọc sổ |
| Kè giữa và đông | Vòng quay lọt giữa mái nhà, nước xanh, thuyền có điểm neo | Sổ tại (28,128), hỏi vựa cá (31,125.18), thử kính phía đông X=38 | Đường dọc Z=123, tầm nhìn từ X=25. Không thêm biển lớn ngang mặt biển |

Các điểm ứng viên phải thử capsule, tầm nhìn và đường GPS trong bản chạy trước khi chốt. Để người chơi nhận biết hoạt động bằng tư thế NPC, đạo cụ và âm thanh gần. Chỉ hiện một lời mời khi đã tới đúng chỗ.

## 3. Danh mục cần dựng

| Mã | Giao cho | Sản phẩm cụ thể | Khi nào đạt |
|---|---|---|---|
| B-01 Trời | Technical artist | 4 mốc màu trời, hai lớp mây, nguồn sáng chính, sương đường chân trời, bản chi phí thấp | Qua cổng không đổi trời đột ngột. Thấy viền nhà xa lúc 19h và 03h |
| B-02 Nước | Shader artist | Dải nước sát bờ, mặt xa, phản chiếu vỡ, bọt chân kè, vòng gợn theo phao | Nhìn ra hướng gió và điểm cá cắn. Không phát sáng cả mặt vịnh |
| B-03 Casino | Blender | 1 khoang mẫu, nẹp đồng, gờ kính, mặt dưới mái đón, hai góc tháp, lớp chân tường | Đọc được cửa và biển từ đường, tới gần không thấy mặt trùng |
| B-04 Chợ | Blender | 4 dáng mái, 2 kiểu ban công, vải bạt, ống thoát, hộp kỹ thuật và tủ kính | Nhận ra từng căn bằng dáng mái khi tắt chữ |
| B-05 Mặt đường | Environment artist | Mối nối gạch, đá mép, rãnh nước, vệt mòn ở ngã rẽ, nền gỗ cạnh bến | Có chuyển vật liệu hợp lý. Không rung nền khi đi |
| B-06 Bờ xa | Blender | Arcade ven nước, khách sạn giật tầng, mái xa ít chi tiết, cửa sáng theo cụm | Giữ khoảng trời quanh vòng quay ở ba vị trí đứng |
| B-07 Câu cá | Blender + gameplay | 1 giá cần, cần có gốc cầm và đầu dây, phao, dây động, cá có đuôi, gợn nước, 5 động tác người | Thử đủ trượt, thành công, hủy và rời bến |
| B-08 Chim | Animator + gameplay | Một rig bồ câu, 3 biến thể lông, 6 clip, túi hạt, cụm hạt và âm cánh | Đàn tiếp cận lệch nhịp, tránh chân người, tự tản |
| B-09 Tương tác | Gameplay + UI | 1 ghế, 1 ống nhòm, 1 quầy cá, sổ và lời chỉ đường. Dùng prompt tiếng Anh trong game | Thoát bằng một thao tác, trả camera và điều khiển sạch |
| B-10 Đời sống | Audio + NPC | Lớp âm chợ, tiếng bờ kè, khách xếp hàng, người nhìn ra biển và người đi ngang | Đi từ chợ ra bến nghe chuyển vùng. Không có tiếng biển lớn trong phòng casino |

### Phân công Blender và Godot

Blender xử lý hình khối, UV, điểm xoay, rig và clip. Godot xử lý trời, màu theo giờ, biến dạng mặt nước, gió, âm thanh, prompt, va chạm, camera và lưu game. Dùng chung một hướng gió cho mây, bạt và nước. Không đưa trời và biển giả của scene xem bố cục vào runtime.

Với mỗi module ghi tên, kích thước, điểm gốc, hướng trước, đường dẫn nguồn và GLB, số tam giác, vật liệu, texture, tác giả, license và ảnh ở tầm mắt. Chỉ nhập model bên ngoài sau khi xác minh quyền dùng thương mại và nghĩa vụ ghi công. Giữ nguồn chỉnh sửa được. Ưu tiên làm mới mô hình nào che nhiều màn hình hoặc chạm trực tiếp tay người chơi.

## 4. Lịch đề xuất cho một người

Mỗi buổi dự trù 3–4 giờ với asset tạm. Đây là thứ tự thử nghiệm, chưa phải cam kết hoàn thành art cuối. Nếu một buổi chưa qua kiểm tra, giữ nguyên mốc và tách việc còn dở. Không dồn cả môi trường lẫn minigame vào tối đầu.

| Buổi | Phạm vi và thứ tự | Bằng chứng trước khi chuyển |
|---|---|---|
| 1 | Đúng source → ảnh chuẩn → một khoang casino → một mặt chợ → nhìn từ bến | Ảnh trước/sau, kết quả xuất lại GLB, đường đi rõ. Nếu thiếu thời gian dừng ở khoang casino |
| 2 | B-01, B-02. Dựng dải màu, mây và nước, thử 4 thời điểm. Đánh dấu chỗ đặt phao | Video chuyển giờ và cảnh nhìn từ A sang B. Thử chất lượng thấp |
| 3 | B-04, B-05, B-06. Hoàn thiện nhịp phố, đường và skyline. Lập số liệu mới | So ba góc vòng quay, tuyến đi bộ 2 camera, ảnh không HUD |
| 4 | B-09. Làm bộ xử lý tương tác dùng chung, ghế và kính thử nghiệm trước | Vào ra 10 lần, hủy, mở điện thoại và chuyển cảnh không kẹt |
| 5 | B-07. Câu cá bằng hình tạm, trạng thái và kiểm thử thời gian. Sau đó mới gắn cần và clip | Một ván thắng, trượt, hủy giữa từng trạng thái và khôi phục save |
| 6 | B-08. Thử 3 chim hình tạm, thêm rig và âm thanh khi luồng chạy được | Đi, chạy ngang đàn, hủy, qua ngày, quay lại |
| 7 | B-10. Thêm lời quầy, hoạt động nền, âm thanh. Kiểm tra xung đột lịch và cắt chi phí | Chơi trọn tuyến khi vừa có tin thị trường. Biên bản theo [kế hoạch nghiệm thu](DISTRICT_B_ACCEPTANCE_VI.md) |

**Mốc giao sớm.** Khi cần demo ngắn, lấy đoạn từ cổng tới casino và một điểm cho chim ăn. Khi cần chứng minh hệ thống, dùng ghế và câu cá với hình tạm. Để mua bán cá, thời tiết ảnh hưởng tỷ lệ cắn câu, du thuyền lái được và nhiều loài chim sang đợt riêng.

## 5. Ba tình huống cần chơi được

1. **Không có tiền lúc 08:00.** IAN rời nhà, xem màn hình cũ, xuống vườn cho chim ăn, đi tiếp ra bến mượn cần. Sau khi thả cá, ví vẫn bằng 0 và có thể về đi làm. Không yêu cầu mua dụng cụ.
2. **Đang chờ tin lúc 18:55.** Hôm nay có một tin trong lịch thử nghiệm. IAN vừa ngồi xuống thì nhận thông báo. Có thể xem điện thoại ngay. Trở về phố đúng phía ghế và không bị gọi lại hoạt động cũ. So với lượt đứng yên cùng dữ liệu đầu vào.
3. **Vừa ra khỏi casino lúc 03:00.** Phố thưa, âm chợ nhỏ, biển và đèn dẫn đường vẫn rõ. Không sinh đàn chim kiếm ăn ban đêm. Xem sổ hoặc ngắm bờ xa rồi về A, không buộc mua hàng.

## 6. Prompt điều phối cho từng buổi

~~~text
Đọc Docs/DISTRICT_B_ROADMAP_VI.md trên forexnew và các tài liệu được liên kết. Trước khi sửa, đọc DISTRICT_AB_STYLE_GUIDE_VI.md, xác định ảnh đích trong DISTRICT_AB_VISUAL_REFERENCES_VI.md và các ca AB cần kiểm tra. Chỉ triển khai buổi [số] trên worktree game có đủ nền khu B. Đầu tiên xác định những gì đã tồn tại và viết tên các ca nghiệm thu sẽ chạy. Nếu thiếu nguồn, báo tên file thiếu và làm mẫu tách rời khi có thể. Dựng phần nhỏ nhất có thể đi thử, sau đó mới hoàn thiện hình ảnh. Không đổi lịch thị trường, ví, nội thất hoặc ID cũ. Ghi lại đường dẫn, cách tái tạo, ảnh hoặc clip thực tế, trạng thái từng ca và rủi ro còn lại. Không tự đánh dấu đạt cho phần chưa chạy. Không đẩy nhánh nếu chưa được yêu cầu.
~~~
