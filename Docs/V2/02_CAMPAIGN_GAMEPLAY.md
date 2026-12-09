# 02 — Campaign, missions and lifecycle

## Premise
IAN (24) arrives in Margin Bay with a suitcase and a dream of making a living from trading. His landlord is unimpressed. He starts with an empty dirty rental, not a furnished home. The game ends when he chooses what financial freedom means to him. Wealth may rise and fall naturally, even after a mansion is unlocked. Nothing forces the player to lose; a fall from wealth follows actual expenses, positions, or chosen commitments.

## Loop
Minute: inspect quotes and sources, choose size and protection, place or skip the order, read the outcome. Walking, working and handling objects compete for time away from the desk.
Day: compare the session calendar with shifts and bills, choose exposure before leaving the terminal, then reconcile fills, wages and cash at day end. A deliberate no-trade day is a valid plan. See [the trading loop](17_FOREX_CORE_VI.md).
Week: review cash vs equity, expenses, resale value, arrears, progress and new opportunities. Choose upgrade, reserve, work or market exposure.
Chapter: new home/career opportunity, measurable tasks, ending gate. No required lucky trade.

## Campaign mission registry
| ID | Release | NPC / start | Player actions and completion | Reward / fallback |
|---|---|---|---|---|
| Q_001 Arrival | V1 | CHR_IAN, LOC_HUB | Carry suitcase to Ledger; inspect rental; accept disclosed $60 deposit + $40 first rent | Key, access; decline permits retry |
| Q_002 What a Dump | V1 | CHR_LEDGER, after Q_001 | Collect 6 trash piles, bin them, sweep 3 patches | Clean room, $5 landlord credit; no timer |
| Q_003 Bare Necessities | V1 | CHR_BIG_AL, Q_002 | Buy and place mattress, desk, chair | Sleep and workstation anchors; loaned kit if short |
| Q_004 Budget Setup | V1 | Used-goods counter | Buy compatible starter PC kit; install CPU/RAM/storage/PSU/GPU or integrated graphics, connect monitor | Functional terminal; used components returnable |
| Q_005 No Food No Trade | V1 | CHR_MINA | Buy food, use at home, drink water | Hunger restored, cooking unlocked |
| Q_006 First Trade | V1 | PC after Q_004 | Deposit $20, view risk, open/close tutorial trade, inspect history | Journal; demo mode if insufficient funds |
| Q_007 CEO of Cleaning | V1 | CHR_BIG_AL | Accept and complete JOB_CLEAN, receive pay; visit cheap restaurant | Wage, shift access |
| Q_008 Last Noodle | V1 | CHR_MINA phone notice | Attend discount rush, buy OR leave safely | Meal or consolation coupon |
| Q_009 First Weekend | V1 | Day 3 or earlier objectives | Pay Day-3 utility bill or arrange extension; upgrade/repair item; sleep | V1 report; test exit |
| Q_010 More Screens | V2 | CHR_TECH | Purchase/install another screen or repair old PC | Multi-chart terminal |
| Q_011 The Other Shift | V2 | CHR_CHEF / BIG_AL | Complete any 2 distinct jobs beyond tutorial | Unlock all five jobs |
| Q_012 Margin Madness | V2 | CHR_HYPE | Compare rumor to news; trade OR skip; review consequences | Risk journal, no win required |
| Q_013 Sell the Dream | V2 | CHR_PAWN | Inspect resale quote; sell optional item OR decline | Pawn shop access |
| Q_014 Rent Day | V2 | CHR_LEDGER | Pay arrears or complete repayment plan | Good standing |
| Q_015 Better Home | V2 | CHR_LEDGER | Save deposit, inspect studio, choose to move or retain rental | Tier 2 unlock; reserve preserved |
| Q_016 My Own Life | V2 | CHR_IAN | Reach studio + $250 reserve and zero overdue rent OR choose low-cost stability route ($150 reserve + reliable wage record + zero overdue rent) | Mini credits and free play |
| Q_017 Going Viral | V3 | CHR_HYPE | Post honest journal or flashy content; face reactions | Reputation path |
| Q_018 Luxury Trap | V3 | Estate agent | Inspect home and recurring costs; buy/decline | Tier 3+ housing |
| Q_019 The Comeback | V3 | Conditional major drawdown or optional simulated challenge | Work, sell nonessential item OR build reserve without losing wealth | Resilience badge, no forced fall |
| Q_020 A Real Office | V3 | Mentor | Lease small office or choose home studio | Business ledger |
| Q_021 First Employee | V3 | Job coordinator | Hire paid assistant OR automate limited admin | Office utility |
| Q_022 Final Statement | V3 | CHR_IAN | Reconcile net worth, debt and expenses; select final goal | Ending eligibility UI |
| Q_023 The Final Bell | V3 | Mentor | Complete designed market audit, including valid no-trade response | Final choice |
| Q_024 Financial Freedom | V3 | CHR_IAN | Choose qualified route; review recap | Credits, sandbox |

## Story beats and tone
Chapter 1 Arrival: suitcase, awful room, cleaning, used PC; Ledger says, "The view is free. The mold is also free."
Chapter 2 Survival: first reversal, cheap jobs, discount rush. Big Al: "Your hedge fund is a broom today."
Chapter 3 Rising trader: upgrade PC, improve housing, rumors, better opportunities.
Chapter 4 Luxury life: expensive commitments, temptation to flex, possible liquidation; wardrobe and NPC reaction adapt to current possessions, not hidden wealth labels.
Chapter 5 Build a career: small office or stable home workspace; optional fictional evaluation, not a required exam.
Chapter 6 Finale: player chooses independence, spectacle or neighborhood career.

## Ending conditions (V3 tuning targets)
A Steady Hand: no overdue critical bills, emergency cash >= 4 weeks basic expenses, net worth >= $10,000, a 7-day ledger with bounded spending and completed final audit. Home or office route.
B Market Celebrity: reputation >= 75/100, media career mission complete, net worth >= $15,000, voluntarily choose flashy career; ending shows ongoing costs and satire, not a forced bankruptcy.
C Neighborhood Legend: no overdue bills, reserve >= 2 weeks basic expenses, complete 3 different jobs and 5 NPC favors, choose sustainable mixed-income career. No trading profit requirement.
Ending gates are visible and reversible before confirmation; after credits, player can continue freely or return to pre-finale save. Never require all endings.

## Failure and recovery
Zero trading balance leaves cash, home and essential items intact. Unpaid rent -> reminder -> grace -> repayment plan -> temporary room if repeatedly ignored; safe bed, free water, one emergency meal and guaranteed job remain. If equipment sold, use a basic public terminal. No debt spiral without a recovery route. No permanent NPC death. No graphic violence.
