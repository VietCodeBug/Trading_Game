# Margin Bay · Thiết kế một phiên forex

**Trạng thái: designed.** Đọc trang này để hiểu người chơi làm gì và vì sao. Đọc [đặc tả sự kiện](18_COMEDY_EVENT_LOGIC_VI.md) để dựng và kiểm thử. [Luật tiền và khớp lệnh](03_SYSTEMS_BALANCE.md) là chuẩn tính toán. [Prototype Cái nắp hộp](../../Prototype/MarginBay-CaiNapHop.html) minh họa một buổi rời bàn máy có lệnh mở; các sơ đồ dưới đây mô tả thiết kế cho build.

## Lời hứa với người chơi

Bạn là trader nhỏ lẻ ở Margin Bay. Giá vừa nhảy sau nửa câu phát biểu. Bạn có đủ thông tin để vào lệnh chưa? Nếu sai, tài khoản mất bao nhiêu? Nếu sắp phải đi làm, lệnh sẽ ra sao khi bạn vắng mặt? **Trò chơi nằm ở ba quyết định đó.** Một người chọn đứng ngoài vẫn có thể chơi một phiên hay: họ thấy spread, đọc được mẩu tin thiếu, giữ vốn và cuối phiên tự kiểm lại nhận định.

```mermaid
mindmap
  root((Một phiên forex))
    Chuẩn bị
      Lịch công bố
      Vốn khả dụng
      Giờ phải rời bàn
    Ra quyết định
      Long hoặc short
      Khối lượng và stop
      Chờ hoặc bỏ phiên
    Thị trường phản hồi
      Giá bid và ask
      Khớp lệnh và phí
      Tin xác nhận đến sau
    Sau phiên
      So tin với thời điểm khớp
      Rút tiền hoặc giữ vốn
      Chọn kế hoạch ngày mai
```

## Một phiên từ phía người cầm chuột

| Nhịp | Người chơi thấy và làm gì | Phản hồi phải nhìn được |
|---|---|---|
| Trước tin | Terminal ở A hiện EUR/USD, giờ Rumb họp báo, tiền khả dụng. Ca của Al có giờ bắt đầu và kết thúc. Chọn mức vốn có thể dùng khi tiền thuê sắp đến hạn. | Ví và tài khoản ở hai dòng riêng. Phiếu lệnh hiện bên giá sẽ khớp, khối lượng, phí, ký quỹ và stop đã chọn. |
| Headline | Rumb nói nửa câu. HypeKid đăng ảnh cắt. Người chơi mở bản gốc, theo dõi spread, vào long/short hoặc tiếp tục đợi. | Bản tin có nguồn và giờ. Mở ảnh là thao tác đọc; xác nhận trên phiếu mới gửi lệnh. |
| Rời bàn | Ca sắp bắt đầu. Có thể giữ nguyên vị thế, đặt bảo vệ, đóng bớt theo khả năng của hệ thống hoặc đóng hết rồi đi. | Lệnh đã được chấp nhận có trạng thái rõ. Khi IAN sang khu khác, thị trường vẫn tiêu thụ cùng chuỗi tick. |
| Tin đầy đủ | Phạm vi thuế chỉ là máy bán nước ở tầng hai. Giá có thể đảo ở kịch bản này. Một kịch bản khác xác nhận dự thảo lớn, đà giá có thể tiếp tục. | Ai đã đứng ngoài thấy cùng một chart. Ai bị stop thấy giá yêu cầu và giá khớp thực tế. |
| Sau phiên | Tại A hoặc khi gặp Chartwell ở B, đối chiếu dấu tin với dấu lệnh. Người đi làm có phiếu công; người vừa đóng lệnh cân nhắc rút tiền. | Nhật ký xếp tin → quyết định → khớp → phí → số dư theo giờ. Người chơi có thể giải thích vì sao đoán đúng hướng mà vẫn lỗ. |

