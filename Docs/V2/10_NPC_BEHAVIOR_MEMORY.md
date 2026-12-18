# 10 — NPC Behavior, Personality, Memory & Social Simulation
Revision 2.1 | Authoritative extension of 05_CHARACTER_BIBLE | Offline, deterministic where testable

## 1. Product objective
NPCs are recurring people, not quest dispensers. IAN must recognize their routines, voices and silhouettes. They react to what they actually see, hear from IAN, or know through their own business. They remember meaningful history: first rental, completed shifts, repayment, public boasting, witnessed scuffles, and selling a formerly prized monitor. They do not read the player's private balance. Humor targets contradiction and timing, not poverty or occupation.

No LLM, online service, voice synthesis dependency, needs simulation for every NPC, permanent combat or relationship romance is required. Use authored dialogue, finite states, lightweight memory and data-driven reactions. V1 must already feel alive, not merely unlock V2 systems.

## 2. Personality data
Traits are stable 0–100 tuning values, not diagnoses. Order: warmth / patience / humor (dry or expressive as defined in 11) / competitiveness / strictness / sociability. Do not combine traits into a single good/evil score.

| ID | Warmth | Patience | Humor | Competition | Strictness | Social | Design consequence |
|---|---:|---:|---:|---:|---:|---:|---|
| CHR_LEDGER | 35 | 65 | 80 | 15 | 90 | 30 | dry jokes, consistent lease rules |
| CHR_MINA | 65 | 35 | 75 | 55 | 65 | 85 | fast announcements, reacts to disorder |
| CHR_BIG_AL | 70 | 60 | 90 | 30 | 55 | 80 | teasing, dependable shift access |
| CHR_HYPE | 40 | 20 | 75 | 95 | 15 | 95 | boasts, rivalry, excuses; no trading power |
| CHR_GUARD | 40 | 70 | 25 | 15 | 95 | 35 | warning before ejection, reset |
| CHR_CHEF | 70 | 25 | 65 | 20 | 80 | 55 | hurried but kind, emergency meal |
| CHR_SHOPPER | 45 | 40 | 45 | 70 | 40 | 45 | discount contest, archetype variants |
| CHR_TECH | 65 | 80 | 75 | 25 | 70 | 70 | diagnosis, honest quotes |
| CHR_PAWN | 45 | 80 | 80 | 50 | 75 | 60 | remembers purchases, consistent quote |
| CHR_NEIGHBOR | 65 | 35 | 80 | 85 | 50 | 90 | curious, discounts, noise complaints |
| CHR_MENTOR | 70 | 95 | 80 | 10 | 60 | 40 | quiet humor, never forces trades |
| CHR_AGENT | 55 | 65 | 50 | 65 | 80 | 85 | sales enthusiasm, disclose costs |
| CHR_ASSIST | 70 | 75 | 45 | 30 | 80 | 55 | ledger-focused, professional |

IAN is player-controlled; no hidden NPC personality score overrides player choices. Expressions reflect input, needs and observed events. Do not auto-spend money, trade or punch due to an emotion. In V1, traits inform authored rules; only V2+ may use weighted selection for richer ambient behavior.

## 3. Runtime state and schedule
Per named NPC: npc_id, location_id, anchor_id, current_state, schedule_slot_id, mood, trust, annoyance, familiarity, recent_memory_ids, persistent_flags, active_dialogue_id, active_event_id, reservations, cooldowns, rng_state. Values are bounded. Crowd uses temporary per-entity state and no global memory in V1. Named IDs and spawn instance IDs differ.

Primary state machine:
OFF_DUTY -> TRAVEL -> IDLE/WORK -> APPROACH -> INTERACT -> RESUME.
Interrupts: NOTICE -> REACT -> RECOVER -> RESUME; QUEUE -> REACH -> CLAIM -> CHECKOUT; GUARD_WARN -> GUARD_ESCORT -> RESET. Flee/leave is only for safe exit, not permanent hostility. Interaction and task locks have timeout; on failure release held resources, resume nearest valid anchor. No collision-based softlocks.

