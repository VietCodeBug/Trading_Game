class_name DistrictAWorld
extends Node3D

# District A ("KHU VỰC A — MARGIN BAY") Commercial-Grade 3D Urban World
# Systems:
# 1. Physical Pickupable & Throwable World Items (RigidBody3D: broom, bucket, scanner, mug, parcel, food_bag)
# 2. Online orders, post pickup and furniture placement in Room 101
# 3. Full Room 101 Customization (Move/Rotate/Sit Furniture + Wall/Floor Paint Themes + JSON persistence)
# 4. Town avenues with signal-controlled through traffic and night headlights
# 5. 4 Enterable Dedicated Shop Interiors at Y = -42m (hidden until entered, smooth screen fade)
# 6. Living Animated NPCs with Subtitle + Interactive Choice Dialogue (warm indie blips, NO robotic TTS)
# 7. Drivable Rental Motorbike + Dynamic Weather & Day/Night Cycle

signal interact_target_changed(prompt_text: String, target_id: String)

const ASSET_DIR := "res://game/assets/district_a/"
const TEX_DIR := "res://game/assets/district_a/textures/"
const SKY_SHADER_PATH := "res://game/assets/district_a/sky_district_a.gdshader"
const SOUND_MANAGER_PATH := "res://game/audio/sound_manager.gd"
const ForexSession := preload("res://game/trading/district_forex_session.gd")
const StreetShift := preload("res://game/city/district_street_shift.gd")
const RoomFridge := preload("res://game/city/district_fridge.gd")
const Traffic := preload("res://game/city/district_a_traffic.gd")
const AmbientAnimals := preload("res://game/city/district_a_animals.gd")

const GLB_APT := "res://game/assets/district_a/apt_a_building.glb"
const StreetFronts := preload("res://game/city/street_fronts.gd")
const ShopSign := preload("res://game/i18n/shop_sign.gd")
# Same values drive the transaction, dialogue choices and prices on the back wall.
const SHOP_OFFERS := {
	"mina": {"key": "SHOP_MINA", "cost": 10, "food": 45, "drink": 35, "bladder": 12, "mood": 10, "sound": "eat_crunch"},
	"npc1": {"key": "SHOP_CAFE", "cost": 5, "food": 4, "drink": 45, "bladder": 18, "mood": 15, "sound": "drink_gulp"},
	"npc2": {"key": "SHOP_RITA", "cost": 8, "food": 55, "drink": 25, "bladder": 14, "mood": 18, "sound": "eat_crunch"},
	"tech": {"key": "SHOP_TECH", "cost": 4, "food": 0, "drink": 40, "bladder": 16, "mood": 12, "sound": "drink_gulp"},
}
const BAY_TERRACES := "res://game/assets/harbor/bay_terraces.glb"
const ShopDressing := preload("res://game/city/shop_dressing.gd")
const GLB_SHOPS := "res://game/assets/district_a/shops_pack.glb"
const GLB_TREES := "res://game/assets/district_a/trees_foliage.glb"
const GLB_FLEET := "res://game/assets/district_a/bay_fleet.glb"
const GLB_VEHICLES := "res://game/assets/district_a/vehicles.glb"
const GLB_PROPS := "res://game/assets/district_a/street_props.glb"
const GLB_RENTAL_BIKE := "res://game/assets/district_a/rental_motorbike.glb"
const GLB_FURNITURE := "res://game/assets/district_a/furniture_pack.glb"

const ROOM101_SAVE_PATH := "user://room101_layout.json"

const SIDEWALK_Y := 0.14
const APT_POS := Vector3(-14.0, SIDEWALK_Y, -14.0)
const BUU_CUC_PALLET_POS := Vector3(-7.6, 0.75, -8.5)
const TRASH_BIN_POS := Vector3(-21.2, SIDEWALK_Y, -9.5)
const STREET_SHIFT_POINT := Vector3(5.92, SIDEWALK_Y, 6.12)
const ROOM_LITTER_INTERVAL := 45.0
const MAX_ROOM_LITTER := 3
const ROOM_LITTER_SPOTS := [Vector2(-1.9, -2.6), Vector2(2.8, 1.7), Vector2(-3.6, -0.6), Vector2(2.9, -1.8), Vector2(0.6, -2.7)]
const ROOM_DOOR_AREA := Rect2(-0.86, 3.0, 1.72, 1.4)
const ROOM_WC_AREA := Rect2(-5.0, 0.72, 2.80, 3.68)
const INTERIOR_Y := -42.0
const HOUSING_COURT := Vector3(-24.0, SIDEWALK_Y, -20.0)
const CLOCK_PLAZA := Vector3(25.6, SIDEWALK_Y, 21.8)
const CLOCK_GARDENS := "res://game/assets/harbor/clock_square.glb"
# Start/end in degrees from east towards south, inner/outer radii in metres.
const CLOCK_BEDS := [
	Vector4(-140, -124, 5.02, 5.94),
	Vector4(128, 157, 4.98, 6.34),
	Vector4(-27, 22, 6.36, 7.72),
]
const PORT_APPROACH := Vector3(35.0, SIDEWALK_Y, 2.6)
const HILL_APPROACH := Vector3(1.6, SIDEWALK_Y, -28.5)

const FURN_CATALOG := {
	"FurnBed": {
		"name": "Giường ngủ",
		"col": Vector3(1.60, 0.95, 2.15),
		"interact_id": "apt_bed",
		"prompt": "[E] Nghỉ ngơi trên Giường (+25 Cảm xúc)   |   [F] Di chuyển",
		"interact_off": Vector3(1.15, 0.0, 0.0),
		"radius": 2.35,
		"is_rug": false,
	},
	"FurnDeskPC": {
		"name": "Bàn Trading PC",
		"col": Vector3(1.85, 1.25, 0.95),
		"interact_id": "apt_pc",
		"prompt": "[E] Ngồi vào bàn Trading PC   |   [F] Di chuyển",
		"interact_off": Vector3(0.0, 0.0, 1.05),
		"radius": 2.30,
		"is_rug": false,
	},
	"FurnFridge": {
		"name": "Tủ lạnh Mini",
		"col": Vector3(0.76, 1.55, 0.76),
		"interact_id": "apt_fridge",
		"prompt": "[E] Mở ngăn mát   |   [F] Di chuyển",
		"interact_off": Vector3(0.0, 0.0, 0.95),
		"radius": 2.25,
		"is_rug": false,
	},
	"FurnSofa": {
		"name": "Ghế Sofa",
		"col": Vector3(1.75, 0.88, 0.88),
		"interact_id": "apt_sofa",
		"prompt": "[E] Ngồi thư giãn trên Sofa   |   [F] Di chuyển",
		"interact_off": Vector3(0.0, 0.0, 0.95),
		"radius": 2.25,
		"is_rug": false,
	},
	"FurnTVStand": {
		"name": "Kệ & TV",
		"col": Vector3(1.65, 1.25, 0.55),
		"interact_id": "apt_tv",
		"prompt": "[E] Xem bản tin Tài chính trên TV (+8 Cảm xúc)   |   [F] Di chuyển",
		"interact_off": Vector3(0.0, 0.0, 1.0),
		"radius": 2.25,
		"is_rug": false,
	},
	"FurnBookshelf": {
		"name": "Kệ sách",
		"col": Vector3(1.15, 1.80, 0.45),
		"interact_id": "",
		"prompt": "",
		"interact_off": Vector3.ZERO,
		"radius": 0.0,
		"is_rug": false,
	},
	"FurnPlantPot": {
		"name": "Cây cảnh",
		"col": Vector3(0.58, 1.15, 0.58),
		"interact_id": "",
		"prompt": "",
		"interact_off": Vector3.ZERO,
		"radius": 0.0,
		"is_rug": false,
	},
	"FurnRug": {
		"name": "Thảm trải sàn",
		"col": Vector3(2.20, 0.04, 1.50),
		"interact_id": "",
		"prompt": "",
		"interact_off": Vector3.ZERO,
		"radius": 0.0,
		"is_rug": true,
	},
	"FurnOfficeChair": {
		"name": "Ghế xoay văn phòng",
		"col": Vector3(0.74, 1.13, 0.74),
		"interact_id": "office_chair",
		"prompt": "[E] Ngồi ghế xoay   |   [F] Di chuyển",
		"interact_off": Vector3(0.0, 0.0, 0.87),
		"radius": 2.0,
		"is_rug": false,
	},
	"FurnWorkTable": {
		"name": "Bàn làm việc",
		"col": Vector3(1.65, 0.81, 0.74),
		"interact_id": "",
		"is_rug": false,
	},
	"FurnFileCabinet": {
		"name": "Tủ hồ sơ",
		"col": Vector3(0.52, 1.08, 0.55),
		"interact_id": "",
		"is_rug": false,
	},
}

const FOOD_EFFECTS := {
	"pho_bo": Vector3(55.0, 15.0, 14.0),
	"banh_mi": Vector3(32.0, 0.0, 6.0),
	"tra_sua": Vector3(0.0, 42.0, 12.0),
	"ga_ran": Vector3(65.0, 15.0, 18.0),
}

const ROOM101_WALL_THEMES := {
	"cream": {"name": "Kem ấm", "wall": Color("#efe7d8"), "dado": Color("#738882"), "ceil": Color("#f4f1ea")},
	"mint": {"name": "Xanh Mint", "wall": Color("#cfece2"), "dado": Color("#3d786d"), "ceil": Color("#ebf8f4")},
	"slate": {"name": "Xám Hiện đại", "wall": Color("#c8d3e0"), "dado": Color("#475569"), "ceil": Color("#e2e8f0")},
	"warm_gold": {"name": "Vàng Nắng", "wall": Color("#f7e0a8"), "dado": Color("#b47236"), "ceil": Color("#fdf5e2")},
}

const ROOM101_FLOOR_THEMES := {
	"wood_warm": {"name": "Sàn gỗ nâu", "color": Color("#b98e64"), "rough": 0.52, "metal": 0.02, "use_wood_tex": true},
	"tile_white": {"name": "Gạch trắng sáng", "color": Color("#eef2f6"), "rough": 0.24, "metal": 0.05, "use_wood_tex": false},
	"wood_dark": {"name": "Gỗ tối sang", "color": Color("#5c402c"), "rough": 0.42, "metal": 0.03, "use_wood_tex": true},
}

const WORLD_ITEM_DEFAULTS := {
	"broom": "Chổi quét",
	"bucket": "Xô nước Greenbound",
	"scanner": "Máy Scan 3D",
	"mug": "Cốc cà phê",
	"parcel": "Kiện hàng giao tận nơi",
	"food_bag": "Túi đồ ăn nóng",
	"trash": "Túi rác Phòng 101",
}

var vehicle_yaw_offset_deg: float = 0.0

var interactables: Array[Dictionary] = []
var minimap_landmarks: Array[Dictionary] = []
var minimap_buildings: Array[Dictionary] = []
var npcs: Array[NpcResident] = []

var seat_anchor: Node3D
var prop_pedestals: Dictionary = {}
var nearest_target_id: String = ""
var nearest_prompt: String = ""

# Pulsing 3D GPS Waypoint Beacon
var waypoint_beacon: Node3D
var beacon_beam: MeshInstance3D
var beacon_ring: MeshInstance3D
var beacon_label: Label3D
var beacon_time: float = 0.0
var _tracked_player: Node3D
var _hud: CanvasLayer

# Cached parsed GLB root nodes
var _glb_templates: Dictionary = {}
var _action_cooldowns: Dictionary = {}

# Sky, Lighting, Weather & Day/Night Cycle
var _world_env: WorldEnvironment
var _sky_mat: ShaderMaterial
var _wind_phase := 0.0
var _sun_light: DirectionalLight3D
var _fill_light: DirectionalLight3D
var _asphalt_mat: StandardMaterial3D
var _street_lights: Array[OmniLight3D] = []
var _interior_lights: Array[OmniLight3D] = []
var weather_mode: String = "clear" # "clear", "cloudy", "rain"
var _rain_particles: GPUParticles3D

# World ambience
var _traffic: Traffic
var _animals: AmbientAnimals
var district_b := preload("res://game/city/district_b.gd").new()
var _quay_paint := ShaderMaterial.new()
var _fleet_paint := ShaderMaterial.new()
var _parked_paint := ShaderMaterial.new()
var _terrace_paint := ShaderMaterial.new()
var _clock_hands: Array[Node3D] = []

# Rental Motorbike
var rental_bike_node: Node3D
var _rental_axles: Array[Node3D] = []
var _rental_bike_spawn := Vector3(-3.3, 0.0, -7.8)

# Customizable Room 101 Furniture & Wall/Floor Themes
var _apt_root: Node3D
var _apt_glb_node: Node3D
var _room101_shell_mesh: MeshInstance3D
var _room101_orig_floor_tex: Texture2D
var room101_wall_theme: String = "cream"
var room101_floor_theme: String = "wood_warm"
var _placed_furniture: Array[Dictionary] = []
var _furn_uid_seq: int = 1
var _furniture_preview_node: Node3D
var _furniture_preview_id: String = ""
var _preview_local_pos := Vector3.ZERO
var _preview_valid: bool = false
var _moving_furniture_backup: Dictionary = {}

# Physical Pickupable & Throwable World Items
var _world_items: Array[Dictionary] = []
var _world_item_uid_seq: int = 1
var _unbox_vfx_list: Array[Dictionary] = []
var _order_stagger_idx: int = 0
var _next_room_litter_at := -1.0
var _room_litter_spot := 0

# 4 Enterable Dedicated Shop Interiors at Y = -42m (hidden until entered)
var _dressing := ShopDressing.new()
var _shop_interiors: Dictionary = {} # shop_id -> Dictionary
var active_interior_id: String = ""
var _shop_transitioning: bool = false
var _interior_npcs: Array[NpcResident] = []
var _active_dialogue_npc: NpcResident = null
var forex_session := ForexSession.new()
var street_shift: StreetShift
var fridge := RoomFridge.new()
# Set before _ready so existing campaign state never mixes with legacy JSON.
var campaign_layout := {}
var campaign_managed := false


func manage_campaign() -> void:
	campaign_managed = true
	forex_session.campaign_managed = true
	fridge.campaign_managed = true


func _ready() -> void:
	_setup_sky_and_lighting()
	_build_roads_and_sidewalks()
	_build_apartment_a_walkable()
	_build_nw_services()
	_build_ne_commercial_block()
	_build_sw_food_and_tech_block()
	_build_se_warehouse_and_jobs()
	_build_urban_street_details()
	_build_live_traffic()
	_build_rental_motorbike()
	_build_rain_system()
	_build_district_archways_and_skyline()
	_build_atlas_landmarks()
	_build_ambient_animals()
	_build_shop_interiors()
	if not campaign_managed:
		_spawn_startup_world_items()
	_build_waypoint_beacon()
	_register_minimap_data()
	district_b.build(self)

	var sm := _get_sound_manager()
	if sm and sm.has_method("set_city_ambient"):
		sm.call("set_city_ambient", true)

func _exit_tree() -> void:
	# The audio manager survives reload_current_scene(). Retire loops owned
	# by the outgoing city before restoring the new weather and vehicle.
	var sound := get_node_or_null("/root/SoundManager") as SoundManager
	if sound:
		sound.set_weather_rain(false)
		sound.set_motorbike_audio(false,0.0)
		sound.set_water_pour(false)
		sound.set_pee_stream(false)
		sound.set_city_ambient(false)
	for key in _glb_templates.keys():
		var tpl: Node = _glb_templates[key]
		if tpl and is_instance_valid(tpl):
			tpl.free()
	_glb_templates.clear()

func bind_hud(target_hud: CanvasLayer) -> void:
	_hud = target_hud

func _get_hud() -> CanvasLayer:
	if _hud and is_instance_valid(_hud):
		return _hud
	var parent := get_parent()
	if parent:
		for ch in parent.get_children():
			if ch is CanvasLayer and (ch.has_method("open_dialogue") or ch.has_method("push_phone_sms")):
				_hud = ch
				return _hud
	return null

func _physics_process(delta: float) -> void:
	_update_traffic(delta)
	_tick_room_litter()
	_update_world_items(delta)
	advance_forex_clock()
	if _tracked_player is RigTestPlayer:
		fridge.checkpoint(_game_clock_minute())

func _game_clock_minute() -> int:
	var player := _tracked_player as RigTestPlayer
	return (player.day_number - 1) * 1440 + floori(player.game_minutes)

func advance_forex_clock() -> void:
	var player := _tracked_player as RigTestPlayer
	if is_instance_valid(player) and not player.menu_open and forex_session.has_session():
		forex_session.advance_to(_game_clock_minute())

func use_forex_terminal(player: RigTestPlayer) -> void:
	if player.seated_is_pc_desk and is_inside_room101(player.global_position):
		var hud := _get_hud()
		if hud and hud.has_method("open_forex_terminal"):
			hud.call("open_forex_terminal")

func capture_forex_order(action: String, side := 0, stop := 0, target := 0) -> String:
	var player := _tracked_player as RigTestPlayer
	if not is_instance_valid(player) or not player.seated_is_pc_desk or not is_inside_room101(player.global_position) or player.menu_open:
		return "Ngồi tại bàn PC Phòng 101 để gửi lệnh."
	advance_forex_clock()
	match action:
		"start", "replay":
			if not forex_session.start(_game_clock_minute(), action == "replay"):
				return "Phiên đang chạy hoặc còn vị thế mở."
		"open":
			return forex_session.open_position(side, stop, target)
		"limits":
			return forex_session.update_limits(stop, target)
		"close":
			return forex_session.close_position()
		_:
			return "Thao tác EUR/USD không hợp lệ."
	return ""

func _on_forex_bulletin(index: int) -> void:
	# The HUD shows this story on the same wire as other market news.
	_play_sfx("sms_notify", -9.0, 0.92 + index * 0.13)
	if seat_anchor:
		var light := _add_omni_light(self, "ForexBulletinFlash", seat_anchor.global_position + Vector3.UP * 0.96, Color("#64c4ff"), 1.35, 2.8)
		var fade := light.create_tween()
		fade.tween_property(light, "light_energy", 0.0, 1.1)
		fade.tween_callback(light.queue_free)

func _on_forex_fill(fill: Dictionary) -> void:
	_play_sfx("scan_beep" if fill.kind == "entry" else "cash_register", -8.0, 0.94)
	if fill.kind == "exit" and fill.reason in ["stop", "target"]:
		var reason := "Chốt lời" if fill.reason == "target" else "Cắt lỗ"
		_tracked_player.toast_requested.emit("TRADEX · %s khớp %s." % [reason, ForexSession.format_quote(int(fill.price))], Color("#fbbf24"))

func _process(delta: float) -> void:
	beacon_time += delta
	for k in _action_cooldowns.keys():
		_action_cooldowns[k] = maxf(0.0, float(_action_cooldowns[k]) - delta)

	_update_day_night_and_weather(delta)
	_update_plaza_clock()
	district_b.tick(_tracked_player as RigTestPlayer)
	_update_unbox_vfx(delta)

	# Clear active NPC talking pose automatically when HUD dialogue closes
	if _active_dialogue_npc and is_instance_valid(_active_dialogue_npc):
		var hud := _get_hud()
		if hud and hud.has_method("is_dialogue_open") and not bool(hud.call("is_dialogue_open")):
			_active_dialogue_npc.set_talking(false)
			_active_dialogue_npc = null

	if beacon_beam and is_instance_valid(beacon_beam):
		var show_beam := (active_interior_id == "")
		if show_beam and _tracked_player and is_instance_valid(_tracked_player) and waypoint_beacon:
			var dist_wp := Vector2(_tracked_player.global_position.x - waypoint_beacon.global_position.x, _tracked_player.global_position.z - waypoint_beacon.global_position.z).length()
			show_beam = dist_wp > 5.0
		beacon_beam.visible = show_beam
		if beacon_label and is_instance_valid(beacon_label):
			beacon_label.visible = show_beam
		var pulse := 0.88 + 0.20 * sin(beacon_time * 3.0)
		beacon_beam.scale = Vector3(pulse, 1.0, pulse)
	if beacon_ring and is_instance_valid(beacon_ring):
		beacon_ring.visible = (active_interior_id == "")
		var rp := 0.92 + 0.14 * sin(beacon_time * 3.8)
		beacon_ring.scale = Vector3(rp, 1.0, rp)
		beacon_ring.rotation.y += delta * 0.9

# ==============================================================================
# SoundManager Helper
# ==============================================================================
func _get_sound_manager() -> Node:
	if not ResourceLoader.exists(SOUND_MANAGER_PATH):
		return null
	var sm_script: GDScript = load(SOUND_MANAGER_PATH)
	if sm_script and sm_script.has_method("get_or_create"):
		return sm_script.call("get_or_create", self)
	return null

func _play_sfx(sfx_name: String, vol_db: float = -4.0, pitch: float = 1.0) -> void:
	var sm := _get_sound_manager()
	if sm and sm.has_method("play_sfx"):
		sm.call("play_sfx", sfx_name, vol_db, pitch)

func _play_npc_blip(blip_key: String) -> void:
	var sm := _get_sound_manager()
	if sm:
		if sm.has_method("play_npc_blip"):
			sm.call("play_npc_blip", blip_key)
		elif sm.has_method("play_sfx"):
			sm.call("play_sfx", "blip_" + blip_key, -5.0, randf_range(0.95, 1.06))

# ==============================================================================
# Living Animated NPCs (Exterior + 4 Dedicated Shop Interiors)
# ==============================================================================
func spawn_npcs(target_player: Node3D) -> void:
	_tracked_player = target_player
	var player := target_player as RigTestPlayer
	if player and not campaign_managed and forex_session.load_saved():
		player.day_number = floori(forex_session.clock_minute / 1440.0) + 1
		player.game_minutes = float(forex_session.clock_minute % 1440)
	if not forex_session.bulletin_published.is_connected(_on_forex_bulletin):
		forex_session.bulletin_published.connect(_on_forex_bulletin)
		forex_session.fill_recorded.connect(_on_forex_fill)
	if _animals:
		_animals.set_player(target_player)
	for old_npc in npcs:
		if is_instance_valid(old_npc):
			old_npc.queue_free()
	npcs.clear()

	# 1. MINA — Chủ Siêu thị (outside Mina Noodles Mart sidewalk)
	var mina := NpcResident.new()
	mina.name = "NpcMina"
	mina.position = Vector3(9.8, SIDEWALK_Y, -8.4)
	add_child(mina)
	mina.setup("MINA", "SHOP_MINA_ROLE", Color("#6ee7b7"), target_player, -10.0, [], [], "mina", "mina")
	npcs.append(mina)

	# 2. NPC 1 — Nhân viên Ship & Café (outside Margin Brew Café patio)
	var npc1 := NpcResident.new()
	npc1.name = "NpcShipCafe"
	npc1.position = Vector3(21.4, SIDEWALK_Y, -8.4)
	add_child(npc1)
	var p1: Array[Vector3] = [
		Vector3(21.0, SIDEWALK_Y, -8.4),
		Vector3(24.6, SIDEWALK_Y, -8.4),
	]
	npc1.setup("SHOP_CAFE_NAME", "SHOP_CAFE_STREET", Color("#7dd3fc"), target_player, -15.0, p1, [], "npc1", "npc1")
	npcs.append(npc1)

	# 3. NPC 2 — Chủ Quán Phở (SW Diner sidewalk patrol)
	var npc2 := NpcResident.new()
	npc2.name = "NpcPhoOwner"
	npc2.position = Vector3(-10.5, SIDEWALK_Y, 8.4)
	add_child(npc2)
	var p2: Array[Vector3] = [
		Vector3(-10.2, SIDEWALK_Y, 8.4),
		Vector3(-16.0, SIDEWALK_Y, 8.4),
	]
	npc2.setup("SHOP_RITA_NAME", "SHOP_RITA_ROLE", Color("#fcd34d"), target_player, 165.0, p2, [], "npc2", "npc2")
	npcs.append(npc2)

	# Bind target_player onto interior NPCs as well!
	_spawn_interior_npcs(target_player)

func _spawn_interior_npcs(target_player: Node3D) -> void:
	for old_inpc in _interior_npcs:
		if is_instance_valid(old_inpc):
			old_inpc.queue_free()
	_interior_npcs.clear()

	var specs := [
		{"shop": "mina_mart", "pos": Vector3(-2.6, 0.04, -3.05), "yaw": 12.0, "name": "MINA", "role": "SHOP_MINA_ROLE", "col": Color("#6ee7b7"), "id": "mina", "blip": "mina"},
		{"shop": "coffee", "pos": Vector3(0.0, 0.04, -3.25), "yaw": 0.0, "name": "SHOP_CAFE_NAME", "role": "SHOP_CAFE_ROLE", "col": Color("#7dd3fc"), "id": "npc1", "blip": "npc1"},
		{"shop": "diner", "pos": Vector3(0.0, 0.04, -3.35), "yaw": 0.0, "name": "SHOP_RITA_NAME", "role": "SHOP_RITA_ROLE", "col": Color("#fcd34d"), "id": "npc2", "blip": "npc2"},
		{"shop": "tech247", "pos": Vector3(0.0, 0.04, -3.25), "yaw": 0.0, "name": "SHOP_TECH_NAME", "role": "SHOP_TECH_ROLE", "col": Color("#38bdf8"), "id": "tech", "blip": "npc1"},
	]
	for sp in specs:
		var shop_id: String = sp.shop
		if not _shop_interiors.has(shop_id):
			continue
		var sdata: Dictionary = _shop_interiors[shop_id]
		var sroot: Node3D = sdata.root
		var inpc := NpcResident.new()
		inpc.name = "InteriorNpc_" + shop_id
		inpc.position = sp.pos
		inpc.in_interior = true
		sroot.add_child(inpc)
		inpc.setup(sp.name, sp.role, sp.col, target_player, float(sp.yaw), [], [], sp.id, sp.blip)
		inpc.set_meta("shop_id", shop_id)
		_interior_npcs.append(inpc)
		sdata["npc"] = inpc

# ==============================================================================
# Public Contract for GtaDistrictHUD & RigTestPlayer
# ==============================================================================
func get_minimap_landmarks() -> Array[Dictionary]:
	return minimap_landmarks

func get_minimap_buildings() -> Array[Dictionary]:
	return minimap_buildings

func get_npc_positions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for npc in npcs:
		if is_instance_valid(npc):
			out.append({
				"name": npc.npc_name,
				"pos": npc.get_world_pos(),
				"color": npc.marker_color,
			})
	return out

func get_traffic_positions() -> Array[Vector3]:
	return _traffic.get_vehicle_positions() if _traffic else []

func get_district_route_links() -> Array[Dictionary]:
	return [
		{"key": "A", "name": "Phố Trọ", "pos": HOUSING_COURT, "active": true, "access": "Sân tròn", "detail": "Nhà IAN, Bưu Cục, bếp Rita và sân việc Big Al."},
		{"key": "B", "name": "Chợ đêm · Bến cảng", "pos": Vector3(25, SIDEWALK_Y, 32), "active": true, "access": "Clock Plaza", "detail": "Từ tháp đồng hồ qua chợ đêm, men bờ vịnh về Vườn Cảng và Đường Cây."},
		{"key": "C", "name": "Bán đảo Cảng", "pos": PORT_APPROACH, "active": false, "access": "Cầu Sắt", "detail": "Cầu từ A là đường ngắn tới cổng kho. Đường kè từ B là lối đi bộ ven vịnh."},
		{"key": "D", "name": "Đồi Vịnh", "pos": HILL_APPROACH, "active": false, "access": "Bậc thang lên đồi", "detail": "Hai tuyến tương lai là bậc thang từ A và đường vòng lên studio."},
	]

