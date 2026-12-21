extends Node3D
## Clock Plaza's pedestrian extension. World coordinates except inside Second Chance.
const Games := preload("res://game/city/second_chance.gd")
const DOOR := Vector3(30.5, 0.2, 35)
const HALL := Vector3(160, -42, 0)
const INK := Color("#1c3043")
const GOLD := Color("#ffcf72")
const MINT := Color("#78edce")
const ROSE := Color("#ff6580")

var city: DistrictAWorld
var games := Games.new()
var neon: Node3D
var marquee: Label3D
var bulbs: StandardMaterial3D
var quay_caps: StandardMaterial3D
var clock_open := false
var paper: Label3D
var last_issue := -1
var host: NpcResident
var launch: Node3D
var sea := ShaderMaterial.new()
var materials := {}


func build(world: DistrictAWorld) -> void:
	city = world
	name = "DistrictB"
	world.add_child(self)
	bulbs = city._mat(GOLD, 0.3, 0.2, GOLD, 1.6)
	# Existing end caps double as amber edge markers after dusk.
	quay_caps = city._mat(Color("#bc8f54"), 0.7, 0.05, GOLD, 0.62)
	_promenade()
	_market()
	_casino()
	_hall()
	_update_hours(false)


func _material(color: Color) -> Material:
	if not materials.has(color):
		materials[color] = city._mat(color, 0.7, 0.05)
	return materials[color]


func _block(parent: Node3D, key: String, p: Vector3, size: Vector3, color: Color, solid := false) -> Node3D:
	return city._box(parent, key, p, size, _material(color), solid)


func _sign(parent: Node3D, title: String, p: Vector3, width: float, yaw: float, tint := GOLD) -> void:
	city._add_glowing_sign(parent, title, p, Vector2(width, 0.46), INK, tint, 32, yaw)


func _point(key: String, pos: Vector3, prompt: String, inside := false) -> void:
	city.interactables.append({"id": "bay:" + key, "pos": pos, "prompt": "[E] " + prompt,
		"interior_id": "second_chance" if inside else "", "radius": 1.85})


func _pin(key: String, title: String, pos: Vector3, color: Color) -> void:
	city.minimap_landmarks.append({"id": key, "name": title, "short": title, "pos": pos,
		"color": color, "type": "shop"})


func _market_lettering(title: String, p: Vector3, yaw: float, size: int) -> void:
	var letters := city._label3d(title, size, Color("#ffe7b5"), false)
	letters.position = p
	letters.rotation_degrees.y = yaw
	letters.outline_size = 2
	add_child(letters)


