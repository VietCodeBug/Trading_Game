class_name MarginBayCity
extends Node3D

# Compact playable 3D Neighborhood City ("Margin Bay" — Broke Trader GDD 07):
# LOC-01: Nhà trọ của Ian (Poor Apartment)
# LOC-02: Khu phố trung tâm Margin Bay (Roads, Crosswalks, Sidewalks, Park, Job Board, Streetlamps, Cars)
# LOC-03: Siêu thị Mina Noodles Mart (Storefront, Awning, Props Display Counter, Shopping Carts)
# LOC-04: Khu Việc Làm & Kho Hàng (Loading Dock Ramp, Stacked Boxes/Pallets, Cleaning & Pouring Zone)
# LOC-05: Quán Ăn Bình Dân (Diner, Outdoor Tables, Menu Sign)

signal interact_target_changed(prompt: String, target_id: String)

var interactables: Array[Dictionary] = []
var prop_pedestals: Dictionary = {}
var seat_anchor: Node3D
var keyboard_keys: Array[Dictionary] = []
var key_pulse_timers: Array[float] = []
var chart_bars: Array[MeshInstance3D] = []
var chart_time := 0.0
var nearest_target_id := ""
var nearest_prompt := ""

func _ready() -> void:
	_setup_sky_and_lights()
	_build_roads_and_sidewalks()
	_build_apartment_building()       # LOC-01
	_build_mina_supermarket()         # LOC-03
	_build_warehouse_job_zone()       # LOC-04
	_build_cheap_restaurant()         # LOC-05
	_build_central_plaza_and_props()  # LOC-02: Job Board, Props Counter, Street Furniture, Cars, Trees
	_build_skyline_backdrop()

func _process(delta: float) -> void:
	chart_time += delta
	for i in chart_bars.size():
		var bar := chart_bars[i]
		var wave := 0.55 + 0.45 * sin(chart_time * 1.6 + float(i) * 0.55)
		bar.scale.y = lerpf(0.35, 1.35, wave)

func trigger_keyboard_finger(finger_slot: int) -> void:
	if keyboard_keys.is_empty():
		return
	var idx := finger_slot % keyboard_keys.size()
	key_pulse_timers[idx] = 1.0

func set_prop_visible_on_table(prop_id: String, shown: bool) -> void:
	for key in prop_pedestals.keys():
		var node: Node3D = prop_pedestals[key]
		if key == prop_id:
			node.visible = shown
		elif not shown:
			node.visible = true

func show_all_table_props() -> void:
	for key in prop_pedestals.keys():
		var node: Node3D = prop_pedestals[key]
		node.visible = true

func update_nearest_interactable(player_pos: Vector3, is_seated: bool) -> void:
	var best_id := ""
	var best_prompt := ""
	var best_dist := 2.0
	if is_seated:
		best_id = "stand_up"
		best_prompt = "[E] Đứng dậy   |   [V] Đổi góc nhìn 1 / 3"
	else:
		for item in interactables:
			var pos: Vector3 = item.pos
			var d := Vector2(player_pos.x - pos.x, player_pos.z - pos.z).length()
			if d < best_dist:
				best_dist = d
				best_id = item.id
				best_prompt = item.prompt
	if best_id != nearest_target_id or best_prompt != nearest_prompt:
		nearest_target_id = best_id
		nearest_prompt = best_prompt
		interact_target_changed.emit(nearest_prompt, nearest_target_id)

func get_nearest_target_id() -> String:
	return nearest_target_id

func get_seat_transform() -> Transform3D:
	return seat_anchor.global_transform if seat_anchor else Transform3D.IDENTITY

