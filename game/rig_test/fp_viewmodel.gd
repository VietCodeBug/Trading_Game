class_name GreenboundViewmodel
extends Node3D

# Greenbound / Steam Simulator style 1st-person held item rig!
# Attached to Camera3D so held items float cleanly at full render FPS with spring-physics sway,
# walking bob, and juicy interactive Left-Click / Hold actions (pouring water bucket with droplets
# & aim ring, 3D barcode scanner laser & recoil, readable trading phone hidden when Android OS
# overlay is open, coffee sip, parcel shipping box, GrabBite food bag, broom sweep) PLUS
# world-space comedic Toilet Pee Stream arc & splashing bowl ripples VFX!

signal water_level_changed(current_liters: float, max_liters: float, active: bool)

# 3-slot Physical Carry Hotbar:
#   [1] Tay không   |   [2] Điện thoại (always owned, never throwable)   |   [3] Đang cầm (physical world item)
const HOTBAR_ITEMS: Array[Dictionary] = [
	{"id": "", "name": "Tay không", "hint": "WASD: Di chuyển  ·  Shift: Chạy  ·  [E] Tương tác / Nhặt đồ"},
	{"id": "phone", "name": "Điện thoại", "hint": "Chuột trái / [P]: Mở Điện thoại Android  ·  (Không thể ném)"},
	{"id": "__carried__", "name": "Đang cầm", "hint": "Chuột trái: Dùng  ·  [G] Ném vật phẩm"},
]

const ITEM_HINTS: Dictionary = {
	"": "WASD: Di chuyển  ·  Shift: Chạy  ·  [E] Tương tác / Nhặt đồ",
	"phone": "Chuột trái / [P]: Mở Điện thoại Android  ·  (Không thể ném)",
	"broom": "Giữ Chuột trái: Quét sàn  ·  [G] Ném chổi",
	"bucket": "Giữ Chuột trái: Đổ nước  ·  [R] Đổ đầy  ·  [G] Ném xô",
	"scanner": "Chuột trái: Quét mã 3D  ·  [G] Ném máy",
	"mug": "Giữ Chuột trái: Uống cà phê  ·  [G] Ném cốc",
	"box": "Chuột trái: Đẩy thùng  ·  [G] Ném thùng",
	"parcel": "[E] Mở kiện trong Phòng 101  ·  [G] Ném kiện",
	"food_bag": "Chuột trái: Ăn  ·  [G] Ném túi",
	"trash": "[E] Bỏ vào thùng rác khi đứng gần  ·  [G] Ném túi",
	"room_trash": "[E] Bỏ vào thùng rác khi đứng gần  ·  [G] Ném túi",
	"trash_bag": "[E] Bỏ vào thùng rác khi đứng gần  ·  [G] Ném túi",
}

var item_pivot: Node3D
var current_item_id := ""
var active_mesh: Node3D
var scanner_beam: Node3D
var bucket_water_mesh: MeshInstance3D
var phone_flash_mat: StandardMaterial3D
var phone_ui_open := false

# World-space Water Bucket VFX (pour stream, splash puddle, droplets & cyan target circle)
var vfx_world_root: Node3D
var pour_ring: MeshInstance3D
var pour_puddle: MeshInstance3D
var pour_stream_nodes: Array[MeshInstance3D] = []
var puddle_wetness := 0.0
var droplets: Array[Dictionary] = []
var droplet_pool: Array[MeshInstance3D] = []
var droplet_spawn_acc := 0.0

# World-space Comedic Toilet Pee Stream VFX (glistening golden-water arc + splashing bowl ripples)
var pee_vfx_root: Node3D
var pee_stream_nodes: Array[MeshInstance3D] = []
var pee_ripple_rings: Array[MeshInstance3D] = []
var pee_ripple_mats: Array[StandardMaterial3D] = []
var pee_bowl_shimmer: MeshInstance3D
var pee_droplet_pool: Array[MeshInstance3D] = []
var pee_droplets: Array[Dictionary] = []
var _pee_active := false
var _pee_time := 0.0
var _pee_drop_acc := 0.0

# Spring-damper & motion states (updated in _process at full render FPS!)
var sway_rot := Vector2.ZERO
var sway_pos := Vector2.ZERO
var bob_phase := 0.0
var equip_t := 1.0
var action_hold := false
var action_blend := 0.0
var pulse_timer := 0.0
var water_liters := 4.8
const WATER_MAX := 6.0
var _mug_sfx_cooldown := 0.0
var _water_pour_audio_on := false

var owner_camera: Camera3D

static func get_item_hint(item_id: String) -> String:
	if ITEM_HINTS.has(item_id):
		return String(ITEM_HINTS[item_id])
	if item_id == "":
		return String(ITEM_HINTS[""])
	return "Chuột trái: Dùng vật phẩm  ·  [G] Ném ra ngoài"

func _ready() -> void:
	item_pivot = Node3D.new()
	item_pivot.name = "ItemPivot"
	add_child(item_pivot)

	# World-space VFX container (top_level so droplets & ground ring live in world space!)
	vfx_world_root = Node3D.new()
	vfx_world_root.name = "GreenboundVFX"
	vfx_world_root.top_level = true
	add_child(vfx_world_root)

	_build_pour_ring()
	_build_droplet_pool()

	# Independent world-space Toilet Pee Stream VFX container
	pee_vfx_root = Node3D.new()
	pee_vfx_root.name = "ToiletPeeVFX"
	pee_vfx_root.top_level = true
	pee_vfx_root.visible = false
	add_child(pee_vfx_root)
	_build_pee_vfx()