func _promenade() -> void:
	# Match the sidewalk height. Leave the north entrance clear between x=22 and 28.
	var pavement := ShaderMaterial.new()
	pavement.shader = preload("res://game/assets/harbor/market_paving.gdshader")
	city._box(self, "BayWalk", Vector3(26, 0.07, 37), Vector3(16, 0.14, 14), pavement, true)
	# These meshes are authored in world coordinates. Keep the original collision boxes.
	for part in ["Portico", "PlanterGarden", "Barry", "Prints", "ShopHouses", "LanternString",
			"QuayPalms", "CoralTree", "EastTree", "EntryTrim"]:
		city._quay_model(part, self, Vector3.ZERO, "res://game/assets/harbor/market_walk.glb")
	for x in [20, 30]:
		_block(self, "EntryPlanter", Vector3(x, 0.46, 30.4), Vector3(3.9, 0.65, 0.65), INK, true)
	for x in [22.4, 27.6]:
		_block(self, "Gate", Vector3(x, 1.94, 29), Vector3(0.2, 3.6, 0.2), INK, true)
	_market_lettering("N I G H T   M A R K E T", Vector3(25, 4.90, 28.77), 180, 66)
	_market_lettering("C L O C K   P L A Z A", Vector3(25, 4.90, 29.23), 0, 66)
	# Clock plaza newsstand
	var canopy := city._quay_model("WireCanopy", self, Vector3(28, 0.14, 20.5), DistrictAWorld.CLOCK_GARDENS)
	city._street_lights.append(city._add_omni_light(canopy, "ReadingLight", Vector3(-0.45, 2.12, 0),
			Color("#ffdcad"), 0.65, 3.9))
	city._add_collider_box(self, "Noticeboard_Body", Vector3(28, 1.19, 20.5), Vector3(0.25, 2.1, 2.3))
	city._fixture(self, "OakDrawers", Vector3(28, 0.14, 20.5), Vector3(2.30, 0.78, 0.25), -90)
	_block(self, "NewsPanel", Vector3(28, 1.58, 20.5), Vector3(0.23, 1.32, 2.3), INK)
	for side in [-1, 1]:
		_block(self, "NewsFrame", Vector3(27.88, 1.58, 20.5 + side * 1.1), Vector3(0.04, 1.32, 0.05), GOLD)
	_sign(self, "BAY WIRE", Vector3(27.82, 2, 20.5), 2, -90)
	paper = city._label3d("ROOM 101", 32, MINT, false)
	paper.position = Vector3(27.84, 1.23, 20.5)
	paper.rotation_degrees.y = -90
	add_child(paper)
	_point("wire", Vector3(27.35, 0.14, 20.5), "Read Bay Wire")
	for x in [18.1, 33.9]:
		_block(self, "SideRail", Vector3(x, 0.7, 37), Vector3(0.2, 1.1, 14), INK, true)
		_block(self, "RailCap", Vector3(x, 1.27, 37), Vector3(0.26, 0.08, 14), GOLD)
	# Timber boardwalk and harbor. Cover the non-playable background pad.
	for i in 12:
		_block(self, "Planks", Vector3(26, 0.148, 40.15 + i * 0.33), Vector3(16, 0.012, 0.32),
			Color("#b17b57") if i % 2 else Color("#c48d62"))
	sea.shader = preload("res://game/assets/harbor/water.gdshader")
	sea.set_shader_parameter("ripples", preload("res://game/assets/harbor/ripples.png"))
	sea.set_shader_parameter("cumulus", preload("res://game/assets/harbor/cumulus.png"))
	city._box(self, "Harbor", Vector3(24, 0.15, 194), Vector3(680, 0.012, 300), sea, false)
	city._quay_model("Headlands", self, Vector3.ZERO)
	city._cyl(self, "Lighthouse", Vector3(59, 13.85, 96), 1.07, 1.32, bulbs)
	_build_launch()
	sea.set_shader_parameter("mooring", Vector2(launch.position.x, launch.position.z))
	for i in 9:
		var x := 18.0 + i * 2
		city._cyl(self, "Bollard", Vector3(x, 0.705, 43.8), 0.073, 1.1, _material(INK))
		city._cyl(self, "BrassCap", Vector3(x, 1.26, 43.8), 0.079, 0.035, quay_caps)
	for y in [0.57, 1.13]:
		var rail := city._cyl(self, "QuayRail", Vector3(26, y, 43.8), .043, 16, _material(INK))
		rail.rotation.z = PI * .5
	for x in [19.4, 32.6]:
		city._cyl(self, "TreeBed", Vector3(x, 0.28, 41), 0.72, 0.28, _material(INK), true)
	city._spawn_glb_object(city.GLB_PROPS, "ParkBench", self, Vector3(28, 0.15, 41), 0)
	_point("quay", Vector3(28, 0.14, 42), "Read Chartwell's notebook")
	_pin("quay", "Chartwell Pier", Vector3(26, 0.14, 42), MINT)


func _build_launch() -> void:
	launch = city._quay_model("PilotBoat", self, Vector3(24.4, 0.28, 48.3))
	launch.name = "HarborLaunch"
	launch.rotation.y = -0.29
	city._cyl(launch, "Beacon", Vector3(-0.32, 2.84, 0), 0.052, 0.08, bulbs)


func _repair_window(z: float) -> void:
	# Street-facing glass follows the rails in market_walk.py. No collision beyond the stall.
	var pane := city._mat(Color(0.59, 0.82, 0.91, 0.17), 0.1, 0.14)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	city._box(self, "BarryStockGlass", Vector3(19.32, 1.88, z), Vector3(0.016, 0.835, 3.1), pane, false)
	city._box(self, "BarryShowcase", Vector3(21.095, 1.52, z), Vector3(0.71, 0.47, 2.73), pane, false)
	# One shielded task light below the front beam, confined to the two cases.
	var light := city._add_omni_light(self, "BarryCaseLight", Vector3(21.25, 2.53, z),
		Color("#ffe4ba"), 1.25, 2.7)
	light.light_specular = 0.23
	city._box(self, "BarryStrip", Vector3(20.79, 2.60, z), Vector3(0.08, 0.026, 2.68), bulbs, false)
	city._fixture(self, "Stereo", Vector3(21.07, 1.302, z + 0.64), Vector3(0.65, 0.41, 0.17), 85)
	city._fixture(self, "Toolcase", Vector3(21.08, 1.302, z - 0.69), Vector3(0.51, 0.39, 0.35), 103)


