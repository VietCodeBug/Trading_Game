# Margin Bay · Giao diện khi đi phố

[![Giao diện mới trước Mina Mart](day.jpg)](day.jpg)

| La bàn và chỉ số sinh tồn | Thời tiết trong game |
| --- | --- |
| ![Ban ngày và cảnh báo khi trời mưa](radar.png) | ![Năm trạng thái của đồng hồ](clock.png) |

[Ban ngày](day.jpg) · [Hoàng hôn](sunset.jpg) · [Đêm](night.jpg) · [Nhiều mây](cloud.jpg) · [Mưa, giao diện tiếng Anh](rain.jpg)

Bản đồ nhỏ hiển thị mái nhà, quảng trường và bến tàu. Mũi tên giữa bản đồ chỉ hướng nhìn. Vạch qua đường được đặt theo giao lộ. Mưa và mây có ưu tiên trên đồng hồ, kể cả khi trời tối.

Ảnh chụp từ màn chơi chính trong Godot 4.7.2 với thời gian và thời tiết đặt thử. Ảnh mưa dùng chỉ số sinh tồn đặt gần ngưỡng cảnh báo. [Bộ chín icon tạo bằng AI](../../../game/assets/ui/status.png).

## Các lượt làm hotbar và ví trước đó

![Chín lần đổi vật phẩm trong Godot](tools.png)

[Bộ chín icon bổ sung tạo bằng AI](../../../game/assets/ui/tools.png) dùng chung cho hai loại túi rác và tám vật phẩm khác. Ảnh chụp khi trang bị tự động trong màn chơi chính.

![Ô số 3 tự đổi theo vật phẩm nhặt được trong màn chơi chính](equipped.png)

![Thanh tương tác và túi đồ trong Godot](hotbar.png)

[Bộ sáu icon hoạt hình tạo bằng AI cho Margin Bay](../../../game/assets/ui/hotbar.png) gồm bàn tay, điện thoại, chổi, kiện hàng, xô nước và túi đồ ăn.

[![Ca quét phố trước Mina Mart](shift.jpg)](shift.jpg)

Phím vàng cho biết ô đang chọn. Khi cầm chổi, người chơi có thể vừa xem số vệt đã quét vừa theo dõi biến động giá dầu. Tin thị trường nằm bên trái, tiến độ công việc ở giữa, ví tiền ở bên phải.

## Lĩnh công

[![Ví tăng từ 420 lên 432 đô sau ca làm](pay.jpg)](pay.jpg)

Mỗi ca quét đủ ba vệt trả $12 tại quầy Big Al. Số trên ví chạy đến số dư mới trong 0,32 giây. Game cập nhật tiền ngay khi giao dịch hoàn tất.

## Cảnh báo sinh tồn

[![Kiểm tra các mức cảnh báo và số tiền vừa chi](low.jpg)](low.jpg)

Thanh **No** và **Nước** đổi đỏ khi xuống dưới 25%. **WC** nhấp nháy khi vượt 75%. Ảnh cuối dùng các chỉ số đặt thử và khoản chi giả lập $8 để kiểm tra giao diện.

Ảnh chụp trực tiếp từ Godot 4.7.2 trên Linux ở 1280 × 800. Cảnh thử dùng thao tác tự động. Chỉ số FPS trong ảnh chịu ảnh hưởng của quá trình chụp bằng trình kết xuất phần mềm.