func setup(cam: Camera3D) -> void:
	owner_camera = cam

func set_phone_ui_open(open: bool) -> void:
	phone_ui_open = open
	if active_mesh and is_instance_valid(active_mesh) and current_item_id == "phone":
		active_mesh.visible = not phone_ui_open

func add_mouse_sway(rel: Vector2) -> void:
	sway_rot.x = clampf(sway_rot.x - rel.y * 0.0020, -0.13, 0.13)
	sway_rot.y = clampf(sway_rot.y - rel.x * 0.0022, -0.16, 0.16)
	sway_pos.x = clampf(sway_pos.x - rel.x * 0.00016, -0.042, 0.042)
	sway_pos.y = clampf(sway_pos.y + rel.y * 0.00014, -0.032, 0.032)

func set_item(item_id: String) -> void:
	if item_id == current_item_id and (item_id == "" or active_mesh != null):
		if active_mesh and is_instance_valid(active_mesh) and current_item_id == "phone":
			active_mesh.visible = not phone_ui_open
		return
	current_item_id = item_id
	action_hold = false
	action_blend = 0.0
	pulse_timer = 0.0
	equip_t = 0.0

	if active_mesh and is_instance_valid(active_mesh):
		active_mesh.queue_free()
		active_mesh = null
	scanner_beam = null
	bucket_water_mesh = null
	phone_flash_mat = null

	if item_id not in ["", "broom"]:
		active_mesh = _build_viewmodel_mesh(item_id)
		item_pivot.add_child(active_mesh)
		if item_id == "phone":
			active_mesh.visible = not phone_ui_open

	water_level_changed.emit(water_liters, WATER_MAX, item_id == "bucket")

func set_action_pressed(pressed: bool) -> void:
	action_hold = pressed
	if pressed:
		if current_item_id == "scanner":
			pulse_timer = 0.30
			_play_sfx("scan_beep", -4.0, randf_range(0.96, 1.04))
		elif current_item_id == "phone":
			pulse_timer = 0.28
			_play_sfx("ui_click", -5.0, 1.08)
		elif current_item_id == "box" or current_item_id == "parcel":
			pulse_timer = 0.35
			_play_sfx("land", -6.0, 0.85)
		elif current_item_id == "food_bag":
			pulse_timer = 0.28
		elif current_item_id == "mug" and _mug_sfx_cooldown <= 0.0:
			_mug_sfx_cooldown = 0.75
			_play_sfx("drink_gulp", -4.0, randf_range(0.95, 1.05))
		elif current_item_id == "bucket" and water_liters <= 0.05:
			water_liters = WATER_MAX # Quick refill on click when empty

func refill_water() -> void:
	water_liters = WATER_MAX
	water_level_changed.emit(water_liters, WATER_MAX, current_item_id == "bucket")

