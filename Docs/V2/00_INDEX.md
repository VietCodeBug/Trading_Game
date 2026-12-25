# Trader Life Simulator — Source of Truth

Revision 2.1 | Design baseline | English content and technical identifiers

## Document map
| Document | Owner | Scope |
|---|---|---|
| [01 Release scope](01_RELEASE_SCOPE.md) | Producer, QA | V1 internal, V2 itch.io, V3 full |
| [02 Campaign and gameplay](02_CAMPAIGN_GAMEPLAY.md) | Game designer, programmer | Narrative, missions, chapter gates, endings |
| [03 Systems and balancing](03_SYSTEMS_BALANCE.md) | Gameplay engineer | Interaction, needs, jobs, trading, economy, PC |
| [04 Event catalogue](04_EVENT_CATALOG.md) | Narrative, gameplay | Triggers, choices, comedy, effects |
| [05 Character bible](05_CHARACTER_BIBLE.md) | Character artist, animator | IAN, NPC identities, scripts, outfits |
| [06 Item catalogue](06_ITEM_CATALOG.md) | Prop artist, systems designer | SKU IDs, prices, effects, asset references |
| [07 World and asset production](07_WORLD_ASSET_BIBLE.md) | Environment artist, technical artist | Scale, map, prop models, rig, export |
| [08 UI audio animation](08_UI_AUDIO_ANIMATION.md) | UI, animator, sound | IDs and required states |
| [09 QA and production](09_QA_PRODUCTION.md) | QA, lead | Tasks, checkpoints, acceptance |
| [10 NPC behavior and memory](10_NPC_BEHAVIOR_MEMORY.md) | Gameplay engineer, narrative | State machine, traits, schedules, factual memory, relationships |
| [11 NPC character reactions](11_NPC_CHARACTER_REACTIONS.md) | Narrative, animator | Reaction rules, personalities, English dialogue |
| [12 NPC encounters and QA](12_NPC_ENCOUNTERS_QA.md) | Gameplay, QA | Scene scripts, integration tests, tickets |
| [13 Forex newsroom (VI)](13_FOREX_NEWS_GAMEPLAY_VI.md) | Narrative | Optional broadcast scripts and examples |
| [14 Sống ở Margin Bay (VI)](14_MARGIN_BAY_LIFE_GAMEPLAY_VI.md) | World, gameplay, production | Branch proposal for neighborhood life, work, trading, housing and campaign playtests |
| [15 Ca chơi Margin Bay (VI)](15_CA_CHOI_MARGIN_BAY_VI.md) | Gameplay, narrative | Three connected chapters; [playable offline prototype](../../Prototype/MarginBay-CaiNapHop.html) |
| [16 Margin Bay districts (VI)](16_MARGIN_BAY_DISTRICTS_VI.md) | Level design | Approved concept, compact street plan, buildings and release scope A–D |
| [17 Thiết kế phiên forex (VI)](17_FOREX_CORE_VI.md) | Design, production | Trading-first loop, mind map, research and scope decisions · designed |
| [18 Logic sự kiện hài (VI)](18_COMEDY_EVENT_LOGIC_VI.md) | Gameplay, narrative, QA | Runtime diagrams, six encounters, deterministic fill fixtures · designed |
| [19 Bản itch.io theo lượt (VI)](19_ITCH_RUN_GAMEPLAY_VI.md) | Design, gameplay | Proposed 5-day run mode, room-as-health, simulated economy; separate from the campaign |
| [20 Kịch bản 5 ngày (VI)](20_KICH_BAN_5_NGAY_VI.md) | Narrative | Day-by-day script, rotating landlord secrets, endings, dialogue pool · proposed |
| [21 Quy hoạch khu C và D (VI)](21_QUY_HOACH_KHU_C_D_VI.md) | Level design, production | Shops, routes, activities, build order and opening gates for districts C–D · proposed, pending owner decisions |
| [22 Kho tin và kết quả thử (VI)](22_KHO_TIN_VA_KIEM_TRA_VI.md) | Narrative, gameplay | Ten composable news cards, writing rules, blind-test results · proposed |
| [Concept references](../../Art/References/Characters/README.md) | Art lead | Image manifest and provenance |

## Authority and changes
This V2 folder supersedes Docs/00–08. Keep old documents as historical references. Numeric prices, percentages, time, polycounts and counts are proposals to tune; core identity, style, release boundaries, and player actions are design requirements. Do not silently add scope or substitute a different style. A change to a stable ID requires an explicit migration and changelog entry. Every asset and task has one minimum release: V1, V2 or V3. Each later release includes earlier content.

## Design pillars
1. Rags to riches to rags: assets, clothing and homes reflect actual player choices.
2. Forex decisions drive play: interpret information, size a position, manage exposure or sit out, then review the fill. Life in Margin Bay gives those choices deadlines, a need for cash and a recovery path.
3. Consequences without rigging: market moves independently of the player; no forced bankruptcy or hidden punishment.
4. Comedy through timing, physical reactions, awkward social situations and financial satire.
5. Finite campaign with credits and optional sandbox; never an endless mandatory grind.
6. Visual direction: adult indie simulator cartoon 3D, slightly awkward elongated faces, sleepy expressive eyes, simple shapes, muted colors, matte surfaces, not cute chibi or photorealism.

## Shared IDs
CHR_ = character; Q_ = mission; EVT_ = event; LOC_ = location; IT_ = item SKU; AST_ = model or other art asset; AN_ = animation; SFX_ = sound; UI_ = interface; JOB_ = job; QA_ = test; RX_ = reaction; MEM_ = NPC memory fact; ENC_ = encounter script. Item SKU may map to shared mesh with material variants. No ID reuse after retirement. Documents 10–12 extend and clarify 05; keep release scope in 01. Do not invent new characters or expand maps to implement NPC routines.

## Current implementation status
The branch includes a [turn-based HTML scenario](../../Prototype/MarginBay-CaiNapHop.html). The production game and the event specifications in 17–18 are at design stage. Image concepts are references, not final assets. Engine and target hardware remain to be confirmed.
