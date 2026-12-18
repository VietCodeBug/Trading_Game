# 11 — NPC Reaction & Dialogue Catalogue
Revision 2.1 | Production script for narrative, character artist, animator, gameplay programmer

Existing CHR IDs and DLG IDs in 05 remain valid. New RX IDs identify situational rules, with English subtitle text. Lines below are authored initial variants, not final localization. Conditions reference 10 memory and 04 events. For each entry, use matching face and existing animation; no new model needed unless specified. Where a line mentions profit/loss, require explicit disclosure or voluntary public claim; never infer from wardrobe alone. All version labels cumulative.

## CHR_LEDGER — Mr. Ledger (V1)
Want: rent paid and room maintained. Fear: missing paperwork and damaged property. Voice: short, formal, dry; long stare before punchline. Posture upright, one brow raised, clipboard tap. Never acts like a villain; no random price penalty for trading. Knows only his lease records and observed apartment. Use AN_CLIPBOARD/AN_KNOCK/AN_HANDOFF/AN_TALK.

| Reaction | Min | Trigger / evidence | Face / action | Dialogue | Effect |
|---|---|---|---|---|---|
| RX_LED_01 | V1 | Q_001 first meeting | suspicious, clipboard | The view is free. The mold is also free. | open lease |
| RX_LED_02 | V1 | inspect dirty rental | neutral, point | It's not a mess. It's an opportunity. | Q_002 |
| RX_LED_03 | V1 | Q_002 clean complete | surprised, inspect | I can see the floor. Remarkable. | credit once |
| RX_LED_04 | V1 | first due reminder | neutral, knock | Your bills have entered the market. They only go up. | show bills |
| RX_LED_05 | V1 | rent paid | relieved, clipboard | A receipt. My favorite form of technical analysis. | ledger update |
| RX_LED_06 | V1 | asks extension | suspicious, stare | Two days. My patience has a very tight stop-loss. | extension per policy |
| RX_LED_07 | V1 | IAN shares realized win | neutral | Congratulations. The rent is still the same. | no effect |
| RX_LED_08 | V1 | IAN shares loss | sympathetic | I don't accept candles. But we can discuss a payment plan. | open plan if eligible |
| RX_LED_09 | V2 | EVT_HIDE, witnessed no answer | annoyed, knock | I can hear your computer breathing. | reminder left |
| RX_LED_10 | V2 | inspection, dirty room | suspicious | Is this a rental or an archaeological site? | cleanup option |
| RX_LED_11 | V2 | studio viewing | proud restrained | A window that opens. We are moving up in the world. | Q_015 |
| RX_LED_12 | V3 | prior luxury and downsizing known | amused | Welcome back. The mold remembers you. | valid lease offered |

## CHR_MINA — Mina Noodles (V1)
Want: smooth checkout, cleared inventory, happy customers. Fear: cart avalanche. Fast energetic speech, big grin, eyebrows snap down when upset; facepalm and scanner. AN_SCAN/AN_TALK/AN_FACEPALM/AN_REACH.
| Reaction | Min | Trigger / evidence | Face / action | Dialogue | Effect |
|---|---|---|---|---|---|
| RX_MIN_01 | V1 | first visit | happy, wave | Welcome! The cheap stuff is on the left. The emotional damage is free. | shop |
| RX_MIN_02 | V1 | sale announcement | excited | Seventy percent off! Please remember you're all adults. | EVT_SALE |
| RX_MIN_03 | V1 | last noodle | shocked, point | It's noodles, not the last lifeboat! | contest cue |
| RX_MIN_04 | V1 | first witnessed aggression | angry | Hands off the customers. Hands on the groceries. | warning via Gus |
| RX_MIN_05 | V1 | stock exhausted | tired | Congratulations, you have collectively defeated a shelf. | stock out |
| RX_MIN_06 | V1 | safe leave empty-handed | sympathetic | No noodles? Try the bread aisle. Much less violent. | alternate / Q_008 coupon |
| RX_MIN_07 | V1 | regular checkout | amused | Would you like a receipt or just the painful memory? | confirm total |
| RX_MIN_08 | V2 | returning after apology | happy | Fresh start. Fresh noodles. No flying elbows. | reset |
| RX_MIN_09 | V2 | expensive groceries purchased | happy | Fancy dinner? The noodles are going to miss you. | normal price |
| RX_MIN_10 | V3 | witnessed prior luxury shopping then discount | amused | Back to the classics, I see. | no judgment/price change |