func get_rental_bike_pos() -> Vector3:
	if rental_bike_node and is_instance_valid(rental_bike_node):
		return rental_bike_node.global_position
	return _rental_bike_spawn

func is_inside_room101(world_pos: Vector3) -> bool:
	var lp := world_pos - APT_POS
	return absf(lp.x) <= 5.02 and absf(lp.z) <= 4.44 and lp.y >= -0.20 and lp.y <= 3.15

func is_near_room101(world_pos: Vector3) -> bool:
	if active_interior_id != "":
		return false
	var lp := world_pos - APT_POS
	return absf(lp.x) <= 6.8 and absf(lp.z) <= 6.8 and absf(lp.y) <= 3.5

func is_inside_building(world_pos: Vector3) -> bool:
	if active_interior_id != "" or world_pos.y < -10.0:
		return true
	return is_inside_room101(world_pos)

func set_weather(mode: String) -> void:
	var m := mode.to_lower()
	if m not in ["clear", "cloudy", "rain"]:
		m = "clear"
	if m == weather_mode:
		return
	weather_mode = m
	var sm := _get_sound_manager()
	if sm and sm.has_method("set_weather_rain"):
		sm.call("set_weather_rain", weather_mode == "rain" and active_interior_id == "")

func get_weather_name() -> String:
	match weather_mode:
		"cloudy":
			return "Nhiều mây"
		"rain":
			return "Mưa rào"
		_:
			return "Nắng đẹp"

func get_weather_icon() -> String:
	match weather_mode:
		"cloudy":
			return "⛅"
		"rain":
			return "🌧️"
		_:
			return "☀️"

func set_waypoint_beacon(world_pos: Vector3, label_text: String) -> void:
	if not waypoint_beacon:
		return
	waypoint_beacon.position = Vector3(world_pos.x, maxf(SIDEWALK_Y, world_pos.y), world_pos.z)
	if beacon_label:
		beacon_label.text = "📍 %s" % label_text

func update_nearest_interactable(player_pos: Vector3, is_seated: bool) -> void:
	var best_id := ""
	var best_prompt := ""
	var best_score := 2.55

	if is_seated:
		if _tracked_player and is_instance_valid(_tracked_player) and bool(_tracked_player.get("is_riding_bike")):
			best_id = "exit_bike"
			best_prompt = "[E] Xuống Xe Máy   |   [W/S] Ga/Phanh · [A/D] Lái   |   [V] Đổi góc nhìn"
		else:
			best_id = "stand_up"
			best_prompt = tr("SHOP_STAND") if active_interior_id in ["coffee", "diner"] else "[E] Đứng dậy   |   [V] Đổi góc nhìn"
			if _tracked_player is RigTestPlayer and _tracked_player.seated_is_pc_desk:
				best_prompt = "[Enter] Mở TradeX tại PC   |   [E] Đứng dậy"
	elif _tracked_player is RigTestPlayer and _tracked_player.carried_item_id == "parcel" and is_inside_room101(player_pos):
		best_id = "open_carried_parcel"
		best_prompt = "[E] Mở kiện và chọn chỗ kê   |   [G] Mở kiện tại chỗ"
	else:
		# 1. Physical Pickupable World Items (broom, bucket, scanner, mug, parcel, food_bag)
		for entry in _world_items:
			var body: RigidBody3D = entry.body
			if not is_instance_valid(body) or not body.is_visible_in_tree():
				continue
			var ipos := body.global_position
			if absf(player_pos.y - ipos.y) > 2.4:
				continue
			var d := Vector2(player_pos.x - ipos.x, player_pos.z - ipos.z).length()
			var radius := 2.75 if String(entry.item_id) in ["parcel", "food_bag"] else 2.45
			# Prefer grabbing physical parcels/tools right in front of the player
			var score := d * 0.72
			if d < radius and score < best_score:
				best_score = score
				best_id = "world_item:%d" % int(entry.uid)
				best_prompt = "[E] Nhặt: %s" % String(entry.label)

		# 2. Fixed & Dynamic Room 101 / Shop Doors / Shop Interior Interactables
		for item in interactables:
			var shop_filter: String = String(item.get("interior_id", ""))
			if shop_filter != active_interior_id:
				continue
			var pos: Vector3 = item.pos
			if absf(player_pos.y - pos.y) > 2.6:
				continue
			var radius: float = float(item.get("radius", 2.35))
			var d := Vector2(player_pos.x - pos.x, player_pos.z - pos.z).length()
			if d < radius and d < best_score:
				best_score = d
				best_id = String(item.id)
				best_prompt = tr(item.prompt)
				if best_id == "mina_mart":
					best_prompt = best_prompt.format(SHOP_OFFERS.mina)
				if best_id == "trash_zone" and _tracked_player is RigTestPlayer and _tracked_player.carried_item_id == "trash":
					best_prompt = "[E] Bỏ túi rác vào thùng   |   [G] Ném túi rác"
				if best_id == "shipping_station":
					best_prompt = tr("POST_PROMPT")
				if best_id == "street_shift" and _tracked_player is RigTestPlayer:
					best_prompt = street_shift.interaction_text(_tracked_player.day_number)

		# 3. Rental Motorbike (when outside and not currently riding)
		if active_interior_id == "":
			var riding := false
			if _tracked_player and is_instance_valid(_tracked_player):
				riding = bool(_tracked_player.get("is_riding_bike"))
			if not riding and rental_bike_node and is_instance_valid(rental_bike_node):
				var bp := rental_bike_node.global_position
				var db := Vector2(player_pos.x - bp.x, player_pos.z - bp.z).length()
				if absf(player_pos.y - bp.y) < 2.2 and db < 2.6 and db < best_score:
					best_score = db
					best_id = "rental_bike"
					best_prompt = "[E] Lái Xe Máy Thuê ($1 / 18m)"

		# 4. Living NPCs (Exterior when outside, Interior NPC when inside a shop)
		var npc_pool: Array[NpcResident] = npcs if active_interior_id == "" else _interior_npcs
		for i in npc_pool.size():
			var npc := npc_pool[i]
			if not is_instance_valid(npc) or not npc.is_visible_in_tree():
				continue
			var np := npc.get_world_pos()
			if absf(player_pos.y - np.y) > 2.6:
				continue
			var dn := Vector2(player_pos.x - np.x, player_pos.z - np.z).length()
			var talk_r := 2.85 if active_interior_id != "" else 2.40
			if dn < talk_r and dn < best_score:
				best_score = dn
				best_id = ("inpc_talk:%d" if active_interior_id != "" else "npc_talk:%d") % i
				best_prompt = tr("SHOP_TALK").format({"name": npc.npc_name})

	if best_id != nearest_target_id or best_prompt != nearest_prompt:
		nearest_target_id = best_id
		nearest_prompt = best_prompt
		interact_target_changed.emit(nearest_prompt, nearest_target_id)

func get_nearest_target_id() -> String:
	return nearest_target_id

func get_seat_transform() -> Transform3D:
	return seat_anchor.global_transform if seat_anchor else Transform3D.IDENTITY

func set_prop_visible_on_table(prop_id: String, shown: bool) -> void:
	for key in prop_pedestals.keys():
		var node: Node3D = prop_pedestals[key]
		if is_instance_valid(node):
			if key == prop_id:
				node.visible = shown
			elif not shown:
				node.visible = true

func show_all_table_props() -> void:
	for key in prop_pedestals.keys():
		var node: Node3D = prop_pedestals[key]
		if is_instance_valid(node):
			node.visible = true

func handle_world_interaction(target_id: String, player: RigTestPlayer) -> bool:
	if target_id.begins_with("bay:"):
		district_b.interact(target_id.trim_prefix("bay:"), player)
		return true
	if target_id == "open_carried_parcel":
		return start_parcel_placement(player)
	if target_id == "post_pickup":
		_receive_post_item(player)
		return true

	# 1. Pick up Physical World Item
	if target_id.begins_with("world_item:"):
		var uid := int(target_id.substr(11))
		return _pickup_world_item_by_uid(uid, player)

	# 2. Enter Dedicated Shop Interior
	if target_id.begins_with("enter_shop:"):
		var shop_id := target_id.substr(11)
		enter_shop_interior(shop_id, player, false)
		return true

	# 3. Exit Dedicated Shop Interior
	if target_id.begins_with("exit_shop:"):
		exit_shop_interior(player, false)
		return true

	# 4. Sit at Interior Café / Diner Seat
	if target_id.begins_with("sit_spot:"):
		for item in interactables:
			if String(item.id) == target_id:
				var sxf: Transform3D = item.get("seat_xf", Transform3D.IDENTITY)
				var slbl: String = String(item.get("seat_label", "Ghế ngồi"))
				_sit_player_at(player, sxf, slbl, false)
				return true
		return false

	# 5. Dynamic Room 101 Furniture Interactables (supports multiple sofas/desks/beds!)
	if target_id.begins_with("furn:"):
		var fuid := int(target_id.substr(5))
		for entry in _placed_furniture:
			if int(entry.get("uid", -1)) == fuid:
				return _handle_furniture_interact(entry, player)
		return false

	# 6. Exterior & Interior Living NPC Dialogue
	if target_id.begins_with("npc_talk:"):
		var idx := int(target_id.substr(9))
		if idx >= 0 and idx < npcs.size() and is_instance_valid(npcs[idx]):
			open_npc_dialogue(npcs[idx], player)
			return true
	if target_id.begins_with("inpc_talk:"):
		var idx := int(target_id.substr(10))
		if idx >= 0 and idx < _interior_npcs.size() and is_instance_valid(_interior_npcs[idx]):
			open_npc_dialogue(_interior_npcs[idx], player)
			return true

	match target_id:
		"rental_bike":
			if rental_bike_node and is_instance_valid(rental_bike_node) and player.has_method("enter_motorbike"):
				_play_sfx("ui_open", -4.0, 1.05)
				player.call("enter_motorbike", rental_bike_node)
				return true

		"apt_wc":
			if player.bladder < 5.0:
				player.toast_requested.emit("🚽 Bạn đang rất thoải mái rồi, chưa cần đi vệ sinh!", Color("#94a3b8"))
			else:
				var stand_pos := APT_POS + Vector3(-3.62, 0.06, 1.72)
				var bowl_pos := APT_POS + Vector3(-4.34, 0.36, 1.72)
				if player.has_method("start_toilet_sequence"):
					player.call("start_toilet_sequence", stand_pos, bowl_pos)
				else:
					_play_sfx("wc_flush", -3.0, 1.0)
					player.modify_stats(0.0, 0.0, -player.bladder, 14.0, 0, "🚽 Nhẹ cả người! Buồn ỉa về 0%, Cảm xúc +14%")
			return true

		"apt_bed":
			_play_sfx("ui_open", -5.0, 0.9)
			player.modify_stats(-5.0, -6.0, 6.0, 25.0, 0, "🛏️ Nghỉ ngơi trên Giường Phòng 101 — Cảm xúc +25% (+45 phút)")
			player.advance_time(45.0)
			return true

		"apt_fridge":
			return _open_room_fridge()

		"apt_pc":
			_play_sfx("ui_click", -5.0, 1.0)
			_sit_player_at(player, get_seat_transform(), "Bàn Trading PC", true)
			return true

		"apt_sofa":
			for entry in _placed_furniture:
				if String(entry.id) == "FurnSofa":
					return _handle_furniture_interact(entry, player)
			_play_sfx("ui_open", -6.0, 0.95)
			player.modify_stats(-1.0, -1.0, 1.0, 10.0, 0, "🛋️ Thư giãn trên Sofa Phòng 101 — Cảm xúc +10%")
			return true

		"apt_tv":
			_play_sfx("ui_click", -5.0, 1.1)
			player.modify_stats(-1.0, -1.0, 1.0, 8.0, 0, "📺 Xem bản tin Thị trường Tài chính — Cảm xúc +8%")
			return true

		"shipping_station":
			var desk := _get_hud()
			if desk and desk.has_method("open_post_counter"):
				desk.call("open_post_counter")
			return true

		"trash_zone":
			if player.release_carried_item("trash"):
				_reward_trash_disposal(player)
			else:
				player.toast_requested.emit("🗑️ THÙNG RÁC KHU A · Mang túi rác ở phòng 101 tới đây để bỏ.", Color("#94a3b8"))
			return true

		"mina_mart":
			var offer: Dictionary = SHOP_OFFERS.mina
			if player.cash < offer.cost:
				player.toast_requested.emit(tr("SHOP_MINA_SHORT").format(offer), Color("#ef4444"))
			else:
				_play_sfx("cash_register", -3.5, 1.0)
				_play_sfx("eat_crunch", -5.0, 1.0)
				# The outdoor checkout has always granted 8 mood instead of Mina's 10.
				player.modify_stats(offer.food, offer.drink, offer.bladder, 8.0, -offer.cost,
						tr("SHOP_QUICK_OK").format(offer))
			return true

		"shop_coffee", "shop_diner":
			var coffee := target_id == "shop_coffee"
			var offer: Dictionary = SHOP_OFFERS.npc1 if coffee else SHOP_OFFERS.npc2
			if player.cash < offer.cost:
				player.toast_requested.emit(tr(offer.key + "_SHORT").format(offer), Color("#ef4444"))
			else:
				_play_sfx("cash_register", -4.0, 1.05 if coffee else 0.98)
				_play_sfx(offer.sound, -4.0, 1.0 if coffee else 0.95)
				player.modify_stats(offer.food, offer.drink, offer.bladder, offer.mood, -offer.cost,
						tr(offer.key + "_OK").format(offer))
			return true

		"vending_machine":
			if player.cash < 3:
				player.toast_requested.emit("💸 Không đủ $3 mua nước lon!", Color("#ef4444"))
			else:
				_play_sfx("cash_register", -4.5, 1.15)
				_play_sfx("drink_gulp", -4.0, 1.05)
				player.modify_stats(0.0, 32.0, 14.0, 5.0, -3, "🥤 Mua nước lon mát lạnh (-$3, +32 Khát)")
			return true

		"warehouse_job":
			if float(_action_cooldowns.get("warehouse", 0.0)) > 0.0:
				player.toast_requested.emit("🏭 Đang sắp kiện hàng mới, chờ một lát!", Color("#fbbf24"))
			else:
				_action_cooldowns["warehouse"] = 6.0
				_play_sfx("cash_register", -3.0, 0.95)
				player.modify_stats(-10.0, -12.0, 4.0, -2.0, 22, "🏭 Hoàn thành ca bốc vác kho hàng! +$22")
			return true
		"street_shift":
			street_shift.interact(player)
			return true

	return false

func _sit_player_at(player: RigTestPlayer, seat_xf: Transform3D, seat_label: String, is_pc_desk: bool) -> void:
	_play_sfx("ui_open", -5.5, 0.96)
	if player.has_method("sit_at_spot"):
		player.call("sit_at_spot", seat_xf, seat_label, is_pc_desk)
	elif is_pc_desk and player.has_method("sit_at_desk"):
		player.call("sit_at_desk")
		player.toast_requested.emit("💻 Ngồi vào %s — Bấm [E] để đứng dậy" % seat_label, Color("#38bdf8"))
	else:
		player.modify_stats(-1.0, -1.0, 1.0, 10.0, 0, "🛋️ Thư giãn tại %s — Cảm xúc +10%" % seat_label)

func _handle_furniture_interact(entry: Dictionary, player: RigTestPlayer) -> bool:
	var fid: String = String(entry.id)
	var node: Node3D = entry.node
	if not is_instance_valid(node):
		return false
	match fid:
		"FurnSofa":
			# FurnSofa faces local +Z; place rider cleanly on front edge of seat cushion so shins & sneakers rest on the floor in front of the sofa (ZERO clipping!)
			var sofa_origin: Vector3 = node.global_transform * Vector3(0.0, 0.04, 0.44)
			var sofa_basis := Basis(Vector3.UP, node.global_rotation.y + PI)
			_sit_player_at(player, Transform3D(sofa_basis, sofa_origin), "Sofa Phòng 101", false)
			return true
		"FurnDeskPC":
			# FurnDeskPC has chair at local +Z facing -Z monitors (matches node.global_rotation.y directly!)
			var desk_origin: Vector3 = node.global_transform * Vector3(0.0, 0.0, 0.62)
			var desk_basis := Basis(Vector3.UP, node.global_rotation.y)
			if seat_anchor:
				seat_anchor.global_transform = Transform3D(desk_basis, desk_origin)
			_sit_player_at(player, Transform3D(desk_basis, desk_origin), "Bàn Trading PC", true)
			return true
		"FurnOfficeChair":
			var chair_origin := node.global_transform * Vector3(0.0, 0.0, 0.12)
			var chair_basis := Basis(Vector3.UP, node.global_rotation.y + PI)
			_sit_player_at(player, Transform3D(chair_basis, chair_origin), "Ghế xoay văn phòng", false)
			return true
		"FurnBed":
			_play_sfx("ui_open", -5.0, 0.9)
			player.modify_stats(-5.0, -6.0, 6.0, 25.0, 0, "🛏️ Nghỉ ngơi trên Giường Phòng 101 — Cảm xúc +25% (+45 phút)")
			player.advance_time(45.0)
			return true
		"FurnFridge":
			return _open_room_fridge()
		"FurnTVStand":
			_play_sfx("ui_click", -5.0, 1.1)
			player.modify_stats(-1.0, -1.0, 1.0, 8.0, 0, "📺 Xem bản tin Tài chính trên TV — Cảm xúc +8%")
			return true
	return false


func _open_room_fridge() -> bool:
	var hud := _get_hud()
	if not hud or not hud.has_method("open_room_fridge"):
		return false
	fridge.initialize(_game_clock_minute())
	_play_sfx("ui_open", -9.0, 0.80)
	hud.call("open_room_fridge")
	return true


func fridge_now() -> int:
	return _game_clock_minute()


func use_fridge_item(index: int, eat: bool) -> bool:
	var player := _tracked_player as RigTestPlayer
	if not is_instance_valid(player) or not is_inside_room101(player.global_position):
		return false
	if index < 0 or index >= fridge.items.size():
		return false
	var item := fridge.items[index]
	var now := fridge_now()
	if eat and int(item.expires) <= now:
		return false
	fridge.remove(index, now)
	if eat:
		var effects: Vector3 = FOOD_EFFECTS[item.id]
		var sound := "drink_gulp" if effects.x == 0.0 else "eat_crunch"
		_play_sfx(sound, -4.0, 1.0)
		player.modify_stats(effects.x, effects.y, 4.0, effects.z, 0, "NGĂN MÁT · Đã dùng %s." % RoomFridge.FOODS[item.id].name)
	return true


func store_fridge_food() -> bool:
	var player := _tracked_player as RigTestPlayer
	if not is_instance_valid(player) or not is_inside_room101(player.global_position) or not fridge.has_room():
		return false
	var id := String(player.carried_item_meta.get("food_id", ""))
	if not RoomFridge.FOODS.has(id) or not player.release_carried_item("food_bag"):
		return false
	fridge.store(id, fridge_now())
	_play_sfx("ui_click", -7.0, 0.8)
	return true

# ==============================================================================
# Interactive NPC Dialogue with Subtitles & Choices (NO Robotic TTS!)
# ==============================================================================
func set_dialogue_speaker(npc: NpcResident) -> void:
	if _active_dialogue_npc and is_instance_valid(_active_dialogue_npc):
		_active_dialogue_npc.set_talking(false)
	_active_dialogue_npc = npc
	npc.set_talking(true)

func open_npc_dialogue(npc: NpcResident, player: RigTestPlayer) -> void:
	if not is_instance_valid(npc):
		return
	npc.interact_talk()
	var hud := _get_hud()
	if not hud or not hud.has_method("open_dialogue"):
		player.toast_requested.emit(tr("SHOP_GREETING").format({"name": npc.npc_name}), npc.marker_color)
		return

	set_dialogue_speaker(npc)
	var title := npc.role_label if npc.role_label != "" else npc.npc_name
	var col: Color = {"mina": Color("#216b54"), "npc1": Color("#8d502f"),
			"npc2": Color("#b22d32"), "tech": Color("#24588f")}.get(npc.npc_id, npc.marker_color)
	var offer: Dictionary = SHOP_OFFERS.get(npc.npc_id, SHOP_OFFERS.tech)
	var key: String = offer.key
	var choices := [
		{
			"label": "%s  $%d" % [tr(key + "_BUY"), offer.cost],
			"caption": tr(key + "_BUY"),
			"offer": offer,
			"callback": _dlg_buy_consumable.bind(npc, player, offer),
		},
		{
			"label": tr(key + "_ASK"),
			"callback": _dlg_show_followup.bind(npc, hud, title, col, tr(key + "_TIP"), tr(key + "_THANKS")),
		},
		{
			"label": tr(key + "_BYE"),
			"callback": _close_npc_dialogue.bind(npc),
		},
	]
	hud.call("open_dialogue", title, col, tr(key + "_HELLO"), choices, npc.blip_key, npc)


func _dlg_buy_consumable(npc: NpcResident, player: RigTestPlayer, offer: Dictionary) -> void:
	_close_npc_dialogue(npc)
	if not is_instance_valid(player):
		return
	if player.cash < offer.cost:
		player.toast_requested.emit(tr(offer.key + "_SHORT").format(offer), Color("#ef4444"))
	else:
		_play_sfx("cash_register", -3.5, 1.0)
		_play_sfx(offer.sound, -4.5, 1.0)
		player.modify_stats(offer.food, offer.drink, offer.bladder, offer.mood, -offer.cost,
				tr(offer.key + "_OK").format(offer))


func _dlg_show_followup(
	npc: NpcResident,
	hud: CanvasLayer,
	title: String,
	col: Color,
	body_text: String,
	ack_label: String
) -> void:
	if is_instance_valid(npc):
		npc.interact_talk()
	if not is_instance_valid(hud) or not hud.has_method("open_dialogue"):
		return
	var follow_choices: Array[Dictionary] = [
		{
			"label": ack_label,
			"callback": _close_npc_dialogue.bind(npc),
		}
	]
	hud.call("open_dialogue", title, col, body_text, follow_choices, npc.blip_key if is_instance_valid(npc) else "mina", npc)

func _close_npc_dialogue(npc: NpcResident) -> void:
	if is_instance_valid(npc):
		npc.set_talking(false)
	if _active_dialogue_npc == npc:
		_active_dialogue_npc = null
	var hud := _get_hud()
	if hud and hud.has_method("close_dialogue"):
		hud.call("close_dialogue")

func close_active_dialogue() -> void:
	_close_npc_dialogue(_active_dialogue_npc)

# ==============================================================================
# Physical Pickupable & Throwable World Items + Parcel Unbox Magic
# ==============================================================================
func _spawn_startup_world_items() -> void:
	# 1. Chổi quét outside Trọ Khu A & outside Kho Việc Làm (leaning visibly!)
	spawn_world_item("broom", Vector3(-16.2, SIDEWALK_Y + 0.68, -9.2), "Chổi quét", {}, true, Vector3(12.0, 22.0, -14.0))
	spawn_world_item("broom", Vector3(12.2, SIDEWALK_Y + 0.68, 8.8), "Chổi quét", {}, true, Vector3(-12.0, -155.0, 14.0))

	# 2. Xô nước Greenbound đặt cạnh kho hàng.
	spawn_world_item("bucket", Vector3(11.2, SIDEWALK_Y + 0.25, 9.0), "Xô nước Greenbound", {}, true, Vector3.ZERO)

	# 3. Máy Scan 3D sitting on Mina Mart checkout stand
	spawn_world_item("scanner", Vector3(13.8, 1.15, -8.2), "Máy Scan 3D", {}, true, Vector3(0.0, 32.0, 0.0))

	# 4. Cốc cà phê on Margin Brew Café patio table
	spawn_world_item("mug", Vector3(23.5, SIDEWALK_Y + 0.78, -7.2), "Cốc cà phê Margin Brew", {}, true, Vector3(0.0, 25.0, 0.0))

func spawn_world_item(
	item_id: String,
	world_pos: Vector3,
	label: String = "",
	meta: Dictionary = {},
	freeze_initial: bool = false,
	rot_deg: Vector3 = Vector3.ZERO,
	custom_tag: String = ""
) -> RigidBody3D:
	var disp_label := label if label != "" else String(WORLD_ITEM_DEFAULTS.get(item_id, item_id))
	var uid := _world_item_uid_seq
	_world_item_uid_seq += 1

	var body := RigidBody3D.new()
	body.name = "WorldItem_%s_%d" % [item_id, uid]
	body.collision_layer = 4
	body.collision_mask = 1
	body.continuous_cd = true
	body.contact_monitor = true
	body.max_contacts_reported = 4
	body.linear_damp = 0.35
	body.angular_damp = 0.65
	body.mass = 1.65 if item_id == "parcel" else 0.85
	body.freeze = freeze_initial
	body.position = world_pos
	body.rotation_degrees = rot_deg
	add_child(body)

	var col := CollisionShape3D.new()
	col.name = "ItemCollider"
	match item_id:
		"broom":
			var cap := CapsuleShape3D.new()
			cap.radius = 0.06
			cap.height = 1.28
			col.shape = cap
		"bucket":
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.16
			cyl.height = 0.30
			col.shape = cyl
		"scanner":
			var bx := BoxShape3D.new()
			bx.size = Vector3(0.14, 0.22, 0.18)
			col.shape = bx
		"mug":
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.055
			cyl.height = 0.12
			col.shape = cyl
		"food_bag":
			var bx := BoxShape3D.new()
			bx.size = Vector3(0.28, 0.32, 0.18)
			col.shape = bx
		"trash":
			var ball := SphereShape3D.new()
			ball.radius = 0.18
			col.shape = ball
		_:
			var bx := BoxShape3D.new()
			bx.size = Vector3(0.46, 0.34, 0.40)
			col.shape = bx
	body.add_child(col)

	var vis := _create_world_item_mesh(item_id, meta)
	body.add_child(vis)

	# Upright floating tag managed as sibling on world root so spinning RigidBody never flips text upside down
	var tag := _label3d(
		custom_tag if custom_tag != "" else ("📦 " + disp_label if item_id == "parcel" else disp_label),
		24 if item_id in ["parcel", "food_bag"] else 20,
		Color("#fde047") if item_id == "parcel" else (Color("#fb923c") if item_id == "food_bag" else Color("#e0f2fe")),
		true
	)
	tag.pixel_size = 0.0032
	tag.outline_size = 8
	tag.position = world_pos + Vector3(0.0, 0.50, 0.0)
	add_child(tag)

	var entry := {
		"uid": uid,
		"body": body,
		"item_id": item_id,
		"label": disp_label,
		"meta": meta.duplicate(true),
		"tag": tag,
		"tag_always_far": (item_id in ["parcel", "food_bag"]),
		"thrown": not freeze_initial,
		"landed_sfx_played": freeze_initial,
		"room101_timer": 0.0,
		"age": 0.0,
	}
	_world_items.append(entry)
	return body

func spawn_thrown_item(item_id: String, spawn_pos: Vector3, throw_vel: Vector3, meta: Dictionary = {}) -> RigidBody3D:
	var label := String(meta.get("label", meta.get("item_name", WORLD_ITEM_DEFAULTS.get(item_id, item_id))))
	if item_id == "parcel" and not label.begins_with("Kiện hàng") and meta.has("item_name"):
		label = "Kiện hàng: %s" % String(meta.item_name)
	var custom_tag := ("📦 %s [E] Nhặt" % String(meta.get("item_name", label))) if item_id == "parcel" else ""
	var body := spawn_world_item(item_id, spawn_pos, label, meta, false, Vector3.ZERO, custom_tag)
	body.linear_velocity = throw_vel
	body.angular_velocity = Vector3(
		randf_range(-2.8, 2.8),
		randf_range(-3.8, 3.8),
		randf_range(-2.8, 2.8)
	)
	return body

