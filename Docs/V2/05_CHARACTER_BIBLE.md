# 05 — Character and narrative bible

The user selected an adult cartoon indie-simulator reference: elongated human heads, oversized sleepy eyes, small simple noses/mouths, slim limbs, matte low-detail clothing and humorous deadpan acting. IAN concept is the canonical direction. Not realistic, chibi, anime or glossy collectible-toy style. Concept sheets are visual targets, not rig-ready geometry.

| Character ID | Name | Release | Role | Reference filename |
|---|---|---|---|---|
| CHR_IAN | IAN | V1 | Main playable human, age 24 | ian.png |
| CHR_LEDGER | Mr. Ledger | V1 | Landlord | mr_ledger.png |
| CHR_MINA | Mina Noodles | V1 | Supermarket manager | mina_noodles.png |
| CHR_BIG_AL | Big Al | V1 | Shift coordinator | big_al.png |
| CHR_HYPE | HypeKid | V1 | Rival trader, rumor source | hypekid.png |
| CHR_GUARD | Gus | V1 | Security | Pending |
| CHR_SHOPPER | Shopper archetype | V1 | Crowd NPC variants | Pending |
| CHR_CHEF | Chef Rita | V1 | Restaurant/dishwashing | Pending |
| CHR_TECH | Patch | V2 | PC technician | Pending |
| CHR_PAWN | Barry | V2 | Secondhand/pawn clerk | Pending |
| CHR_NEIGHBOR | Nora | V2 | Neighbor/discount rival | Pending |
| CHR_MENTOR | Chartwell | V2 | Experienced trader | Pending |
| CHR_AGENT | Val | V3 | Real estate | Pending |
| CHR_ASSIST | Alex | V3 | Office assistant | Pending |

## Character briefs

### CHR_IAN — 24
Slim, slightly slouched, elongated face, tan skin, dark tousled chunky hair, thick brows, tired eyes, subtle stubble. Dark slate-blue hoodie with pale drawstrings, worn gray-brown patched trousers, cream/gray sneakers, simple watch, phone. Base height 1.75m proposed; reference proportions take priority over arbitrary head-size ratio. Neutral expression mildly exhausted, not miserable all the time.
States: neutral, delighted, panic, angry, sleepy, hungry, smug, embarrassed. Gameplay: all missions, outfit changes independent of wallet; preserve identity and proportions. Outfit assets AST_OUT_IAN_CASUAL (V1), AST_OUT_IAN_CLEAN (V1 safety vest), AST_OUT_IAN_DISH (V1 apron), AST_OUT_IAN_TRADER (V2 clean hoodie), AST_OUT_IAN_SUIT (V2 suit), AST_OUT_IAN_LUX (V3 luxury). Prop sockets right/left hand, phone, head, back. Required animations: movement, interact, clean, eat, sleep, sit/trade, celebration, panic, shove, cartoon punch, stumble, carry.

### CHR_LEDGER
Older bald man with gray side hair, rectangular white eyebrows, gray moustache, half-lidded eyes. Blue shirt, charcoal argyle vest, dark trousers, brown shoes; clipboard AST_PROP_RENT_CLIPBOARD. Thin and upright. Schedule 08:00–10:00 lobby, 16:00–18:00 rent rounds. Q_001/Q_002/Q_014/Q_015; EVT_RENT, EVT_HIDE, EVT_INSPECTION. Dialogue IDs DLG_LEDGER_01 offer lease, 02 due, 03 extension, 04 paid. Lines: "The deposit is refundable. The smell is not." / "A chart going up is not a rent receipt." / "Two days. Then we talk again." States: neutral, suspicious, angry, surprise, relieved. Knock, clipboard check, point, hand key.

### CHR_MINA
Adult female, high brown bun with yellow tie, big expressive eyes, green apron over dark polo, rolled pants, off-white trainers, hoop earrings, scanner AST_PROP_SCANNER. Energetic posture. 08:00–21:00 store; discount announcement 16:00. Q_005/Q_008; EVT_SALE, EVT_NOODLE, EVT_CART. DLG_MINA_01 welcome, 02 announce, 03 stock out, 04 eject/coupon. "One noodle pack per customer. Yes, that includes your alter ego." States happy, angry, exhausted, shocked. Scan, restock, announce, facepalm.

### CHR_BIG_AL
Stocky adult male, cap with tool symbol, moustache and stubble, orange reflective vest, navy shirt, olive cargo trousers, dusty boots. AST_PROP_JOB_CLIPBOARD, radio. 08:00–20:00 job office. Q_003/Q_007/Q_011; EVT_EXTRA_SHIFT, EVT_PUDDLE. DLG_AL_01 job board, 02 instructions, 03 paid, 04 returning wealthy player. "Congratulations. You're now a senior vice president of sweeping." States proud, grumpy, bored, surprised. Point, hand broom, check boxes, pay.

### CHR_HYPE
Young adult rival with blond swoop, dark undercut, black/gold jacket, cream hood, chain, dark trousers, black/gold sneakers; phone AST_PROP_PHONE. Cocky posture, expressive brows. 12:00–20:00 hub/cafe; social feed messages as events. Q_012/Q_017; EVT_GURU, EVT_FOMO, EVT_SCREENSHOT. DLG_HYPE_01 boast, 02 rumor, 03 loss excuse, 04 comeback. "Not financial advice, just a guaranteed prediction." / "That red number is temporary character development." Never gives real trade signals. States smug, celebratory, panic, embarrassed. Phone selfie, laugh, exaggerated shrug, facepalm.

### Supporting cast briefs
Gus: broad torso, dark blue uniform, radio, stern eyebrows; warning then eject; no weapons; DLG_GUARD_01 warning, 02 leave, 03 reset. Shopper: shared rig, 3 silhouettes/age/wardrobe variants, basket and cart; queue, reach, stumble. Rita: chef apron, hairnet, tired eyes; teaches dish minigame; DLG_RITA_01 order, 02 job, 03 result. Patch: slender, safety glasses, tool pouch; diagnostic/repair and sales. Barry: cardigan, glasses, calculator; clear resale quote, no scam mandatory. Nora: cardigan, reusable bag, competitive at discount shelf but helpful otherwise. Chartwell: muted blazer, coffee mug, dry humor, offers risk explanation, never forced trade. Val: neat outfit, keys, lists recurring housing costs. Alex: office casual, handles journal admin. Supporting names/looks are proposals pending concept approval.

## Dialogue data contract
Each line: dialogue_id, speaker_id, localization_key, event_or_quest_id, required_flags, choices, effect_commands, next_line_id, emotion, animation_id. A paid choice must show cost. Default English; no text embedded in model textures except fictional labels. NPC reacts to actual recent events (bankruptcies, known possessions, paid bills), not inaccessible player statistics. Use 24h bark cooldown and avoid repeated greetings during one interaction.

## Character acceptance
Produce front/back/side orthographic T-pose with empty hands, clean rig, independent outfit meshes, face controls, consistent scale; check idle, walk, sit, carry and stumble in engine. Reference images shown earlier have relaxed poses and are not actual T-pose construction drawings. Do not trace the third-party screenshot; use original character designs and share visual grammar only.

## Detailed behavior extension (v2.1)
Read [10 NPC Behavior & Memory](10_NPC_BEHAVIOR_MEMORY.md), [11 NPC Reaction Catalogue](11_NPC_CHARACTER_REACTIONS.md) and [12 Encounter Scripts & QA](12_NPC_ENCOUNTERS_QA.md) before implementing any NPC. These extend the visual character briefs without replacing CHR or existing DLG IDs. The original English lines remain available as dialogue variants. IAN remains player-controlled.
