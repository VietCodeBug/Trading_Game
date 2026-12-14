# Margin Bay · Bảng ảnh tham khảo cho khu A và khu B

[Quy ước cho coder](DISTRICT_AB_STYLE_GUIDE_VI.md) · [Lộ trình khu B](DISTRICT_B_ROADMAP_VI.md) · [Thử nghiệm đồ họa](RESEARCH_DISTRICT_B_RENDERING_VI.md)

**Hướng dựng.** A là phố sinh hoạt, B là cùng thành phố khi đi dần ra biển. Giữ chất liệu tường, kích thước người, tỷ lệ cửa, mặt vỉa hè và màu nắng như A. Để B dễ nhận ra nhờ khoảng trời mở, mái hiên sâu hơn, biển dọc, ánh đồng và mặt nước. Ở cổng vẫn nhận ra quán quen của A khi ngoái lại.

## 1. Chuẩn hình ảnh lấy từ chính game

Mở [shops_pack.glb](../game/assets/district_a/shops_pack.glb) và [script Blender khu A](../art_source/build_district_a_buildings.py). Đặt ShopCoffee cạnh một khoang nhà mẫu của B, cùng nền và nguồn sáng. Dùng ShopDiner đối chiếu gạch, ShopMinaMart đối chiếu tỷ lệ mặt tiền và cửa. Xem từ camera đi bộ trước khi duyệt ảnh từ trên cao.

| Mái vải xanh | Mái vải đất nung | Gạch quán ăn | Nan gỗ tối |
|---|---|---|---|
| ![Vải xanh của A](../game/assets/district_a/shops_pack_tex_awning_emerald.png) | ![Vải nâu đỏ của A](../game/assets/district_a/shops_pack_tex_awning_terracotta.png) | ![Gạch của A](../game/assets/district_a/shops_pack_tex_diner_brick.png) | ![Nan gỗ của A](../game/assets/district_a/shops_pack_tex_walnut_slats.png) |
| Thử ở mái quầy trà | Dùng xen giữa hai mái xanh | Chân tường dãy hàng ăn | Tủ kính Barry, băng ghế |

Mẫu bổ sung trong repo gồm [vữa kem](../game/assets/district_a/apt_a_building_tex_cream_plaster.png), [gạch xám](../game/assets/district_a/shops_pack_tex_charcoal_brick.png) và [vỉa hè](../game/assets/district_a/textures/sidewalk_albedo.png). Màu của ảnh gốc có thể khác thành phẩm do tint, UV và ánh sáng. So kết quả render cùng camera. Không chép thêm bản PNG giống hệt sang thư mục B.

## 2. Bộ ảnh ngoài dự án

Các liên kết **Ảnh** mở đúng khung hình đã chọn trên máy chủ Steam. Bấm tên game để xem bộ ảnh ở trang phát hành nếu đường dẫn ảnh đổi. Cột cuối là cách áp dụng đề xuất cho Margin Bay. Các ảnh chỉ phục vụ quan sát, không đưa vào texture, poster hoặc file phát hành.

### Cổng, mặt tiền và phố có người