func update_viewmodel(delta: float, is_active: bool, move_speed: float, is_running: bool, is_grounded: bool, vert_vel: float) -> void:
	var dt := clampf(delta, 0.0, 0.05)
	if not is_finite(move_speed):
		move_speed = 0.0
	if not is_finite(vert_vel):
		vert_vel = 0.0
	var hide_phone_mesh := (current_item_id == "phone" and phone_ui_open)
	if item_pivot:
		item_pivot.visible = is_active and not hide_phone_mesh
	if active_mesh and is_instance_valid(active_mesh) and current_item_id == "phone":
		active_mesh.visible = not phone_ui_open
	if vfx_world_root:
		vfx_world_root.visible = is_active

	if not is_active:
		if pour_ring:
			pour_ring.visible = false
		if pour_puddle:
			pour_puddle.visible = false
		for seg in pour_stream_nodes:
			seg.visible = false
		if _water_pour_audio_on:
			_set_water_pour_audio(false)
		return

	# Smooth spring-damper recovery on camera sway
	var k_sway := 1.0 - exp(-12.5 * dt)
	sway_rot = sway_rot.lerp(Vector2.ZERO, k_sway)
	sway_pos = sway_pos.lerp(Vector2.ZERO, k_sway)
	equip_t = minf(1.0, equip_t + dt * 5.6)

	if pulse_timer > 0.0:
		pulse_timer = maxf(0.0, pulse_timer - dt)
	if _mug_sfx_cooldown > 0.0:
		_mug_sfx_cooldown = maxf(0.0, _mug_sfx_cooldown - dt)

	var want_act := 1.0 if (action_hold and (current_item_id != "bucket" or water_liters > 0.02)) else 0.0
	action_blend = lerpf(action_blend, want_act, 1.0 - exp(-11.5 * dt))

	# Natural figure-8 walking bob & subtle idle breathing
	var spd_norm := clampf(move_speed / (4.4 if is_running else 2.2), 0.0, 1.2)
	var bob_freq := 10.2 if is_running else 6.6
	bob_phase += dt * (bob_freq if move_speed > 0.12 else 1.8)
	var bob_x := cos(bob_phase * 0.5) * (0.014 if is_running else 0.008) * spd_norm
	var bob_y := absf(sin(bob_phase * 0.5)) * (-0.015 if is_running else -0.008) * spd_norm + sin(bob_phase) * 0.0022
	var air_y := clampf(-vert_vel * 0.007, -0.036, 0.036) if not is_grounded else 0.0

	# Equip slide-in easing (cubic out)
	var eq_ease := 1.0 - pow(1.0 - equip_t, 3.0)
	var equip_drop := (1.0 - eq_ease) * -0.22

	# Per-item ergonomic screen placement + juicy action poses!
	var base_pos := Vector3(0.24, -0.21, -0.46)
	var base_rot := Vector3.ZERO

	match current_item_id:
		"scanner":
			var kick := sin(clampf(pulse_timer / 0.30, 0.0, 1.0) * PI)
			base_pos = Vector3(0.17, -0.19, -0.45 + kick * 0.035)
			base_rot = Vector3(deg_to_rad(-6.0 + kick * 11.0), deg_to_rad(-6.0), deg_to_rad(kick * 4.0))
			if scanner_beam:
				scanner_beam.visible = (pulse_timer > 0.0 or action_hold)
		"phone":
			var tap := sin(clampf(pulse_timer / 0.28, 0.0, 1.0) * PI)
			base_pos = Vector3(0.12, -0.15 + tap * 0.012, -0.34 - tap * 0.015)
			base_rot = Vector3(deg_to_rad(14.0 - tap * 6.0), deg_to_rad(-14.0), deg_to_rad(4.0))
			if phone_flash_mat:
				phone_flash_mat.emission_energy_multiplier = 1.0 + tap * 2.4
		"bucket":
			var idle_p := Vector3(0.24, -0.22, -0.50)
			var pour_p := Vector3(0.0, -0.21, -0.50)
			base_pos = idle_p.lerp(pour_p, action_blend)
			var idle_r := Vector3(deg_to_rad(6.0), deg_to_rad(-14.0), deg_to_rad(4.0))
			var pour_r := Vector3(deg_to_rad(-64.0), deg_to_rad(-8.0), deg_to_rad(-10.0))
			base_rot = idle_r.lerp(pour_r, action_blend)
			if action_blend > 0.45 and water_liters > 0.0:
				water_liters = maxf(0.0, water_liters - dt * 1.15)
				water_level_changed.emit(water_liters, WATER_MAX, true)
			if bucket_water_mesh:
				var fill_frac := clampf(water_liters / WATER_MAX, 0.0, 1.0)
				bucket_water_mesh.visible = fill_frac > 0.02
				bucket_water_mesh.scale.y = maxf(0.05, fill_frac)
				bucket_water_mesh.position.y = 0.02 + 0.085 * fill_frac
		"mug":
			var idle_p := Vector3(0.24, -0.20, -0.44)
			var sip_p := Vector3(0.04, -0.07, -0.28)
			base_pos = idle_p.lerp(sip_p, action_blend)
			var idle_r := Vector3(deg_to_rad(4.0), deg_to_rad(-24.0), 0.0)
			var sip_r := Vector3(deg_to_rad(46.0), deg_to_rad(-10.0), deg_to_rad(-8.0))
			base_rot = idle_r.lerp(sip_r, action_blend)
		"box":
			var heave := sin(clampf(pulse_timer / 0.35, 0.0, 1.0) * PI)
			base_pos = Vector3(0.0, -0.24 + heave * 0.04, -0.56 - heave * 0.14)
			base_rot = Vector3(deg_to_rad(-8.0 - heave * 18.0), 0.0, 0.0)
		"parcel":
			var heave := sin(clampf(pulse_timer / 0.35, 0.0, 1.0) * PI)
			base_pos = Vector3(0.0, -0.24 + heave * 0.038, -0.54 - heave * 0.12)
			base_rot = Vector3(deg_to_rad(-10.0 - heave * 15.0), deg_to_rad(4.0), 0.0)
		"food_bag":
			var lift := sin(clampf(pulse_timer / 0.28, 0.0, 1.0) * PI)
			base_pos = Vector3(0.21, -0.21 + lift * 0.05, -0.44 - lift * 0.04)
			base_rot = Vector3(deg_to_rad(6.0 + lift * 12.0), deg_to_rad(-16.0), deg_to_rad(3.0))
	item_pivot.position = base_pos + Vector3(sway_pos.x + bob_x, sway_pos.y + bob_y + air_y + equip_drop, 0.0)
	item_pivot.rotation = base_rot + Vector3(sway_rot.x, sway_rot.y, -sway_rot.y * 0.35)

	_update_greenbound_water_vfx(dt)

# ==============================================================================
# Comedic Toilet Pee Stream Arc + Splashing Bowl Ripples VFX
# ==============================================================================
func start_pee_vfx(stream_origin: Vector3, bowl_target: Vector3) -> void:
	_pee_active = true
	_pee_time = 0.0
	_pee_drop_acc = 0.0
	pee_droplets.clear()
	for d in pee_droplet_pool:
		d.visible = false
	if pee_vfx_root:
		pee_vfx_root.visible = true
	update_pee_vfx(0.016, stream_origin, bowl_target, 0.35)