# ==============================================================================
# Sky & Coastal Golden-Hour Daylight
# ==============================================================================
func _setup_sky_and_lights() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#3e74ad")
	sky_mat.sky_horizon_color = Color("#f0d8b6")
	sky_mat.ground_bottom_color = Color("#4d5560")
	sky_mat.ground_horizon_color = Color("#c8bea8")
	sky_mat.sun_angle_max = 22.0

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.72
	env.ambient_light_energy = 0.82
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 0.55
	env.ssao_intensity = 1.65
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.14
	env.fog_enabled = true
	env.fog_light_color = Color("#dfeaf2")
	env.fog_density = 0.0045

	var we := WorldEnvironment.new()
	we.name = "CityEnvironment"
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "GoldenSun"
	sun.light_color = Color("#ffeed4")
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.directional_shadow_max_distance = 65.0
	sun.position = Vector3(18.0, 24.0, 16.0)
	add_child(sun)
	sun.look_at(Vector3.ZERO, Vector3.UP)

	var fill := DirectionalLight3D.new()
	fill.name = "SkyFill"
	fill.light_color = Color("#b5d6ff")
	fill.light_energy = 0.48
	fill.position = Vector3(-16.0, 12.0, -14.0)
	add_child(fill)
	fill.look_at(Vector3.ZERO, Vector3.UP)

# ==============================================================================
# Roads, Crosswalks, Sidewalks & Perimeter Curbs
# ==============================================================================
func _build_roads_and_sidewalks() -> void:
	var asphalt := _mat(Color("#323842"), 0.88, 0.02)
	var sidewalk := _mat(Color("#c4c0b6"), 0.85, 0.02)
	var curb := _mat(Color("#9e9b93"), 0.82, 0.02)
	var grass := _mat(Color("#5a8c52"), 0.92, 0.0)
	var white_paint := _mat(Color("#eae6dc"), 0.72, 0.0)
	var yellow_paint := _mat(Color("#e8b938"), 0.68, 0.0)

	# Base ground plane (playable 56m x 56m)
	_box(self, "CityGround", Vector3(0.0, -0.25, 0.0), Vector3(64.0, 0.5, 64.0), asphalt, true)

	# 4 Quadrant Sidewalk Blocks (leaving 7m wide crossroad streets along X=0 and Z=0!)
	var quad_centers := [
		Vector3(-14.5, 0.06, -14.5), # NW: Ian's Apartment
		Vector3(14.5, 0.06, -14.5),  # NE: Mina Supermarket
		Vector3(14.5, 0.06, 14.5),   # SE: Warehouse / Job Zone
		Vector3(-14.5, 0.06, 14.5),  # SW: Cheap Restaurant
	]
	for idx in quad_centers.size():
		var c: Vector3 = quad_centers[idx]
		_box(self, "Sidewalk_%d" % idx, c, Vector3(21.0, 0.12, 21.0), sidewalk, true)
		_box(self, "Curb_%d" % idx, c + Vector3(0, 0.01, 0), Vector3(21.25, 0.10, 21.25), curb, false)

	# Green lawn strips along outer park edges
	_box(self, "LawnNW", Vector3(-19.0, 0.13, -6.5), Vector3(5.0, 0.04, 4.2), grass, false)
	_box(self, "LawnSW", Vector3(-19.0, 0.13, 6.5), Vector3(5.0, 0.04, 4.2), grass, false)

	# Crisp crosswalk zebra stripes at all 4 intersection entries!
	for side in [-4.5, 4.5]:
		for i in range(-3, 4):
			_box(self, "CrossX_%d_%d" % [int(side), i], Vector3(side, 0.012, float(i) * 0.92), Vector3(1.8, 0.015, 0.42), white_paint, false)
			_box(self, "CrossZ_%d_%d" % [int(side), i], Vector3(float(i) * 0.92, 0.012, side), Vector3(0.42, 0.015, 1.8), white_paint, false)

	# Dashed yellow center road lines
	for d in [8.5, 13.0, 17.5, 22.0]:
		for sgn in [-1.0, 1.0]:
			_box(self, "DashX", Vector3(d * sgn, 0.012, 0.0), Vector3(2.2, 0.014, 0.16), yellow_paint, false)
			_box(self, "DashZ", Vector3(0.0, 0.012, d * sgn), Vector3(0.16, 0.014, 2.2), yellow_paint, false)

	# Perimeter low boundary barriers at ±25m
	var fence_mat := _mat(Color("#545f6e"), 0.68, 0.2)
	_box(self, "BoundN", Vector3(0, 0.6, -25.5), Vector3(52.0, 1.2, 0.4), fence_mat, true)
	_box(self, "BoundS", Vector3(0, 0.6, 25.5), Vector3(52.0, 1.2, 0.4), fence_mat, true)
	_box(self, "BoundW", Vector3(-25.5, 0.6, 0), Vector3(0.4, 1.2, 52.0), fence_mat, true)
	_box(self, "BoundE", Vector3(25.5, 0.6, 0), Vector3(0.4, 1.2, 52.0), fence_mat, true)

