# 04 — Missions, Events & Encounter Design

**Project:** BROKE TRADER  
**Version:** 1.0

## 1. Content types

The game uses four content types. They must be distinguishable in the mission log.

| Type | Purpose | Example |
|---|---|---|
| Main Mission | Advances the campaign | Complete the first rent checkpoint |
| Side Mission | Optional character or neighborhood story | Help Mina prepare for discount day |
| Scheduled Event | Known in advance, occurs at a time | Weekly supermarket clearance |
| Dynamic Event | Triggered by conditions and weighted chance | Neighbor complains about noise |

Ambient NPC behavior is not automatically a mission or event. Keep the mission log focused.

## 2. Event Director rules

All dynamic events are selected by one Event Director. Individual systems may request an event, but they must not independently spawn conflicting major events.

### Selection rules

- Maximum one major event active at a time.
- Maximum one minor event active at a time.
- Do not trigger a new major event during a major mission cutscene.
- Respect event cooldowns and location requirements.
- Do not repeat the same event on consecutive in-game days unless it is a multi-day story event.
- Do not trigger an event that the player cannot reasonably respond to.
- Provide a warning for events that can affect an active trading position or an important expense.
- Main story events take priority over random events.
- Event frequency is configurable and must be tuned through playtesting.

### Event categories

1. Market events.
2. Housing and utility events.
3. Supermarket and food events.
4. Work and neighborhood events.
5. PC and equipment events.
6. Career and NPC events.

## 3. Initial event catalogue

### Market events

| ID | Event | Trigger / setup | Player experience |
|---|---|---|---|
| MKT-01 | Central Bank Day | Scheduled calendar notice | Currency volatility; player can prepare or stay out |
| MKT-02 | Oil Supply Rumor | News alert with source reliability | Oil price moves; player decides whether to trust the headline |
| MKT-03 | Gold Panic | Global uncertainty scenario | Gold volatility increases for a designed window |
| MKT-04 | Meme Coin Mania | Crypto social feed becomes noisy | A small coin surges and reverses; FOMO trap |
| MKT-05 | Market Opens Wild | Opening volatility scenario | Wider spread and fast movement are shown before entry |
| MKT-06 | Fake Guru Signal | HypeKid posts a confident prediction | Player can investigate, ignore, or follow the rumor |

Market events must be simulated and authored. Do not copy live financial news or real market prices in the MVP.

### Life and neighborhood events

| ID | Event | Trigger / setup | Player experience |
|---|---|---|---|
| LIFE-01 | Landlord at the Door | Rent due or arrears | Talk, pay, or negotiate a short extension |
| LIFE-02 | Power Cut | Utility event with warning | Apartment lights and PC are unavailable briefly |
| LIFE-03 | Noisy Neighbor | Late-night noise or poor relationship | Talk, complain, or use earplugs |
| LIFE-04 | Plumbing Trouble | Apartment maintenance roll | Spend money, repair it, or accept a temporary inconvenience |
| LIFE-05 | Cockroach Surprise | Low cleanliness | Short cleanup activity and slapstick reactions |
| LIFE-06 | Delivery at the Wrong Door | Food delivery side event | Find the correct order or return it |

### Supermarket and food events

| ID | Event | Trigger / setup | Player experience |
|---|---|---|---|
| FOOD-01 | Discount Rush | Announced weekly clearance | NPC crowd competes for discounted products |
| FOOD-02 | Free Pizza Hour | Restaurant promotion | Limited free food; funny queue behavior |
| FOOD-03 | Last Noodle Pack | Low stock on a cheap staple | NPCs reach for the same item |
| FOOD-04 | Shopping Cart Chaos | Discount rush modifier | Loose carts roll, shoppers stumble, security intervenes |
| FOOD-05 | Mystery Grocery Bag | Optional purchase | Random low-cost food bundle with clear item preview rules |

### Work and equipment events

| ID | Event | Trigger / setup | Player experience |
|---|---|---|---|
| WORK-01 | Extra Shift | Job board refresh | Better pay for a limited shift |
| WORK-02 | Warehouse Mix-up | Warehouse job variant | Sort mislabeled boxes under a short timer |
| WORK-03 | Broken PC Fan | Equipment condition threshold | Repair, pay a technician, or tolerate noise/slowdown |
| WORK-04 | Internet Maintenance | Scheduled notice | Trading terminal unavailable for a short window; player can do other tasks |
| WORK-05 | Lost Delivery Address | Delivery job variant | Ask NPCs for directions and complete the route |

