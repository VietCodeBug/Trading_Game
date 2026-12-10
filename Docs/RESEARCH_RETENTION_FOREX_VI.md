# Margin Bay · Điều gì khiến người chơi muốn ngồi lại bàn forex?

Đề xuất thiết kế và playtest, 10/12/2026. Đọc cùng [kế hoạch phiên Rumb ở Phòng 101](PLAN_2026-12-10_FOREX_PHONE_VI.md). Phiên Rumb, tài khoản tập $20 và các kết quả tính dưới đây là thiết kế của sprint. Các mục dưới đây là đề xuất cho đội phát triển.

## Bốn game, bốn quyết định thiết kế

| Game và cơ chế có thể kiểm chứng | Câu hỏi người chơi mang sang lượt sau | Đưa vào Margin Bay | Thứ tự |
|---|---|---|---|
| Football Manager 2022 cho xem diễn biến thế trận và bản đồ chuyền bóng trong Data Hub. | “Trận trượt khỏi tay mình ở phút nào?” | Nhật ký TradeX đặt tin, giá và lần khớp lên cùng một trục thời gian. Ngay dưới kết quả có một dòng giải thích được bằng số. | Đầu tiên. Dùng dữ liệu mà journal đã phải ghi. |
| Mini Metro cho chạy lại Daily Challenge nhiều lần, chỉ tính điểm lần đầu. | “Với đúng bài toán ấy, phương án của mình có tốt hơn không?” | Thêm **Thử đứng ngoài** hoặc **Thử chiều ngược lại** ở cuối phiên tập. Tính từ cùng báo giá đã lưu. Biên lai gốc vẫn mở được để so. | Làm sau khi khớp và phí đã qua QA. |
| Offworld Trading Company cho người chơi nhìn quan hệ cung cầu và đổi cách sản xuất khi giá đầu vào đổi. | “Mình đã đọc đúng nguyên nhân biến động chưa?” | Mỗi sự kiện forex có một chi tiết kiểm chứng được trước quyết định và hai mốc tin. Biến thể đổi độ đáng tin của nguồn hoặc phạm vi chính sách. Cho thế giới phản ứng nhất quán với kịch bản đã chọn. | Viết hai biến thể sau khi một phiên chạy trọn. |
| Hardspace: Shipbreaker gắn nghề tháo tàu với hợp đồng, nâng dụng cụ và trả nợ; chế độ Open Shift cho bỏ đồng hồ đếm ngược của ca. | “Ca hôm nay đáng để mình nhận mức rủi ro nào?” | Khi có ví nghề nghiệp, hiện số tiền cần giữ cho kỳ thuê tới trước lệnh đầu phiên. Cho luyện lại ca đã qua theo nhịp riêng. | Sau bản tập. Phụ thuộc nạp/rút và cân bằng thu nhập. |

