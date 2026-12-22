# Night Market • District B

Run the Godot 4.7 project from the repository root. Use the in-game map to pin Barry's Market, Second Chance or Chartwell Pier. Walk east from Rita's along the south crossing to Clock Plaza. Turn south under the teal market sign. Follow the striped stalls to the timber pier. Return north through the same gate.

## Walkthrough

- Read Bay Wire on the east side of the clock. Start the EUR/USD practice session at the PC in Room 101. Revisit the board and Margin Prints after 5 and 35 game minutes. The second headline changes Barry's monitor story, HypeKid and the notebook behind the bench.
- Enter Second Chance from the west side of the marquee between 18:00 and 03:00. The left tables offer Lucky Six Dice and High or Low. The right side has Roulette, Slot Machines and HypeKid. The far stage offers Bingo and Prize Wheel.
- Use E, then click a choice or press its number. Each [3D table](Margin-Bay/Second-Chance/Games/README.md) has five rounds and a session record. Retry one miss per run or hold up to two slot reels for a single respin. Escape should restore control even mid-spin. No wagers, inventory prizes, scheduled shows or wallet changes. The exit is behind the entry spawn. At closing, the game returns Ian to the market.
- Barry's stall is inspectable. Monitor purchases and delivery to Room 101 are outside this build. HypeKid uses the existing resident model. Building geometry, signs and props are generated in Godot.

## Regression checks

Run `godot --headless --editor --import` once on a fresh checkout, then run `godot --headless --fixed-fps 60 --script res://tests/district_b_qa.gd`. The test uses an isolated profile. Run `godot --headless --script tests/club_rules_qa.gd` for the scoring and retry rules. Also run district_a_qa, district_forex_qa, district_a_traffic_qa and player_motion_qa.

Check on a display in first and third person for sign legibility, evening exposure, camera clipping and frame time. Headless checks cover interactions, map coordinates and collision, not rendered appearance.
