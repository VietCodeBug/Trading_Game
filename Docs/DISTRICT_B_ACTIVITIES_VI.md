# Khu B · Đặc tả hoạt động ngoài trời

[Ảnh mẫu cho từng hạng mục](DISTRICT_AB_VISUAL_REFERENCES_VI.md) · [Quy ước chung A và B](DISTRICT_AB_STYLE_GUIDE_VI.md)

[Trở về lộ trình](DISTRICT_B_ROADMAP_VI.md) · [Ca nghiệm thu](DISTRICT_B_ACCEPTANCE_VI.md)

Tất cả chức năng mới dưới đây là đề xuất cho bản thử. Đặt mục tiêu một lượt chơi có thể dừng giữa chừng trong một thao tác. Tận dụng điểm tương tác đang có. Không tạo thêm HUD vĩnh viễn. Dùng tiếng Anh trong game và mô tả kỹ thuật bằng tiếng Việt.

## 1. Hợp đồng chung

- Trong bản mở rộng, đọc `game/city/district_b.gd`, đặc biệt `_point`, `tick`, `interact`, `_pier_details`, `_street_furniture`. Kiểm tra nơi player nhận input. Đăng ký điểm qua cơ chế đang có, tránh hai nơi cùng bắt phím E.
- Đề xuất một bộ điều phối giữ duy nhất một phiên với `activity_id`, `session_id`, điểm đứng, camera ban đầu, trạng thái và danh sách đối tượng tạm. Mỗi hoạt động có `can_start`, `begin`, `update`, `cancel`, `finish`. Callback cũ phải bỏ qua khi mã phiên không khớp.
- Thử bán kính 1,8 m và góc nhìn ±45°. Lọc điểm sai tầng, sau tường hoặc đang bị che. Ưu tiên vật nằm gần tâm nhìn rồi mới so khoảng cách. Giữ điểm đang chọn tới 2,1 m để giảm nhấp nháy. Khi có hội thoại hoặc menu, ngừng nhận input thế giới. Chỉ một prompt. Tên nút lấy từ Input Map, E và Esc là ví dụ mặc định.
- Lúc bắt đầu, thử khoảng trống cho capsule và camera. Nếu bị chiếm, báo `Spot occupied`, không dịch người xuyên vật. Giữ nguyên đồng hồ, tin, nhu cầu và diễn biến thị trường. Đếm khoảng phản xạ bằng giây mô phỏng đang chạy, không bằng số frame hoặc phút trong game.
- Esc, đi khỏi vị trí, mở điện thoại, dịch chuyển bắt buộc hoặc vào nội thất đều đi qua cùng thủ tục kết thúc. Khi mở điện thoại, hủy trước rồi mở điện thoại đúng một lần. Nếu game tạm dừng toàn cục, đóng băng thời lượng còn lại. Không tính thời gian mất focus vào cửa sổ phản xạ.
- Khi kết thúc, bỏ prompt, âm lặp, camera phụ, mô hình cầm tay và callback. Trả camera cũ ngay nếu còn đúng cảnh. Nếu đã chuyển cảnh thì để nơi đến quản lý camera. Hủy lặp phải an toàn. Kiểm tra nhả nút trước khi cho phép bấm E lần kế tiếp.

## 2. B-07 · Câu cá rồi thả ở Chartwell

### Đặt điểm và dựng đạo cụ

Thử vị trí XZ (7,128), mặt hướng ra biển +Z. Mục tiêu phao đầu tiên (7,134), lấy cao độ từ mặt nước. Kiểm tra tia nhìn từ mắt và đường dây từ đầu cần với cọc lan can, tàu và camera ở hai góc. Giữ `SeaWall` ở Z=129.85. Không mở khe cho IAN đi xuống nước. Tránh đặt vào `catch` của chủ vựa ở (31,125.18), `quay` của sổ ở (28,128) hay phía trước kính ngắm. Nếu vướng, đổi điểm thử và cập nhật đường GPS trước khi làm animation.

| Hạng mục Blender | Yêu cầu gắn vào Godot |
|---|---|
| Giá treo và cần mượn dài thử 1,8–2,1 m | Gốc ở lòng bàn tay, đánh dấu grip, tay phụ và tip, kiểm tra GLB có đủ mốc. Tách phần cần cầm khỏi giá tĩnh |
| Phao đỏ trắng có vành đậm | Đọc được cả trong ánh hoàng hôn. Dây đi từ tip tới phao, cập nhật sau pose. Không làm dây thành collider |
| Một loài cá mẫu | Đuôi uốn nhẹ, bề mặt có vệt bạc. Bản đầu chỉ thấy bóng dưới nước và cảnh thả. Kiểm tra giấy phép trước khi tái dùng mesh cá trưng bày |
| Năm động tác của IAN | Cầm cần → quăng → chờ → giật → thu và thả. Chuyển động gốc đứng yên. Góc thứ nhất dùng tay và cần, góc thứ ba kiểm tra vai và lan can |