func _create_world_item_mesh(item_id: String, _meta: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "ItemVisual"
	match item_id:
		"broom":
			var m := RigTestArena.create_prop_mesh("broom")
			root.add_child(m)
		"scanner":
			var m := RigTestArena.create_prop_mesh("scanner")
			m.position = Vector3(0.0, -0.09, 0.0)
			root.add_child(m)
		"mug":
			var m := RigTestArena.create_prop_mesh("mug")
			m.position = Vector3(0.0, -0.055, 0.0)
			root.add_child(m)
		"bucket":
			var wall_m := _mat(Color("#2d76b8"), 0.36, 0.22)
			var rim_m := _mat(Color("#cbd5e1"), 0.25, 0.85)
			var water_m := _mat(Color(0.24, 0.72, 0.96, 0.86), 0.08, 0.05, Color("#38bdf8"), 0.28)
			water_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var body_mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.155
			cm.bottom_radius = 0.115
			cm.height = 0.28
			body_mi.mesh = cm
			body_mi.material_override = wall_m
			root.add_child(body_mi)

			var rim_mi := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = 0.145
			tor.outer_radius = 0.165
			rim_mi.mesh = tor
			rim_mi.position = Vector3(0.0, 0.135, 0.0)
			rim_mi.material_override = rim_m
			root.add_child(rim_mi)

			var water_mi := MeshInstance3D.new()
			var wc := CylinderMesh.new()
			wc.top_radius = 0.142
			wc.bottom_radius = 0.142
			wc.height = 0.02
			water_mi.mesh = wc
			water_mi.position = Vector3(0.0, 0.095, 0.0)
			water_mi.material_override = water_m
			root.add_child(water_mi)
		"food_bag":
			var kraft := _mat(Color("#d2a679"), 0.82, 0.0)
			var stripe := _mat(Color("#ea580c"), 0.45, 0.05, Color("#f97316"), 0.25)
			var fold := _mat(Color("#b7885a"), 0.85, 0.0)
			_box(root, "BagBody", Vector3(0.0, -0.02, 0.0), Vector3(0.26, 0.28, 0.16), kraft, false)
			_box(root, "BagFold", Vector3(0.0, 0.125, 0.0), Vector3(0.265, 0.045, 0.11), fold, false)
			_box(root, "BagBrandA", Vector3(0.0, 0.0, 0.083), Vector3(0.18, 0.09, 0.006), stripe, false)
			_box(root, "BagBrandB", Vector3(0.0, 0.0, -0.083), Vector3(0.18, 0.09, 0.006), stripe, false)
		"trash":
			root.add_child(GreenboundViewmodel.create_trash_mesh())
		_:
			# Crisp shipping parcel cardboard box with cross tape & white barcode sticker
			var card := _mat(Color("#c4935f"), 0.84, 0.0)
			var tape := _mat(Color("#ebd7aa"), 0.52, 0.02)
			var label_m := _mat(Color("#f8fafc"), 0.45, 0.0, Color("#ffffff"), 0.12)
			var barcode := _mat(Color("#1e293b"), 0.65, 0.0)
			var accent := _mat(Color("#0ea5e9"), 0.4, 0.05, Color("#38bdf8"), 0.35)
			_box(root, "ParcelBox", Vector3.ZERO, Vector3(0.46, 0.34, 0.40), card, false)
			_box(root, "TapeTopX", Vector3(0.0, 0.172, 0.0), Vector3(0.466, 0.008, 0.068), tape, false)
			_box(root, "TapeTopZ", Vector3(0.0, 0.172, 0.0), Vector3(0.068, 0.008, 0.406), tape, false)
			_box(root, "ShipLabel", Vector3(0.11, 0.174, 0.10), Vector3(0.16, 0.004, 0.11), label_m, false)
			_box(root, "Barcode", Vector3(0.11, 0.177, 0.11), Vector3(0.11, 0.003, 0.032), barcode, false)
			_box(root, "SideSticker", Vector3(0.0, 0.04, 0.203), Vector3(0.18, 0.10, 0.006), label_m, false)
			_box(root, "SideStripe", Vector3(0.0, 0.08, 0.205), Vector3(0.18, 0.022, 0.006), accent, false)
	return root

func _pickup_world_item_by_uid(uid: int, player: RigTestPlayer) -> bool:
	for i in _world_items.size():
		var entry: Dictionary = _world_items[i]
		if int(entry.uid) != uid:
			continue
		var item_id: String = String(entry.item_id)
		var label: String = String(entry.label)
		var meta: Dictionary = entry.meta.duplicate(true)
		meta.erase("post_pickup")
		var picked_ok := true
		if player.has_method("pickup_world_item"):
			picked_ok = bool(player.call("pickup_world_item", item_id, label, meta))
		elif player.has_method("equip_prop"):
			player.call("equip_prop", item_id)
		if not picked_ok:
			return false

		_play_sfx("ui_click", -4.5, 1.12)
		_remove_world_item(entry)

		if item_id == "parcel":
			var wp := APT_POS + Vector3(0.0, 0.0, 4.6)
			if player.has_method("set_waypoint"):
				player.call("set_waypoint", wp, "Phòng 101 · Mở kiện nội thất")
			set_waypoint_beacon(wp, "Phòng 101 · Mở kiện nội thất")
			player.toast_requested.emit("📦 BƯU CỤC KHU A · Đã nhận %s. Về phòng 101, [E] chọn chỗ kê hoặc [G] mở tại chỗ." % label, Color("#38bdf8"))
		elif item_id == "food_bag":
			player.toast_requested.emit("🍔 Đang cầm %s! Bấm Chuột trái để ăn hoặc [G] để ném." % label, Color("#fb923c"))
		elif item_id == "trash":
			player.toast_requested.emit("🗑️ PHÒNG 101 · Mang túi ra thùng cạnh Bưu Cục. [E] bỏ túi hoặc [G] ném vào thùng.", Color("#86efac"))
		else:
			player.toast_requested.emit("✋ Đã nhặt: %s (Chuột trái: Dùng | [G] Ném)" % label, Color("#4ade80"))
		return true
	return false

func _remove_world_item(entry: Dictionary) -> void:
	var body: RigidBody3D = entry.body
	var tag: Label3D = entry.tag
	if is_instance_valid(body):
		body.queue_free()
	if is_instance_valid(tag):
		tag.queue_free()
	_world_items.erase(entry)

func _receive_post_item(player: RigTestPlayer) -> void:
	for entry in _world_items:
		if bool(entry.meta.get("post_pickup", false)):
			_pickup_world_item_by_uid(int(entry.uid), player)
			return
	player.toast_requested.emit("📭 BƯU CỤC KHU A · Bạn không có hàng chờ nhận. Khay trống, khỏi ký sổ!", Color("#fbbf24"))

func _tick_room_litter() -> void:
	var player := _tracked_player as RigTestPlayer
	if not is_instance_valid(player):
		return
	var now := player.day_number * 1440.0 + player.game_minutes
	if _next_room_litter_at < 0.0:
		_next_room_litter_at = now + ROOM_LITTER_INTERVAL
		return
	if now < _next_room_litter_at:
		return
	_next_room_litter_at = now + ROOM_LITTER_INTERVAL
	var litter_count := int(player.carried_item_id == "trash")
	for entry in _world_items:
		if entry.item_id == "trash":
			litter_count += 1
	if litter_count >= MAX_ROOM_LITTER:
		return

	for i in ROOM_LITTER_SPOTS.size():
		var spot: Vector2 = ROOM_LITTER_SPOTS[(_room_litter_spot + i) % ROOM_LITTER_SPOTS.size()]
		var spawn_pos := APT_POS + Vector3(spot.x, 0.23, spot.y)
		if _is_clear_litter_spot(spawn_pos, player):
			spawn_world_item("trash", spawn_pos, "Túi rác Phòng 101", {}, true)
			_room_litter_spot = (_room_litter_spot + i + 1) % ROOM_LITTER_SPOTS.size()
			return

func _is_clear_litter_spot(spawn_pos: Vector3, player: RigTestPlayer) -> bool:
	if spawn_pos.distance_to(player.global_position) < 1.15:
		return false
	for entry in _world_items:
		var body: RigidBody3D = entry.body
		if is_instance_valid(body) and body.global_position.distance_to(spawn_pos) < 0.48:
			return false
	var local := spawn_pos - APT_POS
	return _is_furniture_footprint_clear(local, "FurnPlantPot", 0.0, false)

func _reward_trash_disposal(player: RigTestPlayer) -> void:
	_play_sfx("box_drop", -5.0)
	player.modify_stats(0.0, 0.0, 0.0, 6.0, 0, "🗑️ THÙNG RÁC KHU A · Thêm một túi vào sổ thùng. Phòng bớt bừa, tâm trạng +6.")

func _update_world_items(delta: float) -> void:
	var to_unbox: Array[Dictionary] = []
	var discarded: Array[Dictionary] = []
	for i in range(_world_items.size() - 1, -1, -1):
		var entry: Dictionary = _world_items[i]
		var body: RigidBody3D = entry.body
		var tag: Label3D = entry.tag
		if not is_instance_valid(body):
			if is_instance_valid(tag):
				tag.queue_free()
			_world_items.remove_at(i)
			continue

		entry.age = float(entry.age) + delta

		# Safety clamp so thrown items never fall into void
		if body.global_position.y < -60.0:
			if entry.item_id == "parcel" or entry.item_id == "food_bag":
				body.global_position = BUU_CUC_PALLET_POS
				entry.meta["post_pickup"] = true
			else:
				body.global_position = Vector3(clampf(body.global_position.x, -30.0, 30.0), SIDEWALK_Y + 0.6, clampf(body.global_position.z, -25.0, 25.0))
			body.linear_velocity = Vector3.ZERO

		# Keep floating label neatly above the RigidBody without tumbling upside-down
		if is_instance_valid(tag):
			var y_off := (0.85 if String(entry.item_id) == "broom" else 0.44) + float(body.get_meta("tag_y_extra", 0.0))
			tag.global_position = body.global_position + Vector3(0.0, y_off, 0.0)
			if _tracked_player and is_instance_valid(_tracked_player):
				var dp := _tracked_player.global_position.distance_to(body.global_position)
				var max_vis := 20.0 if bool(entry.get("tag_always_far", false)) else 7.2
				tag.visible = body.is_visible_in_tree() and dp < max_vis
			else:
				tag.visible = body.is_visible_in_tree()

		# Play crisp box_drop SFX when a thrown physical object lands
		if bool(entry.thrown) and not bool(entry.landed_sfx_played) and float(entry.age) > 0.10:
			if body.get_contact_count() > 0 or (float(entry.age) > 0.40 and body.linear_velocity.length() < 0.75):
				entry.landed_sfx_played = true
				_play_sfx("box_drop", -4.5, randf_range(0.92, 1.08))

		if entry.item_id == "trash" and bool(entry.thrown):
			var bin_offset := body.global_position - TRASH_BIN_POS
			if Vector2(bin_offset.x, bin_offset.z).length() < 1.48 and bin_offset.y > 0.03 and bin_offset.y <= 2.2:
				discarded.append(entry)
				continue

		# Parcels tossed from the doorway can still unpack when they settle inside.
		if entry.item_id == "parcel" and _moving_furniture_backup.is_empty() and not bool(entry.get("unbox_checked", false)):
			if is_inside_room101(body.global_position):
				var near_floor := body.global_position.y <= APT_POS.y + 0.95
				var settled := (body.get_contact_count() > 0 or body.linear_velocity.length() < 2.2 or float(entry.age) > 0.35)
				if near_floor and settled:
					entry.room101_timer = float(entry.room101_timer) + delta
					if float(entry.room101_timer) >= 0.45:
						entry.unbox_checked = true
						to_unbox.append(entry)
			else:
				entry.room101_timer = 0.0

	for u_entry in to_unbox:
		_unbox_parcel_in_room101(u_entry)
	for entry in discarded:
		_remove_world_item(entry)
		if _tracked_player is RigTestPlayer:
			_reward_trash_disposal(_tracked_player as RigTestPlayer)

func start_parcel_placement(player: RigTestPlayer) -> bool:
	if player.carried_item_id != "parcel" or not is_inside_room101(player.global_position):
		return false
	var furn_id := String(player.carried_item_meta.get("furn_id", ""))
	if not FURN_CATALOG.has(furn_id):
		return false
	player.start_furniture_placement(furn_id, true)
	return true

func open_held_parcel_at_floor(player: RigTestPlayer, aim: Vector3) -> bool:
	if player.carried_item_id != "parcel" or not is_inside_room101(player.global_position):
		return false
	var wanted := player.global_position + Vector3(aim.x, 0.0, aim.z).normalized() * 1.75
	var hit := _project_room_floor(player.camera.global_position, aim)
	if hit.is_finite() and hit.distance_to(player.global_position - APT_POS) < 4.0:
		wanted = APT_POS + hit
	var furn_id := String(player.carried_item_meta.get("furn_id", ""))
	if _try_unbox_at(furn_id, wanted - APT_POS):
		player.release_carried_item("parcel")
	else:
		player.toast_requested.emit("📦 PHÒNG 101 · Chỗ này hết sàn trống. [E] ngắm chỗ kê khác.", Color("#fbbf24"))
	return true

func _unbox_parcel_in_room101(entry: Dictionary) -> void:
	var body: RigidBody3D = entry.body
	if is_instance_valid(body) and _try_unbox_at(String(entry.meta.get("furn_id", "")), body.global_position - APT_POS):
		_remove_world_item(entry)
	elif _tracked_player is RigTestPlayer:
		_tracked_player.toast_requested.emit("📦 PHÒNG 101 · Chưa có chỗ kê. [E] nhặt lại kiện rồi chọn sàn trống.", Color("#fbbf24"))

func _try_unbox_at(furn_id: String, wanted: Vector3) -> bool:
	if not FURN_CATALOG.has(furn_id):
		return false
	var anchor := Vector3(clampf(wanted.x, -4.35, 4.35), 0.04, clampf(wanted.z, -3.85, 3.85))
	for ring in range(6):
		var samples := 1 if ring == 0 else 12
		for sample in range(samples):
			var angle := TAU * float(sample) / float(samples)
			var local_pos := anchor + Vector3(cos(angle), 0.0, sin(angle)) * float(ring) * 0.55
			var rot_deg := snappedf(rad_to_deg(atan2(-local_pos.x, -local_pos.z)), 90.0)
			if _is_furniture_footprint_clear(local_pos, furn_id, rot_deg):
				return _place_room_furniture(furn_id, local_pos, rot_deg, true)
	return false

func _place_room_furniture(furn_id: String, local_pos: Vector3, rot_deg: float, unpacking: bool = false) -> bool:
	if _spawn_room_furniture_item(furn_id, local_pos, rot_deg).is_empty():
		return false
	if not unpacking:
		_moving_furniture_backup.clear()
	_save_room101_layout()
	if unpacking:
		_play_sfx("box_unbox", -2.5, 1.0)
		_spawn_unbox_burst_vfx(APT_POS + local_pos + Vector3(0.0, 0.20, 0.0))
		if _tracked_player is RigTestPlayer:
			var item_name: String = FURN_CATALOG[furn_id].name
			_tracked_player.toast_requested.emit("📦 PHÒNG 101 · Đã kê %s. Nhắm vào đồ và bấm [F] để dời." % item_name, Color("#4ade80"))
	else:
		_play_sfx("ui_click", -3.0, 1.08)
	return true

func _spawn_unbox_burst_vfx(world_pos: Vector3) -> void:
	var ring := MeshInstance3D.new()
	ring.name = "UnboxBurstRing"
	var tor := TorusMesh.new()
	tor.inner_radius = 0.25
	tor.outer_radius = 0.36
	tor.rings = 28
	tor.ring_segments = 10
	ring.mesh = tor
	ring.position = world_pos

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.90, 0.35, 0.92)
	mat.emission_enabled = true
	mat.emission = Color("#fde047")
	mat.emission_energy_multiplier = 3.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	add_child(ring)

	_unbox_vfx_list.append({
		"node": ring,
		"mat": mat,
		"t": 0.0,
		"dur": 0.65,
	})

func _update_unbox_vfx(delta: float) -> void:
	for i in range(_unbox_vfx_list.size() - 1, -1, -1):
		var fx: Dictionary = _unbox_vfx_list[i]
		fx.t = float(fx.t) + delta
		var p := clampf(float(fx.t) / float(fx.dur), 0.0, 1.0)
		var node: MeshInstance3D = fx.node
		var mat: StandardMaterial3D = fx.mat
		if is_instance_valid(node):
			var sc := lerpf(0.65, 3.6, 1.0 - pow(1.0 - p, 2.0))
			node.scale = Vector3(sc, sc * 0.5, sc)
			node.position.y += delta * 0.65
			mat.albedo_color.a = (1.0 - p) * 0.90
			mat.emission_energy_multiplier = (1.0 - p) * 3.2
		if p >= 1.0:
			if is_instance_valid(node):
				node.queue_free()
			_unbox_vfx_list.remove_at(i)

# ==============================================================================
# Online Order -> Bưu Cục Pickup Loop (called by Android Phone ShopZone & GrabBite)
# ==============================================================================
func order_online_item(category: String, item_id: String, price: int, item_name: String) -> bool:
	var player := _tracked_player as RigTestPlayer
	if not player or not is_instance_valid(player):
		return false
	var is_food := category == "food"
	var valid_item := FOOD_EFFECTS.has(item_id) if is_food else (category == "furniture" and FURN_CATALOG.has(item_id))
	if not valid_item or price < 0:
		return false
	if player.cash < price:
		_play_sfx("ui_click", -5.0, 0.72)
		player.toast_requested.emit("💸 Không đủ $%d để đặt '%s'!" % [price, item_name], Color("#ef4444"))
		return false

	_play_sfx("cash_register", -3.5, 1.04)
	_play_sfx("sms_notify", -3.0, 1.0)
	player.modify_stats(0.0, 0.0, 0.0, 3.0, -price, "📱 Đã đặt '%s' (-$%d)! Hàng đã tới Bưu Cục Khu A!" % [item_name, price])

	# Stagger neatly across Bưu Cục pickup pallet with generous spacing so labels never overlap
	var slot_offsets := [
		Vector3(0.76, 0.0, 0.06),
		Vector3(-0.78, 0.0, 0.08),
		Vector3(0.0, 0.0, -0.18),
		Vector3(-0.42, 0.0, -0.22),
		Vector3(0.42, 0.0, -0.22),
	]
	var off: Vector3 = slot_offsets[_order_stagger_idx % slot_offsets.size()]
	var tag_y_extra := 0.16 if (_order_stagger_idx % 2 == 1) else 0.0
	_order_stagger_idx += 1
	var spawn_pos := BUU_CUC_PALLET_POS + off

	var w_item_id := "food_bag" if is_food else "parcel"
	var w_label := ("Túi đồ ăn: %s" % item_name) if is_food else ("Kiện hàng: %s" % item_name)
	var float_tag := ("🍔 %s [E] Lấy" % item_name) if is_food else ("📦 %s [E] Lấy" % item_name)
	var meta := {
		"category": category,
		"item_id": item_id,
		"item_name": item_name,
		"label": w_label,
		"post_pickup": true,
	}
	if is_food:
		meta["food_id"] = item_id
		meta["food_effects"] = FOOD_EFFECTS[item_id]
	else:
		meta["furn_id"] = item_id

	var body := spawn_world_item(w_item_id, spawn_pos, w_label, meta, true, Vector3(0.0, randf_range(-12.0, 12.0), 0.0), float_tag)
	body.set_meta("tag_y_extra", tag_y_extra)

	# Push SMS to Android Phone + update GPS waypoint to Bưu Cục
	var hud := _get_hud()
	if hud and hud.has_method("push_phone_sms"):
		var sms_body := (
			"Đơn GrabBite '%s' đã tới Bưu Cục Khu A! Ra lấy [E] rồi bấm Chuột trái thưởng thức ngay nhé." % item_name
			if is_food else
			"Kiện '%s' đã về Bưu Cục. Nhặt [E], mang về phòng 101. [E] chọn chỗ kê hoặc [G] mở tại chỗ." % item_name
		)
		hud.call("push_phone_sms", "Bưu Cục Khu A", sms_body)

	var wp_pos := Vector3(-7.6, SIDEWALK_Y, -8.35)
	if player.has_method("set_waypoint"):
		player.call("set_waypoint", wp_pos, "Bưu Cục — %s" % item_name)
	set_waypoint_beacon(wp_pos, "Bưu Cục — %s" % item_name)
	return true

# ==============================================================================
# 1. Sky Shader, Dynamic Day/Night Cycle & Weather
# ==============================================================================
func _setup_sky_and_lighting() -> void:
	var sky := Sky.new()
	if ResourceLoader.exists(SKY_SHADER_PATH):
		var sh: Shader = load(SKY_SHADER_PATH)
		if sh:
			_sky_mat = ShaderMaterial.new()
			_sky_mat.shader = sh
			_sky_mat.set_shader_parameter("cumulus", preload("res://game/assets/harbor/cumulus.png"))
			sky.sky_material = _sky_mat
	if sky.sky_material == null:
		var psky := ProceduralSkyMaterial.new()
		psky.sky_top_color = Color("#2e62a3")
		psky.sky_horizon_color = Color("#f2cba0")
		psky.ground_bottom_color = Color("#3e4754")
		psky.ground_horizon_color = Color("#c8b69e")
		psky.sun_angle_max = 18.0
		sky.sky_material = psky

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#95a6ba")
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_light_energy = .5
	env.ambient_light_sky_contribution = 0.0
	env.ambient_light_energy = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.88
	env.ssao_enabled = true
	env.ssao_radius = 0.55
	env.ssao_intensity = 1.55
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.12
	env.fog_enabled = true
	env.fog_light_color = Color("#e3ccb4")
	env.fog_sun_scatter = 0.30
	env.fog_density = 0.0020
	env.fog_sky_affect = 0.12

	_world_env = WorldEnvironment.new()
	_world_env.name = "DistrictAEnvironment"
	_world_env.environment = env
	add_child(_world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.name = "GoldenHourSun"
	_sun_light.light_color = Color("#ffe0b5")
	_sun_light.light_energy = 1.42
	_sun_light.shadow_enabled = true
	_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun_light.directional_shadow_max_distance = 85.0
	_sun_light.shadow_bias = 0.025
	_sun_light.shadow_normal_bias = 1.15
	_sun_light.position = Vector3(26.0, 26.0, 24.0)
	add_child(_sun_light)
	_sun_light.look_at(Vector3.ZERO, Vector3.UP)

	_fill_light = DirectionalLight3D.new()
	_fill_light.name = "UrbanSkyFill"
	_fill_light.light_color = Color("#9bc4f2")
	_fill_light.light_energy = 0.34
	_fill_light.shadow_enabled = false
	_fill_light.position = Vector3(-24.0, 16.0, -22.0)
	add_child(_fill_light)
	_fill_light.look_at(Vector3.ZERO, Vector3.UP)

func _build_rain_system() -> void:
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "DistrictRainParticles"
	_rain_particles.amount = 900
	_rain_particles.lifetime = 0.80
	_rain_particles.emitting = false
	_rain_particles.visibility_aabb = AABB(Vector3(-20, -16, -20), Vector3(40, 20, 40))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(15.0, 0.8, 15.0)
	pmat.direction = Vector3(0.06, -1.0, 0.03)
	pmat.spread = 3.5
	pmat.initial_velocity_min = 17.0
	pmat.initial_velocity_max = 21.0
	pmat.gravity = Vector3(0.0, -9.8, 0.0)
	_rain_particles.process_material = pmat

	var streak := BoxMesh.new()
	streak.size = Vector3(0.016, 0.58, 0.016)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.75, 0.88, 1.0, 0.48)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.material = smat
	_rain_particles.draw_pass_1 = streak

	_rain_particles.position = Vector3(0.0, 12.0, 0.0)
	add_child(_rain_particles)

