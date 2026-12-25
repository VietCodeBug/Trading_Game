# Margin Bay · Quy hoạch khu C và khu D

**Trạng thái: đề xuất.** Dành cho chủ dự án, người dựng map và người làm asset. Nối tiếp [bản đồ các khu](16_MARGIN_BAY_DISTRICTS_VI.md). Chưa dựng khu nào ở đây trước khi bản itch.io có người chơi quay lại.

**Phạm vi:** khu C và D thuộc campaign dài, có tuần và giờ mở cửa. Bản itch 5 ngày không đi tới đây, vì chỉ riêng đường A → C đã tốn gần hết một buổi trưa. Bản itch chỉ thử trước **một đêm khui thùng** ở khu A.

## 1. Bốn khu, bốn lý do để tới

| Khu | Tới để | Cảm giác | Giờ đông nhất |
|---|---|---|---|
| **A** Phố Trọ | Ngủ, ăn, nhận việc nhỏ | Nhà mình | Sáng |
| **B** Chợ đêm | Bán đồ, liều một ván, gặp người | Ồn, dễ mất tiền | Tối |
| **C** Bán đảo Cảng | **Kiếm tiền bằng tay và khui đồ lạ** | Rộng, gió, nặng, bẩn | Chiều và đêm |
| **D** Đồi Vịnh | **Tiêu tiền để trông như người giàu** | Yên, sạch, đắt | Hoàng hôn |

C và D là hai đầu của cùng một trò đùa: **nợ trên đồi, trả dưới cảng.** Từ D nhìn thấy C. Đứng ở biệt thự vẫn thấy đúng cái kho tuần trước mình bê hàng.

Không khu nào được là "khu A phiên bản khác". Mỗi khu phải có một việc không làm được ở nơi khác.

## 2. Đường đi

```text
                        KHU D · ĐỒI VỊNH
             [Biệt thự]──[Penthouse]     [Sân ngắm]
                  \          |             /
                   \    [Căn hộ mới]      /
                    \        |           /
              [Val: nhà, đồ, vest]──[Studio]
                             |        \
                         bậc thang     đường dốc ─────┐
                             |                        |
    KHU A · PHỐ TRỌ ─────────┘                     [Bến phà D]
             |        \                               :
             |         \══ CẦU SẮT ══╗                : phà
             |                       ║                :
    KHU B · CHỢ ĐÊM                  ║             [Bến phà C]
             \                       ║                |
              \── đường kè ──────[Cổng cảng]──────────┤
                                  /   |   \           |
                      [LIQUIDITY]  [Xe cơm]  [Bãi phế của Patch]
                                      |
                       [Kho Số 7]─[Sân khui container]─[Bãi vật liệu]
                                      |
                              cầu tàu, cẩu, tàu hàng
```

| Tuyến | Đi bộ | Chạy | Xe thuê | Đặc điểm |
|---|---:|---:|---:|---|
| A → C qua Cầu Sắt, khoảng 200 m | 75 giây | 38 giây | 15 giây | Ngắn, gió, có thể gặp cầu đang nâng |
| A → C qua B và đường kè, khoảng 270 m | 102 giây | 51 giây | 20 giây | Xa hơn, đi ngang Barry và Chartwell |
| A → D bằng bậc thang, khoảng 90 m | 34 giây | 17 giây | không đi được | Nhanh, tay ôm đồ to thì không leo được |
| C ↔ D bằng phà | 25 giây ngồi | | | **Giữa vịnh mất sóng**, không xem hay đóng lệnh được |

Thời gian tính từ tốc độ trong code (đi 2,65 m/s, chạy 5,25 m/s, xe tối đa 13,5 m/s). Chưa đo trong game. Khoảng cách là mục tiêu dựng khối, được phép chỉnh.

**Phà là ý tưởng chính của việc đi lại:** tuyến nhanh nhất giữa nơi kiếm tiền và nơi tiêu tiền, nhưng 25 giây đó lệnh của bạn chạy mà bạn không làm gì được. Trước khi lên phà phải quyết định.

## 3. Khu C · Bán đảo Cảng

### Có những gì

