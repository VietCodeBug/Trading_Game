class_name RigTestArena
extends Node3D

signal interact_target_changed(prompt: String, target_id: String)

const GRID_SHADER := """
shader_type spatial;
render_mode cull_back;

uniform vec3 tile_a : source_color = vec3(0.84, 0.86, 0.89);
uniform vec3 tile_b : source_color = vec3(0.75, 0.78, 0.82);
uniform vec3 line_major : source_color = vec3(0.45, 0.51, 0.58);
uniform vec3 line_minor : source_color = vec3(0.64, 0.68, 0.73);
uniform vec3 axis_x_col : source_color = vec3(0.86, 0.30, 0.30);
uniform vec3 axis_z_col : source_color = vec3(0.24, 0.52, 0.88);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 tile = floor(p);
	float checker = mod(tile.x + tile.y, 2.0);
	vec3 col = mix(tile_a, tile_b, checker);

	vec2 sub = abs(fract(p * 4.0 - 0.5) - 0.5) / fwidth(p * 4.0);
	float minor_line = 1.0 - min(min(sub.x, sub.y), 1.0);
	col = mix(col, line_minor, minor_line * 0.45);

	vec2 maj = abs(fract(p - 0.5) - 0.5) / fwidth(p);
	float major_line = 1.0 - min(min(maj.x, maj.y), 1.0);
	col = mix(col, line_major, major_line * 0.75);

	float dist_origin = length(p);
	if (abs(p.y) < 0.035 && abs(p.x) < 12.0) {
		col = mix(col, axis_x_col, 0.7);
	}
	if (abs(p.x) < 0.035 && abs(p.y) < 12.0) {
		col = mix(col, axis_z_col, 0.7);
	}
	float fade = smoothstep(14.0, 26.0, dist_origin);
	col = mix(col, vec3(0.76, 0.79, 0.83), fade);

	ALBEDO = col;
	ROUGHNESS = 0.86;
	METALLIC = 0.02;
}
"""

var seat_anchor: Node3D
var keyboard_keys: Array[Dictionary] = []
var key_pulse_timers: Array[float] = []
var prop_pedestals: Dictionary = {}
var interactables: Array[Dictionary] = []
var chart_bars: Array[MeshInstance3D] = []
var chart_time := 0.0
var nearest_target_id := ""
var nearest_prompt := ""

func _ready() -> void:
	_setup_lighting_and_sky()
	_build_floor_and_bounds()
	_build_height_ruler_wall()
	_build_typing_desk_station()
	_build_props_station()
	_build_movement_course()

func _process(delta: float) -> void:
	# Animate pressed keycaps bouncing back and dimming glow
	for i in keyboard_keys.size():
		if key_pulse_timers[i] > 0.0:
			key_pulse_timers[i] = maxf(0.0, key_pulse_timers[i] - delta * 5.2)
			var t := key_pulse_timers[i]
			var entry := keyboard_keys[i]
			var mesh_node: MeshInstance3D = entry.node
			var base_y: float = entry.base_y
			mesh_node.position.y = base_y - 0.0055 * t
			var mat: StandardMaterial3D = entry.mat
			mat.emission_energy_multiplier = 2.4 * t
			mat.albedo_color = Color("#242b36").lerp(Color("#47e5ff"), t * 0.85)
		else:
			var entry := keyboard_keys[i]
			var mesh_node: MeshInstance3D = entry.node
			mesh_node.position.y = entry.base_y

	# Subtle live animation on trading monitor candlestick bars
	chart_time += delta
	for i in chart_bars.size():
		var bar := chart_bars[i]
		var wave := 0.55 + 0.45 * sin(chart_time * 1.4 + float(i) * 0.55)
		bar.scale.y = lerpf(0.35, 1.35, wave)

func trigger_keyboard_finger(finger_slot: int) -> void:
	# finger_slot: 0..4 left pinky..thumb, 5..9 right thumb..pinky
	if keyboard_keys.is_empty():
		return
	var candidates: Array[int] = []
	for i in keyboard_keys.size():
		if int(keyboard_keys[i].finger_slot) == finger_slot:
			candidates.append(i)
	if candidates.is_empty():
		return
	var pick := candidates[randi() % candidates.size()]
	key_pulse_timers[pick] = 1.0

func set_prop_visible_on_table(prop_id: String, shown: bool) -> void:
	for key in prop_pedestals.keys():
		var node: Node3D = prop_pedestals[key]
		if key == prop_id:
			node.visible = shown
		elif not shown:
			# Ensure other props stay visible when one is equipped
			node.visible = true