func _update_day_night_and_weather(_delta: float) -> void:
	if not _world_env or not _world_env.environment:
		return
	var env := _world_env.environment
	var minutes := 990.0
	if _tracked_player and is_instance_valid(_tracked_player):
		minutes = float(_tracked_player.get("game_minutes"))

	# Compute normalized sun height (-1 midnight .. +1 noon)
	var hour := fposmod(minutes / 60.0, 24.0)
	var sun_angle := ((hour - 6.0) / 12.0) * PI
	var sun_elev := sin(sun_angle)
	var day_factor := clampf((sun_elev + 0.14) / 0.42, 0.0, 1.0)
	var golden_factor := clampf(1.0 - absf(sun_elev - 0.24) / 0.34, 0.0, 1.0) * day_factor
	var night_factor := 1.0 - day_factor

	if _sun_light:
		var az := deg_to_rad(35.0 + (hour - 6.0) * 10.0)
		var elev_clamp := maxf(0.12, absf(sun_elev))
		var dir_vec := Vector3(cos(az) * cos(elev_clamp), sin(elev_clamp), sin(az) * cos(elev_clamp)).normalized()
		if sun_elev < 0.0:
			_sun_light.position = Vector3(-18.0, 24.0, -18.0)
			_sun_light.light_color = Color("#7ea6dc")
			_sun_light.light_energy = 0.26
		else:
			_sun_light.position = dir_vec * 32.0
			var noon_col := Color("#fff5e6")
			var gold_col := Color("#ffbe78")
			_sun_light.light_color = noon_col.lerp(gold_col, golden_factor)
			_sun_light.light_energy = lerpf(0.35, 0.76, clampf(sun_elev + 0.25, 0.0, 1.0))
		_sun_light.look_at(Vector3.ZERO, Vector3.UP)

	if _fill_light:
		_fill_light.light_color = Color("#9bc4f2").lerp(Color("#2a3f66"), night_factor)
		_fill_light.light_energy = lerpf(0.18, 0.16, night_factor)

	var cloud_cov := 0.50
	var weather_dim := 1.0
	var extra_fog := 0.0
	if weather_mode == "cloudy":
		cloud_cov = 0.80
		weather_dim = 0.68
		extra_fog = 0.0012
	elif weather_mode == "rain":
		cloud_cov = 0.94
		weather_dim = 0.44
		extra_fog = 0.0038

	if _sun_light:
		_sun_light.light_energy *= weather_dim

	# Inside a dedicated shop interior: keep ambient clean & disable outdoor fog!
	if active_interior_id != "":
		env.ambient_light_color = Color("#f0e6dc")
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.92
		env.fog_enabled = false
	else:
		env.fog_enabled = true
		env.ambient_light_color = Color("#95a6ba").lerp(Color("#859cc4"),night_factor)
		env.ambient_light_energy = lerpf(0.70, 0.31, night_factor) * lerpf(1.0, 0.75, 1.0 - weather_dim)
		env.tonemap_exposure = lerpf(0.90, 0.78, night_factor * 0.6)
		var day_fog := Color("#e3ccb4").lerp(Color("#9aa8b8"), 1.0 - weather_dim)
		var night_fog := Color("#162033")
		env.fog_light_color = day_fog.lerp(night_fog, night_factor)
		env.fog_density = lerpf(0.0018, 0.0032, night_factor) + extra_fog

	if _sky_mat:
		var day_fog_c := Color("#e3ccb4").lerp(Color("#9aa8b8"), 1.0 - weather_dim)
		var night_fog_c := Color("#162033")
		var z_day := Color(0.14, 0.36, 0.72).lerp(Color(0.24, 0.30, 0.40), 1.0 - weather_dim)
		var z_night := Color(0.02, 0.04, 0.10)
		var h_day := Color(0.78, 0.86, 0.95).lerp(Color(0.98, 0.72, 0.47), golden_factor)
		h_day = h_day.lerp(Color(0.55, 0.62, 0.70), 1.0 - weather_dim)
		var h_night := Color(0.07, 0.10, 0.18)

		_sky_mat.set_shader_parameter("zenith_color", z_day.lerp(z_night, night_factor))
		_sky_mat.set_shader_parameter("mid_sky_color", Color(0.32, 0.56, 0.84).lerp(Color(0.04, 0.07, 0.15), night_factor))
		_sky_mat.set_shader_parameter("horizon_color", h_day.lerp(h_night, night_factor))
		_sky_mat.set_shader_parameter("anti_sun_horizon_color", Color(0.68, 0.72, 0.82).lerp(Color(0.05, 0.08, 0.14), night_factor))
		_sky_mat.set_shader_parameter("horizon_mist_color", day_fog_c.lerp(night_fog_c, night_factor))
		if not get_tree().paused and not (_tracked_player and _tracked_player.menu_open):
			_wind_phase = fposmod(_wind_phase + _delta * lerpf(.00019, .00047, 1.0-weather_dim), 1.0)
		_sky_mat.set_shader_parameter("wind_phase", _wind_phase)
		_sky_mat.set_shader_parameter("daylight", day_factor)
		_sky_mat.set_shader_parameter("dusk", golden_factor)
		_sky_mat.set_shader_parameter("cloud_coverage", cloud_cov)
		_sky_mat.set_shader_parameter("cloud_lit_color", Color(1.0, 0.98, 0.95).lerp(Color(0.18, 0.22, 0.32), night_factor))
		_sky_mat.set_shader_parameter("cloud_underside_color", Color(1.0, 0.58, 0.30).lerp(Color(0.12, 0.15, 0.22), night_factor))
		_sky_mat.set_shader_parameter("cloud_shadow_color", Color(0.44, 0.52, 0.68).lerp(Color(0.06, 0.08, 0.13), night_factor))
		_sky_mat.set_shader_parameter("sun_energy", lerpf(11.0, 0.5, night_factor) * weather_dim)
		_sky_mat.set_shader_parameter("exposure_scale", lerpf(1.08, 0.75, night_factor))

	_terrace_paint.set_shader_parameter("daylight", day_factor)
	_quay_paint.set_shader_parameter("daylight", day_factor)
	_quay_paint.set_shader_parameter("dusk", golden_factor)
	if district_b.sea.shader and _sun_light:
		district_b.sea.set_shader_parameter("sun_dir", _sun_light.position.normalized())
		district_b.sea.set_shader_parameter("wind_phase", _wind_phase)
		district_b.sea.set_shader_parameter("daylight", day_factor)
		district_b.quay_caps.emission_energy_multiplier = 0.62 * smoothstep(0.55, 1.0, night_factor)
		district_b.sea.set_shader_parameter("dusk", golden_factor)
		district_b.sea.set_shader_parameter("weather_dim", weather_dim)

	var lamp_power := clampf(night_factor * 1.45 + (0.45 if weather_mode == "rain" else 0.0), 0.15, 2.2)
	for sl in _street_lights:
		if is_instance_valid(sl):
			sl.light_energy = lamp_power

	if _traffic:
		var lamps := clampf(night_factor + (0.24 if weather_mode == "rain" else 0.0), 0.0, 1.0)
		_traffic.set_night(lamps)
		_fleet_paint.set_shader_parameter("night", lamps)
		_parked_paint.set_shader_parameter("night", lamps)

	if _asphalt_mat:
		if weather_mode == "rain":
			_asphalt_mat.roughness = 0.24
			_asphalt_mat.albedo_color = Color(0.58, 0.62, 0.68)
		else:
			_asphalt_mat.roughness = 0.86
			_asphalt_mat.albedo_color = Color(0.96, 0.96, 0.96)

	if _rain_particles:
		_rain_particles.emitting = (weather_mode == "rain" and active_interior_id == "")
		if _rain_particles.emitting and _tracked_player and is_instance_valid(_tracked_player):
			_rain_particles.global_position = _tracked_player.global_position + Vector3(0.0, 11.5, 0.0)

# ==============================================================================
# 2. Textured Roads, Sidewalks, Curbs & Crosswalks
# ==============================================================================
func _build_roads_and_sidewalks() -> void:
	_asphalt_mat = _textured_mat(TEX_DIR + "asphalt_albedo.png", Color("#3a404a"), 0.86, 0.02, Vector3(0.24, 0.24, 0.24))
	var sidewalk_mat := _textured_mat(TEX_DIR + "sidewalk_albedo.png", Color("#c6c1b7"), 0.84, 0.02, Vector3(0.42, 0.42, 0.42))
	var curb_mat := _mat(Color("#9a978f"), 0.82, 0.02)
	var white_paint := _mat(Color("#ebe7dd"), 0.72, 0.0)
	var yellow_paint := _mat(Color("#ebb834"), 0.68, 0.0)
	var perimeter_mat := _mat(Color("#47515e"), 0.78, 0.12)

	_box(self, "RoadAsphaltBase", Vector3(0.0, -0.25, 0.0), Vector3(150.0, 0.50, 150.0), _asphalt_mat, true)

	var quads := [
		{"name": "NW", "x0": -36.0, "x1": -4.72, "z0": -30.0, "z1": -4.72, "cx": -4.61, "cz": -4.61},
		{"name": "NE", "x0": 4.72, "x1": 36.0, "z0": -30.0, "z1": -4.72, "cx": 4.61, "cz": -4.61},
		{"name": "SW", "x0": -36.0, "x1": -4.72, "z0": 4.72, "z1": 30.0, "cx": -4.61, "cz": 4.61},
		{"name": "SE", "x0": 4.72, "x1": 36.0, "z0": 4.72, "z1": 30.0, "cx": 4.61, "cz": 4.61},
	]
	for q in quads:
		var x0: float = q.x0
		var x1: float = q.x1
		var z0: float = q.z0
		var z1: float = q.z1
		var w := x1 - x0
		var d := z1 - z0
		var center_x := (x0 + x1) * 0.5
		var center_z := (z0 + z1) * 0.5
		_box(self, "Sidewalk_%s" % q.name, Vector3(center_x, SIDEWALK_Y * 0.5, center_z), Vector3(w, SIDEWALK_Y, d), sidewalk_mat, true)

		var cx: float = q.cx
		var cz: float = q.cz
		var ns_cuts: Array[float] = [signf(cz) * 6.0]
		var ew_cuts: Array[float] = [signf(cx) * 6.0]
		if cz > 0.0:
			ns_cuts.append(22.5)
		if cx < 0.0:
			ew_cuts.push_front(-31.9)
		_build_curb_segments(z0, z1, cx, false, ns_cuts, curb_mat)
		_build_curb_segments(x0, x1, cz, true, ew_cuts, curb_mat)

	_box(self, "OuterPadN", Vector3(0.0, 0.07, -46.0), Vector3(110.0, 0.14, 24.0), sidewalk_mat, false)
	_box(self, "OuterPadS", Vector3(0.0, -0.02, 46.0), Vector3(110.0, 0.14, 24.0), sidewalk_mat, false)
	_box(self, "OuterPadW", Vector3(-52.0, 0.07, 0.0), Vector3(24.0, 0.14, 72.0), sidewalk_mat, false)
	_box(self, "OuterPadE", Vector3(52.0, 0.07, 0.0), Vector3(24.0, 0.14, 72.0), sidewalk_mat, false)

	for side in [-6.0, 6.0]:
		for i in range(-3, 4):
			_box(self, "CrossX_%d_%d" % [int(side), i], Vector3(side, 0.008, float(i) * 1.05), Vector3(2.2, 0.008, 0.48), white_paint, false)
			_box(self, "CrossZ_%d_%d" % [int(side), i], Vector3(float(i) * 1.05, 0.008, side), Vector3(0.48, 0.008, 2.2), white_paint, false)
		_box(self, "StopX_%d" % int(side), Vector3(side * 1.30, 0.008, 0.0), Vector3(0.28, 0.008, 8.2), white_paint, false)
		_box(self, "StopZ_%d" % int(side), Vector3(0.0, 0.008, side * 1.30), Vector3(8.2, 0.008, 0.28), white_paint, false)
	for i in range(-4, 5):
		_box(self, "TreeWalkCrossEW", Vector3(-31.9, 0.008, float(i) * 0.94), Vector3(2.14, 0.008, 0.44), white_paint, false)
		_box(self, "TreeWalkCrossNS", Vector3(float(i) * 0.94, 0.008, 22.5), Vector3(0.44, 0.008, 2.14), white_paint, false)

	for sgn in [-1.0, 1.0]:
		for offset in [-0.14, 0.14]:
			_box(self, "YellowEW", Vector3(sgn * 28.0, 0.008, offset), Vector3(38.0, 0.008, 0.11), yellow_paint, false)
			_box(self, "YellowNS", Vector3(offset, 0.008, sgn * 25.0), Vector3(0.11, 0.008, 32.0), yellow_paint, false)

	_add_invisible_wall("BoundNorth", Vector3(0.0, 2.0, -30.5), Vector3(74.0, 4.0, 0.6))
	_add_invisible_wall("BoundSouth", Vector3(-32.5, 2, 30.5), Vector3(9, 4, 0.6))
	_add_invisible_wall("SouthService", Vector3(0, 2, 30.5), Vector3(44, 4, .6))
	_add_invisible_wall("SouthEast", Vector3(32.5, 2, 30.5), Vector3(9, 4, 0.6))
	_add_invisible_wall("BayWest", Vector3(18, 2, 35), Vector3(0.3, 4, 10.1))
	_add_invisible_wall("BayEast", Vector3(34, 2, 37), Vector3(0.3, 4, 14.4))
	_add_invisible_wall("SeaWall", Vector3(26, 2, 43.85), Vector3(16.2, 4, 0.3))
	_add_invisible_wall("BoundWest", Vector3(-36.2, 2.0, 0.0), Vector3(0.6, 4.0, 62.0))
	_add_invisible_wall("BoundEast", Vector3(36.2, 2.0, 0.0), Vector3(0.6, 4.0, 62.0))

	for bx in [-3.65, 3.65]:
		_cyl(self, "ExitBollardN", Vector3(bx, 0.42, -29.8), 0.10, 0.84, perimeter_mat, true)
		_cyl(self, "ExitBollardS", Vector3(bx, 0.42, 29.8), 0.10, 0.84, perimeter_mat, true)
	for bz in [-3.65, 3.65]:
		_cyl(self, "ExitBollardW", Vector3(-35.4, 0.42, bz), 0.10, 0.84, perimeter_mat, true)
		_cyl(self, "ExitBollardE", Vector3(35.4, 0.42, bz), 0.10, 0.84, perimeter_mat, true)

func _build_curb_segments(low: float, high: float, edge: float, along_x: bool, cuts: Array[float], material: Material) -> void:
	const HALF_CUT := 1.15
	var along := Vector3.RIGHT if along_x else Vector3.BACK
	var across := Vector3.BACK if along_x else Vector3.RIGHT
	var extent := Vector3(1.0, 0.15, 0.22) if along_x else Vector3(0.22, 0.15, 1.0)
	var cursor := low
	for cut in cuts:
		var length := cut - HALF_CUT - cursor
		var dimensions := Vector3(length, extent.y, extent.z) if along_x else Vector3(extent.x, extent.y, length)
		_box(self, "CurbStone", along * (cursor + length * 0.5) + across * edge + Vector3.UP * 0.075, dimensions, material, true)
		var roadward := across * -signf(edge)
		var top := along * cut + across * edge - roadward * 0.11
		_build_curb_ramp(top, roadward, HALF_CUT, material)
		cursor = cut + HALF_CUT
	var length := high - cursor
	var dimensions := Vector3(length, extent.y, extent.z) if along_x else Vector3(extent.x, extent.y, length)
	_box(self, "CurbStone", along * (cursor + length * 0.5) + across * edge + Vector3.UP * 0.075, dimensions, material, true)

func _build_curb_ramp(origin: Vector3, roadward: Vector3, half_width: float, material: Material) -> void:
	var edge := roadward.cross(Vector3.UP) * half_width
	var top := origin + Vector3.UP * SIDEWALK_Y
	var toe := origin + roadward * 1.05 + Vector3.UP * 0.003
	var vertices := PackedVector3Array([top - edge, top + edge, toe - edge, toe + edge])
	var geom := SurfaceTool.new()
	geom.begin(Mesh.PRIMITIVE_TRIANGLES)
	geom.set_material(material)
	var normal := (Vector3.UP + roadward * (SIDEWALK_Y / 1.05)).normalized()
	for index in [0, 2, 1, 1, 2, 3]:
		geom.set_normal(normal)
		geom.add_vertex(vertices[index])
	var visual := MeshInstance3D.new()
	visual.mesh = geom.commit()
	var hull := ConvexPolygonShape3D.new()
	for vertex in vertices.duplicate():
		vertices.append(Vector3(vertex.x, -0.04, vertex.z))
	hull.points = vertices
	var collider := CollisionShape3D.new()
	collider.shape = hull
	var ramp := StaticBody3D.new()
	ramp.name = "CrossingCurbRamp"
	ramp.add_child(visual)
	ramp.add_child(collider)
	add_child(ramp)

# ==============================================================================
# 3. NW Block — TRỌ KHU A (WALKABLE FLOOR 1 — CUSTOMIZABLE ROOM 101!)
# ==============================================================================
func _build_apartment_a_walkable() -> void:
	_apt_root = Node3D.new()
	_apt_root.name = "AptA_Root"
	_apt_root.position = APT_POS
	add_child(_apt_root)

	_apt_glb_node = _spawn_glb_object(GLB_APT, "AptABuilding", _apt_root, Vector3.ZERO, 0.0)
	if _apt_glb_node:
		for baked_name in ["AptA_Room101_Bed", "AptA_Room101_TradingDesk", "AptA_Room101_Kitchenette"]:
			var baked := _apt_glb_node.find_child(baked_name, true, false)
			if baked and baked is Node3D:
				(baked as Node3D).visible = false
		var shell_node := _apt_glb_node.find_child("AptA_Room101_Shell", true, false)
		if shell_node is MeshInstance3D:
			_room101_shell_mesh = shell_node as MeshInstance3D
			_cache_room101_shell_textures()
	else:
		_build_apt_fallback(_apt_root)

	# Room 101 Structural Colliders (Front Doorway X[-0.85, +0.85] wide open!)
	_add_collider_box(_apt_root, "Room101_FloorCol", Vector3(0.0, 0.01, 0.0), Vector3(10.0, 0.06, 8.8))
	_add_collider_box(_apt_root, "Room101_BackWallCol", Vector3(0.0, 1.60, -4.49), Vector3(10.40, 3.20, 0.22))
	_add_collider_box(_apt_root, "Room101_LeftWallCol", Vector3(-5.09, 1.60, 0.0), Vector3(0.22, 3.20, 9.20))
	_add_collider_box(_apt_root, "Room101_RightWallCol", Vector3(5.09, 1.60, 0.0), Vector3(0.22, 3.20, 9.20))
	_add_collider_box(_apt_root, "Room101_FrontLeftCol", Vector3(-3.025, 1.60, 4.49), Vector3(4.35, 3.20, 0.22))
	_add_collider_box(_apt_root, "Room101_FrontRightCol", Vector3(3.025, 1.60, 4.49), Vector3(4.35, 3.20, 0.22))
	_add_collider_box(_apt_root, "Room101_DoorLintelCol", Vector3(0.0, 2.79, 4.49), Vector3(1.70, 0.82, 0.22))
	_add_collider_box(_apt_root, "AptA_UpperFloorsCol", Vector3(0.0, 8.225, 0.0), Vector3(10.40, 10.35, 9.20))

	# Fixed WC Partition Walls & Toilet in front-left corner
	_add_collider_box(_apt_root, "Room101_WCSouthCol", Vector3(-3.59, 1.40, 0.85), Vector3(2.78, 2.80, 0.14))
	_add_collider_box(_apt_root, "Room101_WCEastPierA", Vector3(-2.27, 1.40, 1.165), Vector3(0.14, 2.80, 0.77))
	_add_collider_box(_apt_root, "Room101_WCEastPierB", Vector3(-2.27, 1.40, 3.515), Vector3(0.14, 2.80, 1.73))
	_add_collider_box(_apt_root, "Room101_WCToiletCol", Vector3(-4.42, 0.45, 1.72), Vector3(0.76, 0.90, 0.72))

	_interior_lights.append(_add_omni_light(_apt_root, "Room101CeilingLight", Vector3(0.2, 2.82, -0.3), Color("#ffebd0"), 1.85, 10.0))
	_interior_lights.append(_add_omni_light(_apt_root, "Room101WCLight", Vector3(-3.3, 2.55, 2.1), Color("#e6f4ff"), 0.95, 4.8))
	_street_lights.append(_add_omni_light(_apt_root, "AptAPorchLight", Vector3(0.0, 2.65, 5.20), Color("#ffd899"), 1.35, 6.2))

	var apt_sign_lbl := _label3d("NHÀ TRỌ KHU A — PHÒNG 101\nTRỌ CỦA BẠN · ĐI THẲNG VÀO", 42, Color("#fef08a"), false)
	apt_sign_lbl.pixel_size = 0.0040
	apt_sign_lbl.outline_size = 10
	apt_sign_lbl.position = Vector3(0.0, 2.99, 4.86)
	_apt_root.add_child(apt_sign_lbl)

	var door_lbl := _label3d("PHÒNG 101 · [E] CHỌN CHỖ KÊ · [G] MỞ KIỆN · [F] DỜI ĐỒ", 20, Color("#7dd3fc"), false)
	door_lbl.pixel_size = 0.0032
	door_lbl.outline_size = 7
	door_lbl.position = Vector3(0.0, 2.52, 4.68)
	_apt_root.add_child(door_lbl)

	_add_floating_tag(_apt_root, "WC PHÒNG 101 [E]", Vector3(-3.30, 1.65, 2.00), Color("#fef08a"))

	seat_anchor = Node3D.new()
	seat_anchor.name = "Room101SeatAnchor"
	seat_anchor.position = Vector3(2.20, 0.04, -1.75)
	_apt_root.add_child(seat_anchor)

	# Fixed WC interactable
	interactables.append({
		"id": "apt_wc",
		"pos": APT_POS + Vector3(-3.30, 0.06, 2.00),
		"radius": 2.25,
		"prompt": "[E] Đi vệ sinh (Xả Buồn ỉa)",
		"interior_id": "",
	})

	_load_room101_layout()

func _cache_room101_shell_textures() -> void:
	if not _room101_shell_mesh or not _room101_shell_mesh.mesh:
		return
	var mesh := _room101_shell_mesh.mesh
	for s_idx in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s_idx)
		if mat is StandardMaterial3D:
			var sm := mat as StandardMaterial3D
			if sm.resource_name.contains("Floor") and sm.albedo_texture:
				_room101_orig_floor_tex = sm.albedo_texture
				break

func get_room101_theme() -> Dictionary:
	return {"wall": room101_wall_theme, "floor": room101_floor_theme}

func set_room101_theme(wall_key: String, floor_key: String, silent: bool = false) -> void:
	if wall_key != "" and ROOM101_WALL_THEMES.has(wall_key):
		room101_wall_theme = wall_key
	if floor_key != "" and ROOM101_FLOOR_THEMES.has(floor_key):
		room101_floor_theme = floor_key
	_apply_room101_theme_materials()
	_save_room101_layout()
	if not silent:
		_play_sfx("ui_open", -4.5, 1.15)
		if _tracked_player and is_instance_valid(_tracked_player):
			var wname: String = String(ROOM101_WALL_THEMES[room101_wall_theme].name)
			var fname: String = String(ROOM101_FLOOR_THEMES[room101_floor_theme].name)
			_tracked_player.toast_requested.emit("🎨 Phòng 101: Tường %s · %s" % [wname, fname], Color("#a78bfa"))

func _apply_room101_theme_materials() -> void:
	var wcfg: Dictionary = ROOM101_WALL_THEMES.get(room101_wall_theme, ROOM101_WALL_THEMES["cream"])
	var fcfg: Dictionary = ROOM101_FLOOR_THEMES.get(room101_floor_theme, ROOM101_FLOOR_THEMES["wood_warm"])

	var wall_mat := _mat(wcfg.wall, 0.80, 0.02)
	var dado_mat := _mat(wcfg.dado, 0.72, 0.03)
	var ceil_mat := _mat(wcfg.ceil, 0.85, 0.0)

	var floor_mat := StandardMaterial3D.new()
	floor_mat.roughness = float(fcfg.rough)
	floor_mat.metallic = float(fcfg.metal)
	if bool(fcfg.use_wood_tex):
		var wood_tex: Texture2D = _room101_orig_floor_tex
		if not wood_tex and ResourceLoader.exists(TEX_DIR + "wood_albedo.png"):
			wood_tex = load(TEX_DIR + "wood_albedo.png")
		if wood_tex:
			floor_mat.albedo_texture = wood_tex
			floor_mat.albedo_color = (fcfg.color as Color).lightened(0.28)
		else:
			floor_mat.albedo_color = fcfg.color
	else:
		floor_mat.albedo_color = fcfg.color

	if _room101_shell_mesh and is_instance_valid(_room101_shell_mesh) and _room101_shell_mesh.mesh:
		var mesh := _room101_shell_mesh.mesh
		for s_idx in mesh.get_surface_count():
			var base_mat := mesh.surface_get_material(s_idx)
			var mname := base_mat.resource_name if base_mat else ""
			if mname.contains("Room101Wall"):
				_room101_shell_mesh.set_surface_override_material(s_idx, wall_mat)
			elif mname.contains("Room101Dado"):
				_room101_shell_mesh.set_surface_override_material(s_idx, dado_mat)
			elif mname.contains("Room101Ceiling"):
				_room101_shell_mesh.set_surface_override_material(s_idx, ceil_mat)
			elif mname.contains("Room101Floor"):
				_room101_shell_mesh.set_surface_override_material(s_idx, floor_mat)
	elif _apt_root and is_instance_valid(_apt_root):
		# Fallback room meshes
		var fb_fl := _apt_root.find_child("FB_Floor", false, false)
		if fb_fl is MeshInstance3D:
			(fb_fl as MeshInstance3D).material_override = floor_mat
		for wn in ["FB_BackWall", "FB_LeftWall", "FB_RightWall", "FB_FrontL", "FB_FrontR", "FB_Lintel"]:
			var wm := _apt_root.find_child(wn, false, false)
			if wm is MeshInstance3D:
				(wm as MeshInstance3D).material_override = wall_mat

# ==============================================================================
# Customizable Room 101 Furniture Placement API
# ==============================================================================
func _load_room101_layout() -> void:
	var loaded := false
	if campaign_managed or FileAccess.file_exists(ROOM101_SAVE_PATH):
		var parsed: Variant = campaign_layout if campaign_managed else JSON.parse_string(FileAccess.get_file_as_string(ROOM101_SAVE_PATH))
		campaign_layout = {}
		var furn_list: Array = []
		if parsed is Dictionary:
			var pdict := parsed as Dictionary
			if pdict.get("furniture") is Array:
				furn_list = pdict.furniture
				loaded = true
			var th: Dictionary = pdict.theme if pdict.get("theme") is Dictionary else {}
			if th.has("wall") and ROOM101_WALL_THEMES.has(String(th.wall)):
				room101_wall_theme = String(th.wall)
			if th.has("floor") and ROOM101_FLOOR_THEMES.has(String(th.floor)):
				room101_floor_theme = String(th.floor)
		elif parsed is Array:
			furn_list = parsed as Array
			loaded = true

		for item in furn_list:
			if item is Dictionary:
				var fid: String = String(item.get("id", ""))
				var pos_arr: Array = item.pos if item.get("pos") is Array else []
				var rot_d: float = float(item.get("rot", 0.0))
				if pos_arr.size() >= 3 and FURN_CATALOG.has(fid):
					_spawn_room_furniture_item(fid, Vector3(float(pos_arr[0]), 0.04, float(pos_arr[2])), rot_d)

	if not loaded:
		# Neat starter Room 101 layout (leaving wide center clear for unboxing new ordered parcels!)
		_spawn_room_furniture_item("FurnBed", Vector3(-3.2, 0.04, -2.1), 0.0)
		_spawn_room_furniture_item("FurnDeskPC", Vector3(2.2, 0.04, -2.9), 0.0)
		_spawn_room_furniture_item("FurnFridge", Vector3(4.3, 0.04, 1.0), -90.0)
		_spawn_room_furniture_item("FurnRug", Vector3(0.0, 0.04, 0.3), 0.0)
		_spawn_room_furniture_item("FurnPlantPot", Vector3(4.2, 0.04, 3.6), 0.0)
		_save_room101_layout()

	_apply_room101_theme_materials()

func _save_room101_layout() -> void:
	if campaign_managed:
		return
	var f := FileAccess.open(ROOM101_SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(room_layout(), "\t"))
		f.close()


func room_layout() -> Dictionary:
	var arr: Array[Dictionary] = []
	for item in _placed_furniture:
		var node: Node3D = item.node
		if is_instance_valid(node):
			arr.append({
				"id": item.id,
				"pos": [snappedf(node.position.x, 0.01), 0.04, snappedf(node.position.z, 0.01)],
				"rot": snappedf(item.rot, 1.0),
			})
	if not _moving_furniture_backup.is_empty():
		var backup_pos: Vector3 = _moving_furniture_backup.pos
		arr.append({
			"id": _moving_furniture_backup.id,
			"pos": [backup_pos.x, backup_pos.y, backup_pos.z],
			"rot": _moving_furniture_backup.rot,
		})
	return {
		"theme": {
			"wall": room101_wall_theme,
			"floor": room101_floor_theme,
		},
		"furniture": arr,
	}


func _spawn_room_furniture_item(furn_id: String, local_pos: Vector3, rot_deg: float) -> Dictionary:
	if not _apt_root or not FURN_CATALOG.has(furn_id):
		return {}
	var meta: Dictionary = FURN_CATALOG[furn_id]
	var uid := _furn_uid_seq
	_furn_uid_seq += 1

	var holder := _build_furniture_visual(furn_id, local_pos, rot_deg)

	var col_body: StaticBody3D = null
	if not bool(meta.get("is_rug", false)):
		var csz: Vector3 = meta.col
		col_body = _add_collider_box(holder, "FurnCol", Vector3(0.0, csz.y * 0.5, 0.0), csz)

	var inter_dict: Dictionary = {}
	var iid: String = String(meta.get("interact_id", ""))
	if iid != "":
		var off: Vector3 = (meta.interact_off as Vector3).rotated(Vector3.UP, deg_to_rad(rot_deg))
		inter_dict = {
			"id": "furn:%d" % uid,
			"pos": APT_POS + local_pos + off,
			"radius": float(meta.get("radius", 2.25)),
			"prompt": String(meta.get("prompt", "")),
			"owner_node": holder,
			"interior_id": "",
		}
		interactables.append(inter_dict)
		if iid == "apt_pc" and seat_anchor:
			seat_anchor.position = local_pos + off
			seat_anchor.rotation_degrees.y = rot_deg

	var entry := {
		"uid": uid,
		"id": furn_id,
		"node": holder,
		"col": col_body,
		"rot": rot_deg,
		"interact": inter_dict,
	}
	_placed_furniture.append(entry)
	return entry

