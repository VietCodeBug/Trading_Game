# Margin Bay · Kế hoạch nâng đồ họa ngoại cảnh khu B

[Ảnh mẫu cho từng hạng mục](DISTRICT_AB_VISUAL_REFERENCES_VI.md) · [Quy ước chung A và B](DISTRICT_AB_STYLE_GUIDE_VI.md)

[Lộ trình toàn khu](DISTRICT_B_ROADMAP_VI.md) · [Hoạt động](DISTRICT_B_ACTIVITIES_VI.md) · [Nghiệm thu](DISTRICT_B_ACCEPTANCE_VI.md)

**Tối 14/12/2026 · 19:30–23:30 giờ Việt Nam · Blender → GLB → Godot 4.7**

Mục tiêu là có một đoạn phố đẹp khi **đi bộ ở tầm mắt** từ cổng chợ đến cửa Second Chance. Từ xa nhận ra casino nhờ dáng mái và bảng hiệu. Tới gần thấy độ sâu cửa, vân vật liệu, ánh sáng dưới mái đón và đời sống sau ô kính. Quay lưng lại thấy dãy nhà chợ có cá tính. Nhìn về biển vẫn thấy trọn vòng quay.

**Nếu chỉ có hai tiếng**, làm phần 0, 1 và 2 rồi dành 20 phút cuối để kiểm tra. Ưu tiên một mặt tiền hoàn chỉnh. Để trời, biển, đám đông và tàu sang lần khác nếu chưa có ảnh đối chiếu casino đạt yêu cầu.

## 0 · Mở đúng phiên bản trước khi sửa

Tài liệu nối tiếp [kế hoạch A–B ngày 12/12](PLAN_2026-12-12_DISTRICT_A_B_VI.md). Dùng [nghiên cứu vật liệu và hiệu năng](RESEARCH_DISTRICT_B_RENDERING_VI.md) khi quyết định sửa mesh hay shader.

Nhánh `forexnew` lưu kế hoạch này. Chạy lệnh Blender trên **worktree game có khu B mở rộng**, không chạy ngay trong checkout tài liệu. Tọa độ thử X ≈ 33 của bản 12/12 đã thay đổi trong bản mở rộng. Đừng chuyển ngược cửa về vị trí cũ.

| Bản đã đối chiếu | Ý nghĩa |
|---|---|
| GitHub `feat/district-b-night-market` tại `e63c84af3647e93113f03798daff8cc72dc82d5d` | Bản cũ, thiếu nhiều phần ngoại cảnh. Chỉ áp patch vào đúng bản này trong worktree mới. |
| Bản làm việc `32c27983efc8bcb5a35c3a8db6fd84e50466d58d` | Nền dùng để dựng file Blender và chạy kiểm thử. Nếu có bản này hoặc bản đã phát triển tiếp từ đây, bỏ qua patch. |
| Git tree `2d9badfdae8aa1f56d108f51b9db5baf7bdc6f63` | Cây tệp sau khi áp patch, đã kiểm tra bằng index tách riêng. Commit mới của bạn sẽ có mã khác. |

**Gói tùy chọn** · Nếu dùng bộ `District_B_Kit.zip` đã phát riêng ngày 14/12, giải nén ngoài repo. Patch, scene review và script review không nằm trong nhánh tài liệu. Không có gói này thì dùng checkout đã chứa bản mở rộng. Nếu chưa có cả hai, chỉ lập mẫu riêng trong Blender và hoãn tích hợp đến khi có đủ source.

**Patch chứa 143 tệp thêm hoặc sửa của khu B đã có trước buổi tối**, gồm cả code, asset và kiểm thử. Không phải 143 thay đổi đồ họa mới. Không áp vào main, nhánh Marina hay thư mục có thay đổi dở. Nếu hash khác cả hai, kiểm tra lịch sử và các file mốc bên dưới, không ép áp patch.

### Nếu đang có bản khu B đầy đủ

