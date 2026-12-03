# 01 — Releases and playable milestones

V1 = internal vertical slice, not public. V2 = itch.io downloadable Windows mini-campaign. V3 = complete game. Version names are product milestones, not engine versions.

| Feature | V1 internal | V2 itch.io | V3 full |
|---|---|---|---|
| Playtime target | 30–60 min | 3–5h | 12–20h |
| Calendar target | 3 playable days | 10–14 days | 35–60 days |
| Map | 5 compact locations | 8 locations | 15 locations |
| Homes | Empty poor rental | Poor + studio | 5 housing tiers |
| Jobs | Cleaner, dishwasher | + warehouse, delivery, construction | + 3 jobs |
| Markets | Forex, Gold | + Oil, Crypto | All; richer events |
| NPC | IAN + four reference NPCs + Gus, Rita and shopper variants | + technician, pawn clerk, neighbor, mentor | 20 named NPC target |
| Content | Q_001–Q_009 | Q_001–Q_016 | Q_001–Q_024 |
| Events | 12 authored scenarios | 32 cumulative | 80 target, expand after QA |
| End | Day-3 report/test completion | Studio & emergency reserve victory, or recoverable ending | 3 final endings + sandbox |
| Save | One local slot + auto | 3 slots, backups | Versioned profiles |
| Build | Debug tools, scenario picker | Release build, no exposed debug | Full release |

## Item production count
V1: 49 SKUs; V2: 87 cumulative SKUs; V3: 110 cumulative SKUs in the current baseline. SKU count is not unique mesh count. See 06_ITEM_CATALOG.md.

## V1 mandatory test flow
0–5 min: IAN arrives with suitcase, $350 cash, no account, phone, meet Ledger, sign lease. 5–15 min: clean 6 trash piles, buy essentials and used PC kit, physically place bed/desk/chair/monitor, install parts. 15–25 min: eat, trade tutorial, choose manual close or SL/TP. 25–40 min: independent seeded market reversal; player may lose or preserve profit, then clean streets and shop at discount rush. 40–60 min: pay the first utility bill (due Day 3) or arrange extension, buy/repair an upgrade, sleep and review Day 3 summary. QA scenario picker can force account liquidation independently of normal campaign.

V1 success gate: start with nothing and see a finished personal setup; earn money through active work; demonstrate a trade win/loss and zero-account recovery; use a store, food, sleep and rent; survive the crowd event. At least two visually distinct PC/furniture variants. No unfinished visible buttons.

## V2 itch.io mini-campaign
Title screen, controls/settings, tutorial, full save/reload, 8 locations, all five jobs and four market categories, 32 events, pawn shop, two housing tiers, PC repairs and upgrades, 16 missions, mini-ending and optional continuation. Target: player leaves first rental for a studio, has $250 emergency cash and no overdue rent; alternative completion after a stabilization plan and a smaller home if the player chooses it. No required trading win. If needed the story waits beyond day 14. Show recap (days, wages, trading P/L, bankruptcies, favorite job, apartment before/after). Optional sandbox limited to V2 content, not a promise of V3.

Windows x64 desktop target; offline play; keyboard/mouse first; English UI, localization keys for all text; controller support not promised. itch.io distribution proposed as zip containing executable and required files, README/controls, license notices, version and known issues. Store page: accurate screenshots from actual build, short trailer from actual gameplay, explicit fictional-market disclaimer, content note for cartoon scuffles, test-supported hardware requirements. Price/free-demo choice remains open; do not publish without owner approval.

## V3 full
Five tiers of housing (poor rental, studio, modern apartment, penthouse, mansion); office as separate career location. Eight jobs, 15 locations, larger PC/furniture/clothing catalog, wealth losses and resale, social media satire, independent trading workspace, 3 endings. Target 80 events; catalogue V2 rows are implementation-ready baseline, remaining expansion must be authored and approved before production. Not a giant city or MMO.

## NPC gate (v2.1)
V1 must pass QA_NPC_01–15 in 12_NPC_ENCOUNTERS_QA.md: meaningful schedules, limited factual memory, responsive service dialogue, safe crowd behavior, no duplicate payments, no hidden knowledge of private trading results. V2 adds QA_NPC_16–19; V3 adds QA_NPC_20. These deepen existing content, not extra locations or mandatory missions.

## Release gate
V1: all P0 QA cases pass, owner reviews playable sequence. V2: all V1 and V2 tests, no critical/high defects, clean installation, offline operation, tested saves, real gameplay capture, asset license manifest. V3: full chapter and all ending routes verified. Never infer quality from number of assets or lines of code.