func _build_furniture_visual(furn_id: String, local_pos: Vector3, rot_deg: float) -> Node3D:
	var is_office_item := furn_id in ["FurnOfficeChair", "FurnWorkTable", "FurnFileCabinet"]
	if not is_office_item:
		var imported := _spawn_glb_object(GLB_FURNITURE, furn_id, _apt_root, local_pos, rot_deg)
		if imported:
			return imported

	var holder := Node3D.new()
	holder.name = furn_id
	holder.position = local_pos
	holder.rotation_degrees.y = rot_deg
	_apt_root.add_child(holder)
	var steel := _mat(Color("#343a44"), 0.40, 0.60)
	match furn_id:
		"FurnOfficeChair":
			var fabric := _mat(Color("#315357"), 0.93, 0.0)
			_box(holder, "Seat", Vector3(0.0, 0.48, 0.03), Vector3(0.54, 0.13, 0.53), fabric, false)
			_box(holder, "Back", Vector3(0.0, 0.81, -0.24), Vector3(0.55, 0.48, 0.10), fabric, false)
			_cyl(holder, "Lift", Vector3(0.0, 0.27, 0.0), 0.047, 0.38, steel)
			for side in [-1.0, 1.0]:
				_box(holder, "Arm", Vector3(side * 0.29, 0.64, 0.0), Vector3(0.085, 0.04, 0.34), steel, false)
				_box(holder, "ArmPost", Vector3(side * 0.29, 0.56, -0.09), Vector3(0.038, 0.15, 0.038), steel, false)
			for i in range(5):
				var angle := TAU * i / 5.0
				var direction := Vector3(sin(angle), 0.0, cos(angle))
				var spoke := _box(holder, "BaseSpoke", Vector3.UP * 0.09 + direction * 0.15, Vector3(0.055, 0.04, 0.30), steel, false)
				spoke.rotation.y = angle
				_cyl(holder, "Caster", Vector3.UP * 0.045 + direction * 0.29, 0.041, 0.073, steel)
		"FurnWorkTable":
			var oak := _mat(Color("#946447"), 0.77, 0.0)
			_box(holder, "OakTop", Vector3(0.0, 0.78, 0.0), Vector3(1.65, 0.065, 0.74), oak, false)
			for x in [-0.72, 0.72]:
				for z in [-0.30, 0.30]:
					_box(holder, "TableLeg", Vector3(x, 0.38, z), Vector3(0.06, 0.76, 0.06), steel, false)
				_box(holder, "SideCrossbar", Vector3(x, 0.16, 0.0), Vector3(0.058, 0.06, 0.63), steel, false)
			_box(holder, "CableTray", Vector3(0.0, 0.69, -0.26), Vector3(1.15, 0.075, 0.11), steel, false)
		"FurnFileCabinet":
			var paint := _mat(Color("#697a70"), 0.54, 0.28)
			_box(holder, "Cabinet", Vector3(0.0, 0.55, -0.025), Vector3(0.52, 1.04, 0.50), steel, false)
			for i in range(3):
				var y := 0.192 + i * 0.342
				_box(holder, "Drawer", Vector3(0.0, y, 0.234), Vector3(0.49, 0.32, 0.04), paint, false)
				_box(holder, "Pull", Vector3(0.0, y + 0.045, 0.269), Vector3(0.18, 0.030, 0.037), steel, false)
		_:
			var size: Vector3 = FURN_CATALOG[furn_id].col
			_box(holder, "FallbackMesh", Vector3.UP * size.y * 0.5, size, _mat(Color("#8c6b4f"), 0.7, 0.1), false)
	return holder

func _project_room_floor(ray_origin: Vector3, ray_dir: Vector3) -> Vector3:
	if ray_dir.y >= -0.02:
		return Vector3.INF
	var distance := (APT_POS.y + 0.04 - ray_origin.y) / ray_dir.y
	if distance < 0.35 or distance > 12.0:
		return Vector3.INF
	return ray_origin + ray_dir * distance - APT_POS

func _is_furniture_footprint_clear(local_pos: Vector3, furn_id: String, rot_deg: float, check_player: bool = true) -> bool:
	var props: Dictionary = FURN_CATALOG[furn_id]
	var size: Vector3 = props.col
	var center := Vector2(local_pos.x, local_pos.z)
	var half := Vector2(size.x, size.z) * 0.5
	var heading := Vector2.RIGHT.rotated(-deg_to_rad(rot_deg))
	var side := heading.orthogonal()
	var extents := heading.abs() * half.x + side.abs() * half.y
	var bounds := Rect2(center - extents, extents * 2.0)
	if not Rect2(-4.96, -4.36, 9.92, 8.72).encloses(bounds):
		return false
	for reserved in [ROOM_DOOR_AREA, ROOM_WC_AREA]:
		if _room_footprints_overlap(center, half, heading, reserved.get_center(), reserved.size * 0.5, Vector2.RIGHT):
			return false
	for entry in _placed_furniture:
		var furniture_props: Dictionary = FURN_CATALOG[entry.id]
		if props.is_rug != furniture_props.is_rug:
			continue
		var node: Node3D = entry.node
		if not is_instance_valid(node):
			continue
		var other_size: Vector3 = furniture_props.col
		var other_center := Vector2(node.position.x, node.position.z)
		var other_half := Vector2(other_size.x, other_size.z) * 0.5
		if _room_footprints_overlap(center, half, heading, other_center, other_half, Vector2.RIGHT.rotated(-deg_to_rad(entry.rot))):
			return false
	if check_player and not bool(props.is_rug) and is_instance_valid(_tracked_player):
		var player_local := _tracked_player.global_position - APT_POS
		var player_center := Vector2(player_local.x, player_local.z)
		if _room_footprints_overlap(center, half, heading, player_center, Vector2(0.38, 0.38), Vector2.RIGHT):
			return false
	return true

func _room_footprints_overlap(a: Vector2, a_half: Vector2, a_heading: Vector2, b: Vector2, b_half: Vector2, b_heading: Vector2) -> bool:
	var a_side := a_heading.orthogonal()
	var b_side := b_heading.orthogonal()
	for axis: Vector2 in [a_heading, a_side, b_heading, b_side]:
		var a_reach := absf(axis.dot(a_heading)) * a_half.x + absf(axis.dot(a_side)) * a_half.y
		var b_reach := absf(axis.dot(b_heading)) * b_half.x + absf(axis.dot(b_side)) * b_half.y
		if absf((b - a).dot(axis)) >= a_reach + b_reach:
			return false
	return true

func update_furniture_preview(ray_origin: Vector3, ray_dir: Vector3, furn_id: String, rot_deg: float) -> bool:
	var point := _project_room_floor(ray_origin, ray_dir)
	var player := _tracked_player as RigTestPlayer
	var left_room := is_instance_valid(player) and player.placement_mode and not is_inside_room101(player.global_position)
	if not _apt_root or not FURN_CATALOG.has(furn_id) or not point.is_finite() or left_room:
		_preview_valid = false
		if is_instance_valid(_furniture_preview_node):
			_furniture_preview_node.hide()
		return false
	point.y = 0.04
	var created := _furniture_preview_id != furn_id or not is_instance_valid(_furniture_preview_node)
	if created:
		_clear_preview_node_only()
		_furniture_preview_id = furn_id
		_furniture_preview_node = _build_furniture_visual(furn_id, point, rot_deg)
	var valid := _is_furniture_footprint_clear(point, furn_id, rot_deg)
	if created or not _furniture_preview_node.visible or valid != _preview_valid:
		var color := Color(0.25, 0.92, 0.55, 0.55) if valid else Color(0.96, 0.25, 0.25, 0.55)
		var preview_material := _mat(color, 0.7, 0.0, color, 0.65)
		preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tint_preview_recursive(_furniture_preview_node, preview_material)
	_preview_valid = valid
	_preview_local_pos = point
	_furniture_preview_node.position = point
	_furniture_preview_node.rotation_degrees.y = rot_deg
	_furniture_preview_node.show()
	return _preview_valid

func _tint_preview_recursive(n: Node, material: Material) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = material
	for ch in n.get_children():
		_tint_preview_recursive(ch, material)

func _clear_preview_node_only() -> void:
	_furniture_preview_id = ""
	_preview_valid = false
	if _furniture_preview_node and is_instance_valid(_furniture_preview_node):
		_furniture_preview_node.queue_free()
	_furniture_preview_node = null

func clear_furniture_preview() -> void:
	_clear_preview_node_only()
	# If player canceled while repositioning an existing piece with [F], restore it cleanly!
	if not _moving_furniture_backup.is_empty():
		var bk := _moving_furniture_backup
		_moving_furniture_backup = {}
		_spawn_room_furniture_item(String(bk.id), bk.pos as Vector3, float(bk.rot))
		_save_room101_layout()

func confirm_furniture_place(furn_id: String, rot_deg: float, unpacking: bool = false) -> bool:
	var player := _tracked_player as RigTestPlayer
	if is_instance_valid(player) and player.placement_mode and not is_inside_room101(player.global_position):
		return false
	if _furniture_preview_id != furn_id or not _preview_valid or not _is_furniture_footprint_clear(_preview_local_pos, furn_id, rot_deg):
		return false
	if not _place_room_furniture(furn_id, _preview_local_pos, rot_deg, unpacking):
		return false
	_clear_preview_node_only()
	return true

func _find_aimed_furniture_index(ray_origin: Vector3, ray_dir: Vector3) -> int:
	var dir_n := ray_dir.normalized()
	var best_idx := -1
	var best_score := 1.55

	# Check both ray proximity to furniture bounding center AND floor hit proximity
	var has_floor_hit := false
	var floor_local := Vector3.ZERO
	if absf(dir_n.y) >= 0.02:
		var t_fl := (APT_POS.y + 0.04 - ray_origin.y) / dir_n.y
		if t_fl > 0.35 and t_fl < 12.0:
			has_floor_hit = true
			floor_local = (ray_origin + dir_n * t_fl) - APT_POS

	for i in _placed_furniture.size():
		var entry: Dictionary = _placed_furniture[i]
		var node: Node3D = entry.node
		if not is_instance_valid(node):
			continue
		var meta: Dictionary = FURN_CATALOG.get(String(entry.id), {})
		var h: float = float((meta.get("col", Vector3.ONE) as Vector3).y)
		var center_w := APT_POS + node.position + Vector3(0.0, h * 0.45, 0.0)
		var to_c := center_w - ray_origin
		var proj := to_c.dot(dir_n)
		if proj > 0.35 and proj < 9.0:
			var perp := (to_c - dir_n * proj).length()
			if perp < 0.95 and perp < best_score:
				best_score = perp
				best_idx = i
		if has_floor_hit:
			var df := Vector2(node.position.x - floor_local.x, node.position.z - floor_local.z).length()
			if df < 1.35 and df < best_score:
				best_score = df
				best_idx = i
	return best_idx

func pickup_aimed_furniture(ray_origin: Vector3, ray_dir: Vector3, player: RigTestPlayer = null) -> bool:
	var p := player if player else (_tracked_player as RigTestPlayer)
	if p and is_instance_valid(p) and not is_inside_room101(p.global_position):
		return false
	var picked := pickup_aimed_furniture_for_move(ray_origin, ray_dir)
	if picked.is_empty():
		return false
	if p and is_instance_valid(p):
		if p.has_method("start_furniture_placement"):
			p.call("start_furniture_placement", String(picked.id))
			p.set("pending_furniture_rot", float(picked.rot))
		var fname: String = String(FURN_CATALOG[String(picked.id)].name)
		p.toast_requested.emit("🛠️ Di chuyển %s — [R] Xoay | [Chuột trái] Đặt | [Chuột phải] Huỷ" % fname, Color("#38bdf8"))
	return true

func pickup_aimed_furniture_for_move(ray_origin: Vector3, ray_dir: Vector3) -> Dictionary:
	var idx := _find_aimed_furniture_index(ray_origin, ray_dir)
	if idx < 0:
		return {}
	var removed: Dictionary = _placed_furniture[idx]
	var rnode: Node3D = removed.node
	var backup := {
		"id": String(removed.id),
		"pos": rnode.position if is_instance_valid(rnode) else Vector3(0.0, 0.04, 0.0),
		"rot": float(removed.rot),
	}
	var rinter: Dictionary = removed.interact
	if not rinter.is_empty():
		interactables.erase(rinter)
	if is_instance_valid(rnode):
		rnode.queue_free()
	_placed_furniture.remove_at(idx)
	_moving_furniture_backup = backup
	_play_sfx("ui_open", -4.5, 1.05)
	return backup

func buy_and_place_furniture(furn_id: String, price: int, player: RigTestPlayer) -> bool:
	if not FURN_CATALOG.has(furn_id):
		return false
	var fname: String = String(FURN_CATALOG[furn_id].name)
	return order_online_item("furniture", furn_id, price, fname)

# ==============================================================================
# 4. NW Sidewalk Services — Bưu Cục / Shipping Drop-off Pallet & Trash Zone
# ==============================================================================
# Counters share a set of bottom-centred, textured meshes. The existing body is
# the sole collision authority, independent of drawers, feet and countertop props.
func _fixture(parent: Node3D, key: String, base: Vector3, size: Vector3, yaw := 0.0) -> Node3D:
	return _spawn_glb_object("res://game/assets/counters/shop_kit.glb", key, parent, base, yaw, size)


func _counter(parent: Node3D, key: String, center: Vector3, size: Vector3,
		model: String, sections := 1, yaw := 0.0) -> void:
	var body := _add_collider_box(parent, key + "_Body", center, size)
	var span := size.x if yaw == 0.0 else size.z
	var depth := size.z if yaw == 0.0 else size.x
	var width := span / sections
	for i in sections:
		var offset := Vector3((i + 0.5) * width - span * 0.5, -size.y * 0.5, 0.0)
		_fixture(body, model, offset.rotated(Vector3.UP, deg_to_rad(yaw)),
			Vector3(width - 0.005, size.y, depth), yaw)


func _build_nw_services() -> void:
	var ship_pos := Vector3(-7.8, SIDEWALK_Y, -8.8)
	var ship_node := _spawn_glb_object(GLB_PROPS, "ShippingStation", self, ship_pos, 0.0)
	if not ship_node:
		_box(self, "ShippingFallback", ship_pos + Vector3(0, 1.2, 0), Vector3(3.4, 2.4, 2.0), _mat(Color("#2d5a7b"), 0.6, 0.2), false)
	# Back kiosk collider stays behind Z = -8.95 so the front Bưu Cục Pickup Pallet at (-7.6, 0.42, -8.5) is 100% collision-clear!
	_add_collider_box(self, "ShippingStationBackCol", Vector3(-7.8, SIDEWALK_Y + 1.3, -9.45), Vector3(3.6, 2.6, 0.90))

	# Dedicated wooden Bưu Cục Pickup Pallet right at (-7.6, SIDEWALK_Y, -8.45)
	var pallet_wood := _textured_mat("res://game/assets/district_a/street_props_tex_prop_wood.png",
		Color("#9e7346"), 0.78, 0.02, Vector3.ONE)
	var pallet_trim := _mat(Color("#facc15"), 0.50, 0.05, Color("#eab308"), 0.22)
	var pallet := _add_collider_box(self, "BuuCucPalletBase_Body", Vector3(-7.6, SIDEWALK_Y + 0.14, -8.45),
		Vector3(2.40, 0.28, 1.05))
	for x in [-1.10, 0, 1.10]:
		_box(pallet, "PalletRunner", Vector3(x, -0.027, 0), Vector3(0.17, 0.225, 1.04), pallet_wood, false)
	for i in 7:
		_box(pallet, "PalletBoard", Vector3(0, 0.1125, (i - 3) * 0.15),
			Vector3(2.40, 0.055, 0.137), pallet_wood, false)
	_box(self, "BuuCucPalletStripe", Vector3(-7.6, SIDEWALK_Y + 0.285, -7.94), Vector3(2.42, 0.02, 0.06), pallet_trim, false)

	_dressing.services(self, ship_pos, true)
	interactables.append({
		"id": "post_pickup",
		"pos": Vector3(BUU_CUC_PALLET_POS.x, SIDEWALK_Y, BUU_CUC_PALLET_POS.z + 0.92),
		"radius": 2.0,
		"prompt": "[E] Kiểm tra hàng chờ nhận",
		"interior_id": "",
	})
	interactables.append({
		"id": "shipping_station",
		"pos": ship_pos + Vector3(-1.55, 0.0, 1.85),
		"radius": 1.95,
		"prompt": tr("POST_PROMPT"),
		"interior_id": "",
	})

	var trash_pos := TRASH_BIN_POS
	var trash_node := _spawn_glb_object(GLB_PROPS, "TrashZone", self, trash_pos, 0.0)
	if not trash_node:
		_box(self, "TrashFallback", trash_pos + Vector3(0, 0.7, 0), Vector3(3.0, 1.4, 1.4), _mat(Color("#2e6645"), 0.7, 0.2), false)
	_add_collider_box(self, "TrashZoneCol", trash_pos + Vector3(0.0, 0.75, 0.0), Vector3(3.1, 1.5, 1.45))
	var sign_post_mat := _mat(Color("#2b333f"), 0.45, 0.72)
	_cyl(self, "TrashSignPostL", trash_pos + Vector3(-1.45, 1.0, -0.52), 0.04, 2.0, sign_post_mat, false)
	_cyl(self, "TrashSignPostR", trash_pos + Vector3(1.45, 1.0, -0.52), 0.04, 2.0, sign_post_mat, false)
	_add_glowing_sign(
		self,
		"KHU THÙNG RÁC — DỌN VỆ SINH",
		trash_pos + Vector3(0.0, 1.98, -0.46),
		Vector2(3.2, 0.50),
		Color("#13261d"),
		Color("#4ade80"),
		22,
		0.0
	)
	interactables.append({
		"id": "trash_zone",
		"pos": trash_pos + Vector3(0.0, 0.0, 1.65),
		"radius": 2.5,
		"prompt": "[E] Thùng rác chung cư",
		"interior_id": "",
	})

	_spawn_glb_object(GLB_PROPS, "TrashZone", self, Vector3(24.5, SIDEWALK_Y, 10.5), 180.0, Vector3(0.82, 0.82, 0.82))
	_add_collider_box(self, "ExtraTrashCol", Vector3(24.5, SIDEWALK_Y + 0.6, 10.5), Vector3(2.4, 1.2, 1.2))

# ==============================================================================
# 5. NE Block — Phố Cửa Hàng (Mina Noodles Mart + Margin Brew Café)
# ==============================================================================
func _build_ne_commercial_block() -> void:
	var mart_pos := Vector3(13.5, SIDEWALK_Y, -14.0)
	var mart_node := _spawn_glb_object(GLB_SHOPS, "ShopMinaMart", self, mart_pos, 0.0)
	if not mart_node:
		_box(self, "MinaMartFallback", mart_pos + Vector3(0, 3.0, 0), Vector3(11.4, 6.0, 8.4), _mat(Color("#2e7d52"), 0.7, 0.1), false)
	_add_collider_box(self, "ShopMinaMartCol", mart_pos + Vector3(0.0, 3.1, 0.0), Vector3(11.6, 6.2, 8.6))
	StreetFronts.new().market(self, mart_node, mart_pos)
	_terrace("MinaFlats", self, mart_pos, 0)
	_terrace("EastService", self, mart_pos, 0)
	_dressing.facade(self, mart_node, "MinaCanopy", Color("#ffe0a3"), 4.3)
	_shopfront_sign("mina_market", mart_pos + Vector3(0, 4.66, 4.80), 7.9, 0.0)
	_add_floating_tag(self, "SHOP_MINA_ENTER", Vector3(11.6, SIDEWALK_Y + 2.45, -9.35), Color("#6ee7b7"))
	interactables.append({
		"id": "enter_shop:mina_mart",
		"pos": Vector3(11.6, SIDEWALK_Y, -9.15),
		"radius": 2.4,
		"prompt": "SHOP_MINA_ENTER",
		"interior_id": "",
	})

	# Outdoor Mina Checkout Stand (holds physical pickupable 3D Scanner at (13.8, 1.15, -8.2))
	var counter_pos := Vector3(14.8, SIDEWALK_Y, -8.3)
	_counter(self, "MinaCheckoutCounter", counter_pos + Vector3(0, 0.43, 0), Vector3(2.8, 0.86, 0.76), "Fluted")
	_box(self, "MinaCheckoutTop", counter_pos + Vector3(0, 0.88, 0), Vector3(2.90, 0.05, 0.84),
		_mat(Color("#dfceaa"), 0.4, 0.05), false)
	_fixture(self, "Register", counter_pos + Vector3(-0.37, 0.905, 0), Vector3(0.42, 0.44, 0.44), -12)
	var cup_disp := RigTestArena.create_prop_mesh("mug")
	cup_disp.position = counter_pos + Vector3(0.25, 0.91, 0.0)
	add_child(cup_disp)
	_fixture(self, "Groceries", counter_pos + Vector3(0.9, 0.905, 0), Vector3(0.68, 0.31, 0.15), -7)

	interactables.append({
		"id": "mina_mart",
		"pos": counter_pos + Vector3(0.55, 0.0, 1.35),
		"radius": 2.2,
		"prompt": "SHOP_QUICK_BUY",
		"interior_id": "",
	})

	var cafe_pos := Vector3(26.0, SIDEWALK_Y, -14.0)
	var cafe_node := _spawn_glb_object(GLB_SHOPS, "ShopCoffee", self, cafe_pos, 0.0)
	if not cafe_node:
		_box(self, "CoffeeFallback", cafe_pos + Vector3(0, 2.8, 0), Vector3(8.0, 5.6, 7.6), _mat(Color("#5c3d2e"), 0.75, 0.1), false)
	_add_collider_box(self, "ShopCoffeeCol", cafe_pos + Vector3(0.0, 2.8, 0.0), Vector3(8.2, 5.6, 7.6))
	_terrace("RoasteryFlat", self, cafe_pos, 0)
	_dressing.facade(self, cafe_node, "BrewCanopy", Color("#ffd39b"), 3.8)
	_shopfront_sign("margin_brew", cafe_pos + Vector3(0, 4.23, 4.08), 6.2, 0.0)
	_add_floating_tag(self, "SHOP_CAFE_ENTER", cafe_pos + Vector3(0.0, 2.45, 4.45), Color("#fde68a"))
	interactables.append({
		"id": "enter_shop:coffee",
		"pos": cafe_pos + Vector3(0.0, 0.0, 4.75),
		"radius": 2.6,
		"prompt": "SHOP_CAFE_ENTER",
		"interior_id": "",
	})

	_spawn_glb_object(GLB_PROPS, "BistroTableSet", self, Vector3(23.5, SIDEWALK_Y, -7.2), 18.0)
	_add_collider_box(self, "CafeBistroCol1", Vector3(23.5, SIDEWALK_Y + 0.38, -7.2), Vector3(0.95, 0.76, 0.95))
	_spawn_glb_object(GLB_PROPS, "BistroTableSet", self, Vector3(28.5, SIDEWALK_Y, -7.2), -24.0)
	_add_collider_box(self, "CafeBistroCol2", Vector3(28.5, SIDEWALK_Y + 0.38, -7.2), Vector3(0.95, 0.76, 0.95))

# ==============================================================================
# 6. SW Block — Phố Ẩm Thực & Tiện Lợi (Quán Phở + Tech 24/7)
# ==============================================================================
func _build_sw_food_and_tech_block() -> void:
	var diner_pos := Vector3(-13.5, SIDEWALK_Y, 14.0)
	var diner_node := _spawn_glb_object(GLB_SHOPS, "ShopDiner", self, diner_pos, 180.0)
	if not diner_node:
		_box(self, "DinerFallback", diner_pos + Vector3(0, 2.8, 0), Vector3(10.2, 5.6, 8.0), _mat(Color("#c94336"), 0.7, 0.1), false)
	_add_collider_box(self, "ShopDinerCol", diner_pos + Vector3(0.0, 2.9, 0.0), Vector3(10.4, 5.8, 8.2))
	_terrace("RitaFlat", self, diner_pos, 180)
	_terrace("WestService", self, diner_pos, 180)
	_dressing.facade(self, diner_node, "RitaCanopy", Color("#ffcc83"), 4.1)
	_shopfront_sign("ritas_diner", diner_pos + Vector3(0, 4.58, -4.39), 7.6, 180.0)
	_add_floating_tag(self, "SHOP_RITA_ENTER", diner_pos + Vector3(0.0, 2.45, -4.65), Color("#fbbf24"))
	interactables.append({
		"id": "enter_shop:diner",
		"pos": diner_pos + Vector3(0.0, 0.0, -4.95),
		"radius": 2.7,
		"prompt": "SHOP_RITA_ENTER",
		"interior_id": "",
	})

	_spawn_glb_object(GLB_PROPS, "BistroTableSet", self, Vector3(-10.2, SIDEWALK_Y, 7.2), 155.0)
	_add_collider_box(self, "DinerBistroCol1", Vector3(-10.2, SIDEWALK_Y + 0.5, 7.2), Vector3(1.4, 1.0, 1.4))
	_spawn_glb_object(GLB_PROPS, "BistroTableSet", self, Vector3(-16.8, SIDEWALK_Y, 7.2), 205.0)
	_add_collider_box(self, "DinerBistroCol2", Vector3(-16.8, SIDEWALK_Y + 0.5, 7.2), Vector3(1.4, 1.0, 1.4))

	var tech_pos := Vector3(-26.0, SIDEWALK_Y, 14.0)
	var tech_node := _spawn_glb_object(GLB_SHOPS, "ShopTech247", self, tech_pos, 180.0)
	if not tech_node:
		_box(self, "TechFallback", tech_pos + Vector3(0, 2.8, 0), Vector3(8.4, 5.6, 7.6), _mat(Color("#22497a"), 0.65, 0.2), false)
	_add_collider_box(self, "ShopTech247Col", tech_pos + Vector3(0.0, 2.8, 0.0), Vector3(8.6, 5.6, 7.6))
	_terrace("TechFlats", self, tech_pos, 180)
	_dressing.facade(self, tech_node, "TechCanopy", Color("#89ceff"), 3.8)
	_shopfront_sign("tech247", tech_pos + Vector3(0, 3.75, -4.88), 6.0, 180.0)
	_add_floating_tag(self, "SHOP_TECH_ENTER", tech_pos + Vector3(0.0, 2.45, -4.45), Color("#38bdf8"))
	interactables.append({
		"id": "enter_shop:tech247",
		"pos": tech_pos + Vector3(0.0, 0.0, -4.75),
		"radius": 2.6,
		"prompt": "SHOP_TECH_ENTER",
		"interior_id": "",
	})

	var vend_pos := Vector3(-21.2, SIDEWALK_Y, 10.1)
	_spawn_glb_object(GLB_PROPS, "VendingMachine", self, vend_pos, 180.0)
	_add_collider_box(self, "VendingCol", vend_pos + Vector3(0.0, 1.0, 0.0), Vector3(1.2, 2.05, 0.95))
	interactables.append({
		"id": "vending_machine",
		"pos": vend_pos + Vector3(0.0, 0.0, -1.35),
		"radius": 2.2,
		"prompt": "[E] Mua nước lon máy bán tự động (-$3, +32 Khát)",
		"interior_id": "",
	})