func show_all_table_props() -> void:
	for key in prop_pedestals.keys():
		var node: Node3D = prop_pedestals[key]
		node.visible = true

func update_nearest_interactable(player_pos: Vector3, is_seated: bool) -> void:
	var best_id := ""
	var best_prompt := ""
	var best_dist := 1.65
	if is_seated:
		best_id = "stand_up"
		best_prompt = "[E] Đứng dậy khỏi bàn gõ phím   |   [V] Đổi góc nhìn 1st / 3rd / Soi tay"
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
	if seat_anchor:
		return seat_anchor.global_transform
	return Transform3D.IDENTITY

# ==============================================================================
# Environment & Lighting
# ==============================================================================
func _setup_lighting_and_sky() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#4d7ca8")
	sky_mat.sky_horizon_color = Color("#d8e4f0")
	sky_mat.ground_bottom_color = Color("#636c77")
	sky_mat.ground_horizon_color = Color("#b8c4d0")
	sky_mat.sun_angle_max = 18.0

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.72
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 0.45
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.12

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

	# Key directional light (warm daylight, crisp shadows)
	var sun := DirectionalLight3D.new()
	sun.name = "KeySun"
	sun.light_color = Color("#fff4e4")
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	sun.shadow_bias = 0.025
	sun.directional_shadow_max_distance = 38.0
	sun.position = Vector3(6.0, 12.0, 8.0)
	add_child(sun)
	sun.look_at(Vector3.ZERO, Vector3.UP)

	# Cool fill/rim directional light so skin & hands read clearly from all angles
	var rim := DirectionalLight3D.new()
	rim.name = "RimFill"
	rim.light_color = Color("#b9d8ff")
	rim.light_energy = 0.52
	rim.shadow_enabled = false
	rim.position = Vector3(-8.0, 6.0, -7.0)
	add_child(rim)
	rim.look_at(Vector3.ZERO, Vector3.UP)

	# Dedicated soft studio light over desk & prop zones for hand inspection
	var studio_light := OmniLight3D.new()
	studio_light.name = "StudioHandLight"
	studio_light.position = Vector3(0.0, 2.9, -2.5)
	studio_light.light_color = Color("#fff8ee")
	studio_light.light_energy = 1.05
	studio_light.omni_range = 10.0
	add_child(studio_light)

# ==============================================================================
# Floor, Perimeter & Calibration Ruler
# ==============================================================================
func _build_floor_and_bounds() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.name = "TestFloor"
	floor_body.collision_layer = 1
	add_child(floor_body)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40.0, 40.0)
	floor_mesh.mesh = plane
	var shader := Shader.new()
	shader.code = GRID_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	floor_mesh.material_override = mat
	floor_body.add_child(floor_mesh)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40.0, 0.5, 40.0)
	col.shape = box
	col.position = Vector3(0.0, -0.25, 0.0)
	floor_body.add_child(col)

	# Low perimeter curb rails so character doesn't walk into void
	var rail_mat := _make_mat(Color("#54606e"), 0.65, 0.15)
	var half := 16.0
	var walls := [
		[Vector3(0, 0.25, -half), Vector3(half * 2.0, 0.5, 0.3)],
		[Vector3(0, 0.25, half), Vector3(half * 2.0, 0.5, 0.3)],
		[Vector3(-half, 0.25, 0), Vector3(0.3, 0.5, half * 2.0)],
		[Vector3(half, 0.25, 0), Vector3(0.3, 0.5, half * 2.0)],
	]
	for w in walls:
		_add_static_box("Perimeter", w[0], w[1], rail_mat)

func _build_height_ruler_wall() -> void:
	# Clean studio backdrop wall right behind spawn-front with 0.5m..2.0m height lines
	var root := Node3D.new()
	root.name = "HeightRulerWall"
	root.position = Vector3(0.0, 0.0, -6.5)
	add_child(root)

	var wall_mat := _make_mat(Color("#2d3540"), 0.85, 0.05)
	_add_static_box_to(root, "Backdrop", Vector3(0.0, 1.35, 0.0), Vector3(6.4, 2.7, 0.2), wall_mat)

	var line_mat := _make_mat(Color("#79a8d6"), 0.4, 0.0, Color("#4ea8ff"), 0.6)
	var accent_mat := _make_mat(Color("#f7c948"), 0.3, 0.0, Color("#f7c948"), 0.8)

	for h_cm in [50, 100, 150, 190, 200]:
		var h := float(h_cm) / 100.0
		var strip := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(6.2, 0.018 if h_cm != 190 else 0.026, 0.02)
		strip.mesh = bm
		strip.material_override = accent_mat if h_cm == 190 else line_mat
		strip.position = Vector3(0.0, h, 0.11)
		root.add_child(strip)

		var lbl := _make_label3d("%.2fm" % h, 26, Color("#ffd966") if h_cm == 190 else Color("#c9e1ff"))
		lbl.position = Vector3(-2.75, h + 0.07, 0.13)
		root.add_child(lbl)

	var title := _make_label3d("PHÒNG TEST RIG 3D — 52 BONES / 30 FINGER BONES", 36, Color("#ffffff"))
	title.position = Vector3(0.0, 2.42, 0.13)
	root.add_child(title)

