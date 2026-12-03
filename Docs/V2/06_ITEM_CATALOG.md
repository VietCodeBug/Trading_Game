# 06 — Item catalogue (SKU production list)

110 explicit item SKUs. Prices in fictional USD, proposed tuning only. Every row maps to AST_<category>_<suffix> unless noted. Shared mesh variants allowed if identity, icon and functional state remain distinct. V1/V2/V3 minimum version means cumulative inclusion. Free quest/loaned objects cannot be sold. Location is default vendor or acquisition, not hardcoded logic.

## Item schema
item_id, display_key, description_key, category, release, price_cents, resale_eligible, stack_max, size_m, weight_class, acquisition_location, use_action, effects, condition, required_slot, compatibility_tags, model_id, icon_id, audio_id, animation_id. Defaults: food stack 10 (food effects per serving), tools stack 1 except consumables stack 10, equipment stack 1; no expiry in V1; key items cannot be discarded. Condition 0–100; used PC 70–85; repair costs disclosed. Vendor IDs and locations are defined in world bible. No real brands.

## Food & drinks
Default source: LOC_STORE; action: consume.

| SKU | Name | Price | Gameplay use / art note | Min release | Model ID |
|---|---|---:|---|---|---|
| IT_FOOD_NOODLE | Instant noodles | $2 | +25 satiety; cook | V1 | AST_FOOD_NOODLE |
| IT_FOOD_BREAD | Bread | $2 | +20 satiety | V1 | AST_FOOD_BREAD |
| IT_FOOD_EGG | Egg carton | $4 | 3 servings +20 each; cook | V1 | AST_FOOD_EGG |
| IT_FOOD_RICE | Rice bag | $5 | 3 servings +30 each; cook | V1 | AST_FOOD_RICE |
| IT_FOOD_WATER | Water bottle | $1 | +5 satiety | V1 | AST_FOOD_WATER |
| IT_FOOD_COFFEE | Coffee | $2 | +10 energy; cooldown | V1 | AST_FOOD_COFFEE |
| IT_FOOD_SANDWICH | Sandwich | $4 | +35 satiety | V1 | AST_FOOD_SANDWICH |
| IT_FOOD_CAN | Canned beans | $3 | +30 satiety | V1 | AST_FOOD_CAN |
| IT_FOOD_MEAL | Cheap restaurant plate | $7 | +50 satiety | V1 | AST_FOOD_MEAL |
| IT_FOOD_PIZZA | Pizza slice | $4 | +35 satiety | V2 | AST_FOOD_PIZZA |
| IT_FOOD_MILK | Milk carton | $3 | +15 satiety | V2 | AST_FOOD_MILK |
| IT_FOOD_APPLE | Apple | $1 | +10 satiety | V2 | AST_FOOD_APPLE |
| IT_FOOD_VEG | Vegetable pack | $4 | 2 servings; cook | V2 | AST_FOOD_VEG |
| IT_FOOD_FROZEN | Frozen meal | $5 | +45 satiety; microwave | V2 | AST_FOOD_FROZEN |
| IT_FOOD_SODA | Soda | $2 | +5 happiness | V2 | AST_FOOD_SODA |
| IT_FOOD_STEAK | Steak dinner | $25 | +60 satiety,+10 happiness | V3 | AST_FOOD_STEAK |
| IT_FOOD_SUSHI | Sushi | $18 | +45 satiety | V3 | AST_FOOD_SUSHI |
| IT_FOOD_CAKE | Cake | $12 | +15 happiness | V3 | AST_FOOD_CAKE |
| IT_FOOD_TEA | Tea | $2 | -5 stress | V3 | AST_FOOD_TEA |
| IT_FOOD_DELUXE | Luxury meal | $60 | +60 satiety,+15 happiness | V3 | AST_FOOD_DELUXE |

## Furniture / appliances
Default source: LOC_USED; action: place.