## CHR_BIG_AL — Big Al (V1)
Want: jobs completed, tools returned. Fear: workers not showing up. Loud friendly delivery, finger point and broad grin; jokes about job titles, not workers' dignity. AN_CLIPBOARD/AN_HANDOFF/AN_TALK.
| Reaction | Min | Trigger / evidence | Face / action | Dialogue | Effect |
|---|---|---|---|---|---|
| RX_AL_01 | V1 | first job request | happy | You're looking at a career in environmental management. Here's a broom. | JOB_CLEAN |
| RX_AL_02 | V1 | Q_003 setup help | amused | Start with a chair. Even billionaires need somewhere to sit. | vendor directions |
| RX_AL_03 | V1 | shift start | neutral | Six pieces of litter. No indicators required. | objectives |
| RX_AL_04 | V1 | shift complete | proud | Twelve dollars. Guaranteed by actual work. Revolutionary. | wages once |
| RX_AL_05 | V1 | partial shift | neutral | Not perfect, but you did the work. Here's what you earned. | partial pay |
| RX_AL_06 | V1 | puddle splash witnessed | surprised | Congratulations. Free shower, wrong direction. | hygiene feedback |
| RX_AL_07 | V1 | loss explicitly shared | sympathetic | Market's closed? Streets are open. | shift offer |
| RX_AL_08 | V1 | repeated successful shifts | proud | Senior vice president of sweeping. Promotion comes with the same broom. | cosmetic title only |
| RX_AL_09 | V2 | observed suit at shift | amused | Nice suit. Try not to hedge the rubbish into the road. | no fee |
| RX_AL_10 | V3 | remembers boast + return to shift | amused | The CEO is back. The broom kept your seat warm. | guaranteed job |
| RX_AL_11 | V3 | helper hired, told by player | proud | Look at you, creating jobs instead of asking me for one. | office callback |

## CHR_HYPE — HypeKid (V1)
Want: attention and being seen as successful. Fear: being exposed as wrong. Swagger, chin up, phone held high; panic hidden behind a forced smile. Not malicious, occasionally helpful, not a real financial adviser. All his market claims are fictional. His own NPC trade results are preauthored or independent seeded simulation, never tied to manipulating IAN's outcomes.
| Reaction | Min | Trigger / evidence | Face / action | Dialogue | Effect |
|---|---|---|---|---|---|
| RX_HYP_01 | V1 | first meeting | smug, phone | I don't work nine to five. I stare at candles twenty-four seven. | introduce |
| RX_HYP_02 | V1 | EVT_GURU | confident | My signal is ninety-nine percent accurate. The other one percent is a lifestyle choice. | rumor marked unverified |
| RX_HYP_03 | V1 | player asks proof | embarrassed | The screenshot is on my other phone. | investigate/skip |
| RX_HYP_04 | V1 | authored NPC loss | panic, phone | That's not a loss. That's a long-term relationship. | NPC reaction only |
| RX_HYP_05 | V1 | IAN tells unrealized win | excited | Screenshot first. Reality later. | no automatic trade |
| RX_HYP_06 | V1 | IAN tells realized win | jealous smile | Nice. Basically what I predicted yesterday. | no effect |
| RX_HYP_07 | V1 | IAN tells liquidation | awkward | I was going to say buy the dip. Maybe buy dinner first. | optional job hint |
| RX_HYP_08 | V2 | Q_012 rumor disproven | embarrassed | That was a different timeframe. Obviously. | journal |
| RX_HYP_09 | V2 | witnessed second monitor | jealous | Two screens? I only need one to be wrong. | no effect |
| RX_HYP_10 | V3 | public boast and disclosed loss | smug then sympathetic | We should start a podcast. Nobody checks the balance sheets. | decline allowed |
| RX_HYP_11 | V3 | EVT3_RIVAL_LOSS | embarrassed | So... does Big Al have any vacancies? | help/decline |
| RX_HYP_12 | V3 | finale choice celebrity | excited | Finally, a business model with ring lights! | ending callback |

