# Kế hoạch tối thứ Năm 10/12/2026 · Một phiên EUR/USD ở Phòng 101

**Bản giao cuối tối:** mở scene District A, dùng điện thoại đọc lịch, ngồi bàn PC chọn long, short hoặc đứng ngoài, rời máy trước khi Rumb nói hết câu rồi xem lại kết quả. Nhật ký phải giải thích được từng cent. Một người có thể demo toàn bộ hành trình ngay trong game.

**Điểm xuất phát:** nhánh `forexnew` lấy từ Godot 4.7.2, `dev/ian-3d@096001b`. Điện thoại đã có sáu app. TradeX có ba mã, đang mua/bán từng đơn vị bằng tiền ví và làm tròn giá ra USD nguyên. MarginNews đang dựng thẻ bài tĩnh, giường đẩy giờ game thêm 45 phút. Có sẵn bàn PC, thông báo và giao diện nến để tái sử dụng. [TradeX](../game/ui/gta_hud.gd) · [Tương tác phòng](../game/city/district_a_world.gd) · [QA District A](QA_DISTRICT_A.md).

## Điện thoại nên làm được gì?

| Khi người chơi nghĩ… | Dùng chỗ đã có | Việc trong tối nay |
|---|---|---|
| “Có nên về bàn máy ngay không?” | **MarginNews** | Một thẻ EUR/USD hiện giờ hẹn, nguồn, headline và văn bản đính chính. Đọc muộn vẫn thấy giờ gốc. |
| “Lệnh mình vừa khớp ở đâu?” | **TradeX** | Một mục EUR/USD để xem cùng báo giá với PC và mở nhật ký. Bàn Phòng 101 là chỗ gửi lệnh forex cho lát cắt này. |
| “HypeKid lại khoe gì đấy?” | **Tin nhắn** | Phần vui nếu còn giờ: một tin có thể bỏ qua, “Em có toàn văn rồi”, kèm ảnh cắt mất nửa dưới. Bấm dẫn đến nguồn gốc trong MarginNews. Đọc, bỏ qua hay tắt thông báo đều nhận cùng đường giá. |
| “Mai muốn thêm tính năng điện thoại thì duyệt sao?” | Ưu tiên mở rộng app đang có | Lịch phiên và cảnh báo mức giá đáng xếp tiếp vì giúp quyết định lúc nào xem chart. Tạm gác app mạng xã hội riêng, điểm thưởng xem tin và chuỗi nhiệm vụ giao đồ mới. |

## Lịch triển khai đề xuất · 4 giờ cho một dev

| Khoảng thời gian | Nhiệm vụ và điểm chạm trong code | Xong khi |
|---|---|---|
| **00:00–00:45 · Đồng hồ + sự kiện** | Tạo trạng thái phiên EUR/USD dùng chung cho bàn, điện thoại và journal. Một timeline Rumb có session ID, số thứ tự quote và ID cho từng mốc tin. Lấy phút tuyệt đối từ ngày + giờ của IAN. Duyệt mọi mốc vượt qua theo thứ tự khi đồng hồ nhảy. [Đồng hồ nhân vật](../game/rig_test/rig_player.gd) | Phiên vẫn chạy khi điện thoại đóng. Pause giữ nguyên giờ và quote. Ngủ 45 phút đi qua cả hai mốc đúng một lần. |
| **00:45–01:55 · Phiếu lệnh tại PC** | Tại bàn Phòng 101 mở phiên tập, tài khoản demo $20, một vị thế 100 EUR, long/short, stop tùy chọn, đóng tay. Tách tài khoản demo khỏi ví sinh hoạt và các mã đang chạy. Lưu giá dưới dạng số nguyên đơn vị 0,0001; tiền theo cent. Chart đọc đúng quote dùng để khớp. | Long vào ask/ra bid, short vào bid/ra ask. Kiểm ký quỹ trước khi nhận lệnh. Hủy phiếu không thu phí. Người chơi có thể rời ghế với stop đang hoạt động. |
| **01:55–02:40 · Hai màn hình kể cùng một chuyện** | Nối MarginNews và TradeX với cùng phiên. Thẻ tin có nguồn và giờ. Journal ghi thời điểm, chiều lệnh, giá vào, giá thoát, lý do khớp, phí, P/L ròng. Thêm đường đọc lại cả hai tin cho người đứng ngoài. | Từ điện thoại mở được bài gốc và thấy stop đã khớp khi IAN ở ngoài phòng. Mở ứng dụng lần hai không phát lại tin hoặc khớp lại lệnh. |
| **02:40–03:15 · Tiếp tục phiên sau khi thoát** | Lưu riêng phiên tập sau một bước mô phỏng hoàn tất: phiên bản save, ID/cursor, ngày–phút phiên, báo giá cuối, vị thế, stop, số dư, tin và fill đã ghi. Khôi phục mốc giờ nhất quán khi tải. Dùng ID ổn định để chống cộng/trừ tiền hai lần. | Thoát sau headline rồi mở lại: cùng vị thế và stop. Thoát sau đính chính rồi tải hai lần: chỉ một fill thoát và hai phí. |
| **03:15–04:00 · QA + demo** | Chạy ba lượt độc lập dưới đây và bài hồi quy District A. Chụp một màn hình nhật ký của lượt short; ghi PASS/FAIL thật cùng commit build. | Một dev khác nhìn biên lai giải thích được vì sao short đúng hướng vẫn lỗ $0,03. |