# ==============================================================================
# LOC-01: Poor Apartment (Nhà trọ của Ian — NW Block)
# ==============================================================================
func _build_apartment_building() -> void:
	var root := Node3D.new()
	root.name = "LOC01_IanApartment"
	root.position = Vector3(-13.5, 0.12, -13.5)
	add_child(root)

	var brick := _mat(Color("#b66a50"), 0.84, 0.02)
	var trim := _mat(Color("#dcd4c4"), 0.78, 0.02)
	var roof := _mat(Color("#474d57"), 0.88, 0.05)
	var door_mat := _mat(Color("#4d3424"), 0.65, 0.05)
	var win_warm := _mat(Color("#f4d084"), 0.2, 0.0, Color("#ffb84d"), 1.1)
	var win_dark := _mat(Color("#2d3e52"), 0.25, 0.2)
	var metal := _mat(Color("#363d47"), 0.48, 0.7)

	# Main 3-story apartment massing
	_box(root, "MainBody", Vector3(0, 4.6, 0), Vector3(9.6, 9.2, 7.6), brick, true)
	_box(root, "RoofSlab", Vector3(0, 9.35, 0), Vector3(10.0, 0.35, 8.0), roof, false)
	_box(root, "FloorBelt1", Vector3(0, 3.1, 0), Vector3(9.85, 0.22, 7.85), trim, false)
	_box(root, "FloorBelt2", Vector3(0, 6.2, 0), Vector3(9.85, 0.22, 7.85), trim, false)

	# Entry stoop + door + warm porch light facing +Z street
	_box(root, "Stoop", Vector3(0, 0.16, 4.2), Vector3(2.8, 0.32, 1.1), trim, true)
	_box(root, "FrontDoor", Vector3(0, 1.48, 3.82), Vector3(1.35, 2.32, 0.14), door_mat, false)
	_box(root, "Awning", Vector3(0, 2.82, 4.45), Vector3(3.1, 0.18, 1.35), _mat(Color("#34506b"), 0.7, 0.1), false)

	# Windows across 3 stories (Ian's glowing 2nd-floor room!)
	for floor_i in 3:
		var wy := 1.65 + float(floor_i) * 3.05
		for wx: float in [-3.2, 0.0, 3.2]:
			if floor_i == 0 and absf(wx) < 0.5:
				continue
			var is_ian_room: bool = (floor_i == 1 and wx > 1.0)
			_box(root, "WinFrame", Vector3(wx, wy, 3.84), Vector3(1.55, 1.65, 0.12), trim, false)
			_box(root, "WinGlass", Vector3(wx, wy, 3.88), Vector3(1.32, 1.42, 0.08), win_warm if is_ian_room else win_dark, false)

	# Rooftop water tank + AC unit
	_cyl(root, "WaterTank", Vector3(-2.6, 10.6, -1.0), 0.95, 1.7, metal)
	_box(root, "ACUnit", Vector3(2.8, 4.4, 4.08), Vector3(0.85, 0.58, 0.42), trim, false)

	_sign_board(root, "NHÀ TRỌ IAN — [E] Vào phòng", Vector3(0.0, 3.55, 4.1), Color("#ffe3a8"))
	interactables.append({
		"id": "enter_apartment",
		"pos": root.position + Vector3(0.0, 0.0, 5.2),
		"prompt": "[E] Vào phòng trọ của Ian (apartment.tscn)",
	})