| SKU | Name | Price | Gameplay use / art note | Min release | Model ID |
|---|---|---:|---|---|---|
| IT_HOME_MATTRESS | Used mattress | $18 | sleep anchor | V1 | AST_HOME_MATTRESS |
| IT_HOME_DESK | Used desk | $20 | PC mount | V1 | AST_HOME_DESK |
| IT_HOME_CHAIR | Wood chair | $10 | sit anchor | V1 | AST_HOME_CHAIR |
| IT_HOME_BED | Basic bed | $45 | better energy recovery | V2 | AST_HOME_BED |
| IT_HOME_DESK_L | Wide desk | $65 | 2 monitor slots | V2 | AST_HOME_DESK_L |
| IT_HOME_CHAIR_ERGO | Office chair | $55 | comfort | V2 | AST_HOME_CHAIR_ERGO |
| IT_HOME_FRIDGE | Mini fridge | $40 | food slots | V2 | AST_HOME_FRIDGE |
| IT_HOME_KETTLE | Kettle | $12 | hot drink recipe | V1 | AST_HOME_KETTLE |
| IT_HOME_STOVE | Hot plate | $20 | cook recipe; loaned in rental | V1 | AST_HOME_STOVE |
| IT_HOME_PAN | Frying pan | $8 | cook eggs | V1 | AST_HOME_PAN |
| IT_HOME_BOWL | Bowl | $2 | meal prop | V1 | AST_HOME_BOWL |
| IT_HOME_LAMP | Desk lamp | $10 | lighting | V1 | AST_HOME_LAMP |
| IT_HOME_BIN | Waste bin | $5 | trash disposal | V1 | AST_HOME_BIN |
| IT_HOME_SHELF | Shelf | $18 | storage | V2 | AST_HOME_SHELF |
| IT_HOME_SOFA | Used sofa | $60 | rest | V2 | AST_HOME_SOFA |
| IT_HOME_MICROWAVE | Microwave | $35 | heat frozen food | V2 | AST_HOME_MICROWAVE |
| IT_HOME_RUG | Rug | $15 | decoration | V2 | AST_HOME_RUG |
| IT_HOME_POSTER | Chart poster | $5 | decoration | V2 | AST_HOME_POSTER |
| IT_HOME_CURTAIN | Curtains | $12 | decoration | V2 | AST_HOME_CURTAIN |
| IT_HOME_AC | Air conditioner | $150 | comfort | V3 | AST_HOME_AC |
| IT_HOME_TV | Television | $150 | recreation | V3 | AST_HOME_TV |
| IT_HOME_COUCH | Luxury sofa | $300 | rest | V3 | AST_HOME_COUCH |
| IT_HOME_BED_KING | King bed | $500 | rest | V3 | AST_HOME_BED_KING |
| IT_HOME_DESK_PRO | Trading desk | $350 | 6 screen slots | V3 | AST_HOME_DESK_PRO |
| IT_HOME_COFFEE_MACHINE | Coffee machine | $120 | drink recipe | V3 | AST_HOME_COFFEE_MACHINE |
| IT_HOME_PLANT | Indoor plant | $20 | decor | V2 | AST_HOME_PLANT |
| IT_HOME_TABLE | Dining table | $45 | place food | V2 | AST_HOME_TABLE |

## Hardware
Default source: LOC_USED; action: install.

