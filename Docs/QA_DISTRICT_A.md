# Broke Trader · Kết quả kiểm thử District A và kịch bản Margin Bay

**Ngày chạy 09/12/2026**

## Cập nhật 10/12/2026 · Điện thoại, Phòng 101 và phố Khu A

**Codex: phát triển**

| Hạng mục | Trong bản chạy |
|---|---|
| Điện thoại | Hình nền bến cảng Margin Bay xuất hiện ở màn hình cầm tay 3D và màn hình chính mở bằng `P`. Bảy biểu tượng có ký hiệu riêng. VibeMusic hiển thị hai ảnh bìa có sẵn, danh sách phát có hình thu nhỏ. |
| Tủ lạnh Phòng 101 | Bấm `E` mở ngăn mát. Mỗi món có ảnh và báo còn tươi, sắp hỏng hoặc đã hỏng theo giờ trong game. Bấm **Dùng** để ăn hoặc uống, **Bỏ** để dọn, hoặc **Cất phần ăn đang mang** sau khi lấy túi GrabBite. Ngăn mát giữ tối đa 9 phần và lưu theo hồ sơ. |
| Việc làm | Mở **Việc làm** trên điện thoại để xem công và ghim GPS cho Big Al, kho hàng, Bưu Cục. Có thể nhận ca quét từ app. Cầm chổi quét đủ 3 vệt rồi dùng `E` tại quầy **Big Al / Work Desk** để lĩnh $12. Quầy đặt cạnh kho, chỗ trước đây có bảng thử tưới nước. |
| TradeX | Sau khi mua cổ phiếu, chọn mã rồi đặt **Cắt lỗ (SL)** và **Chốt lời (TP)**. Khi giá khớp chạm mức, toàn bộ vị thế của mã được bán một lần. EUR/USD tại PC Phòng 101 cho đặt hai mức lúc mở hoặc sửa vị thế Long/Short đang chạy, lưu theo phiên và ghi giá thực thi Bid/Ask vào biên lai. |
| Đường phố | Bảy xe có tiếng máy theo vị trí và thay đổi cao độ theo tốc độ. Tiếng xe ngoài đường tắt khi vào Phòng 101 hoặc nội thất cửa hàng. Thêm chó Shiba, cáo và ba chim, trong đó có hai mòng biển. Bốn mặt tiền có biển tiếng Anh **Mina Market**, **Margin Brew**, **Rita’s Diner** và **Tech 24/7**. |