# ==============================================================================
# LOC-03: Supermarket ("MINA NOODLES MART" — NE Block)
# ==============================================================================
func _build_mina_supermarket() -> void:
	var root := Node3D.new()
	root.name = "LOC03_MinaMart"
	root.position = Vector3(13.5, 0.12, -13.5)
	add_child(root)

	var wall := _mat(Color("#e8e4d8"), 0.82, 0.02)
	var green_brand := _mat(Color("#2e7d52"), 0.55, 0.05)
	var yellow_brand := _mat(Color("#f4c430"), 0.42, 0.1, Color("#f4c430"), 0.35)
	var glass := _mat(Color(0.55, 0.82, 0.96, 0.55), 0.12, 0.15)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var roof := _mat(Color("#3a424d"), 0.85, 0.05)

	# Storefront building
	_box(root, "MartBody", Vector3(0, 2.7, 0), Vector3(11.0, 5.4, 8.2), wall, true)
	_box(root, "MartParapet", Vector3(0, 5.6, 0), Vector3(11.3, 0.6, 8.5), green_brand, false)
	_box(root, "MartRoof", Vector3(0, 5.45, 0), Vector3(10.8, 0.2, 8.0), roof, false)

	# Glowing storefront header sign
	_box(root, "SignBackdrop", Vector3(0, 4.45, 4.22), Vector3(8.4, 1.15, 0.24), green_brand, false)
	_box(root, "SignBorder", Vector3(0, 4.45, 4.20), Vector3(8.6, 1.32, 0.16), yellow_brand, false)
	var mart_lbl := _label3d("MINA NOODLES MART — SIÊU THỊ GIẢM GIÁ", 32, Color("#fff3a8"), false)
	mart_lbl.position = Vector3(0, 4.45, 4.38)
	root.add_child(mart_lbl)

	# Striped green/white storefront awning
	for i in 9:
		var sx := -4.4 + float(i) * 1.1
		_box(root, "Awning_%d" % i, Vector3(sx, 3.22, 4.85), Vector3(1.08, 0.16, 1.55), green_brand if i % 2 == 0 else wall, false)

	# Big glass windows & sliding door
	_box(root, "ShopWinL", Vector3(-3.3, 1.55, 4.14), Vector3(3.1, 2.35, 0.08), glass, false)
	_box(root, "ShopWinR", Vector3(3.3, 1.55, 4.14), Vector3(3.1, 2.35, 0.08), glass, false)
	_box(root, "ShopDoor", Vector3(0.0, 1.4, 4.14), Vector3(2.2, 2.55, 0.08), _mat(Color("#253746"), 0.25, 0.25), false)

	# Stylized Shopping Carts parked neatly out front!
	var cart_metal := _mat(Color("#b0bac4"), 0.32, 0.85)
	for ci in 2:
		var cx := -4.2 + float(ci) * 0.95
		_box(root, "CartBasket_%d" % ci, Vector3(cx, 0.72, 5.4), Vector3(0.58, 0.42, 0.84), cart_metal, true)
		_box(root, "CartHandle_%d" % ci, Vector3(cx, 0.96, 5.82), Vector3(0.58, 0.05, 0.05), green_brand, false)

	# Outdoor Checkout / Item Grab Stand right in front of Mina Mart!
	var counter_mat := _mat(Color("#546270"), 0.55, 0.15)
	var stand_pos := Vector3(1.8, 0.0, 6.2)
	_box(root, "MartDemoCounter", stand_pos + Vector3(0, 0.44, 0), Vector3(3.4, 0.88, 0.85), counter_mat, true)
	var stand_lbl := _label3d("QUẦY ĐỒ SIÊU THỊ — Lại gần [E] hoặc bấm phím 1–7", 20, Color("#a8ffcf"), false)
	stand_lbl.position = stand_pos + Vector3(0, 1.52, 0)
	root.add_child(stand_lbl)

	var defs := [
		["scanner", "Máy Scan 3D", -1.30],
		["phone", "Điện thoại", -0.78],
		["bucket", "Xô nước", -0.26],
		["mug", "Cốc cà phê", 0.26],
		["box", "Thùng hàng", 0.78],
		["broom", "Chổi quét", 1.30],
	]
	for d in defs:
		var pid: String = d[0]
		var pname: String = d[1]
		var px: float = d[2]
		var pmesh := _create_display_prop(pid)
		pmesh.position = stand_pos + Vector3(px, 0.90, 0.0)
		root.add_child(pmesh)
		prop_pedestals[pid] = pmesh
		interactables.append({
			"id": "prop:" + pid,
			"pos": root.position + stand_pos + Vector3(px, 0.0, 1.15),
			"prompt": "[E] Cầm: %s" % pname,
		})