Priority: safety/recover > mandatory quest transaction > active event action > player interaction > work/schedule > ambient social. Guard response may interrupt optional shopping, never a payment confirmation. NPC cannot be in two locations or hold two exclusive jobs at once. Clock paused = timers paused. Offscreen simulation updates by clock slot and resolved transactions, not physics.

### Schedule rules
Use existing LOC IDs; no additional V1 map. Each slot has start/end in game time, target anchor, task, availability, interruptibility. Opening hours remain as 03. Critical NPC off duty: phone message tells next slot; next-day access or alternate kiosk if required. No story lock from missed appointment.

| ID | Routine (local game time) | Work / idle |
|---|---|---|
| CHR_LEDGER | 08–10 rental lobby; 10–16 offscreen; 16–18 rent rounds | check clipboard, knock, return to lobby |
| CHR_MINA | 08–21 store, 16 announcement, 17 sale | scan, count stock, facepalm, inspect sale |
| CHR_BIG_AL | 08–20 job area; brief off-duty breaks | clipboard, hand tools, sweep demo |
| CHR_HYPE | 12–20 hub or restaurant, other hours offscreen | check phone, talk, boast, optional V2 posts |
| CHR_GUARD | 08–21 store; sale priority | patrol 3 anchors, watch crowd, intervene |
| CHR_CHEF | 08–20 restaurant | cook offscreen/serve, inspect dishes; job access |
| CHR_SHOPPER | 08–21 transient visits; 17 sale cohort | browse, queue, compete, leave |
| CHR_TECH | V2 09–19 LOC_USED | test/repair hardware |
| CHR_PAWN | V2 10–19 LOC_PAWN | quote, inspect, inventory |
| CHR_NEIGHBOR | V2 07–09 and 18–21 rental/hub, sale | walk, chat, shop |
| CHR_MENTOR | V2 10–12/15–18 hub/restaurant | journal, drink coffee, talk |
| CHR_AGENT | V3 09–18 hub/eligible housing | viewing, contract |
| CHR_ASSIST | V3 09–17 LOC_OFFICE | ledger, admin |

## 4. Relationship dimensions
Per named NPC: familiarity 0–100, trust -100..100, annoyance 0–100. V1 initial F=0/T=0/A=0; first completed interaction F+10, subsequent distinct meaningful interaction F+3 once/day. Trust changes on explicit evidence: paid bill on time +8 (Ledger); fulfilled agreed extension +12; missed agreed deadline -10; completed shift +5 (Al/Rita); repeated shop aggression -8 (Mina/Gus); apology +3 trust/-10 annoyance; helped with optional favor +10 (V2+). Clamp; exactly once per transaction/event ID. Annoyance +20 for witnessed shove, +35 for second aggression, -15 each dawn if no new incident. No passive trust erosion merely from being poor. Favors cannot be farmed by reopening dialogue.

Trust bands: <=-30 wary; -29..29 neutral; 30..69 friendly; >=70 trusted. F affects greeting variants, T affects optional tone/favors only. Annoyance >=60 triggers cool-off bark, not loss of food/job access. Required services remain available at disclosed baseline price even at minimum trust. Guard ejection short (until next day or 1 game hour if sale ends; use earliest safe return), emergency food access outside store, no permanent ban.

## 5. Knowledge and memory
Store facts, not omniscience. Fact source: WITNESSED (same area, line of sight or business action), TOLD_BY_PLAYER (explicit dialogue choice), BUSINESS_RECORD (only own rent/job/sale transactions), PUBLIC_POST (V3 voluntary post), STORY_AUTHORED (explicit scene). No global balance queries by NPC dialogue. A public rumor is marked unverified; cannot be promoted to fact just by repeat.