| Nơi | Ai ở đó | Mở cửa | Tới để làm gì | Kiểu dựng |
|---|---|---|---|---|
| **LIQUIDITY Harbor Coffee** | Alex pha cà phê | 06:00–22:00 | Uống để tỉnh, ngồi canh lệnh nhìn ra cảng, làm ca pha chế | Có nội thất. Asset đã dựng thử |
| **Kho Số 7** | Big Al | 08:00–20:00 | Ca phân loại hàng | Có nội thất |
| **Bãi vật liệu** | Big Al | 08:00–17:00 | Ca xếp gạch, xếp thép | Ngoài trời |
| **Sân khui container** | Barry cầm búa | Thứ Ba, thứ Sáu 20:00–22:00 | Đấu giá thùng bị bỏ quên rồi tự tay khui | Ngoài trời |
| **Bãi phế của Patch** | Patch | 10:00–18:00 | Mua đồ hỏng giá rẻ, sửa, bán lại | Quầy mở |
| **Xe cơm của Rita** | Rita | 21:00–03:00 | Bữa ăn duy nhất ở cảng ban đêm | Xe đẩy |
| **Bến phà C** | Gus bán vé | 07:00–23:00 | Sang D trong 25 giây, vé $3 | Cầu nổi |

### Chơi thế nào

**LIQUIDITY Harbor Coffee.** Khu A đã có Margin Brew Café bán ly mang đi. Quán này khác ở chỗ: **ngồi lại được**.
- Cà phê $6: tối nay thức thêm hai giờ game, sáng mai dậy trễ một giờ.
- Bàn cạnh cửa kính xem được điện thoại và nhìn thấy cổng cảng cùng lúc.
- Ca pha chế: nhớ 5 ly, khách đổi ý giữa chừng. Dùng `JOB_CAFE`, $22 cộng tối đa $6.
- HypeKid hay quay clip ở đây, gọi một ly nước lọc rồi ngồi ba tiếng.
- Alex là người sau này được thuê làm trợ lý ở Q_021. Người chơi quen từ trước nên việc thuê có ý nghĩa.

**Kho Số 7.** Ca `JOB_WARE` chuyển từ sân Big Al sang, rộng hơn. Hàng chạy trên băng chuyền, đọc mã, bê vào đúng kệ. Càng khuya càng nhanh. Hai nhãn chỉ khác nhau một ký tự.

**Bãi vật liệu.** Ca `JOB_BUILD`. Kiện dài chắn tầm nhìn và chắn cả lối đi của chính mình. Xếp sai thứ tự là tự nhốt mình trong góc.

**Sân khui container.** Món chơi riêng của khu C, và là lý do quay lại mỗi tuần.
1. Đi quanh thùng 60 giây: gõ nghe tiếng, xem nhãn, nhìn vết rỉ, ngửi khe cửa.
2. Đấu giá với Nora, HypeKid và người lạ. Giá thường từ $20 đến $60.
3. Tự cầm xà beng khui. Có thể trúng sofa, ba trăm cái nắp hộp của Rita, một con dê, hoặc **chính cái giường bạn từng bán**.
4. Tự chở về, bán cho Barry hoặc kê vào phòng.

Trung bình về lâu dài nên lỗ khoảng 10% nếu đoán bừa và có lãi nhẹ nếu đọc đúng dấu hiệu. Cần mô phỏng trước khi chốt.

**Bãi phế của Patch.** Quạt hỏng $4, sửa xong bán $12. Ca `JOB_REPAIR`: tìm bộ phận hỏng bằng cách bật lên và nghe. Đồ sửa ẩu sẽ kêu trong phòng bạn mỗi đêm.

**Xe cơm của Rita.** Suất $7, đông người vừa tan ca. Nơi nghe chuyện ở cảng. Không bán gì khác.

### Ra tận nơi xem tin thật hay vịt

Khi có tin về chính Margin Bay, như "Cảng đóng cửa" hay "Tàu mất tích", ra C là thấy tận mắt cổng đang mở hay đóng, tàu còn hay không. Người ở nhà cũng có câu trả lời trên điện thoại, chỉ muộn hơn. Đổi thời gian lấy sự chắc chắn.

Giới hạn: chỉ áp dụng cho tin nói về chính cái cảng. **Hoạt động của cẩu không báo trước giá dầu hay EUR/USD**, đúng như tài liệu 16.

### Một buổi tối ở C

> 19:40, tan ca kho, ví $41. 20:00 Barry gõ búa. Thùng số 3 nặng, có mùi cà phê, nhãn ghi "đồ nội thất". Nora đang trả $32. Điện thoại rung hai nhịp: lệnh đang đi ngược. Đóng lệnh để có tiền đấu, hay để Nora lấy thùng?

