# 08 — UI, animation, audio and feedback

All interfaces share a restrained slate/cream visual palette, green/red only with +/- text and icons for financial states. Clear larger text, no unreadable chart fonts. HUD minimal outside PC, interaction prompts near crosshair or object. UI English first; localization keys, not embedded text.

| UI ID | Min release | Screen / data & actions |
|---|---|---|
| UI_MENU | V1 | New, continue, settings, quit, version |
| UI_HUD | V1 | Cash, time, satiety, energy, hygiene, stress; active quest |
| UI_INTERACT | V1 | Action, item, cost, invalid reason |
| UI_PHONE | V1 | Messages, rent reminders, market calendar, jobs |
| UI_LEASE | V1 | Deposit, rent, next due, accept/decline |
| UI_INVENTORY | V1 | Item icon, quantity, condition, use/place |
| UI_SHOP | V1 | Price, quantity, stock, basket, confirm |
| UI_PLACE | V1 | Rotate, collision preview, cancel |
| UI_PC_BUILD | V1 | Slots, compatibility, install/remove, condition |
| UI_TERMINAL | V1 | Candles, bid/ask, balance/equity/margin, positions, SL/TP, confirm |
| UI_JOURNAL | V1 | Closed/open trades, fees, peak floating P/L |
| UI_JOB | V1 | Shift time, pay, objective count, bonus |
| UI_BILLS | V1 | Due dates, paid/arrears, pay/extension |
| UI_EVENT | V1 | Warning, options, outcome |
| UI_DAY_REPORT | V1 | Wages, P/L, expenses, needs, quest progress |
| UI_SETTINGS | V1 | Resolution, volume, sensitivity, pause |
| UI_PAWN | V2 | Item quote, downgrade preview, confirm |
| UI_MOVE | V2 | Rent comparison, pack/transfer, confirm |
| UI_MAP | V2 | Locations, opening hours, job destinations |
| UI_MOBILE_TRADE | V2 | View/close existing position, warnings |
| UI_ENDING | V2 | Recap, credits, sandbox/exit |
| UI_SOCIAL | V3 | Fictional posts, reputation, costs |
| UI_BUSINESS | V3 | Office expenses, helper, income |
| UI_FINAL | V3 | Ending eligibility and choice |

## Animation registry
Shared base rig except face-specific blend shapes. Loops seamless at natural speed; no frantic repeated movement. Use events at contact frames, not fixed UI timers.
| ID | Release | Clip / behavior |
|---|---|---|
| AN_IDLE | V1 | relaxed breathing loop |
| AN_WALK | V1 | forward loop |
| AN_RUN | V1 | jog loop |
| AN_TURN | V1 | turn in place |
| AN_PICKUP | V1 | bend + hand contact |
| AN_CARRY | V1 | two-hand carry loop |
| AN_PLACE | V1 | release on contact |
| AN_SIT | V1 | chair enter/exit |
| AN_TRADE | V1 | keyboard/mouse seated loop |
| AN_PHONE | V1 | look and tap |
| AN_EAT | V1 | bite/drink variant |
| AN_SLEEP | V1 | lie down/stand |
| AN_SHOWER | V1 | non-explicit silhouette/transition |
| AN_SWEEP | V1 | broom contact loop |
| AN_DISH | V1 | wash/rinse/stack variant |
| AN_KNOCK | V1 | door contact |
| AN_CLIPBOARD | V1 | check clipboard |
| AN_SCAN | V1 | scan groceries |
| AN_REACH | V1 | shelf reach |
| AN_SHOVE | V1 | cartoon shove |
| AN_PUNCH | V1 | nonlethal cartoon scuffle |
| AN_STUMBLE | V1 | short stagger |
| AN_FALL | V1 | controlled fall/recovery |
| AN_CELEBRATE | V1 | small win dance |
| AN_PANIC | V1 | wide eyes, hands up |
| AN_FACEPALM | V1 | loss reaction |
| AN_TALK | V1 | gestural loop |
| AN_HANDOFF | V1 | key/payment |
| AN_RESTOCK | V2 | place stock |
| AN_REPAIR | V2 | screwdriver contact |
| AN_BOX | V2 | lift/stack |
| AN_DELIVER | V2 | bag handoff |
| AN_MOP | V2 | mop loop |
| AN_SELFIE | V2 | phone pose |
| AN_HIDE | V2 | crouch/hide |
| AN_OFFICE | V3 | presentation |
| AN_COFFEE | V3 | prepare drink |
## SFX registry
| ID | Release | Sound |
|---|---|---|
| SFX_STEP | V1 | footsteps concrete/wood |
| SFX_DOOR | V1 | hinge/latch |
| SFX_KNOCK | V1 | landlord knock |
| SFX_BROOM | V1 | sweep contact |
| SFX_TRASH | V1 | bag rustle |
| SFX_DISH | V1 | wash/clink |
| SFX_BREAK | V1 | cartoon plate break |
| SFX_CASH | V1 | payment register |
| SFX_SCAN | V1 | barcode beep |
| SFX_CART | V1 | wheel squeak |
| SFX_CROWD | V1 | crowd chatter |
| SFX_PA | V1 | store announcement |
| SFX_BUMP | V1 | soft slapstick impact |
| SFX_FAN | V1 | old fan loop |
| SFX_CLICK | V1 | UI confirm |
| SFX_ERROR | V1 | UI invalid |
| SFX_MARGIN | V1 | distinct alert |
| SFX_PROFIT | V1 | subtle success |
| SFX_LOSS | V1 | subtle loss |
| SFX_PHONE | V1 | notification |
| SFX_WATER | V1 | tap/shower |
| SFX_COOK | V1 | sizzle |
| SFX_SLEEP | V1 | soft transition |
| SFX_RAIN | V2 | outdoor rain |
| SFX_POWER | V2 | power switch |
| SFX_REPAIR | V2 | tool click |
| SFX_CREDIT | V2 | recap music |
| SFX_OFFICE | V3 | office ambience |
Music: low-key neighborhood daytime, evening apartment, discount rush sting and ending theme. Never make repetitive financial outcomes excessively stimulating. Important warnings have readable text and optional audio. Volume sliders master/music/SFX, subtitles for announcements. Animation QA: no foot sliding, prop clipping, abrupt speed changes, or inability to recover from ragdoll.