| Fact ID | Scope | Example / retention |
|---|---|---|
| MEM_FIRST_LEASE | Ledger | persistent first lease date |
| MEM_RENT_PAID | Ledger | last 3 bill IDs and date |
| MEM_RENT_LATE | Ledger | last 3 overdue agreements |
| MEM_FIRST_SHIFT | Al/Rita | persistent first shift |
| MEM_SHIFT_COUNT | respective employer | counter; paid tasks only |
| MEM_SUIT_AT_WORK | witnessing employer | last seen outfit, 7 days |
| MEM_PUBLIC_BOAST | witness or voluntary public post | claim + day, 7 days; not verified wealth |
| MEM_DISCLOSED_LOSS | NPC explicitly told | broad loss band, 7 days |
| MEM_DISCLOSED_WIN | NPC explicitly told | broad realized/unrealized distinction, 7 days |
| MEM_PC_PURCHASE | Patch / used counter | item SKU, instance ID, date |
| MEM_PC_SOLD | Barry | exact item instance, date |
| MEM_STORE_SCuffle | Mina/Gus/witness | severity and event ID, 3 days |
| MEM_APOLOGY | recipient | event ID, 3 days |
| MEM_FAVOR_DONE | relevant NPC | persistent unique mission ID |
| MEM_MOVED_HOME | Ledger/Val or directly told | tier/date, persistent last and previous |
| MEM_SHARED_MEAL | Rita | emergency meal redeemed today |
| MEM_FINAL_CHOICE | finale participants | ending ID, persistent |

Memory record: fact_id, subject_id, observer_id, evidence_source, source_event_id, created_day, expires_day (null persistent), payload (typed), salience 0–100, consumed_dialogue_ids. V1 cap 16 recent facts per named NPC plus 8 persistent flags/counters; V2 cap 32; dedupe by fact+source event. Expired entries excluded; business ledger remains authoritative outside memory. Last seen outfit expires if not re-observed. On save/load restore timestamps, cooldown and counters. Avoid referencing fact never acquired.

## 6. Reaction pipeline
Domain events published AFTER committed transaction. Examples lease_signed, rent_due, rent_paid, shift_completed, food_purchased, aggression_witnessed, item_sold, trade_closed, account_liquidated, player_shared_trade_result, public_post_created. A raw trade_closed/account_liquidated does NOT broadcast private data to NPCs. Player HUD can react; NPC only receives a disclosure or witnessed fact through KnowledgeFilter. Order: domain event -> eligible observers -> evidence memory -> rule selector -> reaction cue (dialogue/face/animation) -> optional allowed command. Never duplicate money effects from a bark.

Rule fields: reaction_id, npc_id, min_release, trigger, evidence_required, flags, mood_range, trust_range, location, priority, cooldown, variants, emotion, animation_id, subtitle_key, interrupt_policy, effect_command. Rule selection: filter release and evidence, score priority then specificity, deterministic weighted variant with previous 2 excluded if alternatives exist. Fallback neutral service line. Save selected reaction if interrupted by reload.

Timing: ambient barks max 1 per NPC per game day per semantic topic; direct service repeat allowed but skip greeting; no more than 1 optional bark per 20 real seconds globally in V1 (tuning); reactions 0.8–3s, event critical cue immediate. If player leaves, don't chase except active guard escort. Camera never stolen for ambient gag; subtitle and small face animation only. Reactions during trade confirmation queue until safe.

## 7. Emotions and presentation
Neutral, amused, happy, annoyed, suspicious, angry, shocked, embarrassed, tired, sympathetic. Each uses brows/eyes/mouth + posture and a reusable animation. Mood decays toward neutral by schedule slot, not per frame. Angry doesn't imply combat. Use existing AN_TALK/AN_FACEPALM/AN_PANIC/AN_CLIPBOARD/AN_STUMBLE etc. No need for 13 unique skeletons. IAN: tired eyelids below 20 energy; hunger glance at fridge below 20 satiety; panic face on personal liquidation; voluntary victory dance only. Expression cannot block controls or commit trades.

## 8. V1 implementation boundary
Required: all V1 named NPCs + shopper variants; schedule, factual memory, 3 relationship dimensions, reaction priority/cooldowns, authored dialogue, guard escalation, emergency access, save/load. V2 adds cross-NPC voluntary disclosure, richer repeated-history callbacks, pawn/shop history, new NPCs, optional favors. V3 adds public post reputation and wealth/office callbacks. No scope expansion to a full autonomous social simulation.