func update_pee_vfx(delta: float, stream_origin: Vector3, bowl_target: Vector3, intensity_01: float) -> void:
	if not _pee_active or not pee_vfx_root:
		return
	var dt := clampf(delta, 0.0, 0.05)
	_pee_time += dt
	var inten := clampf(intensity_01, 0.0, 1.0)
	pee_vfx_root.visible = true

	# Parabolic glistening golden-water arc from waist front into toilet bowl!
	var seg_count := pee_stream_nodes.size()
	var arch_lift := 0.12 + 0.05 * inten
	var span_dist := stream_origin.distance_to(bowl_target)
	for si in seg_count:
		var seg := pee_stream_nodes[si]
		if inten <= 0.02:
			seg.visible = false
			continue
		var frac := (float(si) + 0.5) / float(seg_count)
		var next_f := minf(1.0, frac + 0.09)
		var wobble := sin(_pee_time * 18.0 - frac * 9.0) * 0.0055 * frac
		var wobble_z := cos(_pee_time * 15.0 - frac * 7.5) * 0.0055 * frac
		var p0 := stream_origin.lerp(bowl_target, frac) + Vector3(wobble, sin(frac * PI) * arch_lift, wobble_z)
		var p1 := stream_origin.lerp(bowl_target, next_f) + Vector3(0.0, sin(next_f * PI) * arch_lift, 0.0)
		seg.visible = true
		seg.global_position = p0
		var tangent := p1 - p0
		if tangent.length_squared() > 0.00001:
			var up_v := tangent.normalized()
			var side_v := up_v.cross(Vector3.RIGHT)
			if side_v.length_squared() < 0.001:
				side_v = up_v.cross(Vector3.FORWARD)
			side_v = side_v.normalized()
			var fwd_v := side_v.cross(up_v).normalized()
			seg.global_transform.basis = Basis(side_v, up_v, fwd_v)
		var rad := lerpf(0.55, 1.05, frac) * lerpf(0.35, 1.0, inten)
		var seg_len := maxf(0.04, span_dist / float(seg_count) * 1.45)
		seg.scale = Vector3(rad, seg_len / 0.11, rad)

	# Shimmering bowl surface impact disc + concentric animated splashing ripple rings!
	if pee_bowl_shimmer:
		pee_bowl_shimmer.visible = inten > 0.08
		if pee_bowl_shimmer.visible:
			pee_bowl_shimmer.global_position = bowl_target + Vector3(0.0, 0.012, 0.0)
			var sh_s := (0.65 + 0.25 * sin(_pee_time * 14.0)) * inten
			pee_bowl_shimmer.scale = Vector3(sh_s, 1.0, sh_s)

	for ri in pee_ripple_rings.size():
		var ring := pee_ripple_rings[ri]
		var rmat := pee_ripple_mats[ri]
		if inten <= 0.08:
			ring.visible = false
			continue
		var phase := fmod(_pee_time * 2.4 + float(ri) * 0.5, 1.0)
		ring.visible = true
		ring.global_position = bowl_target + Vector3(0.0, 0.018 + phase * 0.008, 0.0)
		var rs := lerpf(0.28, 1.45, phase) * inten
		ring.scale = Vector3(rs, 1.0, rs)
		rmat.albedo_color.a = (1.0 - phase) * 0.78 * inten

	# Tiny sparkling splash droplets leaping up inside the toilet bowl!
	if inten > 0.15:
		_pee_drop_acc += dt * 42.0 * inten
		while _pee_drop_acc >= 1.0:
			_pee_drop_acc -= 1.0
			_spawn_pee_splash_droplet(bowl_target)

	for i in range(pee_droplets.size() - 1, -1, -1):
		var d: Dictionary = pee_droplets[i]
		d.life = float(d.life) - dt
		var vel: Vector3 = d.vel
		vel.y -= 6.8 * dt
		d.vel = vel
		var pos: Vector3 = (d.pos as Vector3) + vel * dt
		d.pos = pos
		var node: MeshInstance3D = d.node
		if float(d.life) <= 0.0 or pos.y < bowl_target.y - 0.06:
			node.visible = false
			pee_droplets.remove_at(i)
		else:
			node.global_position = pos
			var sc := clampf(float(d.life) / 0.34, 0.35, 1.15)
			node.scale = Vector3(sc, sc * 1.4, sc)

func stop_pee_vfx() -> void:
	_pee_active = false
	pee_droplets.clear()
	for seg in pee_stream_nodes:
		seg.visible = false
	for ring in pee_ripple_rings:
		ring.visible = false
	if pee_bowl_shimmer:
		pee_bowl_shimmer.visible = false
	for d in pee_droplet_pool:
		d.visible = false
	if pee_vfx_root:
		pee_vfx_root.visible = false

func _spawn_pee_splash_droplet(bowl_target: Vector3) -> void:
	var free_node: MeshInstance3D = null
	for n in pee_droplet_pool:
		if not n.visible:
			free_node = n
			break
	if not free_node:
		return
	var ang := randf_range(0.0, TAU)
	var spd := randf_range(0.28, 0.78)
	var spawn_p := bowl_target + Vector3(cos(ang) * 0.03, 0.025, sin(ang) * 0.03)
	var vel := Vector3(cos(ang) * spd, randf_range(0.65, 1.25), sin(ang) * spd)
	free_node.visible = true
	free_node.global_position = spawn_p
	pee_droplets.append({
		"node": free_node,
		"pos": spawn_p,
		"vel": vel,
		"life": randf_range(0.22, 0.38),
	})

