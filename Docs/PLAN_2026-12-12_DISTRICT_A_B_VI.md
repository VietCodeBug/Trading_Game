# Margin Bay | Tối 12/12 • Hoàn thiện tuyến Phố Trọ và mở màn Khu B

> **Cập nhật 14/12** · Bắt đầu từ [lộ trình phát triển và nghiệm thu khu B](DISTRICT_B_ROADMAP_VI.md). Xem [kế hoạch Blender khu B](PLAN_2026-12-14_DISTRICT_B_BLENDER_VI.md) và [nghiên cứu đồ họa](RESEARCH_DISTRICT_B_RENDERING_VI.md) trước khi dựng ngoại cảnh. Tọa độ trong kế hoạch 12/12 là đề xuất ban đầu.

Kế hoạch cho 1 dev, 4 giờ. [Mốc code dev/ian-3d](https://github.com/VietCodeBug/Trading_Game/tree/65aaacb8f0e0d338a5fbc1a852f66ae0014aafa7). Tài liệu nằm ở forexnew. Khi triển khai, tạo nhánh code từ dev/ian-3d. Các tương tác mới bên dưới là đề xuất.

**Bản chơi cuối buổi** — Ian xuất hiện cạnh bếp Rita, tự tìm được phòng 101, thử phiên Rumb, đi làm hoặc mua đồ, tới đồng hồ và nhìn thấy dân phố phản ứng với đúng tin vừa đọc. Chơi lại mà bỏ qua phiên forex vẫn tới được B. Không khóa camera, không bắt đọc hội thoại.

## 1. Chia thời gian

| Phút | Việc theo thứ tự | Điều kiện để chuyển bước |
|---|---|---|
| 0–20 | Chạy save mới. Chụp góc nhìn lúc spawn, cửa trọ, ngã rẽ phía nam và đồng hồ. Đi tuyến một lượt khi tắt GPS. | Ghi lại điểm lạc, kẹt, hiện sai nút E. |
| 20–65 | A · Sửa hướng biển và điểm đến cửa trọ, Mina, Rita. Ưu tiên vị trí đứng tương tác. | Từ spawn đọc được hướng về nhà. GPS không kết thúc trong collider. |
| 65–110 | A · Đi trọn ca Big Al, kiểm tra nhận tiền. Dùng lại đèn, thùng hàng, biển giá để phân biệt các mặt phố. | Nhìn ra nơi nhận ca và nơi trả chổi hoặc nhận công. Đường đi bộ thông. |
| 110–145 | A → B · Làm lối rẽ qua bếp Rita, qua vạch sang đường phía nam tới đồng hồ. | Đứng bên kia đường đã thấy đích tiếp theo cả ban ngày lẫn ban đêm. |
| 145–205 | B · Dựng bảng tin cạnh ghế, nối trạng thái tin Rumb và thử cả khi chưa có phiên. | Xem được tin đúng thời điểm, thoát E hoặc Esc, đi về được. |
| 205–240 | Chạy lại QA và thử tay hai lượt. Chụp lại 4 góc cũ, ghi lỗi còn lại. | Không mất điều khiển, tiền và trạng thái phiên không đổi khi xem bảng. |

**Nếu chỉ có 2 giờ** — 40 phút sửa lối về phòng và điểm GPS, 30 phút sửa lối sang B, 30 phút làm bảng tĩnh ghi lịch chợ dự kiến, 20 phút thử đi khứ hồi. Để phản ứng theo tin và trang trí đến buổi sau.

## 2. Khu A • Làm rõ từng góc phố

X/Z tính theo mét, +Z về nam. Mốc dưới đây dùng để tìm khu vực trong editor. Đặt đích GPS trên nền đi bộ trước cửa sau khi kiểm tra thực địa. Ví dụ Mina hiện có mốc khác nhau giữa world và HUD. Ưu tiên lấy chung một điểm đứng cho cả hai.

| Cụm hiện có | Chi tiết nên làm tối nay | Người chơi hiểu gì khi nhìn |
|---|---|---|
| Tây nam · spawn (-11.4, 5.1), Rita (-13.5, 9), Tech 24/7 (-26, 9.2) | Treo biển tô phở, giá món đúng với giao dịch. Ở phía đối diện hướng nhìn lúc spawn đặt mũi tên về 101. Cho Tech ánh màn hình lạnh sau kính. | Ăn ngay ở Rita, đi qua đường về nhà. |
| Tây bắc · trọ (-14, -9.4), sân (-24, -20), bưu cục (-7.6, -8.4) | Lặp màu bảng số nhà ở cửa và hành lang. Ánh đèn trên bàn PC, giấy nhắc tiền nhà chỉ hiển thị số thật nếu đã có dữ liệu. Chừa lối lấy kiện và bỏ rác. | Tìm đúng phòng, biết ngồi ở đâu để mở phiên. |
| Đông bắc · Mina (11.6, -9.1), Margin Brew (26, -9.2) | Biển giỏ hàng ở cửa, giá lấy từ dữ liệu món. Tách vùng E của Mina khỏi cửa. Thử một món đem về cất tủ và một combo dùng ngay. | Phân biệt mua dự trữ với ăn ngay. |
| Đông nam · Big Al (5.92, 6.12), chổi (12.2, 8.8), kho (15, 9.4) | Dùng cùng màu cho quầy, cán chổi và dấu nhận công. Sau đống rác thứ ba đổi nhắc việc thành “Về quầy Big Al nhận $12”. | Khi thiếu tiền có thể tự kiếm bữa tối, không cần thắng lệnh. |

Giữ tuyến chính rộng khoảng 2 m ở các đoạn đặt thêm đạo cụ. Đừng che góc nhìn khi qua đường. Dùng lại mesh và vật liệu. Nếu thiếu giờ, bỏ trang trí Tech và quán cà phê trước.

### Sơ đồ đi bộ và lựa chọn

```mermaid
flowchart TD
    S["Spawn cạnh Rita"] --> H["Phòng 101"]
    S --> A["Quầy Big Al"]
    H --> F["Mở phiên tập EUR/USD"]
    H --> M["Mina mua đồ dự trữ"]
    F --> R["Rita ăn nhanh"]
    F --> A
    A --> W["Quét 3 điểm và nhận công"]
    W --> X["Vạch qua đường phía nam"]
    R --> X
    M --> P["Bảng tin dưới đồng hồ"]
    X --> P
    P -->|Chưa mở phiên| L["Lịch chợ và hướng về trọ"]
    P -->|Có tin đã đăng| N["Tin gốc và phản ứng của phố"]
    L --> H
    N --> H
```

Đây là các đường chơi thử, không phải chuỗi nhiệm vụ bắt buộc. Ví sinh hoạt và tài khoản tập riêng biệt. Không dùng lãi demo để trả tiền ăn. Nếu thao tác bưu cục hoặc kho lặp lại sau vài giây cho thu nhập vượt xa Big Al, ghi lỗi cân bằng riêng. Không khóa nhận hàng để chặn việc farm tiền.

## 3. Nối A với B ngay trên bản đồ hiện tại

[World và tuyến đường](https://github.com/VietCodeBug/Trading_Game/blob/65aaacb8f0e0d338a5fbc1a852f66ae0014aafa7/game/city/district_a_world.gd#L522) đã có tuyến B hoạt động, nền quảng trường, đồng hồ chạy và ghế. Tối nay giữ nguyên scene.

1. Sau bếp Rita đặt biển “Đồng Hồ →” dẫn tới đường ven nam. Tại X=-4.72, Z=22.5 cho thấy vạch qua đường sang X=4.72. Không dẫn người chơi băng qua giữa luồng xe.
2. Ở cổng (0, 27.5) hướng biển về phía đông, không chỉ thẳng về nam. Đặt biển chiều về “Phố Trọ” nhìn được từ B. Giữ BoundSouth ở Z=30.5.
3. Đi qua (18.5, 21.9) tới chân đồng hồ (25.6, 21.8). Thử đặt bảng ở (27.8, 20.4), mặt quay về lối đến, chỉnh sau khi kiểm tra góc camera. Ghế ở khoảng (28.25, 23.55). Đích dẫn đường cách chân trụ đủ xa để không bị kẹt.
4. Toàn tuyến đi dạo từ sân trọ đến đồng hồ dài khoảng 101 m theo các điểm trong code. Ở 2.65 m/s mất khoảng 38 giây chưa tính đèn đỏ. Tin đính chính xuất hiện sau 35 phút game. Vì thế luôn giữ lại tiêu đề cũ để người đi bộ đến muộn vẫn hiểu trò đùa.

## 4. Khu B • Quảng trường Đồng Hồ và chợ đồ cũ ven kè

**Ý tưởng chủ đạo** — Ở A người chơi tự xoay tiền sống. Sang B họ gặp những trader khác cũng đang xoay tiền sống. Cùng một người sáng khoe nghỉ việc, chiều rao bán màn hình, hôm sau đứng nhận ca cùng Ian.

### Tối nay chỉ làm bảng “Dân phố nói gì?”

Gắn một tấm bảng hai cột, bên trái là bản tin có giờ đăng, bên phải là mẩu giấy rao của HypeKid. Nhìn từ xa thấy biểu tượng tờ giấy, lại gần hiện E. Không bật popup khi đi ngang. Mỗi hàng dưới là một biến thể của cùng bảng.

| Trạng thái | Nội dung bên trái | Mẩu giấy bên phải |
|---|---|---|
| Chưa mở phiên | Hướng về bàn PC phòng 101 | “Cần mua màn hình thứ ba. Hai cái đầu chưa đủ chỗ để hiện lãi.” |
| Đã mở, chưa có tin | Giờ họp báo theo lịch News | “Mai tôi nghỉ việc. Đã soạn mail, chưa bấm gửi.” |
| Đã đăng tin thuế T+5 | Hiện nguyên tiêu đề đã công bố | “Đã gửi.” |
| Đã đính chính T+35 | Giữ tiêu đề đầu, thêm dòng đính chính về máy bán hàng | “Bán màn hình. Tặng kèm mẫu đơn xin đi làm lại.” |

**Cách nối trong Godot**

- Trong [district_a_world.gd](https://github.com/VietCodeBug/Trading_Game/blob/65aaacb8f0e0d338a5fbc1a852f66ae0014aafa7/game/city/district_a_world.gd) thêm mục tương tác `clock_board` theo cách đăng ký hiện có. Qua `handle_world_interaction` gửi yêu cầu xem bảng tới HUD. Không tạo thêm phiên forex trong world.
- Trong [gta_hud.gd](https://github.com/VietCodeBug/Trading_Game/blob/65aaacb8f0e0d338a5fbc1a852f66ae0014aafa7/game/ui/gta_hud.gd) tách điều kiện tin đã xuất bản từ `_refresh_forex_news()` thành hàm dùng chung. News và bảng lấy cùng dữ liệu từ `_forex`. Có thể tái sử dụng thẻ tin hiện tại và thêm một dòng bình luận. Không sao chép đồng hồ đếm ngược.
- Khi mở bảng tính lại nội dung từ phiên hiện có. Nếu tin đổi trong lúc đang đọc thì cập nhật cùng nhịp News. Đóng bảng trả điều khiển và con trỏ đúng trạng thái. Không ghi thêm cờ save cho câu đùa, không thưởng tiền khi bấm E, không lộ tin tương lai.
- Nếu hết giờ, dùng nút E mở thẳng News hiện có, giữ giấy rao tĩnh cạnh bảng. Ghi rõ phần phản ứng chưa hoàn tất.

### Buổi sau • Dựng thử B trước khi mua hoặc tải thêm asset

| Vị trí dự kiến | Công trình và hành động | Điều kiện giữ lại |
|---|---|---|
| Đồng hồ hiện tại | Điểm hẹn, bảng tin, ghế nghỉ. Chừa khoảng trống quanh trụ. | Từ A nhìn thấy đồng hồ và từ B nhìn thấy đường về. |
| Lối vào khoảng X=24, Z=30 | Hai sạp lệch nhau, mái bạt và bảng giá cũ. Một sạp của Barry, một sạp đóng để gợi lịch phiên sau. | Đi qua không mắc vào mái hoặc biển, nhìn xuyên được tới kè. |
| Ven tây khoảng (20, 36) | Barry cho xem một màn hình cũ, giá và tình trạng. Bản đầu chỉ xem. | Chỉ mở mua khi có lưu quyền sở hữu, giao về 101 và tác dụng rõ như xem News cạnh chart. |
| Mép đông khoảng (31, 39) | Ghế Chartwell nhìn ra nước. Thử một câu nhận xét dựa trên thời điểm người chơi vào lệnh so với tin. | Nếu chưa có lịch sử phù hợp thì chỉ hiển thị lịch tin. Không đoán hành vi của người chơi. |
| Cuối kè Z≈43 | Lối đi vòng sau sạp về đồng hồ, lan can, ánh đèn phản chiếu. | Đi một vòng không phải quay đầu ở ngõ cụt. |

Dựng thử bằng khối trong X=18…34, Z=30…44. Đây là diện tích đề xuất ngoài phần đi được hiện nay. Kiểm tra mặt nước và tháp nền gần (20, 46) trước khi chốt vị trí.

1. Dựng nền và collider, chặn ba cạnh mới. Tách BoundSouth thành hai đoạn để mở cửa X=22…26 sau khi nền an toàn. Kiểm tra khe ở góc. Giữ luồng xe trục X=0 ngoài phố đi bộ.
2. Cập nhật đồng bộ phép chiếu minimap, tọa độ click và giới hạn GPS trong HUD (hiện Z khoảng ±28). Kiểm tra giới hạn đặt vật, vị trí load save và điểm hồi sinh. Không tăng giới hạn toàn bản đồ rồi để người chơi đặt đích ngoài nền.
3. Chạy vòng trọ → đồng hồ → Barry → kè → trọ. Nếu người chơi chỉ đến một lần để đọc bảng, thử cho giấy rao hôm nay xuất hiện thành món đồ ở sạp hôm sau trước khi thêm nhà mới.
4. Chưa mở sàn giao dịch thứ hai, siêu thị thứ hai, hệ thống mặc cả, minigame chợ hoặc thêm tuyến xe. Chợ phục vụ việc nâng góc PC và kể chuyện về dân trade.

### Phố đêm • Second Chance Casino

**Tên hiển thị trong game** — Dùng tiếng Anh cho biển bàn, menu, lời nhắc và hướng dẫn. Tài liệu kỹ thuật vẫn viết bằng tiếng Việt. Dùng cùng tên **Lucky Six Dice** trên biển và trong UI. “Six” chỉ sáu biểu tượng trên mặt xúc xắc. Mỗi lượt dùng ba viên.

- Lời nhắc khi đến gần — `[E] Play Lucky Six Dice`
- Hướng dẫn — `Pick a symbol, then lift the bowl to reveal three dice.`
- Nhãn biểu tượng — `Gourd`, `Crab`, `Shrimp`, `Fish`, `Rooster`, `Deer`.

**Định hướng mới** — Một casino hai sảnh, chung quầy và một sân khấu cuối phòng. Từ ngoài phố trông như rạp hát cũ được cải tạo, mái hiên bóng đèn vàng, biển neon hình đồng xu rơi xuyên qua cây nến đỏ. Giữ tháp đồng hồ cao và dễ nhận ra hơn biển hiệu. Tuyến chợ Barry → bờ kè vẫn đi thẳng được khi casino đóng.

**Khi dựng B** — Thử mặt tiền dài 8 m dọc mép đông, X≈33, Z≈30…38, cửa nhìn về chợ. Kiểm tra khoảng cách với ghế Chartwell và lối vào kè trước khi chốt. Dùng nội thất riêng khoảng 18 × 14 m để không phải nới toàn bộ bản đồ. Khi vào lưu vị trí quay về trên vỉa hè. Giữ nguyên giờ, phiên forex, ví và thông báo điện thoại khi đổi cảnh.

```mermaid
flowchart TD
  P["Phố chợ Barry"] --> Q["Sảnh đón và quầy vé"]
  P --> K["Đường ra kè"]
  Q --> V["Sảnh Việt · bàn gỗ"]
  Q --> T["Sảnh Tây · đèn sân khấu"]
  V --> B["Lucky Six Dice"]
  V --> X["High or Low"]
  T --> R["Roulette"]
  T --> S["Slot Machines"]
  B --> C["Sân khấu chung"]
  X --> C
  R --> C
  S --> C
  C --> G["Bingo"]
  C --> W["Prize Wheel"]
```

Sơ đồ mô tả lối đi. Có thể đi thẳng từ quầy tới sân khấu giữa hai dãy bàn, không cần chơi để qua cửa. Chừa lối chính khoảng 2 m, để người đứng xem phía ngoài vùng tương tác. Nhìn từ cửa thấy ngay bát lắc bên trái, bánh roulette bên phải và bảng số treo ở cuối sảnh.

| Trò | Người chơi làm gì | Nét riêng ở Margin Bay | Đợt |
|---|---|---|---|
| Lucky Six Dice | Chọn linh vật trên chiếu, nhấc bát xem ba viên xúc xắc | Ông chú cầm sổ vẽ biểu đồ giá tôm | 1 |
| Roulette | Chọn ô hoặc màu, xem viên bi chạy trên bánh xe nằm ngang | HypeKid gọi đỏ và đen là hai danh mục đầu tư | 1 |
| High or Low | Chọn cửa, mở cốc xem tổng ba viên và quy tắc bộ ba | Một NPC mang máy tính bỏ túi chỉ để cộng ba số | 2 |
| Slot Machines | Bấm quay, xem ba trục dừng lần lượt | Biểu tượng mì gói, hóa đơn điện, bò và gấu | 2 |
| Bingo | Nhận thẻ, đánh dấu số MC gọi rồi bấm Bingo khi đủ hàng | MC đọc “Số 40, bằng đúng tiền nhà còn thiếu của ai đó ở đây” | 3 |
| Prize Wheel | Quay bánh xe dựng đứng, nhận món ở ô kim chỉ | Quà gồm cốc Margin Brew, áo và chuột PC hình con cua | 3 |

**Nhịp một đêm** — 18:00 bật đèn và mở cửa. Bàn hai bên hoạt động tự do. Sân khấu luân phiên Bingo lúc 20:00, 22:00 và Prize Wheel lúc 21:00, 23:00. Ngoài suất treo lịch ở quầy, không bắt người chơi đứng chờ. Lúc 03:00 ngừng nhận lượt mới, trả kết quả lượt đang chơi đúng một lần và cho Ian ra phố. Thử nhịp này với tốc độ đồng hồ thực tế trước khi chốt.

**Câu chuyện không cần cắt cảnh** — Ban ngày treo poster HypeKid đeo cà vạt quảng cáo “Lớp quản lý rủi ro • 18:00”. Sau tin đính chính Rumb, Ian có thể gặp đúng người trong ảnh ngồi bên roulette. Bấm E mới nghe “Tôi vẫn dạy quản lý rủi ro. Hôm nay học phần thực hành.” Nếu có cờ đã đọc giấy bán màn hình, thêm “Ừ, cái màn hình bán rồi. Giờ tôi dùng màn ở đây.” Không kéo camera, không chặn lối đi.

**Phạm vi phát triển**

- Tối 12/12 giữ nguyên kế hoạch tuyến A–B và bảng tin. Khi dựng địa hình B chỉ cần thử mặt tiền, chừa cửa và đo đường đi bộ.
- Đợt 1 dựng khối nội thất, quầy, hai bàn chơi được và một NPC. Chỉ mở hai bàn đầu. Thử đi từ phòng 101 đến casino, chơi một lượt, xem tin điện thoại rồi về nhà. Nếu mất phiên hoặc lệch ví khi đổi cảnh, sửa trước khi thêm trò.
- Đợt 2 dùng lại hoạt ảnh lắc và mở bát cho High or Low, thay mặt xúc xắc và xử lý luật riêng. Dùng chung một bộ máy slot cho cả dãy. Đợt 3 mới thêm lịch sân khấu, MC và quà. Nếu chưa có hệ thống sở hữu vật phẩm, dùng quà trang trí mẫu khi thử nội bộ.
- Mỗi bàn hiển thị luật, phí và phần thưởng trước khi xác nhận. Bản thử giới hạn 3 lượt chung mỗi đêm, $1 tiền ảo từ ví sinh hoạt mỗi lượt. Xem miễn phí. Không đổi tiền thật, không vay, không ảnh hưởng giá forex. Kiểm tra sau playtest xem giới hạn này có đủ để người chơi thử các trò họ thích.
- QA riêng cho casino — Thử ví $0, đổi bàn, qua 00:00, lưu và tải giữa lượt, đóng cửa khi đang chơi, thoát về đúng vỉa hè. Không cấp lại lượt lúc nửa đêm, không trừ hai lần, không phát quà trùng. Khi Ian ở ngoài phố, không chạy mô phỏng từng máy.

## 5. Nghiệm thu và chia commit

- [ ] Lượt 1, save mới, tắt GPS. Từ Rita về phòng, mở phiên, đọc tin trên điện thoại rồi đi bộ tới B. Tới muộn vẫn đọc được cả tin đầu và đính chính. Đi ngược về nhà.
- [ ] Lượt 2, chưa mở phiên. Nhận ca Jobs, lấy chổi, quét ba điểm, nhận đúng $12 một lần tại quầy. Mua combo Mina $10 nếu dùng lựa chọn đó, ví tăng ròng $2. Xem bảng B không làm thay đổi ví.
- [ ] So sánh News và bảng ở phút 4, 5, 34, 35 tính từ đầu phiên. Thử đóng mở liên tục, lưu và tải lại. Không có bản tin xuất hiện sớm.
- [ ] Đi ban đêm, chạy sát mép nam, bấm E giữa ghế và bảng. Không lọt nền, không bật hai tương tác, không mất chuột khi quay lại PC.
- [ ] Nhờ một người chơi thử không giải thích đường. Sau lượt chơi hỏi “Ông bán màn hình vì sao?” và “Nếu hết tiền ăn thì đi đâu?”. Nếu họ không biết, chỉnh biển và cách trình bày tin trước khi viết thêm thoại.

Chạy từ thư mục gốc với Godot tương thích dự án sau khi triển khai. Các bài tự động cũ không thay thế kiểm tra bảng tin mới.

```sh
for suite in district_a_qa district_forex_qa player_motion_qa district_a_traffic_qa
do
  godot --headless --path . --fixed-fps 60 --script "res://tests/${suite}.gd" || exit 1
done
```

Commit đề xuất theo thứ tự có thể kiểm tra độc lập

1. `fix(city): align District A door targets and signs from Rita to Room 101`
2. `feat(city): guide players from Big Al and Rita to Clock Plaza and back`
3. `feat(news): show published Rumb bulletins and HypeKid notices at Clock Plaza`
4. `test(city): cover plaza bulletin timing and interaction exit`
