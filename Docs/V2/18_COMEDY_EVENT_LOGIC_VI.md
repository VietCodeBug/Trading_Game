# Logic sự kiện hài · Hợp đồng giữa narrative, gameplay và QA

**Trạng thái: designed.** Điểm bắt đầu cho dev là **EVT_REVERSAL / Rumb / EUR/USD**. Chỉ mở rộng nội dung sau khi lượt long, short, đứng ngoài và tải lại cho kết quả giải thích được. [Mục tiêu gameplay](17_FOREX_CORE_VI.md) · [Danh mục EVT và scope](04_EVENT_CATALOG.md) · [Phản ứng NPC](11_NPC_CHARACTER_REACTIONS.md).

## 1. Ai được quyết định điều gì?

| Thành phần | Đọc | Phát hoặc ghi |
|---|---|---|
| GameClock | Tăng thời gian theo chơi, ngủ, pause | Tick mô phỏng. Khi ngủ vẫn duyệt các mốc đã vượt qua đúng thứ tự. |
| EventDirector | Lịch, release, seed đã chọn, cooldown và độ ưu tiên | Lập lịch nguồn tin và các nhịp thoại. Với sự kiện phản ứng, đọc các fact đã công bố như cảnh báo margin hoặc hành động khoe ảnh. |
| MarketEngine | Lịch thị trường cố định, biến thể kịch bản, trạng thái bộ sinh giá | Một quote bid/ask có số thứ tự cho mỗi mã ở tick. Chart, lịch sử và broker dùng cùng quote. |
| TradingAccount và EconomyLedger | Lệnh do người chơi xác nhận, quote, phí, ký quỹ | Kiểm tra, trả lý do từ chối, khớp, ghi P/L và giao dịch tiền đúng một lần. JobSystem và Housing chỉ gửi giao dịch công việc/nhà ở thuộc phạm vi của mình. |
| UI, nhật ký và NPC | Tin được phép công bố, fill đã ghi, bằng chứng NPC thực sự được biết | Hiện thoại, phụ đề, biên lai và lựa chọn. Đọc một dòng thoại có thể đánh dấu đã xem. Mọi thay đổi vị thế phải đi qua broker. |

```mermaid
sequenceDiagram
    participant C as GameClock
    participant E as EventDirector
    participant M as MarketEngine
    participant B as TradingAccount
    participant J as Nhật ký và UI
    C->>E: Đến tick đã hẹn
    E->>J: Công bố tin đến hạn với ID ổn định
    C->>M: Chạy tick cùng kịch bản đã chốt
    M->>B: Quote có số thứ tự
    M->>J: Cùng quote để vẽ nến
    B->>B: Xử lý lệnh bảo vệ và ký quỹ
    opt Có khớp hoặc cảnh báo
        B->>J: Fill, phí hoặc lý do cảnh báo
    end
    opt Người chơi xác nhận sau khi thấy quote
        J->>B: Lệnh và ID yêu cầu
        B-->>J: Kết quả theo quote còn hợp lệ
    end
```

**Thứ tự đề xuất khi trùng tick.** Công bố tin và quote trong cùng bước mô phỏng; UI cho tương tác sau khi bước hoàn tất. Kiểm tra SL/TP đang hoạt động theo giá thoát của từng phía, tái tính equity/margin, sau đó mới xét thanh lý phần vị thế còn lại. Một vị thế đã đóng chỉ có một fill thoát. Nếu người chơi vừa bấm đóng một vị thế đã bị stop, trả trạng thái đã đóng kèm fill cũ. Nếu lệnh thị trường đến sau quote cũ, broker dùng quote thực thi hiện hành và ghi số thứ tự vào biên lai. Không khớp theo giá của bản tin. Luật phí, leverage và ngưỡng theo [03](03_SYSTEMS_BALANCE.md).

## 2. Sự kiện có hai dòng thời gian

Thị trường tiếp tục từ tin đầu tới kết phiên dù IAN đang ở A, rửa đĩa hay ngủ. Phần trình diễn có thể chờ khi người chơi đang xác nhận lệnh. Nếu trễ tới lúc câu đùa mất ngữ cảnh, chỉ lưu bản tin có giờ gốc. Sự kiện ưu tiên nhiệm vụ, cùng giới hạn một major/một minor và cooldown mặc định theo [04](04_EVENT_CATALOG.md). Slot diễn xuất bận không được dời tick thị trường.

```mermaid
stateDiagram-v2
    [*] --> Active
    state Active {
        [*] --> Scheduled
        Scheduled --> Headline: Đến giờ công bố
        Headline --> Resolved: Đến giờ xác nhận
        Resolved --> Archived: Đã lưu các mốc
        Archived --> [*]
        --
        [*] --> Waiting
        Waiting --> Pending: Có cue từ headline
        Pending --> Shown: UI rảnh và đủ bằng chứng
        Pending --> JournalOnly: Hết nhịp hoặc vắng mặt
        Shown --> [*]
        JournalOnly --> [*]
    }
    Active --> [*]: Hai luồng hoàn tất
```

