# 07 — World and asset production bible

## Style reference
Use IAN, Ledger, Mina, Big Al and HypeKid concept sheets; adult cartoon indie simulation with long faces, heavy eyelids, chunky simple hair and restrained colors. Original human designs. Environment simple stylized geometry with believable adult-scale furniture, slightly exaggerated proportions, worn surfaces, graphic signs, matte materials. Avoid chibi, anime, photorealism, glossy clay, extreme bevels and mismatched asset packs. Poor rooms are visibly worn but readable, rich rooms brighter/cleaner, not a different art style.

## Location registry
| ID | Release | Layout / interaction |
|---|---|---|
| LOC_RENTAL | V1 | 5×4m main room + 2×2m bath; dirty empty floor, window, door, sockets, sink, shower, loan hot plate; place furniture |
| LOC_HUB | V1 | ~60×45m compact block; spawn, sidewalks, rental entrance, job board, shop storefronts, benches |
| LOC_STORE | V1 | 12×10m store; entry, 3 aisles, checkout, sale table, back stock, clearance posters; used-goods counter |
| LOC_JOB | V1 | 8×6m shed/board; street-cleaning route around hub; loan tools, pay desk |
| LOC_REST | V1 | 8×8m cheap restaurant; counter, 3 tables, dish station |
| LOC_USED | V2 | Dedicated used-electronics/furniture shop; V1 uses counter in store, same vendor ID |
| LOC_PAWN | V2 | Pawn counter and resale storage |
| LOC_STUDIO | V2 | 7×6m main + 3×2m bath; more furniture slots |
| LOC_WARE | V3 | Dedicated warehouse; V2 job uses shared job yard |
| LOC_CONSTRUCT | V3 | Dedicated site; V2 uses fenced job yard |
| LOC_MODERN | V3 | Modern apartment |
| LOC_PENT | V3 | Penthouse |
| LOC_MANSION | V3 | Mansion |
| LOC_OFFICE | V3 | Small office with desk stations |
| LOC_CAFE | V3 | Cafe/social location |

V2 delivery occurs on hub doors, V2 construction/warehouse jobs reuse job zone; no extra map needed. Traversal between V1 locations target <30 sec; scale 1 unit = 1m. Door opening min 1.0×2.1m, main aisles 1.6m, crowd aisle 2.2m, collider capsule starting 0.35m radius. Test actual movement and accessibility. Use modular wall kit, no huge open world. Player cannot enter unfinished doors.

