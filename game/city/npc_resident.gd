class_name NpcResident
extends Node3D

# Living District A Resident NPC using untouched res://3D/MINA/base_basic_pbr.glb!
# Zero mesh modification — attaches StudioAnimRig directly for real Walk_Loop,
# Idle_Loop, and Idle_Talking_Loop animations, smooth turning, and warm indie dialogue blips.

const MINA_MODEL_PATH := "res://3D/MINA/base_basic_pbr.glb"
const SOUND_MANAGER_PATH := "res://game/audio/sound_manager.gd"

var npc_id: String = "mina"
var _name_key := "NPC"
var _role_key := ""
var npc_name: String:
	get:
		return tr(_name_key)
var role_label: String:
	get:
		return tr(_role_key) if not _role_key.is_empty() else ""
var marker_color: Color = Color("#4ade80")
var blip_key: String = "mina"
var in_interior: bool = false

var model_pivot: Node3D
var model_inst: Node3D
var rig: StudioAnimRig
var name_label: Label3D
var target_player: Node3D

var base_yaw: float = 0.0
var cur_yaw: float = 0.0
var talk_timer: float = 0.0
var dialogue_active: bool = false

var patrol_points: Array[Vector3] = []
var patrol_idx: int = 0
var patrol_wait: float = 0.0
var patrol_speed: float = 1.15
var is_moving: bool = false

var _cur_anim_clip: String = ""

static var _cached_mina_scene: PackedScene

func setup(
	p_name: String,
	p_role: String,
	p_color: Color,
	p_player: Node3D,
	p_base_yaw_deg: float = 0.0,
	p_patrol: Array[Vector3] = [],
	p_voice_keys: Array[String] = [],
	p_npc_id: String = "",
	p_blip_key: String = ""
) -> void:
	_name_key = p_name
	_role_key = p_role
	marker_color = p_color
	target_player = p_player
	base_yaw = deg_to_rad(p_base_yaw_deg)
	cur_yaw = base_yaw
	patrol_points = p_patrol

	if p_npc_id != "":
		npc_id = p_npc_id
	else:
		var low := p_name.to_lower()
		if low.contains("mina"):
			npc_id = "mina"
		elif low.contains("1") or low.contains("caf"):
			npc_id = "npc1"
		elif low.contains("2") or low.contains("ph"):
			npc_id = "npc2"
		else:
			npc_id = "tech"

	if p_blip_key != "":
		blip_key = p_blip_key
	elif not p_voice_keys.is_empty():
		var vk := String(p_voice_keys[0]).to_lower()
		if vk.contains("mina"):
			blip_key = "mina"
		elif vk.contains("npc2"):
			blip_key = "npc2"
		else:
			blip_key = "npc1"
	else:
		blip_key = "mina" if npc_id == "mina" else ("npc2" if npc_id == "npc2" else "npc1")

	_build_npc()

func _build_npc() -> void:
	model_pivot = Node3D.new()
	model_pivot.name = "ModelPivot"
	model_pivot.rotation.y = cur_yaw
	add_child(model_pivot)

	if not _cached_mina_scene:
		_cached_mina_scene = load(MINA_MODEL_PATH)
	if _cached_mina_scene:
		model_inst = _cached_mina_scene.instantiate()
		model_inst.name = "MinaOriginalModel"
		model_pivot.add_child(model_inst)

		rig = StudioAnimRig.new()
		rig.name = "NpcStudioAnimRig"
		model_pivot.add_child(rig)
		rig.bind_model(model_inst)
		rig.play_studio_clip("Idle_Loop", 0.0, 1.0)
		_cur_anim_clip = "Idle_Loop"

	# Light body collider so the player walks around NPCs naturally
	var col_body := StaticBody3D.new()
	col_body.name = "NpcCollider"
	col_body.collision_layer = 1
	var col_shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.76
	col_shape.shape = cap
	col_shape.position = Vector3(0.0, 0.88, 0.0)
	col_body.add_child(col_shape)
	add_child(col_body)

	# Keep the source key on the badge so Godot can update it on locale changes.
	name_label = Label3D.new()
	name_label.name = "RoleBadge"
	name_label.text = _role_key if _role_key != "" else _name_key
	name_label.font_size = 28
	name_label.pixel_size = 0.0036
	name_label.modulate = marker_color
	name_label.outline_size = 10
	name_label.outline_modulate = Color("#060a10")
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.position = Vector3(0.0, 2.08, 0.0)
	name_label.no_depth_test = false
	add_child(name_label)

