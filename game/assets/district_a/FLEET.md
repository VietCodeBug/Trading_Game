# Margin Bay road vehicles

## Art source

The eight four-wheel bodies in `bay_fleet.glb` are adaptations of [Free Low Poly Vehicles Pack](https://opengameart.org/content/free-low-poly-vehicles-pack) by Raphael Gonçalves (Rgsdev). The author publishes these under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). See the included [license](Rgsdev-license.txt).

| Source FBX | In-game object | Use |
| --- | --- | --- |
| Sedan | CarSedanBlue | Traffic and kerbside |
| Sports | CarSedanRed | Traffic |
| Pickup | PortPickup | Port cargo, with strapped wooden crates |
| Taxi | WaterfrontTaxi | Waterfront cab |
| Van | VanDelivery | Parcel delivery and kerbside |
| Bus | BayShuttle | Short shuttle fitted to the existing lane |
| Hatchback | ParkHatch | Parked by Mina Market |
| SUV | ParkWagon | Parked opposite the diner |

The Blender script reshapes the bodies and adds trim, vehicle markings, glass seals, plates and custom rolling wheels. The two scooters, courier and cargo fittings are original geometry made with the project's Blender helpers. No downloaded characters, logos or textures are used.

## Rebuild

Download the [original ZIP](https://opengameart.org/sites/default/files/free_low_poly_vehicles_pack_by_rgsdev.zip) outside the project. Run the following from the project root with Blender 4.3 and Godot 4.7. The script verifies the ZIP's SHA-256 digest before reading the selected meshes.

```sh
blender -b -t 2 --python-exit-code 1 -P art_source/bay_fleet.py -- /path/to/free_low_poly_vehicles_pack_by_rgsdev.zip
godot --headless --import
godot --headless --fixed-fps 60 --script tests/bay_fleet_qa.gd
godot --headless --fixed-fps 60 --script tests/district_a_traffic_qa.gd
```

## Scene conventions

Keep each model at the origin with its nose towards Godot −Z. Each axle node ends in `Front` or `Rear` and sits at the wheel centre, one tyre radius above the ground. The two wheels on an axle share a mesh. The scooter has one wheel per axle. Wheel rotation uses the actual distance covered. Lane changes, light phases, physics bodies and interaction points remain under the existing scene's control.

The shader reads surface IDs from UV.x and vertex colours from COLOR. It uses a procedural skyline reflection, with separate responses for glass, chrome, rubber and lamps. The traffic and parked versions share geometry and use separate lamp settings. The two pavement scooters hide the courier. `vehicles.glb` and `rental_motorbike.glb` are retained as legacy assets for the rental fallback.