func _market() -> void:
	var fronts := city._dressing.piece(city, self, "MarketJoinery")
	for index in 2:
		var motif = DistrictAWorld.ShopDressing.CIRCUIT if index == 0 else DistrictAWorld.ShopDressing.BAY
		city._dressing.print_art(fronts, motif, Vector3(21.59, .658, 33.4 + 4.3 * index), 90, Vector2(.59, .59 if index == 0 else .337))
	for i in 2:
		var z := 33.4 + 4.3 * i
		var accent := Color("#188578") if i == 0 else Color("#cf5a46")
		# Preserve the whole blocked footprint, including the vendor side of each stall.
		city._add_collider_box(self, "Counter_Body", Vector3(20, 0.65, z), Vector3(2.9, 1, 3.3))
		if i == 0:
			city._fixture(self, "Fluted", Vector3(20.96, 0.15, z), Vector3(3.29, 1, 0.99), 90)
			_repair_window(z)
		else:
			for offset in [-0.82, 0.82]:
				city._fixture(self, "OakDrawers", Vector3(20.96, 0.15, z + offset), Vector3(1.63, 1, 1.02), 90)
				city._fixture(self, "Books", Vector3(18.89, 1.353, z + offset), Vector3(1.02, 0.44, 0.3), 90)
		for side in [-1, 1]:
			var shelf_y := 2.366 if i == 0 else 2.023
			city._fixture(self, "Box", Vector3(18.84, shelf_y, z + side * 0.86), Vector3(1.1, 0.46, 0.54), 90)
		_market_lettering("BARRY'S USED TECH" if i == 0 else "MARGIN PRINTS",
			Vector3(21.901, 2.356, z), 90, 42)
		city.minimap_buildings.append({"pos": Vector2(20, z), "size": Vector2(3, 3.4), "color": accent, "label": ""})
	_point("barry", Vector3(22, 0.14, 33.4), "Inspect Barry's monitors")
	_point("prints", Vector3(22, 0.14, 37.7), "Read the market paper")
	_pin("barry", "Barry's Market", Vector3(22.5, 0.14, 33.4), GOLD)
	for z in [32, 39]:
		for side in [22, 30]:
			_block(self, "Pole", Vector3(side, 2.15, z), Vector3(0.09, 4, 0.09), INK, true)
		for j in 11:
			var x := 22.5 + j * 0.7
			var y := (5.32 if z == 32 else 3.45) + 0.38 * pow((x - 26.0) / 4.0, 2)
			city._cyl(self, "Lantern", Vector3(x, y, z), 0.148, 0.11, bulbs)
		city._add_omni_light(self, "StreetLight", Vector3(25, 3.45, z), GOLD, 1.15, 6)


func _casino() -> void:
	_block(self, "Theater", Vector3(34.5, 3.14, 35), Vector3(6, 6, 8), Color("#632445"), true)
	_block(self, "Cornice", Vector3(34.4, 6.1, 35), Vector3(6.5, 0.25, 8.4), INK)
	_block(self, "Entry", Vector3(31.43, 1.58, 35), Vector3(0.14, 2.88, 2.7), INK)
	_block(self, "Canopy", Vector3(30.65, 3.12, 35), Vector3(2, 0.26, 7.9), INK)
	for side in [-1, 1]:
		_block(self, "Brass", Vector3(31.32, 1.39, 35 + side * 0.18), Vector3(0.06, 0.62, 0.06), GOLD)
		for i in 3:
			_block(self, "FlutedPier", Vector3(31.34, 3.1, 35 + side * (2.9 + i * 0.36)),
				Vector3(0.31, 6.1 - i * 0.45, 0.2), GOLD if i == 0 else ROSE)
	_sign(self, "SECOND CHANCE", Vector3(31.35, 5.12, 35), 5.1, -90, GOLD)
	var title := city._label3d("C A S I N O", 112, ROSE, false)
	title.position = Vector3(31.32, 4.25, 35)
	title.rotation_degrees.y = -90
	add_child(title)
	marquee = city._label3d("", 34, MINT, false)
	marquee.position = Vector3(31.27, 2.51, 35)
	marquee.rotation_degrees.y = -90
	add_child(marquee)
	neon = Node3D.new()
	add_child(neon)
	for i in 24:
		city._cyl(neon, "Bulb", Vector3(29.64, 3.12, 31.32 + i * 0.32), 0.075, 0.14, bulbs)
	city._add_omni_light(neon, "MarqueeLight", Vector3(29.9, 2.62, 35), ROSE, 2.2, 6)
	_point("door", DOOR, "Second Chance • 18:00 - 03:00")
	_pin("casino", "Second Chance", DOOR, ROSE)
	city.minimap_buildings.append({"pos": Vector2(34.5, 35), "size": Vector2(6, 8), "color": ROSE, "label": ""})