| SKU | Name | Price | Gameplay use / art note | Min release | Model ID |
|---|---|---:|---|---|---|
| IT_PC_KIT | Starter PC bundle | $95 | contains base components below | V1 | AST_PC_KIT |
| IT_PC_CASE_1 | Used tower case | $10 | mATX mount | V1 | AST_PC_CASE_1 |
| IT_PC_MB_1 | A1 motherboard | $12 | A1 socket DDR4 | V1 | AST_PC_MB_1 |
| IT_PC_CPU_1 | A1 integrated CPU | $15 | iGPU 35W | V1 | AST_PC_CPU_1 |
| IT_PC_RAM_1 | 4GB DDR4 | $8 | 1 chart panel | V1 | AST_PC_RAM_1 |
| IT_PC_SSD_1 | 128GB SSD | $8 | storage | V1 | AST_PC_SSD_1 |
| IT_PC_PSU_1 | 250W PSU | $10 | power budget | V1 | AST_PC_PSU_1 |
| IT_PC_FAN_1 | Stock cooler | $5 | 35W cooling | V1 | AST_PC_FAN_1 |
| IT_PC_MON_1 | Old 19in screen | $15 | 1 chart | V1 | AST_PC_MON_1 |
| IT_PC_KEY_1 | Used keyboard | $5 | input | V1 | AST_PC_KEY_1 |
| IT_PC_MOUSE_1 | Used mouse | $4 | input | V1 | AST_PC_MOUSE_1 |
| IT_PC_RAM_2 | 8GB DDR4 | $18 | 2 chart panels | V1 | AST_PC_RAM_2 |
| IT_PC_FAN_2 | Quiet cooler | $15 | 65W cooling | V1 | AST_PC_FAN_2 |
| IT_PC_CPU_2 | A1 65W CPU | $45 | faster UI, integrated GPU | V2 | AST_PC_CPU_2 |
| IT_PC_SSD_2 | 512GB SSD | $35 | journal capacity | V2 | AST_PC_SSD_2 |
| IT_PC_MON_2 | 24in monitor | $55 | 1 more panel | V2 | AST_PC_MON_2 |
| IT_PC_GPU_1 | Entry graphics card | $65 | 75W; extra display | V2 | AST_PC_GPU_1 |
| IT_PC_PSU_2 | 450W PSU | $35 | power budget | V2 | AST_PC_PSU_2 |
| IT_PC_ROUTER | Stable router | $25 | shorter outage | V2 | AST_PC_ROUTER |
| IT_PC_UPS | Basic UPS | $60 | temporary backup | V2 | AST_PC_UPS |
| IT_PC_CASE_2 | Clean ATX tower | $50 | ATX/mATX mount | V2 | AST_PC_CASE_2 |
| IT_PC_MB_2 | B2 motherboard | $100 | B2 DDR5 | V3 | AST_PC_MB_2 |
| IT_PC_CPU_3 | B2 CPU | $150 | 95W CPU | V3 | AST_PC_CPU_3 |
| IT_PC_RAM_3 | 16GB DDR5 | $75 | 4 panels | V3 | AST_PC_RAM_3 |
| IT_PC_GPU_2 | Pro graphics card | $220 | 180W extra displays | V3 | AST_PC_GPU_2 |
| IT_PC_PSU_3 | 750W PSU | $90 | power budget | V3 | AST_PC_PSU_3 |
| IT_PC_FAN_3 | Tower cooler | $40 | 120W cooling | V3 | AST_PC_FAN_3 |
| IT_PC_MON_3 | Ultrawide monitor | $220 | 2 panels | V3 | AST_PC_MON_3 |
| IT_PC_ARM | Monitor arm | $45 | desk mount | V3 | AST_PC_ARM |
| IT_PC_PHONE_2 | Modern phone | $100 | mobile terminal convenience | V2 | AST_PC_PHONE_2 |

## Tools & cleaning
Default source: LOC_JOB; action: equip.

| SKU | Name | Price | Gameplay use / art note | Min release | Model ID |
|---|---|---:|---|---|---|
| IT_TOOL_BROOM | Broom | $6 | sweep; loaned at job | V1 | AST_TOOL_BROOM |
| IT_TOOL_DUSTPAN | Dustpan | $3 | collect litter | V1 | AST_TOOL_DUSTPAN |
| IT_TOOL_TRASHBAG | Trash bag | $1 | dispose 6 litter | V1 | AST_TOOL_TRASHBAG |
| IT_TOOL_SPONGE | Sponge | $2 | wash dishes | V1 | AST_TOOL_SPONGE |
| IT_TOOL_SOAP | Soap | $2 | +60 hygiene | V1 | AST_TOOL_SOAP |
| IT_TOOL_MOP | Mop | $8 | wet clean | V2 | AST_TOOL_MOP |
| IT_TOOL_BUCKET | Bucket | $5 | cleaning tool | V2 | AST_TOOL_BUCKET |
| IT_TOOL_SCREW | Screwdriver | $5 | install/repair PC; loaned in V1 | V1 | AST_TOOL_SCREW |
| IT_TOOL_THERMAL | Thermal paste | $5 | cooler repair | V2 | AST_TOOL_THERMAL |
| IT_TOOL_GLOVES | Work gloves | $4 | work cosmetic | V2 | AST_TOOL_GLOVES |
| IT_TOOL_BOX | Shipping box | $2 | pack furniture | V2 | AST_TOOL_BOX |
| IT_TOOL_TOOLKIT | Repair toolkit | $30 | repair jobs | V3 | AST_TOOL_TOOLKIT |