# ==============================================================================
# Zone 1: Typing & Trading Desk Station (Bàn Gõ Phím)
# ==============================================================================
func _build_typing_desk_station() -> void:
	var station := Node3D.new()
	station.name = "TypingDeskStation"
	station.position = Vector3(-2.4, 0.0, -3.4)
	add_child(station)

	var wood_mat := _make_mat(Color("#7a553a"), 0.62, 0.05)
	var metal_mat := _make_mat(Color("#252a32"), 0.4, 0.75)
	var monitor_body_mat := _make_mat(Color("#191e26"), 0.45, 0.4)
	var screen_bg_mat := _make_mat(Color("#0c141d"), 0.2, 0.1, Color("#0d2236"), 0.85)
	var pad_mat := _make_mat(Color("#1b212b"), 0.9, 0.02)

	# Desk top at Y = 0.74m (thickness 0.04m -> center at 0.72m)
	_add_static_box_to(station, "DeskTop", Vector3(0.0, 0.72, 0.0), Vector3(1.56, 0.04, 0.78), wood_mat)
	# Desk legs
	for lx in [-0.70, 0.70]:
		for lz in [-0.32, 0.32]:
			_add_static_box_to(station, "DeskLeg", Vector3(lx, 0.35, lz), Vector3(0.05, 0.70, 0.05), metal_mat)

	# Desk mat / mousepad
	_add_visual_box(station, "DeskMat", Vector3(0.04, 0.743, 0.12), Vector3(0.88, 0.006, 0.34), pad_mat)

	# Mechanical Keyboard positioned at Z = +0.16 (local to desk)
	# Character will sit at Z = +0.62 facing -Z (towards desk!)
	# Distance from seat center (Z=+0.62) to keyboard center (Z=+0.16) = 0.46m -> right under arched fingertips!
	var kb_root := Node3D.new()
	kb_root.name = "MechanicalKeyboard"
	kb_root.position = Vector3(-0.04, 0.746, 0.16)
	station.add_child(kb_root)

	var kb_case_mat := _make_mat(Color("#1e242e"), 0.45, 0.35)
	_add_visual_box(kb_root, "KeyboardCase", Vector3(0.0, 0.009, 0.0), Vector3(0.44, 0.018, 0.155), kb_case_mat)

	# Build 4 rows of responsive glowing keycaps mapped to finger slots 0..9!
	var row_z := [-0.048, -0.018, 0.012, 0.042]
	var cols := 12
	var start_x := -0.185
	var step_x := 0.0335
	for r in 4:
		for c in cols:
			var is_space_row := (r == 3 and c >= 3 and c <= 8)
			if is_space_row and c != 5:
				continue
			var key_mesh := MeshInstance3D.new()
			var bm := BoxMesh.new()
			if is_space_row:
				bm.size = Vector3(0.185, 0.011, 0.024)
			else:
				bm.size = Vector3(0.026, 0.011, 0.024)
			key_mesh.mesh = bm
			var kmat := StandardMaterial3D.new()
			kmat.albedo_color = Color("#242b36")
			kmat.roughness = 0.42
			kmat.emission_enabled = true
			kmat.emission = Color("#3de0ff")
			kmat.emission_energy_multiplier = 0.0
			key_mesh.material_override = kmat

			var kx := 0.0 if is_space_row else (start_x + float(c) * step_x)
			var ky := 0.022
			key_mesh.position = Vector3(kx, ky, row_z[r])
			kb_root.add_child(key_mesh)

			# Map column to finger slot: 0=LPinky,1=LRing,2=LMid,3=LIdx,4=LThumb, 5=RThumb,6=RIdx,7=RMid,8=RRing,9=RPinky
			var fslot := 4
			if is_space_row:
				fslot = 4 if randi() % 2 == 0 else 5
			elif c <= 1:
				fslot = 0
			elif c == 2:
				fslot = 1
			elif c == 3:
				fslot = 2
			elif c <= 5:
				fslot = 3
			elif c <= 7:
				fslot = 6
			elif c == 8:
				fslot = 7
			elif c == 9:
				fslot = 8
			else:
				fslot = 9

			keyboard_keys.append({
				"node": key_mesh,
				"mat": kmat,
				"base_y": ky,
				"finger_slot": fslot,
			})
			key_pulse_timers.append(0.0)

	# Mouse next to keyboard
	var mouse_mat := _make_mat(Color("#2a313d"), 0.32, 0.25)
	_add_visual_box(station, "Mouse", Vector3(0.32, 0.762, 0.16), Vector3(0.068, 0.032, 0.112), mouse_mat)
	var mouse_wheel_mat := _make_mat(Color("#47e5ff"), 0.3, 0.1, Color("#47e5ff"), 1.2)
	_add_visual_box(station, "MouseLED", Vector3(0.32, 0.778, 0.13), Vector3(0.012, 0.008, 0.026), mouse_wheel_mat)

	# Dual Monitor Trading Display
	_add_visual_box(station, "MonitorStand", Vector3(0.0, 0.87, -0.22), Vector3(0.07, 0.26, 0.06), metal_mat)
	_add_visual_box(station, "MonitorBase", Vector3(0.0, 0.752, -0.20), Vector3(0.30, 0.024, 0.18), metal_mat)
	_add_visual_box(station, "MonitorFrame", Vector3(0.0, 1.12, -0.18), Vector3(0.92, 0.48, 0.035), monitor_body_mat)
	_add_visual_box(station, "MonitorScreen", Vector3(0.0, 1.12, -0.158), Vector3(0.86, 0.42, 0.008), screen_bg_mat)

	# Glowing candlestick bars on monitor screen
	var green_mat := _make_mat(Color("#22d47b"), 0.3, 0.0, Color("#22d47b"), 1.3)
	var red_mat := _make_mat(Color("#f05454"), 0.3, 0.0, Color("#f05454"), 1.3)
	for i in 14:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.032, 0.18, 0.01)
		bar.mesh = bm
		bar.material_override = green_mat if (i % 3 != 0) else red_mat
		bar.position = Vector3(-0.36 + float(i) * 0.055, 1.07 + sin(float(i) * 0.7) * 0.05, -0.151)
		station.add_child(bar)
		chart_bars.append(bar)

	# Office Chair (visual only — no collision blocking seating!)
	var chair_mat := _make_mat(Color("#26303d"), 0.75, 0.1)
	var chair_z := 0.62
	_add_visual_box(station, "ChairSeat", Vector3(0.0, 0.45, chair_z), Vector3(0.46, 0.06, 0.46), chair_mat)
	_add_visual_box(station, "ChairBack", Vector3(0.0, 0.76, chair_z + 0.22), Vector3(0.44, 0.56, 0.06), chair_mat)
	_add_visual_box(station, "ChairPost", Vector3(0.0, 0.23, chair_z), Vector3(0.06, 0.42, 0.06), metal_mat)
	_add_visual_box(station, "ChairBase1", Vector3(0.0, 0.04, chair_z), Vector3(0.50, 0.04, 0.06), metal_mat)
	_add_visual_box(station, "ChairBase2", Vector3(0.0, 0.04, chair_z), Vector3(0.06, 0.04, 0.50), metal_mat)

	# Seat anchor: character root sits at (0, 0, chair_z), facing -Z toward desk (model +Z points toward desk -> yaw = PI!)
	seat_anchor = Node3D.new()
	seat_anchor.name = "SeatAnchor"
	seat_anchor.position = Vector3(-0.04, 0.0, chair_z)
	# Godot forward -Z; seat_anchor -Z points toward desk (-Z local = identity rotation)
	station.add_child(seat_anchor)

	var sign_lbl := _make_label3d("KHU TEST GÕ PHÍM — [E] Ngồi xuống bàn", 24, Color("#7fe8ff"), false)
	sign_lbl.position = Vector3(0.0, 1.54, -0.15)
	station.add_child(sign_lbl)

	interactables.append({
		"id": "sit_desk",
		"pos": station.position + Vector3(0.0, 0.0, 0.88),
		"prompt": "[E] Ngồi vào bàn test gõ phím (10 ngón)",
	})

