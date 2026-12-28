# Lưu và tải tiến trình ở Margin Bay

**F5** lưu tay. **F9** tạm dừng để chọn bản lưu. Hai nút này cũng nằm trong **Sổ tay** mở bằng **Esc**. Khi mở game, bạn tiếp tục từ bản hợp lệ được ghi gần nhất.

![Sổ tay sau khi lưu bằng F5](manual.jpg)

## Chọn đúng thời điểm

Mỗi ô ghi ngày, giờ trong game và tiền trong ví. Trong ví dụ này, chọn **Tự lưu** để về lúc 16:30 với $420. Chọn **Lưu tay** để tiếp tục lúc 16:38 với $364 và một thùng dầu. Nhấn **Esc** để quay lại mà vẫn giữ tiến trình đang chơi.

![Hai bản lưu với thời gian và ví riêng](confirm.jpg)

Game tự lưu sau mỗi 60 giây chơi và khi đóng cửa sổ theo cách thông thường. Lưu tay cũng bắt đầu lại bộ đếm 60 giây. Tự lưu dùng ô riêng, nên bạn có thể giữ một mốc lưu tay qua nhiều phiên chơi.

Trong lúc chuyển cửa hàng, di chuyển nội thất, dùng nhà vệ sinh hoặc đang mở bàn casino, hãy hoàn tất thao tác rồi mới dùng F5 hoặc F9. Tự lưu định kỳ sẽ chờ. Khi đóng cửa sổ giữa ván, game chốt cược đã xác nhận trước khi ghi. Nếu buộc dừng tiến trình, các thay đổi sau lần lưu gần nhất có thể mất.

## Mở lại game

Ảnh dưới chụp trong lần chạy Godot mới với cùng hồ sơ. Ví còn **$364**, TradeX có **1 OIL** với giá vốn **$56**, thành phố vẫn mưa. Ảnh chụp trực tiếp trong Godot 4.7.2 trên Linux, chế độ Compatibility, 1280 × 800.

![Ví, thời tiết và vị thế OIL sau khi mở lại](resume.jpg)

- Game lưu vị trí và hướng nhìn, khu nội thất, thời tiết, chỉ số sinh hoạt, vật đang cầm, xe thuê, điểm GPS, phòng 101, thức ăn và hạn dùng.
- Kiện hàng, ca quét phố, ca phân loại đang làm và thời gian chờ đợt hàng tiếp theo đi cùng ví. Ca đã lĩnh công giữ trạng thái đã trả.
- Game giữ tin nhắn, lịch sử cược tổng hợp, phiên Forex tập, vị thế TradeX, nến, lệnh dừng và tin chờ phản ứng. Khi chỉnh đồng hồ về sớm hơn trong ngày, thị trường giữ mốc đã chạy cho đến khi giờ thành phố bắt kịp.
- Vị trí từng xe trên đường, chuyển động NPC và các cửa sổ giao diện thông thường được tạo lại khi vào game.

## Sao lưu và khôi phục

Đóng game rồi sao chép cả thư mục `user://margin_bay/` trong thư mục dữ liệu Godot của **Broke Trader**. Mỗi ô xoay vòng giữa hai tệp `.sav`. Game kiểm tra tệp tạm trước khi thay thế bản cũ hơn. Nếu một bản hỏng, game tìm bản hợp lệ gần nhất. Khi không đọc được bản nào hoặc gặp định dạng chưa hỗ trợ, game khóa ghi để bảo vệ dữ liệu. Hãy giữ bản sao trước khi khôi phục cả thư mục.

Khi chưa có bản lưu chung, game vẫn đọc dữ liệu phòng, tủ lạnh và Forex từ các tệp JSON cũ. Sau lần lưu chung đầu tiên, game dùng trạng thái trong bản lưu đã chọn. Các tệp cũ vẫn được giữ lại.

## Kiểm tra

Từ thư mục gốc của dự án đã nhập tài nguyên, chạy lệnh sau để thử trên hồ sơ riêng.

```sh
godot --headless --fixed-fps 60 --script tests/campaign_save_qa.gd
```

Bộ kiểm tra đối chiếu 40 phút thị trường sau khi tải với lượt chạy liên tục, thử trả công một lần, tải trong cửa hàng, đổi giờ và khôi phục từ tệp bị cắt ngắn. Chưa kiểm tra bản Windows hay đo FPS trên Windows.