Hai vùng song song lần lượt giữ tiến độ công bố và tiến độ trình diễn. Dev có thể hiện thực bằng hai trường `market_phase` và `cue_state` riêng trên instance. Cooldown áp cho lần tái diễn, không chặn một bản đính chính thuộc instance đang chạy.

## 3. Dữ liệu mẫu cho writer

Ví dụ dưới đây là cấu hình đề xuất. Thời gian dùng giờ game, mã lời thoại tra bảng bản địa hóa, hai biến thể được chọn trước lúc vào phiên. QA có thể ép biến thể. Trong build tiếng Anh, writer dịch theo line ID, giữ thứ tự nguồn.

```json
{
  "event_id": "EVT_REVERSAL",
  "variant_id": "rumb_vending",
  "release": "V1",
  "instrument": "EUR/USD",
  "clock_basis": "game_local",
  "market_profile": "eurusd_rumb_retrace",
  "beats": [
    {"at": "14:00", "source": "calendar", "line_id": "NEWS_RUMB_CAL", "kind": "schedule"},
    {"at": "14:30", "source": "live_feed", "line_id": "NEWS_RUMB_TAX", "kind": "headline"},
    {"at": "14:40", "source": "signed_text", "line_id": "NEWS_RUMB_SCOPE", "kind": "clarification", "parent": "NEWS_RUMB_TAX"}
  ],
  "decisions": ["inspect_source", "open_order_ticket", "wait", "leave_terminal"],
  "resolve": "clarification_published",
  "presentation_fallback": "journal_only"
}
```

Ví dụ lời đọc đầu: “Từ thứ Hai, chúng tôi đánh thuế toàn bộ hàng nhập…” Bản văn cuối ghi “…vào máy bán nước tầng hai.” Biến thể xác nhận diện rộng dùng ID văn bản và profile khác. Tên Rumb, Butin, Tập Cận Thị là nhân vật hư cấu trên sóng; lời phát biểu và giá đều do game tạo.

## 4. Sáu cảnh, sáu tình huống để chơi

| Cảnh / chủ sự kiện | Trigger, manh mối và nhịp hài | Quyết định / hậu quả | Khi bỏ qua hoặc phát lại |
|---|---|---|---|
| **Rumb và máy bán nước** · EVT_REVERSAL, V1 | Lịch EUR/USD đã khóa. Loa rè ngay sau chữ “hàng nhập”. Ảnh HypeKid có dấu diễn tập hôm qua; nó chỉ chứng minh ảnh cũ. | Long, short, gắn stop, chờ văn bản hay đi làm. Seed A thu hẹp phạm vi, seed B xác nhận. Kết quả thật đến từ quote và vị thế. | Tin tự ghi đủ. Bản đính chính liên kết bản đầu, mỗi beat một lần. |
| **Quạt máy cũng có quan điểm** · EVT_PC_FAN, V1 | Quạt cũ kêu đúng lúc MC hỏi “Thị trường phản ứng thế nào?”. HypeKid nếu đang nghe cạnh IAN: “Nghe như lực bán.” Trên màn hình có cảnh báo nhiệt thật của thiết bị. | Xem tình trạng, dời sửa hoặc rời bàn. Nếu máy tắt, SL/TP vẫn hoạt động. Âm thanh quạt cho biết trạng thái PC, không dự đoán giá. | NPC vắng thì chỉ có quạt và cảnh báo chữ. Rời cảnh trả quyền điều khiển ngay. |
| **Ảnh chụp đã giàu** · EVT_SCREENSHOT, V2 | Lãi nổi vượt ngưỡng catalogue. IAN tự chụp ảnh. Chỉ khi tự đưa ảnh cho Ledger mới phát câu “Cậu muốn tôi in luôn mặt sau làm biên lai à?” | Giữ ảnh riêng, khoe, chốt hoặc giữ lệnh. Chụp/khoe lưu bằng chứng, tiền thuê chỉ được trả từ ví. | Không khoe thì Ledger chỉ hỏi hóa đơn. Xem lại ảnh cũ vẫn hiển thị giờ chụp. |
| **Butin khóa van** · biến thể phiên biến động EVT_STOP_WHIP, V2, WTI | Bản tin hứa quay cảnh van đóng; tiếng két lại phát ra từ ghế phóng viên. Biển tuyến và bảng lưu lượng ghi được thời điểm riêng. | Đặt stop trước tin, đóng bớt nếu khả dụng hoặc chờ lưu lượng. Có seed quét qua stop rồi quay lại; seed khác duy trì biến động. Chỉ dùng giá đến theo tick. | Đi làm vẫn nhận nhắc trong lịch sử. Biến thể thuộc event có sẵn, không tăng số slot V2. |
| **Tập Cận Thị in đậm dấu sao** · kịch bản so nguồn Q_012, V2, XAU | “Mua gấp đôi.” Phụ lục ghi kỳ gốc 4 hoặc 6 lô, kỳ vọng công khai là 8. Ông yêu cầu phóng to… chính dấu hoa thị. | Người chơi tự so mức 8 hoặc 12 với kỳ vọng, chỉnh cỡ lệnh hoặc đứng ngoài. Hoàn thành bước so nguồn khi mở đủ hai nguồn rồi xem nhật ký. | Dùng tiến trình quest. Chỉ chạy một kịch bản phiên cùng lúc. Người chơi vẫn có thể xem lại và hoàn thành sau giờ phát. |
| **Ngón tay thừa một số 0** · EVT_FAT_FINGER, V2 | Người chơi tự nhập khối lượng lớn. Phiếu hỏi lại hiển thị rõ số lượng, hướng, ký quỹ và phí. IAN kéo ghế sát màn hình chỉ để đếm số 0. | Sửa, hủy hoặc xác nhận. Broker kiểm lại margin theo quote lúc gửi; nếu thiếu tiền thì giải thích và giữ nội dung phiếu để sửa. | Hủy trả về chart, phí bằng 0. Gửi hai lần cùng request ID trả cùng một kết quả. |

