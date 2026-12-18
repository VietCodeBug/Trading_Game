# 12 — NPC Encounter Scripts, Reactions and Acceptance
Revision 2.1 | Scene authoring + QA

Use existing event and quest IDs. ENC IDs are encounter sequences within existing missions/events, not extra main missions or event-count inflation. Every encounter has start, cues, optional choices, effects, abort and save behavior. V1 scripts use existing 5 locations and catalog; V2/V3 callbacks expand without forcing losses. Quotes refer to 11 reaction lines.

## ENC_001 — First rental (V1, Q_001/Q_002)
Setup: Day 1, IAN arrives with suitcase, Ledger available in lobby. Ledger notices suitcase, RX_LED_01. Player choices Inspect / Accept / Decline. Inspect shows room dirt and contract; accept charges $100 exactly once and hands key using AN_HANDOFF; decline no fee, can retry. Q_002 trash and sweep, Ledger sees completion RX_LED_03, rent credit $5 once. If player leaves mid-dialogue, return to available lease offer. Save lease transaction and quest flags. Do not auto teleport into furnished room.

## ENC_002 — The first job (V1, Q_007/JOB_CLEAN)
Player meets Al; RX_AL_01; accept or decline. Loan broom, target patches/litter, optional puddle EVT_PUDDLE. Al reacts only if nearby or job report records splash (report cannot claim visual witness). Completion shows base + earned bonus and updates actual cash. On returning another day, choose repeat greeting or milestone line RX_AL_08 after 3 completed shifts (tuning). If player has voluntarily told Al about a loss, RX_AL_07 instead. No mandatory shaming. Abort pays earned partial work, returns loan tool. Save task counts and payment ID.

## ENC_003 — Noodle war (V1, Q_008/EVT_SALE/EVT_NOODLE/EVT_CART)
16:00 phone notice; 17:00 Mina announcement RX_MIN_02, Gus RX_GUS_02. Spawn 2 calm, 3 rush, 1 confused shopper minimum; up to 8 total. Establish finite stock, queue and visible alternative food. Rush shoppers target nearest eligible SKU; calm waits; confused checks signs. Shelf reservation expires after 3 real seconds while active game unless committed; if contested, deterministic claim order by contact time + stable entity ID tie-breaker. Player can grab, give up, queue, shove or cartoon punch. Guard only reacts to intentional aggression, not cart accident. First confirmed aggression -> warning; second after warning -> safe escort, no injury, release basket reservations, refund any uncommitted checkout. Paid goods never confiscated. NPCs stumble for 1–2s, no permanent ragdoll. End at time or stock exhaustion, clear locks; Q_008 succeeds by safe exit or purchase; regular food/coupon remain. Save event seed, stock, ownership, warning count and state. If no safe path, recover to nearest valid nav anchor.

## ENC_004 — The unrealized millionaire (V1/V2, EVT_REVERSAL/EVT_MARGIN/EVT_SCREENSHOT)
Market fixture rises then reverses independent of player's choice. IAN sees floating profit; player may emote, close, set protection or walk away. If player leaves, simulated ticks continue, unless paused. On return, show peak vs current/realized P/L, fees and margin. No forced trade or crash. If IAN tells HypeKid about unrealized win, RX_HYP_05; if later explicitly discloses loss, RX_HYP_07. If no disclosure, HypeKid cannot know. Liquidation shows recovery options and optional job; Ledger only knows own bills. V2 screenshot is voluntary and tagged unrealized. Save seed and order history, memory disclosure separately.

## ENC_005 — Chef's plate tower (V1, JOB_DISH/EVT_DISH_TOWER)
Rita explains wash/rinse/stack; player controls each plate. On break RX_RIT_03, short SFX_BREAK, remove broken plate and replenish task if necessary. Base pay not erased for minor break; bonus capped, no debt. At low satiety and insufficient cash, player can request emergency meal, grant once/day; show reason if not eligible. Player can leave without buying expensive meal. Save plate progress, meal day flag, wage transaction.

## ENC_006 — Door knocking / bills (V1 reminder, V2 hiding)
Due Day 3 utilities and Day 8 rent per 03. Ledger knocks during available round; if player mid-order confirm, show notification and defer interruption. Player pay, negotiate, decline; on refusal actual bill remains. V2 hide choice: close door, crouch animation (AN_HIDE), Ledger leaves notice, not magically cancels bill. If first extension accepted, store new due time and plan; repeated missed payment follows recoverable housing rules. Save notice delivery, extension and transaction. No repeat payment.

## ENC_007 — Old PC sounds like a jet (V1, EVT_PC_FAN)
Used PC condition warning, fan SFX loop, IAN tired face. Inspect condition, replace fan/repair if eligible, or continue with disclosed risk. If terminal becomes unavailable, protective orders still execute. No random price rewrite. V1 use counter and loaned screwdriver; V2 Patch gives RX_TECH_01/03. Restore functionality on valid install. Save hardware condition and installed instance IDs.

## ENC_008 — Goodbye setup (V2, Q_013/EVT_PAWN)
Barry sees specific owned item only when presented. Quote uses economy formula, show effect on chart panels. Player accept or decline. If accept, transaction removes exact item instance and credits cash once, memory MEM_PC_SOLD. If IAN returns with same instance later, callback only if actually repurchased; same SKU alone is insufficient. Keep public terminal fallback. Big Al doesn't learn sale unless told. Save sale/rebuy lineage. No forced selling.

