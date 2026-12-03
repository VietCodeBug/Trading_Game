# 05 — Trading Simulation Design

**Project:** BROKE TRADER  
**Version:** 1.0

## 1. Purpose

Trading is a central game activity, but the player is a person living in a world. The trading system must be deep enough to create meaningful decisions and simple enough to understand without professional trading knowledge.

The MVP uses a fictional, internally simulated market. It does not connect to MT5, brokers, exchanges, real-money accounts, or live financial feeds.

## 2. Supported instruments

| Market | Example in-game instruments | Personality |
|---|---|---|
| Forex | EUR/USD, GBP/USD, USD/JPY | Scheduled sessions and news-driven moves |
| Metals | Gold (XAU) | Safe-haven scenarios and sharp reversals |
| Energy | WTI Oil | Supply, demand, and inventory news |
| Crypto | BTC, ETH, fictional meme coins | Higher volatility and social hype |

Instrument names may resemble real markets, but all prices and scenarios are generated for gameplay.

## 3. Trading terminal

Required information:
- Instrument and current price.
- Candlestick chart with selectable timeframes.
- Recent price movement.
- Market/session status.
- News and event calendar.
- Spread and fees.
- Account balance and equity.
- Available margin.
- Open positions.
- Realized and floating P/L.
- Risk warning.

The interface must make it clear when the market is closed, when prices are simulated, and when an event may cause unusual volatility.

## 4. Player trade workflow

1. Select an instrument.
2. Inspect chart, market status, and news.
3. Choose Buy, Sell, or No Trade.
4. Enter position size.
5. Set or confirm stop-loss and take-profit.
6. Review estimated risk and required margin.
7. Confirm the order.
8. Monitor or close the position.
9. Review the result.

The player may cancel before confirmation. The UI must show a plain-language summary before a trade is placed.

## 5. Market simulation

The market engine should combine:
- A baseline price process.
- Instrument-specific volatility.
- Scheduled session modifiers.
- Authored news/event modifiers.
- Short-term random variation.
- Spread and transaction costs.

Use deterministic seeds or recorded scenario inputs for important story challenges so that the same challenge can be reproduced during testing.

Randomness must create variety, not secretly target the player's balance.

## 6. Market behavior rules

- Each instrument has configurable volatility and trading hours.
- Price changes are generated at a configurable simulation interval.
- Major events can change volatility or create a directional impulse.
- Events must be visible in the news/calendar system.
- The chart and position P/L must use the same underlying price data.
- A closed market cannot accept new orders unless the scenario explicitly supports it.
- Spread and fees are shown before order confirmation.
- Historical chart data must remain consistent after save/load.

## 7. Position and account model

Each position stores:
- Position ID.
- Instrument ID.
- Direction (Buy or Sell).
- Entry price.
- Current price.
- Position size.
- Stop-loss.
- Take-profit.
- Open time.
- Fees and spread paid.
- Unrealized P/L.
- Status.

Suggested calculation model:

**Gross P/L = Direction × (Exit Price − Entry Price) × Position Size × Contract Multiplier**

Where Direction is +1 for Buy and −1 for Sell.

**Net P/L = Gross P/L − Fees − Spread Cost − Applicable Holding Cost**

Contract multipliers, tick values, margin rates, and fees are game configuration values. Do not assume real broker contract specifications.

## 8. Balance, equity, and margin

- **Balance:** cash value in the trading account after closed trades and fees.
- **Equity:** balance plus unrealized P/L.
- **Used Margin:** funds reserved for open positions.
- **Free Margin:** equity minus used margin.
- **Margin Level:** equity relative to used margin, where meaningful.

The trading account is separate from the player's physical cash wallet.

The player must explicitly withdraw available funds before using them for groceries, rent, or equipment.

## 9. Risk controls

The player must be able to see:
- Estimated loss at stop-loss.
- Risk as a percentage of trading equity.
- Current daily loss.
- Current overall drawdown.
- Margin required.
- Warning when position size is unusually large.

A trade may be rejected if it exceeds available margin or violates a challenge rule.

The game should teach consequences through feedback, not through long lectures.

## 10. Bankruptcy and recovery

If trading equity reaches the configured bankruptcy threshold:
- Close positions according to the simulation's margin rules.
- Show a clear account statement.
- Trigger the bankruptcy story beat once per relevant campaign state.
- Preserve the player's physical cash and essential possessions.
- Offer work and recovery activities.
- Do not delete campaign progress.

Bankruptcy should feel consequential but recoverable.

## 11. Trading progression

### Beginner terminal
- Basic chart.
- Small instrument list.
- Market status.
- Buy/Sell.
- Basic position list.

### Improved terminal
- More timeframes.
- Event calendar.
- Fee and risk preview.
- Better chart readability.
- Trade journal.

### Professional terminal
- Multiple chart panels.
- Advanced scenario analysis.
- Performance reports.
- Challenge dashboard.

Equipment upgrades may improve convenience and information presentation, but must not secretly make the market predictably profitable.

## 12. Pennybridge evaluation

The evaluation is a designed game challenge, not a real prop-firm service.

Initial tuning proposal:
- Profit target: +5%.
- Daily loss limit: 2%.
- Maximum overall drawdown: 5%.
- Minimum active sessions: 5.
- Maximum duration: 10 eligible sessions.
- Player may remain flat on unsuitable sessions.

All limits are displayed before entry. The evaluation uses controlled scenarios and seeded market conditions for fair testing.

A failed evaluation:
- Shows exactly which rule was breached.
- Preserves the player's normal campaign.
- Offers a cooldown and retry route.
- Does not force the player to borrow money or make an all-in trade.

## 13. Trade journal and feedback

After each closed trade, record:
- Instrument.
- Direction.
- Entry and exit.
- Size.
- Gross and net P/L.
- Fees.
- Planned risk.
- Whether the stop-loss was respected.
- Market event context.
- Player's optional reason/tag.

The journal should summarize behavior:
- Risk limit respected?
- Position larger than planned?
- Trade opened during a high-volatility warning?
- Player followed a rumor?
- Player chose not to trade?

Do not label the player a genius or failure based on one result.

## 14. Anti-frustration and integrity

- Never change chart history after a trade closes.
- Never apply hidden fees.
- Never move a stop-loss without player action or an explicitly disclosed scenario rule.
- Do not create an unavoidable loss through a random event.
- Provide clear order and account history.
- Save open positions and market state consistently.
- Ensure the final evaluation can be reproduced for QA.
