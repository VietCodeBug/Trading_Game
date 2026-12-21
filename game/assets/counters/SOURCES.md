# Margin Bay shop kit

The 19 source models and their material maps are from [Poly Haven](https://polyhaven.com/). Poly Haven releases these assets under [CC0 1.0](https://polyhaven.com/license), which permits commercial use, modification and redistribution. No preview renders from the catalogue are bundled.

The game loads `shop_kit.glb` locally. The mesh names below are the keys used in `district_a_world.gd` and `district_b.gd`. The kit contains meshes and materials only. Placement and existing solid footprints stay in the city scripts.

| Mesh | Original model | Artist | Source glTF MD5 |
| --- | --- | --- | --- |
| Fluted | [Modern Wooden Cabinet](https://polyhaven.com/a/modern_wooden_cabinet) | Patrik Pangerl | `623406579e948eb75ff52ec1498085c8` |
| OakDrawers | [Vintage Wooden Drawer 01](https://polyhaven.com/a/vintage_wooden_drawer_01) | James Ray Cock | `88e36661f5a778b4b5b2c4a3715c4e11` |
| Painted | [Painted Wooden Cabinet](https://polyhaven.com/a/painted_wooden_cabinet) | Kirill Sannikov | `43f7a37a61773dadbafd46ab51b97c9e` |
| ServiceDesk | [Metal Office Desk](https://polyhaven.com/a/metal_office_desk) | Ulan Cabanilla | `723956efef6da35ad41494efa5c3b820` |
| Register | [Cash Register 01](https://polyhaven.com/a/CashRegister_01) | Joe Seabuhr | `8fdef843898a54d6638f140b9737873b` |
| Brewer | [Coffee Cart 01](https://polyhaven.com/a/CoffeeCart_01) | Joe Seabuhr | `29a775b98a898b38dc8a34b53e2a65e9` |
| Pots | [Pot Enamel 01](https://polyhaven.com/a/pot_enamel_01) | Kuutti Siitonen | `84ddd8d2e210d11788dbcb1670b0e530` |
| Books | [Book Encyclopedia Set 01](https://polyhaven.com/a/book_encyclopedia_set_01) | John Malcolm | `d0a77d421a6ea2c9d82bcaaa64e8479b` |
| Laptop | [Classic Laptop](https://polyhaven.com/a/classic_laptop) | Arrangemonk | `7eeb1538a6b917c5e08a55a6c77695cf` |
| Stereo | [Boombox](https://polyhaven.com/a/boombox) | Thomas Paul Mouilleron | `5ee2b292c7bce0849e3a4ee7cc971460` |
| Stationery | [Stationery Supplies](https://polyhaven.com/a/stationery_supplies) | Mateusz Sadek | `f52db97749d2a35edc088e5885d0d8b9` |
| Clipboard | [Clipboard](https://polyhaven.com/a/clipboard) | ProgrammerOnCoffee | `15f5e2ef74129add39b4723c381f7f5c` |
| Box | [Wooden Crate 01](https://polyhaven.com/a/wooden_crate_01) | James Ray Cock | `33df4d2ae00186d4b64e878466c9e22e` |
| Toolcase | [Metal Toolbox](https://polyhaven.com/a/metal_toolbox) | Mateusz Sadek | `bffa3fc13c4599e731df432257f11e3a` |
| Shelf | [Wooden Display Shelves 01](https://polyhaven.com/a/wooden_display_shelves_01) | James Ray Cock | `e807901382c7223238c5c3fd5bad5d8e` |
| Groceries | [Long Life Food](https://polyhaven.com/a/long_life_food) | Mia Pecina Zorko | `fbdae30e5d57523abf1582a9c794ee79` |
| Cake | [Carrot Cake](https://polyhaven.com/a/carrot_cake) | Greg Zaal, James Ray Cock | `043edc5a13142cd57fe84d0ffa2e639d` |
| Pastry | [Croissant](https://polyhaven.com/a/croissant) | Greg Zaal, Dario Barresi | `03127b1168ad97dd71f52032a286248f` |
| Lime | [Food Lime 01](https://polyhaven.com/a/food_lime_01) | Oliver Harries | `1b24ddf8c097918e6e9c134c59bd852d` |

## Rebuilding the kit

Download each linked model as a 1K glTF. Keep its binary and textures in the original relative paths under `<source>/<asset_id>/`. The glTF and all its dependencies were checked against the MD5 values from the Poly Haven files API during import.

```sh
blender -b -t 2 -P art_source/shop_counters.py -- /path/to/source
godot --headless --editor --import
godot --headless --fixed-fps 60 --script tests/shop_counters_qa.gd
```

The Blender script joins each assembly, normalizes its footprint and reduces selected meshes. It separates the worktop equipment from the coffee cart, puts the pencils into their cup and limits the texture resolution of small objects. Godot generates LODs and keeps the textures embedded.

## Store interiors

Run `blender -b -t 2 -P art_source/shop_interiors.py` to regenerate `game/assets/harbor/shop_interiors.glb` with Blender 4.3. Each room has one authored mesh for fixtures behind the counter. `shop_trim.gdshader` reads the metal and lamp colours defined in that script. The register, coffee machine, pots and counter bodies still use the kit above.

`shop_floor.gdshader` samples existing materials from `game/assets/district_a`. It places contact shading in room coordinates, using the same counter centres and dimensions as the existing collision bodies. The walls also reuse the project's brick and tile textures. There are no new network dependencies.

## Storefronts and seating

The new display joinery, bench equipment, seating, produce, dishes, light fittings, panelling and parcel bay details are original meshes. Rebuild `game/assets/harbor/shop_streets.glb` from the project root with Blender 4.3 using `blender -b -t 2 --python-exit-code 1 -P art_source/shop_streets.py`. It imports the existing modelling helpers from `harbor_details.py`, `market_walk.py` and `shop_interiors.py` without rebuilding their own GLBs. The shop window displays also reuse Groceries, Cake and Toolcase from the existing kit documented above.

The nine SVGs in `prints/` are original vector drawings, with no font or image dependencies. Their shop colours are shared by the framed interior prints and the street signs. The sample charts and test patterns are drawn by `demo.gdshader` independently of market data. The clear frontage glass is shaded by `window.gdshader`. The opaque front doors seen on the way out screen the physical room shells used for transitions.

Keep the footprints in `district_a_world.gd` with the placement code. The contact shading is computed on the floor in shop coordinates. `shop_dressing.gd` only adds visual nodes beneath the corresponding room or building. Use `godot --headless --fixed-fps 60 --script tests/shop_walk_qa.gd` for the room and seat tests.