## Clothing & accessories
Default source: LOC_USED; action: equip.

| SKU | Name | Price | Gameplay use / art note | Min release | Model ID |
|---|---|---:|---|---|---|
| IT_CLOTH_HOODIE | Worn slate hoodie | $0 | starter clothing | V1 | AST_CLOTH_HOODIE |
| IT_CLOTH_PANTS | Patched trousers | $0 | starter clothing | V1 | AST_CLOTH_PANTS |
| IT_CLOTH_SHOES | Worn sneakers | $0 | starter clothing | V1 | AST_CLOTH_SHOES |
| IT_CLOTH_VEST | Safety vest | $0 | loaned shift uniform | V1 | AST_CLOTH_VEST |
| IT_CLOTH_APRON | Dish apron | $0 | loaned shift uniform | V1 | AST_CLOTH_APRON |
| IT_CLOTH_HOODIE_2 | Clean hoodie | $15 | cosmetic | V2 | AST_CLOTH_HOODIE_2 |
| IT_CLOTH_JEANS | Clean jeans | $20 | cosmetic | V2 | AST_CLOTH_JEANS |
| IT_CLOTH_SUIT | Budget suit | $70 | cosmetic, comedy callback | V2 | AST_CLOTH_SUIT |
| IT_CLOTH_GLASSES | Glasses | $12 | cosmetic | V2 | AST_CLOTH_GLASSES |
| IT_CLOTH_WATCH | Watch | $35 | cosmetic | V2 | AST_CLOTH_WATCH |
| IT_CLOTH_SUIT_LUX | Luxury suit | $500 | cosmetic | V3 | AST_CLOTH_SUIT_LUX |
| IT_CLOTH_CHAIN | Gold-colored chain | $100 | cosmetic | V3 | AST_CLOTH_CHAIN |

## Key / quest / utility
Default source: LOC_HUB; action: context.

| SKU | Name | Price | Gameplay use / art note | Min release | Model ID |
|---|---|---:|---|---|---|
| IT_MISC_SUITCASE | Suitcase | $0 | starting prop | V1 | AST_MISC_SUITCASE |
| IT_MISC_PHONE | Old phone | $0 | calendar, messages | V1 | AST_MISC_PHONE |
| IT_MISC_KEY | Rental key | $0 | lease access | V1 | AST_MISC_KEY |
| IT_MISC_LEASE | Lease document | $0 | bill schedule | V1 | AST_MISC_LEASE |
| IT_MISC_RECEIPT | Receipt | $0 | ledger record | V1 | AST_MISC_RECEIPT |
| IT_MISC_BASKET | Shopping basket | $0 | borrowed store prop | V1 | AST_MISC_BASKET |
| IT_MISC_CART | Shopping cart | $0 | store prop | V1 | AST_MISC_CART |
| IT_MISC_BADGE | Job badge | $0 | job access | V2 | AST_MISC_BADGE |
| IT_MISC_OFFICE_KEY | Office key | $0 | office access | V3 | AST_MISC_OFFICE_KEY |

## Bundle and placement notes
IT_PC_KIT is a bundle SKU, not a separate mesh: use AST_PC_CASE_1 box thumbnail and expand into base components. Starter PC uses integrated graphics; no dedicated GPU required. Loaned hot plate, broom and screwdriver exist as world props and not sellable inventory. Rental bathroom, sink and fridge fixtures are location-owned, not sellable. All purchased furniture rotates on placement grid with collision preview. Hardware install must check sockets and power; motherboard and CPU mismatch rejects without charging. Food variants use shared package shapes with distinct fictional labels. No paid upgrade makes the simulated market more predictable.
## Asset handoff
Every item has model, icon (transparent square), pickup/placement anchor if required, collision, material and license record. Designer must mark state planned/concept/model/rigged/imported/QA/approved; no asset marked finished from an image alone.