Từ thư mục chứa `project.godot`, chạy `git status -sb`, `git rev-parse HEAD` và `git rev-parse "HEAD^{tree}"`. Với bản đầy đủ đã commit, dùng `git worktree add -b art/b-blender-night ../Trading_B_Night HEAD`, rồi chuyển sang thư mục mới. Worktree không mang theo chỉnh sửa chưa commit. Nếu đang làm dở, giữ bản gốc nguyên vẹn.

### Nếu chỉ có bản trên GitHub

Dùng PowerShell tại repo. Thay đường dẫn ZIP đã giải nén. Nếu một lệnh báo lỗi, dừng tại đó. Không chạy lại vào worktree đã có.

~~~powershell
$kit = "D:\MarginBay\District_B_Kit"
$base = "e63c84af3647e93113f03798daff8cc72dc82d5d"
git fetch origin feat/district-b-night-market
if ($LASTEXITCODE -ne 0) { throw "Fetch failed" }
git worktree add -b art/b-blender-night ../Trading_B_Night $base
if ($LASTEXITCODE -ne 0) { throw "Worktree failed" }
Set-Location ../Trading_B_Night
if ((git rev-parse HEAD) -ne $base) { throw "Wrong base" }
git apply --check --index "$kit\District_B_Base.patch"
if ($LASTEXITCODE -ne 0) { throw "Patch does not match" }
git apply --index --whitespace=nowarn "$kit\District_B_Base.patch"
if ($LASTEXITCODE -ne 0) { throw "Apply failed" }
if ((git write-tree) -ne "2d9badfdae8aa1f56d108f51b9db5baf7bdc6f63") { throw "Tree mismatch" }
git diff --cached --stat
~~~

Kiểm tra danh sách rồi tạo commit nền riêng bằng `git commit -m "Restore tested District B waterfront baseline"`. Từ đây mới bắt đầu tính thay đổi tối nay. Nếu nhánh GitHub đã đi xa hơn, đây chỉ là cách tái tạo bản tham chiếu riêng. Không ghi đè nhánh đã có.

## 1 · 19:30–20:00 · Nối Blender với game và chụp bản gốc

### Xem ngay bố cục

Nếu có bộ review, mở `District_B_Review.blend` bằng Blender. Chuyển sang Camera View bằng Numpad 0 nếu cần, nhập số frame trong Timeline. Nếu dựng từ đầu, import 5 GLB trong bảng nghiên cứu, dịch riêng ChartwellLights theo hướng Blender −Y thêm 86 m, rồi đặt camera theo bảng dưới. Các góc kiểm tra là đề xuất. Có thể dùng chúng để so bố cục sau mỗi lần xuất.

| Frame | Camera | Vị trí Godot XYZ | Việc cần nhìn |
|---:|---|---|---|
| 1 | Casino | 30, 1.75, 59 | Khối mái, tỷ lệ cửa, độ sâu ba tầng trên |
| 26 | Market | 21, 1.75, 62 | Nhịp bốn căn nhà, mái hiên, ban công |
| 51 | Gate | 25, 1.75, 25 | Cổng có che mất trục đi bộ không |
| 76 | Street | 25, 1.75, 45 | Góc xiên cho thấy biển dọc và lối vào |
| 101 | Pier | 25, 1.75, 126 | Khoảng trời quanh vòng quay, hình dáng mái xa |
| 126 | Overview | 25, 116, 70 | Mật độ và khoảng trống toàn khu |

File này ghép 5 GLB có sẵn. Hai collection 90 và 91 là sàn, nước giả và camera hướng dẫn. Biển chữ, cửa sổ có ảnh, NPC, đèn, cây, vật lý và shader chạy trong Godot chưa được dựng lại ở đây. **Không xuất cả file này đè lên game.** Nếu muốn phác thảo thủ công, Save As bản riêng, tạo collection mới và chỉ xuất phần mới đã chọn.

### Đường truyền asset đã có