```mermaid
flowchart TD
  L["Đọc lịch, vốn và giờ ca"] --> D{"Nhận định đủ rõ?"}
  D -->|Chưa| W["Chờ nguồn hoặc bỏ phiên"]
  D -->|Đủ| O["Chọn phía, cỡ lệnh và rủi ro"]
  O --> V{"Broker chấp nhận?"}
  V -->|Thiếu ký quỹ| R["Xem lý do, chỉnh hoặc hủy"]
  R --> D
  V -->|Có| P["Quản lý vị thế tại bàn hoặc rời đi"]
  P --> F["Khớp thoát, hoặc đánh giá lệnh đang mở"]
  W --> J["Xem lại tin và quyết định"]
  F --> J
  J --> N["Chọn giữ vốn, rút tiền hoặc kiếm vốn"]
```

## Đề xuất nào xứng đáng chiếm thời gian dev?

| Yêu cầu backlog | Quyết định sản xuất | Lý do và dấu hiệu cần sửa |
|---|---|---|
| Kế hoạch trước phiên, long/short, cỡ lệnh, spread, SL/TP, margin và nhật ký khớp | Ưu tiên cao nhất cho lát cắt sau tutorial | Thiếu một mắt xích là dev khó giải thích người chơi vừa mất tiền ở đâu. Dựng đến lúc cùng một seed có thể kể lại cả lượt trade và lượt đứng ngoài. |
| Ca làm, tiền nhà, ăn ngủ | Giữ theo campaign, dùng làm hạn chót, chi phí cơ hội và đường quay lại khi mất vốn | Trước khi nhận ca, so được giờ về với phiên. Từ thu nhập thật biết còn thiếu bao nhiêu tiền thuê. Bỏ bước phụ nếu nó chỉ tăng số lần bấm. |
| A–D, thiết bị và nhà mới | Giữ các khác biệt về thời gian tới máy, khả năng xem biểu đồ, chi phí cố định | Cảng C chỉ mở theo release. Ở V1/V2 dùng sân Al đúng phạm vi. Nâng máy hoặc đổi nhà thay đổi cách quản lý phiên; chuỗi giá cùng seed giữ nguyên. [Atlas](16_MARGIN_BAY_DISTRICTS_VI.md). |
| Minigame mới như mở nhà hàng, trồng nguyên liệu hoặc quản lý tồn kho của Mina | Gác khỏi backlog trading | Cả ba cần vòng tiến triển riêng. Nếu chỉ muốn IAN kiếm vốn, một ca có sẵn đã giải quyết được. |
| Săn đủ tin bằng cách chạy khắp thành phố | Đưa nguồn chính lên lịch/điện thoại và lưu lịch sử | Người rành phố tiết kiệm thời gian và gặp NPC; người bỏ lỡ một cuộc hẹn vẫn đọc được dữ liệu công khai. |

**Nhịp campaign.** Q_006 dạy một lệnh nhỏ hoặc demo. EVT_REVERSAL cho thử lại với tiền và lệnh bảo vệ. Q_012 ở V2 kiểm tra khả năng so nguồn trong một phiên có thể bỏ qua. Q_023 ở V3 yêu cầu xem lại quyết định. Đặt EUR/USD làm cặp dùng cho tutorial và kiểm thử bắt buộc. XAU, WTI và crypto theo các mốc đã có. Các đường kết thúc và quyền chọn đi làm cả ngày vẫn theo [campaign](02_CAMPAIGN_GAMEPLAY.md).

## Ba game tham khảo và quyết định rút ra

Nghiên cứu từ mô tả chính thức của nhà phát triển/nhà phát hành. Phần áp dụng là lựa chọn thiết kế cho Margin Bay.