## ENC_009 — The suit and the broom (V2+, JOB_CLEAN; V3 EVT3_CELEB)
Al sees IAN wearing IT_CLOTH_SUIT/IT_CLOTH_SUIT_LUX and offers RX_AL_09. If he remembers public boast or disclosure and subsequent return, V3 RX_AL_10; otherwise use outfit-only line. Job reward unchanged. Player can ignore joke, change clothes or start work. Optional photo-worthy gag: serious-looking suit and broom animation; no unrequested camera freeze.

## ENC_010 — Moving day (V2, Q_015/EVT_ROOM_MOVE)
Ledger explains lease/deposit and recurring costs; inspect studio, keep current rental or move. Item transfer packs only owned items, validates new placement, returns misplaced furniture to storage. Ledger remembers prior tier and celebrates or jokes based on actual history. Nora may react only if directly told or witnesses move. Save move transaction and inventory, no duplication on reload.

## ENC_011 — Rival's downfall (V3, EVT3_RIVAL_LOSS)
Authored HypeKid loss occurs on independent story schedule, not as consequence of player trades. Player encounters him at job board; he asks about vacancies, RX_HYP_11. Player helps, teases gently or ignores. Optional favor +trust once, no financial transfer unless explicit confirmation. HypeKid remains available in future. Do not mock workers.

## ENC_012 — Final Bell callbacks (V3, Q_023/Q_024)
Assemble recap from actual ledger and known personal history; no invented bankruptcies. Ledger acknowledges rent record, Al shift count, Mina first sale, HypeKid public story, Alex office report. NPCs speak only if present and relevant. Ending eligibility follows 02, not arbitrary hidden relationship penalty. Player can leave before confirmation, resume later. Credits and sandbox unlock exactly once.

## Technical acceptance tests
| Test ID | Min | Setup | Expected |
|---|---|---|---|
| QA_NPC_01 | V1 | Talk to Ledger before and after lease | correct line and key, charge once |
| QA_NPC_02 | V1 | Realize profit privately, visit HypeKid | no profit-specific bark |
| QA_NPC_03 | V1 | Explicitly tell HypeKid unrealized win then close | remembers claim, does not treat as realized |
| QA_NPC_04 | V1 | Complete shift twice, reload | correct count; wages and trust once |
| QA_NPC_05 | V1 | Open/close dialogue repeatedly | no trust farming or repeated greeting |
| QA_NPC_06 | V1 | Accidental collision then intentional shove | accidental no warning; intentional warning |
| QA_NPC_07 | V1 | Second aggression, guard escort | safe exit, no lost paid items, return allowed |
| QA_NPC_08 | V1 | 8 shoppers target last SKU | one reservation/owner, no stock underflow |
| QA_NPC_09 | V1 | Save mid crowd after warning | stock/guard/mood restored, no duplicate payment |
| QA_NPC_10 | V1 | Player leaves area during NPC approach | reservation cleared; no infinite chase |
| QA_NPC_11 | V1 | Clock passes closing hour during service | complete transaction safely, then close |
| QA_NPC_12 | V1 | Low trust, zero cash and low satiety | job and eligible emergency meal still available |
| QA_NPC_13 | V1 | Interact during active trade confirmation | ambient bark deferred, market unchanged |
| QA_NPC_14 | V1 | Repeat same event 3 times | cooldown and nonrepeat variants or silence |
| QA_NPC_15 | V1 | Offscreen NPC schedule advances | single logical instance, next location correct |
| QA_NPC_16 | V2 | Sell expensive monitor, rebuy different instance | callback based on actual item identity |
| QA_NPC_17 | V2 | Wear suit and take job without boasting | outfit joke only, not invented wealth |
| QA_NPC_18 | V2 | Move home and reload | correct prior/current tier, assets transferred once |
| QA_NPC_19 | V2 | Memory expires after 7 days | no stale callback, persistent records intact |
| QA_NPC_20 | V3 | Three ending routes with divergent history | recap matches facts, no required failure |

## Designer/animator handoff
For each named NPC provide neutral, happy, annoyed, surprised and sympathetic/embarrassed face controls as appropriate, unique idle posture and shared talk/hand-off clips. Capture in-engine: Ledger offer/pay/late; Mina sale; Al first and repeat job; HypeKid brag/panic; Gus warning/escort; Rita dish reaction; crowd recovery. Verify mouth/eye proportions against concept art. Do not create 20 separate custom animation rigs. Dialogue data and reaction rules must be editable without recompilation when engine permits.

## Implementation tickets
NPC_001 shared schedule/state machine; NPC_002 event/evidence filter; NPC_003 bounded memory/save; NPC_004 reaction selector and cooldown; NPC_005 localization dialogue; NPC_006 V1 named services; NPC_007 crowd ownership and guard; NPC_008 integration/QA; NPC_009 V2 NPCs and callbacks; NPC_010 V3 public/office/ending. V1 dependencies: GameClock, Interaction, EconomyLedger, JobSystem, EventDirector, SaveService, character rig. No online AI dependency. Before adding more lines, owner reviews V1 capture and whether jokes become repetitive.