# ==============================================================================
# LOC-04: Job Area & Warehouse (Khu Việc Làm & Kho Hàng — SE Block)
# ==============================================================================
func _build_warehouse_job_zone() -> void:
	var root := Node3D.new()
	root.name = "LOC04_WarehouseJobs"
	root.position = Vector3(14.0, 0.12, 13.5)
	add_child(root)

	var steel := _mat(Color("#4c5b6e"), 0.62, 0.45)
	var door_steel := _mat(Color("#768394"), 0.52, 0.55)
	var safety_y := _mat(Color("#f0b429"), 0.5, 0.1)
	var wood_crate := _mat(Color("#b58958"), 0.84, 0.0)
	var dirt_mat := _mat(Color("#a88b60"), 0.95, 0.0)

	# Warehouse shell facing -Z (towards central crossroad)
	_box(root, "WareBody", Vector3(0, 3.0, 1.5), Vector3(11.2, 6.0, 7.8), steel, true)
	_box(root, "RollDoor1", Vector3(-2.4, 1.9, -2.44), Vector3(3.6, 3.6, 0.12), door_steel, false)
	_box(root, "RollDoor2", Vector3(2.4, 1.9, -2.44), Vector3(3.6, 3.6, 0.12), door_steel, false)
	_box(root, "SafetyStrip", Vector3(0, 4.15, -2.46), Vector3(11.3, 0.35, 0.12), safety_y, false)

	var lbl := _label3d("KHO HÀNG & KHU VIỆC LÀM (Bốc vác · Lao công · Phụ hồ)", 26, Color("#ffd166"), false)
	lbl.position = Vector3(0, 4.95, -2.55)
	lbl.rotation_degrees.y = 180.0
	root.add_child(lbl)

	# Walkable Loading Dock Ramp & Stacked Crates/Pallets
	_box(root, "DockPlatform", Vector3(-3.2, 0.45, -4.1), Vector3(4.8, 0.9, 2.8), _mat(Color("#787f8a"), 0.85, 0.05), true)
	var ramp := StaticBody3D.new()
	ramp.collision_layer = 1
	ramp.position = Vector3(1.2, 0.40, -4.1)
	ramp.rotation_degrees = Vector3(0.0, 0.0, -14.5)
	root.add_child(ramp)
	var rmesh := MeshInstance3D.new()
	var rb := BoxMesh.new(); rb.size = Vector3(4.2, 0.2, 2.6)
	rmesh.mesh = rb; rmesh.material_override = safety_y
	ramp.add_child(rmesh)
	var rcol := CollisionShape3D.new(); var rsh := BoxShape3D.new(); rsh.size = rb.size; rcol.shape = rsh
	ramp.add_child(rcol)

	# Stacked boxes on dock
	_box(root, "Crate1", Vector3(-4.4, 1.32, -4.2), Vector3(0.85, 0.85, 0.85), wood_crate, true)
	_box(root, "Crate2", Vector3(-3.4, 1.32, -4.3), Vector3(0.85, 0.85, 0.85), wood_crate, true)
	_box(root, "Crate3", Vector3(-3.9, 2.17, -4.25), Vector3(0.82, 0.82, 0.82), wood_crate, true)

	# Greenbound-inspired dusty sand/dirt patch right in front of Job Area for water-bucket pouring test!
	_box(root, "SandPourPatch", Vector3(-3.2, 0.02, -7.2), Vector3(4.6, 0.05, 3.6), dirt_mat, true)
	var sand_lbl := _label3d("KHU TEST XÔ NƯỚC GREENBOUND\nBấm [4] chọn Xô nước -> Giữ Chuột trái để tưới!", 20, Color("#7fe8ff"), true)
	sand_lbl.position = Vector3(-3.2, 1.25, -7.2)
	root.add_child(sand_lbl)

