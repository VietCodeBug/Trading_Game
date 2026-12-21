# Đổi ngôn ngữ trong cửa hàng

[Xem khung hội thoại mới ở cả hai ngôn ngữ](../../Terraces/README.md). Ảnh trên trang này dùng giao diện cũ.

Nhấn **Esc → Cài đặt → Ngôn ngữ cửa hàng** rồi chọn **Tiếng Việt** hoặc **English**. Trong chế độ tiếng Anh, mục này nằm ở **Settings → Shop language**. Bảng trong tiệm cập nhật ngay cả khi người chơi đang đứng ở quầy. Game nhớ lựa chọn trong `user://language.cfg` và mặc định dùng tiếng Việt.

Các cặp ảnh dưới đây chụp trực tiếp trong Godot 4.7.2 trên Linux bằng OpenGL Compatibility. Bên trái là tiếng Việt, bên phải là tiếng Anh.

## Bảng tại quầy

Từ trên xuống là Mina Market, Margin Brew, Bếp Rita và Tech 24/7. Ảnh được cắt từ cùng vị trí camera góc nhìn thứ nhất trong mỗi tiệm. Khi bản dịch dài hơn, chữ tự thu lại để chừa chỗ cho họa tiết hai bên.

[![Bốn bảng trong cửa hàng](signs.jpg)](signs.jpg)

## Hội thoại và mua hàng

Lời chào, các lựa chọn, câu trả lời tiếp theo và thông báo mua hàng đi theo ngôn ngữ đã chọn. Biển lối ra, chức danh nhân viên, gợi ý vào cửa và chỗ ngồi cũng đổi theo. Giá của món mua được trên bảng và trong hội thoại lấy từ cùng dữ liệu tính tiền.

[![Gọi phở tại Bếp Rita](dialogue.jpg)](dialogue.jpg)

## Cài đặt

Phạm vi hiện tại gồm bốn cửa hàng ở Khu A. Giao diện chung, điện thoại, trading, tên thương hiệu trên mặt tiền và chữ in sẵn trên đạo cụ giữ nguyên.

[![Cài đặt ngôn ngữ cửa hàng](picker.jpg)](picker.jpg)

## Thêm ngôn ngữ

1. Mở [bảng dịch UTF-8](../../../../game/i18n/shops.csv) bằng trình bảng tính, dùng dấu phẩy làm dấu phân cách. Thêm một cột mang mã ngôn ngữ Godot, ví dụ `fr`. Đặt giá trị `Français` ở dòng `SHOP_LANGUAGE_NAME` để hiển thị tên trong danh sách.
2. Giữ nguyên mã ở cột `keys`, các biến như `{cost}`, `{food}`, `{seat}` và các phím trong ngoặc vuông. Có thể đổi vị trí biến trong câu. Ô dịch trống sẽ dùng tiếng Việt. Với hệ chữ mới, kiểm tra phông chữ có đủ ký tự.
3. Mở dự án để Godot nhập lại CSV hoặc chạy `godot --headless --import`. Trong **Project Settings → Localization → Translations**, thêm tệp vừa tạo, ví dụ `res://game/i18n/shops.fr.translation`. Mở lại game để thấy lựa chọn mới. Lưu cùng thay đổi ở CSV, `shops.csv.import`, các tệp `.translation` và `project.godot`. Chỉ sửa văn bản trong CSV.
4. Chạy [bài thử cửa hàng](../../../../tests/shop_language_qa.gd) bằng `godot --headless --fixed-fps 60 --script tests/shop_language_qa.gd`. Bài thử dùng hồ sơ riêng, đổi Việt–Anh ngay trong từng tiệm, kiểm tra khung chữ, lời thoại, giao dịch, ghế ngồi, gợi ý phím và lưu lựa chọn. Khi thêm ngôn ngữ mới, kiểm tra thêm các bảng và hội thoại của ngôn ngữ đó trong game.