func _build_pee_vfx() -> void:
	var smesh := CapsuleMesh.new()
	smesh.radius = 0.011
	smesh.height = 0.11
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.89, 0.30, 0.84)
	smat.emission_enabled = true
	smat.emission = Color("#fde047")
	smat.emission_energy_multiplier = 0.80
	smat.roughness = 0.06
	smat.metallic = 0.10
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 14:
		var seg := MeshInstance3D.new()
		seg.name = "PeeStreamSeg_%d" % i
		seg.mesh = smesh
		seg.material_override = smat
		seg.visible = false
		pee_vfx_root.add_child(seg)
		pee_stream_nodes.append(seg)

	# Shimmering splash disc inside toilet bowl
	pee_bowl_shimmer = MeshInstance3D.new()
	pee_bowl_shimmer.name = "PeeBowlShimmer"
	var disc := CylinderMesh.new()
	disc.top_radius = 0.12
	disc.bottom_radius = 0.13
	disc.height = 0.008
	pee_bowl_shimmer.mesh = disc
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(1.0, 0.92, 0.48, 0.58)
	dmat.emission_enabled = true
	dmat.emission = Color("#fef08a")
	dmat.emission_energy_multiplier = 0.65
	dmat.roughness = 0.06
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pee_bowl_shimmer.material_override = dmat
	pee_bowl_shimmer.visible = false
	pee_vfx_root.add_child(pee_bowl_shimmer)

	# 2 expanding concentric splash ripple rings
	var rmesh := TorusMesh.new()
	rmesh.inner_radius = 0.085
	rmesh.outer_radius = 0.102
	rmesh.rings = 24
	rmesh.ring_segments = 10
	for ri in 2:
		var ring := MeshInstance3D.new()
		ring.name = "PeeRipple_%d" % ri
		ring.mesh = rmesh
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(1.0, 0.96, 0.68, 0.72)
		rmat.emission_enabled = true
		rmat.emission = Color("#fef9c3")
		rmat.emission_energy_multiplier = 0.85
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = rmat
		ring.visible = false
		pee_vfx_root.add_child(ring)
		pee_ripple_rings.append(ring)
		pee_ripple_mats.append(rmat)

	# Sparkling splash droplet pool
	var sp := SphereMesh.new()
	sp.radius = 0.009
	sp.height = 0.018
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(1.0, 0.93, 0.45, 0.85)
	pmat.emission_enabled = true
	pmat.emission = Color("#fde047")
	pmat.emission_energy_multiplier = 0.9
	pmat.roughness = 0.08
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 22:
		var m := MeshInstance3D.new()
		m.mesh = sp
		m.material_override = pmat
		m.visible = false
		pee_vfx_root.add_child(m)
		pee_droplet_pool.append(m)

# ==============================================================================
# Greenbound Water Bucket VFX
# ==============================================================================
func _update_greenbound_water_vfx(delta: float) -> void:
	var show_ring := (current_item_id == "bucket" and owner_camera != null and is_inside_tree() and get_world_3d() != null)
	var hit_point := Vector3.ZERO
	if pour_ring:
		pour_ring.visible = show_ring
		if show_ring:
			var space := get_world_3d().direct_space_state
			var origin := owner_camera.global_position
			var dir := -owner_camera.global_transform.basis.z
			var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * 5.2, 1)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				hit_point = hit.position
			else:
				var flat_dir := Vector3(dir.x, 0.0, dir.z)
				if flat_dir.length_squared() < 0.001:
					flat_dir = Vector3.FORWARD
				var fallback := origin + flat_dir.normalized() * 1.65
				hit_point = Vector3(fallback.x, 0.16, fallback.z)
			pour_ring.global_position = hit_point + Vector3(0.0, 0.032, 0.0)

	var is_pouring := (current_item_id == "bucket" and action_blend > 0.42 and water_liters > 0.02 and active_mesh != null)
	if is_pouring != _water_pour_audio_on:
		_set_water_pour_audio(is_pouring)
	if is_pouring:
		puddle_wetness = minf(1.0, puddle_wetness + delta * 1.4)
	else:
		puddle_wetness = maxf(0.0, puddle_wetness - delta * 0.45)

	if pour_puddle:
		pour_puddle.visible = (show_ring and puddle_wetness > 0.03)
		if pour_puddle.visible:
			pour_puddle.global_position = hit_point + Vector3(0.0, 0.016, 0.0)
			var ps := lerpf(0.25, 1.15, puddle_wetness)
			pour_puddle.scale = Vector3(ps, 1.0, ps * 0.85)

	if is_pouring and show_ring:
		var spout := active_mesh.global_transform * Vector3(0.0, 0.205, -0.095)
		var land := hit_point + Vector3(0.0, 0.025, 0.0)
		var seg_count := pour_stream_nodes.size()
		var t_anim := Time.get_ticks_msec() * 0.012
		for si in seg_count:
			var frac := (float(si) + 0.5) / float(seg_count)
			var arc_p := spout.lerp(land, frac) + Vector3(sin(t_anim + frac * 6.0) * 0.008, sin(frac * PI) * 0.14, cos(t_anim + frac * 5.0) * 0.008)
			var next_f := minf(1.0, frac + 0.12)
			var next_p := spout.lerp(land, next_f) + Vector3(0.0, sin(next_f * PI) * 0.14, 0.0)
			var seg := pour_stream_nodes[si]
			seg.visible = true
			seg.global_position = arc_p
			var tangent := (next_p - arc_p)
			if tangent.length_squared() > 0.00001:
				var up_v := tangent.normalized()
				var side_v := up_v.cross(Vector3.RIGHT)
				if side_v.length_squared() < 0.001:
					side_v = up_v.cross(Vector3.FORWARD)
				side_v = side_v.normalized()
				var fwd_v := side_v.cross(up_v).normalized()
				seg.global_transform.basis = Basis(side_v, up_v, fwd_v)
			var rad := lerpf(0.75, 1.55, frac)
			var seg_len := maxf(0.05, spout.distance_to(land) / float(seg_count) * 1.45)
			seg.scale = Vector3(rad, seg_len / 0.14, rad)
	else:
		for seg in pour_stream_nodes:
			seg.visible = false

	if is_pouring:
		droplet_spawn_acc += delta * 58.0
		while droplet_spawn_acc >= 1.0:
			droplet_spawn_acc -= 1.0
			_spawn_droplet(hit_point)

	for i in range(droplets.size() - 1, -1, -1):
		var d := droplets[i]
		d.life -= delta
		d.vel.y -= 7.8 * delta
		d.pos += d.vel * delta
		var node: MeshInstance3D = d.node
		if d.life <= 0.0 or d.pos.y < hit_point.y:
			node.visible = false
			droplets.remove_at(i)
		else:
			node.global_position = d.pos
			var sc := clampf(d.life / 0.55, 0.4, 1.25)
			node.scale = Vector3(sc, sc * 1.9, sc)