### Kịch bản chạy được ngay từ save mới

Đồng hồ District A bắt đầu khoảng 16:30. Khi IAN chọn **Bắt đầu phiên tập** tại bàn, lấy thời điểm đó làm T0 thay vì bắt chờ tới chiều hôm sau. Thông báo lịch xuất hiện ngay. Đề xuất headline ở T+5 phút game, đính chính ở T+35. Nút tiếp tục/đọc lại mở đúng phiên đang dở. Chỉ một thao tác **Chơi lại phiên tập** có chủ ý mới tạo lượt mới. Trong test dùng bước nhảy đồng hồ để tái hiện chính xác.

1. Tới headline, Rumb tuyên bố đánh thuế “toàn bộ hàng nhập…”. Giá EUR/USD ở fixture là **1,0811 bid / 1,0813 ask**. Người chơi có thời gian xem nguồn, chọn lệnh hoặc đi. Giữ quote của fixture tới mốc sau để cùng input luôn ra cùng kết quả.
2. Ở mốc đính chính, văn bản chỉ rõ “…vào máy bán nước tầng hai”. Quote kế là **1,0802 bid / 1,0804 ask**. Người đang ở bưu cục cũng nhận cùng mốc. Stop long 1,0806 gặp gap thì khớp ở bid 1,0802.
3. Mở journal trên điện thoại. Người đứng ngoài thấy hai mốc tin, 0 lệnh, 0 phí. Người vừa trade có đủ giá và phí đối chiếu. [Kịch bản và fixture chuẩn của dự án](https://github.com/VietCodeBug/Trading_Game/blob/64c99b78864ce17be9bd631e869c027609f6a8c4/Docs/V2/18_COMEDY_EVENT_LOGIC_VI.md).

### Bảng nghiệm thu FX

Mỗi lượt khởi tạo độc lập $20 demo, phí $0,05/fill, leverage tối đa 10×, hệ số hợp đồng 1. Ví sinh hoạt giữ nguyên ở cả ba lượt.

| Ca | Thao tác | Kết quả bắt buộc |
|---|---|---|
| FX-01 | Long 100 @ 1,0813, stop 1,0806, rời bàn trước đính chính | Thoát @ 1,0802; lỗ giá $0,11, tổng phí $0,10, còn **$19,79**. |
| FX-02 | Short 100 @ 1,0811, sau đính chính đóng @ 1,0804 | Lãi giá $0,07, tổng phí $0,10, còn **$19,97**. |
| FX-03 | Hủy phiếu hoặc bỏ phiên có tin | **$20,00**, không có fill. Quote và tin trùng hai lượt trên. |
| FX-04 | So lượt ngồi bàn với lượt ngủ 45 phút có cùng stop; mở map/pause trước mốc tin | Ngủ đi qua các mốc và cho cùng kết quả FX-01. Pause đứng yên, tiếp tục phát đúng một lần. |
| FX-05 | Save/load giữa hai tin, rồi load lại sau khi đã khớp | Giá, giờ, trạng thái và số dư nối tiếp đúng, không nhân đôi biên lai. |

**Hồi quy:** import project bằng Godot 4.7.2 rồi chạy `godot --headless --path . --fixed-fps 60 --script res://tests/district_a_qa.gd`. Mốc trước sprint là 21/21, gồm DA-08/09 cho TradeX hiện hữu và DA-16 cho pause. Ghi kết quả FX riêng; các bài cũ chỉ kiểm vòng mua/bán cũ. Chạy tay một lượt bằng phím từ scene chính để phát hiện cửa sổ che nút xác nhận hoặc mất điều khiển lúc đứng dậy.

**Nếu chậm lịch:** bỏ SMS, hình minh họa và hiệu ứng trước. Giữ quote, khớp lệnh, hai mốc tin và biên lai. Nếu save/load còn lỗi, bàn giao là *demo một phiên*, ghi FX-05 chưa đạt. Mốc tiếp theo sau khi fixture qua là nạp/rút với ví thật, dùng lương và tiền thuê trong cùng sổ giao dịch, rồi mới thêm cảnh báo giá hoặc bản tin thứ hai.

**Commit cuối buổi của dev:** liệt kê phần chạy được, các mã FX đã đạt, phần dở dang và cách vào demo. Commit chứa tài liệu này chỉ giao việc cho tối 10/12.