- Nguồn hình học là `art_source/build_district_b.py`. Script dùng Blender Python để dựng hình, gom vật liệu và xuất GLB. Chạy bằng Blender nền ở tiến trình riêng vì script khởi tạo scene rỗng.
- `--street-only` xuất **HarborFront, PierShops, LanternGate, BayPark**. `--skyline-only` chỉ xuất **ChartwellLights**. Không ghép hai cờ. Tránh chạy thiếu cờ vì sẽ dựng lại cả nội thất SunsetHall.
- `game/city/district_b.gd` gắn model, bảng chữ, shader, vật thể và tương tác. `game/city/bay_plan.gd` giữ lưới GPS. Xem thêm `Docs/DISTRICT_B_PLAYTEST.md`.
- 1 đơn vị bằng 1 m. Hàm `surface()` đã đổi Godot (x,y,z) thành Blender (x,−z,y) và cộng offset khu vực. Shop (−12,18), xe hàng (−13,40), casino (17,24), bến (0,86) theo XZ. Ví dụ trục cửa (47.5,59) tương ứng (30.5,35) trong đoạn casino có offset. Đừng cộng offset hai lần. Riêng ChartwellLights được Godot dời thêm +86 theo Z, script review đã xử lý.
- Nếu tạo module rời, xuất GLB chỉ chứa mesh đã chọn, áp dụng rotation và scale, đặt gốc ở điểm lắp, ghi kích thước và hướng mặt tiền. Đặt vào Godot một lần. Giữ .blend nguồn ngoài thư mục Godot quét import. Phần nào thuộc mesh sinh bằng script thì sửa ở script để lần build sau không mất.
- Kết nối tối nay là lệnh xuất và import có thể chạy lại. Chưa thiết lập đồng bộ trực tiếp giữa hai cửa sổ.

~~~powershell
# Chạy trong worktree mới. Nếu chưa có PATH, dùng đường dẫn đầy đủ tới hai file exe.
$blender = "blender"
$godot = "godot"
& $blender --version
& $godot --version
& $godot --headless --editor --import
& $godot --headless --fixed-fps 60 --script res://tests/district_b_qa.gd
~~~

Chụp 6 góc trong game lúc 19:00, thêm góc casino lúc 15:00 và 03:00. Giữ độ phân giải, FOV, chế độ camera, chất lượng và thời tiết nhất quán. Đo 30 giây sau khi nạp xong, ghi FPS, thời gian khung hình, số lượt vẽ và số tam giác tại cửa casino và bến. Chọn góc 1 và 76 làm tiêu chuẩn chính.

## 2 · 20:00–21:15 · Second Chance là trọng tâm

**20:00–20:15 · Tách lớp.** Mở các khối `offset=(17,24)` trong script. Hiện đã có tháp Art Deco ba tầng, mái đón, gờ đồng, trụ có rãnh và biển dọc. Đánh dấu mặt nào còn phẳng, chi tiết nào chìm trong ánh sáng. Đối chiếu ảnh V03 và quy ước đồng bộ với khu A. Chỉ sửa một khoang cửa sổ trước khi nhân rộng. Không chồng thêm mặt tiền thứ hai.

**20:15–20:45 · Dựng chiều sâu.** Dùng đá chân tường sẫm, thân tường kem ấm, viền đồng xước và kính xanh đậm. Thử khung cửa lùi 8–15 cm, gờ hắt 4–8 cm, mép vát 1–2 cm trên chi tiết gần. Mái đón có cạnh trên, nẹp đồng, mặt dưới chia ô và đèn âm. Thử một biến thể ở hai góc bo. Không bevel đồng loạt toàn bộ mesh ghép. Kiểm tra normals, bóng ở mép, không để cạnh sắc xuyên vào kính.

**20:45–21:05 · Vật liệu và biển.** Trước mắt dùng 4 nhóm vật liệu dùng chung. Thử roughness đá 0.65–0.85, đồng 0.28–0.45, kính tối 0.14–0.28. Kiểm tra dưới ánh sáng Godot và chỉnh theo ảnh thật trong game. Nếu cần vân, unwrap riêng module, tạo UV và dùng texture lặp có tỷ lệ theo mét. Không giả định mesh sinh bằng `from_pydata` đã có UV. Màu có hậu tố `!` trong script là phát sáng. Giữ vàng ấm ở cửa, cyan ở chỉ dẫn, hồng ở điểm nhấn. Không cho cả dãy cửa sổ cùng sáng.

