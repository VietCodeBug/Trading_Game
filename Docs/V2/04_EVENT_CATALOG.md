# 04 — Event catalogue and encounter contracts

Each event has stable ID, minimum release, trigger, action and outcome. All figures are initial tuning. Save seed, active timers, flags, cooldown and rewards. Director permits one major/one minor; main mission priority. Default repeat cooldown 3 days; market events use schedule and seeded scenario, never react to player position. V1 contains 12 events, V2 32 cumulative, V3 expansion below targets 80 total.

| ID | Release | Trigger / setup | Player activity | Outcome / asset |
|---|---|---|---|---|
| EVT_RENT | V1 | Due date, Ledger visits | Pay, negotiate, refuse | Receipt/arrears; clipboard, knock |
| EVT_TRASH | V1 | First lease | Pick up six piles, sweep | Cleanliness, rent credit; litter, broom |
| EVT_REVERSAL | V1 | Authored market calendar | Hold, close, use SL/TP | Real P/L; reversal chart, phone |
| EVT_MARGIN | V1 | Equity threshold | Close or reduce exposure | Liquidation if threshold met; alarm, report |
| EVT_SALE | V1 | 17:00 scheduled | Race to shelves, shop, leave | Discount, limited stock; sale banner |
| EVT_NOODLE | V1 | Last pack during sale | Grab, contest, give up | Ownership atomic; noodle pack, stumble |
| EVT_CART | V1 | Sale modifier | Avoid rolling cart | Short physical reaction; cart |
| EVT_EXTRA_SHIFT | V1 | Cash low or daily job board | Accept extra work | Wage, time/energy cost |
| EVT_PUDDLE | V1 | Cleaning job near road | Dodge splash, finish work | Hygiene penalty only; splash FX |
| EVT_DISH_TOWER | V1 | Dishwasher stack | Balance and place dishes | Bonus or broken plate SFX |
| EVT_GURU | V1 | HypeKid at hub | Listen, investigate, ignore | Rumor enters news; no forced trade |
| EVT_PC_FAN | V1 | Used hardware low condition | Inspect, repair, postpone | Noise and warning, repair restores |
| EVT_HIDE | V2 | Rent overdue, door knock | Hide, answer, negotiate | Bill still due; no evasion exploit |
| EVT_FOMO | V2 | Crypto news scheduled | Inspect rumor, trade or skip | Simulated movement, journal |
| EVT_SCREENSHOT | V2 | Unrealized profit exceeds $30 | Take screenshot, close, hold | Social reaction; never withdraw unrealized |
| EVT_STOP_WHIP | V2 | Scheduled volatile session | Choose risk controls | Natural whipsaw; no targeted stop hunt |
| EVT_FAT_FINGER | V2 | Large order entered | Confirm size or cancel | Explicit confirm, no forced misclick |
| EVT_TOILET | V2 | Long sitting / need | Leave PC or use phone | Market continues, protective orders honored |
| EVT_NIGHT_CALL | V2 | Margin warning while asleep | Wake, review, continue sleep | Alert; same liquidation rules |
| EVT_POWER | V2 | Bill warning or planned outage | Use UPS, phone, do job | Temporary access loss, orders persist |
| EVT_NET | V2 | Planned network maintenance | Check phone / wait / work | Limited terminal downtime |
| EVT_INSPECTION | V2 | Apartment cleanliness low | Clean or accept warning | Minor fee only if disclosed |
| EVT_ROACH | V2 | Dirty room >2 days | Sweep, dispose litter | Cleanliness restored, cartoon bugs |
| EVT_DELIVERY | V2 | Wrong door in delivery shift | Read label, ask NPC | Correct route, partial pay |
| EVT_FREE_MEAL | V2 | Restaurant promotion | Queue, choose meal | One free serving, no fight required |
| EVT_PC_SALE | V2 | Used-goods promotion | Compare compatible parts | Discount and limited stock |
| EVT_USED_PART | V2 | Inspect bargain hardware | Test or decline | Disclosed condition, return policy |
| EVT_PAWN | V2 | Low cash / Q_013 | Inspect quote, sell or decline | Cash, item removed only after confirm |
| EVT_WARE_MIX | V2 | Warehouse shift | Sort mislabeled boxes | Correctable mistake, bonus |
| EVT_NEIGHBOR | V2 | Late noise | Apologize, lower volume, ignore | Reputation / noise reduction |
| EVT_ROOM_MOVE | V2 | Q_015 | Pack furniture, move | No duplicate items, new rent |
| EVT_CHEF_RUSH | V2 | Restaurant busy | Wash quickly, stack | Extra bonus, no base pay loss for minor errors |

## Signature scenes
**EVT_REVERSAL — Unrealized Millionaire.** Show green floating P/L, IAN celebrates only if player emotes; if player leaves PC, chart progresses independently. Return reveals current price. Peak and final P/L in report. No guaranteed crash; seeded QA case covers no stop, valid stop, manual close and take profit. Never swap the seed mid-trade.