Cách làm hình dùng ImageGen tích hợp ngày 10/12/2026. Brief nền là tranh in lụa dọc về bến cảng hư cấu, mực xanh ngọc, đèn hổ phách, vùng tối để icon dễ đọc. Brief biển là bốn dải men cổ điển, mỗi cửa hàng có kiểu chữ, màu và câu tên riêng. File dùng trong game nằm ở [nền Margin Bay](../game/assets/ui/margin_bay_wallpaper.webp), [bộ icon](../game/assets/ui/phone_icons/) và [biển hiệu](../game/assets/district_a/signs/). Bố cục tham khảo các cách chừa vùng dễ đọc, dùng chữ in và biển mặt phố. [Pinterest về hình nền](https://guide.pinterest.com/design/best-wallpaper-4k-for-mobile/) · [Pinterest về chữ in](https://guide.pinterest.com/design/gen-z-font-trends/) · [Pinterest về biển mặt phố](https://guide.pinterest.com/food-and-drink/famous-old-baltimore-restaurants-from-the-70s/)

3D Garden yêu cầu đăng nhập để tải tài nguyên. Chó Shiba và cáo trong bản này lấy từ Ultimate Animated Animal Pack của Quaternius, giấy phép CC0. [3D Garden Tools](https://www.3dgarden.app/tools) · [Gói thú Quaternius](https://quaternius.com/packs/ultimateanimatedanimals.html) · [Nguồn hai file GLB và giấy phép](https://github.com/trebeljahr/quaternius-showcase/blob/main/LICENSES.md)

Godot chạy **24/24 ca District A**, **8/8 ca Forex và Việc làm**, **12/12 ca điều khiển** và bài mô phỏng giao thông với **7 xe, 6 pha đèn, 0 vi phạm**. Có ca riêng cho tủ lạnh mở mà chỉ số giữ nguyên, bỏ đồ hỏng, cất GrabBite, tự khớp SL/TP và lưu phiếu EUR/USD. Bản render Windows 1280×800 đã được kiểm tra ở màn hình điện thoại, VibeMusic, Việc làm, ngăn mát, TradeX, quầy Big Al và mặt tiền. Đã đo được tín hiệu tiếng xe ở điểm xuất phát và xác minh các nguồn tiếng xe dừng trong Phòng 101. Godot vẫn có cảnh báo giải phóng tài nguyên âm thanh khi kết thúc lượt Forex headless. [District A](../tests/district_a_qa.gd) · [Forex và Việc làm](../tests/district_forex_qa.gd) · [Giao thông](../tests/district_a_traffic_qa.gd) · [Điều khiển](../tests/player_motion_qa.gd)

## Cập nhật 10/12/2026 · EUR/USD và ca quét phố

- `FX-01` Long 100 EUR mở tại `1,0813`. Stop `1,0806` khớp theo bid `1,0802` khi Rumb đính chính. Lỗ giá `$0,11`, phí hai lần khớp `$0,10`, số dư `$19,79`.
- `FX-02` Short 100 EUR mở tại `1,0811`, đóng theo ask `1,0804`. Lãi giá `$0,07`, lỗ ròng `$0,03` sau phí, số dư `$19,97`.
- `FX-03` Đứng ngoài hoặc nhập stop sai giữ số dư `$20` và không sinh phí. Hai mốc giá vẫn giống lượt Long và Short.
- `FX-04` Chạy từ thao tác ngồi PC và xác nhận phiếu. Bản đồ giữ nguyên giờ và quote. Nghỉ giường 45 phút xử lý tin và stop theo đúng thứ tự. MarginNews và TradeX trên điện thoại đọc lại được hai tin, quote và journal. Ví giữ nguyên.
- `FX-05` và `FX-05B` tải lại giữa hai tin và sau lần khớp stop. Giữ cùng session, giờ, số dư và biên lai. Không ghi trùng lệnh hoặc phí.
- `JOB-01` Nhận ca từ bảng, dùng thao tác quét thật làm sạch ba vệt, về nhận `$12`. Tương tác lại trong cùng ngày giữ nguyên ví.

Đã mở bản render Windows 1280×800 để kiểm tra phiếu Short, lịch tin trên điện thoại và biên lai `$19,97`. Một lượt headless có cảnh báo khi giải phóng stream `land.wav` và `city_ambient_loop.wav` lúc thoát. [Bộ kiểm thử Forex và ca quét phố](../tests/district_forex_qa.gd)

## Tái kiểm sau cập nhật District A

- Godot 4.7.2 chạy **21/21 ca District A**. Sáu lỗi Godot ghi ở baseline bên dưới đều qua tái kiểm. Bưu Cục vẫn có ca làm `$15`; thùng rác giờ nhận túi rác từ phòng 101 và tăng tâm trạng khi vứt, bỏ thưởng `$8` khi tương tác tay không.
- Godot chạy **12/12 ca điều khiển** về gờ vỉa hè, va tường, đổi góc nhìn, orbit và động tác quét chổi. [Script điều khiển](../tests/player_motion_qa.gd)
- Giao thông qua **4.800 bước mô phỏng** với đủ sáu pha đèn và bảy loại xe. Cả bảy xe rời rồi vào lại tuyến, không có ca vượt vạch đỏ, chồng xe trong giao lộ hoặc quay đầu. [Script giao thông](../tests/district_a_traffic_qa.gd)
- Bốn ca mới xác minh đặt ghế xoay từ ShopZone, hủy và xoay khi kê (`DA-18`), nhặt rác theo thời gian và dùng `G` ở thùng với ô điện thoại đang chọn (`DA-19`), thông báo Bưu Cục trống (`DA-20`), dời đồ với `F`, hoàn tác khi hủy và chỉ giữ đúng một món khi kê lại (`DA-21`).
- Đã xem ảnh render Godot ở 1280×800 của MarginNews, ShopZone, bản đồ, bảng phím, thanh vật phẩm, preview ghế và thao tác cầm chổi.
- Godot còn báo resource của `city_ambient_loop.wav` khi thoát lượt headless. Bộ kiểm thử vẫn trả mã `0`.

## Baseline trước cập nhật

| Bản kiểm thử | Nguồn | Kết quả |
|---|---|---|
| District A, Godot 4.7.2, Windows | `dev/ian-3d` · `e3b4e16` | Scene chính khởi động thành công. **11 PASS, 6 FAIL** trong bộ kiểm thử tích hợp. |
| Hồi I · Cái nắp hộp | `design/forex-newsroom` · `64c99b7` | **5 PASS, 1 FAIL** khi chạy JavaScript của prototype và các nút thao tác trong Node. |

District A bắt đầu ở vỉa hè, ngày 1, với `$420`. Hồi I của prototype bắt đầu lúc 15:30 ngày 7, với ví `$18`, broker `$14`, một vị thế long 100 EUR và tiền thuê `$40` đến hạn ngày 8. Ca đánh giá campaign dùng thiết kế V2 của nhánh `design/forex-newsroom`. [Kịch bản Hồi I–III](https://github.com/VietCodeBug/Trading_Game/blob/64c99b7/Docs/V2/15_CA_CHOI_MARGIN_BAY_VI.md) · [Phạm vi V1–V3](https://github.com/VietCodeBug/Trading_Game/blob/64c99b7/Docs/V2/01_RELEASE_SCOPE.md)

## Lỗi đã tái hiện

| ID | Ưu tiên | Thao tác | Mong đợi | Thực tế |
|---|---|---|---|---|
| DA-09 | P1 | `P` → TradeX → mua 1 BTC-M, rồi bán 1. Test cố định giá mua `$115`, giá bán `$120`, ví `$420`. | Ví `$420 → $305 → $425`. Số lượng `0 → 1 → 0`. | Số lượng đổi nhưng ví vẫn `$420` cả hai lần. Godot báo `modify_stats` nhận thừa đối số. [Chỗ gọi](../game/ui/gta_hud.gd#L2227) · [Chữ ký hàm](../game/rig_test/rig_player.gd#L1734) |
| DA-13 | P1 | Đặt cây `$20` trong ShopZone, nhặt kiện ở Bưu Cục bằng `E`, bấm `R` khi đang cầm. | Kiện còn trên tay hoặc rơi xuống vị trí có thể nhặt lại. | Tay trống, không có kiện để nhặt lại, ví giữ nguyên số tiền sau khi trừ. [Hàm reset](../game/rig_test/rig_player.gd#L1937) |
| DA-11 | P2 | Đặt Bánh Mì Trứng `$4` trong GrabBite, nhặt túi rồi ăn. Đặt Đói, Khát và Cảm xúc về `20/20/20` để tránh chạm ngưỡng 100. | Theo menu, `52/20/26`. | `65/50/32`. Logic áp một bộ hiệu ứng chung khi ăn túi đồ. [Menu](../game/ui/gta_hud.gd#L2543) · [Hàm ăn](../game/rig_test/rig_player.gd#L1301) |
| DA-15 | P2 | Mở chế độ kê đồ `B` ở Phòng 101, hướng sofa trùng tâm giường rồi xác nhận. | Preview báo không hợp lệ và từ chối đặt. | Preview chấp nhận và sofa được lưu chồng lên giường. [Kiểm tra vị trí](../game/city/district_a_world.gd#L1898) |
| DA-16 | P2 | Mở `M` để vào Map/Pause, chờ hai giây, so đồng hồ và nến TradeX. | Pause giữ nguyên đồng hồ và nến cho tới khi thoát menu. | Đồng hồ dừng, nến vẫn đổi. [Tick của HUD](../game/ui/gta_hud.gd#L428) · [Quy tắc pause](https://github.com/VietCodeBug/Trading_Game/blob/64c99b7/Docs/V2/18_COMEDY_EVENT_LOGIC_VI.md) |
| DA-05 | P2 | Bấm `E` nói chuyện với Mina, rồi `Esc`. | IAN lấy lại quyền điều khiển và Mina thoát trạng thái hội thoại. | HUD đóng và IAN thoát hội thoại, nhưng `Mina.dialogue_active` vẫn `true`. [Xử lý Esc](../game/ui/gta_hud.gd#L539) |
| PT-06 | P2 | Với phiên thử riêng, đặt giá trị `localStorage['marginbay-lid-playtest-v1']` thành `{"at":"room"}`, rồi tải lại. | Mở trạng thái mới chơi được hoặc hiện cách phục hồi. | Render lỗi `Cannot read properties of undefined (reading 'slice')`. Prototype chỉ bắt lỗi đọc hoặc parse JSON. [Prototype](https://github.com/VietCodeBug/Trading_Game/blob/64c99b7/Prototype/MarginBay-CaiNapHop.html) |

## Ca District A đã đạt

| ID | Thao tác | Kết quả kiểm tra |
|---|---|---|
| DA-01 | Nạp scene chính với hồ sơ mới. | Spawn ngày 1, ví `$420`, có 3 NPC ngoài phố. |
| DA-02 | Đi tới, bấm `V`, mở điện thoại bằng `P`, đóng bằng `Esc`. | Nhân vật di chuyển, camera đổi, điện thoại mở/đóng. |
| DA-03 | Bấm `E` vào và ra Mina Mart, Margin Brew, quán phở, Tech 24/7. | Cả bốn cửa đưa IAN vào đúng nội thất và trở lại ngoài phố. |
| DA-04 | Mua combo Mina với đúng `$10`, thử mua lần hai khi còn `$0`. | Lần đầu trừ `$10`, tăng Đói `45` và Khát `35`. Lần hai giữ nguyên ví và chỉ số. |
| DA-06 | Tương tác Bưu Cục, khu rác và kho, thử bấm `E` lần hai ngay ở mỗi chỗ. | Nhận đúng `$15`, `$8`, `$22`, ví từ `$0` thành `$45` và không trả thêm trong cooldown. |
| DA-07 | Nghỉ giường lúc 23:30, dùng tủ lạnh, ngồi bàn PC rồi đứng dậy. | Sang ngày 2 lúc 00:15, chỉ số hồi đúng theo build, ngồi và đứng dậy được. |
| DA-08 | Ví `$114`, giá BTC-M `$115`, giữ 0 đơn vị. Thử mua và thử bán. | Hai lệnh bị từ chối, ví và số lượng giữ nguyên. |
| DA-10 | Đặt Bánh Mì Trứng lúc có `$3`, rồi đặt lúc có đúng `$4`. Đến Bưu Cục lấy. | Lần đầu không trừ tiền hay sinh đơn. Lần sau trừ `$4`, thêm một SMS và một túi nhặt được. |
| DA-12 | Đặt sofa `$45` trong ShopZone, nhặt kiện ở Bưu Cục, ném bằng `G` trong Phòng 101. | Trừ đúng `$45`, sinh đúng một sofa. |
| DA-14 | Thử đặt sofa ngay giữa cửa Phòng 101. | Preview và xác nhận đều từ chối. |
| DA-17 | Chọn tường mint, sàn gạch trắng và tải lại scene. | Theme, ID đồ, vị trí và góc xoay được đọc lại từ JSON. |

## Ca Hồi I đã đạt trên prototype

| ID | Thao tác | Kết quả kiểm tra |
|---|---|---|
| PT-01 | Rửa đủ 8 đĩa, xếp đĩa lớn dưới đĩa nhỏ. Giao cơm Nora, thử trả hộp thiếu nắp, quay lại lấy nắp. Ăn cơm, ngủ, làm ca sáng và trả thuê. | `$18 + $16 + $6 − $40 = $0`. Giữ màn phụ, chốt buổi sáng, ca sáng và khoản thuê chỉ ghi một lần. |
| PT-02 | Rửa hai đĩa rồi trả tạp dề để rời ca. | Nhận `$3`, ví thành `$21`. Không còn nút nhận lại hoặc lĩnh đủ lương ca đó. |
| PT-03 | Đặt mức stop `1,0795`, vào ca bếp, tải lại sau headline 16:30 và tiếp tục qua tin đính chính 17:00. Tải thêm lần nữa. | Stop khớp `1,0793` đúng một lần. Broker từ `$14` còn `$13,87`, ví `$18`, log có đúng một headline và một bản đính chính. |
| PT-04 | Tháo màn phụ, tới Barry trước 19:00, bán, về rút tiền khả dụng, sáng trả thuê. | Hỏi giá không đổi ví. Bán cộng đúng `$19,80`, ví `$37,80` trước khi rút. Khoản rút chuyển giữa hai sổ và tiền thuê trừ đúng một lần. |
| PT-05 | Giữ `$18`, ngủ tới ngày 8 và gặp Ledger. Xin hẹn tới ngày 10, khép sổ rồi tải lại. | Không có nút trả đủ `$40`. Hẹn ngày 10 và số dư `$18` được lưu. |

## Ca thủ công trên bản Godot

| ID | Ưu tiên | Thao tác | Điều kiện đạt |
|---|---|---|---|
| MAN-01 | P1 | Từ một máy Windows mới, mở launcher trong bản checkout ngoài ổ D, rồi thử mở `project.godot` bằng Godot 4.7.2. | Người thử mở được game theo hướng dẫn cài đặt. `PLAY_BROKE_TRADER.bat` hiện gọi một đường dẫn Godot tuyệt đối trên ổ D. |
| MAN-02 | P1 | Chạy từ spawn đến Trọ 101, Bưu Cục và bốn cửa hàng, đi cầu thang, đổi góc nhìn, thử vào/ra cửa liên tiếp. | Không kẹt va chạm, xuyên tường hay rơi khỏi sàn. Prompt và waypoint dẫn tới đúng cửa. |
| MAN-03 | P1 | Lên xe với `$1`, chạy qua mốc 18 m, thử chạy tiếp khi ví `$0`, xuống xe cạnh lề và đi lại. | Trừ đúng `$1`, báo hết tiền, ví không âm. Xuống xe ở vị trí đứng an toàn. |
| MAN-04 | P2 | Kéo xe ra đường, đứng trước ô tô, thử mưa/đêm, sau đó vào và ra quán. Kiểm tra cả cửa sổ 1280×800 và màn hình nhỏ hơn. | Xe và người chơi không kẹt vĩnh viễn. Âm thanh, đèn và HUD cập nhật đúng khi vào/ra quán. Menu và nút vẫn đọc, bấm được. |

## Ca nghiệm thu khi hệ thống campaign vào bản Godot

Các mục dưới đây cần hệ thống tương ứng trong bản 3D. Nguồn yêu cầu gồm [ma trận QA](https://github.com/VietCodeBug/Trading_Game/blob/64c99b7/Docs/V2/09_QA_PRODUCTION.md), [encounter NPC](https://github.com/VietCodeBug/Trading_Game/blob/64c99b7/Docs/V2/12_NPC_ENCOUNTERS_QA.md) và [fixture sự kiện Forex](https://github.com/VietCodeBug/Trading_Game/blob/64c99b7/Docs/V2/18_COMEDY_EVENT_LOGIC_VI.md).

| ID | Mốc | Dữ liệu và thao tác | Điều kiện đạt |
|---|---|---|---|
| CAM-01 | V1 · Q_001–Q_006 | Save mới `$350`, không có tài khoản. Từ chối thuê rồi hỏi lại, ký, dọn 6 đống rác và 3 vết bẩn, thử lắp RAM sai, nạp `$20` rồi giao dịch tutorial. | Tổng phí thuê lúc ký `$100` ghi một lần, chìa khóa mở đúng phòng. Lắp sai giữ nguyên tiền và linh kiện. Sau nạp tiền, ví và broker tách riêng, có biên nhận trong journal. |
| CAM-02 | V1 · Forex, Rumb | Cùng fixture EUR/USD, 100 EUR và phí `$0,05` mỗi lần khớp. Chạy ba lượt long có stop, short và đứng ngoài. Rời máy trước đính chính, thử lưu/tải lại giữa hai mốc. | Cùng chuỗi quote và tin ở cả ba lượt. Theo fixture của tài liệu 18, broker lần lượt `$19,79`, `$19,97`, `$20`; ví giữ `$31`. Không nhân đôi tin, fill hay phí. |
| CAM-03 | V1 · Hết vốn | Đưa broker và ví về `$0` sau thanh lý. Từ chối lệnh mới, làm ca quét đường hoặc rửa đĩa, mua đồ ăn, thử demo và hoàn thành mốc ngày 3. | Có đường hồi phục bằng lương và đồ ăn. Báo cáo ngày 3 ghi kết quả, không yêu cầu một lệnh có lãi. |
| CAM-04 | V1 · Q_008 | Cho 8 shopper tranh gói mì cuối. Va chạm vô tình, xô có chủ ý, lưu/tải giữa lúc đã bị cảnh báo, rồi mua hoặc rời cửa hàng. | Một chủ sở hữu cho một gói mì, tồn kho không âm, không thu tiền hai lần. Bảo vệ phản ứng đúng mức, cửa thoát không bị chặn. |
| CAM-05 | V1 · Lưu tiến độ | Lưu giữa trade, ca làm và sự kiện. Tải hai lần sau khi lệnh thoát hoặc ca đã trả tiền. | Khôi phục thời gian, seed, ví, vị thế và tiến độ. Không trả lương, thu phí hay kết toán hai lần. |
| CAM-06 | V1/V2 · NPC | Chốt lãi riêng rồi gặp HypeKid. Sau đó chỉ kể về một lần lãi nổi, gặp lại sau khi chốt lỗ. Gặp người thu thuê sau khi trễ hạn. | NPC chỉ nhắc thông tin đã biết, phân biệt lời khoe với P/L đã chốt. Chủ trọ hiện đúng số nợ, phương án gia hạn và biên lai khi trả. |
| CAM-07 | V2 · Hồi II | Giao túi số 14 và 41. Thử nhầm túi, bấm chuông hỏng, giao một đơn rồi tải lại hoặc trả túi còn lại. | Người nhận trả nguyên túi sai, thời gian đã tốn vẫn ghi nhận. Sau khi tải chỉ đơn chưa giao còn mở, công được tính một lần. |
| CAM-08 | V2 · Hồi III, Q_015–Q_016 | Xem studio với ví `$420`, cọc `$150`, thuê `$85`. Thử chính sách thu kỳ đầu lúc ký và chính sách chỉ thu cọc. Chạy đường giữ căn cũ. | Phiếu hiện đúng số tiền thực còn lại `$185` hoặc `$270`. Studio xét ngưỡng dự phòng `$250` trên số thực. Đường giữ nhà đạt khi có `$150` dự phòng, lịch sử lương ổn định và đã trả hết nợ. Cả hai đường mở recap và chơi tiếp. |

## Chạy lại

Tại thư mục dự án, chạy bằng Godot 4.7.2 và Node.js. Build mới checkout cần import asset trước bằng `godot --headless --path . --import`.

```powershell
$godotQa = 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
& $godotQa --headless --path . --fixed-fps 60 --script res://tests/district_a_qa.gd
& $godotQa --headless --path . --fixed-fps 60 --script res://tests/player_motion_qa.gd
& $godotQa --headless --path . --script res://tests/district_a_traffic_qa.gd
& $godotQa --headless --path . --fixed-fps 60 --script res://tests/district_forex_qa.gd
node tests/margin_bay_prototype_qa.cjs 64c99b7
```

- [Bộ test District A](../tests/district_a_qa.gd) chạy scene thật, gửi phím/tương tác Godot và kích hoạt callback của các nút. Test dịch chuyển IAN đến điểm tương tác hoặc đặt số dư/giá cố định khi cần. Mỗi lượt tạo một hồ sơ riêng dưới `AppData/Roaming/Broke Trader QA`.
- [Bộ test prototype](../tests/margin_bay_prototype_qa.cjs) đọc HTML trực tiếp từ Git, chạy script trong Node, mô phỏng DOM và `localStorage`. Nếu repo thiếu commit, chạy `git fetch origin design/forex-newsroom` trước.
- Hai bộ trả mã `1` khi có ca sai. Kiểm tra hình ảnh, âm thanh, vùng bấm, tuyến đi thực tế và hiệu năng thuộc lượt playtest thủ công.