**21:05–21:15 · Kiểm tra tại cửa.** Giữ `_facades()` và `_casino()` khớp mặt mới. Biển chính SecondChance.png đặt tại (46.775,4.62,59), kích thước 6.4 × 2.41 m. Giữ Blade.png hai mặt, bảng giờ động tại (48.27,2.51,59), điểm vào XZ (47.5,59). Nếu đổi độ sâu tường, chỉnh các panel tương ứng, không để ảnh chìm trong tường. Từ góc xiên phải đọc được tên, từ sát cửa thấy rõ giờ mở, không có nhấp nháy. Thử vào và ra bằng E.

### Lặp lại sau mỗi lượt chỉnh

~~~powershell
& $blender -b -t 4 --python-exit-code 1 -P art_source/build_district_b.py -- --street-only
if ($LASTEXITCODE -ne 0) { throw "Blender export failed" }
git diff --stat
& $godot --headless --editor --import
if ($LASTEXITCODE -ne 0) { throw "Import failed" }
& $godot --headless --fixed-fps 60 --script res://tests/district_b_qa.gd
# Tùy chọn dựng lại file review từ GLB hiện tại, dùng tên mới sau mỗi lần
$kit = "D:\MarginBay\District_B_Kit"
& $blender -b --factory-startup --python-exit-code 1 -P "$kit\review_B.py" -- "$kit\Review_02.blend"
~~~

Chạy Godot có hình để so cảnh. Nếu GLB khác thay đổi theo, kiểm tra thứ tự gọi RNG dùng chung và vật liệu. Dùng seed độc lập cho module mới. Không đưa tệp thay đổi ngoài ý muốn vào commit.

## 3 · 21:15–22:00 · Dãy chợ phía tây và đường đi bộ

- **21:15–21:40.** Giữ bốn căn hiện có. Tạo bốn dáng nhận diện bằng mái ngói đầu hồi, ban công sắt, mái che vải và cửa sổ góc. Một căn chỉ cần một đặc điểm chính. Đặt máng xối, ống thoát, hộp điện theo cấu tạo tường, không rải đều. Dùng lá chắn nắng và bậu cửa tạo bóng thật. Giữ các panel Verandah và tầm nhìn tới quầy Barry.
- **21:40–22:00.** Rà `game/assets/district_b/paving/promenade.gdshader` và `art_source/bay_paving.py`. Phố đã có gạch xương cá, đá lát và sàn gỗ. Ưu tiên giảm lặp, thay đổi độ nhám theo lối đi, thêm rãnh thoát ở mép, để khô phần lớn bề mặt. Giữ cao độ Y = 0.14, huy hiệu la bàn tại XZ (40,59), kiểm tra đường nối các ô 20 m. Không phủ thêm mặt phẳng sát mặt đường.
- **Lối đi.** Khu B rộng 120 × 100 m. Bảo toàn trục X = 25, vùng cổng X = 22–28 tại Z = 29, ba đường ngang rộng 8 m ở Z = 39, 68, 99. Không đặt chậu cây và ghế giữa trục. Giữ khoảng trống dọc bến ở Z = 123. Nếu buộc thêm collider, tạo trước `Plan.configure(self)` và chạy lại kiểm tra GPS.

## 4 · 22:00–22:40 · Phông nền phía sau vòng quay