# ==============================================================================
# LOC-05: Cheap Restaurant ("PHỞ & MÌ BÌNH DÂN" — SW Block)
# ==============================================================================
func _build_cheap_restaurant() -> void:
	var root := Node3D.new()
	root.name = "LOC05_CheapRestaurant"
	root.position = Vector3(-13.5, 0.12, 13.5)
	add_child(root)

	var cream := _mat(Color("#f2e4cc"), 0.82, 0.02)
	var red_brand := _mat(Color("#c94336"), 0.55, 0.05)
	var warm_wood := _mat(Color("#8c5c38"), 0.7, 0.05)
	var warm_glow := _mat(Color("#ffcf75"), 0.2, 0.0, Color("#ffaa33"), 1.2)

	_box(root, "DinerBody", Vector3(0, 2.4, 1.0), Vector3(10.0, 4.8, 7.6), cream, true)
	_box(root, "DinerRoof", Vector3(0, 4.95, 1.0), Vector3(10.4, 0.45, 8.0), red_brand, false)
	_box(root, "DinerWin", Vector3(0, 1.65, -2.84), Vector3(7.2, 2.1, 0.08), warm_glow, false)
	_box(root, "DinerAwning", Vector3(0, 3.05, -3.55), Vector3(9.6, 0.18, 1.5), red_brand, false)

	var lbl := _label3d("QUÁN ĂN BÌNH DÂN — RỬA BÁT & MÌ TÔM $3", 28, Color("#ffe3b3"), false)
	lbl.position = Vector3(0, 4.05, -2.95)
	lbl.rotation_degrees.y = 180.0
	root.add_child(lbl)

	# Outdoor café tables & stools
	for tx in [-2.6, 2.6]:
		_cyl(root, "TableTop", Vector3(tx, 0.78, -5.2), 0.58, 0.06, warm_wood)
		_cyl(root, "TableLeg", Vector3(tx, 0.39, -5.2), 0.06, 0.76, _mat(Color("#2a2f38"), 0.4, 0.7))
		for sx in [-0.75, 0.75]:
			_cyl(root, "Stool", Vector3(tx + sx, 0.25, -5.2), 0.22, 0.50, red_brand)