# ==============================================================================
# Zone 2: Holdable Props Counter (Quầy Cầm Đồ)
# ==============================================================================
func _build_props_station() -> void:
	var station := Node3D.new()
	station.name = "PropsStation"
	station.position = Vector3(2.4, 0.0, -3.4)
	add_child(station)

	var table_mat := _make_mat(Color("#5c6773"), 0.55, 0.15)
	var leg_mat := _make_mat(Color("#252a32"), 0.4, 0.75)
	var pad_mat := _make_mat(Color("#283445"), 0.35, 0.2, Color("#3aa8ff"), 0.25)

	_add_static_box_to(station, "PropCounter", Vector3(0.0, 0.78, 0.0), Vector3(2.9, 0.06, 0.72), table_mat)
	for lx in [-1.35, 1.35]:
		for lz in [-0.28, 0.28]:
			_add_static_box_to(station, "CounterLeg", Vector3(lx, 0.38, lz), Vector3(0.06, 0.76, 0.06), leg_mat)

	var title := _make_label3d("KHU TEST CẦM ĐỒ VẬT — Lại gần bấm [E]", 24, Color("#ffd166"), false)
	title.position = Vector3(0.0, 1.54, -0.1)
	station.add_child(title)

	var defs := [
		["scanner", "Máy Scan 3D", -1.15],
		["phone", "Điện thoại", -0.69],
		["mug", "Cốc cà phê", -0.23],
		["pen", "Bút bi", 0.23],
		["can", "Lon nước", 0.69],
		["box", "Hộp (2 tay)", 1.15],
	]
	for d in defs:
		var prop_id: String = d[0]
		var label_text: String = d[1]
		var px: float = d[2]

		_add_visual_box(station, "Pad_" + prop_id, Vector3(px, 0.816, 0.04), Vector3(0.32, 0.012, 0.32), pad_mat)

		var prop_node := create_prop_mesh(prop_id)
		prop_node.name = "TableProp_" + prop_id
		prop_node.position = Vector3(px, 0.825, 0.04)
		station.add_child(prop_node)
		prop_pedestals[prop_id] = prop_node

		var plbl := _make_label3d(label_text, 16, Color("#f2f6fa"), false)
		plbl.pixel_size = 0.0024
		plbl.position = Vector3(px, 1.12, 0.04)
		station.add_child(plbl)

		interactables.append({
			"id": "prop:" + prop_id,
			"pos": station.position + Vector3(px, 0.0, 0.75),
			"prompt": "[E] Cầm: %s" % label_text,
		})

