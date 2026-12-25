# Repository audit

Ngày kiểm tra: 2026-12-25 · Nhánh: `dev` tại `1b20df5` · Chỉ đọc, không sửa hay xóa file nào hiện có.

**Kết luận: không có vấn đề Critical.** Pipeline asset được phép triển khai tiếp. Trước khi phát hành thương mại phải xử lý nhóm High về giấy phép.

## Tổng quan

| Mục | Kết quả |
|---|---|
| Remote | `VietCodeBug/Trading_Game`, **công khai**, nhánh mặc định `main` |
| `main` và `dev` | `dev` đi trước 38 commit, `main` không có commit riêng: fast-forward được |
| `docs` và `dev` | Đã tách: `docs` có 11 commit riêng, `dev` có 56 commit riêng |
| Engine | Godot 4.7 trong `project.godot`; tài liệu và launcher dùng 4.7.2 |
| Renderer | Forward Plus, MSAA 3D 4x |
| Scene chính | `res://game/city/margin_bay_city.tscn` |
| Quy mô | 1.020 file, 1.188 MB ở `dev`; GitHub báo khoảng 753 MB cho repository |
| GitHub Actions | Chưa có workflow và chưa có lần chạy nào trước nhánh này |
| Test | 22 script `tests/*.gd`, chạy thủ công |
| Công cụ Blender | 18 script Python ở gốc `art_source/` cùng bộ `art_source/ian_v2/blender/`. Các script mới ghi Blender 4.3, một nhóm cũ ghi 5.2 |
| `AGENTS.md`, `CLAUDE.md`, `LICENSE` | Không có |

## Critical

Không có. Quét các mẫu khóa phổ biến (AWS, GitHub, Google, Slack, OpenAI, JWT, private key, gán mật khẩu) trong file text của `dev` không thấy kết quả nào.

## High

| # | Vấn đề | Bằng chứng | Đề xuất |
|---|---|---|---|
| H1 | Chưa rõ nguồn và quyền thương mại của model nhân vật gốc | `3D/`, `3D/MINA/`, `3D/SCAN/` không có file nguồn. IAN là nhân vật chính và bản V2 dẫn xuất từ `3D/base_basic_pbr.glb` | Chủ dự án ghi công cụ tạo, gói dịch vụ và điều khoản vào `3D/SOURCES.md` |
| H2 | Hai bài nhạc không có hồ sơ giấy phép | `slay_the_bells.ogg`, `steady_flame.ogg`, ghi nghệ sĩ "VibeMusic" trong `sound_manager.gd` | Bổ sung giấy phép hoặc thay trước khi phát hành |
| H3 | Repository công khai nhưng không có `LICENSE` | GitHub trả về `license: null` | Chủ dự án quyết định: chuyển riêng tư hoặc công bố điều khoản |
| H4 | Asset lớn nằm trực tiếp trong Git, không dùng LFS | `3D/MINA/base_high_pbr.glb` nặng 94,5 MB, sát mức chặn 100 MB mỗi file của GitHub | Lên kế hoạch LFS cho file mới. Không viết lại lịch sử nếu chưa được duyệt |

## Medium

| # | Vấn đề | Bằng chứng | Đề xuất |
|---|---|---|---|
| M1 | Bảy model lớn không thấy tham chiếu theo đường dẫn đầy đủ, khoảng 428 MB | `3D/MINA/base_basic_shaded`, `base_high_pbr`, `base_high_shaded`; `3D/SCAN/base.obj`, `base_high_shaded`; `3D/base_high_pbr`, `base_high_shaded` | Xác nhận với người làm nhân vật rồi mới chuyển sang kho nguồn. Đường dẫn ghép lúc chạy có thể không bị quét thấy |
| M2 | `3D/` và `Art/` không có `.gdignore` | Godot import cả các bản scan lớn | Chỉ thêm sau khi tách những file game đang nạp trực tiếp, ví dụ `base_basic_pbr.glb` |
| M3 | Đường dẫn gắn với một máy | `PLAY_BROKE_TRADER.bat`, `Docs/QA_DISTRICT_A.md`, ba script `build_district_a_*.py` (`d:/Ark1/Project2`), `generate_audio_pack.py` | Đổi sang đường dẫn tương đối hoặc biến môi trường |
| M4 | Hai phiên bản Blender | 4.3 và 5.2 trong `art_source/` | Pipeline mới ghim 4.3.2. Script 5.2 cần được thử riêng |
| M5 | Tài liệu thiết kế nằm ngoài `dev` | Quy hoạch A–D (`16_MARGIN_BAY_DISTRICTS_VI.md`) chỉ có ở nhánh `docs` | Lên kế hoạch hợp nhất `docs` vào `dev` |
| M6 | Vị trí quán cà phê chưa thống nhất | Tài liệu trên nhánh `docs` đề xuất quán ở khu B trong V3. Nhiệm vụ hiện tại yêu cầu khu C | Chủ dự án chốt trước khi đặt vào map |
| M7 | Không có kiểm thử tự động | 22 script QA nhưng không có CI | Phase 5, sau khi nghiệm thu Blender |

## Low

| # | Vấn đề | Bằng chứng | Đề xuất |
|---|---|---|---|
| L1 | Trùng lặp nhỏ | 3 nhóm file giống hệt, tổng khoảng 0,5 MB | Không cần xử lý ngay |
| L2 | Link giấy phép trỏ sai chỗ | `anim_lib/README.md` ghi CC0 nhưng dẫn tới repository của bên khác | Dẫn thẳng tới trang của Quaternius |
| L3 | Không có `.gitattributes` | Máy Windows cảnh báo đổi LF sang CRLF | Thêm quy tắc `eol=lf` cho script |
| L4 | Dependency thiếu trong prototype | `Art/Prototypes/Marina/bake_elbows.gd` nhắc `res://tracks.json`; script tự ghi file này | Không ảnh hưởng game |
| L5 | Email cá nhân của tác giả hiện trong lịch sử commit công khai | Metadata commit | Dùng địa chỉ `noreply` của GitHub cho commit sau |

Không có cache, log, build output hay file tạm bị commit. Mọi file `.import` đều có file nguồn. Ngoài L4, mọi đường dẫn `res://` viết trực tiếp trong code đều tồn tại.

## Asset đã có hồ sơ nguồn

| Asset | Nguồn | Giấy phép ghi trong repository |
|---|---|---|
| `game/assets/counters/` | Poly Haven | CC0 |
| Xe trong `bay_fleet.glb` | Rgsdev | CC0 |
| Shiba, Fox, thư viện hoạt ảnh | Quaternius | CC0 |
| Mây `cumulus.png` | Poly Haven | CC0 |
| `game/assets/harbor/`, trừ mây | Tự dựng bằng `art_source/` | Bản gốc của dự án |

## Giới hạn của lần kiểm tra

- Chưa mở project bằng Godot, nên chưa xác nhận scene và script chạy được.
- Chỉ quét secret trên `dev` hiện tại, chưa quét toàn bộ lịch sử và các tag lưu trữ.
- Giấy phép được đối chiếu theo tài liệu trong repository, chưa xác minh với từng tác giả.
