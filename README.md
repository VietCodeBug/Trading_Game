# BROKE TRADER — Game Design Documentation

<img src="game/assets/branding/broke-trader-logo.png" width="256" alt="Logo Broke Trader">

[**Xem 6 ảnh Margin Bay**](Docs/Margin-Bay/README.md) · [Video MP4 · 7 giây](Docs/Margin-Bay/Margin-Bay-Timelapse.mp4?raw=true)

[![Mây trôi trên bến cảng Margin Bay](Docs/Margin-Bay/sky.gif)](Docs/Margin-Bay/README.md)

> Working title: **BROKE TRADER**  
> Repository: `VietCodeBug/Trading_Game`  
> Document set: Gameplay Design / GDD  
> Status: Initial design baseline — Version 1.0

A 3D single-player life-and-trading simulator about a broke beginner who must survive everyday life, rebuild their finances, become a disciplined trader, and reach a defined career ending.

The game is **not an endless idle grind**. It has a finite campaign with a clear final objective, multiple ending outcomes, and an optional sandbox after the credits.

## Chơi District A

Chạy `PLAY_BROKE_TRADER.bat` hoặc mở `project.godot` bằng Godot 4.7.2. Trong game, mở `Esc` → **Phím chơi** để tra điều khiển, hoặc `M` để xem bản đồ từ sân trọ ra các tuyến B–D.

Mở **ShopZone** bằng `P`, chọn đồ, rồi `E` nhận hàng tại Bưu Cục. Về phòng 101, dùng `E` để xem thử chỗ kê hoặc `G` để mở kiện và kê ngay vào một chỗ trống gần đó. Nhắm vào đồ và bấm `F` để dời. Trong chế độ kê, `R` xoay, chuột trái xác nhận và `Esc` hủy. Có thể trang bị ghế xoay, bàn làm việc và tủ hồ sơ để dựng góc làm việc theo ý mình. Rác phát sinh theo thời gian trong phòng và mang được tới thùng chung bằng `E` hoặc `G`.

Luồng mua → nhận kiện → mở → sắp xếp lấy ý tưởng từ vòng giao hàng của *Supermarket Simulator*, quyền tự bố trí nơi làm việc của *Big Ambitions* và cách xem thử vị trí trong *House Flipper 2*. [Nokta Games](https://store.steampowered.com/app/2670630/Supermarket_Simulator/) · [Hovgaard Games](https://steamcommunity.com/app/1331550/eventcomments/601916800388831705/) · [Frozen District](https://www.gamespress.com/en-US/House-Flipper-2-Gets-a-Groundbreaking-Sandbox-Mode)

**Codex: phát triển**

### Phiên EUR/USD và ca quét phố

Tới bàn PC Phòng 101, bấm `E` ngồi rồi `Enter` mở **TradeX**. Chọn **Bắt đầu phiên tập** để dùng tài khoản demo `$20`. MarginNews đăng tin Rumb sau 5 phút game và văn bản sau 35 phút. Có thể rời bàn rồi mở `P` → **TradeX** → **EUR/USD** để kiểm tra giá và biên lai. Phiên demo lưu riêng và tiếp tục được khi mở lại game.

Ở **Sân Big Al**, bấm `E` tại bảng việc, nhặt chổi cạnh kho rồi giữ chuột trái trước ba vệt rác. Quay về bảng để lĩnh `$12` vào ví. [Kế hoạch phiên Forex](Docs/PLAN_2026-12-10_FOREX_PHONE_VI.md) · [Sơ đồ sinh hoạt và hoạt động](Docs/SoDo/README.md)

## Start here

| Document | Purpose |
|---|---|
| [00 — Game Vision](Docs/00_GAME_VISION.md) | High concept, design pillars, tone, audience, and non-goals |
| [01 — Core Gameplay Loop](Docs/01_CORE_GAMEPLAY_LOOP.md) | What the player does minute-to-minute, day-to-day, and week-to-week |
| [02 — Campaign & Progression](Docs/02_CAMPAIGN_PROGRESSION.md) | Chapters, objectives, unlocks, pacing, and campaign gates |
| [03 — Story & Endings](Docs/03_STORY_ENDINGS.md) | Narrative arc, final objective, ending conditions, post-game |
| [04 — Events & Missions](Docs/04_EVENTS_MISSIONS.md) | Main missions, side activities, random events, event rules |
| [05 — Trading Simulation](Docs/05_TRADING_SIMULATION.md) | Simulated markets, trading decisions, risk rules, funded challenge |
| [06 — Life, Economy & Jobs](Docs/06_LIFE_ECONOMY_JOBS.md) | Needs, rent, bills, shopping, jobs, bankruptcy recovery |
| [07 — NPCs, World & Comedy](Docs/07_NPCS_WORLD_COMEDY.md) | Locations, characters, interactions, slapstick and humor rules |
| [08 — MVP & Acceptance](Docs/08_MVP_ACCEPTANCE.md) | MVP boundary, vertical slice, test scenarios, definition of done |

## Design decisions that are already fixed

1. Single-player, 3D, stylized low-poly life simulator.
2. The player begins poor and must balance trading with ordinary life.
3. Trading uses a fictional in-game market simulation. No real broker or real-money connection is part of the MVP.
4. Losing the trading account does not end the game. The player can recover through jobs and ordinary activities.
5. Food, sleep, hygiene, rent, bills, equipment, and cash flow are meaningful gameplay systems.
6. The world is compact: one poor apartment, one small neighborhood, one supermarket, one job area, and one cheap restaurant for the MVP.
7. The campaign has a beginning, middle, and ending. The target is approximately 30–40 in-game days, subject to playtesting.
8. After the ending, optional sandbox play is allowed, but it is not required to complete the game.

## Source-of-truth rules

- These documents define the approved player experience and MVP scope.
- If implementation details conflict with this design, the developer must raise the conflict instead of silently changing the gameplay.
- Numerical values are **initial tuning values**, not immutable truths. They must be data-driven and playtested.
- Any change to the campaign ending, chapter goals, core loop, or MVP scope requires product/design approval.
- A feature is not complete because it exists in code; it must satisfy the acceptance criteria in the relevant document.

## Current status

This is the initial gameplay design baseline. Engine-specific architecture, production estimates, final art specifications, and detailed implementation tickets should be written after the repository's engine and existing project structure have been inspected.