func _hall() -> void:
	var room := city._make_interior_shell("second_chance", "SecondChance", HALL,
		Vector3(18, 5, 14), _material(Color("#401e38")), _material(INK), _material(GOLD),
		_material(Color("#15192e")), DOOR, PI / 2)
	_block(room, "Runner", Vector3.ZERO, Vector3(3.1, 0.02, 13.9), Color("#aa324c"))
	for side in [-1, 1]:
		_block(room, "Trim", Vector3(side * 1.51, 0.012, 0), Vector3(0.055, 0.01, 13.9), GOLD)
		var tint := MINT if side < 0 else ROSE
		_sign(room, "LUCKY LANE" if side < 0 else "SUNSET CLUB", Vector3(side * 5.6, 3.2, -6.84), 4, 0, tint)
		for z in [-3, 3]:
			city._add_omni_light(room, "HouseLight", Vector3(side * 4, 3.5, z), Color("#ffdfbe"), 2.2, 10)
			city._cyl(room, "Pendant", Vector3(side * 4, 4.25, z), 0.62, 0.32, bulbs)
		for j in 7:
			_block(room, "WallRib", Vector3(side * 8.85, 2.5, -6 + j * 2), Vector3(0.2, 5, 0.15), tint)
	_sign(room, "BAY STAGE", Vector3(0, 3.42, -6.84), 4.7, 0)
	_block(room, "Stage", Vector3(0, 0.21, -5.9), Vector3(6.5, 0.42, 2.1), INK, true)
	var spots := [Vector3(-4, 0, 2.6), Vector3(-4, 0, -1.8), Vector3(4, 0, 2.6),
		Vector3(4, 0, -1.8), Vector3(-1.65, 0, -5.45), Vector3(1.65, 0, -5.45)]
	for i in spots.size():
		var p: Vector3 = spots[i]
		var title: String = Games.TITLES[i]
		if i < 3:
			city._cyl(room, "Base", p + Vector3.UP * 0.5, 0.56, 1, _material(INK), true)
			city._cyl(room, "BrassRim", p + Vector3.UP, 1.14, 0.16, _material(GOLD), true)
			city._cyl(room, "Felt", p + Vector3.UP * 1.09, 1.07, 0.04, _material(Color("#147064")))
			if i == 2:
				_wheel(room, p + Vector3.UP * 1.15, false)
			else:
				for j in 3:
					var die := p + Vector3(j * 0.38 - 0.38, 1.27, 0)
					_block(room, "Die", die, Vector3.ONE * 0.31, Color("#fff3df")).rotation.y = j * 0.32
					city._cyl(room, "Pip", die + Vector3.UP * 0.16, 0.047, 0.02, _material(ROSE))
		elif i == 3:
			for j in [-1, 0, 1]:
				var machine := p + Vector3(j * 1.1, 1, 0)
				_block(room, "Cabinet", machine, Vector3(1, 2, 0.8), INK, true)
				for k in 3:
					_block(room, "Reel", machine + Vector3(k * 0.28 - 0.28, 0.34, 0.42),
						Vector3(0.22, 0.46, 0.06), [MINT, GOLD, ROSE][k])
		elif i == 4:
			_block(room, "Board", p + Vector3.UP * 1.5, Vector3(2, 1.7, 0.18), Color("#14645d"))
			var label := city._label3d("03   14   25\n32   40   51\n61   72   89", 57, GOLD, false)
			label.position = p + Vector3(0, 1.5, 0.1)
			room.add_child(label)
		else:
			_wheel(room, p + Vector3.UP * 1.45, true)
		_sign(room, title, p + Vector3(0, 2.71, -0.25), 2.7, 0)
		_point(str(i), HALL + p + Vector3.BACK * 1.16, "Play " + title, true)


