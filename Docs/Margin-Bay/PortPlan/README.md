# Margin Bay · Đường từ Phố Trọ đến Bán đảo Cảng

**Bản phác 2D trên nền dev ở [e7ea0ed](https://github.com/VietCodeBug/Trading_Game/commit/e7ea0ed14cce242dd6459301cc9fbe2cfd400d29).** Xem [khu C đã dựng trong Godot](../Port/README.md) để đối chiếu phần đường đã mở. Chấm đỏ đi hết một vòng trên bản vẽ. Mở clip để xem xe vào cua và quay đầu.

[Clip bám theo xe · 42 giây, tua 3×](route.mp4?raw=true) · [Sơ đồ đường xe](drive.png) · [Tổng thể A, B, C](bay.png) · [Chín vị trí ở cảng](port.png)

[![Từ đầu chợ qua Cầu Sắt, vòng bãi vật liệu, xuống bến rồi về Phố Trọ](loop.gif)](route.mp4?raw=true)

## Xe đi đâu?

1. **Đầu chợ B.** Xe quay trước tường sau Chợ Vòm. Người xuống xe đi tiếp vào chợ. Đường kè Chartwell dành cho người đi bộ.
2. **Cầu Sắt.** Xe từ A đi qua cầu trên hai làn 2,8 m. Đường uốn lên phía bắc để tránh kho cũ, quán và sân khui.
3. **Bãi vật liệu.** Từ ngã tư cảng, xe có thể vòng qua bãi hoặc rẽ xuống bến. Dải bốc dỡ nằm sát bãi. Lối đi phà cắt đường tại vạch sang đường, phía tây ngã tư.
4. **Bến tàu.** Xe vòng qua đảo quay đầu rồi trở lại cầu. Đường hồi phía tây bắc A nối hai nhánh cũ, tránh đưa xe vào bậc thang lên đồi.

Đường vàng là một hành trình mẫu dài **620,41 m**. Xe có thể đi từ đầu chợ đến cảng qua ngã tư A mà bỏ qua đường vòng phía tây. Đề xuất cho xe đi bên phải, giảm tốc trước vạch sang đường, ưu tiên người đi bộ và chờ khi lối ra ngã tư chưa thông.

## Mặt bằng và đường đi bộ

[![Hai cách đi bộ từ nhà trọ đến cổng cảng](bay.png)](bay.png)

| Phạm vi | Diện tích gần đúng | Cách tính |
|---|---:|---|
| A · Phố Trọ | 4.320 m² | Khung cũ 72 × 60 m, chưa tính phần đường vòng vươn ra ngoài |
| B · Chợ đêm | 1.619 m² | Theo [đường bờ hiện tại](../../../game/city/quay_layout.gd), gồm cầu tàu Tây |
| C · Bán đảo Cảng | **5.857 m²** | Ngang tối đa 103 m, sâu 84 m. Tính cả đường, công trình và sàn bến, trừ mặt nước trong ụ, cầu và kè nối ngoài khu |
| Đợt thử đầu trong C | **2.731 m²** | 46,6% diện tích C. Ranh nét đứt giới hạn phần công trình và lối đi thử. Đường xe nối các khu được kiểm tra riêng trên toàn tuyến |

C rộng gần bằng A và B cộng lại. Giữ nền cảng 495 m², vị trí kho, cẩu và trục cầu. Mở rộng bờ về phía đông để đặt ụ tàu, giữ khoảng nhìn từ Chartwell ra hải đăng. Nhà, cây và mái che là ký hiệu minh họa.

| Từ cửa nhà trọ đến cổng cảng | Độ dài | Đi bộ | Chạy |
|---|---:|---:|---:|
| Qua Cầu Sắt | 106 m | 40 giây | 20 giây |
| Qua quảng trường, chợ và kè Chartwell | 184 m | 69 giây | 35 giây |

Ước tính theo [tốc độ của nhân vật](../../../game/rig_test/rig_player.gd) 2,65 và 5,25 m/s, chưa tính chờ xe. Mốc 200 và 270 m trong [quy hoạch chiến dịch](https://github.com/VietCodeBug/Trading_Game/blob/481005343facffb773bb1a24b43c3dbe1eee353e/Docs/V2/21_QUY_HOACH_KHU_C_D_VI.md) là mục tiêu sơ bộ. Bản này bám vị trí cầu hiện có.

[![Bán đảo Cảng với chín mốc và ranh giới dựng thử](port.png)](port.png)

**Ưu tiên dựng khối** ở cổng, sân khui 26 × 20 m và LIQUIDITY. Từ cổng đến điểm xem ba thùng khoảng 28 m. Vòng đi bộ quanh sân dài 131 m, khoảng 50 giây. Kho số 7 giữ phần vỏ. Để sau phần nội thất, xe cơm, bãi phế, việc bốc dỡ và tuyến phà.

## Kiểm tra và giới hạn

[Tọa độ X, Z theo mét](layout.json) dùng +X về đông, +Z về nam. Trong `roads`, `sections` là tim các đoạn đường, `asphalt` là biên mặt đường và các khoảng trống bên trong, `test_drive` là đường chạy liên tục của tâm xe. Dùng Python 3 với Shapely 2 để chạy lại bằng `python3 Docs/Margin-Bay/PortPlan/check_layout.py`.

- Mặt đường liền một khối. Đường xe thử kết thúc đúng điểm đầu. Khung chữ nhật dài 5,15 m, rộng 2,15 m lấy theo chiều dài BayShuttle và chiều rộng VanDelivery. Cả 3.605 mẫu cách nhau tối đa 22 cm đều nằm trên đường. Khoảng cách nhỏ nhất từ khung đến mép đường là 32,5 cm.
- Kiểm tra trên mặt phẳng cho một xe. Chưa mô phỏng trục bánh, đuôi xe khi đánh lái, xe tải dài, nhiều xe tranh đường hay va chạm trong Godot. Clip minh họa chuyển động, chưa đo thời gian lái thực tế.
- Trước khi mở tuyến, [mã giao thông](../../../game/city/district_a_traffic.gd) cần thay điểm ẩn xe ở 56 m và điểm cuối phía chợ ở 32 m bằng các làn có hướng, nhường đường và điều khiển giao lộ. Kiểm tra lại xe đỗ, cây, biển, tường chặn và ranh đi lại tại [khu A](../../../game/city/district_a_world.gd), [Chợ Vòm](../../../game/city/south_quay.gd) và [lan can Chartwell](../../../game/city/district_b.gd).
- Phải khớp cao độ và đóng khe 0,2 m giữa đầu cầu và nền cảng. Đoạn sát Kho số 7 chỉ còn khoảng 1,2 m cho người đi bộ. Cần thử đi ngược chiều, chỉnh lề hoặc tạo hiên lõm trước khi chốt mặt tiền. Kiểm tra riêng góc cua ở hai đầu cầu, ba hướng rẽ tại mỗi ngã tư và lối quay đầu khi có xe dừng.