## 4. Signature event — Supermarket Discount Rush

This is a showcase event and should be memorable.

### Setup
- Mina Noodles announces a limited discount window.
- The player receives a phone notification or sees a poster.
- The event has a visible start time and product list.

### Gameplay
- NPCs enter the store and move toward discounted shelves.
- The player navigates the crowd and picks up products.
- NPCs may reach the shelf first.
- Shoppers can bump, stumble, and recover using exaggerated non-lethal physics.
- A cart may roll away or block an aisle.
- Security asks aggressive shoppers to calm down.

### Outcomes
- The player keeps purchased products and pays the displayed price.
- Stock decreases in a consistent way.
- The player can leave without buying anything.
- No item is charged twice.
- No NPC can permanently block a required path.

### Comedy direction
Use exaggerated reactions, squeaky cart sounds, dramatic slow motion for a falling noodle tower, and short NPC barks. Do not use realistic injury, gore, or serious violence.

## 5. Mission catalogue for the MVP

Main missions:
- MAIN-01: Wake Up, Broke.
- MAIN-02: First Trade, First Lesson.
- MAIN-03: Find a Shift.
- MAIN-04: Rent Is Due.
- MAIN-05: Fill the Fridge.
- MAIN-06: Fix the Old PC.
- MAIN-07: Meet Chartwell.
- MAIN-08: Build a Trading Routine.
- MAIN-09: Enter the Pennybridge Evaluation.
- MAIN-10: Secure the Office.
- MAIN-11: Prepare the Final Report.
- MAIN-12: The Final Bell.

Side missions:
- SIDE-01: Help Mina set up the discount shelves.
- SIDE-02: Return a neighbor's misplaced delivery.
- SIDE-03: Help Big Al sort a warehouse shipment.
- SIDE-04: Repair the neighbor's old computer.
- SIDE-05: Find the landlord's missing receipt book.
- SIDE-06: Beat HypeKid at a paper-trading challenge.
- SIDE-07: Bring food to a tired night-shift worker.
- SIDE-08: Clean the apartment before an inspection.

Side missions should offer modest cash, food, discounts, reputation, cosmetic rewards, or useful information. They must not become mandatory grinding.

## 6. Mission data template

Every mission must be authored with these fields:

- Mission ID.
- Title.
- Mission type.
- Chapter.
- Short premise.
- Start conditions.
- Objectives.
- Optional objectives.
- Required locations/NPCs.
- Completion conditions.
- Reward.
- Failure or abandonment behavior.
- Retry behavior.
- Dialogue and event references.
- Acceptance criteria.

Objectives must be actionable and measurable. Avoid vague instructions such as “become a better trader.”

## 7. Event data template

Every event must define:

- Event ID and category.
- Trigger conditions.
- Probability or schedule.
- Cooldown.
- Duration.
- Eligible locations.
- Required NPCs/items.
- Warning method.
- Player choices.
- Effects on economy, market, needs, or reputation.
- Resolution conditions.
- Cancellation conditions.
- Save/load behavior.

## 8. Fairness requirements

- Never remove essential food, cash, or equipment without clear player action.
- Never create an unavoidable rent deadline while the player is locked in a mission.
- Never force a trade during a random market event.
- If an event affects a position, show the event information and price movement clearly.
- Give players a way to leave or decline most optional events.
- Do not stack multiple high-cost emergencies in the same short period.
- Random events may create inconvenience and comedy, but must not create an unrecoverable save.

## 9. Example day with events

**Day 12 — Discount Friday**
- 08:00: Phone notification: supermarket sale at 17:00.
- 09:00: Player checks market calendar and chooses whether to trade.
- 12:00: Player completes a warehouse shift.
- 16:45: Mina announces that the discount queue is already forming.
- 17:00: Discount Rush begins.
- 17:03: A cart rolls across the aisle; two NPCs stumble into a stack of cereal.
- 17:06: Security intervenes after a shopper refuses to give up the last noodle pack.
- 19:00: Player returns home, cooks dinner, and reviews the day's spending.

This is a sample authored sequence, not a mandatory schedule for every playthrough.