# Reusable 3D prop mesh factory (shared by table pedestals and character hand sockets!)
static var _cached_scanner_scene: PackedScene

static func create_prop_mesh(prop_id: String) -> Node3D:
	var root := Node3D.new()
	match prop_id:
		"scanner":
			# User's actual 3D SCAN model (res://3D/SCAN/base_high_pbr.glb), scaled cleanly to handheld size!
			if not _cached_scanner_scene:
				_cached_scanner_scene = load("res://3D/SCAN/base_high_pbr.glb")
			if _cached_scanner_scene:
				var scan_inst: Node3D = _cached_scanner_scene.instantiate()
				scan_inst.name = "ScannerModel"
				scan_inst.scale = Vector3(0.115, 0.115, 0.115)
				root.add_child(scan_inst)
			# Sleek translucent glowing red barcode laser beam (toggled live when scanning / left-clicking!)
			var beam := MeshInstance3D.new()
			beam.name = "ScanLaserBeam"
			var bm := BoxMesh.new()
			bm.size = Vector3(0.055, 0.0025, 0.62)
			beam.mesh = bm
			beam.position = Vector3(0.0, 0.168, 0.37)
			var bmat := _make_mat_static(Color(1.0, 0.12, 0.12, 0.48), 0.1, 0.0, Color("#ff2222"), 2.8)
			bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			beam.material_override = bmat
			beam.visible = false
			root.add_child(beam)

		"mug":
			var body := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.042
			cyl.bottom_radius = 0.038
			cyl.height = 0.105
			body.mesh = cyl
			body.position = Vector3(0, 0.052, 0)
			body.material_override = _make_mat_static(Color("#f4efe6"), 0.25, 0.05)
			root.add_child(body)

			var coffee := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = 0.036
			cc.bottom_radius = 0.036
			cc.height = 0.006
			coffee.mesh = cc
			coffee.position = Vector3(0, 0.104, 0)
			coffee.material_override = _make_mat_static(Color("#361f12"), 0.16, 0.0)
			root.add_child(coffee)

			var handle := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = 0.018
			tor.outer_radius = 0.032
			handle.mesh = tor
			handle.rotation_degrees = Vector3(90, 0, 0)
			handle.position = Vector3(0.045, 0.055, 0)
			handle.material_override = _make_mat_static(Color("#d96b43"), 0.3, 0.05)
			root.add_child(handle)

		"phone":
			var case_mesh := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.076, 0.156, 0.010)
			case_mesh.mesh = bm
			case_mesh.position = Vector3(0, 0.078, 0)
			case_mesh.material_override = _make_mat_static(Color("#1d232e"), 0.25, 0.72)
			root.add_child(case_mesh)

			var screen := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.068, 0.144, 0.003)
			screen.mesh = sm
			screen.position = Vector3(0, 0.078, 0.005)
			screen.material_override = _make_mat_static(Color("#0e1c2b"), 0.12, 0.0, Color("#15354f"), 1.0)
			root.add_child(screen)

			# Mini candlestick chart bars right on the phone trading screen!
			for bi in 5:
				var cb := MeshInstance3D.new()
				var cm := BoxMesh.new()
				cm.size = Vector3(0.008, 0.024 + float((bi * 7) % 4) * 0.012, 0.002)
				cb.mesh = cm
				cb.position = Vector3(-0.022 + float(bi) * 0.011, 0.078 + (0.008 if bi % 2 == 0 else -0.006), 0.0072)
				var col := Color("#22e585") if bi != 2 else Color("#ff5252")
				cb.material_override = _make_mat_static(col, 0.2, 0.0, col, 1.8)
				root.add_child(cb)

			# Rear camera island so phone looks authentic from 3rd-person / close-up back view too!
			var cam_bump := MeshInstance3D.new()
			var cbm := BoxMesh.new()
			cbm.size = Vector3(0.026, 0.028, 0.004)
			cam_bump.mesh = cbm
			cam_bump.position = Vector3(-0.018, 0.130, -0.006)
			cam_bump.material_override = _make_mat_static(Color("#10141c"), 0.15, 0.8)
			root.add_child(cam_bump)

		"pen":
			var barrel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.0065
			cyl.bottom_radius = 0.0065
			cyl.height = 0.16
			barrel.mesh = cyl
			barrel.position = Vector3(0, 0.08, 0)
			barrel.material_override = _make_mat_static(Color("#1e56a0"), 0.28, 0.3)
			root.add_child(barrel)

			var tip := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.001
			cone.bottom_radius = 0.0065
			cone.height = 0.025
			tip.mesh = cone
			tip.position = Vector3(0, 0.172, 0)
			tip.material_override = _make_mat_static(Color("#d4af37"), 0.25, 0.85)
			root.add_child(tip)

		"can":
			var can_mesh := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.034
			cyl.bottom_radius = 0.034
			cyl.height = 0.13
			can_mesh.mesh = cyl
			can_mesh.position = Vector3(0, 0.065, 0)
			can_mesh.material_override = _make_mat_static(Color("#16a085"), 0.22, 0.65)
			root.add_child(can_mesh)

			var top_rim := MeshInstance3D.new()
			var rim := CylinderMesh.new()
			rim.top_radius = 0.032
			rim.bottom_radius = 0.034
			rim.height = 0.012
			top_rim.mesh = rim
			top_rim.position = Vector3(0, 0.132, 0)
			top_rim.material_override = _make_mat_static(Color("#dce3ea"), 0.2, 0.9)
			root.add_child(top_rim)

		"box":
			var box_mesh := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.32, 0.22, 0.26)
			box_mesh.mesh = bm
			box_mesh.position = Vector3(0, 0.11, 0)
			box_mesh.material_override = _make_mat_static(Color("#c49a6c"), 0.82, 0.0)
			root.add_child(box_mesh)

			var tape := MeshInstance3D.new()
			var tm := BoxMesh.new()
			tm.size = Vector3(0.325, 0.025, 0.05)
			tape.mesh = tm
			tape.position = Vector3(0, 0.215, 0)
			tape.material_override = _make_mat_static(Color("#e8d3a2"), 0.55, 0.0)
			root.add_child(tape)

		"broom":
			var pole := MeshInstance3D.new()
			var pc := CylinderMesh.new()
			pc.top_radius = 0.015
			pc.bottom_radius = 0.015
			pc.height = 1.25
			pole.mesh = pc
			pole.position = Vector3(0, 0.0, 0)
			pole.material_override = _make_mat_static(Color("#a47548"), 0.72, 0.0)
			root.add_child(pole)

			var head := MeshInstance3D.new()
			var hb := BoxMesh.new()
			hb.size = Vector3(0.28, 0.14, 0.05)
			head.mesh = hb
			head.position = Vector3(0, -0.64, 0)
			head.material_override = _make_mat_static(Color("#d4a448"), 0.88, 0.0)
			root.add_child(head)

		"trash_bag":
			var bag := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.18
			sp.height = 0.42
			bag.mesh = sp
			bag.position = Vector3(0, -0.24, 0)
			bag.material_override = _make_mat_static(Color("#252a32"), 0.42, 0.12)
			root.add_child(bag)

		"plate":
			var pl := MeshInstance3D.new()
			var pc := CylinderMesh.new()
			pc.top_radius = 0.13
			pc.bottom_radius = 0.11
			pc.height = 0.018
			pl.mesh = pc
			pl.material_override = _make_mat_static(Color("#f4f7fa"), 0.22, 0.05)
			root.add_child(pl)

		"brick":
			var br := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(0.24, 0.09, 0.12)
			br.mesh = bb
			br.position = Vector3(0, 0.045, 0)
			br.material_override = _make_mat_static(Color("#b85238"), 0.88, 0.0)
			root.add_child(br)

		"screwdriver":
			var grip := MeshInstance3D.new()
			var gc := CylinderMesh.new()
			gc.top_radius = 0.014
			gc.bottom_radius = 0.013
			gc.height = 0.095
			grip.mesh = gc
			grip.position = Vector3(0, 0.045, 0)
			grip.material_override = _make_mat_static(Color("#e67e22"), 0.42, 0.05)
			root.add_child(grip)

			var shaft := MeshInstance3D.new()
			var sc := CylinderMesh.new()
			sc.top_radius = 0.0035
			sc.bottom_radius = 0.0035
			sc.height = 0.12
			shaft.mesh = sc
			shaft.position = Vector3(0, 0.15, 0)
			shaft.material_override = _make_mat_static(Color("#cfd8e3"), 0.2, 0.9)
			root.add_child(shaft)

		"bowl":
			var bw := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = 0.092
			bc.bottom_radius = 0.055
			bc.height = 0.072
			bw.mesh = bc
			bw.position = Vector3(0, 0.036, 0)
			bw.material_override = _make_mat_static(Color("#d94f3d"), 0.35, 0.05)
			root.add_child(bw)

			var noodle := MeshInstance3D.new()
			var nc := CylinderMesh.new()
			nc.top_radius = 0.082
			nc.bottom_radius = 0.082
			nc.height = 0.012
			noodle.mesh = nc
			noodle.position = Vector3(0, 0.068, 0)
			noodle.material_override = _make_mat_static(Color("#f2d06b"), 0.65, 0.0)
			root.add_child(noodle)
	return root