- So góc bến và góc từ đường chính. Giữ vòng quay làm điểm sáng nhất bên kia nước. Giữ khoảng lõm của skyline quanh vành vòng quay, kiểm tra cả lúc đi lệch trái và phải 8 m.
- Trong `tower()`, `crown()`, `rotunda()` và các dãy nhà ven bờ, chỉnh đường mái theo cụm. Lớp gần có arcade và ban công, lớp giữa là khách sạn giật tầng, lớp xa có màu ít bão hòa và ít cửa sáng. Xen khoảng nghỉ giữa cụm. Tránh nhà hộp đổi màu cùng chiều cao.
- Chỉ ở xa mới dùng cửa sổ gộp thành dải vật liệu. Bỏ chi tiết dưới một pixel ở khoảng cách chơi. Không dùng đèn thật cho từng ô. So ảnh ở 15:00 và 19:00 để đảm bảo ban ngày nhà không tự phát sáng quá mạnh.
- Xuất riêng bằng `& $blender -b -t 4 --python-exit-code 1 -P art_source/build_district_b.py -- --skyline-only`, rồi import và chạy lại QA. Shader `game/assets/district_b/tide.gdshader` đang giả lập dải phản chiếu. Nếu đường chân trời đổi mạnh, kiểm tra vị trí dải sáng từ bến. Giữ biển xanh và tàu hiện có.

## 5 · 22:40–23:30 · Chơi thử, đo và chốt

| Thời gian | Cách thử | Điều kiện chốt |
|---|---|---|
| 22:40–22:55 | Đi Gate → Barry → casino → pier → quay lại ở góc thứ nhất và thứ ba | Không kẹt, không thấy khe hở, cửa và biển không bị che, camera không xuyên mái |
| 22:55–23:05 | So ở 15:00, 19:00, 03:00 | Chợ có lịch 20 / 37 / 3 người theo tài liệu, kiểm tra trước khi tăng thêm. Casino mở lúc 19:00, đóng lúc 03:00 |
| 23:05–23:15 | Cùng máy và cùng đường đi, đo lại sau khi nạp xong | Ngưỡng đề xuất là thời gian khung hình trung vị không tăng quá 10%. Ghi p95 và vị trí giật. 60 FPS tương ứng khoảng 16.7 ms, 30 FPS khoảng 33.3 ms |
| 23:15–23:30 | Chạy QA, lưu ảnh và kiểm tra Git | Mốc kiểm thử ban đầu 91 đạt, 0 lỗi. Không mất bài kiểm tra cũ. Chụp cặp trước/sau cùng góc và giờ. Tách commit theo nhóm nếu được yêu cầu |

Nếu chậm, giảm số vật liệu và bóng đèn trước, sau đó gom chi tiết lặp bằng MultiMesh theo cụm có thể ẩn riêng, giảm chi tiết xa. Không gộp toàn khu thành một mesh. Tạm tắt nhóm mới nhất để đo lại. Nếu thiếu thời gian, giữ phần đã qua kiểm tra và dời skyline sang buổi sau.

**Bàn giao tối nay** gồm 6 cặp ảnh, clip đi bộ 20–30 giây, danh sách file đã sửa, lệnh tái tạo GLB, kết quả QA và bảng hiệu năng trước/sau. Không dùng ảnh Workbench của Blender để kết luận chất lượng ánh sáng game. Nếu không có GPU hoặc không chạy được game có hình, đánh dấu phần đó chưa kiểm chứng.

## Prompt tổng để dán vào Codex

~~~text
Đọc trước Docs/DISTRICT_AB_STYLE_GUIDE_VI.md và Docs/DISTRICT_AB_VISUAL_REFERENCES_VI.md trên forexnew. Đọc Docs/PLAN_2026-12-14_DISTRICT_B_BLENDER_VI.md và Docs/RESEARCH_DISTRICT_B_RENDERING_VI.md trên nhánh forexnew (dùng git show nếu ở worktree khác) và làm lần lượt các mốc trong đó. Bạn là technical artist phụ trách ngoại cảnh khu B của Trading_Game, dùng Blender Python và Godot 4.7. Mục tiêu tối nay là đoạn phố từ Night Market tới Second Chance đẹp ở góc nhìn người chơi. Ưu tiên theo thứ tự mặt tiền casino, nhà chợ, mặt đường, skyline sau vòng quay. Giữ cảm giác phố biển rộng, biển xanh, kiến trúc Art Deco và bảng chữ tiếng Anh dễ đọc.

