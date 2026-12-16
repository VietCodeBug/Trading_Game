# IAN V2 — Nguồn tài sản và giấy phép

## Quyết định cho bản thử nghiệm

Chỉ xử lý IAN trong dự án bằng công cụ cục bộ. Đối chiếu quyền thương mại của mesh, texture, ảnh mẫu và từng nguồn animation với hồ sơ gốc trước khi phát hành. Việc một tệp có trong Git hoặc có thể nhập vào Blender chưa chứng minh quyền phân phối. Không đưa ảnh concept hay ảnh tham khảo của bên thứ ba vào game.

**Version B chưa thực hiện.** [Hướng dẫn](https://github.com/nanocle/Charakuru/blob/main/docs/getting-started.md) và [tutorial](https://github.com/nanocle/Charakuru/blob/main/docs/tutorial.md) mô tả đầu vào là ảnh PNG, JPEG hoặc WebP, tám góc đầu và thân, dựng mesh bằng Tripo rồi xuất VRM. Chưa xác minh được luồng dùng GLB của IAN trực tiếp làm đầu vào. Phiên này không có kết nối Tripo Studio MCP được cấp quyền. Không gửi tài sản, mua hoặc dùng credit, đăng ký dịch vụ hoặc lấy mesh từ Tripo. Muốn thử B cần quyền chuyển dữ liệu, tài khoản có credit và điều khoản cho phép dùng kết quả theo mục đích dự án.

## Phạm vi giấy phép

- [Charakuru v2.0.0](https://github.com/nanocle/Charakuru/releases/tag/v2.0.0) của Nano dùng [giấy phép riêng v2.0](https://github.com/nanocle/Charakuru/blob/v2.0.0/LICENSE). Điều 2–3 cho phép cài và sử dụng nội bộ trong phạm vi quy định. Nếu doanh thu hoặc tổng vốn huy động theo định nghĩa của giấy phép đạt 100 triệu JPY, phải có thỏa thuận riêng bằng văn bản trước khi dùng cho kinh doanh. Xét riêng từng ngưỡng, gồm các đơn vị cùng quyền kiểm soát.
- Điều 4–7 cấm phân phối hoặc nhúng bộ công cụ, cung cấp như dịch vụ cho người khác hay tách tài sản đi kèm để dùng độc lập. Bộ công cụ nằm ngoài Git. Không đưa thư mục cài đặt hoặc bản sao máy có chứa bộ công cụ vào bản phân phối cho bên khác. Không lấy cơ thể mẫu, mặt nạ biểu cảm, motion hay ví dụ đi kèm làm tài sản game. Nano không yêu cầu phí hay ghi công cho đầu ra theo điều 6. Quyền đối với đầu vào, bên thứ ba và Tripo vẫn phải kiểm tra riêng.
- [Blender](https://www.blender.org/about/license/) là công cụ tác giả theo GPL. [VRM Add-on for Blender 4.10.5](https://github.com/saturday06/VRM-Addon-for-Blender/releases/tag/v4.10.5) khai báo MIT và GPL-3.0-or-later trong manifest. Không đóng gói add-on vào Godot. Khi phân phối engine cần giữ [thông báo bản quyền Godot và thư viện liên quan](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html).

## Kiểm tra công cụ ngoài repository

Đã đọc AGENTS.md và LICENSE trong ZIP phát hành. Node.js 24.22.3 đáp ứng yêu cầu 22+. Đã thử máy chủ chỉ trên loopback, xác nhận trang ứng dụng, tên và phiên bản API cùng thư viện nhân vật trống, sau đó dừng máy chủ. Thư mục gốc là `/workspace/ian-tools`. Chỉ kiểm tra máy chủ trên Linux. README liệt kê Windows và macOS, AGENTS.md yêu cầu Blender 5.2+ cho quy trình đầy đủ. Máy có Blender 4.3.2 và Godot 4.7.2. Không có Blender MCP trong phiên, dùng Blender Python headless cho A. Đã xác nhận Blender đăng ký hai toán tử nhập và xuất VRM trong hồ sơ riêng. Chưa thử chuyển đổi VRM.

| Gói phát hành | SHA-256 đã đối chiếu với GitHub Releases |
| --- | --- |
| charakuru-2.0.0-2026-12-06T10-31-10-566Z.zip | `bfc440780d2ba1010171309bfbc43f7e2499c61e6bcd115a6d33e9c74cf9ba57` |
| VRM_Addon_for_Blender-Extension-4_10_5.zip | `5f0dd6a277f33961cc453ca401d36ae99272f6bcd06994e8c375d2b922b44bf1` |

## Nguồn trong dự án và công cụ tạo lưới

- Hình học, màu và đường UV của bản A chỉ bắt nguồn từ `3D/base_basic_pbr.glb` của dự án. Ảnh `art_source/reference/ian.png` được dùng đối chiếu. Không bổ sung tài sản nhân vật từ bên thứ ba. Chưa thấy chứng từ cấp quyền thương mại cho mesh và ảnh mẫu trong nhánh game. Giữ bản thử nghiệm nội bộ.
- [README của thư viện](../../../game/rig_test/anim_lib/README.md) ghi Quaternius Universal Animation Library Standard, CC0 1.0. Script chuyển động chỉ ra UAL1 và UAL2. Không chuyển đổi hoặc tái phân phối riêng thư viện này. Đối chiếu hồ sơ gốc cho từng gói trước khi phát hành.
- Công cụ giảm lưới [meshoptimizer](https://github.com/zeux/meshoptimizer) và [wrapper Python 0.2.30a0](https://pypi.org/project/meshoptimizer/0.2.30a0/) dùng giấy phép MIT. NumPy, SciPy và Pillow chỉ phục vụ xử lý offline. Không có mã thư viện, tài sản mẫu Charakuru hay trình nạp VRM trong bản game mới.