func _spawn_droplet(target_ground: Vector3) -> void:
	var free_node: MeshInstance3D = null
	for n in droplet_pool:
		if not n.visible:
			free_node = n
			break
	if not free_node or not active_mesh:
		return
	var spout_world := active_mesh.global_transform * Vector3(0.0, 0.205, -0.095)
	var to_tgt := (target_ground - spout_world)
	var horiz := Vector3(to_tgt.x, 0.0, to_tgt.z)
	var init_vel := horiz * randf_range(1.35, 1.85) + Vector3(randf_range(-0.18, 0.18), randf_range(0.15, 0.55), randf_range(-0.18, 0.18))
	free_node.visible = true
	free_node.global_position = spout_world
	droplets.append({
		"node": free_node,
		"pos": spout_world,
		"vel": init_vel,
		"life": randf_range(0.45, 0.72),
	})

func _build_pour_ring() -> void:
	pour_ring = MeshInstance3D.new()
	pour_ring.name = "GreenboundPourRing"
	var tor := TorusMesh.new()
	tor.inner_radius = 0.72
	tor.outer_radius = 0.765
	tor.rings = 48
	tor.ring_segments = 14
	pour_ring.mesh = tor
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.50, 0.92, 1.0, 0.90)
	mat.emission_enabled = true
	mat.emission = Color("#5ce1ff")
	mat.emission_energy_multiplier = 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pour_ring.material_override = mat
	pour_ring.visible = false
	vfx_world_root.add_child(pour_ring)

	pour_puddle = MeshInstance3D.new()
	pour_puddle.name = "GreenboundWetPuddle"
	var pmesh := CylinderMesh.new()
	pmesh.top_radius = 0.46
	pmesh.bottom_radius = 0.48
	pmesh.height = 0.012
	pour_puddle.mesh = pmesh
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.24, 0.54, 0.68, 0.56)
	pmat.roughness = 0.08
	pmat.metallic = 0.15
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pour_puddle.material_override = pmat
	pour_puddle.visible = false
	vfx_world_root.add_child(pour_puddle)

	var smesh := CapsuleMesh.new()
	smesh.radius = 0.022
	smesh.height = 0.14
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.58, 0.91, 1.0, 0.74)
	smat.emission_enabled = true
	smat.emission = Color("#72e8ff")
	smat.emission_energy_multiplier = 0.95
	smat.roughness = 0.08
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 10:
		var seg := MeshInstance3D.new()
		seg.mesh = smesh
		seg.material_override = smat
		seg.visible = false
		vfx_world_root.add_child(seg)
		pour_stream_nodes.append(seg)

func _build_droplet_pool() -> void:
	var sp := SphereMesh.new()
	sp.radius = 0.016
	sp.height = 0.032
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.90, 1.0, 0.82)
	mat.emission_enabled = true
	mat.emission = Color("#6be6ff")
	mat.emission_energy_multiplier = 0.85
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.1
	for i in 36:
		var m := MeshInstance3D.new()
		m.mesh = sp
		m.material_override = mat
		m.visible = false
		vfx_world_root.add_child(m)
		droplet_pool.append(m)