# ==============================================================================
# Zone 3: Movement, Stairs, Ramp, Jump Blocks & Slalom Course
# ==============================================================================
func _build_movement_course() -> void:
	var course := Node3D.new()
	course.name = "MovementCourse"
	add_child(course)

	var concrete_mat := _make_mat(Color("#707a85"), 0.82, 0.05)
	var accent_orange := _make_mat(Color("#e67e22"), 0.45, 0.1)
	var accent_teal := _make_mat(Color("#2a9d8f"), 0.5, 0.1)
	var step_mat := _make_mat(Color("#5b6878"), 0.72, 0.08)

	# 1. Staircase + Raised Platform + Ramp on the LEFT side (x = -7.5)
	var stair_x := -7.2
	for i in 8:
		var h := float(i + 1) * 0.18
		_add_static_box_to(course, "Step_%d" % i, Vector3(stair_x, h * 0.5, 2.0 - float(i) * 0.38), Vector3(2.2, h, 0.38), step_mat)

	# Raised platform at y = 1.44
	_add_static_box_to(course, "Platform", Vector3(stair_x, 0.72, -2.2), Vector3(2.8, 1.44, 2.8), concrete_mat)

	# Smooth ramp descending toward +X from platform
	var ramp_body := StaticBody3D.new()
	ramp_body.name = "TestRamp"
	ramp_body.collision_layer = 1
	ramp_body.position = Vector3(stair_x, 0.65, -5.6)
	ramp_body.rotation_degrees = Vector3(19.0, 0.0, 0.0)
	course.add_child(ramp_body)
	var ramp_mesh := MeshInstance3D.new()
	var rbox := BoxMesh.new()
	rbox.size = Vector3(2.2, 0.22, 4.4)
	ramp_mesh.mesh = rbox
	ramp_mesh.material_override = accent_teal
	ramp_body.add_child(ramp_mesh)
	var rcol := CollisionShape3D.new()
	var rshape := BoxShape3D.new()
	rshape.size = rbox.size
	rcol.shape = rshape
	ramp_body.add_child(rcol)

	var stair_lbl := _make_label3d("CẦU THANG & DỐC\nTest đi bộ / leo dốc", 28, Color("#96f2d7"))
	stair_lbl.position = Vector3(stair_x, 2.35, -2.2)
	course.add_child(stair_lbl)

	# 2. Jump Blocks on the RIGHT side (x = +6.8)
	var jump_heights := [0.40, 0.75, 1.10]
	for i in jump_heights.size():
		var jh: float = jump_heights[i]
		_add_static_box_to(course, "JumpBlock_%d" % i, Vector3(6.8, jh * 0.5, -1.6 + float(i) * 2.1), Vector3(1.6, jh, 1.5), accent_orange if i % 2 == 0 else concrete_mat)
		var jlbl := _make_label3d("Cao %.2fm" % jh, 22, Color("#fff3d6"))
		jlbl.position = Vector3(6.8, jh + 0.32, -1.6 + float(i) * 2.1)
		course.add_child(jlbl)

	var jump_title := _make_label3d("KHU TEST NHẢY [Space]", 28, Color("#ffb74d"))
	jump_title.position = Vector3(6.8, 2.2, 0.5)
	course.add_child(jump_title)

	# 3. Slalom Cones / Pillars behind spawn (z = +4.2) for turning & sprint testing
	var cone_mat := _make_mat(Color("#ef5350"), 0.4, 0.1)
	var stripe_mat := _make_mat(Color("#f5f7fa"), 0.4, 0.05)
	for i in 5:
		var cx := -4.4 + float(i) * 2.2
		var cz := 4.8 + (0.6 if i % 2 == 0 else -0.6)
		var pylon := StaticBody3D.new()
		pylon.name = "SlalomPylon_%d" % i
		pylon.collision_layer = 1
		pylon.position = Vector3(cx, 0.0, cz)
		course.add_child(pylon)

		var cm := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.07
		cyl.bottom_radius = 0.24
		cyl.height = 0.85
		cm.mesh = cyl
		cm.position = Vector3(0, 0.425, 0)
		cm.material_override = cone_mat
		pylon.add_child(cm)

		var band := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 0.145
		bc.bottom_radius = 0.18
		bc.height = 0.16
		band.mesh = bc
		band.position = Vector3(0, 0.48, 0)
		band.material_override = stripe_mat
		pylon.add_child(band)

		var pcol := CollisionShape3D.new()
		var pshape := CylinderShape3D.new()
		pshape.radius = 0.22
		pshape.height = 0.85
		pcol.shape = pshape
		pcol.position = Vector3(0, 0.425, 0)
		pylon.add_child(pcol)

	var slalom_lbl := _make_label3d("KHU CHẠY ZIGZAG [Shift + WASD]", 28, Color("#ff8a80"))
	slalom_lbl.position = Vector3(0.0, 1.65, 5.2)
	course.add_child(slalom_lbl)