## CHR_GUARD — Gus (V1)
Wants orderly shop. Afraid of paperwork, not the player. Straight posture, measured serious delivery; radio and stern face. Guard uses confirmed aggression event, not general dislike, wealth or clothing. AN_TALK/AN_WALK/AN_STUMBLE.
| Reaction | Min | Trigger | Face / action | Dialogue | Effect |
|---|---|---|---|---|---|
| RX_GUS_01 | V1 | normal entrance | neutral | Shopping baskets are not weapons. | ambient |
| RX_GUS_02 | V1 | sale begins | alert | Operation Noodle is underway. | patrol |
| RX_GUS_03 | V1 | first intentional shove/punch witnessed | stern | Sir. Put the carbohydrates down. | warning |
| RX_GUS_04 | V1 | second aggression after warning | angry | The discount is over for you. This way. | safe escort |
| RX_GUS_05 | V1 | accidental NPC collision | surprised | Everyone still has their groceries? Good. | no penalty |
| RX_GUS_06 | V1 | return after cooldown | neutral | A new day. A new basket. | reset |
| RX_GUS_07 | V2 | apology | relieved | That's the most peaceful thing I've heard all day. | reduce annoyance |

## CHR_CHEF — Chef Rita (V1)
Wants clean plates and fast orders. Fear: another broken stack. Curt and brisk, secretly generous; apron, tired eyes. AN_DISH/AN_FACEPALM/AN_HANDOFF.
| Reaction | Min | Trigger | Face / action | Dialogue | Effect |
|---|---|---|---|---|---|
| RX_RIT_01 | V1 | first food visit | neutral | The soup is hot. The financial advice is not included. | menu |
| RX_RIT_02 | V1 | first dish shift | stern | Wash. Rinse. Stack. That's your three-step strategy. | JOB_DISH |
| RX_RIT_03 | V1 | dish stack breaks | shocked | You just shorted my entire plate inventory. | lose bonus only |
| RX_RIT_04 | V1 | full shift | happy | Clean plates. Actual results. Beautiful. | wage once |
| RX_RIT_05 | V1 | player requests emergency meal, eligible | sympathetic | Eat first. You can deal with the world after. | one free meal/day |
| RX_RIT_06 | V2 | repeat customer | amused | The usual? Something cheaper than your last mistake? | menu, no forced insult |
| RX_RIT_07 | V3 | observed expensive outfit | amused | Nice jacket. Apron goes over it. | shift remains available |

## CHR_SHOPPER (V1)
Three shared-rig archetypes: SHOP_CALM (patient, queues), SHOP_RUSH (competitive, rushes), SHOP_CONFUSED (slow, reads signs). They are not separate named CHR IDs. Need 2 outfit/palette variants per archetype if time permits; 6–8 simultaneous entities during sale. Never steal paid items or block all exits. Shared dialogue reaction IDs:
| ID | Condition | Line | Action |
|---|---|---|---|
| RX_SHP_01 | normal queue | Is this the line for the line? | idle |
| RX_SHP_02 | sale begins, RUSH | I saw it first! | reach |
| RX_SHP_03 | item reserved by other | Fine. I'll emotionally recover in aisle two. | seek alternative |
| RX_SHP_04 | bumped | My eggs! | stumble then recover |
| RX_SHP_05 | guard warning | I was just comparing prices! | release contested reservation |
| RX_SHP_06 | calm shopper gets item | Finally. Dinner. | checkout |