func interact_talk() -> String:
	talk_timer = 3.6
	_play_blip_safe()
	if rig:
		rig.play_studio_clip("Idle_Talking_Loop", 0.14, 1.0)
		_cur_anim_clip = "Idle_Talking_Loop"
	return blip_key

func set_talking(active: bool) -> void:
	dialogue_active = active
	if active:
		talk_timer = maxf(talk_timer, 1.2)
		if rig and _cur_anim_clip != "Idle_Talking_Loop":
			rig.play_studio_clip("Idle_Talking_Loop", 0.14, 1.0)
			_cur_anim_clip = "Idle_Talking_Loop"
	else:
		talk_timer = 0.2

func _play_blip_safe() -> void:
	if not ResourceLoader.exists(SOUND_MANAGER_PATH):
		return
	var sm_script: GDScript = load(SOUND_MANAGER_PATH)
	if sm_script and sm_script.has_method("get_or_create"):
		var sm: Node = sm_script.call("get_or_create", self)
		if sm:
			if sm.has_method("play_npc_blip"):
				sm.call("play_npc_blip", blip_key)
			elif sm.has_method("play_sfx"):
				sm.call("play_sfx", "blip_" + blip_key, -5.0, randf_range(0.95, 1.06))

func _process(delta: float) -> void:
	# Skip hidden interior NPCs completely for 0 CPU overhead
	if not is_visible_in_tree():
		return

	is_moving = false
	if dialogue_active:
		talk_timer = maxf(talk_timer, 0.6)
	elif talk_timer > 0.0:
		talk_timer = maxf(0.0, talk_timer - delta)

	var player_near := false
	var desired_yaw := base_yaw

	if target_player and is_instance_valid(target_player):
		var to_p := target_player.global_position - global_position
		var dist_y := absf(to_p.y)
		var dist_xz := Vector2(to_p.x, to_p.z).length()
		if name_label:
			name_label.visible = not dialogue_active and dist_y < 4.0 and dist_xz < 24.0
		if dist_y < 3.2 and dist_xz < 5.0 and dist_xz > 0.20:
			player_near = true
			# Untouched MINA model faces +Z, so atan2(dx, dz) turns front toward player
			desired_yaw = atan2(to_p.x, to_p.z)

	# Smooth sidewalk patrol when player is not talking / standing right beside NPC
	if not player_near and not dialogue_active and talk_timer <= 0.0 and patrol_points.size() >= 2:
		if patrol_wait > 0.0:
			patrol_wait = maxf(0.0, patrol_wait - delta)
		else:
			var tgt: Vector3 = patrol_points[patrol_idx]
			var diff := Vector3(tgt.x - global_position.x, 0.0, tgt.z - global_position.z)
			var d := diff.length()
			if d < 0.22:
				patrol_idx = (patrol_idx + 1) % patrol_points.size()
				patrol_wait = 2.4
			else:
				var dir := diff / d
				global_position.x += dir.x * patrol_speed * delta
				global_position.z += dir.z * patrol_speed * delta
				desired_yaw = atan2(dir.x, dir.z)
				is_moving = true

	cur_yaw = lerp_angle(cur_yaw, desired_yaw, 1.0 - exp(-6.8 * delta))

	if model_pivot:
		model_pivot.rotation.y = cur_yaw

	if rig:
		var target_clip := "Idle_Loop"
		if dialogue_active or talk_timer > 0.0:
			target_clip = "Idle_Talking_Loop"
		elif is_moving:
			target_clip = "Walk_Loop"
		if target_clip != _cur_anim_clip:
			rig.play_studio_clip(target_clip, 0.18, 1.0)
			_cur_anim_clip = target_clip

func get_world_pos() -> Vector3:
	return global_position
