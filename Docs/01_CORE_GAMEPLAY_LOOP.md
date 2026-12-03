# 01 — Core Gameplay Loop & Player Activities

**Project:** BROKE TRADER  
**Version:** 1.0

This document defines what the player actually does. Every implemented feature should support one or more of these loops.

## 1. The core loop

**Check life → Choose a plan → Work or trade → Handle consequences → Pay for life → Improve → Advance the story.**

The player is not expected to trade every day. Some days the best decision is to work a shift, rest, repair equipment, or prepare for a known market event.

## 2. Moment-to-moment loop (30 seconds to 5 minutes)

The player repeatedly:

1. Moves around the apartment or neighborhood.
2. Notices an object, NPC, notification, or opportunity.
3. Interacts with it.
4. Makes a small decision: use, buy, sell, talk, accept, refuse, or inspect.
5. Receives immediate feedback through animation, UI, dialogue, money, or a status change.

Examples:
- Open the fridge and discover there is only one sad piece of bread.
- Pick up a grocery flyer showing a discount rush.
- Use the PC to inspect the market calendar.
- Talk to the landlord and negotiate a short payment extension.
- Accept a street-cleaning shift.
- Repair a noisy PC fan instead of buying a new GPU.

## 3. Daily loop

A typical in-game day contains four flexible blocks. The player may choose the order, subject to store and job opening hours.

### Morning — Get ready

- Wake up and review the phone.
- Check cash, trading balance, bills, messages, and the daily event forecast.
- Eat, shower, and decide whether to work, trade, or handle an errand.
- Review the market calendar before taking a position.

### Daytime — Earn and manage

Possible activities:
- Take a temporary job.
- Shop for groceries.
- Visit the cheap restaurant.
- Complete a neighborhood errand.
- Repair or upgrade equipment.
- Talk to NPCs and accept side missions.

### Market session — Trade

- Open the trading terminal.
- Read the market overview and event calendar.
- Inspect one or more instruments.
- Choose whether to trade or stay flat.
- Set position size and risk controls.
- Monitor and close positions.
- Review the result and transaction costs.

The player must always be allowed to choose **no trade**. Not trading can be the correct decision.

### Evening — Recover and plan

- Cook or eat.
- Shower if needed.
- Review the daily ledger.
- Pay due expenses if possible.
- Prepare for the next day.
- Sleep to advance time and recover energy.

## 4. Weekly loop

At the end of each in-game week, the player receives a short weekly report:

- Trading profit/loss and fees.
- Job income.
- Living expenses.
- Rent and bills due.
- Current debt or arrears.
- Needs and stress trend.
- Reputation changes.
- Chapter objective progress.

The report should be readable in under one minute and should explain the largest positive and negative changes.

Weekly decisions may include:
- Renew or change the apartment.
- Buy a needed PC part.
- Accept a special job.
- Join a trading challenge.
- Reduce expenses for the next week.

## 5. Player activity categories

| Category | What the player does | Why it matters |
|---|---|---|
| Trading | Analyze, enter, manage, close, review | Career progression and risk/reward |
| Employment | Complete short job minigames | Reliable survival income |
| Survival | Eat, sleep, shower, rest | Keeps the player functional |
| Shopping | Buy food, supplies, equipment | Resource and upgrade decisions |
| Home management | Pay rent/bills, clean, repair | Protects the player's living space |
| Social | Talk, help, negotiate, build reputation | Unlocks missions and opportunities |
| Exploration | Discover shops, events, shortcuts | Adds variety and useful rewards |
| Progression | Upgrade PC, apartment, skills | Opens new options and campaign chapters |

## 6. Trading session loop

1. **Prepare:** Check balance, open positions, market calendar, and risk limit.
2. **Observe:** Read chart, price movement, and available news.
3. **Decide:** Select an instrument or choose not to trade.
4. **Plan:** Define entry, position size, stop-loss, and take-profit.
5. **Execute:** Open the position if margin and risk checks pass.
6. **Manage:** Monitor price movement and close or adjust according to allowed game rules.
7. **Review:** Show realized P/L, fees, maximum adverse movement, and whether the player followed the risk plan.

The player must not be rewarded for clicking rapidly. The challenge is making understandable decisions under changing conditions.

## 7. Job loop

1. Find an available job board or employer.
2. Read pay, duration, location, and task rules.
3. Accept the shift.
4. Travel to the work area.
5. Complete a short interactive task.
6. Receive a performance result and payment.
7. Return to free play.

A normal job should take approximately 2–5 minutes of active play. Longer special jobs may be mission content, not repetitive mandatory grinding.

## 8. Interaction priority

When multiple objects overlap, the game must show one clear primary interaction prompt. Important objects should have consistent interaction language and feedback.

Examples:
- Use PC
- Sleep
- Eat
- Shower
- Pick up
- Inspect
- Talk
- Buy
- Sell
- Start shift

## 9. Time and pacing rules

Initial tuning proposal:
- One full in-game day should take approximately 15–20 minutes of ordinary play, excluding menus and paused screens.
- Sleep advances to the next morning.
- The player may choose to sleep early.
- Jobs and shops use clear opening hours.
- Market sessions are scheduled and shown on the calendar.
- The player should not be forced to wait in real time for a store or market to open; sleeping, working, or other activities can advance time.

These values must be playtested. Do not speed up the clock so much that ordinary errands become stressful.

## 10. Session ending

A daily session should end with a useful choice, not an arbitrary timer:
- Sleep and start tomorrow.
- Continue an optional activity if energy and time allow.
- Review the ledger.
- Prepare for a scheduled event.

The game should autosave at safe checkpoints such as sleeping, completing a chapter mission, or leaving a major event.