# ==============================================================================
# Helper Builders
# ==============================================================================
func _add_static_box(node_name: String, pos: Vector3, dims: Vector3, mat: Material) -> void:
	_add_static_box_to(self, node_name, pos, dims, mat)

func _add_static_box_to(parent: Node3D, node_name: String, pos: Vector3, dims: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.position = pos
	parent.add_child(body)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = dims
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = dims
	col.shape = sh
	body.add_child(col)

func _add_visual_box(parent: Node3D, node_name: String, pos: Vector3, dims: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = dims
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _make_mat(albedo: Color, rough: float, metal: float, emit := Color.BLACK, emit_e := 0.0) -> StandardMaterial3D:
	return _make_mat_static(albedo, rough, metal, emit, emit_e)

static func _make_mat_static(albedo: Color, rough: float, metal: float, emit := Color.BLACK, emit_e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m

func _make_label3d(text_val: String, font_sz: int, tint: Color, use_billboard := true) -> Label3D:
	var l := Label3D.new()
	l.text = text_val
	l.font_size = font_sz
	l.pixel_size = 0.0036
	l.modulate = tint
	l.outline_size = 5
	l.outline_modulate = Color("#0c1118")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED if use_billboard else BaseMaterial3D.BILLBOARD_DISABLED
	return l