## 4. Khu D · Đồi Vịnh

### Có những gì

| Nơi | Ai ở đó | Mở cửa | Tới để làm gì | Kiểu dựng |
|---|---|---|---|---|
| **Studio** | Ledger giao chìa | Luôn mở khi đã thuê | Nhà mới đầu tiên, cọc $150, $85 mỗi tuần | Có nội thất, V2 |
| **Val & Co.** | Val | 09:00–19:00 | Một cửa hàng ba quầy: xem nhà, mua đồ trả góp, thuê vest | Có nội thất |
| **Căn hộ mới** | | Khi đã thuê | Nhà hạng ba, có ban công nhìn xuống C | Có nội thất |
| **Penthouse** | | Khi đã thuê | Nhà hạng bốn, thang máy hay hỏng | Có nội thất |
| **Biệt thự** | HypeKid thuê theo giờ | Khi đã thuê, hoặc khi có tiệc | Nhà hạng năm và nơi tổ chức tiệc | Có nội thất |
| **Câu lạc bộ Long Only** | Chartwell | Thứ Tư 19:00–22:00 | Bữa tối có tin đồn của người giàu | Sân hiên ngoài trời |
| **Sân ngắm vịnh** | | Luôn mở | Ngồi, ngắm, không làm gì cả | Ngoài trời |
| **Bến phà D** | Gus | 07:00–23:00 | Xuống C, vé $3 | Cầu nổi |

### Chơi thế nào

**Val & Co.** Val bán cả một lối sống.
- *Nhà:* đi xem tận nơi. Tờ giấy luôn ghi **số tiền còn lại sau khi ký**.
- *Đồ trả góp:* lấy sofa ngay, trả dần mỗi tuần. Trễ hạn thì hai người khiêng tới bê đi, kể cả khi bạn đang ngồi trên đó.
- *Thuê vest, $15 mỗi ngày:* mặc vào thì người ở D chào trước, người ở A không nhận ra. Làm bẩn là mất cọc. Đi bê hàng trong bộ vest thuê là một lựa chọn hợp lệ.

**Câu lạc bộ Long Only.** Phải mặc vest hoặc được Chartwell mời. Mỗi người trên bàn nói một tin, có người đúng, có người chỉ đang khoe. Cùng bốn kiểu chỗ hở đã học, nhưng giờ phải đọc **người** thay vì đọc ảnh. Đứng ngoài không cược vẫn được ăn tối.

**Biệt thự của HypeKid.** Nhìn từ xa là của cậu ta. Tới gần mới thấy bảng "Thuê theo giờ, 14:00–16:00". Tiệc của HypeKid phải tan đúng giờ vì khách thuê sau đang chờ ngoài cổng.

**Sân ngắm vịnh.** Nhìn thấy phòng cũ, cầu, kho và phà. Không có phần thưởng. Nơi này là để nghỉ.

### Nhà cao hơn thì được gì

| Nhà | Được | Mất |
|---|---|---|
| Phòng trọ, A | Rẻ, gần việc | Chật, Ledger ở ngay dưới |
| Studio, D | Chỗ kê bàn lớn, mời được bạn | Xa Bưu Cục |
| Căn hộ mới, D | Nhìn thấy cảng từ ban công, biết giờ thùng về | Tiền thuê ăn hết một ca mỗi ngày |
| Penthouse, D | Đủ chỗ cho dàn màn hình | Thang máy hỏng là leo bộ |
| Biệt thự, D | Tổ chức tiệc, nghe được nhiều tin | Phòng rộng tới mức tiếng gõ cửa có tiếng vang |

Nhà không tăng tỷ lệ thắng. Giá thuê ba hạng trên chưa có trong tài liệu nào. Chốt sau khi đo được thu nhập thật ở studio.

### Rơi xuống cũng phải vui

Không trả nổi nhà ở D thì phải dọn. **Bạn tự đẩy đồ xuống dốc bằng xe đẩy.** Sofa trôi nhanh hơn bạn. Món nào rơi giữa đường sẽ có người nhặt, hôm sau nằm ở sân khui container. Phòng trọ cũ vẫn còn đó, Ledger đã sơn lại đúng một bức tường.

Cảnh này biến lúc thua đau nhất thành cảnh đáng kể lại nhất, và nối D về A và C.