## Non-item environment asset inventory
Each row is one model family; quantities are variants/instances, not necessarily unique meshes. Item assets are listed separately in 06. Min release cumulative.
| Asset ID | Release | Model brief / technical requirements |
|---|---|---|
| AST_ENV_WALL | V1 | Modular wall 1m/2m/4m, clean/dirty textures, sockets |
| AST_ENV_FLOOR | V1 | Floor tile, worn wood, concrete; UV tiling |
| AST_ENV_CEILING | V1 | Flat panel, light mount |
| AST_ENV_DOOR | V1 | Door frame and hinged separate leaf, handle, lock |
| AST_ENV_WINDOW | V1 | Window and frame, simple glass |
| AST_ENV_SHOWER | V1 | Stall, tap, curtain, interact anchor |
| AST_ENV_SINK | V1 | Sink, tap, mirror; water FX |
| AST_ENV_TOILET | V1 | Toilet fixture; seat animation optional V2 |
| AST_ENV_FRIDGE | V1 | Rental fridge, separate door pivot |
| AST_ENV_TRASH | V1 | Litter pile 3 variants, removable |
| AST_ENV_DIRT | V1 | Decal patches 3 variants, cleanup visibility |
| AST_ENV_SIDEWALK | V1 | Pavement modular straight/corner |
| AST_ENV_ROAD | V1 | Road straight/intersection, painted lines |
| AST_ENV_BUILDING | V1 | 3 facade variants, fake inaccessible interiors |
| AST_ENV_SIGN | V1 | Store, restaurant, job board signs |
| AST_ENV_LAMPPOST | V1 | Simple light pole, day/night |
| AST_ENV_BENCH | V1 | Sit anchor |
| AST_ENV_DUMPSTER | V1 | Lid and trash deposit anchor |
| AST_ENV_TREE | V1 | Two simple stylized tree variants |
| AST_ENV_SHELF | V1 | Retail shelving with 3 height levels |
| AST_ENV_CHECKOUT | V1 | Counter, scanner mount, queue marker |
| AST_ENV_SALE_TABLE | V1 | Sale display bin and banner socket |
| AST_ENV_PRICE_TAG | V1 | UI-driven price, no baked prices |
| AST_ENV_CART | V1 | Wheeled cart, controlled physics |
| AST_ENV_REST_TABLE | V1 | Table/chairs, eat anchors |
| AST_ENV_DISH_STATION | V1 | Sink, rinse, drying rack, plate slots |
| AST_ENV_JOB_BOARD | V1 | Shift cards via UI |
| AST_ENV_WORK_CRATE | V1 | Carryable box, collision |
| AST_ENV_PLATE | V1 | Dirty/clean/broken variants |
| AST_ENV_USED_COUNTER | V1 | Display starter equipment |
| AST_ENV_PAWN_COUNTER | V2 | Quote counter, display shelves |
| AST_ENV_WARE_RACK | V2 | Reusable yard racks and sorting bins |
| AST_ENV_BUILD_STACK | V2 | Material stack, safety cones |
| AST_ENV_DELIVERY_DOOR | V2 | 4 numbered doors, delivery anchors |
| AST_ENV_STUDIO_KIT | V2 | Cleaner walls, floor, fixtures |
| AST_ENV_LUX_KIT | V3 | Modular premium walls, wood, glass, stone |
| AST_ENV_OFFICE_KIT | V3 | Office glass partition, station, meeting table |
| AST_ENV_CAFE_KIT | V3 | Counter, cup racks, machine |
| AST_PROP_RENT_CLIPBOARD | V1 | Ledger hand socket |
| AST_PROP_JOB_CLIPBOARD | V1 | Big Al hand socket |
| AST_PROP_SCANNER | V1 | Mina hand socket |
| AST_PROP_PHONE | V1 | IAN and HypeKid variant |
| AST_PROP_RADIO | V1 | Guard / Big Al accessory |
| AST_PROP_CASH | V1 | Bills/coins generic fictional texture |
| AST_PROP_KEY | V1 | Key handoff |
| AST_PROP_BAG | V2 | Grocery/delivery bag variants |
| AST_PROP_ROACH | V2 | Simplified cartoon bug |
| AST_PROP_CAR | V3 | Static/cosmetic vehicle initially; driving not required |

## Model/texture/rig conventions
Proposed engine-agnostic targets (validate actual engine): hero 8–15k triangles, named NPC 5–10k, crowd 2–5k, small prop 100–800, furniture 500–2500; avoid excessive microdetail. Hero 1024–2048 atlas, prop 256–1024, consistent texel density; base color/roughness/normal where justified, no unnecessary 4K. Export GLB/glTF or approved engine-native format, meters, applied transforms, ground pivot for furniture, hinge pivots for doors, hand sockets on props. Original editable source (.blend or agreed source) plus runtime exports. Human rig shared humanoid skeleton, consistent bone names, root at floor, neutral T-pose, separate eyes/brows/mouth controls; clothing fitted to base and tested in movement. No concept image used as a fake 3D character.
## Folder convention
Art/References/Characters; Art/Source/{Characters,Environment,Props,UI,Audio}; Assets/{Characters,Environment,Props,Animations,Materials,Textures,UI,Audio}; Data/{Items,Events,Quests,NPC,Markets}. File name ast_<category>_<name>_<variant>.<ext>. ID in manifest; no spaces, stable slug. Each asset row: id, release, owner, source file, runtime file, preview, units, bounds, triangles, texture resolution, material count, collision, sockets, license, dependencies, QA status. Third-party assets require source and license approval; no stolen brands or screenshots as textures.

## Acceptance per asset
Check silhouette against reference, front/side/back, in-engine scale, readable at gameplay camera, collisions, pivots, no clipping, no missing textures, animation integration, stable FPS under crowd scenario. Review in-engine screenshot plus source/export/license evidence. Budget values are proposals, not measured performance.