# ==============================================================================
# 7. SE Block — Kho hàng và quầy việc Big Al
# ==============================================================================
func _build_se_warehouse_and_jobs() -> void:
	var ware_pos := Vector3(15.0, SIDEWALK_Y, 15.0)
	var ware_node := _spawn_glb_object(GLB_SHOPS, "ShopWarehouse", self, ware_pos, 180.0)
	if not ware_node:
		_box(self, "WarehouseFallback", ware_pos + Vector3(0, 3.2, 0), Vector3(11.6, 6.4, 8.4), _mat(Color("#4c5b6e"), 0.65, 0.35), false)
	_add_collider_box(self, "ShopWarehouseCol", ware_pos + Vector3(0.0, 3.3, 0.0), Vector3(11.8, 6.6, 8.6))
	StreetFronts.new().warehouse(self, ware_node, ware_pos)
	_dressing.services(self, ware_pos, false)
	interactables.append({
		"id": "warehouse_job",
		"pos": ware_pos + Vector3(0.0, 0.0, -5.6),
		"radius": 2.8,
		"prompt": "[E] Bốc xếp kiện hàng kho (+$22)",
		"interior_id": "",
	})

	_build_work_desk()
	street_shift = StreetShift.new()
	street_shift.name = "StreetCleaningShift"
	add_child(street_shift)
	street_shift.sound_requested.connect(_play_sfx)
	interactables.append({
		"id": "street_shift", "pos": STREET_SHIFT_POINT,
		"radius": 2.15, "prompt": "[E] Xem ca quét phố", "interior_id": "",
	})


func _build_work_desk() -> void:
	var booth := Node3D.new()
	booth.name = "BigAlWorkDesk"
	booth.position = STREET_SHIFT_POINT + Vector3(0.0, 0.0, 1.25)
	booth.rotation_degrees.y = 180.0
	add_child(booth)
	var teal := _mat(Color("#155452"), 0.78, 0.0)
	var pine := _mat(Color("#b8824f"), 0.84, 0.0)
	var cream := _mat(Color("#d6b481"), 0.80, 0.0)
	_counter(booth, "FrontCounter", Vector3(0, 0.46, 0.43), Vector3(2.0, 0.92, 0.48), "ServiceDesk")
	_box(booth, "CounterTop", Vector3(0, 0.96, 0.47), Vector3(2.2, 0.10, 0.65), pine, false)
	_box(booth, "BackWall", Vector3(0, 1.12, -0.66), Vector3(2.10, 2.24, 0.10), teal, true)
	for x in [-0.98, 0.98]:
		_box(booth, "Post", Vector3(x, 1.12, 0.40), Vector3(0.12, 2.24, 0.12), pine, false)
	_box(booth, "Canopy", Vector3(0, 2.24, -0.06), Vector3(2.38, 0.12, 1.74), cream, false)
	_fixture(booth, "Clipboard", Vector3(-0.43, 1.01, 0.48), Vector3(0.28, 0.048, 0.39), 12)
	_fixture(booth, "Stationery", Vector3(0.35, 1.01, 0.44), Vector3(0.19, 0.26, 0.11))
	_fixture(booth, "Shelf", Vector3(-0.27, 0.0, -0.42), Vector3(1.39, 1.78, 0.38))
	_add_glowing_sign(booth, "BIG AL  /  WORK DESK", Vector3(0, 1.97, 0.52), Vector2(2.13, 0.31), Color("#274642"), Color("#ffe0a1"), 17, 0.0)
	_add_omni_light(booth, "DeskLamp", Vector3(0, 1.82, 0.32), Color("#ffd49a"), 1.4, 3.0)


func work_destination(id: String) -> Vector3:
	for entry: Dictionary in interactables:
		if entry.id == id:
			return entry.pos
	return STREET_SHIFT_POINT

func sweep_street_at(head_pos: Vector3, player: RigTestPlayer) -> void:
	if street_shift and active_interior_id.is_empty():
		street_shift.sweep_at(head_pos, player)

# ==============================================================================
# 8. Living Urban Details: Trees, Parked Cars, Streetlamps, Traffic Lights
# ==============================================================================
func _build_urban_street_details() -> void:
	var tree_placements := [
		["TreeUrbanOak", Vector3(-18.6, SIDEWALK_Y, -5.6), 15.0],
		["TreeUrbanAutumn", Vector3(-25.8, SIDEWALK_Y, -6.2), 70.0],
		["TreeUrbanOak", Vector3(-6.2, SIDEWALK_Y, -16.5), -35.0],
		["TreeUrbanAutumn", Vector3(-6.2, SIDEWALK_Y, -24.0), 110.0],
		["TreeUrbanOak", Vector3(6.2, SIDEWALK_Y, -6.2), 25.0],
		["TreeUrbanAutumn", Vector3(19.8, SIDEWALK_Y, -5.8), 140.0],
		["TreeUrbanOak", Vector3(31.8, SIDEWALK_Y, -6.2), -50.0],
		["TreeUrbanOak", Vector3(6.2, SIDEWALK_Y, -19.5), 40.0],
		["TreeUrbanAutumn", Vector3(-6.6, SIDEWALK_Y, 6.0), 85.0],
		["TreeUrbanOak", Vector3(-19.6, SIDEWALK_Y, 6.0), -15.0],
		["TreeUrbanAutumn", Vector3(-31.5, SIDEWALK_Y, 6.2), 160.0],
		["TreeUrbanOak", Vector3(-6.2, SIDEWALK_Y, 19.5), -90.0],
		["TreeUrbanOak", Vector3(17.5, SIDEWALK_Y, 6.0), 30.0],
		["TreeUrbanAutumn", Vector3(28.5, SIDEWALK_Y, 6.2), 125.0],
		["TreeUrbanOak", Vector3(6.2, SIDEWALK_Y, 19.5), 60.0],
	]
	for i in tree_placements.size():
		var td: Array = tree_placements[i]
		var tname: String = td[0]
		var tpos: Vector3 = td[1]
		var trot: float = td[2]
		_spawn_glb_object(GLB_TREES, tname, self, tpos, trot)
		_add_collider_box(self, "TreeCol_%d" % i, tpos + Vector3(0.0, 1.1, 0.0), Vector3(1.56, 2.2, 1.56))

	var bush_spots := [
		Vector3(-10.2, SIDEWALK_Y, -9.2),
		Vector3(-17.8, SIDEWALK_Y, -9.2),
		Vector3(9.0, SIDEWALK_Y, -9.2),
		Vector3(19.8, SIDEWALK_Y, -9.2),
		Vector3(-8.4, SIDEWALK_Y, 9.2),
		Vector3(-23.2, SIDEWALK_Y, 9.2),
		Vector3(9.2, SIDEWALK_Y, 11.2),
		Vector3(21.8, SIDEWALK_Y, 11.2),
	]
	for i in bush_spots.size():
		var bp: Vector3 = bush_spots[i]
		_spawn_glb_object(GLB_TREES, "StreetPlanterBush", self, bp, 0.0 if bp.z < 0.0 else 180.0)
		_add_collider_box(self, "BushCol_%d" % i, bp + Vector3(0.0, 0.45, 0.0), Vector3(1.2, 0.9, 0.85))

	# Curb-parked vehicles tucked neatly at ±3.42 so moving traffic lanes at ±1.45 stay 100% clear!
	var vehicle_placements := [
		["ParkWagon", Vector3(-16.2, 0.0, -3.42), -90.0, Vector3(4.4, 1.5, 2.05)],
		["ParkHatch", Vector3(16.8, 0.0, -3.42), -90.0, Vector3(4.3, 1.5, 2.05)],
		["VanDelivery", Vector3(-3.70, 0.0, -16.5), 180.0, Vector3(2.38, 2.55, 5.2)],
		["CarSedanBlue", Vector3(-17.5, 0.0, 3.42), 90.0, Vector3(4.4, 1.5, 2.05)],
		["ScooterDelivery", Vector3(-5.8, SIDEWALK_Y, -7.8), 160.0, Vector3(0.95, 1.28, 1.95)],
		["ScooterDelivery", Vector3(-8.4, SIDEWALK_Y, 8.6), -25.0, Vector3(0.95, 1.28, 1.95)],
	]
	for i in vehicle_placements.size():
		var vd: Array = vehicle_placements[i]
		var vname: String = vd[0]
		var vpos: Vector3 = vd[1]
		var vrot: float = float(vd[2]) + vehicle_yaw_offset_deg
		var vcol: Vector3 = vd[3]
		_fleet_model(vname, self, vpos, vrot)
		_add_collider_box(self, "VehCol_%d" % i, vpos + Vector3(0.0, vcol.y * 0.5, 0.0), vcol)

	var lamp_placements := [
		[Vector3(-10.5, SIDEWALK_Y, -5.0), 0.0, true],
		[Vector3(-22.5, SIDEWALK_Y, -5.0), 0.0, true],
		[Vector3(11.5, SIDEWALK_Y, -5.0), 0.0, true],
		[Vector3(24.0, SIDEWALK_Y, -5.0), 0.0, true],
		[Vector3(-11.5, SIDEWALK_Y, 5.0), 180.0, true],
		[Vector3(-24.0, SIDEWALK_Y, 5.0), 180.0, false],
		[Vector3(12.5, SIDEWALK_Y, 5.0), 180.0, true],
		[Vector3(24.0, SIDEWALK_Y, 5.0), 180.0, false],
		[Vector3(-5.0, SIDEWALK_Y, -13.5), 90.0, true],
		[Vector3(5.0, SIDEWALK_Y, -13.5), -90.0, false],
		[Vector3(-5.0, SIDEWALK_Y, 13.5), 90.0, false],
		[Vector3(5.0, SIDEWALK_Y, 13.5), -90.0, true],
	]
	for i in lamp_placements.size():
		var ld: Array = lamp_placements[i]
		var lp: Vector3 = ld[0]
		var lrot: float = ld[1]
		var add_light: bool = ld[2]
		_spawn_glb_object(GLB_PROPS, "StreetLampModern", self, lp, lrot)
		_add_collider_box(self, "LampCol_%d" % i, lp + Vector3(0.0, 1.5, 0.0), Vector3(0.36, 3.0, 0.36))
		if add_light:
			var arm_off := Vector3(0.0, 4.55, 1.24).rotated(Vector3.UP, deg_to_rad(lrot))
			_street_lights.append(_add_omni_light(self, "StreetLampLight_%d" % i, lp + arm_off, Color("#ffd99e"), 0.85, 13.5))

	var benches := [
		[Vector3(-15.8, SIDEWALK_Y, -5.6), 0.0],
		[Vector3(16.6, SIDEWALK_Y, -5.6), 0.0],
		[Vector3(-13.8, SIDEWALK_Y, 5.6), 180.0],
		[Vector3(14.5, SIDEWALK_Y, 5.6), 180.0],
	]
	for i in benches.size():
		var bd: Array = benches[i]
		var bp: Vector3 = bd[0]
		_spawn_glb_object(GLB_PROPS, "ParkBench", self, bp, float(bd[1]))
		_add_collider_box(self, "BenchCol_%d" % i, bp + Vector3(0.0, 0.45, 0.0), Vector3(1.8, 0.9, 0.72))

	var hydrants := [
		Vector3(-5.3, SIDEWALK_Y, -10.8),
		Vector3(5.3, SIDEWALK_Y, -9.8),
		Vector3(-5.3, SIDEWALK_Y, 10.6),
		Vector3(5.3, SIDEWALK_Y, 10.6),
	]
	for i in hydrants.size():
		_spawn_glb_object(GLB_PROPS, "FireHydrant", self, hydrants[i], 0.0)

	_spawn_glb_object(GLB_PROPS, "ACUnitWall", self, APT_POS + Vector3(5.25, 2.2, -1.5), 90.0)
	_spawn_glb_object(GLB_PROPS, "ACUnitWall", self, Vector3(19.3, SIDEWALK_Y + 2.5, -14.0), 90.0)
	_spawn_glb_object(GLB_PROPS, "ACUnitWall", self, Vector3(-18.8, SIDEWALK_Y + 2.4, 14.0), -90.0)

# ==============================================================================
# 8B. Live Continuously Moving Urban Traffic (7.5 m/s, Zero Deadlock, Headlights!)
# ==============================================================================
func _fleet_model(model: String, parent: Node3D, pos := Vector3.ZERO, yaw := 0.0) -> Node3D:
	var visual := _spawn_glb_object(GLB_FLEET, model, parent, pos, yaw)
	if visual:
		if not _fleet_paint.shader:
			_fleet_paint.shader = preload("res://game/assets/district_a/bay_fleet.gdshader")
			_parked_paint.shader = _fleet_paint.shader
			_parked_paint.set_shader_parameter("parked", true)
		var parked := parent == self and model != "RentalMotorbike"
		if parked and model == "ScooterDelivery":
			var rider := visual.find_child("Courier", true, false) as Node3D
			if rider:
				rider.hide()
		for part in visual.find_children("*", "MeshInstance3D", true, false):
			part.material_override = _parked_paint if parked else _fleet_paint
	return visual


func _build_live_traffic() -> void:
	_traffic = Traffic.new()
	_traffic.name = "AvenueTraffic"
	add_child(_traffic)
	_traffic.setup(_fleet_model, vehicle_yaw_offset_deg, SIDEWALK_Y)

func _update_traffic(delta: float) -> void:
	if _traffic:
		var outside := active_interior_id.is_empty()
		if _tracked_player is RigTestPlayer:
			outside = outside and not is_inside_room101(_tracked_player.global_position)
			if _tracked_player.is_riding_bike and is_instance_valid(rental_bike_node):
				var forward := -rental_bike_node.global_basis.z
				Traffic.roll_wheels(_rental_axles, _tracked_player.get_position_delta().dot(forward))
		_traffic.advance(delta, _tracked_player, rental_bike_node, outside)

func _build_ambient_animals() -> void:
	_animals = AmbientAnimals.new()
	_animals.name = "BayAnimals"
	add_child(_animals)
	_animals.setup(SIDEWALK_Y)

# ==============================================================================
# 8C. Drivable Rental Motorbike Station ("TRẠM XE MÁY THUÊ — KHU A")
# ==============================================================================
func _build_rental_motorbike() -> void:
	var bike_pos := _rental_bike_spawn
	rental_bike_node = _fleet_model("RentalMotorbike", self, bike_pos, 180.0)
	if rental_bike_node:
		_rental_axles = Traffic.find_axles(rental_bike_node, "RentalMotorbike")
	else:
		rental_bike_node = _spawn_glb_object(GLB_RENTAL_BIKE, "RentalMotorbike", self, bike_pos, 180.0)
	if not rental_bike_node:
		rental_bike_node = _spawn_glb_object(GLB_VEHICLES, "ScooterDelivery", self, bike_pos, 180.0)
	if not rental_bike_node:
		rental_bike_node = Node3D.new()
		rental_bike_node.name = "RentalMotorbike"
		rental_bike_node.position = bike_pos
		rental_bike_node.rotation_degrees.y = 180.0
		add_child(rental_bike_node)
		_box(rental_bike_node, "BikeFallback", Vector3(0, 0.55, 0), Vector3(0.7, 1.0, 1.9), _mat(Color("#10b981"), 0.35, 0.6), false)

	var sign_pos := Vector3(-5.25, SIDEWALK_Y, -7.8)
	var post_m := _mat(Color("#1e293b"), 0.45, 0.72)
	_cyl(self, "RentalSignPost", sign_pos + Vector3(0.0, 0.95, 0.0), 0.04, 1.9, post_m, false)
	_add_glowing_sign(
		self,
		"TRẠM XE MÁY THUÊ — KHU A\n$1 / 18m · Bấm [E] để lái",
		sign_pos + Vector3(0.0, 2.02, 0.0),
		Vector2(2.6, 0.68),
		Color("#062e24"),
		Color("#6ee7b7"),
		24,
		90.0
	)

# ==============================================================================
# 8D. 4 Enterable Dedicated Shop Interiors at Y = -42.0m (Hidden Until Entered!)
# ==============================================================================
func _build_shop_interiors() -> void:
	_shop_interiors.clear()
	_build_interior_mina_mart(Vector3(0.0, INTERIOR_Y, 0.0))
	_build_interior_coffee(Vector3(40.0, INTERIOR_Y, 0.0))
	_build_interior_diner(Vector3(80.0, INTERIOR_Y, 0.0))
	_build_interior_tech247(Vector3(120.0, INTERIOR_Y, 0.0))

func _make_interior_shell(
	shop_id: String,
	root_name: String,
	origin: Vector3,
	dims: Vector3,
	floor_mat: Material,
	wall_mat: Material,
	trim_mat: Material,
	ceil_mat: Material,
	exit_pos_world: Vector3,
	exit_yaw: float,
	enter_yaw: float = 0.0
) -> Node3D:
	var root := Node3D.new()
	root.name = root_name
	root.position = origin
	root.visible = false # Hidden until player enters -> ZERO GPU cost on street!
	add_child(root)

	var w := dims.x
	var h := dims.y
	var d := dims.z
	var hw := w * 0.5
	var hd := d * 0.5

	# Solid Floor, Ceiling & 4 Enclosed Walls
	_box(root, "Floor", Vector3(0.0, -0.10, 0.0), Vector3(w + 0.4, 0.20, d + 0.4), floor_mat, true)
	_box(root, "Ceiling", Vector3(0.0, h + 0.10, 0.0), Vector3(w + 0.4, 0.20, d + 0.4), ceil_mat, true)
	_box(root, "WallBack", Vector3(0.0, h * 0.5, -hd - 0.12), Vector3(w + 0.4, h, 0.24), wall_mat, true)
	_box(root, "WallFront", Vector3(0.0, h * 0.5, hd + 0.12), Vector3(w + 0.4, h, 0.24), wall_mat, true)
	_box(root, "WallLeft", Vector3(-hw - 0.12, h * 0.5, 0.0), Vector3(0.24, h, d + 0.4), wall_mat, true)
	_box(root, "WallRight", Vector3(hw + 0.12, h * 0.5, 0.0), Vector3(0.24, h, d + 0.4), wall_mat, true)

	# Crisp perimeter baseboard & upper accent stripe
	_box(root, "BaseBack", Vector3(0.0, 0.10, -hd + 0.02), Vector3(w, 0.20, 0.04), trim_mat, false)
	_box(root, "BaseLeft", Vector3(-hw + 0.02, 0.10, 0.0), Vector3(0.04, 0.20, d), trim_mat, false)
	_box(root, "BaseRight", Vector3(hw - 0.02, 0.10, 0.0), Vector3(0.04, 0.20, d), trim_mat, false)
	_box(root, "StripeBack", Vector3(0.0, h - 0.35, -hd + 0.02), Vector3(w, 0.14, 0.04), trim_mat, false)

	# Second Chance already has the matching inside face of its double doors.
	if shop_id != "second_chance":
		var door_frame_m := _mat(Color("#1e293b"), 0.35, 0.70)
		var door_glass_m := _mat(Color("#7caaa8"), .47, .09, Color("#afd4c8"), .26)
		StreetFronts.new().exit_hardware(root, hd)
		_box(root, "ExitDoorFrameL", Vector3(-0.82, 1.15, hd - 0.04), Vector3(0.10, 2.30, 0.10), door_frame_m, false)
		_box(root, "ExitDoorFrameR", Vector3(0.82, 1.15, hd - 0.04), Vector3(0.10, 2.30, 0.10), door_frame_m, false)
		_box(root, "ExitDoorFrameT", Vector3(0.0, 2.32, hd - 0.04), Vector3(1.74, 0.10, 0.10), door_frame_m, false)
		_box(root, "ExitDoorGlass", Vector3(0.0, 1.14, hd - 0.02), Vector3(1.54, 2.24, 0.03), door_glass_m, false)
	_add_glowing_sign(
		root,
		"SHOP_CLUB_EXIT" if shop_id == "second_chance" else "SHOP_EXIT",
		Vector3(0.0, 2.62, hd - 0.08),
		Vector2(2.6, 0.36) if shop_id == "second_chance" else Vector2(1.45, .329),
		Color("#052e16"),
		Color("#4ade80") if shop_id == "second_chance" else Color("#fff2cc"),
		22 if shop_id == "second_chance" else 52,
		180.0
	)

	# Register Exit Door interactable
	interactables.append({
		"id": "exit_shop:" + shop_id,
		"pos": origin + Vector3(0.0, 0.05, hd - 0.65),
		"radius": 2.35,
		"prompt": "SHOP_CLUB_LEAVE" if shop_id == "second_chance" else "SHOP_LEAVE",
		"interior_id": shop_id,
	})

	_shop_interiors[shop_id] = {
		"root": root,
		"origin": origin,
		"enter_pos": origin + Vector3(0.0, 0.06, hd - 1.35),
		"enter_yaw": enter_yaw,
		"exit_pos": exit_pos_world,
		"exit_yaw": exit_yaw,
	}
	return root

func _shop_floor(texture: Texture2D, tint: Color, repeat_size: Vector2,
		room_half_size: Vector2, counter: Vector4) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://game/assets/counters/shop_floor.gdshader")
	surface.set_shader_parameter("finish_tex", texture)
	surface.set_shader_parameter("tint", tint)
	surface.set_shader_parameter("repeat_size", repeat_size)
	surface.set_shader_parameter("room_half_size", room_half_size)
	surface.set_shader_parameter("counter", counter)
	return surface


# Local-space contact shading on the existing floor, with no extra shadow lights.
func _floor_contacts(floor_mat: ShaderMaterial, items: PackedVector4Array, seats := PackedVector2Array()) -> void:
	assert(items.size() <= 4 and (seats.is_empty() or seats.size() == items.size()))
	floor_mat.set_shader_parameter("fixture_count", items.size())
	floor_mat.set_shader_parameter("has_seats", not seats.is_empty())
	items.resize(4)
	seats.resize(4)
	floor_mat.set_shader_parameter("footprints", items)
	floor_mat.set_shader_parameter("seats", seats)


func _backbar(room: Node3D, key: String, origin: Vector3, prefix: String,
		width: float, prices := {}) -> void:
	var display := _spawn_glb_object("res://game/assets/harbor/shop_interiors.glb", key, room, origin)
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://game/assets/counters/shop_trim.gdshader")
	for part in display.find_children("*", "MeshInstance3D", true, false):
		part.material_override = finish
	for is_title in [true, false]:
		# Leave the three trim strokes at either end of the sign clear.
		var label := ShopSign.new(prefix + ("_TITLE" if is_title else "_MENU"),
				width - .78, 60 if is_title else 37,
				Color("#fff5d8") if is_title else Color("#ffcf80"), prices)
		label.name = "StoreName" if is_title else "StoreDetail"
		label.position = Vector3(0, 2.95 if is_title else 2.66, 0.192)
		display.add_child(label)


func _build_interior_mina_mart(origin: Vector3) -> void:
	var floor_m := _shop_floor(preload("res://game/assets/district_a/apt_a_building_tex_bathroom_tile.png"),
		Color("#b2c4bb"), Vector2(3.84, 3.84), Vector2(5, 4.5), Vector4(-2.6, -2.05, 1.55, 0.41))
	var wall_m := _textured_mat("res://game/assets/district_a/shops_pack_tex_shop_tile_cream.png",
		Color("#8b807a"), 0.78, 0.0, Vector3.ONE * 0.43)
	var trim_m := _mat(Color("#15803d"), 0.45, 0.10)
	var ceil_m := _mat(Color("#e8eef0"), 0.85, 0.0)
	var root := _make_interior_shell(
		"mina_mart",
		"interior_mina_mart",
		origin,
		Vector3(10.0, 3.4, 9.0),
		floor_m, wall_m, trim_m, ceil_m,
		Vector3(11.6, SIDEWALK_Y + 0.04, -8.3),
		0.0
	)

	# Bright overhead fluorescent panels + warm-clean supermarket OmniLights
	var fluor_m := _mat(Color("#ffffff"), 0.1, 0.0, Color("#f0fdf4"), 3.2)
	for lx in [-2.6, 2.6]:
		for lz in [-2.0, 1.8]:
			_box(root, "FluorPanel", Vector3(lx, 3.36, lz), Vector3(1.8, 0.06, 0.45), fluor_m, false)
	_add_omni_light(root, "MartLightA", Vector3(-2.3, 2.85, -2.1), Color("#fff4df"), 1.42, 7.5)
	_add_omni_light(root, "MartLightB", Vector3(2.4, 3.0, 0.6), Color("#f8fffc"), 2.0, 11.0)
	_add_omni_light(root, "MartLightC", Vector3(0.0, 2.9, 2.8), Color("#fffbeb"), 1.4, 8.5)

	_dressing.room(self, root, "Pantry", 5.0, ShopDressing.FRUIT)
	_backbar(root, "MinaStock", Vector3(-2.5, 0, -4.5), "SHOP_MINA", 4.44)
	for x in [-4.04, -0.96]:
		for dx in [-0.34, 0.34]:
			_fixture(root, "Groceries", Vector3(x + dx, 1.20, -4.26), Vector3(0.65, 0.30, 0.14))

	# Glowing Beverage Coolers along back-right wall with aluminum glass-door mullions, handles & shelves
	var cooler_frame := _mat(Color("#1e293b"), 0.32, 0.68)
	var cooler_glow := _mat(Color("#e0f7ff"), 0.14, 0.05, Color("#bae6fd"), 1.35)
	var cooler_glass := _mat(Color(0.72, 0.90, 1.0, 0.22), 0.06, 0.15)
	cooler_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var chrome_m := _mat(Color("#cbd5e1"), 0.18, 0.90)
	var shelf_edge := _mat(Color("#f8fafc"), 0.40, 0.10)
	var price_tag_m := _mat(Color("#fde047"), 0.45, 0.0)
	for ci in 3:
		var cx := 1.0 + float(ci) * 1.35
		_box(root, "CoolerBody_%d" % ci, Vector3(cx, 1.08, -4.05), Vector3(1.26, 2.16, 0.68), cooler_frame, true)
		_box(root, "CoolerBackGlow_%d" % ci, Vector3(cx, 1.14, -3.76), Vector3(1.08, 1.72, 0.04), cooler_glow, false)
		# Top illuminated cooler header banner
		_box(root, "CoolerHeader_%d" % ci, Vector3(cx, 2.04, -3.69), Vector3(1.12, 0.16, 0.04), _mat(Color("#0369a1"), 0.25, 0.1, Color("#38bdf8"), 0.9), false)
		for row in 4:
			var ry := 0.52 + float(row) * 0.39
			_box(root, "CoolerShelf", Vector3(cx, ry - 0.12, -3.72), Vector3(1.08, 0.025, 0.42), shelf_edge, false)
		_dressing.piece(self, root, "ColdShelf", Vector3(cx, 0, 0))
		# Glass door pane + vertical chrome pull handle
		_box(root, "CoolerDoorGlass", Vector3(cx, 1.12, -3.50), Vector3(1.10, 1.76, 0.02), cooler_glass, false)
		_cyl(root, "CoolerHandle", Vector3(cx - 0.48, 1.12, -3.45), 0.014, 0.48, chrome_m, false)

	# 2 Stocked Supermarket Product Gondola Shelves in the right/center aisles (realistic packaging + price strips!)
	var shelf_metal := _mat(Color("#334155"), 0.42, 0.60)
	var shelf_plank := _mat(Color("#f1f5f9"), 0.48, 0.10)
	var gondola_xs := [0.65, 3.25]
	var racks := PackedVector4Array()
	for gi in gondola_xs.size():
		var gx: float = gondola_xs[gi]
		racks.append(Vector4(gx, .45, .475, 1.775))
		_box(root, "GondolaSpine_%d" % gi, Vector3(gx, 0.88, 0.45), Vector3(0.08, 1.74, 3.45), shelf_metal, true)
		_box(root, "GondolaCapTop_%d" % gi, Vector3(gx, 1.77, 0.45), Vector3(0.92, 0.06, 3.48), _mat(Color("#15803d"), 0.45, 0.1), false)
		_add_collider_box(root, "GondolaCol_%d" % gi, Vector3(gx, 0.88, 0.45), Vector3(0.95, 1.78, 3.55))
		for lv in 4:
			var sy := 0.24 + float(lv) * 0.41
			_box(root, "GondolaTier", Vector3(gx, sy, 0.45), Vector3(0.88, 0.035, 3.45), shelf_plank, false)
			# Crisp yellow price rail along shelf edges
			_box(root, "PriceRailL", Vector3(gx - 0.445, sy, 0.45), Vector3(0.012, 0.038, 3.44), price_tag_m, false)
			_box(root, "PriceRailR", Vector3(gx + 0.445, sy, 0.45), Vector3(0.012, 0.038, 3.44), price_tag_m, false)
		var display := _dressing.piece(self, root, "StockAisle", Vector3(gx, 0, 0))
		_dressing.print_art(display, ShopDressing.FRUIT if gi == 0 else ShopDressing.COFFEE,
				Vector3(0, 1.005, 2.209), 0, Vector2(.748, .748))

	# Left Wall Realistic Convenience Store Snack & Instant Noodle Rack (open shelves + dividers + header!)
	_box(root, "WallRackBack", Vector3(-4.84, 1.05, 0.65), Vector3(0.10, 2.10, 3.90), _mat(Color("#e2e8f0"), 0.60, 0.05), true)
	_box(root, "WallRackHeader", Vector3(-4.60, 2.12, 0.65), Vector3(0.56, 0.20, 3.92), _mat(Color("#14532d"), 0.45, 0.1), false)
	_add_collider_box(root, "WallRackCol", Vector3(-4.60, 1.05, 0.65), Vector3(0.62, 2.12, 3.92))
	for side_z in [-1.29, 2.59]:
		_box(root, "WallRackSide", Vector3(-4.60, 1.05, side_z), Vector3(0.56, 2.10, 0.06), shelf_metal, false)
	for lv in 4:
		var sy := 0.28 + float(lv) * 0.44
		_box(root, "WallShelfTier", Vector3(-4.60, sy, 0.65), Vector3(0.52, 0.035, 3.84), shelf_plank, false)
		_box(root, "WallPriceRail", Vector3(-4.335, sy, 0.65), Vector3(0.012, 0.038, 3.84), price_tag_m, false)
	_dressing.piece(self, root, "PantryWall")
	racks.append(Vector4(-4.60, .65, .31, 1.96))
	racks.append(Vector4(2.35, -4.05, 1.98, .34))
	_floor_contacts(floor_m, racks)

	# Checkout Counter with 3D Scanner, POS Monitor & Warm Green Accent Front
	_counter(root, "CheckoutBase", Vector3(-2.6, 0.46, -2.05), Vector3(3.1, 0.92, 0.82), "Fluted")
	_box(root, "CheckoutTop", Vector3(-2.6, 0.95, -2.05), Vector3(3.22, 0.06, 0.92),
		_mat(Color("#dfceaa"), 0.4, 0.05), false)
	_fixture(root, "Register", Vector3(-3.45, 0.98, -2.05), Vector3(0.54, 0.56, 0.56), 10)
	_fixture(root, "Groceries", Vector3(-2.75, 0.98, -2.15), Vector3(0.57, 0.26, 0.13))
	# Leave the working scanner and the mug clear.
	var int_scan := RigTestArena.create_prop_mesh("scanner")
	int_scan.position = Vector3(-2.15, 0.99, -1.95)
	int_scan.rotation_degrees.y = 25.0
	root.add_child(int_scan)
	var int_mug := RigTestArena.create_prop_mesh("mug")
	int_mug.position = Vector3(-1.45, 0.98, -2.10)
	root.add_child(int_mug)

