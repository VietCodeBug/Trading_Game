# 07 — World, NPCs & Comedy Direction

**Project:** BROKE TRADER  
**Version:** 1.0

## 1. World scope

The MVP takes place in a compact neighborhood in **Margin Bay**. It should feel like a small, lived-in place where the player recognizes people and locations.

The world is not a full city. Use a compact hub with readable routes and a few interiors.

## 2. Required locations

| Location ID | Location | Gameplay purpose | Required interactions |
|---|---|---|---|
| LOC-01 | Poor Apartment | Main home and starting point | Sleep, eat, shower, PC, storage, bills |
| LOC-02 | Small Neighborhood | Travel and social hub | NPC dialogue, job board, ambient events |
| LOC-03 | Supermarket | Food and supplies | Browse, buy, discounts, checkout |
| LOC-04 | Job Area | Temporary employment | Accept and complete job shifts |
| LOC-05 | Cheap Restaurant | Affordable prepared meals | Menu, purchase, eat, promotion events |

The neighborhood should connect these spaces with short, understandable routes. The player should not spend more time walking than doing activities.

## 3. World layout principles

- Every required location must be easy to find from the hub.
- Use signs, lighting, posters, and landmarks rather than relying only on map markers.
- Important NPCs should have readable silhouettes and clear idle behavior.
- Interactive objects should be visually distinct.
- Provide a simple map or phone navigation screen if playtesting shows that routes are confusing.
- Avoid loading screens between very small connected spaces unless required by the selected engine or performance budget.

## 4. NPC design rules

Every important NPC needs:
- Stable NPC ID.
- Name and role.
- Visual silhouette and outfit description.
- Personality traits.
- Daily schedule.
- Idle behavior.
- Dialogue set.
- Interaction options.
- Relationship/reputation effects where relevant.
- Mission and event references.
- Animation needs.

NPCs should react to the player and the environment. They should not stand motionless waiting for dialogue.

## 5. Core NPC roster

### Mr. Ledger — Landlord
- Role: rent, apartment access, payment extensions.
- Personality: strict, dry, unexpectedly helpful when treated respectfully.
- Comedy: appears at the worst possible moment with a clipboard; checks the wall clock while waiting for rent.
- Gameplay: rent reminders, negotiation, apartment inspection.

### Big Al — Job Coordinator
- Role: provides temporary work.
- Personality: loud, practical, knows everyone.
- Comedy: describes terrible jobs as “excellent career opportunities.”
- Gameplay: job board, extra shifts, employment tutorial.

### Mina Noodles — Supermarket Manager
- Role: supermarket owner/manager.
- Personality: energetic, proud of discounts, constantly trying to control chaos.
- Comedy: dramatic announcements over a cheap speaker; treats the last noodle pack like a national emergency.
- Gameplay: shopping, discounts, clearance events, side missions.

### Chartwell — Experienced Trader
- Role: mentor.
- Personality: calm, patient, mildly sarcastic.
- Comedy: gives sensible advice while surrounded by a ridiculous collection of coffee mugs.
- Gameplay: trading tutorial, journal review, risk-discipline missions.

### HypeKid — Rival Trader
- Role: comic rival and cautionary example.
- Personality: loud, overconfident, obsessed with signals and online attention.
- Comedy: celebrates tiny wins, hides losses, changes his prediction after the market moves.
- Gameplay: paper-trading challenge, rumor events, finale contrast.

### Ms. Pennybridge — Evaluation Manager
- Role: runs the fictional funded-trader challenge.
- Personality: professional, concise, strict about rules.
- Comedy: never reacts to HypeKid's dramatic speeches.
- Gameplay: evaluation briefing, rule explanation, final review.

## 6. NPC behavior states

The MVP NPC framework should support these reusable states:
- Idle.
- Walk to destination.
- Work/activity.
- Browse/shop.
- Queue.
- React to player.
- React to event.
- Talk/interact.
- Leave/despawn according to schedule.

For the discount event, shoppers may:
- Move toward a shelf.
- Wait in a queue.
- Reach for a product.
- React when stock runs out.
- Bump or stumble.
- Recover and continue.
- Respond to security.

NPC behavior must not permanently block doors, job stations, checkout, or mission-critical objects.

## 7. Interaction and dialogue

Dialogue should be short and purposeful.

An interaction may:
- Give information.
- Start or progress a mission.
- Offer a job.
- Open a shop.
- Start a negotiation.
- Trigger an event choice.
- Change reputation.
- Provide a joke or reaction.

Important choices must be written clearly. Avoid dialogue options that conceal a major cost or irreversible consequence.

## 8. Comedy style guide

### Preferred humor
- Physical slapstick: slipping, stumbling, bumping into carts, dropping boxes.
- Timing: a landlord knocks just as the player celebrates a trade.
- Contrast: a trader in a cheap suit doing street-cleaning work.
- Exaggeration: a tiny supermarket discount creates a dramatic crowd scene.
- Character humor: HypeKid makes confident claims and immediately contradicts himself.
- Environmental humor: a broken chair squeaks during a serious investor meeting.

### Avoid
- Graphic violence or realistic injuries.
- Humiliation based on protected traits or real-world groups.
- Jokes that require the player to understand obscure trading jargon.
- Random jokes that interrupt critical controls or a high-stakes mission.
- Repeating the same gag until it becomes annoying.

## 9. Physical interaction rules

- Shoves and bumps are non-lethal.
- The player cannot permanently injure or kill NPCs.
- NPCs recover from falls and return to their routine.
- Security intervention is readable and proportionate.
- Physics must not make essential objects permanently unreachable.
- Important interactions must remain possible after a crowd event.

## 10. Audio and animation opportunities

Suggested signature moments:
- Shopping cart wheel squeak.
- Discount announcement over a distorted speaker.
- Old PC fan rattling.
- Chair creak when the player sits.
- Landlord's clipboard snap.
- HypeKid's overconfident victory pose.
- NPC crowd gasp when the last discounted item is taken.
- Short stumble/fall recovery animations.

Use a consistent animation style and timing. Comedy should be readable at normal gameplay speed; avoid overly fast or chaotic loops.