### Trạng thái và phản hồi

| Trạng thái | Người chơi thấy hoặc làm gì | Chuyển tiếp |
|---|---|---|
| Ready | `E Borrow rod`, có thể đọc hướng dẫn lần đầu. Miễn phí, không đưa cần vào kho | E xác nhận một lần, khóa các prompt khác |
| Cast | Hướng dẫn `Wait for the float to dip`, vung cần khoảng 0,75 s | Thả phao tại mốc animation. Nếu đường bị chặn, hoàn cần và thoát |
| Wait | Chờ ngẫu nhiên 3–7 s. Gió làm phao lắc ngang. Có thể có gợn nhẹ nhưng phao chưa chìm | Bấm sớm chuyển Miss. Hết chờ chuyển Bite |
| Bite | Phao chìm rõ, vòng gợn mở, tiếng kéo dây ngắn và chữ `E Reel in` | Một lần bấm mới trong 1,5 s chuyển Reel. Bật hỗ trợ để tăng lên 3 s. Hết giờ chuyển Miss |
| Reel | Tự kéo khoảng 1,2 s, cần cong vừa phải, cá lóe dưới mặt nước | Khi phát xong, tự thả, ghi kết quả một lần rồi chuyển Result |
| Miss | `Too early` hoặc `It got away` tùy nguyên nhân. Phao thu lại | Không có cá hoặc tiền. Chuyển Result |
| Result | `Released · 1 catch` khi thành công, tùy chọn `Try again` hoặc `Leave` | Chơi lại dùng mã phiên mới, thoát trả quyền điều khiển |

**Quy tắc chốt.** Chỉ ghi lượt bắt khi hoàn tất Reel và thả cá. Hủy trước mốc đó ghi 0. Hủy sau mốc đó giữ 1. Không tính thành công khi giữ E từ lúc quăng. Trong cùng tick ưu tiên hủy, sau đó xét hành động nếu thời gian còn lại dương, cuối cùng xử lý hết hạn. Dùng nguồn ngẫu nhiên riêng cho cá, không tiêu thụ chuỗi ngẫu nhiên của thị trường. Bản đầu không bán cá và không thu mồi.

Chủ vựa có thể nói `Easy does it. Watch the float, not the ripples.` trước lượt đầu và `You let it go? Good. It'll be bigger next time.` sau khi đã thả. Nếu người chơi chỉ xem cá trong thùng, không ghi lượt bắt. Không gắn tin forex hoặc lợi thế giao dịch với kết quả câu.

## 3. B-08 · Cho chim ăn ở vườn

**Cảnh mẫu.** Đến ghế (16,108), nhìn thấy một con rỉa lông, hai con đi bộ dưới tán. Giá hạt nhỏ ở cạnh ghế hướng vào bồn cây, tránh lối đi. Bấm `E Feed pigeons`. IAN rắc một nhúm, con gần nhất nghiêng đầu rồi lại gần. Hai con kia lần lượt nhập đàn. Người chạy qua làm đàn vỗ cánh và chuyển sang mảng đất khác.

- Thử giờ 07:00 đến trước 18:00. Ngoài giờ, giá hạt cho biết `Birds return at 07:00`. Gần mốc đóng, cho animation đang rắc kết thúc rồi đàn tản. Không tạo chim mới sau giờ đóng.
- Một khẩu phần miễn phí mỗi ngày trong game cho cả khu, nhận ngay tại giá. Không tạo vật phẩm bán được. Trước khi hạt rời tay, hủy không tiêu lượt. Đúng mốc rắc, ghi ngày đã sử dụng một lần và sinh cụm hạt. Sau mốc đó hủy không hoàn lượt. Không đợi hết cảnh mới lưu.
- Khi đã dùng, hiển thị `Watch pigeons` nếu có chim. Còn quyền quan sát, ngồi và rời đi. Qua ngày kiểm tra ID ngày của thế giới, không dùng giờ máy. Nếu chưa có bộ đếm ngày bền vững, ghi hạn chế và tắt giới hạn xuyên save cho đến khi có dữ liệu đáng tin cậy.
- Bộ clip gồm đứng nhìn, bước, mổ, giật mình, cất cánh và hạ cánh. Dùng 3 chim trước, tối đa 5 sau khi đo. Mỗi con có một điểm hạt riêng, trễ 0,2–1,2 s, khoảng mổ khác nhau. Phát âm cánh theo cụm. Giảm chi tiết xa bằng bóng chim hoặc một nhóm bay cao.
- Luồng `Wander → Notice → Approach → Peck → Disperse`. Từ trạng thái mặt đất có thể chuyển `Flee → Land → Wander` nếu người chạy vào vùng thử 1,5 m. Đứng yên không làm đàn hoảng. Chim không chặn capsule, không đổi đường GPS, không đậu giữa lối xe hay cửa quán.
- Lấy mẫu điểm đáp trên nền hợp lệ, tránh ghế, nước và chân NPC. Nếu không có điểm trong 5 lần thử, cho chim bay ra ngoài khung rồi trả về nhóm chờ. Dọn hạt sau khoảng 12 s hoặc khi khu bị tháo. Không tạo đối tượng riêng cho từng hạt, dùng cụm hình nhỏ.
- Âm giày và cánh chỉ nghe gần. Cài đặt giảm chuyển động tắt rung máy và tránh chim bay sát camera. Thông tin tiêu lượt phải xuất hiện bằng chữ dù âm thanh tắt.