# ==============================================================================
# 1st-Person Viewmodel Mesh Factory (supports parcel, food_bag, broom, bucket, scanner, phone, mug, box)
# ==============================================================================
static func create_parcel_mesh() -> Node3D:
	var root := Node3D.new()
	root.name = "ParcelBoxMesh"

	var kraft := StandardMaterial3D.new()
	kraft.albedo_color = Color("#c29362")
	kraft.roughness = 0.86

	var tape_mat := StandardMaterial3D.new()
	tape_mat.albedo_color = Color("#ead7b0")
	tape_mat.roughness = 0.45

	var sticker_mat := StandardMaterial3D.new()
	sticker_mat.albedo_color = Color("#f8fafc")
	sticker_mat.roughness = 0.55

	var ink_mat := StandardMaterial3D.new()
	ink_mat.albedo_color = Color("#1e293b")
	ink_mat.roughness = 0.7

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = Color("#ef4444")
	accent_mat.roughness = 0.45

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.34, 0.24, 0.28)
	body.mesh = bm
	body.position = Vector3(0.0, 0.12, 0.0)
	body.material_override = kraft
	root.add_child(body)

	# Packing tape along top seam & slightly down front/back edges
	var tape_top := MeshInstance3D.new()
	var tt := BoxMesh.new()
	tt.size = Vector3(0.346, 0.008, 0.056)
	tape_top.mesh = tt
	tape_top.position = Vector3(0.0, 0.241, 0.0)
	tape_top.material_override = tape_mat
	root.add_child(tape_top)

	var tape_cross := MeshInstance3D.new()
	var tc := BoxMesh.new()
	tc.size = Vector3(0.048, 0.006, 0.286)
	tape_cross.mesh = tc
	tape_cross.position = Vector3(0.0, 0.240, 0.0)
	tape_cross.material_override = tape_mat
	root.add_child(tape_cross)

	var tape_front := MeshInstance3D.new()
	var tf := BoxMesh.new()
	tf.size = Vector3(0.048, 0.075, 0.006)
	tape_front.mesh = tf
	tape_front.position = Vector3(0.0, 0.205, 0.142)
	tape_front.material_override = tape_mat
	root.add_child(tape_front)

	# Crisp white shipping sticker + barcode stripes + red priority badge on top-right
	var sticker := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.115, 0.005, 0.082)
	sticker.mesh = sm
	sticker.position = Vector3(0.085, 0.243, 0.068)
	sticker.rotation_degrees.y = -6.0
	sticker.material_override = sticker_mat
	root.add_child(sticker)

	var stripe_red := MeshInstance3D.new()
	var srm := BoxMesh.new()
	srm.size = Vector3(0.105, 0.003, 0.016)
	stripe_red.mesh = srm
	stripe_red.position = Vector3(0.085, 0.246, 0.042)
	stripe_red.rotation_degrees.y = -6.0
	stripe_red.material_override = accent_mat
	root.add_child(stripe_red)

	for bi in 4:
		var bar := MeshInstance3D.new()
		var bar_m := BoxMesh.new()
		bar_m.size = Vector3(0.085 - float(bi % 2) * 0.022, 0.003, 0.007)
		bar.mesh = bar_m
		bar.position = Vector3(0.082, 0.246, 0.062 + float(bi) * 0.012)
		bar.rotation_degrees.y = -6.0
		bar.material_override = ink_mat
		root.add_child(bar)

	return root

static func create_food_bag_mesh() -> Node3D:
	var root := Node3D.new()
	root.name = "FoodBagMesh"

	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("#cfa06b")
	paper.roughness = 0.88

	var fold_mat := StandardMaterial3D.new()
	fold_mat.albedo_color = Color("#b88652")
	fold_mat.roughness = 0.90

	var brand_mat := StandardMaterial3D.new()
	brand_mat.albedo_color = Color("#f97316")
	brand_mat.roughness = 0.52

	var receipt_mat := StandardMaterial3D.new()
	receipt_mat.albedo_color = Color("#f8fafc")
	receipt_mat.roughness = 0.60

	var ink_mat := StandardMaterial3D.new()
	ink_mat.albedo_color = Color("#334155")
	ink_mat.roughness = 0.7

	var handle_mat := StandardMaterial3D.new()
	handle_mat.albedo_color = Color("#9b6d3f")
	handle_mat.roughness = 0.85

	# Kraft paper bag main body
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.19, 0.23, 0.12)
	body.mesh = bm
	body.position = Vector3(0.0, 0.115, 0.0)
	body.material_override = paper
	root.add_child(body)

	# Folded top collar rim
	var cuff := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.196, 0.044, 0.052)
	cuff.mesh = cm
	cuff.position = Vector3(0.0, 0.242, 0.0)
	cuff.material_override = fold_mat
	root.add_child(cuff)

	# Vibrant orange GrabBite delivery stripe
	var band := MeshInstance3D.new()
	var bnd := BoxMesh.new()
	bnd.size = Vector3(0.194, 0.046, 0.124)
	band.mesh = bnd
	band.position = Vector3(0.0, 0.122, 0.0)
	band.material_override = brand_mat
	root.add_child(band)

	# White paper order receipt stapled to front fold
	var receipt := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.068, 0.088, 0.005)
	receipt.mesh = rm
	receipt.position = Vector3(-0.036, 0.205, 0.064)
	receipt.rotation_degrees = Vector3(-4.0, 0.0, 5.0)
	receipt.material_override = receipt_mat
	root.add_child(receipt)

	for li in 3:
		var ln := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.048, 0.006, 0.003)
		ln.mesh = lm
		ln.position = Vector3(-0.036, 0.222 - float(li) * 0.018, 0.067)
		ln.rotation_degrees = Vector3(-4.0, 0.0, 5.0)
		ln.material_override = ink_mat
		root.add_child(ln)

	# Twin twisted paper loop handles
	var htor := TorusMesh.new()
	htor.inner_radius = 0.034
	htor.outer_radius = 0.042
	htor.rings = 18
	htor.ring_segments = 8
	for z_off in [-0.022, 0.022]:
		var h := MeshInstance3D.new()
		h.mesh = htor
		h.position = Vector3(0.0, 0.264, z_off)
		h.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		h.scale = Vector3(1.15, 0.85, 1.0)
		h.material_override = handle_mat
		root.add_child(h)

	return root