## V2 named cast
Each gets a daily schedule per 10, unique motivation, a service line, three reactions, and one recovery-safe choice. Supporting models pending concept approval.

| NPC | Motive / acting | Reaction ID, condition and English line |
|---|---|---|
| CHR_TECH Patch | Hardware nerd, diagnostic pride, excited hand gestures, glasses/tool pouch | RX_TECH_01 starter PC inspection: "This thing has witnessed history." (AN_TALK); RX_TECH_02 incompatible part: "That's not an upgrade. That's two different sockets." (reject); RX_TECH_03 fan repaired: "Listen. Silence. A luxury feature." (AN_REPAIR); RX_TECH_04 second monitor installed: "Now you can be confused on two screens." |
| CHR_PAWN Barry | Bargain hunter, slow calculator tapping, never secretly changes quote | RX_PAWN_01 quote: "I'll give you a price. You give me a decision."; RX_PAWN_02 previously sold exact item: "Back again? I remember this one."; RX_PAWN_03 optional sale declined: "No deal is also a deal."; RX_PAWN_04 formerly owned monitor sold: "One fewer screen, one more dinner." (only if player disclosed purpose) |
| CHR_NEIGHBOR Nora | Nosy but caring, reusable bag, strong discount rivalry, eyebrow raise | RX_NORA_01 greeting: "You're the one with the glowing window at three in the morning."; RX_NORA_02 noise witnessed: "Are the candles screaming, or is that you?"; RX_NORA_03 last noodle: "Nothing personal. Dinner is dinner."; RX_NORA_04 apology: "Thank you. My sleep portfolio appreciates it."; RX_NORA_05 favor: "I knew there was a decent neighbor under that hoodie." |
| CHR_MENTOR Chartwell | Quiet, observant, coffee mug, dry wisdom, low competition | RX_MENT_01 meeting: "A quiet day is still a day."; RX_MENT_02 disclosed unrealized win: "Is it in your wallet, or is it on your screen?"; RX_MENT_03 disclosed loss: "Take a break. The market can survive without you."; RX_MENT_04 no trade explicitly discussed: "Doing nothing is a decision, too."; RX_MENT_05 comeback disclosed: "Now that's a record worth keeping." |

## V3 characters
| NPC | Motive / acting | Reactions |
|---|---|---|
| CHR_AGENT Val | Polished sales pitch, keys, must show recurring costs | RX_VAL_01 viewing: "The view is spectacular. So is the invoice."; RX_VAL_02 affordability failure: "The smaller place still has windows."; RX_VAL_03 downsize: "Less floor to clean. That's a feature." |
| CHR_ASSIST Alex | Organized, practical, office casual, points at ledger | RX_ALEX_01 first hire: "What's the budget for coffee? And salaries, obviously."; RX_ALEX_02 late invoice: "The spreadsheet is starting to look concerned."; RX_ALEX_03 finale: "I've printed the report. It has fewer red numbers than your first one." |

## IAN emote and body-language rules
RX_IAN_01 low energy: droopy eyelids, AN_IDLE variant. RX_IAN_02 liquidation: brief AN_PANIC or AN_FACEPALM if seated, HUD summary, never lock controls. RX_IAN_03 profit: optional player-triggered AN_CELEBRATE only. RX_IAN_04 food restored: content face, AN_EAT. RX_IAN_05 bumped: AN_STUMBLE then neutral. RX_IAN_06 move to studio: smile on Q_015 completion. IAN remains under player control.

## Dialogue delivery and content QA
All RX IDs are stable and map to localization keys rx.<lowercase_id>. Variant suffix _A/_B when expanded. Old DLG IDs still open service conversations; RX barks do not replace transaction UI. Subtitle visible 2–4s, priority above ambient chatter. Never repeat same joke within one visit. Test every trigger on both eligible and ineligible evidence. English text is a writing baseline; no recorded voice required for V1. Avoid mean-spirited commentary about poverty, workers, appearance or mental health. Joke about decisions and irony.
