# Night Market • District B

Run the Godot 4.7 project from the repository root. Use the in-game map to pin Barry's Market, Second Chance or Chartwell Pier. Walk east from Rita's along the south crossing to Clock Plaza. Turn south under the teal market sign. Follow the striped stalls to the timber pier. You can return through the same gate or turn west along the shore. Follow the market hall to the fountain garden. Take the second gate north to the tree walk or continue onto the timber jetty. [Route and Godot screenshots](Margin-Bay/Waterfront/README.md).

## Walkthrough

- Read Bay Wire on the east side of the clock. Start the EUR/USD practice session at the PC in Room 101. Revisit the board and Margin Prints after 5 and 35 game minutes. The second headline changes Barry's monitor story, HypeKid and the notebook behind the bench.
- Enter Second Chance from the west side of the marquee between 18:00 and 03:00. The left tables offer Lucky Six Dice and High or Low. The right side has Roulette, Slot Machines and HypeKid. The far stage offers Bingo and Prize Wheel.
- At a [3D table](Margin-Bay/Second-Chance/Games/Wallet/README.md), press E and choose a pick. Check the odds, gross payout and potential remaining balance. Choose $5, $10 or $20 with 1–3. Use 4 to change the pick. Only a separate click on the bet button or Enter on the review screen debits personal game cash. Escape before confirmation costs nothing. Escape during a spin or the 03:00 close settles the locked result once.
- Check the wallet against TradeX available cash. Buying shares spends the same balance, while the EUR/USD demo and owned shares are independent. Session net carries across tables. Use B before a bet to switch to [practice](Margin-Bay/Second-Chance/Games/README.md). Only practice has points, retries and reel holds. The exit is behind the entry spawn.
- Barry's stall is inspectable. Monitor purchases and delivery to Room 101 are outside this build. HypeKid uses the existing resident model. Building geometry, signs and props are generated in Godot.

## Regression checks

Run `godot --headless --editor --import` once on a fresh checkout, then run `godot --headless --fixed-fps 60 --script res://tests/district_b_qa.gd`. The test uses an isolated profile. Run `godot --headless --script tests/club_rules_qa.gd` to enumerate the outcomes and check the odds. Run `godot --headless --fixed-fps 60 --script tests/club_cash_qa.gd` for wallet, practice and TradeX checks. Also run district_a_qa, district_forex_qa, district_a_traffic_qa and player_motion_qa.

Check on a display in first and third person for sign legibility, evening exposure, camera clipping and frame time. Headless checks cover interactions, map coordinates and collision, not rendered appearance.
