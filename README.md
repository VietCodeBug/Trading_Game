# BROKE TRADER — Game Design Documentation

> Working title: **BROKE TRADER**  
> Repository: `VietCodeBug/Trading_Game`  
> Document set: Gameplay Design / GDD  
> Status: Initial design baseline — Version 1.0

A 3D single-player life-and-trading simulator about a broke beginner who must survive everyday life, rebuild their finances, become a disciplined trader, and reach a defined career ending.

The game is **not an endless idle grind**. It has a finite campaign with a clear final objective, multiple ending outcomes, and an optional sandbox after the credits.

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
