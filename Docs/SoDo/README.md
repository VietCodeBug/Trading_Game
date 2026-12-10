# Sổ sơ đồ gameplay Margin Bay

![Sơ đồ một ngày của IAN ở Margin Bay](MarginBay-TongQuan.svg)

| Muốn biết | Mở sơ đồ |
|---|---|
| IAN có những kiểu ngày nào? | [Nhịp sống](#nhịp-sống) |
| Khi nào lương và lãi thực sự dùng để trả tiền nhà được? | [Dòng tiền](#dòng-tiền) |
| Vì sao cùng một giờ người chơi lại chọn ba chỗ khác nhau? | [Chiều ở khu A](#chiều-ở-khu-a) |
| Một câu đùa ở siêu thị có thể theo IAN sang ngày mai thế nào? | [Gói mì cuối](#gói-mì-cuối) |
| Từ lúc cháy vốn tới lúc có thể quay lại bàn cần làm gì? | [Sau thanh lý](#sau-thanh-lý) |
| Mở các khu B, C, D để làm gì? | [Bốn khu](#bốn-khu) |

Các sơ đồ mô tả thiết kế. Bản thử đầu dùng Phòng 101, EUR/USD, một ca làm và một chuyến mua đồ. [Lịch bảy ngày và kịch bản đầy đủ](../MINDMAP_COMEDY_EVENTS_VI.md) · [Kế hoạch phiên forex](../PLAN_2026-12-10_FOREX_PHONE_VI.md)

## Nhịp sống

```mermaid
mindmap
  root((Tuần của IAN))
    Ngày ở bàn
      Mang cơm về từ hôm trước
      Xem tin gốc và quản lý lệnh
      Chọn giữ vốn hay rút phần khả dụng
    Ngày ra phố
      Chờ giảm giá hoặc mua luôn
      Chọn ca theo giờ ra tin
      Hẹn ăn với Nora ở quảng trường
    Ngày đến hạn
      Điện nước ngày 3
      Tiền trọ sáng ngày 8
      Đóng tiền hoặc hẹn Ledger về tiền trọ
    Ngày kiếm lại vốn
      Ăn phần cuối rồi nhận ca
      Chừa tiền bữa tới
      Tập demo trong khi dành vốn
```

Bữa đã mua và lời hẹn tiếp tục sang ngày sau. Người chơi có thể chủ động mua đủ thức ăn để dành trọn buổi chiều cho một phiên quan trọng.

## Dòng tiền

```mermaid
flowchart TD
  J["Lương ca đã hoàn tất"] --> W["Ví sinh hoạt"]
  W --> F["Mina hoặc GrabBite"]
  F --> K["Thức ăn trong bếp hoặc một bữa ăn ngay"]
  W --> R["Ledger và hóa đơn điện nước"]
  W -->|"IAN xác nhận số nạp"| B["Tài khoản giao dịch"]
  B --> O["Vị thế đang mở"]
  O -->|"Đóng lệnh và ghi phí"| B
  B -->|"IAN rút phần khả dụng"| W
```

Khi nhận lương hoặc trả hóa đơn, ghi biên lai vào ví. Lãi nổi hiện trên vị thế. Nút rút đọc số dư và ký quỹ khả dụng. Tài khoản tập $20 có lịch sử riêng. [Quy tắc ví, broker và tiền thuê](https://github.com/VietCodeBug/Trading_Game/blob/64c99b7/Docs/V2/03_SYSTEMS_BALANCE.md)

## Chiều ở khu A

```mermaid
flowchart TD
  T["15 giờ 30 ngày 7 · tiền trọ tới hạn sáng mai"] --> D{"Ưu tiên buổi chiều?"}
  D -->|"Cần công chắc chắn"| R["Đến bếp Rita"]
  D -->|"Cần trông vị thế"| P["Ở lại bàn Phòng 101"]
  D -->|"Cần đồ ăn"| M["Qua Mina"]
  R --> X{"Tin Rumb tới giữa ca"}
  X -->|"Ở lại"| Y["Nhận đủ công khi xong ca"]
  X -->|"Giao tạp dề"| Z["Nhận công số đĩa đã xong"]
  P --> Q["Quản lý lệnh tại giá hiện hành"]
  M --> S["Mang đồ về hoặc bỏ giỏ để về sớm"]
  Z --> Q
  Y --> N["Sáng mai gặp Ledger"]
  Q --> N
  S --> N
```

Nếu rời nhà với vị thế đã gắn stop, kiểm tra cùng chuỗi báo giá cả khi IAN đang ở bếp. Hết ca về mở journal xem giờ khớp. Nếu IAN đứng ngoài từ đầu, sáng hôm sau vẫn có kết quả ca, thức ăn và lịch hẹn để tiếp tục.

## Gói mì cuối

```mermaid
flowchart TD
  A["16 giờ 55 · HypeKid ôm mì chờ tem"] --> B["Xe đẩy trôi, điện thoại báo Rumb"]
  B --> C{"IAN làm gì trước?"}
  C -->|"Chờ quét mã"| D["Mina báo giá lúc thanh toán"]
  C -->|"Giữ xe cho khách"| E["Mina nhìn thấy IAN giúp"]
  C -->|"Về bàn ngay"| F["Trả gói chưa mua lại kệ"]
  D --> G{"Còn hàng giảm?"}
  G -->|"Có"| H["Mua một phần theo tem"]
  G -->|"Hết"| I["Chọn gạo thường hoặc đi về"]
  E --> I
  E --> L["Ngày mai Mina chào: Nay chị khóa bánh rồi"]
  F --> K["Về sớm, bếp giữ nguyên"]
```

HypeKid hô “Mua đáy!”. Mina bảo “Em muốn mua đáy thì đứng né giùm chị cái máy quét.” Cả ba nhánh đều nhận đúng bản tin. Thời gian về bàn, thức ăn mang về và người nhớ mặt IAN mới là phần thay đổi.

## Sau thanh lý

```mermaid
flowchart TD
  A["Broker thanh lý vị thế"] --> B{"Ví và bếp đủ qua hôm nay?"}
  B -->|"Thiếu"| C["Ăn phần còn lại hoặc chọn ca cơ bản gần nhất"]
  B -->|"Đủ"| D["Giữ tiền cho kỳ thu, mở demo nếu muốn"]
  C --> E["Lương về ví sau ca"]
  E --> F["Mua bữa và xử lý hóa đơn tới hạn"]
  F --> G{"Còn bao nhiêu tự chọn nạp?"}
  G -->|"Chưa đủ ký quỹ"| D
  G -->|"Đủ sau khi chừa quỹ sống"| H["Xác nhận nạp và chọn phiên"]
  D -->|"Khi cần thêm thu nhập"| C
```

Lượt dev có thể đối chiếu bằng tay: ví $3 + ca bưu cục $15 − điện nước $12 − ba phần gạo $6 = $0. Sau lượt ấy bếp có ba phần, hóa đơn đã đóng, broker vẫn $0. Người chơi đã phục hồi được sinh hoạt trước khi phục hồi vốn.

## Bốn khu

```mermaid
mindmap
  root((Đi đâu sau phiên))
    A · Phòng 101
      Bếp và bàn forex
      Sảnh gặp Ledger
      Đi làm gần nhà
    B · Quảng trường Đồng Hồ
      Mang cơm tới gặp Nora
      So giờ rời bàn với giờ khớp cùng Chartwell
    C · Bán đảo cảng
      Nhận ca có giờ tan rõ ràng
      Qua cầu về A hoặc ghé B
    D · Sườn đồi
      Xem căn phòng muốn thuê
      Đi thử đường từ nhà mới tới chỗ làm
```

A–B là cụm đầu game. Ca kho ban đầu có thể dựng trong sân Al. Hành trình đầy đủ ra cảng C và lên nhà cao ở D thuộc giai đoạn mở rộng. [Atlas Margin Bay](https://github.com/VietCodeBug/Trading_Game/blob/64c99b7/Docs/V2/16_MARGIN_BAY_DISTRICTS_VI.md)