func _wheel(parent: Node3D, p: Vector3, upright: bool) -> void:
	var wheel := Node3D.new()
	parent.add_child(wheel)
	wheel.position = p
	if upright:
		wheel.rotation.x = PI / 2
	city._cyl(wheel, "Rim", Vector3.ZERO, 0.82, 0.12, _material(GOLD))
	city._cyl(wheel, "Hub", Vector3.UP * 0.09, 0.3, 0.12, _material(INK))
	for j in 16:
		var angle := j * TAU / 16
		var offset := Vector3(0, 0.08, 0.55).rotated(Vector3.UP, angle)
		_block(wheel, "Pocket", offset, Vector3(0.18, 0.06, 0.39), ROSE if j % 2 else INK).rotation.y = angle


func _update_hours(value: bool) -> void:
	clock_open = value
	neon.visible = value
	marquee.text = "OPEN   /   FREE PLAY" if value else "CLOSED   /   18:00 - 03:00"


static func is_open(minutes: float) -> bool:
	return minutes >= 1080 or minutes < 180


func tick(player: RigTestPlayer) -> void:
	if not player:
		return
	if player.global_position.z > 20:
		launch.position.y = 0.28 + sin(city.beacon_time * 1.6) * 0.065
		launch.rotation.x = sin(city.beacon_time * 1.15) * 0.045
	if not host:
		host = NpcResident.new()
		host.name = "HypeKid"
		host.position = Vector3(6.15, 0.04, 2.35)
		host.in_interior = true
		city._shop_interiors.second_chance.root.add_child(host)
		host.setup("HypeKid", "Risk coach", GOLD, player, -65, [], [], "hypekid", "npc1")
		_point("hype", HALL + Vector3(5.92, 0.04, 2.9), "Talk to HypeKid", true)
	var now := is_open(player.game_minutes)
	if now != clock_open:
		_update_hours(now)
	if not now and city.active_interior_id == "second_chance" and not city._shop_transitioning:
		city.close_active_dialogue()
		city.exit_shop_interior(player)
	var issue := city.forex_session.quote_index if city.forex_session.has_session() else 0
	if issue != last_issue:
		last_issue = issue
		paper.text = ["HELP WANTED", "TAX ALERT", "CORRECTION"][issue]


func interact(key: String, player: RigTestPlayer) -> void:
	var hud := city._get_hud()
	if not hud:
		return
	tick(player)
	if key == "door" and clock_open:
		city.enter_shop_interior("second_chance", player)
		return
	if key.is_valid_int():
		if clock_open and city.active_interior_id == "second_chance":
			games.show_table(hud, key.to_int())
		return
	var stories := [
		"Waiting for Rumb's press conference. Start a practice session at the PC in Room 101.",
		"Rumb: 'A tax on all imports...' The microphone cut out. Nobody has the full quote yet.",
		"Correction: Rumb's import tax applies to one vending machine on the second floor."
	]
	var posts := [
		"HypeKid: Buying a third monitor. The first two can't fit all my profits.",
		"HypeKid: Just emailed my resignation. Financial freedom!",
		"HypeKid: Monitor for sale. Includes a template for asking for your job back."
	]
	var pages := {
		"door": ["Second Chance", "Open 18:00 - 03:00. Tonight: HypeKid's risk management class. Meet at the roulette table."],
		"hype": ["HypeKid", "Yes, I sold my monitor. Now I use the screens here." if last_issue == 2 else "Welcome to risk management class. Today is the practical exam."],
		"wire": ["Bay Wire", stories[last_issue] + "\n" + posts[last_issue]],
		"prints": ["Margin Prints", stories[last_issue]],
		"barry": ["Barry's Used Tech", "Fresh consignment from HypeKid. Resume still open on screen two." if last_issue == 2 else "Three monitors on display. Two show charts. One just says 'Reconnect'."],
		"quay": ["Chartwell's notebook", "A headline is half a sentence. The other half cost HypeKid his desk." if last_issue == 2 else "Write down what would change your mind before you open a trade."]
	}
	if pages.has(key):
		hud.call("open_dialogue", pages[key][0], MINT, pages[key][1], [{"label": "Back to the street"}])