| Game | Cơ chế quan sát được | Áp dụng và phần bỏ qua |
|---|---|---|
| The Invisible Hand | Công việc môi giới gắn tin tức, hoa hồng, chỉ tiêu lãi và cạnh tranh đồng nghiệp với châm biếm văn phòng. [Nguồn](https://store.steampowered.com/app/628200/The_Invisible_Hand/) | HypeKid thích khoe đỉnh lãi; broker chỉ ghi số đã khớp. Giữ trò cười ở khoảng cách giữa lời khoe và kết quả. Bỏ quyền thao túng thị trường và chỉ tiêu bắt buộc phải thắng mỗi ngày. |
| STONKS-9800 | Mua cổ phiếu, nhận cổ tức, theo dõi giá, quản sức khỏe và mua tài sản cùng tồn tại trong đời một nhà đầu tư. Game còn có hoạt động giải trí riêng. [Nguồn](https://store.steampowered.com/app/1539140/STONKS9800_Stock_Market_Simulator/) | Cho thấy lợi nhuận rút ra đã mua được món gì hoặc bao nhiêu ngày tự do khỏi ca làm. Với forex, phần thưởng giao dịch đi qua giá khớp và phí. Bỏ cổ tức, quản trị công ty và chuỗi minigame giải trí. |
| Papers, Please | Tại một bàn làm việc, người chơi đối chiếu giấy tờ và công cụ kiểm tra rồi tự ra quyết định cho qua hay từ chối. [Nguồn](https://store.steampowered.com/app/239030/Papers_Please/) | Đặt headline, nguồn và giờ phát trong một lần mở. Lợi ích của kiểm tin là điều chỉnh mức tự tin và cỡ lệnh. Một văn bản đúng vẫn không bảo đảm có lãi sau spread và phí. |

## Duyệt lát cắt trước khi mở thêm khu

Playtest đề xuất cho **5 người sau Q_006**, mỗi người một phiên có tin và một phiên yên. Mốc dưới đây là mục tiêu thử nghiệm, chưa có số liệu người chơi thật.

1. Cho cùng một lịch, có người tự chọn vào lệnh, có người chọn chờ. Hỏi từng người “Điều gì khiến bạn đổi quyết định?” Nếu câu trả lời luôn là tên chính trị gia, sửa biến thể nguồn và kỳ vọng giá.
2. Mục tiêu ít nhất 4/5 người tìm được giá vào, giá thoát hoặc lý do đứng ngoài trong nhật ký. Nếu họ phải hỏi dev “tiền biến đi đâu”, sửa nhật ký trước khi thêm headline.
3. Ghi thời gian chủ động ở ba nhóm: đọc giá/tin và quản lý lệnh; lựa chọn vốn, hạn thuê hoặc giờ ca liên quan trực tiếp đến phiên; di chuyển và thao tác sinh hoạt thuần túy. Tách lúc pause/đọc hướng dẫn. Trong lượt được giao nhiệm vụ trade, nếu nhóm thứ ba chiếm hơn nửa thời gian ở đa số người, cắt việc vặt hoặc đường đi rồi thử lại. Ngày người chơi tự chọn đi làm được thống kê riêng.
4. Cho một người bỏ mọi bản tin hài, một người bỏ ca và một người hết vốn. Cả ba đều phải có đường tới báo cáo phiên; demo hoặc ca bảo đảm là đường hồi phục. Đừng khóa kết thúc sau một lệnh có lời.

**Cách dùng repo kỹ năng.** Giữ mục lục sẵn có và tách một đặc tả triển khai khỏi trang thiết kế theo [game-docs](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/38c4a0267b7fc7e454a53186992ba30d209f04ac/skills/workflows/game-docs/SKILL.md). Dùng nút thoại có ID, điều kiện bằng chứng và đường thoát theo [dialogue-systems](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/38c4a0267b7fc7e454a53186992ba30d209f04ac/skills/disciplines/dialogue-systems/SKILL.md). Dùng snapshot có phiên bản và thử tải giữa sự kiện theo [save-systems](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/38c4a0267b7fc7e454a53186992ba30d209f04ac/skills/disciplines/save-systems/SKILL.md). Các liên kết ghim đúng bản nguồn đã đọc.