## 5. Một ví dụ QA tính ra được bằng tay

Tài khoản đầu $20, ví $31. Seed thử EUR/USD, 100 EUR, multiplier 1, spread 2 pip, phí $0,05 mỗi fill, không qua đêm. Ở 14:30, mid 1,0812 ⇒ bid 1,0811 / ask 1,0813. Ở 14:40, tick kế tiếp có mid 1,0803 ⇒ bid 1,0802 / ask 1,0804. Dùng đúng hai quote này cho từng lượt độc lập.

| Lượt | Kết quả cần khớp với journal |
|---|---|
| Long tại ask 1,0813; đặt SL 1,0806 rồi rời bàn | Tick sau bid 1,0802 vượt qua stop. Khớp 1,0802, lỗ giá $0,11; cộng hai phí, balance $19,79. Ví $31. |
| Short tại bid 1,0811; đóng tại ask 1,0804 | Lãi giá $0,07, phí $0,10, balance $19,97. Đoán đúng chiều vẫn lỗ ròng $0,03. |
| Đứng ngoài hoặc hủy phiếu | Ví $31, balance $20, không fill và không phí; hai mốc tin và chuỗi quote vẫn giống hai lượt trên. |

## 6. Save, ưu tiên và kiểm thử tích hợp

Tạo instance ID ổn định theo lịch và phiên. Save sau ranh giới tick nhất quán: version, giờ/tick, seed và phiên bản bộ sinh, variant, chỉ số quote/lịch sử cần thiết, các beat đã công bố, cue đang chờ/đã phát, nguồn đã đọc, trạng thái lệnh + stop, ID fill/giao dịch sổ cái và bằng chứng NPC. Khôi phục cùng snapshot trước khi chạy tick kế. Save cũ thiếu trường cue dùng mặc định phù hợp với các beat đã ghi để khỏi phát lại tiền/tin. Lỗi ghi giữ bản trước theo cơ chế snapshot tạm và thay nguyên khối.

| Ca kiểm thử | Kỳ vọng quan sát được |
|---|---|
| Tắt toàn bộ thoại, đi ra khỏi terminal hoặc ngủ qua 14:40 | Quote, fill và phí giống lượt ngồi xem cùng seed và cùng lệnh; nội dung đến muộn nằm trong lịch sử. |
| Pause ở 14:30 | GameClock, quote và cooldown cùng dừng. Resume chỉ xử lý những tick đến hạn. |
| Save sau headline, tải hai lần trước đính chính; tải thêm sau stop | Một văn bản ký, một fill thoát, tổng hai phí. Dòng đùa đã phát giữ seen flag. |
| Lệnh xác nhận trùng tick margin warning + NPC nói | Broker xử lý trước; cảnh báo rủi ro còn đọc được, NPC chờ hoặc bỏ nhịp. Giao diện không chiếm input xác nhận. |
| Tài khoản thấp, người chơi vẫn muốn coi tin | Giữ quyền đọc, đứng ngoài và xem nhật ký. Chỉ từ chối giao dịch thiếu ký quỹ; ca việc phục hồi và demo theo campaign. |
| Cùng ngày lần lượt chạy seed phạm vi nhỏ và diện rộng | Hai timeline/line ID cuối khác nhau theo variant; đổi phe long/short không đổi variant. |
| Writer đặt beat đính chính trước headline, thiếu parent/line key, hoặc khai WTI ở V1 | Validator báo ID và lý do khi nạp nội dung; loại bản ghi lỗi trước playtest. |

**Thứ tự bàn giao.** Gameplay dựng quote fixture và ba lượt tính tay trước. Narrative gắn ba beat Rumb bằng line ID. UI đặt nguồn và dấu fill cùng trục giờ; gắn nút quay về công việc. QA chạy lại với sleep, pause, restore và NPC vắng mặt. Khi dev có thể giải thích từng cent bằng một lần mở journal, mới cân nhắc thêm biến thể tiếp theo.