static func create_trash_mesh() -> Node3D:
	var bag := Node3D.new()
	var plastic := StandardMaterial3D.new()
	plastic.albedo_color = Color("#24272b")
	plastic.roughness = 0.38
	var lobe := SphereMesh.new()
	lobe.radius = 0.14
	lobe.height = 0.28
	lobe.radial_segments = 16
	lobe.rings = 8
	lobe.material = plastic
	var centers: Array[Vector3] = [Vector3(0.0, -0.04, 0.0), Vector3(-0.065, -0.09, 0.025), Vector3(0.065, -0.08, -0.02), Vector3(0.0, 0.13, 0.0)]
	var sizes: Array[Vector3] = [Vector3(1.05, 1.15, 0.86), Vector3(0.72, 0.74, 0.71), Vector3(0.71, 0.76, 0.66), Vector3(0.25, 0.26, 0.24)]
	for i in centers.size():
		var fold := MeshInstance3D.new()
		fold.mesh = lobe
		fold.position = centers[i]
		fold.scale = sizes[i]
		bag.add_child(fold)
	var knot := TorusMesh.new()
	knot.inner_radius = 0.018
	knot.outer_radius = 0.035
	var tie := MeshInstance3D.new()
	tie.mesh = knot
	var cord := StandardMaterial3D.new()
	cord.albedo_color = Color("#b3ac8d")
	tie.material_override = cord
	tie.position.y = 0.104
	bag.add_child(tie)
	return bag


func _build_viewmodel_mesh(item_id: String) -> Node3D:
	var root := Node3D.new()
	match item_id:
		"scanner":
			var prop := RigTestArena.create_prop_mesh("scanner")
			prop.rotation_degrees = Vector3(0.0, 180.0, 0.0)
			prop.position = Vector3(0.0, -0.09, 0.0)
			root.add_child(prop)
			scanner_beam = prop.find_child("ScanLaserBeam", true, false)

		"phone":
			var prop := RigTestArena.create_prop_mesh("phone")
			prop.position = Vector3(0.0, -0.075, 0.0)
			root.add_child(prop)
			for c in prop.get_children():
				if c is MeshInstance3D and c.material_override is StandardMaterial3D:
					var sm: StandardMaterial3D = c.material_override
					if sm.emission_enabled and sm.albedo_color.b > 0.12:
						phone_flash_mat = sm
						break

		"bucket":
			var shell := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.115
			cyl.bottom_radius = 0.088
			cyl.height = 0.21
			shell.mesh = cyl
			shell.position = Vector3(0.0, 0.105, 0.0)
			var metal := StandardMaterial3D.new()
			metal.albedo_color = Color("#9aa6b5")
			metal.metallic = 0.78
			metal.roughness = 0.30
			shell.material_override = metal
			root.add_child(shell)

			var rim := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = 0.106
			tor.outer_radius = 0.122
			rim.mesh = tor
			rim.position = Vector3(0.0, 0.208, 0.0)
			rim.material_override = metal
			root.add_child(rim)

			bucket_water_mesh = MeshInstance3D.new()
			var wc := CylinderMesh.new()
			wc.top_radius = 0.104
			wc.bottom_radius = 0.082
			wc.height = 0.165
			bucket_water_mesh.mesh = wc
			bucket_water_mesh.position = Vector3(0.0, 0.105, 0.0)
			var wmat := StandardMaterial3D.new()
			wmat.albedo_color = Color(0.28, 0.80, 0.98, 0.82)
			wmat.emission_enabled = true
			wmat.emission = Color("#34c6f5")
			wmat.emission_energy_multiplier = 0.55
			wmat.roughness = 0.12
			wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bucket_water_mesh.material_override = wmat
			root.add_child(bucket_water_mesh)

			root.position = Vector3(0.0, -0.10, 0.0)

		"mug":
			var prop := RigTestArena.create_prop_mesh("mug")
			prop.scale = Vector3(1.15, 1.15, 1.15)
			prop.position = Vector3(0.0, -0.05, 0.0)
			root.add_child(prop)

		"box":
			var prop := RigTestArena.create_prop_mesh("box")
			prop.scale = Vector3(0.95, 0.95, 0.95)
			prop.position = Vector3(0.0, -0.11, 0.0)
			root.add_child(prop)

		"parcel":
			var parcel := create_parcel_mesh()
			parcel.scale = Vector3(0.92, 0.92, 0.92)
			parcel.position = Vector3(0.0, -0.11, 0.0)
			root.add_child(parcel)

		"food_bag":
			var bag := create_food_bag_mesh()
			bag.scale = Vector3(0.96, 0.96, 0.96)
			bag.position = Vector3(0.0, -0.12, 0.0)
			root.add_child(bag)

		"trash", "room_trash", "trash_bag":
			var bag := create_trash_mesh()
			bag.position.y = -0.115
			root.add_child(bag)

		_:
			var fallback := RigTestArena.create_prop_mesh(item_id)
			if fallback.get_child_count() > 0:
				fallback.position = Vector3(0.0, -0.06, 0.0)
				root.add_child(fallback)

	return root

func _get_sound_manager() -> SoundManager:
	if not is_inside_tree():
		return null
	return SoundManager.get_or_create(get_tree().root)

func _play_sfx(sfx_name: String, volume_db: float = -4.0, pitch: float = 1.0) -> void:
	var sm := _get_sound_manager()
	if sm:
		sm.play_sfx(sfx_name, volume_db, pitch)

func _set_water_pour_audio(active: bool) -> void:
	_water_pour_audio_on = active
	var sm := _get_sound_manager()
	if sm:
		sm.set_water_pour(active)