# ==============================================================================
# LOC-02: Central Plaza — Job Board, Streetlamps, Trees, Parked Van, Outdoor PC Desk
# ==============================================================================
func _build_central_plaza_and_props() -> void:
	# 1. Glowing Job Board right on NW corner near spawn (clear of streetlamps!)
	var jb := Node3D.new()
	jb.name = "JobBoard"
	jb.position = Vector3(-5.8, 0.12, -5.8)
	jb.rotation_degrees.y = 40.0
	add_child(jb)
	var post_m := _mat(Color("#38424d"), 0.45, 0.7)
	var board_m := _mat(Color("#c49a6c"), 0.85, 0.0)
	_box(jb, "PostL", Vector3(-0.95, 1.15, 0), Vector3(0.10, 2.3, 0.10), post_m, true)
	_box(jb, "PostR", Vector3(0.95, 1.15, 0), Vector3(0.10, 2.3, 0.10), post_m, true)
	_box(jb, "Board", Vector3(0, 1.55, 0), Vector3(2.0, 1.25, 0.12), board_m, true)
	var jb_lbl := _label3d("BẢNG VIỆC LÀM THÊM\n• Lao công ($15)\n• Rửa bát ($16)\n• Bốc vác kho ($23)\n• Quét mã siêu thị", 18, Color("#fff7db"), false)
	jb_lbl.position = Vector3(0, 1.58, 0.09)
	jb.add_child(jb_lbl)

	# 2. Streetlamps on all 4 intersection corners (NW shifted clear of Job Board!)
	var lamp_pos := [
		Vector3(-4.5, 0.12, -8.2),
		Vector3(4.5, 0.12, -4.5),
		Vector3(4.5, 0.12, 4.5),
		Vector3(-4.5, 0.12, 4.5),
	]
	var pole_mat := _mat(Color("#2b323c"), 0.4, 0.8)
	var bulb_mat := _mat(Color("#fff2c2"), 0.1, 0.0, Color("#ffdf8c"), 2.4)
	for i in lamp_pos.size():
		var lp: Vector3 = lamp_pos[i]
		_cyl(self, "LampPole_%d" % i, lp + Vector3(0, 2.2, 0), 0.075, 4.4, pole_mat)
		_box(self, "LampHead_%d" % i, lp + Vector3(0, 4.45, 0), Vector3(0.45, 0.24, 0.45), bulb_mat, false)

	# 3. Stylized Neighborhood Trees around sidewalks
	var tree_spots := [
		Vector3(-6.2, 0.12, -16.5), Vector3(-19.5, 0.12, -6.5),
		Vector3(20.5, 0.12, -6.5), Vector3(6.2, 0.12, -19.5),
		Vector3(20.5, 0.12, 6.5), Vector3(-19.5, 0.12, 6.5),
		Vector3(-6.5, 0.12, 18.5), Vector3(6.5, 0.12, 19.5),
	]
	var trunk_m := _mat(Color("#6b4a33"), 0.9, 0.0)
	var leaf_g := _mat(Color("#4c8c4a"), 0.88, 0.0)
	var leaf_gold := _mat(Color("#d49b3b"), 0.85, 0.0)
	for i in tree_spots.size():
		var tp: Vector3 = tree_spots[i]
		_cyl(self, "TreeTrunk_%d" % i, tp + Vector3(0, 1.35, 0), 0.22, 2.7, trunk_m)
		var lmat := leaf_gold if i % 3 == 0 else leaf_g
		_sphere(self, "TreeCrownA_%d" % i, tp + Vector3(0, 3.25, 0), 1.35, lmat)
		_sphere(self, "TreeCrownB_%d" % i, tp + Vector3(0.55, 2.85, 0.35), 0.92, lmat)

	# 4. Stylized Delivery Van parked along East Road & Compact Car along West Road
	_build_stylized_vehicle(Vector3(16.5, 0.0, 2.2), 0.0, Color("#f2f4f7"), Color("#2e7d52"))
	_build_stylized_vehicle(Vector3(-16.5, 0.0, -2.2), 180.0, Color("#d9534f"), Color("#2b323c"))

	# 5. Outdoor Trading Laptop Desk right near Ian's Apartment corner (for quick typing test!)
	var desk := Node3D.new()
	desk.name = "OutdoorTradingDesk"
	desk.position = Vector3(-7.6, 0.12, -6.4)
	add_child(desk)
	var wood_m := _mat(Color("#7a553a"), 0.65, 0.05)
	_box(desk, "DeskTop", Vector3(0, 0.72, 0), Vector3(1.4, 0.04, 0.72), wood_m, true)
	for lx in [-0.62, 0.62]:
		for lz in [-0.28, 0.28]:
			_box(desk, "Leg", Vector3(lx, 0.35, lz), Vector3(0.05, 0.70, 0.05), post_m, false)
	_box(desk, "Monitor", Vector3(0, 1.05, -0.18), Vector3(0.80, 0.42, 0.04), _mat(Color("#181d25"), 0.4, 0.4), false)
	_box(desk, "Screen", Vector3(0, 1.05, -0.155), Vector3(0.74, 0.36, 0.01), _mat(Color("#0c141d"), 0.2, 0.0, Color("#0d2236"), 0.9), false)
	var gm := _mat(Color("#22d47b"), 0.3, 0.0, Color("#22d47b"), 1.3)
	var rm := _mat(Color("#f05454"), 0.3, 0.0, Color("#f05454"), 1.3)
	for i in 10:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.035, 0.15, 0.01)
		bar.mesh = bm; bar.material_override = gm if i % 3 != 0 else rm
		bar.position = Vector3(-0.28 + float(i) * 0.06, 1.02, -0.148)
		desk.add_child(bar)
		chart_bars.append(bar)
	_box(desk, "Keyboard", Vector3(0, 0.755, 0.15), Vector3(0.42, 0.025, 0.15), _mat(Color("#1f252f"), 0.45, 0.3), false)
	_box(desk, "ChairSeat", Vector3(0, 0.45, 0.62), Vector3(0.46, 0.06, 0.46), _mat(Color("#2a323e"), 0.75, 0.1), false)
	_box(desk, "ChairBack", Vector3(0, 0.76, 0.84), Vector3(0.44, 0.56, 0.06), _mat(Color("#2a323e"), 0.75, 0.1), false)
	seat_anchor = Node3D.new()
	seat_anchor.position = Vector3(0.0, 0.0, 0.62)
	desk.add_child(seat_anchor)
	interactables.append({
		"id": "sit_desk",
		"pos": desk.position + Vector3(0.0, 0.0, 1.0),
		"prompt": "[E] Ngồi vào bàn Trading",
	})