Trước khi sửa, kiểm tra git status, commit, project.godot, Docs/DISTRICT_B_PLAYTEST.md, art_source/build_district_b.py, game/city/district_b.gd, game/city/bay_plan.gd và tests/district_b_qa.gd. Đối chiếu bản nền theo mục 0. Nếu chỉ có bản GitHub e63c84a thì chỉ dùng patch đã phát riêng nếu có trên worktree độc lập và xác minh tree. Nếu thiếu patch và thiếu bản mở rộng, chỉ dựng thử module độc lập. Nếu bản đầy đủ đã có thì tuyệt đối không áp lại patch. Không đè công việc đang làm. Không chuyển sang nhánh asset/marina-hands. Không push hoặc merge.

Kiểm tra Blender và Godot bằng dòng lệnh. Nếu có kết nối Blender trực tiếp, dùng để xem scene và chỉnh mẫu. Nếu không, dùng Blender nền với bpy rồi xuất GLB theo quy trình của repo. Chụp ảnh trước khi sửa, ghi hiệu năng và chạy QA làm mốc. Không dừng ở việc đề xuất. Hãy thực hiện từng nhóm, dựng thử một khoang cửa, kiểm tra trong Godot rồi mới nhân rộng.

Giữ nguyên kích thước bản đồ, đường GPS, điểm tương tác, lối vào, lịch NPC, nội thất, Marina và tàu. Không đổi gameplay. Tận dụng model đã có, tăng chiều sâu hình học gần người chơi, kiểm soát vật liệu và ánh sáng. Tránh nhồi đạo cụ và biển quảng cáo. Không thêm asset bên ngoài nếu chưa xác minh giấy phép cho game thương mại, nguồn và yêu cầu ghi công.

Sau mỗi nhóm, xem git diff, xuất đúng cờ, import, chạy QA và đối chiếu cùng camera. Nếu không thể kiểm tra bằng mắt, báo rõ và tiếp tục các việc độc lập có thể làm. Kết thúc bằng file đã sửa, ảnh trước/sau, cách tái tạo, kết quả kiểm tra thực tế, phần chưa đạt và cách hoàn tác từng nhóm mà không mất thay đổi của người khác.
~~~

## Prompt riêng nếu muốn duyệt từng phần

**A · Chỉ làm mẫu mặt tiền**

~~~text
Đối chiếu ảnh V03 và quy ước đồng bộ với khu A. Chỉ sửa một khoang cửa tầng trên và một đoạn mái đón Second Chance trong HarborFront. Dùng Blender bpy, giữ đúng offset (17,24). Lấy kích thước từ script hiện có. Làm hốc kính, gờ đá có bevel nhỏ, nẹp đồng, bóng mặt dưới và khung có độ dày. Khớp lại panel Godot nếu cần. Giữ cửa (47.5,59), biển chính và bảng giờ. Xuất street-only, kiểm tra góc 1 và 76 của file review cùng ảnh trong game ở 15:00 và 19:00. Dừng sau mẫu để tôi duyệt, chưa nhân rộng.
~~~

**B · Chỉ làm phố chợ và nền**

~~~text
Tập trung vào 4 căn phía tây quanh Barry. Giữ diện tích sử dụng, tạo khác biệt bằng đường mái và bóng hiên thay vì thêm bảng chữ. So chéo PierShops và HarborFront để không dựng trùng. Chỉnh shader lát đường để giảm lặp, giữ la bàn và đường nối 20 m. Không thay casino, skyline hoặc số NPC. Kiểm tra đường di chuyển và chụp góc 26, 51, 76.
~~~

**C · Chỉ làm hậu cảnh**

~~~text
Giữ vòng quay Chartwell, thay đổi có chọn lọc hình khối và tỷ lệ sáng của nhóm nhà ngay sau nó. Dùng Blender script với --skyline-only. Tạo khác biệt rõ giữa arcade bờ nước, khách sạn giữa và cao ốc xa. Kiểm tra khung trời từ X=17,25,33 tại Z=126. Không thay vật liệu nước nếu chưa có bằng chứng phản chiếu lệch. Đối chiếu trước/sau, đếm tam giác, kiểm tra hiệu năng và xác nhận các GLB khác không bị ghi lại.
~~~