## 4. B-09 · Tương tác nhỏ dùng chung tài sản

| Điểm | Luồng thao tác | Khi thoát |
|---|---|---|
| Ghế thử (16,108) | `Sit` khi nhìn ghế, `Feed pigeons` khi nhìn giá. Giữ ghế cho một người, xoay về hướng ghế. Có thể đọc điện thoại bằng cách kết thúc ngồi | Chọn một trong hai điểm đứng trước ghế đã kiểm tra. Nếu bị chiếm thì dùng điểm vào còn an toàn. Không đứng trong thành ghế |
| Ống nhòm (38,128.5) | `Look through scope`. Lưu FOV, giới hạn xoay theo bờ, cho xem vòng quay, nhà xa và tàu. Không di chuyển thân người | Khôi phục FOV, con trỏ và camera góc thứ nhất hoặc thứ ba. Mở lại không tăng zoom tích lũy |
| Bay Tea | `View menu` → xem trà nóng, trà lạnh, hỏi đường. Thử lời thoại thay đổi khi trời mưa | Chưa trừ ví, chưa cộng chỉ số. Chỉ bật mua sau khi có kiểm tra tiền, kho và lưu |
| Barry và quầy báo | So giá màn hình và tin đã công bố. Tin phải dùng cùng ID và thời điểm với điện thoại | Không phát hành tin sớm. Nếu thiếu dữ liệu hiển thị tiêu đề cũ có thời điểm thật |
| Vựa cá và sổ Chartwell | Gợi ý cách câu hoặc ghi chú quan sát. Chỉ nhắc lệnh nếu có dữ liệu khớp thật đã đóng | Không suy đoán lời lỗ, không đưa tín hiệu mua bán. Giữ tương tác `catch` và `quay` tách biệt |
| Cửa Second Chance | Bảng lịch đọc từ trạng thái mở cửa hiện có, người đứng chờ lệch sang bên | Đóng cửa 03:00 theo logic cũ. Hoạt động ngoài phố không bị đóng cùng casino |

## 5. Lưu, tải và công cụ thử

Đề xuất thêm nhóm tùy chọn `district_b_activities` vào cơ chế lưu hiện hữu. Không tự tạo hệ thống save thứ hai.

| Khóa đề xuất | Mặc định | Thời điểm ghi |
|---|---|---|
| `version` | 1 | Lúc tạo nhóm lần đầu |
| `released_count` | 0 | Hoàn tất thả cá, số nguyên không âm |
| `last_fed_day` | null | Hạt rời tay, dùng loại ID ngày hiện có |
| `seen_fishing_hint` | false | Người chơi đã đóng hướng dẫn |

Không lưu node, callback, camera tạm, phao hoặc đàn chim. Tải giữa chừng đưa người chơi về điều khiển đi bộ ở vị trí hợp lệ, giữ những kết quả đã chốt tại thời điểm lưu. Save cũ thiếu cả nhóm vẫn mở được. Nếu game không hỗ trợ lưu giữa hoạt động, chặn thao tác có giải thích và kiểm thử đường autosave riêng.

Trong build phát triển, cho chọn thời gian chờ cố định 3 giây, in mỗi lần đổi trạng thái kèm mã phiên, ngày game và lý do hủy. Tạo ca ép trượt và hủy đúng mốc ghi. Không lưu công tắc thử nghiệm vào hồ sơ chơi thật.

## 6. Prompt triển khai một hoạt động

~~~text
Đọc DISTRICT_B_ACTIVITIES_VI.md và DISTRICT_B_ACCEPTANCE_VI.md. Làm một hoạt động [B-07 hoặc B-08] với đạo cụ tạm và đúng một điểm thử. Xác minh vị trí trong game trước khi chốt. Tận dụng input, thời gian, save và prompt sẵn có. Viết thử nghiệm cho bắt đầu, hủy từng bước, ghi đúng một lần, tải lại, điện thoại và chuyển cảnh. Giữ nguồn ngẫu nhiên thị trường độc lập. Sau khi luồng ổn mới thay hình bằng module Blender. Báo kết quả có bằng chứng và đánh dấu phần nào mới là giả lập.
~~~