Nguồn mô tả tính năng. Tác động đến người chơi Margin Bay là giả thuyết cần kiểm tra bằng bản chơi được. [Football Manager](https://www.footballmanager.com/news/fm22-xbox-edition-features-revealed) · [Mini Metro, bản cập nhật 05/04/2018](https://store.steampowered.com/oldnews/?appgroupname=Mini+Metro&appids=287980&enddate=1577865600&feed=steam_community_announcements&headlines=0) · [Offworld Trading Company](https://offworldtradingcompany.stardock.com/game/gameplay) · [Hardspace: Shipbreaker](https://store.steampowered.com/app/1161580/Hardspace_Shipbreaker/) · [Open Shift](https://store.steampowered.com/news/posts/?appids=1161580&enddate=1596119659&feed=steam_community_announcements)

## Một phiên đáng kể lại

**Trước lệnh.** HypeKid nhắn “Thuế TOÀN BỘ hàng nhập. Tao đọc tới chữ toàn bộ là đủ”. Ảnh cắt dở giữa câu. MarginNews hiển thị nguồn và đường về bản gốc. Trên bàn, phiếu lệnh hiện phí mở và đóng dự kiến ngay trước khi xác nhận. Người mới có thể đọc câu tin và bấm đứng ngoài. Người rành hơn có đủ bid, ask và phí để thử giả thuyết riêng.

**Khi chuyện vỡ lẽ.** Rumb nói nốt “… vào máy bán nước tầng hai”. Dùng đúng hai mốc giá của kế hoạch. HypeKid sửa tên nhóm thành “Đầu tư dài hạn” ngay khi có đính chính. Tin nhắn là phần thưởng gây cười dù IAN có giao dịch hay đi làm. Để giữ giá trị của thông tin, bài gốc và tin đính chính phải lưu cả giờ phát hành lẫn nguồn.

**Sau lệnh.** Ví dụ short 100 EUR ở bid 1,0811 rồi đóng ở ask 1,0804. TradeX ghi “Đúng chiều. Giá đem về 7¢. Hai lần khớp tốn 10¢. Còn 19,97 USD.” Một thao tác cho xem đứng ngoài sẽ giữ nguyên 20 USD. Nếu lượt gốc đã đứng ngoài, cho thử short và xem hai biên lai theo chiều ngược lại. Người chơi luôn có đường đóng journal và kết thúc buổi chơi.

**Lý do mở phiên sau.** Lịch ngày mai trong game ghi “Butin công bố phụ lục năng lượng. Bản dịch lên trước bản ký”. Chỉ hé lộ điểm cần chú ý. Người chơi vừa bị Rumb lừa có thể tự quyết định lần này kiểm tra gì trước khi vào lệnh.

## Ba ca để thử khả năng đọc tin

| Ca và manh mối thấy trước | Quyết định | Kết quả kịch bản và dụng ý |
|---|---|---|
| **Rumb / máy bán nước**. Câu trích bị cắt, chưa có phạm vi đánh thuế. | Vào ngay hoặc giữ tiền. | Đính chính thu hẹp phạm vi. Trong fixture đã duyệt, ngay cả short đúng hướng cũng không bù đủ phí. Dạy người chơi đọc biên lai. |
| **Butin / bản dịch thất lạc chữ “dự kiến”**. Bản dịch từ hội nhóm và ảnh văn bản ký có ngày hiệu lực khác nhau. | Tin bản dịch, chờ chữ ký hoặc bỏ phiên. | Trong ca tập đề xuất, phản ứng đầu dịu đi sau khi ngày áp dụng được sửa. Người đọc kỹ có lý do để đứng ngoài trước đính chính. |
| **Tập Cận Thị / họp báo đổi kính**. Hội nhóm cười nhầm đơn vị trên slide. Phụ lục có chữ ký đã ghi đúng đơn vị từ trước. | Theo lời đoán “lại tin vịt” hoặc kiểm tra phụ lục. | Trong ca tập đề xuất, phát biểu sau xác nhận tin đầu. Cần một ca đi tiếp đủ xa để một vị thế thuận chiều có thể trang trải phí. Người chơi từng thắng nhờ chờ nay phải xét nguồn và chi phí một lần nữa. |

Cả ba là tình huống hư cấu. Trong các ca mới, tác giả chốt dãy bid/ask, giờ công bố, phí và thời điểm được giao dịch trước playtest. Chạy long, short, chờ và bỏ phiên bằng cùng dãy giá. Ghi trước điều người chơi có thể biết ở mỗi mốc. Đợi tin thật sự cần có chi phí cơ hội, chẳng hạn báo giá đầu đã hết hiệu lực khi bản ký xuất hiện. Ca Rumb hiện có chỉ cần ba lựa chọn theo kế hoạch gốc.

## Việc dev có thể lấy thẳng

1. **PR đầu** hoàn tất FX-01 đến FX-05 của sprint rồi thêm một câu tóm tắt lấy từ biên lai thật. Ca đứng ngoài ghi số lệnh và phí bằng 0. QA cả trường hợp stop bị trượt do giá nhảy.
2. **PR kế** cho xem thử lựa chọn khác ngay trong TradeX. Với bản đầu, so lượt gốc với đứng ngoài, hoặc với short đóng đúng mốc đính chính nếu lượt gốc đứng ngoài. Dùng lại hàm tính giá khớp và phí. Đổi lựa chọn hoặc mở lại màn hình nhiều lần phải cho cùng số tiền so sánh và đúng một kết quả gốc trong save.
3. **Sau playtest đầu** dùng cùng bàn, cùng hai app để thêm một ca đi tiếp và một ca đảo chiều. Viết nội dung theo mẫu nguồn / giờ / manh mối / quote / câu đính chính / câu đùa. Ghi ca kế tiếp vào lịch trong game, có thể vào từ save đang chơi.
4. **Khi nối tiền thật của nhân vật** thử hiển thị “còn bao nhiêu sau tiền thuê” ở bàn. Quan sát xem người chơi còn chọn một phiên có thông tin tốt khi việc làm thêm cho thu nhập chắc chắn. Nếu mọi người chỉ đi làm, kiểm lại tỷ lệ lương, tiền thuê, vốn và phí trước khi viết thêm nghề hoặc mở thêm khu.

## Playtest rẻ trước khi mở rộng

Mời 8 người, gồm người từng chơi trading sim và người chủ yếu chơi management sim. Ghi nhóm kinh nghiệm để đọc kết quả. Cho từng người chơi riêng một phiên, đến biên lai thì ngừng hướng dẫn. Đặt **Thử lựa chọn khác**, **Xem ca sau** và **Kết thúc** ở vị trí dễ thấy tương đương nhau. Sau lựa chọn tự nhiên đầu tiên mới hỏi chuyện.

| Quan sát | Mốc quyết định tạm cho đợt 8 người | Nếu hụt mốc |
|---|---|---|
| Có hiểu vì sao đúng hướng vẫn lỗ? | Ít nhất 6/8 giải thích được trường hợp short Rumb khi xem cùng biên lai mẫu, bằng lời của họ. | Sửa cách ghi phí và giá khớp. |
| Có tò mò về quyết định kế tiếp? | Ít nhất 4/8 tự thử một phương án khác hoặc mở ca thứ hai. Ghi riêng từng hành vi và lý do. | Nếu chỉ bấm xem lại, sửa manh mối giới thiệu ca mới. Nếu thoát từ journal, xem đoạn nào làm họ thấy phiên đã hết chuyện. |
| Có muốn quay lại khi đã biết trò đùa? | Mở sẵn một ca chưa chơi vào hôm sau, báo lịch từ đầu và để người chơi tự vào. Ghi số quay lại trên số có thể tham dự và nguồn họ đã kiểm trước lệnh đầu. | Nếu ai cũng đánh cùng một chiều kể cả khi nguồn thay đổi, sửa cấu trúc manh mối trước khi tăng số headline. |

Đây là đợt quan sát định tính quy mô nhỏ. Muốn kết luận về tỷ lệ quay lại cần một bản ổn định, mẫu lớn hơn và so với nhóm chơi phiên gốc cùng điều kiện.