## 5. Cái nào đáng làm trước

Xếp theo câu hỏi "người chơi có tự muốn quay lại không", sau khi một lượt soi độc lập chê phần lớn danh sách là độn.

| Hạng | Nơi | Vì sao |
|---|---|---|
| **Làm trước** | Sân khui container, C | Vừa đoán vừa mở quà. Có thể gặp lại cái giường mình từng bán |
| **Làm trước** | Con dốc dọn nhà, D | Sofa trôi xuống dốc tự sinh ra chuyện để kể. Chỉ cần dốc và vật lý |
| **Làm trước** | Câu lạc bộ Long Only, D | Dùng lại trò soi tin, nhưng soi người |
| **Làm sau** | Val & Co. | Trả góp và vest thuê chỉ vui khi đã có tiền để mất |
| **Làm sau** | Phà | 25 giây mất sóng chỉ căng khi cả C và D đều đáng tới |
| **Đặt làm cảnh trước** | LIQUIDITY, C | Asset có sẵn. Ngồi canh lệnh nhìn ra cảng là đủ. Ca pha chế để sau |
| **Chỉ làm khi có trò mới** | Kho Số 7, bãi vật liệu, bãi phế | Hiện vẫn là bê đồ và sửa đồ. Không được trùng cảm giác với Bưu Cục |
| **Hình nền** | Xe cơm, sân ngắm, penthouse, biệt thự | Đẹp, ít việc để làm. Không dựng nội thất nếu chưa có trò riêng |

**Đợt C1:** cổng cảng, sân khui, ba kiểu thùng, LIQUIDITY đặt làm cảnh.
**Đợt D1:** đường dốc, studio, cảnh dọn nhà xuống dốc.
**Đợt sau:** chọn theo điều người chơi nhắc tới, không theo danh sách này.

## 6. Khi nào được mở khu mới

| Cổng | Điều kiện | Mở |
|---|---|---|
| 0 | Bản itch chạy trọn 5 ngày, chính bạn chơi 10 lượt vẫn muốn chơi tiếp | Đăng itch.io |
| 1 | Có người lạ tự quay lại chơi hoặc kể chuyện của họ | C1 |
| 2 | Người chơi nhắc tới việc khui thùng mà không cần hỏi | Thêm loại thùng, rồi mới tới nghề ở cảng |
| 3 | Có người hỏi "kiếm được tiền rồi thì làm gì?" | D1 |
| 4 | D1 có người chọn ở lại phòng trọ, có người chọn chuyển | Câu lạc bộ, rồi Val & Co. và phà |

Trượt cổng nào thì sửa vòng chơi, không bù bằng map mới.

## 7. Không làm

- Trồng trọt, nuôi cá, quản lý nhà hàng.
- Câu cá ở C, vì B đã có kế hoạch câu cá.
- Casino thứ hai ở D.
- Lái cẩu, lái tàu, lái phà.
- Cửa hàng chỉ để bán một món rồi đi ra.
- Xe hơi riêng. HypeKid thuê xe để chụp ảnh là đủ.

## 8. Khác với tài liệu cũ, cần chủ dự án chốt

| Điểm | Tài liệu cũ | Đề xuất ở đây | Lý do |
|---|---|---|---|
| Vị trí `LOC_CAFE` | Góc phố B, tài liệu 16 | Khu C, **chủ dự án đã chốt 25/12/2026** | A đã có quán mang đi, asset LIQUIDITY được dựng cho cảng |
| Số địa điểm V3 | 15 | Thêm 6: sân khui, bãi phế, phà, Val & Co., câu lạc bộ, sân ngắm | Năm nơi ở ngoài trời hoặc là quầy mở. Chỉ Val & Co. cần nội thất |
| Alex | Trợ lý văn phòng | Pha cà phê trước, trợ lý sau | Quen mặt trước khi thuê |
| Barry, Patch, Rita, Gus | Làm ở A, B | Có thêm giờ làm ở C hoặc bến phà | Không phải tạo nhân vật mới |
| Ra cảng kiểm tin | Chưa có | Chỉ cho tin nói về cảng | Cho chuyến đi một lý do |

Tài liệu này **không thêm nhân vật có tên nào** và không thêm nghề ngoài 8 nghề đã đăng ký. Các nơi mới chưa được cấp mã `LOC_`. Chỉ cấp sau khi được duyệt, để không phải đổi mã.
