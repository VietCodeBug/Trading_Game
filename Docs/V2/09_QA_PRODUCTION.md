# 09 — Production plan, QA and handoff

## Work packages (ordered, parallelize art after style gate)
| Task ID | Release | Owner | Dependency | Deliverable / acceptance |
|---|---|---|---|---|
| DEV_001 | V1 | Lead | none | Choose engine/version; repo structure; playable blank scene, test command |
| ART_001 | V1 | Artist | character bible | IAN orthographic T-pose + materials + rig; approved preview |
| ART_002 | V1 | Artist | ART_001 | Four named NPCs + Gus/Rita/shopper variants; shared rig |
| ART_003 | V1 | Environment | world bible | Rental/hub/store/job/rest blockout and collisions |
| DEV_002 | V1 | Programmer | DEV_001 | Movement/camera/interactions |
| DEV_003 | V1 | Programmer | DEV_002 | Clock, needs, inventory, wallet ledger |
| DEV_004 | V1 | Programmer | DEV_003 | Lease, cleaning, placement, PC installation |
| ART_004 | V1 | Prop artist | catalog | All V1 item SKU art, icons, pivots |
| DEV_005 | V1 | Programmer | DEV_003 | Trading engine, terminal, seeded scenarios |
| DEV_006 | V1 | Programmer | DEV_003 | Cleaner/dish jobs, supermarket checkout |
| DEV_007 | V1 | Programmer | DEV_005/006 | Discount scuffle, rent, events, recovery |
| DEV_008 | V1 | Programmer | DEV_004/007 | Missions Q_001–009, save/report |
| QA_001 | V1 | QA | above | All V1 acceptance below, video |
| DEV_009 | V2 | Programmer | V1 gate | Oil/Crypto, 3 additional jobs, pawn, mobile |
| ART_005 | V2 | Artist | V1 gate | V2 catalog, new locations, supporting NPCs |
| DEV_010 | V2 | Programmer | DEV_009 | Studio, 32 events, Q_010–016, credits |
| QA_002 | V2 | QA | DEV_010 | clean install, full playthrough, save migration |
| REL_001 | V2 | Producer | QA_002 | itch.io zip + actual captures, owner approval |
| DEV_011 | V3 | Team | V2 review | V3 expansion, finale, 80 events target |

## QA matrix (minimum)
| ID | Min | Test | Expected |
|---|---|---|---|
| QA_V1_01 | V1 | New game from suitcase, sign lease | $100 charged once, empty apartment, key |
| QA_V1_02 | V1 | Clean six litter + three patches | objects removed, credit once, saved |
| QA_V1_03 | V1 | Place bed/desk/chair, obstruct door | valid placements persist; invalid rejected |
| QA_V1_04 | V1 | Buy starter kit, swap incompatible RAM | compatibility error; no lost item/charge |
| QA_V1_05 | V1 | Eat/sleep/shower at low needs | correct restoration, no permanent lock |
| QA_V1_06 | V1 | Buy/sell, fee, SL/TP, margin | independent golden test arithmetic, no double spread |
| QA_V1_07 | V1 | Seeded +30 to -15 reversal, no SL | peak/current P/L accurate; same path across choices |
| QA_V1_08 | V1 | Force margin liquidation with $0 wallet | open positions closed, job/food/terminal recovery |
| QA_V1_09 | V1 | Cleaner/dish tasks partial/full | pay once, partial reward, correct progress |
| QA_V1_10 | V1 | 8 shoppers contest last noodles | unique ownership, guard warning/eject, no blocked doors |
| QA_V1_11 | V1 | Save mid-position, mid-event, mid-placement | exact restored clock/seed/state or safe placement cancel |
| QA_V1_12 | V1 | Finish Day 3 on win, loss, no trade | complete report, no forced loss/win |
| QA_V1_13 | V1 | Use debug clock to reach Day 8 rent deadline | reminder, grace, ledger, recovery; no double charge |
| QA_V2_01 | V2 | Four market categories and five jobs | each full loop accessible |
| QA_V2_02 | V2 | Sell monitor and move to studio | no duplicate assets; ledger correct |
| QA_V2_03 | V2 | Miss rent repeatedly | grace, temporary housing and recovery |
| QA_V2_04 | V2 | Complete campaign both routes | credits, optional sandbox |
| QA_V2_05 | V2 | Clean Windows machine offline | starts without network; no exposed debug |
| QA_V2_06 | V2 | Save migration and corrupt save | recover backup or clear error |
| QA_V3_01 | V3 | Luxury expenses then decline in wealth | actual costs, voluntary resale and downsize |
| QA_V3_02 | V3 | All three endings | gates visible, final recap, sandbox |

## Definition of done
Every ticket: ID, release, owner, acceptance, dependencies, status, commit, in-engine evidence, test results, known defects. Status planned -> concept -> implementation -> integrated -> QA -> approved. No fake completion with static mockups. Critical: crash, corrupted save, impossible recovery; high: broken core interactions/economy; neither permitted at gate. Performance goal 60 FPS at 1080p on agreed reference PC, measured later with frame-time, CPU/GPU and crowd count; no claims before measurement. V1 owner reviews 10-minute gameplay capture including apartment, trade, work and sale. V2 store copy/screenshots taken from actual build, no promised V3 content as shipped.
## Open decisions
Engine and baseline PC; store pricing; actual visual review of remaining NPCs; balancing after playable V1. Do not start V3 asset mass production before V1 approval. Numbers are design hypotheses. Image concepts are not production models.