func _display_frame(parent: Node3D, center: Vector3, dims: Vector3, trim: Material) -> void:
	for side in [-1, 1]:
		var y: float = side * (dims.y - 0.025) * 0.5
		_box(parent, "CaseRim", center + Vector3.UP * y, Vector3(dims.x, 0.025, dims.z), trim, false)
		for end in [-1, 1]:
			var corner := center + Vector3(side * (dims.x - 0.022) * 0.5, 0.0, end * (dims.z - 0.022) * 0.5)
			_box(parent, "CasePost", corner, Vector3(0.022, dims.y, 0.022), trim, false)


func _build_interior_coffee(origin: Vector3) -> void:
	var floor_m := _shop_floor(preload("res://game/assets/district_a/apt_a_building_tex_wood_planks.png"),
		Color("#bb9e88"), Vector2(2.8, 2.8), Vector2(4.5, 4.25), Vector4(0, -2.35, 2.8, 0.425))
	var wall_m := _textured_mat("res://game/assets/district_a/shops_pack_tex_diner_brick.png",
		Color("#8b807a"), 0.78, 0.0, Vector3.ONE * 0.48)
	wall_m.albedo_color = Color("#b9aba0")
	var trim_m := _mat(Color("#4a2f1d"), 0.52, 0.05)
	var ceil_m := _mat(Color("#3b281c"), 0.78, 0.04)
	var root := _make_interior_shell(
		"coffee",
		"interior_coffee",
		origin,
		Vector3(9.0, 3.4, 8.5),
		floor_m, wall_m, trim_m, ceil_m,
		Vector3(26.0, SIDEWALK_Y + 0.04, -8.5),
		0.0
	)

	# Shades and their mountings are part of the cafe mesh.
	var cord_m := _mat(Color("#1f242b"), 0.5, 0.6)
	_dressing.room(self, root, "Roast", 4.5, ShopDressing.COFFEE)
	_backbar(root, "CoffeeBar", Vector3(0, 0, -4.25), "SHOP_CAFE", 3.74,
		{"coffee": SHOP_OFFERS.npc1.cost, "latte": 6, "cake": 4})
	_add_omni_light(root, "CafeLightA", Vector3(0, 2.85, 0.4), Color("#ffdab0"), 1.64, 9.8)
	_add_omni_light(root, "CafeLightB", Vector3(-2.38, 2.47, -2.11), Color("#ffc482"), 1.15, 5.4)
	_add_omni_light(root, "CafeLightC", Vector3(2.38, 2.47, -2.11), Color("#ffdab0"), 1.32, 5.4)

	# Espresso Bar Counter
	var bar_wood := _mat(Color("#5c3a23"), 0.48, 0.05)
	var marble := _mat(Color("#ece8e1"), 0.25, 0.08)
	_counter(root, "CafeBarBase", Vector3(0, 0.48, -2.35), Vector3(5.6, 0.96, 0.85), "Fluted", 2)
	_box(root, "CafeBarTop", Vector3(0, 0.99, -2.35), Vector3(5.76, 0.06, 0.96), marble, false)
	_fixture(root, "Brewer", Vector3(-1.41, 1.02, -2.35), Vector3(1.44, 0.74, 0.79))
	_fixture(root, "Register", Vector3(0.49, 1.02, -2.35), Vector3(0.43, 0.45, 0.45), 15)
	# Pastry Display Case
	var glass_m := _mat(Color(0.85, 0.94, 1.0, 0.34), 0.06, 0.1)
	glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_box(root, "PastryCase", Vector3(1.45, 1.26, -2.35), Vector3(1.15, 0.48, 0.58), glass_m, false)
	_display_frame(root, Vector3(1.45, 1.26, -2.35), Vector3(1.15, 0.48, 0.58), bar_wood)
	_fixture(root, "Cake", Vector3(1.22, 1.046, -2.35), Vector3(0.43, 0.19, 0.43))
	for i in 3:
		_fixture(root, "Pastry", Vector3(1.72, 1.046, -2.5 + i * 0.15), Vector3(0.32, 0.1, 0.12), 6)

	# 3 Cozy Sit-Down Café Tables with Chairs & Coffee Mugs
	var tables := [
		{"pos": Vector3(-2.7, 0.0, 0.8), "seat_off": Vector3(0.0, 0.0, 0.88), "yaw": 0.0},
		{"pos": Vector3(2.7, 0.0, 0.8), "seat_off": Vector3(0.0, 0.0, 0.88), "yaw": 0.0},
		{"pos": Vector3(2.7, 0.0, -0.9), "seat_off": Vector3(-0.88, 0.0, 0.0), "yaw": -PI * 0.5},
	]
	var footprints := PackedVector4Array()
	var seats := PackedVector2Array()
	for ti in tables.size():
		var tp: Vector3 = tables[ti].pos
		_cyl(root, "CafeTabLeg_%d" % ti, tp + Vector3(0, 0.37, 0), 0.06, 0.74, cord_m, false)
		_cyl(root, "CafeTabTop_%d" % ti, tp + Vector3(0, 0.76, 0), 0.52, 0.05, bar_wood, true)
		var mug := RigTestArena.create_prop_mesh("mug")
		mug.position = tp + Vector3(0.14, 0.79, -0.08)
		root.add_child(mug)

		var soff: Vector3 = tables[ti].seat_off
		var chair_p := tp + soff
		_add_collider_box(root, "CafeChair_%d_Body" % ti, chair_p + Vector3(0, 0.23, 0), Vector3(0.46, 0.46, 0.46))
		_dressing.piece(self, root, "BistroChair", chair_p, rad_to_deg(tables[ti].yaw))
		_dressing.piece(self, root, "CafeSetting", tp)
		footprints.append(Vector4(tp.x, tp.z, .31, .31))
		seats.append(Vector2(chair_p.x, chair_p.z))
		var seat_xf := Transform3D(Basis(Vector3.UP, float(tables[ti].yaw)), origin + chair_p + Vector3(0.0, 0.02, 0.0))
		interactables.append({
			"id": "sit_spot:coffee_%d" % ti,
			"pos": origin + chair_p,
			"radius": 1.9,
			"prompt": "SHOP_CAFE_SIT",
			"interior_id": "coffee",
			"seat_xf": seat_xf,
			"seat_label": "SHOP_CAFE_TABLE",
		})
	_floor_contacts(floor_m, footprints, seats)


func _build_interior_diner(origin: Vector3) -> void:
	var floor_m := _shop_floor(preload("res://game/assets/district_a/shops_pack_tex_shop_tile_cream.png"),
		Color("#c4ae98"), Vector2(3.2, 3.2), Vector2(4.8, 4.3), Vector4(0, -2.45, 3, 0.44))
	var wall_m := _textured_mat("res://game/assets/district_a/apt_a_building_tex_bathroom_tile.png",
		Color("#8b807a"), 0.78, 0.0, Vector3.ONE * 0.54)
	var trim_m := _mat(Color("#b91c1c"), 0.48, 0.08)
	var ceil_m := _mat(Color("#ede2ce"), 0.85, 0.0)
	var root := _make_interior_shell(
		"diner",
		"interior_diner",
		origin,
		Vector3(9.6, 3.4, 8.6),
		floor_m, wall_m, trim_m, ceil_m,
		Vector3(-13.5, SIDEWALK_Y + 0.04, 8.3),
		PI
	)

	_dressing.room(self, root, "Kitchen", 4.8, ShopDressing.SOUP)
	_backbar(root, "RitaKitchen", Vector3(0, 0, -4.3), "SHOP_RITA", 3.91,
		{"pho": SHOP_OFFERS.npc2.cost, "rice": 7, "tea": 2})
	_add_omni_light(root, "DinerLightA", Vector3(0, 2.85, 0.4), Color("#ffdfa5"), 1.64, 9.8)
	_add_omni_light(root, "DinerLightB", Vector3(-2.38, 2.47, -2.11), Color("#ffcc93"), 1.12, 5.4)
	_add_omni_light(root, "DinerLightC", Vector3(2.38, 2.47, -2.11), Color("#ffdfa5"), 1.10, 5.4)

	var steel := _mat(Color("#cbd5e1"), 0.22, 0.88)
	var counter_wood := _mat(Color("#8c4a2f"), 0.55, 0.04)
	_add_collider_box(root, "PhoCounter_Body", Vector3(0, 0.46, -2.45), Vector3(6, 0.92, 0.88))
	_fixture(root, "OakDrawers", Vector3(0, 0, -2.45), Vector3(1.96, 0.92, 0.88))
	for side in [-1, 1]:
		_fixture(root, "Painted", Vector3(side * 1.99, 0, -2.45), Vector3(1.99, 0.92, 0.88))
	_box(root, "PhoCounterTop", Vector3(0.0, 0.94, -2.45), Vector3(6.14, 0.05, 0.96), steel, false)
	# Twin Stainless Steel Broth Pots + warm steam glow
	var steam_m := _mat(Color(1.0, 0.98, 0.92, 0.32), 0.4, 0.0, Color("#fff7ed"), 0.8)
	steam_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for px in [-1.45, -0.65]:
		_fixture(root, "Pots", Vector3(px, 0.965, -2.45), Vector3(0.71, 0.48, 0.49))
		_cyl(root, "BrothSteam", Vector3(px, 1.62, -2.45), 0.16, 0.42, steam_m, false)
	# Glass Noodle & Herb Display Cabinet
	var cab_glass := _mat(Color(0.88, 0.95, 1.0, 0.35), 0.06, 0.1)
	cab_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_box(root, "PhoDisplayCab", Vector3(1.55, 1.32, -2.45), Vector3(1.55, 0.72, 0.56), cab_glass, false)

	_display_frame(root, Vector3(1.55, 1.32, -2.45), Vector3(1.55, 0.72, 0.56), steel)
	_fixture(root, "Groceries", Vector3(1.88, 0.985, -2.53), Vector3(0.69, 0.31, 0.15))
	for i in 6:
		_fixture(root, "Lime", Vector3(0.96 + (i % 3) * 0.18, 0.985, -2.55 + floori(i / 3.0) * 0.19),
			Vector3(0.146, 0.15, 0.15), 47 * i)
	# 4 Wooden Dining Tables with Phở Bowls & Stools
	var table_spots := [
		Vector3(-2.8, 0.0, 0.0),
		Vector3(2.8, 0.0, 0.0),
		Vector3(-2.8, 0.0, 2.1),
		Vector3(2.8, 0.0, 2.1),
	]
	var tbl_m := _mat(Color("#a46c3e"), 0.52, 0.03)
	var footprints := PackedVector4Array()
	var seats := PackedVector2Array()
	for ti in table_spots.size():
		var tp: Vector3 = table_spots[ti]
		_box(root, "PhoTable_%d" % ti, tp + Vector3(0, 0.73, 0), Vector3(1.30, 0.06, 0.82), tbl_m, true)
		_box(root, "PhoTabLegL_%d" % ti, tp + Vector3(-0.55, 0.36, 0), Vector3(0.08, 0.72, 0.70), counter_wood, false)
		_box(root, "PhoTabLegR_%d" % ti, tp + Vector3(0.55, 0.36, 0), Vector3(0.08, 0.72, 0.70), counter_wood, false)
		var bowl := RigTestArena.create_prop_mesh("bowl")
		bowl.position = tp + Vector3(0.20, 0.76, 0.0)
		root.add_child(bowl)

		var stool_p := tp + Vector3(0.0, 0.0, 0.74)
		var seat_body := _add_collider_cylinder(root, "Stool_%d_Body" % ti, stool_p + Vector3(0, 0.22, 0), .19, .44)
		_dressing.piece(self, seat_body, "NoodleStool", Vector3.DOWN * .22)
		_dressing.piece(self, root, "NoodleSetting", tp)
		footprints.append(Vector4(tp.x, tp.z, .614, .35))
		seats.append(Vector2(stool_p.x, stool_p.z))
		var seat_xf := Transform3D(Basis(Vector3.UP, 0.0), origin + stool_p + Vector3(0.0, 0.02, 0.0))
		interactables.append({
			"id": "sit_spot:diner_%d" % ti,
			"pos": origin + stool_p,
			"radius": 1.9,
			"prompt": "SHOP_RITA_SIT",
			"interior_id": "diner",
			"seat_xf": seat_xf,
			"seat_label": "SHOP_RITA_TABLE",
		})
	_floor_contacts(floor_m, footprints, seats)


func _build_interior_tech247(origin: Vector3) -> void:
	var floor_m := _shop_floor(preload("res://game/assets/district_a/apt_a_building_tex_bathroom_tile.png"),
		Color("#485267"), Vector2(4.0, 4.0), Vector2(4.6, 4.3), Vector4(0, -2.40, 2.4, 0.41))
	var wall_m := _textured_mat("res://game/assets/district_a/shops_pack_tex_charcoal_brick.png",
		Color("#8b807a"), 0.78, 0.0, Vector3.ONE * 0.4)
	var trim_m := _mat(Color("#0ea5e9"), 0.20, 0.25, Color("#38bdf8"), 2.4)
	var ceil_m := _mat(Color("#111827"), 0.75, 0.10)
	var root := _make_interior_shell(
		"tech247",
		"interior_tech247",
		origin,
		Vector3(9.2, 3.4, 8.6),
		floor_m, wall_m, trim_m, ceil_m,
		Vector3(-26.0, SIDEWALK_Y + 0.04, 8.5),
		PI
	)

	# Sleek Neon LED Strips + Cool Tech Ceiling Lights
	var violet_neon := _mat(Color("#a855f7"), 0.18, 0.1, Color("#c084fc"), 2.6)
	var cool_panel := _mat(Color("#e0f2fe"), 0.10, 0.0, Color("#bae6fd"), 2.8)
	_box(root, "NeonL", Vector3(-4.48, 3.13, 0.0), Vector3(0.05, 0.08, 7.6), violet_neon, false)
	_box(root, "NeonR", Vector3(4.48, 3.13, 0.0), Vector3(0.05, 0.08, 7.6), trim_m, false)
	for lx in [-2.0, 2.0]:
		_box(root, "TechPanel", Vector3(lx, 3.36, -0.4), Vector3(1.6, 0.06, 2.6), cool_panel, false)
	_add_omni_light(root, "TechLightA", Vector3(0, 2.85, 0.4), Color("#bcafff"), 1.64, 9.8)
	_add_omni_light(root, "TechLightB", Vector3(-2.38, 2.47, -2.11), Color("#86ceff"), 1.37, 5.4)
	_add_omni_light(root, "TechLightC", Vector3(2.38, 2.47, -2.11), Color("#bcafff"), 1.32, 5.4)

	_dressing.room(self, root, "Circuit", 4.6, ShopDressing.CIRCUIT)
	_backbar(root, "TechService", Vector3(0, 0, -4.3), "SHOP_TECH", 4.24)

	# Tech Service Counter at back
	var dark_metal := _mat(Color("#1e293b"), 0.35, 0.65)
	_counter(root, "TechCounter", Vector3(0, 0.46, -2.4), Vector3(4.8, 0.92, 0.82), "ServiceDesk", 2)
	_fixture(root, "Toolcase", Vector3(1.49, 0.92, -2.4), Vector3(0.59, 0.44, 0.39), -17)
	_fixture(root, "Laptop", Vector3(-1.22, 0.92, -2.4), Vector3(0.64, 0.53, 0.48), 12)
	_fixture(root, "Clipboard", Vector3(0.23, 0.92, -2.4), Vector3(0.24, 0.04, 0.35), -8)
	_box(root, "TechCounterLED", Vector3(0.0, 0.90, -1.98), Vector3(4.8, 0.05, 0.04), trim_m, false)

	# Demo Gaming Monitors & RGB PC Cases on Left & Right Display Benches
	var screen_cyan := _mat(Color("#103344"), 0.15, 0.1, Color("#22b3cf"), .39)
	var displays := PackedVector4Array()
	for side_x in [-3.85, 3.85]:
		displays.append(Vector4(side_x, .2, .525, 2.4))
		_counter(root, "TechBench", Vector3(side_x, 0.42, 0.2), Vector3(1.05, 0.84, 4.8),
			"ServiceDesk", 2, 90.0 if side_x < 0 else -90.0)
		for mi in 3:
			_dressing.demonstration(self, root, side_x, mi)

	displays.append(Vector4(3.65, 3.25, .55, .375))
	_floor_contacts(floor_m, displays)

	# Glowing Energy Drinks Cooler near front-right
	_box(root, "EnergyCooler", Vector3(3.65, 1.05, 3.25), Vector3(1.10, 2.10, 0.75), dark_metal, true)
	_box(root, "EnergyCoolerGlow", Vector3(3.65, 1.10, 2.86), Vector3(0.92, 1.65, 0.04), screen_cyan, false)
	_dressing.print_art(root, ShopDressing.FRUIT, Vector3(3.65, 1.1, 2.834), 180, Vector2(.91, .91))

func enter_shop_interior(shop_id: String, player: RigTestPlayer = null, instant: bool = false) -> void:
	if _shop_transitioning or not _shop_interiors.has(shop_id):
		return
	var p := player if player else (_tracked_player as RigTestPlayer)
	if not p or not is_instance_valid(p):
		return
	if bool(p.get("is_riding_bike")) and p.has_method("exit_motorbike"):
		p.call("exit_motorbike")
	if bool(p.get("is_seated")) and p.has_method("stand_up_from_desk"):
		p.call("stand_up_from_desk")

	_play_sfx("door_chime", -3.5, 1.0)
	var do_enter := func() -> void:
		for sid in _shop_interiors.keys():
			var sroot: Node3D = _shop_interiors[sid].root
			if is_instance_valid(sroot):
				sroot.visible = (sid == shop_id)
		active_interior_id = shop_id
		var sdata: Dictionary = _shop_interiors[shop_id]
		_teleport_player_clean(p, sdata.enter_pos as Vector3, float(sdata.enter_yaw))
		var sm := _get_sound_manager()
		if sm and sm.has_method("set_weather_rain"):
			sm.call("set_weather_rain", false)
		_shop_transitioning = false

	var hud := _get_hud()
	if not instant and hud and hud.has_method("play_screen_fade"):
		_shop_transitioning = true
		hud.call("play_screen_fade", do_enter)
	else:
		do_enter.call()

func exit_shop_interior(player: RigTestPlayer = null, instant: bool = false) -> void:
	if _shop_transitioning or active_interior_id == "":
		return
	var p := player if player else (_tracked_player as RigTestPlayer)
	if not p or not is_instance_valid(p):
		return
	if bool(p.get("is_seated")) and p.has_method("stand_up_from_desk"):
		p.call("stand_up_from_desk")

	var cur_id := active_interior_id
	_play_sfx("door_chime", -4.0, 0.94)
	var do_exit := func() -> void:
		var exit_pos := Vector3(11.6, SIDEWALK_Y + 0.04, -8.3)
		var exit_yaw := 0.0
		if _shop_interiors.has(cur_id):
			var sdata: Dictionary = _shop_interiors[cur_id]
			var sroot: Node3D = sdata.root
			if is_instance_valid(sroot):
				sroot.visible = false
			exit_pos = sdata.exit_pos as Vector3
			exit_yaw = float(sdata.exit_yaw)
		active_interior_id = ""
		_teleport_player_clean(p, exit_pos, exit_yaw)
		var sm := _get_sound_manager()
		if sm and sm.has_method("set_weather_rain"):
			sm.call("set_weather_rain", weather_mode == "rain")
		_shop_transitioning = false

	var hud := _get_hud()
	if not instant and hud and hud.has_method("play_screen_fade"):
		_shop_transitioning = true
		hud.call("play_screen_fade", do_exit)
	else:
		do_exit.call()

func _teleport_player_clean(player: RigTestPlayer, target_pos: Vector3, target_yaw: float) -> void:
	if player.has_method("teleport_to"):
		player.call("teleport_to", target_pos, target_yaw)
	else:
		player.global_position = target_pos
		player.velocity = Vector3.ZERO
		player.yaw = target_yaw
		player.pitch = -0.04
		if player.has_method("snap_camera_now"):
			player.call("snap_camera_now")

# ==============================================================================
# 9. District Archways & Urban Horizon Skyline
# ==============================================================================
func _build_district_archways_and_skyline() -> void:
	var arches := [
		[Vector3(33.0, SIDEWALK_Y, 0.0), -90.0, "CẦU SẮT\nC · BÁN ĐẢO CẢNG", "KHU A", "KÈ NAM"],
		[Vector3(-33.0, SIDEWALK_Y, 0.0), 90.0, "ĐƯỜNG CÂY\nA · PHỐ TRỌ", "SÂN TRÒN", "BẾP RITA"],
		[Vector3(0.0, SIDEWALK_Y, -27.5), 0.0, "BẬC THANG\nD · ĐỒI VỊNH", "KHU A", "CẦU SẮT"],
		[Vector3(0.0, SIDEWALK_Y, 27.5), 180.0, "SOUTH WALK\nB · EAST", "< CLOCK PLAZA", "NIGHT MARKET"],
	]
	for i in arches.size():
		var ad: Array = arches[i]
		var apos: Vector3 = ad[0]
		var arot: float = ad[1]
		var txt_center: String = ad[2]
		var txt_left: String = ad[3]
		var txt_right: String = ad[4]
		var arch_root := Node3D.new()
		arch_root.name = "DistrictArch_%d" % i
		arch_root.position = apos
		arch_root.rotation_degrees.y = arot
		add_child(arch_root)
		_spawn_glb_object(GLB_PROPS, "DistrictSignArch", arch_root, Vector3.ZERO, 0.0)
		var lbl_c := _label3d(txt_center, 44, Color("#ffffff"), false)
		lbl_c.pixel_size = 0.0046
		lbl_c.outline_size = 8
		lbl_c.position = Vector3(0.0, 5.05, 0.48)
		arch_root.add_child(lbl_c)
		var lbl_l := _label3d(txt_left, 36, Color("#fde047"), false)
		lbl_l.pixel_size = 0.0044
		lbl_l.outline_size = 8
		lbl_l.position = Vector3(-3.32, 5.05, 0.48)
		arch_root.add_child(lbl_l)
		var lbl_r := _label3d(txt_right, 36, Color("#fde047"), false)
		lbl_r.pixel_size = 0.0044
		lbl_r.outline_size = 8
		lbl_r.position = Vector3(3.32, 5.05, 0.48)
		arch_root.add_child(lbl_r)

	var skyline_specs := [
		["SkylineTowerB", Vector3(-34.0, 0.14, -44.0), 0.0, Vector3(1.05, 1.08, 1.05)],
		["SkylineTowerB", Vector3(26.0, 0.14, -45.0), -90.0, Vector3(1.00, 1.05, 1.00)],
		["SkylineTowerA", Vector3(44.0, 0.14, -36.0), 0.0, Vector3(1.08, 1.12, 1.08)],
		["SkylineTowerB", Vector3(44.0, 0.14, 36.0), 180.0, Vector3(1.02, 1.12, 1.02)],
		["SkylineTowerB", Vector3(-50.0, 0.14, 16.0), 90.0, Vector3(1.04, 1.14, 1.04)],
		["SkylineTowerC", Vector3(-50.0, 0.14, -14.0), -90.0, Vector3(1.08, 1.16, 1.08)],
		["SkylineTowerA", Vector3(-44.0, 0.14, -34.0), 180.0, Vector3(1.00, 1.05, 1.00)],
	]
	for sp in skyline_specs:
		var tname: String = sp[0]
		var tpos: Vector3 = sp[1]
		var trot: float = sp[2]
		var tscale: Vector3 = sp[3]
		var node := _spawn_glb_object(GLB_SHOPS, tname, self, tpos, trot, tscale)
		if not node:
			_box(self, "SkyFallback_" + tname, tpos + Vector3(0, 10.0, 0), Vector3(11.0, 20.0, 11.0), _mat(Color("#6b7f96"), 0.85, 0.08), false)