func _build_stylized_vehicle(pos: Vector3, rot_y: float, body_col: Color, accent_col: Color) -> void:
	var v := Node3D.new()
	v.position = pos
	v.rotation_degrees.y = rot_y
	add_child(v)
	var bm := _mat(body_col, 0.35, 0.3)
	var am := _mat(accent_col, 0.4, 0.2)
	var wm := _mat(Color("#1c2026"), 0.8, 0.05)
	var glass := _mat(Color("#2b4257"), 0.15, 0.4)
	_box(v, "CarBody", Vector3(0, 0.72, 0), Vector3(4.1, 0.88, 1.85), bm, true)
	_box(v, "CarCab", Vector3(-0.35, 1.48, 0), Vector3(2.4, 0.75, 1.74), bm, false)
	_box(v, "Stripe", Vector3(0, 0.68, 0), Vector3(4.14, 0.22, 1.88), am, false)
	_box(v, "Windshield", Vector3(0.86, 1.46, 0), Vector3(0.08, 0.62, 1.56), glass, false)
	for wx in [-1.25, 1.25]:
		for wz in [-0.90, 0.90]:
			var wheel := _cyl(v, "Wheel", Vector3(wx, 0.34, wz), 0.34, 0.22, wm)
			wheel.rotation_degrees.x = 90.0

func _build_skyline_backdrop() -> void:
	# Stylized distant buildings framing all 4 sides of Margin Bay so there's zero empty void!
	var palette := [Color("#7f94a8"), Color("#a88b76"), Color("#849e8a"), Color("#948ca6"), Color("#b09a78")]
	var coords := [
		[-34, -22, 11, 14, 10], [-20, -34, 12, 18, 9], [0, -36, 14, 15, 10], [20, -34, 12, 16, 10], [34, -20, 10, 13, 11],
		[35, 2, 10, 12, 12], [34, 22, 11, 16, 10], [18, 35, 13, 14, 10], [-4, 36, 15, 19, 10], [-24, 34, 12, 13, 10],
		[-35, 18, 10, 15, 11], [-35, -2, 10, 12, 12],
	]
	for i in coords.size():
		var c: Array = coords[i]
		var mat := _mat(palette[i % palette.size()], 0.85, 0.05)
		_box(self, "Skyline_%d" % i, Vector3(float(c[0]), float(c[3]) * 0.5, float(c[1])), Vector3(float(c[2]), float(c[3]), float(c[4])), mat, false)

func _create_display_prop(pid: String) -> Node3D:
	if pid == "bucket":
		var r := Node3D.new()
		_cyl(r, "BucketBody", Vector3(0, 0.11, 0), 0.105, 0.22, _mat(Color("#9aa6b5"), 0.3, 0.78))
		_cyl(r, "BucketWater", Vector3(0, 0.19, 0), 0.095, 0.04, _mat(Color("#3bc8f5"), 0.15, 0.0, Color("#3bc8f5"), 0.6))
		return r
	return RigTestArena.create_prop_mesh(pid)

# ==============================================================================
# Clean Geometry Helpers
# ==============================================================================
func _box(parent: Node3D, nm: String, pos: Vector3, dims: Vector3, mat: Material, solid: bool) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var bm := BoxMesh.new()
	bm.size = dims
	mi.mesh = bm
	mi.material_override = mat
	if solid:
		var body := StaticBody3D.new()
		body.name = nm + "_Body"
		body.collision_layer = 1
		body.position = pos
		parent.add_child(body)
		body.add_child(mi)
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new(); sh.size = dims
		col.shape = sh
		body.add_child(col)
		return body
	mi.position = pos
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, nm: String, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _sphere(parent: Node3D, nm: String, pos: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _sign_board(parent: Node3D, text_val: String, pos: Vector3, tint: Color) -> void:
	var l := _label3d(text_val, 24, tint, false)
	l.position = pos
	parent.add_child(l)

func _label3d(text_val: String, sz: int, tint: Color, bill: bool) -> Label3D:
	var l := Label3D.new()
	l.text = text_val
	l.font_size = sz
	l.pixel_size = 0.0042
	l.modulate = tint
	l.outline_size = 6
	l.outline_modulate = Color("#0c1118")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED if bill else BaseMaterial3D.BILLBOARD_DISABLED
	return l

func _mat(albedo: Color, rough: float, metal: float, emit := Color.BLACK, emit_e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m