**EVT_SALE/NOODLE/CART — Last Noodle.** Phone/poster announces sale. Six to eight NPCs converge, Mina counts stock, guard watches. Player can sprint, reach, shove or cartoon punch (short cooldown), avoid queue or leave. One ownership per item, security warns/ejects, no injury. Alternate food always available. End restores navigation and clears reservations. Sound: squeaky cart, crowd gasp, PA, comedic impact.

**EVT_PAWN — Goodbye Setup.** Preview resale value and how many terminal panels remain; confirm removal then cash; NPC comments on actual prior ownership. Keep fallback public terminal. If IAN is wearing a suit, Big Al can acknowledge it when accepting a shift.

## V3 expansion backlog — 48 authored hooks (not V1/V2 obligations)
Each row requires full event data/QA before implementation. IDs reserved; no production placeholders reported as done.
| ID | Scenario and decision |
|---|---|
| EVT3_LUX_CAR | Rent or buy flashy car; compare maintenance; decline allowed |
| EVT3_LUX_RENT | Penthouse renewal; downsize or pay |
| EVT3_LUX_PARTY | Host expensive party or modest dinner |
| EVT3_AUCTION | Sell surplus furniture at disclosed quotes |
| EVT3_CELEB | Return to cleaning in expensive suit; NPC callback |
| EVT3_FAMILY | Family visit; show room or meet outside |
| EVT3_ROOMMATE | Roommate ate food; replace or negotiate |
| EVT3_TAX | Fictional business bill; payment plan |
| EVT3_INFLUENCER | HypeKid challenges honest performance post |
| EVT3_LIMO | Rent car for selfie, decide whether expense is worth it |
| EVT3_BUFFET | Office opening buffet; queue for free meal |
| EVT3_COFFEE | Coffee machine breaks; repair or drink water |
| EVT3_CHAIR | Squeaky chair during meeting; swap seat |
| EVT3_FAN | Noisy PC during livestream; mute/repair |
| EVT3_UPS | Power outage; UPS duration display |
| EVT3_DELIVERY_LUX | Expensive monitor delivered to wrong address |
| EVT3_DOOR | Oversized desk cannot fit; rotate/return |
| EVT3_PARK | Parking fee reminder; walk instead |
| EVT3_PIGEON | Pigeon steals snack while cleaning; replace |
| EVT3_RAIN | Rain disrupts outdoor shift; indoor alternative |
| EVT3_MOP | Slippery floor; place warning sign |
| EVT3_CART_RACE | Cart race variant; safety limit and guard |
| EVT3_BREAD | Last discounted bread; trade choice |
| EVT3_TROLLEY | Warehouse trolley runaway; recover safely |
| EVT3_PACKAGE | Courier label mismatch; inspect |
| EVT3_LATTE | Wrong coffee order; remake |
| EVT3_REPAIR | Customer brings dusty PC; diagnose |
| EVT3_MISSING_KEY | Find office key or obtain spare |
| EVT3_EMPLOYEE | Assistant asks for pay; reconcile ledger |
| EVT3_INVOICE | Office client invoice late; follow up |
| EVT3_MEETING | Investor arrives early; tidy office |
| EVT3_AUDIT | Missing trade journal entry; reconstruct from history |
| EVT3_RIVAL_LOSS | HypeKid seeks job after loss; help or decline |
| EVT3_MENTOR_DAY | Mentor skips market; join alternative activity |
| EVT3_MKT_CPI | Fictional inflation release; trade or skip |
| EVT3_MKT_OIL | Inventory surprise; review price |
| EVT3_MKT_GOLD | Gold spike; stop/target evaluation |
| EVT3_MKT_CRYPTO | Meme rumor; source check |
| EVT3_MKT_GAP | Opening gap; disclosed fill slippage |
| EVT3_MKT_SPREAD | Wide spread warning; cancel or confirm |
| EVT3_MKT_RANGE | Quiet session; work instead |
| EVT3_MKT_RALLY | Trend scenario; manage exposure |
| EVT3_MKT_CRASH | Broad decline; protect account |
| EVT3_MKT_HALT | Scheduled fictional halt; orders resume consistently |
| EVT3_CHARITY | Donate optional food or keep reserve |
| EVT3_ANNIVERSARY | Landlord remembers first rent; recap |
| EVT3_COMEBACK | Recovered reserve triggers congratulations |
| EVT3_FINAL_RECAP | Last office/home visit before credits |

## Data contract
event_id, release, category, weight, preconditions, schedule, duration, cooldown, location_id, npc_ids, required_assets, announce_key, objectives, choices, effects, resolve_condition, abort_condition, save_state, QA ids. Monetary effects go through ledger. All consequential choices show cost. Repeatable comedy must not block critical actions.