# ==============================================================================
# 10. Landmarks and paths from the city atlas
# ==============================================================================
func _build_atlas_landmarks() -> void:
	var limestone := _mat(Color("#d5c1a0"), 0.84, 0.03)
	var warm_stone := _mat(Color("#b7a07d"), 0.82, 0.02)
	var route_paint := _mat(Color("#dda26b"), 0.75, 0.0)
	var green := _mat(Color("#455f42"), 0.93, 0.0)
	var boundary := _mat(Color("#294f46"), 0.69, 0.18)

	# A: the rental's round courtyard and the tree-lined walk toward the southern plaza.
	_cyl(self, "RoundCourtyardRim", HOUSING_COURT + Vector3.UP * 0.006, 4.15, 0.017, warm_stone)
	_cyl(self, "RoundCourtyardPaving", HOUSING_COURT + Vector3.UP * 0.014, 3.78, 0.022, limestone)
	_cyl(self, "RoundCourtyardCenter", HOUSING_COURT + Vector3.UP * 0.022, 0.94, 0.021, route_paint)
	for offset in [Vector3(-3.3, 0.0, -1.7), Vector3(2.8, 0.0, -2.05), Vector3(-0.2, 0.0, 3.35)]:
		var spot: Vector3 = HOUSING_COURT + offset
		_spawn_glb_object(GLB_TREES, "StreetPlanterBush", self, spot, rad_to_deg(atan2(offset.x, offset.z)))
		_add_collider_box(self, "RoundCourtyardPlanter", spot + Vector3.UP * 0.37, Vector3(1.20, 0.74, 0.84))
	_add_glowing_sign(self, "SÂN TRÒN · PHỐ TRỌ", HOUSING_COURT + Vector3(0.0, 1.7, -3.85), Vector2(3.5, 0.51), Color("#1c3b34"), Color("#f5d5a1"), 31, 0.0)

	_build_atlas_path(PackedVector3Array([
		Vector3(-26.2, SIDEWALK_Y, -17.4), Vector3(-30.7, SIDEWALK_Y, -12.9), Vector3(-32.0, SIDEWALK_Y, -7.3), Vector3(-31.9, SIDEWALK_Y, -4.72),
	]), limestone, route_paint)
	_build_atlas_path(PackedVector3Array([
		Vector3(-31.9, SIDEWALK_Y, 4.72), Vector3(-32.1, SIDEWALK_Y, 14.8), Vector3(-30.4, SIDEWALK_Y, 21.5),
		Vector3(-24.4, SIDEWALK_Y, 23.3), Vector3(-6.7, SIDEWALK_Y, 22.5), Vector3(-4.72, SIDEWALK_Y, 22.5),
	]), limestone, route_paint)
	_build_atlas_path(PackedVector3Array([
		Vector3(4.72, SIDEWALK_Y, 22.5), Vector3(10.6, SIDEWALK_Y, 22.5), Vector3(18.5, SIDEWALK_Y, 21.9),
		Vector3(21.9, SIDEWALK_Y, 21.55),
	]), limestone, route_paint)
	for spot in [Vector3(-28.2, SIDEWALK_Y, 23.8), Vector3(-22.2, SIDEWALK_Y, 24.8), Vector3(-15.8, SIDEWALK_Y, 24.7), Vector3(-8.3, SIDEWALK_Y, 24.25), Vector3(8.15, SIDEWALK_Y, 24.1), Vector3(16.8, SIDEWALK_Y, 24.1)]:
		_spawn_glb_object(GLB_TREES, "TreeUrbanOak", self, spot, 18.0, Vector3(0.64, 0.64, 0.64))
		_add_collider_box(self, "TreeWalkPlanter", spot + Vector3.UP * 0.6, Vector3(0.88, 1.2, 0.88))
	_add_glowing_sign(self, "ĐƯỜNG CÂY  →  QUẢNG TRƯỜNG ĐỒNG HỒ", Vector3(-17.7, SIDEWALK_Y + 1.55, 23.6), Vector2(4.75, 0.55), Color("#254c41"), Color("#fff0bd"), 35, 180.0)

	_build_clock_plaza(boundary)
	_build_port_and_hill_view(green, boundary)

func _build_atlas_path(points: PackedVector3Array, paving: Material, stripe: Material) -> void:
	for index in range(points.size() - 1):
		var from := points[index]
		var to := points[index + 1]
		var heading := to - from
		var center := (from + to) * 0.5 + Vector3.UP * 0.007
		var segment := _box(self, "TreeWalkPaving", center, Vector3(2.15, 0.012, heading.length() + 0.18), paving, false)
		segment.rotation.y = atan2(heading.x, heading.z)
		_box(segment, "TreeWalkTrim", Vector3(-0.92, 0.008, 0.0), Vector3(0.11, 0.009, heading.length() + 0.17), stripe, false)

func _build_clock_plaza(boundary: Material) -> void:
	# Continuous surface up to the market at z=30. Physics stays on Sidewalk_SE.
	var paving := ShaderMaterial.new()
	paving.shader = preload("res://game/assets/harbor/clock_square.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(14.4, 16.4)
	var slab := MeshInstance3D.new()
	slab.name = "ClockPlazaPaving"
	slab.mesh = plane
	slab.material_override = paving
	slab.position = CLOCK_PLAZA + Vector3.UP * 0.022
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(slab)
	_quay_model("ClockTower", self, CLOCK_PLAZA)
	_add_collider_box(self, "ClockPedestal", CLOCK_PLAZA + Vector3.UP * 1.9, Vector3(1.85, 3.8, 1.85))
	for side in 4:
		_build_clock_face(side * PI * 0.5, boundary)

	var gardens := _quay_model("ClockGardens", self, CLOCK_PLAZA, CLOCK_GARDENS)
	# Root positions in the three beds, staggered away from the clock sightlines.
	for tree in [Vector4(5.48, -135, 0.83, 145), Vector4(5.88, 149, 0.94, 35),
			Vector4(7.26, -17, 1.19, 265), Vector4(7.26, 13, 0.91, 110)]:
		var root := Vector3(tree.x, 0.47, 0).rotated(Vector3.UP, deg_to_rad(-tree.y))
		var crown := _quay_model("FlameTree", gardens, root, CLOCK_GARDENS)
		crown.scale = Vector3.ONE * tree.z
		crown.rotation_degrees.y = tree.w
	for arc in CLOCK_BEDS:
		_garden_edge(gardens, arc.x, arc.y, arc.z, arc.w)
	var glass := _mat(Color("#ffe0a1"), 0.35, 0.0, Color("#ffc36b"), 0.86)
	for spot in [Vector2(5.48, -126), Vector2(5.88, 131), Vector2(7.26, -2)]:
		var foot := Vector3(spot.x, 0.47, 0).rotated(Vector3.UP, deg_to_rad(-spot.y))
		var post := _quay_model("GardenLamp", gardens, foot, CLOCK_GARDENS)
		var shade := _cyl(post, "FrostedGlass", Vector3.UP * 1.89, 0.138, 0.41, glass) as MeshInstance3D
		var diffuser := shade.mesh as CylinderMesh
		diffuser.radial_segments = 12
		diffuser.top_radius = 0.18
		_street_lights.append(_add_omni_light(post, "GardenLight", Vector3.UP * 1.89,
				Color("#ffd69c"), 0.85, 7.8))

# Short chords along the solid parts of the planters in art_source/clock_square.py.
# Keep the passages to Bay Wire, the western footpath and the portico open.
func _garden_edge(parent: Node3D, start: float, end: float, inner: float, outer: float) -> void:
	var count := ceili((end - start) / 12.0)
	var angle := deg_to_rad(end - start) / count
	var radius := (inner + outer) / 2.0
	for i in count:
		var yaw := -deg_to_rad(start) - (i + 0.5) * angle
		var center := Vector3(radius, 0.3, 0).rotated(Vector3.UP, yaw)
		var body := _add_collider_box(parent, "GardenEdge", center,
				Vector3(outer - inner, 0.6, 2.0 * radius * sin(angle * 0.5)))
		body.rotation.y = yaw

func _build_clock_face(yaw: float, boundary: Material) -> void:
	var clock_root := Node3D.new()
	clock_root.name = "BayClock"
	clock_root.position = CLOCK_PLAZA + Vector3.UP * 4.93 + Vector3.BACK.rotated(Vector3.UP, yaw) * 0.946
	clock_root.rotation.y = yaw
	add_child(clock_root)
	var case := _cyl(clock_root, "ClockCase", Vector3.ZERO, 0.78, 0.28, boundary)
	case.rotation_degrees.x = 90.0
	var dial := _cyl(clock_root, "ClockDial", Vector3(0.0, 0.0, 0.14), 0.696, 0.05, _mat(Color("#fcf0cc"), 0.66, 0.0))
	dial.rotation_degrees.x = 90.0
	for mark in 12:
		var angle := -float(mark) / 12.0 * TAU
		var offset := Vector3(-sin(angle) * 0.595, cos(angle) * 0.595, 0.177)
		var tick := _box(clock_root, "ClockMark", offset, Vector3(0.047, 0.122 if mark % 3 == 0 else 0.074, 0.018), boundary, false)
		tick.rotation.z = angle
	var pin := _cyl(clock_root, "ClockPin", Vector3(0, 0, .233), .061, .055, _mat(Color("#ad6431"), .34, .3))
	pin.rotation_degrees.x = 90.0
	for length in [0.34, 0.51]:
		var hand := Node3D.new()
		clock_root.add_child(hand)
		_box(hand, "ClockHand", Vector3(0.0, float(length) * 0.5, 0.202), Vector3(0.042, float(length), 0.018), boundary, false)
		_clock_hands.append(hand)

func _build_port_and_hill_view(green: Material, steel: Material) -> void:
	var water := _mat(Color("#2a7583"), 0.35, 0.16)
	var deck := _mat(Color("#514e45"), 0.86, 0.13)
	var pier := _mat(Color("#aaa28a"), 0.81, 0.05)
	for side in [-1.0, 1.0]:
		_box(self, "BayWater", Vector3(54.9, 0.012, side * 18.35), Vector3(31.6, 0.021, 28.3), water, false)
	_box(self, "SouthEmbankment", Vector3(49.0, 0.27, 23.9), Vector3(24.0, 0.27, 3.4), pier, false)
	_box(self, "IronBridgeDeck", Vector3(48.3, 0.012, 0.0), Vector3(24.0, 0.025, 8.7), deck, false)
	for bank in [-1.0, 1.0]:
		var z: float = bank * 4.25
		_box(self, "IronBridgeRail", Vector3(48.3, 1.28, z), Vector3(24.0, 0.13, 0.14), steel, false)
		for x in [39.9, 53.2]:
			_box(self, "IronBridgeTower", Vector3(x, 3.23, z), Vector3(0.48, 6.0, 0.50), steel, false)
		_box(self, "IronBridgeGirder", Vector3(46.55, 5.9, z), Vector3(13.9, 0.28, 0.31), steel, false)
		for index in range(6):
			var beam := _box(self, "IronBridgeTruss", Vector3(41.0 + index * 2.22, 4.08, z), Vector3(4.1, 0.14, 0.20), steel, false)
			beam.rotation.z = deg_to_rad(57.0 if index % 2 == 0 else -57.0)
	_box(self, "PortPeninsula", Vector3(68.0, 0.18, 7.8), Vector3(15.0, 0.52, 33.0), pier, false)
	_box(self, "PortWarehouse", Vector3(67.9, 2.8, 10.7), Vector3(9.2, 5.2, 12.6), _mat(Color("#ad9e83"), 0.83, 0.0), false)
	StreetFronts.new().port(self)
	_box(self, "PortCraneTower", Vector3(65.0, 5.2, -5.1), Vector3(0.71, 10.4, 0.75), steel, false)
	_box(self, "PortCraneArm", Vector3(64.0, 9.8, -5.1), Vector3(7.35, 0.60, 0.62), steel, false)
	_box(self, "PortCraneCable", Vector3(60.8, 7.6, -5.1), Vector3(0.035, 3.86, 0.035), steel, false)

	for step in range(11):
		var depth := float(step)
		_box(self, "BayHillStair", Vector3(1.7, 0.10 + depth * 0.16, -30.5 - depth * 0.53), Vector3(2.65, 0.20 + depth * 0.32, 0.57), pier, false)
	for terrace in range(4):
		var t := float(terrace)
		var hill := _cyl(self, "BayHillTerrace", Vector3(5.0 + t * 1.55, 0.7 + t * 1.4, -44.05 - t * 2.65), 16.50 - t * 2.5, 1.7, green)
		hill.scale.z = 0.61
		_spawn_glb_object(GLB_TREES, "TreeUrbanOak", self, Vector3(-5.5 + t * 2.0, 1.8 + t * 1.42, -42.8 - t * 2.2), t * 55.0, Vector3(1.05, 1.05, 1.05))

func _update_plaza_clock() -> void:
	if _clock_hands.is_empty() or not is_instance_valid(_tracked_player):
		return
	var minutes := float(_tracked_player.get("game_minutes"))
	for i in range(0, _clock_hands.size(), 2):
		_clock_hands[i].rotation.z = -fmod(minutes, 720.0) / 720.0 * TAU
		_clock_hands[i+1].rotation.z = -fmod(minutes, 60.0) / 60.0 * TAU

# ==============================================================================
# 11. Glowing 3D GPS Waypoint Beacon
# ==============================================================================
func _build_waypoint_beacon() -> void:
	waypoint_beacon = Node3D.new()
	waypoint_beacon.name = "WaypointBeacon3D"
	waypoint_beacon.position = Vector3(-14.0, SIDEWALK_Y, -9.4)
	add_child(waypoint_beacon)

	beacon_beam = MeshInstance3D.new()
	beacon_beam.name = "SkyBeam"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.10
	cyl.bottom_radius = 0.18
	cyl.height = 34.0
	cyl.radial_segments = 24
	beacon_beam.mesh = cyl
	beacon_beam.position = Vector3(0.0, 21.0, 0.55)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.22, 0.88, 1.0, 0.16)
	bmat.emission_enabled = true
	bmat.emission = Color("#38bdf8")
	bmat.emission_energy_multiplier = 2.2
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beacon_beam.material_override = bmat
	waypoint_beacon.add_child(beacon_beam)

	beacon_ring = MeshInstance3D.new()
	beacon_ring.name = "GroundHalo"
	var tor := TorusMesh.new()
	tor.inner_radius = 0.54
	tor.outer_radius = 0.64
	tor.rings = 32
	tor.ring_segments = 12
	beacon_ring.mesh = tor
	beacon_ring.position = Vector3(0.0, 0.04, 0.55)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.82, 0.25, 0.65)
	rmat.emission_enabled = true
	rmat.emission = Color("#fbbf24")
	rmat.emission_energy_multiplier = 2.2
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beacon_ring.material_override = rmat
	waypoint_beacon.add_child(beacon_ring)

	beacon_label = _label3d("📍 TRỌ KHU A (PHÒNG 101)", 30, Color("#fde047"), true)
	beacon_label.pixel_size = 0.0046
	beacon_label.outline_size = 9
	beacon_label.position = Vector3(0.0, 14.5, 0.0)
	waypoint_beacon.add_child(beacon_label)

# ==============================================================================
# 11. Radar Minimap Landmarks & Building Footprints
# ==============================================================================
func _register_minimap_data() -> void:
	minimap_buildings = [
		{"pos": Vector2(-14.0, -14.0), "size": Vector2(10.4, 9.2), "color": Color("#d97742"), "label": "TRỌ KHU A"},
		{"pos": Vector2(13.5, -14.0), "size": Vector2(11.6, 8.6), "color": Color("#2e8b57"), "label": "MINA MART"},
		{"pos": Vector2(26.0, -14.0), "size": Vector2(8.2, 7.6), "color": Color("#9a5b3c"), "label": "CAFÉ"},
		{"pos": Vector2(-13.5, 14.0), "size": Vector2(10.4, 8.2), "color": Color("#dc4c40"), "label": "QUÁN PHỞ"},
		{"pos": Vector2(-26.0, 14.0), "size": Vector2(8.6, 7.6), "color": Color("#2b6cb0"), "label": "TECH 24/7"},
		{"pos": Vector2(15.0, 15.0), "size": Vector2(11.8, 8.6), "color": Color("#5b6b7d"), "label": "KHO VIỆC LÀM"},
	]

	minimap_landmarks = [
		{"id": "apt_a", "name": "Trọ Khu A (Phòng 101)", "short": "Trọ Khu A", "pos": Vector3(-14.0, SIDEWALK_Y, -9.4), "color": Color("#fbbf24"), "type": "apartment"},
		{"id": "shipping", "name": "Bưu Cục / Nhận Ship", "short": "Bưu Cục", "pos": Vector3(-7.6, SIDEWALK_Y, -8.4), "color": Color("#38bdf8"), "type": "shipping"},
		{"id": "rental_bike", "name": "Trạm Xe Máy Thuê", "short": "Xe Thuê", "pos": _rental_bike_spawn, "color": Color("#10b981"), "type": "bike"},
		{"id": "trash", "name": "Khu Thùng Rác", "short": "Thùng Rác", "pos": Vector3(-21.2, SIDEWALK_Y, -9.5), "color": Color("#a3e635"), "type": "trash"},
		{"id": "mina_mart", "name": "Mina Noodles Mart", "short": "Mina Mart", "pos": Vector3(11.6, SIDEWALK_Y, -9.1), "color": Color("#34d399"), "type": "shop"},
		{"id": "coffee", "name": "Margin Brew Café", "short": "Café", "pos": Vector3(26.0, SIDEWALK_Y, -9.2), "color": Color("#fb923c"), "type": "coffee"},
		{"id": "diner", "name": "Bếp Rita · Quán Phở", "short": "Bếp Rita", "pos": Vector3(-13.5, SIDEWALK_Y, 9.0), "color": Color("#f97316"), "type": "food"},
		{"id": "tech247", "name": "Tech 24/7", "short": "Tech 24/7", "pos": Vector3(-26.0, SIDEWALK_Y, 9.2), "color": Color("#60a5fa"), "type": "tech"},
		{"id": "warehouse", "name": "Sân việc Big Al", "short": "Sân Big Al", "pos": Vector3(15.0, SIDEWALK_Y, 9.4), "color": Color("#facc15"), "type": "warehouse"},
		{"id": "street_board", "name": "Quầy việc Big Al", "short": "Big Al", "pos": STREET_SHIFT_POINT, "color": Color("#e8aa59"), "type": "job"},
		{"id": "courtyard", "name": "Sân tròn Phố Trọ", "short": "Sân tròn", "pos": HOUSING_COURT, "color": Color("#dfb477"), "type": "courtyard"},
		{"id": "clock_plaza", "name": "Quảng trường Đồng Hồ", "short": "Đồng Hồ", "pos": CLOCK_PLAZA, "color": Color("#f2c985"), "type": "plaza"},
	]

# ==============================================================================
# Clean GLB Multi-Object Extractor & Geometry Helpers
# ==============================================================================
func _load_glb_template(glb_path: String) -> Node3D:
	if _glb_templates.has(glb_path):
		return _glb_templates[glb_path]
	if not ResourceLoader.exists(glb_path):
		return null
	var packed: PackedScene = load(glb_path)
	if not packed:
		return null
	var inst: Node = packed.instantiate()
	if inst is Node3D:
		_glb_templates[glb_path] = inst
		return inst
	inst.free()
	return null

func _spawn_glb_object(
	glb_path: String,
	obj_name: String,
	parent: Node3D,
	pos: Vector3,
	rot_y_deg: float = 0.0,
	scale_v: Vector3 = Vector3.ONE
) -> Node3D:
	var tpl := _load_glb_template(glb_path)
	if not tpl:
		return null

	var src: Node = null
	if obj_name == "" or tpl.name == obj_name:
		src = tpl
	else:
		for ch in tpl.get_children():
			if ch.name == obj_name:
				src = ch
				break
		if src == null:
			src = tpl.find_child(obj_name, true, false)

	if src == null or not (src is Node3D):
		return null

	var holder := Node3D.new()
	holder.name = obj_name + "_Inst"
	holder.position = pos
	holder.rotation_degrees.y = rot_y_deg
	holder.scale = scale_v
	parent.add_child(holder)

	var dup: Node3D = src.duplicate()
	dup.position = Vector3.ZERO
	holder.add_child(dup)
	return holder

func _terrace(key: String, parent: Node3D, pos: Vector3, yaw: float) -> void:
	var model := _spawn_glb_object(BAY_TERRACES, key, parent, pos, yaw)
	if not model:
		return
	if not _terrace_paint.shader:
		_terrace_paint.shader = preload("res://game/assets/harbor/bay_terraces.gdshader")
	for part in model.find_children("*", "MeshInstance3D", true, false):
		part.material_override = _terrace_paint
	# Street and pier ends of the row carry prints from the shop below.
	if key == "RepairFlats" or key == "BinderyFlat":
		var side := 1 if key == "RepairFlats" else -1
		_dressing.print_art(model, ShopDressing.BAY if side > 0 else ShopDressing.PIER,
				Vector3(side * 2.239, 1.786, -1.211), side * 90, Vector2(1.77, .9))


func _quay_model(key: String, parent: Node3D, pos: Vector3,
		source := "res://game/assets/harbor/quay.glb") -> Node3D:
	var model := _spawn_glb_object(source, key, parent, pos)
	if not _quay_paint.shader:
		_quay_paint.shader = preload("res://game/assets/harbor/quay.gdshader")
	for part in model.find_children("*", "MeshInstance3D", true, false):
		part.material_override = _quay_paint
	return model

func _build_apt_fallback(apt_root: Node3D) -> void:
	var brick := _mat(Color("#b66a50"), 0.84, 0.02)
	var plaster := _mat(Color("#e8dfd1"), 0.82, 0.02)
	var floor_m := _mat(Color("#9e8368"), 0.72, 0.04)
	_box(apt_root, "FB_Floor", Vector3(0, 0.02, 0), Vector3(10.2, 0.04, 9.0), floor_m, false)
	_box(apt_root, "FB_BackWall", Vector3(0, 1.6, -4.5), Vector3(10.4, 3.2, 0.25), brick, false)
	_box(apt_root, "FB_LeftWall", Vector3(-5.1, 1.6, 0), Vector3(0.25, 3.2, 9.2), brick, false)
	_box(apt_root, "FB_RightWall", Vector3(5.1, 1.6, 0), Vector3(0.25, 3.2, 9.2), brick, false)
	_box(apt_root, "FB_FrontL", Vector3(-3.05, 1.6, 4.5), Vector3(4.3, 3.2, 0.25), brick, false)
	_box(apt_root, "FB_FrontR", Vector3(3.05, 1.6, 4.5), Vector3(4.3, 3.2, 0.25), brick, false)
	_box(apt_root, "FB_Lintel", Vector3(0, 2.8, 4.5), Vector3(1.85, 0.8, 0.25), brick, false)
	_box(apt_root, "FB_Upper", Vector3(0, 7.6, 0), Vector3(10.4, 8.8, 9.2), plaster, false)

func _shopfront_sign(key: String, pos: Vector3, width: float, yaw: float) -> void:
	var holder := Node3D.new()
	holder.name = "ShopSign_%s" % key
	holder.position = pos
	holder.rotation_degrees.y = yaw
	add_child(holder)
	var sign_size := Vector2(width, width / 6.0)
	_box(holder, "EnamelFrame", Vector3.ZERO, Vector3(sign_size.x + 0.09, sign_size.y + 0.09, 0.09), _mat(Color("#242e2a"), 0.58, 0.22), false)
	var art: Texture2D = load(ASSET_DIR + "signs/%s.webp" % key)
	var material := StandardMaterial3D.new()
	material.albedo_texture = art
	material.roughness = 0.76
	material.emission_enabled = true
	material.emission_texture = art
	material.emission_energy_multiplier = 0.36
	var quad := QuadMesh.new()
	quad.size = sign_size
	var face := MeshInstance3D.new()
	face.mesh = quad
	face.position.z = 0.051
	face.material_override = material
	holder.add_child(face)


func _add_glowing_sign(
	parent: Node3D,
	text_val: String,
	pos: Vector3,
	panel_size: Vector2,
	bg_col: Color,
	text_col: Color,
	font_sz: int,
	rot_y_deg: float
) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = rot_y_deg
	parent.add_child(holder)

	var frame_mat := _mat(text_col.darkened(0.25), 0.35, 0.35, text_col, 0.45)
	var bg_mat := _mat(bg_col, 0.45, 0.15, bg_col.lightened(0.15), 0.22)
	_box(holder, "SignBorder", Vector3(0, 0, -0.02), Vector3(panel_size.x + 0.14, panel_size.y + 0.14, 0.08), frame_mat, false)
	_box(holder, "SignFace", Vector3(0, 0, 0.01), Vector3(panel_size.x, panel_size.y, 0.06), bg_mat, false)

	var lbl: Label3D
	if text_val == "SHOP_EXIT":
		lbl = ShopSign.new(text_val, panel_size.x - .12, font_sz, text_col)
		lbl.name = "ShopExit"
	else:
		lbl = _label3d(text_val, font_sz, text_col, false)
	lbl.position = Vector3(0.0, 0.0, 0.06)
	holder.add_child(lbl)

func _add_floating_tag(parent: Node3D, text_val: String, pos: Vector3, tint: Color) -> void:
	var lbl := _label3d(text_val, 24, tint, true)
	lbl.pixel_size = 0.0034
	lbl.outline_size = 8
	lbl.position = pos
	parent.add_child(lbl)

func _add_omni_light(parent: Node3D, nm: String, pos: Vector3, col: Color, energy: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = nm
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	parent.add_child(l)
	return l

func _add_collider_box(parent: Node3D, nm: String, pos: Vector3, dims: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = nm
	body.collision_layer = 1
	body.position = pos
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = dims
	col.shape = sh
	body.add_child(col)
	parent.add_child(body)
	return body

func _add_invisible_wall(nm: String, pos: Vector3, dims: Vector3) -> void:
	_add_collider_box(self, nm, pos, dims)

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
		var sh := BoxShape3D.new()
		sh.size = dims
		col.shape = sh
		body.add_child(col)
		return body
	mi.position = pos
	parent.add_child(mi)
	return mi

func _add_collider_cylinder(parent: Node3D, nm: String, pos: Vector3, radius: float, height: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = nm
	body.collision_layer = 1
	body.position = pos
	parent.add_child(body)
	var col := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = height
	col.shape = sh
	body.add_child(col)
	return body

func _cyl(parent: Node3D, nm: String, pos: Vector3, radius: float, height: float, mat: Material, solid: bool = false) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mi.mesh = cm
	mi.material_override = mat
	if solid:
		var body := _add_collider_cylinder(parent, nm + "_Body", pos, radius, height)
		body.add_child(mi)
		return body
	mi.position = pos
	parent.add_child(mi)
	return mi

func _label3d(text_val: String, sz: int, tint: Color, bill: bool) -> Label3D:
	var l := Label3D.new()
	l.text = text_val
	l.font_size = sz
	l.pixel_size = 0.0040
	l.modulate = tint
	l.outline_size = 6
	l.outline_modulate = Color("#080d14")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED if bill else BaseMaterial3D.BILLBOARD_DISABLED
	return l

func _textured_mat(tex_path: String, fallback_col: Color, rough: float, metal: float, uv_sc: Vector3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = rough
	m.metallic = metal
	if ResourceLoader.exists(tex_path):
		var tex: Texture2D = load(tex_path)
		if tex:
			m.albedo_texture = tex
			m.albedo_color = Color(0.96, 0.96, 0.96)
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = uv_sc
			return m
	m.albedo_color = fallback_col
	return m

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
