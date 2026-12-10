# Margin Bay · Ai đã nghe tiếng khóa van?

Sơ đồ ý tưởng cho các phiên tin hài. Mục tiêu của bản thử là nghe người chơi kể lại **mình phát hiện chuyện gì và đã xử lý vị thế thế nào**. Dùng MarginNews, nhóm chat, bàn PC và journal hiện có trong thiết kế. [Kế hoạch phiên đầu](PLAN_2026-12-10_FOREX_PHONE_VI.md) · [Nghiên cứu về chơi lại](RESEARCH_RETENTION_FOREX_VI.md) · [Danh mục tình huống và quy tắc thị trường của dự án](https://github.com/VietCodeBug/Trading_Game/blob/64c99b78864ce17be9bd631e869c027609f6a8c4/Docs/V2/18_COMEDY_EVENT_LOGIC_VI.md)

## Sơ đồ tư duy cho người viết

```mermaid
mindmap
  root((Một tuần ở Margin Bay))
    Tin bị cắt
      Rumb đánh thuế hàng nhập
      Đọc nốt tên phòng họp
    Nguồn tự nhân bản
      Ba báo cùng nghe tiếng két
      Lần về một chiếc ghế
    Tin thật bị cười nhầm
      Tập phóng to dấu sao
      So kỳ gốc với kỳ vọng
    Người ta nhớ lời IAN
      HypeKid trích lời hôm qua
      IAN đính chính trong nhóm
```

**Hai game gợi cách viết.** Trong *Not For Broadcast*, người chơi chọn hình ảnh lên sóng và có thể khiến cùng một nhân vật được công chúng nhìn rất khác. Margin Bay cho IAN ngồi ở đầu nhận tin. Writer tạo hai tiêu đề từ cùng một đoạn ghi âm, chừa cho người chơi một dấu vết để lần về bản gốc. Trong *Overboard!*, nhân vật tự hành động và nhớ điều đã chứng kiến. Margin Bay chỉ cần mượn một chi tiết nhỏ đó. Nếu IAN gửi clip, HypeKid có thể trích lời cậu ngày mai. Nếu IAN giữ riêng, HypeKid phải tự nhận câu ấy. [Not For Broadcast](https://store.steampowered.com/app/1147550/Not_For_Broadcast/) · [Overboard!](https://www.inklestudios.com/overboard/)

## Vụ chơi mẫu · Ba báo, một cái ghế

Phát triển từ cảnh Butin và tiếng ghế trong catalogue. Dùng cho giai đoạn mở WTI đã quy hoạch. Với sprint EUR/USD trước mắt, có thể thử thao tác đối chiếu nguồn bằng vụ Rumb. Nội dung dưới đây là kịch bản đề xuất.

| Nhịp | Trên màn hình | Việc IAN làm được |
|---|---|---|
| Trước giờ phát | Lịch hẹn Butin nói về tuyến ống phía bắc. Bảng lưu lượng công khai ghi rõ lần cập nhật kế tiếp. | Đang có vị thế thì cân nhắc giữ hoặc đóng trước tin. Đang làm ca thì đánh dấu lịch trên điện thoại. |
| Tin đầu | Ba tiêu đề xuất hiện. Đài Vịnh viết “Có tiếng kim loại lúc Butin nhắc tới van”. Hai trang sau viết “Đã khóa van”. Cả ba dẫn đúng giây 00:07 của Đài Vịnh. | Chạm tên nguồn để mở clip gốc. Bản chép lời tại 00:08 ghi “Anh cho tôi đổi ghế với”. Ghim mốc 00:07–00:08 vào journal hoặc gửi nhóm. Người chơi nghe kém vẫn đọc được cùng dấu vết. |
| Trước số liệu | HypeKid viết “Ba nguồn độc lập. Một nguồn bên trái màn hình, hai nguồn bên phải”. Bảng lưu lượng vẫn ghi giờ cũ. | Có thể đặt lệnh tại bàn, bảo vệ vị thế đang mở, hoặc chờ số mới. Nhận ra clip yếu chỉ giúp bác bỏ *bằng chứng khóa van*. Tình trạng thật của tuyến ống còn bỏ ngỏ. |
| Công bố | **Lượt thử A:** lưu lượng giữ nguyên, giá trong kịch bản rút lại nhịp đầu. **Lượt thử B:** báo cáo xác nhận giảm lưu lượng do bảo trì đã lên lịch, giá trong kịch bản tiếp diễn. Cả hai đều lộ chiếc ghế. Ở B, lịch bảo trì đã công khai từ trước trong bài gốc. | Mở journal xem mình đã biết gì vào lúc quyết định. Người chờ số liệu giao dịch ở báo giá hiện tại. Một người khám phá đúng trò đùa vẫn có thể đọc sai diễn biến thị trường. |
| Hôm sau | Nếu IAN gửi cả clip, HypeKid nhờ “Lần tới gửi luôn cái ghế, tao phỏng vấn độc quyền”. Nếu IAN chỉ chuyển tiêu đề và sau đó đính chính, nhóm ghim cả hai bài. Nếu IAN im lặng, đài tự phát lời sửa. | Thấy hậu quả của đúng thứ mình đã chia sẻ. Có thể mở lại bản ghi cũ từ tin nhắn, kể cả khi số lệnh trong phiên bằng 0. |

```mermaid
flowchart TD
  A["Ba báo đăng tin khóa van"] --> B["Mở clip gốc"]
  A --> C["Theo dõi bảng lưu lượng"]
  B --> D["Phát hiện tiếng ghế"]
  D --> E{"Gửi gì cho nhóm?"}
  E --> F["Gửi đoạn có ngữ cảnh"]
  E --> G["Giữ phát hiện trong journal"]
  C --> H["Số liệu đến đúng lịch"]
  D --> H
  H --> I["Xem lại giá và quyết định"]
  F --> J["Hôm sau nhóm nhắc lời IAN"]
  G --> K["Hôm sau đài tự đính chính"]
```

Sơ đồ minh họa hai lựa chọn sau khi mở clip. Nhánh chuyển tiếp tiêu đề ngay từ đầu dùng hai bản tin đã có và lưu một cờ đính chính riêng. Trong mọi nhánh, giá đi theo lịch phiên và biến thể chọn lúc khởi tạo. Một lời nhắn của IAN chỉ thay đổi những gì người trong nhóm biết.

## Ba cảnh khác để cả tuần có nhịp riêng

| Cảnh | Chi tiết để người chơi tự phát hiện | Quyết định và câu kết |
|---|---|---|
| **Rumb thu thuế tầng hai** · mở màn, EUR/USD | Ảnh crop của HypeKid để sót dòng “Ban quản lý căn tin” dưới bục. Manh mối khiến phạm vi phát biểu đáng nghi, chưa đủ để biết nguyên văn. | Đọc tiếp, chờ hoặc giao dịch tại bàn. Khi văn bản ra, nhóm nhận ảnh máy bán nước treo tờ “Chỉ nhận tiền lẻ. Xin đừng short chúng tôi”. Dùng nguyên báo giá và phí của sprint. |
| **Tập Cận Thị và dấu sao cỡ 72** · khi đã có XAU | Trên slide: “Mua gấp đôi*”. Cả phòng xin phóng to số mua. Ông phóng to dấu * đến kín màn hình. Phụ lục cho biết kỳ gốc 4 hay 6 lô, dự báo công khai là 8. | Người chơi so 8 với 8 hoặc 12 với 8 trước khi quyết định. Một phát biểu hoàn toàn đúng vẫn có thể chẳng đem lại thông tin mới. Bản tin tối phải dùng hai trang để in vừa dấu sao. |
| **HypeKid khoe tháng nào cũng xanh** · cảnh ngắn giữa hai phiên, dùng journal | Cậu đăng ảnh “12 tháng toàn thắng”. Góc trên còn dòng “đơn vị hiển thị: số lệnh đã đóng”. Mở chú giải cho thấy màu xanh đếm hoạt động. Lãi/lỗ nằm ở tab bên cạnh. | IAN có thể hỏi xin tab bên cạnh, gửi chú giải hoặc bỏ qua. Nếu bị hỏi, hôm sau HypeKid đổi tên album thành “12 tháng đều có mặt”. Cho người chơi mở biên lai của chính mình từ cùng màn hình để xem kết quả sau phí. |

## Phạm vi cho bản thử

- **Dựng trước:** vụ Rumb trong Phòng 101, một mẩu ảnh có thể phóng to hoặc đọc mô tả, một thao tác gửi nguồn có ngữ cảnh, hai câu trả lời hôm sau. Tái sử dụng phiên và journal đã quy hoạch. Có thể dùng chữ và ảnh tĩnh cho toàn bộ vụ.
- **Gắn vào dữ liệu sự kiện:** mỗi mẩu tin lưu ID nguồn gốc, thời điểm công bố và trích đoạn. Lưu lựa chọn chia sẻ kèm ID mẩu tin. Khi qua ngày, nhóm chỉ được nhắc nội dung IAN thực sự gửi. Tải save hai lần chỉ sinh một tin nhắn tiếp nối.
- **Đặt giới hạn cho nhịp hài:** đọc một nguồn là đủ để quay về bàn. Mẩu đùa dài nằm trong lịch sử tin cho người thích đọc. Đừng bật hội thoại che nút đóng lệnh. Không cộng tiền cho thao tác lục từng bài.
- **Thử với người chơi:** cho một nhóm nhỏ chơi Rumb mà không nhắc họ kiểm nguồn. Sau phiên hỏi riêng “Chi tiết nào làm bạn đổi ý?” và “Nếu im lặng trong nhóm, mai có gì khác?”. Hôm sau đưa ca có tin thật và nguồn đáng tin. Nếu người chơi nhận ra chuyện cười nhưng chọn đánh ngược mọi headline, cần sửa manh mối hoặc tương quan giữa hai vụ. Nếu người đứng ngoài vẫn kể được mình phát hiện gì và muốn xem nhóm phản ứng, phần ngoài P/L đã có giá trị để phát triển tiếp.