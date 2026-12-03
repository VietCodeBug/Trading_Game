# 08 — MVP Scope, Vertical Slice & Acceptance Criteria

**Project:** BROKE TRADER  
**Version:** 1.0

## 1. MVP objective

The MVP must prove the complete player fantasy in a compact world:

**Start broke → survive → work → trade → lose or profit → recover → improve the setup → reach a campaign milestone.**

The MVP is not a full commercial content release. It is a playable, testable foundation with one complete vertical slice and the systems needed to extend the campaign.

## 2. MVP world content

Required:
- One poor apartment.
- One small neighborhood hub.
- One supermarket.
- One job area.
- One cheap restaurant.

Not required:
- A large open-world city.
- Multiple cities.
- A large number of apartment tiers.
- Multiplayer.
- Real-world broker connections.
- Live financial news.
- Complex company management.
- Hundreds of NPCs.

## 3. Required player gameplay

- Third-person movement and camera.
- Walk and run.
- Interact with objects and NPCs.
- Pick up and use basic items.
- Inventory and cash wallet.
- Hunger, energy, hygiene, stress, happiness.
- Eat, sleep, shower, and clean.
- Buy food and supplies.
- Pay rent and bills.
- Use the trading PC.
- Accept and complete five job types.
- Experience at least one supermarket discount event.
- Upgrade at least one PC component.
- Save and load progress.

## 4. Required trading gameplay

- Simulated Forex, Gold, Oil, and Crypto instruments.
- Price chart and market status.
- Buy, Sell, and No Trade decisions.
- Position size.
- Stop-loss and take-profit.
- Spread and fees.
- Balance, equity, margin, floating P/L, realized P/L.
- Open and close positions.
- Bankruptcy/recovery flow.
- Trade journal.
- One authored market event.
- One evaluation challenge prototype.

## 5. Required NPCs

At minimum:
- Landlord.
- Job coordinator.
- Supermarket manager.
- Security guard.
- Neighbor.
- Mentor trader.
- Rival trader.

The evaluation manager may be introduced when the funded challenge is implemented.

## 6. First playable vertical slice

Before building all missions and events, deliver this sequence:

1. Start a new game in the poor apartment.
2. Move, look around, and interact with the bed, fridge, PC, and door.
3. Check cash and trading balance.
4. Use the PC to inspect a simulated market.
5. Open and close one trade.
6. Experience a controlled loss scenario.
7. Leave the apartment and reach the job board.
8. Accept and complete a street-cleaning shift.
9. Receive cash payment.
10. Visit the supermarket.
11. Buy a low-cost meal.
12. Return home, eat, and sleep.
13. Save and reload without losing progress.

This vertical slice is the first major approval gate. Do not build a large amount of world content before this sequence works.

## 7. MVP event acceptance

At least these events must be playable:
- Landlord rent reminder.
- One market news event.
- Supermarket Discount Rush.
- One equipment malfunction or PC repair event.
- One neighbor interaction event.

Each event must have a start, player-facing feedback, a resolution, and a safe end state.

## 8. MVP progression acceptance

The player must be able to:
- Start with the defined low-resource setup.
- Earn cash without profitable trading.
- Lose the trading account and recover.
- Buy food and restore hunger.
- Sleep and restore energy.
- Pay a rent checkpoint.
- Upgrade one piece of equipment.
- Complete a first campaign chapter.

A player must not need to win a trade to pass the first chapter.

## 9. QA scenarios

### QA-01 — No profitable trades
Player does not make money from trading for seven in-game days but completes jobs. Verify survival and campaign progression remain possible.

### QA-02 — Early bankruptcy
Player loses the entire trading account on the second day. Verify the bankruptcy flow, job access, food access, and story progression.

### QA-03 — Missed rent
Player misses a rent payment. Verify warning, arrears, negotiation, and recovery. No permanent softlock.

### QA-04 — Discount Rush
Multiple NPCs compete for discounted food. Verify stock, checkout, collision recovery, security behavior, and player exit path.

### QA-05 — Save during open trade
Save and reload with an open position. Verify price, position, fees, P/L, and account values remain consistent.

### QA-06 — No-trade playstyle
Player skips several market sessions. Verify no mission forces an unnecessary trade.

### QA-07 — Low needs
Player allows hunger and energy to become low. Verify clear warnings and affordable recovery options.

### QA-08 — Event conflict
Try to trigger rent, power cut, discount rush, and a main mission simultaneously. Verify event priority and no blocking conflict.

## 10. Definition of done

A feature is complete only when:
- The player can access it in the intended context.
- The interaction works from beginning to end.
- Success and failure states are handled.
- UI and feedback explain the result.
- Relevant economy and save data are correct.
- The feature does not block the campaign.
- Relevant QA scenarios pass.
- Known limitations are documented.

A placeholder button, static mockup, or unimplemented interaction is not a completed feature.

## 11. MVP production order

1. Player controller, camera, and interaction.
2. Apartment blockout and basic interactables.
3. Time and needs.
4. Cash wallet, inventory, food, and sleep.
5. Job framework and street-cleaning job.
6. Trading terminal and market simulation.
7. Bankruptcy recovery.
8. Neighborhood and essential NPCs.
9. Supermarket and discount event.
10. Rent, bills, and PC upgrade.
11. Remaining four jobs.
12. Save/load and QA.
13. First campaign chapter and initial story content.

## 12. Explicitly out of scope for MVP

- Multiplayer and online leaderboards.
- Real broker integration or real-money trading.
- Real market data feeds.
- Full city simulation.
- Complex stock ownership/dividends.
- Owning multiple businesses.
- Full staff-management simulation.
- Procedural infinite story.
- Large vehicle or driving systems.
- Combat-focused gameplay.
- Hundreds of random events.

These may be considered after the core campaign has been playtested. They are not implied commitments.

## 13. Design approval checklist

Before implementation expands beyond the vertical slice, confirm:
- [ ] Player understands the core daily loop.
- [ ] Bankruptcy recovery is playable.
- [ ] Jobs are fun enough to repeat occasionally.
- [ ] Trading decisions are understandable.
- [ ] Life expenses create pressure without constant frustration.
- [ ] Discount Rush is funny and stable.
- [ ] The first chapter has a clear objective and ending.
- [ ] Campaign progression is visible to the player.
- [ ] The final campaign goal is communicated from early in the game.
