# 06 — Life Simulation, Economy & Jobs

**Project:** BROKE TRADER  
**Version:** 1.0

## 1. Design goal

Life simulation creates pressure and comedy around the trading career. It should make money meaningful without turning the game into repetitive punishment.

The player manages:
- Cash wallet.
- Trading account (separate).
- Food and inventory.
- Hunger.
- Energy.
- Hygiene.
- Stress.
- Happiness.
- Rent and bills.
- Equipment and apartment condition.

## 2. Needs

Initial needs use a 0–100 scale. Values and decay rates must be configurable.

| Need | Decreases from | Recovery |
|---|---|---|
| Hunger | Time passing and activity | Eat food or a meal |
| Energy | Time awake and physical work | Sleep, rest, selected drinks |
| Hygiene | Time and dirty activities | Shower |
| Stress | Losses, bills, difficult events, overwork | Sleep, recreation, positive interactions |
| Happiness | Long-term discomfort and setbacks | Rest, hobbies, upgrades, social events |

Rules:
- Needs change gradually, not every few seconds in a punishing way.
- Low needs apply mild, readable penalties.
- Critical needs trigger warnings and stronger but recoverable penalties.
- No ordinary need can directly kill the player.
- Recovery options must remain affordable.
- A player should not be forced to spend more time managing meters than playing the core loop.

## 3. Cash and account separation

The game has two separate money pools:

### Cash wallet
Used for:
- Food.
- Rent.
- Bills.
- Jobs and shopping.
- Furniture and PC components.
- Local services.

### Trading account
Used for:
- Opening and managing simulated positions.
- Trading fees and margin.
- Trading performance.

The player can withdraw available trading funds into cash. Withdrawals must respect open-position margin and must be confirmed.

The game must never silently transfer cash into the trading account or use trading balance to pay rent.

## 4. Starting economy — tuning baseline

These are first-pass balancing values, not final real-world prices.

| Item | Initial value |
|---|---:|
| Starting cash | $100 |
| Starting trading account | $200 |
| Weekly rent | $70 |
| Weekly utilities | $15 |
| Basic grocery meal | $3–6 |
| Cheap restaurant meal | $7–12 |
| Basic shower/laundry supplies | $2–4 |
| Cheap coffee | $2 |
| Basic PC repair | $15–25 |

Target: a player who works one or two shifts and shops carefully should be able to cover basic life. Trading profits should accelerate progress, not be the only way to survive.

The first rent deadline should be clearly explained and should not arrive before the player has had a fair chance to learn at least one job.

## 5. Housing

MVP housing is one poor apartment with interactable objects:
- Bed/mattress.
- Desk.
- PC.
- Fridge.
- Shower.
- Sink.
- Door.
- Light switch.
- Storage.

Housing interactions:
- Sleep.
- Eat/cook.
- Shower.
- Clean.
- Use PC.
- Store items.
- Pay rent.
- Inspect bills.
- Place purchased furniture.

Rent behavior:
- Reminder before due date.
- Due-date notification.
- Grace period or negotiation option.
- Clear arrears total.
- Recoverable consequence for repeated non-payment.

Do not abruptly delete the player's home. If eviction is used as a story event, provide a temporary safe room or affordable recovery route and preserve all essential progression.

## 6. Food and supermarket

Food items have:
- Item ID.
- Purchase price.
- Hunger restoration.
- Optional happiness or energy effect.
- Quantity/stack size.
- Expiration or freshness only if it adds meaningful gameplay.

Food categories:
- Very cheap staples: instant noodles, bread, canned food.
- Basic groceries: eggs, rice, vegetables.
- Convenience food: sandwiches, frozen meals.
- Restaurant food: more expensive, immediate consumption.
- Treats: optional happiness bonus.

The supermarket supports:
- Browse shelves.
- Inspect price.
- Pick up item.
- Add to basket.
- Pay at checkout.
- Limited stock for selected event items.
- Discount labels and event schedules.

The player must see the total cost before confirming payment.

## 7. Jobs

Jobs are short, interactive activities that provide reliable income.

| Job ID | Job | Base pay | Main activity |
|---|---|---:|---|
| JOB-01 | Street Cleaner | $10–15 | Sweep marked areas and collect litter |
| JOB-02 | Dishwasher | $12 | Wash and sort dishes under a light time limit |
| JOB-03 | Warehouse Worker | $18 | Sort and carry labeled boxes |
| JOB-04 | Food Delivery | $15–25 | Navigate to the correct address and deliver |
| JOB-05 | Construction Helper | $22 | Carry materials and complete simple site tasks |

Each shift should take around 2–5 minutes of active play. Pay is adjusted by performance, but a basic completion reward must remain available.

### Job-specific comedy

- Street Cleaner: a passing vehicle splashes a puddle; a pigeon steals a snack.
- Dishwasher: plates wobble in a ridiculous tower; a chef shouts for the next tray.
- Warehouse: boxes are mislabeled; a trolley rolls away.
- Delivery: the customer gives confusing directions; the player reaches the wrong door.
- Construction: the player carries an oversized object and struggles comically.

Failure should reduce the bonus, not normally erase all earned base pay.

## 8. Bankruptcy recovery economy

When the player is broke:
- Keep at least one entry-level job available.
- Keep a low-cost food option available.
- Allow the player to request a one-time rent extension or repayment plan per relevant period.
- Allow sale/pawn of non-essential possessions.
- Keep the essential minimum PC or an alternate public trading terminal available.
- Provide clear information about the cheapest recovery route.

Do not make the player repeat a long job chain just to buy one meal.

## 9. PC and apartment upgrades

Equipment is divided into functional and cosmetic upgrades.

### Functional examples
- RAM/CPU: reduce loading or unlock more terminal panels.
- Monitor: show additional chart panels.
- Router: reduce the chance/duration of a disclosed connection interruption.
- Chair/bed: improve comfort or energy recovery.
- Fridge: increase food storage capacity.

### Cosmetic examples
- Desk appearance.
- Wall posters.
- Lighting.
- Chair style.
- PC case.
- Room decorations.

Functional upgrades must have modest, understandable effects. Better hardware must not directly guarantee trading profit.

## 10. Economy safety rules

- All prices, rewards, rent, and bills must be data-driven.
- The economy must be tested across winning, losing, and no-trade playstyles.
- The player must be able to survive without trading successfully.
- Job rewards must not scale infinitely with player wealth.
- No required mission may demand an amount that cannot be earned through the available recovery jobs.
- Discounts must show the original and final price.
- Purchases must be atomic: no duplicate charge or duplicate item.
- Save/load must preserve wallet, inventory, rent status, and owned equipment.

## 11. Economy playtest scenarios

Test at minimum:
1. Player makes no profitable trades for seven days but works.
2. Player loses the entire trading account on Day 2.
3. Player spends too much on food and must recover.
4. Player misses one rent deadline.
5. Player completes jobs but never buys optional upgrades.
6. Player earns large trading profits and tries to skip all jobs.
7. Player uses discounts and bulk groceries to reduce costs.

All scenarios must remain playable and should produce different but understandable routes through the campaign.
