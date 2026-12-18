# 03 — Systems, rules and balancing

All currency in fictional USD; integers in cents for wallet transactions; prices below are starting tuning values. Use central GameClock, EconomyLedger, Inventory, Housing, MarketEngine, TradingAccount, JobSystem, EventDirector, NPCSchedule, QuestState, SaveService. UI reads snapshots and submits commands; no direct mutation. Each transaction has unique ID and idempotent result.

## Controls and interaction
Third-person movement + optional first-person inspection/PC view; WASD, mouse look, Shift run, E interact, F pick/place where available, Tab inventory, Esc menu. Rebind in V2. Context prompt names item/action/cost; invalid action explains reason. No real-time price movement while game paused; continue when walking, shopping or working. Sleep fast-forwards market with same deterministic ticks and protective orders. Save current seed, clock, chart, positions, inventory, events and quest states.

## Needs and clock
0–100: satiety (higher = fed), energy, hygiene, stress (higher = worse), happiness. Start 75/80/70/15/50. Per game hour awake: satiety -4, energy -3, hygiene -1; physical shifts extra -8 energy/-5 hygiene per shift. Low (<20) reduces sprint/job bonus by max 25%; no death. Sleep 7h restores 75 energy and lowers stress 20; shower +60 hygiene; free tap water +5 satiety; basic meals restore 20–50. Critical state: warning and available recovery options. 1 day ~15 min active play; adjustable testing clock. Store 08–21, jobs 08–20, scheduled market windows shown; no real-world waiting.

## Initial economy
Cash $350, account $0, phone and suitcase owned. Deposit + first rent $100 (Q_001); starter furnishings mattress $18, desk $20, chair $10; starter PC kit $95 includes usable case, PSU, CPU with integrated graphics, board, RAM, storage, monitor, keyboard, mouse. Leaves $107 before groceries and deposit into trading. First weekly rent paid upfront; recurring rent $40 due Day 8 and every 7 days thereafter. First $12 utility bill due Day 3 (service activation); subsequent utilities due every 7 days. V1 debug scenario can advance to Day 8 to test rent arrears. Food $2–7 per serving. Studio $150 deposit + $85 weekly rent; tiers 3–5 rent $180/$400/$800, optional purchase costs tuned later. Rent warnings 24h before due, 2-day grace. Store stock finite during events, normal stock replenishes next day. Resale quote base = 45% of price * condition factor, minimum 10% for usable item; disclose before acceptance. No sale of installed active PC parts while terminal in use. Protect one bed/public terminal access through recovery.

## Item lifecycle
Acquire -> inventory/transport -> place/install -> use -> condition wear -> repair/resell/discard. Stack consumables only with same SKU/state. Furniture uses floor/grid placement, bounds, door path validation, rotate and preview; safe cancel. PC slots: case, motherboard, CPU, RAM, storage, PSU, GPU optional with iGPU, cooling, peripherals; validate socket, RAM type, case size, power budget. Starter kit one purchase but individual parts exist in save. Upgrade does not boost profits or predict future prices. Broken fan produces warning before shutdown; installed protective orders continue server-side within fictional simulation. Mobile terminal V2 allows view/close, not guaranteed connection.

## Trading
All generated price paths independent of player position. FX EUR/USD, Gold XAU (V1); Oil WTI, crypto BTC and fictional meme coin (V2). Deterministic simulation tick; OHLC aggregates; shared quote for chart and fills; quote has bid/ask. Long enters ask/exits bid; short enters bid/exits ask; spread is included in fills, never subtracted twice. Gross P/L = signed quantity × contract multiplier × (exit fill − entry fill), net after explicit commissions and disclosed carry. Balance excludes unrealized P/L, equity = balance + unrealized P/L, margin = entry notional / leverage (initial 10x max, configurable per instrument), free margin = equity − used margin. Commission $0.05 per fill initial. Validate finite inputs, positive quantities, minimum size, adequate margin, stop/target direction. Allow no SL or TP with warning; never automatically change orders. Stop orders execute at next eligible quote and may gap; explain in ledger. Margin warning at equity/used margin <= 100%, liquidation at <=50%; close largest margin position first until recovered; trading account floor zero with explicitly logged fictional debt waiver. No auto deduction from wallet. Deposits/withdrawals explicit; withdraw <= max(0,min(balance,free margin)). Track realized/unrealized P/L, peak unrealized, stop/target, history. On liquidation unlock recovery mission, no forced game over.

Seeded reversal test: long quantity 1, multiplier 1, entry 100, peak bid 130, next bid 85. Unrealized +30 -> -15 before fees. If TP 125 hit, exit there or next quote; if no SL, position remains exposed. Use small fixed test scenarios separately from normal market. No hidden manipulation.

## Jobs
| ID | Release | Gameplay | Base + bonus | Failure |
|---|---|---|---|---|
| JOB_CLEAN | V1 | sweep 5 marked patches, collect 6 litter, empty bin | $12 + $3 | partial pay proportional to tasks |
| JOB_DISH | V1 | wash 8 dirty plates, rinse, stack correctly | $12 + $4 | broken plate loses bonus only |
| JOB_WARE | V2 | carry and sort 6 barcode boxes | $18 + $5 | wrong shelf can correct |
| JOB_DELIVERY | V2 | pick 2 sealed bags, read door numbers, deliver | $15 + $6 | return wrong bag, partial pay |
| JOB_BUILD | V2 | carry 5 material packs, stack, clean tools | $20 + $5 | bonus lost for missed target |
| JOB_REPAIR | V3 | diagnose and swap faulty PC component | $25 + $8 | refundable incorrect diagnosis |
| JOB_COURIER | V3 | deliver 3 parcels across expanded hub | $20 + $7 | partial pay |
| JOB_CAFE | V3 | prepare 5 drinks using recipes | $22 + $6 | remake drink |

Active shifts 2–5 min, each advances about 2–3 game hours. At least one shift available daily even at zero money. Emergency access at zero cash: free tap water, loaned work tools, one free emergency meal per day if satiety below 20 and cash insufficient for the cheapest meal, and a guaranteed shift. A no-trade day with two $12 shifts and $8 food yields $16 before rent/utilities; seven days can cover $52 recurring weekly cost. Test actual needs/time pacing; don't claim this is balanced yet.

## Discount rush / slapstick
Announce at 16:00, sale 17:00–18:00, 6–8 shoppers in V1. Each shelf has reserved/available/owned state. Player can grab, shove or use a cartoon punch (short cooldown; zero health damage); NPCs stumble and recover in 1–2 seconds. Contest item uses one ownership transaction. Security gives warning after first aggression, ejects after repeated aggression; no permanent shop ban. Alternative regular-price item remains accessible. No physics impulses can throw quest objects out of map. No real injury, weapons, or gore.

## Save and events
Version schema, atomic temporary-file replace, rolling backup, safe load validation. Event states queued/announced/active/resolved/cooldown; save NPC reservations and stock. One major + one minor event at a time. Important market triggers never inspect current trade direction. Mission deadlines pause or extend during forced interruptions. Debug scenario commands internal only.