| Nguồn và ảnh | Quan sát trong ảnh | Giao việc cho người dựng |
|---|---|---|
| [Alba: A Wildlife Adventure](https://store.steampowered.com/app/1337010/) · [Ảnh 3](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/1337010/ss_36f4c381c6c034debd6509832fe8951ae8b003f6.600x338.jpg?t=1789140377) | Mái ngói, khoảng râm dưới hiên và dải đường sáng dẫn mắt ra biển | **B-04**. Tạo nhịp sáng – râm – sáng ở dãy chợ. Đặt biển vào ô cửa, giữ một khoảng trời nhìn xuyên cuối đường. Dùng tỷ lệ nhà A |
| [The Touryst](https://store.steampowered.com/app/1796410/) · [Ảnh 1](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/1796410/ss_6834302e9b91ed7992309736e1e1fcbac369d724.600x338.jpg?t=1639230671) | Các tiệm cạnh nhau có biển nằm trong từng khoang, dáng mái khác nhau | **B-03/04**. Ở góc xiên phải nhận ra tiệm nào ở trước. Chỉ dùng cách chia khoang. Bỏ hình khối voxel, viền màu dày và số lượng biển của mẫu |
| [Tiny Glade](https://store.steampowered.com/app/2198150/) · [Ảnh 2](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/2198150/ss_6a8c7a510715796a659bd9fd828cc02cf73e11de.600x338.jpg?t=1794648953) | Hai tầng nhà nhô lùi, mái đổ bóng lên chân tường, khoảng sân gom đồ đạc | **B-04**. Chọn một cạnh mái và một vị trí ban công để tạo chiều sâu. Gắn máng nước vào điểm nước chảy. Không mang kiến trúc trung cổ sang phố biển |
| [DAVE THE DIVER](https://store.steampowered.com/app/1868140/) · [Ảnh 2](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/1868140/ss_783e1f6c2d4c358fb494d055c47c0e888922abd5.600x338.jpg?t=1791478061) | Khách nằm dọc quầy, khu phục vụ và vùng ánh sáng phía trên đọc thành ba lớp | **B-10**. Tại quầy trà đặt người bán phía sau, một khách đang nhận đồ và người đợi lệch sang bên. Dùng rig Mina sẵn có. Không sao chép giao diện hoặc phong cách pixel |
| [Beacon Hotel về đêm · Sandor Photography](https://commons.wikimedia.org/wiki/File:Beacon_Hotel_at_Night.jpg) và [Ocean Drive nhìn từ phố · Dough4872](https://commons.wikimedia.org/wiki/File:Ocean_Drive_NB_past_11th_Street_Miami_Beach_at_night.jpeg) | Hai điểm nhìn vào mặt tiền và dọc phố, dùng đối chiếu việc nhận diện biển khách sạn lúc tối | **B-03**. Thử nẹp ngang dưới mái đón và duy nhất một biển dọc trên mặt hông. Chụp trước cửa và từ lối chợ. Giữ chữ Second Chance và thiết kế riêng |

### Trời, biển và nhà sau vòng quay

| Nguồn và ảnh | Quan sát trong ảnh | Giao việc cho người dựng |
|---|---|---|
| [Like a Dragon: Infinite Wealth](https://store.steampowered.com/app/2072450/) · [Ảnh 1](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/2072450/ss_615e436b89587d0685578972f946ee2880bb847b.600x338.jpg?t=1796988960) | Dãy cao ốc gần, dải bờ lùi dần và mây trắng ở xa | **B-06**. Tạo ba khoảng lùi cho nhà bờ đối diện. Chừa một khoảng trũng cho vòng quay. Không đưa độ chân thực của vật liệu mẫu vào khu A |
| [DAVE THE DIVER](https://store.steampowered.com/app/1868140/) · [Ảnh 4](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/1868140/ss_bc9150385c6fcd41ac7195be36597469f54a792c.600x338.jpg?t=1791478061) | Mặt biển sáng gần chân trời, nước tiền cảnh xanh hơn. Bờ cây tạo khung hai bên | **B-01/02**. Kiểm tra độ sâu màu ở 12h. Giữ vùng chân trời mờ có màu, chừa khoảng tối dưới phao. Tránh làm cháy trắng mặt nước |
| [DREDGE](https://store.steampowered.com/app/1562430/) · [Ảnh 1](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/1562430/ss_70f88014423ed93eaa111c0d0daca2c500f76908.600x338.jpg?t=1793158823) | Mặt trời thấp, bóng thuyền có đường viền tách khỏi vệt sáng, bờ xa chìm dần | **B-01/02**. Chụp cùng vị trí lúc 17:30 và 19:00. Giữ một dải phản chiếu đứt quãng. Đừng nhuộm toàn bộ biển màu cam |
| [DREDGE](https://store.steampowered.com/app/1562430/) · [Ảnh 5](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/1562430/ss_e964290b6a6a6941e299ba5be00fd3d98aec6d06.600x338.jpg?t=1793158823) | Nước tối còn phân biệt được tiền cảnh, vùng xanh cạnh tàu và hai khối bờ | **B-02**. Kiểm tra 03:00. Giảm sáng xa trước khi tăng sáng người chơi. Giữ tông biển xanh, bỏ không khí kinh dị |
| [Tiny Glade](https://store.steampowered.com/app/2198150/) · [Ảnh 6](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/2198150/ss_533b0699cd1d6692cfa332f234ce03a36c547480.600x338.jpg?t=1794648953) | Các lớp mái nhà chuyển từ sắc tối sang nhạt ở xa dưới mây hồng | **B-06**. So độ tách lớp bằng ảnh xám. Chỉnh độ đậm của khối xa trước khi thêm cửa sổ |
| [Tiny Glade](https://store.steampowered.com/app/2198150/) · [Ảnh 9](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/2198150/ss_2ec8d6fd1be5aa321e0b82ae33f8a766db94535b.600x338.jpg?t=1794648953) | Mảng tường trong bóng tối vẫn có cạnh đọc được. Một số ít ô sáng chỉ hướng | **B-01/03**. Giữ đèn cửa chính rõ hơn ô kính tầng trên. Đèn phụ không được lấn mặt IAN. Tránh phủ xanh đậm toàn phố |

### Cho chim ăn, câu cá và khoảng nghỉ

| Nguồn và ảnh | Quan sát trong ảnh | Giao việc cho người dựng |
|---|---|---|
| [Alba: A Wildlife Adventure](https://store.steampowered.com/app/1337010/) · [Ảnh 2](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/1337010/ss_ce424baa7b22e8436e71b98b8c4b5c9c151ebb6c.600x338.jpg?t=1789140377) | Lối đi dưới tán cây xen vệt nắng, bóng cây và khoảng đất trống | **B-08**. Đặt vùng rắc hạt trên nền dễ thấy sát ghế, để bóng cây ở rìa. Thử màu lông chim cả trên vệt sáng và trong bóng |
| [Alba: A Wildlife Adventure](https://store.steampowered.com/app/1337010/) · [Ảnh 4](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/1337010/ss_64c4f9dddee83635ad4b8ce2c5a961dcd7269784.600x338.jpg?t=1789140377) | Chủ thể quan sát nằm trong vùng giữa màn hình, cảnh xung quanh vẫn chỉ vị trí | **B-09**. Đặt vật quan sát trong tầm quay của ống nhòm. Khi thoát, người chơi nhận ra vị trí ghế và kè. Không thêm điện thoại thứ hai |
| [WEBFISHING](https://store.steampowered.com/app/3146520/) · [Ảnh 2](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/3146520/ss_93c1c90ce81dbf0fd3ca2aada73e1ff4c5e62a9a.600x338.jpg?t=1728673229) | Dây câu nối trực tiếp tới điểm phao trên nền nước đơn giản | **B-07**. Dây đi từ đầu cần, phao có vành tương phản, vùng nước phía sau yên. Duyệt ở độ phân giải thấp và khi tắt âm |
| [WEBFISHING](https://store.steampowered.com/app/3146520/) · [Ảnh 4](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/3146520/ss_15bdf6913c68f13e4769d950ac563e2d5706022b.600x338.jpg?t=1728673229) | Nhân vật nhìn ra biển từ mép bến, phần trời và nước không bị hộp UI che | **B-07/09**. Giữ khoảng trống quanh tay khi quăng, tránh che phao bằng thân IAN. Giữ lan can và va chạm của game |

## 3. Sáu ảnh cần dựng lại trong game của mình

| Ảnh đích | Bố cục và phép thử |
|---|---|
| V01 · Từ đồng hồ nhìn về nam | Mép dưới còn vỉa hè A, giữa là người qua cổng, xa là đầu phố chợ. Nhìn ảnh thu nhỏ vẫn chọn được lối đi |
| V02 · Từ trong chợ nhìn ngược | Qua cổng thấy tháp đồng hồ. Đặt ghế ParkBench làm mốc tỷ lệ. Không để hai loại chữ hướng dẫn cạnh nhau |
| V03 · Từ X=25 Z=45 nhìn về casino | Bên phải là biển dọc, điểm sáng tiếp theo là mái đón, giữa là lối bộ hành. Chỉ dẫn đọc được khi chưa bật GPS |
| V04 · Đứng trước quầy trà | Thấy bàn tay người bán, mặt quầy, khách đợi và khoảng để đi ngang. Chụp lúc có khách cao điểm |
| V05 · Từ bến nhìn vòng quay | Lan can ở dưới, phao nằm trên nước nếu đang câu, vành quay có khoảng trời riêng. So 12h, 19h và 03h |
| V06 · Từ ghế nhìn đàn chim | Đọc được khoảng đất có hạt, bóng cánh và lối người chạy ngang. Không dùng icon nổi trên từng con |

Nếu hụt chất lượng, thử lần lượt hình khối khi tắt texture, vật liệu dưới ánh sáng trưa, ánh sáng chiều tối rồi mới thêm người và đặc hiệu. Lưu cặp trước/sau cùng độ phân giải. Mỗi ảnh duyệt ghi mã V, ảnh tham khảo đã dùng, một chi tiết đã học và một chi tiết chủ động bỏ để giữ phong cách khu A.

### Nguồn và phạm vi sử dụng

Tra cứu ngày 14/12/2026. Tên tác giả dự án theo trang Steam. Ảnh của các game thuộc chủ sở hữu tương ứng. Các liên kết Wikimedia dẫn đến trang ghi tác giả và điều kiện sử dụng của từng ảnh. Tài liệu này chỉ dẫn nguồn ngoài, không tải lại ảnh bên thứ ba vào Git. Các mẫu hiển thị trực tiếp ở đầu trang là texture khu A đang có trong repo.

- [Alba: A Wildlife Adventure](https://store.steampowered.com/app/1337010/) · ustwo games
- [The Touryst](https://store.steampowered.com/app/1796410/) · Shin'en Multimedia
- [Tiny Glade](https://store.steampowered.com/app/2198150/) · Pounce Light
- [DAVE THE DIVER](https://store.steampowered.com/app/1868140/) · MINTROCKET
- [Like a Dragon: Infinite Wealth](https://store.steampowered.com/app/2072450/) · RGG Studio
- [DREDGE](https://store.steampowered.com/app/1562430/) · Black Salt Games
- [WEBFISHING](https://store.steampowered.com/app/3146520/) · lamedeveloper
