class_name RigTestPlayer
extends CharacterBody3D

signal state_changed
signal studio_clip_changed(clip_name: String, rate: float)
signal stats_changed
signal toast_requested(msg: String, color: Color)

enum CameraMode {
	THIRD_PERSON = 0,
	FIRST_PERSON = 1,
	HAND_CLOSEUP = 2,
}

const IanMesh := preload("res://game/rig_test/ian_mesh.gd")
const CHARACTER_PATHS := {
	"ian": "res://3D/base_basic_pbr.glb",
	"ian_shaded": "res://3D/base_basic_shaded.glb",
}

const WALK_SPEED := 2.65
const RUN_SPEED := 5.25
const CROUCH_SPEED := 1.45
const JUMP_VELOCITY := 5.85
const GRAVITY := 17.5
const CURB_STEP_HEIGHT := 0.26
const CAMERA_CLEARANCE := 0.14

# Arcade-smooth Rental Motorbike tuning
const BIKE_MAX_SPEED := 13.5
const BIKE_LOW_CASH_SPEED := 4.5
const BIKE_ACCEL := 10.5
const BIKE_BRAKE := 18.0
const BIKE_HANDBRAKE := 26.0
const BIKE_COAST_DECEL := 5.2
const BIKE_MAX_REVERSE := -3.5
const BIKE_REV_ACCEL := 7.8
const BIKE_MAX_STEER_RATE := 2.3
const BIKE_MAX_LEAN_RAD := 0.244346 # 14 deg banking lean
const BIKE_RENTAL_METERS_PER_DOLLAR := 18.0

# Comedic Toilet sequence duration
const TOILET_DURATION := 2.4

const DEFAULT_ITEM_LABELS := {
	"": "Tay không",
	"phone": "Điện thoại",
	"broom": "Chổi quét",
	"bucket": "Xô nước",
	"scanner": "Máy Scan 3D",
	"mug": "Cốc cà phê",
	"box": "Thùng hàng",
	"parcel": "Kiện hàng Ship",
	"food_bag": "Túi đồ ăn",
	"trash": "Túi rác Phòng 101",
	"pen": "Bút bi",
	"can": "Lon nước",
	"trash_bag": "Túi rác",
	"brick": "Gạch",
	"screwdriver": "Tua vít",
	"plate": "Đĩa",
	"bowl": "Tô",
}

var model_root: Node3D
var model_instance: Node3D
var rig: StudioAnimRig
var current_char_key := "ian"
var _ian_original_mesh: Mesh

# Camera & Greenbound 1st-Person Viewmodel
var cam_pivot: Node3D
var camera: Camera3D
var fp_viewmodel: GreenboundViewmodel
var _camera_probe := PhysicsShapeQueryParameters3D.new()
var _camera_arm_distance := 0.0
var _third_person_blend := 0.0
var _camera_body_limited := false

# Default to direct First-Person FPS controls
var camera_mode: CameraMode = CameraMode.FIRST_PERSON
var greenbound_fp_mode := true
var hide_head_in_fp := true
var yaw := 0.0
var pitch := -0.06
var third_distance := 3.1
var closeup_distance := 0.68
var orbiting := false
var mouse_locked := false
var mouse_sensitivity := 0.0026
var closeup_target_hand := 0
var _camera_snapped := false

# High-FPS smooth physics interpolation & step-up camera smoothing
var _prev_phys_pos := Vector3.ZERO
var _curr_phys_pos := Vector3.ZERO
var _cam_y_smooth := 0.0
var _cam_y_offset := 0.0
var _eye_h_smooth := 1.66
var _cam_roll_smooth := 0.0
var _is_sprinting_cur := false

# Spawn memory for clean reset
var initial_spawn_pos := Vector3(0.0, 0.05, 0.8)
var initial_spawn_yaw := 0.0
var initial_spawn_pitch := -0.06

# Life-Sim Survival Stats & Waypoint Contract (synced with GtaDistrictHUD)
var hunger: float = 82.0
var thirst: float = 76.0
var bladder: float = 28.0
var mood: float = 78.0
var cash: int = 420
var game_minutes: float = 990.0 # 16:30
var day_number: int = 1
var district_name: String = "KHU VỰC A — MARGIN BAY"
var active_waypoint: Vector3 = Vector3(-14.0, 0.14, -9.4)
var active_waypoint_label: String = "Trọ Khu A (Phòng 101)"
var menu_open: bool = false
var dev_panel_open: bool = false
var phone_app_open: bool = false
var dialogue_open: bool = false

# Motorbike Riding State
var is_riding_bike: bool = false
var active_bike: Node3D = null
var bike_speed: float = 0.0
var bike_rental_meter: float = 0.0
var _bike_yaw: float = 0.0
var _bike_prev_yaw: float = 0.0
var _bike_steer_smooth: float = 0.0
var _bike_lean_roll: float = 0.0
var _bike_look_offset_yaw: float = 0.0
var _bike_chase_yaw: float = 0.0
var _bike_mouse_idle_timer: float = 0.0
var _bike_cash_warned: bool = false
var _bike_disabled_cols: Array[CollisionShape3D] = []

# Customizable Furniture Placement Mode (Room 101)
var placement_mode: bool = false
var pending_furniture_id: String = ""
var pending_furniture_rot: float = 0.0
var placing_carried_parcel := false

# Physical Carry & Throw Inventory (Slot 0: Empty, Slot 1: Phone, Slot 2: Carried World Item)
var carried_item_id: String = ""
var carried_item_label: String = ""
var carried_item_meta: Dictionary = { }
var held_prop_id: String = ""
var active_hotbar_idx: int = 0

# Sofa / Chair / PC Desk Seating State
var is_seated := false
var seated_is_pc_desk := false
var seated_label := ""
var _active_seat_xf: Transform3D = Transform3D.IDENTITY
var saved_stand_pos := Vector3.ZERO

# Comedic Toilet Pee Stream Sequence State
var is_using_toilet: bool = false
var _toilet_timer: float = 0.0
var _toilet_stand_pos := Vector3.ZERO
var _toilet_bowl_pos := Vector3.ZERO
var _toilet_target_yaw := 0.0
var _toilet_target_pitch := -0.68
var _toilet_start_bladder := 0.0

var _stats_emit_acc: float = 0.0
var _footstep_acc: float = 0.0
var _bladder_warned: bool = false
var _hunger_warned: bool = false
var _thirst_warned: bool = false

# Character movement & action states
var is_crouching := false
var hands_raised := false
var hold_hand_pref := 0 # 0 = right, 1 = left, 2 = both
var move_speed_cur := 0.0
var _was_on_floor := true
var _land_lock_timer := 0.0
var _oneshot_timer := 0.0

# 3rd-Person Hand Sockets (BoneAttachment3D on canonical T-pose skeleton)
var right_hand_attach: BoneAttachment3D
var left_hand_attach: BoneAttachment3D
var right_prop_socket: Node3D
var left_prop_socket: Node3D
var active_prop_nodes: Array[Node3D] = []
var scanner_beam_node: Node3D
var _tp_scanner_timer := 0.0
var _broom_mesh: Node3D
var _broom_ik: TwoBoneIK3D
var _broom_grips: Array[Marker3D] = []
var _broom_phase := 0.0
var _broom_blend := 0.0

var arena: Node


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.20
	floor_stop_on_slope = true
	floor_max_angle = deg_to_rad(46.0)
	wall_min_slide_angle = deg_to_rad(10.0)

	initial_spawn_pos = position
	initial_spawn_yaw = yaw
	initial_spawn_pitch = pitch

	var col := CollisionShape3D.new()
	col.name = "Collider"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.88
	col.shape = cap
	col.position = Vector3(0.0, 0.94, 0.0)
	add_child(col)

	model_root = Node3D.new()
	model_root.name = "ModelRoot"
	model_root.rotation.y = yaw + PI
	add_child(model_root)

	rig = StudioAnimRig.new()
	rig.name = "StudioAnimRig"
	add_child(rig)

	_build_camera_rig()
	load_character("ian")
	if "--ian=ian_v2" in OS.get_cmdline_user_args():
		load_character("ian_v2")

	if DisplayServer.get_name() != "headless":
		mouse_locked = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_sync_interp_snap()
	snap_camera_now()
	stats_changed.emit()


func bind_arena(target_arena: Node) -> void:
	arena = target_arena
	if (
		rig and arena and arena.has_method("trigger_keyboard_finger")
		and not rig.keyboard_finger_hit.is_connected(arena.trigger_keyboard_finger)
	):
		rig.keyboard_finger_hit.connect(arena.trigger_keyboard_finger)
	if arena and arena.has_method("set_waypoint_beacon"):
		arena.set_waypoint_beacon(active_waypoint, active_waypoint_label)


func configure_spawn(spawn_pos: Vector3, spawn_yaw: float, spawn_pitch: float = -0.05) -> void:
	initial_spawn_pos = spawn_pos
	initial_spawn_yaw = spawn_yaw
	initial_spawn_pitch = spawn_pitch
	global_position = spawn_pos
	velocity = Vector3.ZERO
	yaw = spawn_yaw
	pitch = spawn_pitch
	if model_root:
		model_root.rotation.y = yaw + PI
	_sync_interp_snap()
	snap_camera_now()


func teleport_to(pos: Vector3, new_yaw: float, new_pitch: float = -0.05) -> void:
	if is_riding_bike:
		exit_motorbike()
	if is_seated:
		stand_up_from_desk()
	if is_using_toilet:
		_cancel_toilet_sequence()
	if placement_mode:
		cancel_furniture_placement()
	global_position = pos
	velocity = Vector3.ZERO
	move_speed_cur = 0.0
	yaw = new_yaw
	pitch = clampf(new_pitch, -1.25, 1.15)
	if model_root:
		model_root.rotation.y = yaw + PI
	_sync_interp_snap()
	snap_camera_now()
	state_changed.emit()


func _sync_interp_snap() -> void:
	_prev_phys_pos = global_position
	_curr_phys_pos = global_position
	_cam_y_smooth = global_position.y
	_cam_y_offset = 0.0
	_bike_prev_yaw = _bike_yaw


func snap_camera_now() -> void:
	if not cam_pivot or not camera:
		return
	_sync_interp_snap()
	_eye_h_smooth = _get_target_eye_height()
	_cam_roll_smooth = 0.0
	_update_camera(0.0, global_position, _bike_yaw, true)
	_camera_snapped = true


func _build_camera_rig() -> void:
	cam_pivot = Node3D.new()
	cam_pivot.name = "CameraPivot"
	cam_pivot.top_level = true
	add_child(cam_pivot)

	var clearance_shape := SphereShape3D.new()
	clearance_shape.radius = CAMERA_CLEARANCE
	_camera_probe.shape = clearance_shape
	_camera_probe.collision_mask = 1
	_camera_probe.exclude = [get_rid()]

	camera = Camera3D.new()
	camera.name = "MainCamera"
	camera.current = true
	camera.fov = 72.0
	camera.near = 0.03
	camera.far = 260.0
	cam_pivot.add_child(camera)

	# Greenbound-style 1st-person spring-physics held item viewmodel attached cleanly to Camera3D
	fp_viewmodel = GreenboundViewmodel.new()
	fp_viewmodel.name = "GreenboundViewmodel"
	camera.add_child(fp_viewmodel)
	fp_viewmodel.setup(camera)


func load_character(char_key: String) -> void:
	if char_key == "ian_original":
		char_key = "ian" # Keep the legacy PBR key for both HUDs.
	if char_key == "ian_v2":
		if current_char_key == "ian_shaded":
			load_character("ian")
		if current_char_key == "ian" and model_instance:
			var mesh := IanMesh.load_v2(model_instance, rig.anim_player)
			if mesh:
				var target := model_instance.get_node(IanMesh.MODEL) as MeshInstance3D
				_ian_original_mesh = target.mesh
				target.mesh = mesh
				current_char_key = char_key
				state_changed.emit()
		return
	if char_key == "ian" and current_char_key == "ian_v2":
		(model_instance.get_node(IanMesh.MODEL) as MeshInstance3D).mesh = _ian_original_mesh
		_ian_original_mesh = null
		current_char_key = char_key
		state_changed.emit()
		return
	if not CHARACTER_PATHS.has(char_key):
		return
	var path: String = CHARACTER_PATHS[char_key]
	var packed: PackedScene = load(path)
	if not packed:
		push_error("RigTestPlayer: Failed to load " + path)
		return

	_clear_tp_prop_meshes()
	if model_instance and is_instance_valid(model_instance):
		model_instance.queue_free()
		model_instance = null

	_ian_original_mesh = null
	current_char_key = char_key
	model_instance = packed.instantiate()
	model_root.add_child(model_instance)

	rig.bind_model(model_instance)
	_setup_hand_sockets(rig.skeleton)
	if held_prop_id != "":
		_spawn_tp_prop_meshes(held_prop_id)
	state_changed.emit()


func _setup_hand_sockets(skel: Skeleton3D) -> void:
	right_hand_attach = null
	left_hand_attach = null
	right_prop_socket = null
	left_prop_socket = null
	if not skel:
		return

	right_hand_attach = BoneAttachment3D.new()
	right_hand_attach.name = "RightHandAttachment"
	right_hand_attach.bone_name = "RightHand"
	skel.add_child(right_hand_attach)

	right_prop_socket = Node3D.new()
	right_prop_socket.name = "PropSocket"
	right_prop_socket.position = Vector3(0.0, 0.088, 0.036)
	right_hand_attach.add_child(right_prop_socket)

	left_hand_attach = BoneAttachment3D.new()
	left_hand_attach.name = "LeftHandAttachment"
	left_hand_attach.bone_name = "LeftHand"
	skel.add_child(left_hand_attach)

	left_prop_socket = Node3D.new()
	left_prop_socket.name = "PropSocket"
	left_prop_socket.position = Vector3(0.0, 0.088, 0.036)
	left_hand_attach.add_child(left_prop_socket)
	_setup_broom_ik(skel)


func _setup_broom_ik(skel: Skeleton3D) -> void:
	for grip in _broom_grips:
		grip.queue_free()
	_broom_grips.clear()
	_broom_ik = TwoBoneIK3D.new()
	_broom_ik.name = "BroomGripIK"
	_broom_ik.active = false
	skel.add_child(_broom_ik)
	_broom_ik.setting_count = 2
	for index in 2:
		var side := "Right" if index == 0 else "Left"
		var grip := Marker3D.new()
		model_root.add_child(grip)
		var elbow := Marker3D.new()
		grip.add_child(elbow)
		elbow.top_level = true
		_broom_grips.append(grip)
		_broom_ik.set_root_bone_name(index, side + "Arm")
		_broom_ik.set_middle_bone_name(index, side + "ForeArm")
		_broom_ik.set_end_bone_name(index, side + "Hand")
		_broom_ik.set_target_node(index, _broom_ik.get_path_to(grip))
		_broom_ik.set_pole_node(index, _broom_ik.get_path_to(elbow))


# ==============================================================================
# Render-Rate _process(delta): Butter-Smooth 99+ FPS Camera, Bike Mesh & Viewmodel!
# ==============================================================================
func _process(delta: float) -> void:
	if not _camera_snapped:
		snap_camera_now()
	var dt := clampf(delta, 0.0, 0.05)

	var frac := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	var interp_pos := _prev_phys_pos.lerp(_curr_phys_pos, frac)
	var interp_bike_yaw := lerp_angle(_bike_prev_yaw, _bike_yaw, frac)

	# Smoothly absorb any step-up vertical offset (14cm curbs glide smoothly!)
	_cam_y_offset = lerpf(_cam_y_offset, 0.0, 1.0 - exp(-15.0 * dt))
	var target_cam_y := interp_pos.y + _cam_y_offset
	var y_track_rate := 42.0 if (not is_on_floor() and not is_seated and not is_riding_bike) else 24.0
	_cam_y_smooth = lerpf(_cam_y_smooth, target_cam_y, 1.0 - exp(-y_track_rate * dt))
	_eye_h_smooth = lerpf(_eye_h_smooth, _get_target_eye_height(), 1.0 - exp(-14.0 * dt))

	# Keep active bike mesh smoothly synced at full render FPS (zero 60Hz handlebar judder!)
	if is_riding_bike and is_instance_valid(active_bike):
		active_bike.global_position = interp_pos
		active_bike.global_rotation = Vector3(0.0, interp_bike_yaw, _bike_lean_roll)

	# Smoothly steer camera & stream VFX during comedic Toilet sequence
	if is_using_toilet:
		_process_toilet_visuals(dt, interp_pos)

	if model_root:
		if is_riding_bike:
			var bike_fwd := Vector3.FORWARD.rotated(Vector3.UP, interp_bike_yaw)
			model_root.global_position = interp_pos + Vector3.UP * 0.14 - bike_fwd * 0.14
			model_root.rotation.y = interp_bike_yaw + PI
		else:
			model_root.global_position = interp_pos

	_update_camera(dt, interp_pos, interp_bike_yaw)

	# Visibility of full-body 3D model vs Greenbound 1st-person viewmodel
	var hide_body_in_fp := (
		camera_mode == CameraMode.FIRST_PERSON
		and (
			is_riding_bike or is_using_toilet
			or (
				greenbound_fp_mode and not hands_raised and (not is_seated or not seated_is_pc_desk)
			)
		)
	)
	var hide_body_for_camera := _camera_body_limited or hide_body_in_fp
	var use_gb_vm := (
		camera_mode == CameraMode.FIRST_PERSON and _third_person_blend < 0.12
		and greenbound_fp_mode and not is_seated
		and not hands_raised and not is_riding_bike and not is_using_toilet
		and held_prop_id != "broom"
	)
	if model_root:
		model_root.visible = not hide_body_for_camera
	rig.hide_head_fp = (
		camera_mode == CameraMode.FIRST_PERSON and hide_head_in_fp and not hide_body_in_fp
	)

	for n in active_prop_nodes:
		if is_instance_valid(n):
			n.visible = (not hide_body_for_camera) and (not is_riding_bike) and (not is_using_toilet)
	_update_broom_pose(dt, not hide_body_for_camera)

	if fp_viewmodel:
		fp_viewmodel.set_phone_ui_open(phone_app_open)
		fp_viewmodel.update_viewmodel(
			dt,
			use_gb_vm,
			move_speed_cur,
			_is_sprinting_cur,
			is_on_floor(),
			velocity.y,
		)

	if (
		placement_mode and not menu_open and not phone_app_open and not dialogue_open
		and arena and arena.has_method("update_furniture_preview") and camera
	):
		arena.update_furniture_preview(
			camera.global_position,
			-camera.global_transform.basis.z,
			pending_furniture_id,
			pending_furniture_rot,
		)


# ==============================================================================
# Fixed-Timestep _physics_process(delta): Movement, Curbs, Motorbike & Survival
# ==============================================================================
func _physics_process(delta: float) -> void:
	if not _camera_snapped:
		snap_camera_now()

	_prev_phys_pos = global_position
	_bike_prev_yaw = _bike_yaw

	# Pause player physics & survival tick while Map/Pause Menu is open
	if menu_open:
		velocity.x = 0.0
		velocity.z = 0.0
		move_speed_cur = 0.0
		_is_sprinting_cur = false
		_curr_phys_pos = global_position
		return

	# Pause movement cleanly while NPC dialogue is active
	if dialogue_open:
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
		if not is_on_floor() and not is_seated and not is_riding_bike:
			velocity.y = maxf(velocity.y - GRAVITY * delta, -22.0)
			move_and_slide()
		move_speed_cur = 0.0
		_is_sprinting_cur = false
		if rig.preview_anim_id == "" and _oneshot_timer <= 0.0:
			_update_live_studio_animation(false)
		rig.post_anim_update(delta, false, is_seated)
		_curr_phys_pos = global_position
		return

	var steer := Vector2.ZERO
	if not rig.live_typing_enabled and not phone_app_open and not is_using_toilet:
		steer = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if steer.length_squared() > 0.01 and rig.preview_anim_id != "":
		stop_preview_anim()

	if _land_lock_timer > 0.0:
		_land_lock_timer = maxf(0.0, _land_lock_timer - delta)
	if _oneshot_timer > 0.0:
		_oneshot_timer = maxf(0.0, _oneshot_timer - delta)
	if _tp_scanner_timer > 0.0:
		_tp_scanner_timer = maxf(0.0, _tp_scanner_timer - delta)
		if scanner_beam_node and is_instance_valid(scanner_beam_node):
			scanner_beam_node.visible = (_tp_scanner_timer > 0.0)

	var sprint := false
	var was_using_toilet := is_using_toilet
	if is_using_toilet:
		velocity = Vector3.ZERO
		move_speed_cur = 0.0
		global_position = global_position.lerp(_toilet_stand_pos, 1.0 - exp(-10.0 * delta))
		model_root.rotation.y = lerp_angle(
			model_root.rotation.y,
			_toilet_target_yaw + PI,
			1.0 - exp(-10.0 * delta),
		)
		_tick_toilet_sequence(delta)
	elif is_riding_bike and is_instance_valid(active_bike):
		_update_motorbike(delta, steer)
	elif is_seated:
		velocity = Vector3.ZERO
		move_speed_cur = 0.0
		var seat_xf := _active_seat_xf
		if seated_is_pc_desk and arena and arena.has_method("get_seat_transform"):
			seat_xf = arena.get_seat_transform()
			_active_seat_xf = seat_xf
		global_position = global_position.lerp(seat_xf.origin, 1.0 - exp(-14.0 * delta))
		var target_rot_y := _seat_yaw_from_transform(seat_xf) + PI
		model_root.rotation.y = lerp_angle(
			model_root.rotation.y,
			target_rot_y,
			1.0 - exp(-14.0 * delta),
		)
		# Passive cozy mood recovery (+3.0 mood/sec) while relaxing on Sofa / Café Chair!
		if not seated_is_pc_desk and mood < 100.0:
			mood = minf(100.0, mood + 3.0 * delta)
	else:
		var heading := Vector3(steer.x, 0.0, steer.y).rotated(Vector3.UP, yaw)
		sprint = (
			Input.is_action_pressed("run") and not is_crouching and not rig.live_typing_enabled
			and not phone_app_open and steer.length_squared() > 0.01
		)
		var max_spd := CROUCH_SPEED if is_crouching else (RUN_SPEED if sprint else WALK_SPEED)
		var desired := heading * max_spd
		var accel := (18.0 if steer.length_squared() > 0.001 else 22.0) * delta
		var horiz := Vector2(velocity.x, velocity.z).move_toward(
			Vector2(desired.x, desired.z),
			accel,
		)
		velocity.x = horiz.x
		velocity.z = horiz.y

		var was_grounded := is_on_floor()
		if was_grounded:
			if not _was_on_floor:
				_land_lock_timer = 0.24
				_play_sfx("land", -6.0)
			if velocity.y < 0.0:
				velocity.y = -0.5
		else:
			velocity.y = maxf(velocity.y - GRAVITY * delta, -22.0)
		_was_on_floor = was_grounded

		var real_v := _move_with_step_up(delta, was_grounded, CURB_STEP_HEIGHT)

		if not real_v.is_finite():
			real_v = Vector3.ZERO
		move_speed_cur = Vector2(real_v.x, real_v.z).length()

		if is_on_floor() and move_speed_cur > 0.35:
			_footstep_acc += move_speed_cur * delta
			if _footstep_acc >= 1.42:
				_footstep_acc = 0.0
				var inside: bool = (
					arena != null and arena.has_method("is_inside_building")
					and arena.is_inside_building(global_position)
				)
				_play_sfx("step_wood" if inside else "step_concrete", -9.0, randf_range(0.94, 1.06))
		else:
			_footstep_acc = 0.9

		if camera_mode == CameraMode.FIRST_PERSON:
			model_root.rotation.y = lerp_angle(
				model_root.rotation.y,
				yaw + PI,
				1.0 - exp(-18.0 * delta),
			)
		elif heading.length_squared() > 0.01 and rig.preview_anim_id == "":
			model_root.rotation.y = lerp_angle(
				model_root.rotation.y,
				atan2(heading.x, heading.z),
				1.0 - exp(-11.0 * delta),
			)

	_is_sprinting_cur = sprint
	_curr_phys_pos = global_position

	# Survival needs & in-game clock tick
	_tick_survival_stats(delta, sprint, was_using_toilet or is_using_toilet)

	# Drive REAL retargeted studio AnimationPlayer cleanly when not in Catalog Preview mode
	if rig.preview_anim_id == "" and _oneshot_timer <= 0.0:
		_update_live_studio_animation(sprint)

	rig.post_anim_update(delta, hands_raised or camera_mode == CameraMode.HAND_CLOSEUP, is_seated, held_prop_id == "broom")

	if arena and arena.has_method("update_nearest_interactable"):
		arena.update_nearest_interactable(
			global_position,
			is_seated or is_riding_bike or is_using_toilet,
		)


func _tick_survival_stats(delta: float, sprint: bool, skip_bladder_gain: bool = false) -> void:
	# 1 real second = 1 in-game minute
	game_minutes += delta * 1.0
	if game_minutes >= 1440.0:
		game_minutes -= 1440.0
		day_number += 1
		toast_requested.emit("🌅 Bắt đầu Ngày %d tại Khu vực A!" % day_number, Color("#fbbf24"))

	var hunger_drain := 0.22 if sprint else 0.10
	var thirst_drain := 0.34 if sprint else 0.15
	var bladder_gain := 0.0 if skip_bladder_gain else (0.17 if thirst > 55.0 else 0.09)

	hunger = maxf(0.0, hunger - hunger_drain * delta)
	thirst = maxf(0.0, thirst - thirst_drain * delta)
	bladder = minf(100.0, bladder + bladder_gain * delta)

	var mood_delta := 0.0
	if hunger < 25.0:
		mood_delta -= 0.35
	if thirst < 25.0:
		mood_delta -= 0.40
	if bladder > 75.0:
		mood_delta -= 0.55
	elif hunger > 50.0 and thirst > 50.0 and bladder < 60.0 and mood < 80.0:
		mood_delta += 0.08
	mood = clampf(mood + mood_delta * delta, 0.0, 100.0)

	if bladder >= 80.0 and not _bladder_warned:
		_bladder_warned = true
		toast_requested.emit("🚽 Buồn ỉa quá rồi! Về WC Phòng 101 Trọ Khu A ngay!", Color("#ef4444"))
	elif bladder < 65.0:
		_bladder_warned = false

	if hunger <= 20.0 and not _hunger_warned:
		_hunger_warned = true
		toast_requested.emit(
			"🍜 Bụng đói cồn cào! Ghé Quán Phở, Mina Mart hoặc đặt GrabBite!",
			Color("#f59e0b"),
		)
	elif hunger > 35.0:
		_hunger_warned = false

	if thirst <= 20.0 and not _thirst_warned:
		_thirst_warned = true
		toast_requested.emit(
			"☕ Khát khô cổ! Ghé Margin Brew Café hoặc đặt nước trên điện thoại!",
			Color("#38bdf8"),
		)
	elif thirst > 35.0:
		_thirst_warned = false

	_stats_emit_acc += delta
	if _stats_emit_acc >= 0.25:
		_stats_emit_acc = 0.0
		stats_changed.emit()


func _update_live_studio_animation(sprint: bool) -> void:
	var prev_clip := rig.current_clip
	if is_riding_bike:
		rig.play_studio_clip("Driving_Loop", 0.16, 1.0)
		rig.active_anim_id = "AN_TYPE"
	elif is_seated:
		rig.play_gdd_anim("AN_SIT_IDLE", 0.2, 1.0)
	elif is_using_toilet:
		rig.play_studio_clip("Idle_Loop", 0.2, 1.0)
		rig.active_anim_id = "AN_IDLE"
	elif not is_on_floor():
		rig.play_studio_clip("Jump_Loop", 0.14, 1.0)
		rig.active_anim_id = "AN_JUMP"
	elif _land_lock_timer > 0.0 and move_speed_cur < 0.5:
		rig.play_studio_clip("Jump_Land", 0.08, 1.35)
		rig.active_anim_id = "AN_LAND"
	elif move_speed_cur > 0.14:
		var char_fwd := Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, model_root.rotation.y)
		var v_xz := Vector3(velocity.x, 0.0, velocity.z).normalized()
		var back := (camera_mode == CameraMode.FIRST_PERSON and v_xz.dot(char_fwd) < -0.3)

		if is_crouching:
			rig.play_studio_clip(
				"Crouch_Fwd_Loop",
				0.18,
				clampf(move_speed_cur / CROUCH_SPEED, 0.65, 1.3),
			)
			rig.active_anim_id = "AN_CROUCH_WALK"
		elif held_prop_id == "box" or held_prop_id == "parcel":
			rig.play_studio_clip(
				"Walk_Carry_Loop",
				0.2,
				clampf(move_speed_cur / WALK_SPEED, 0.65, 1.3),
			)
			rig.active_anim_id = "AN_CARRY_WALK"
		elif sprint and move_speed_cur > WALK_SPEED * 1.18:
			rig.play_studio_clip(
				"Sprint_Loop",
				0.16,
				clampf(move_speed_cur / RUN_SPEED, 0.75, 1.25),
			)
			rig.active_anim_id = "AN_RUN"
		else:
			var rate := clampf(move_speed_cur / WALK_SPEED, 0.65, 1.35)
			rig.play_studio_clip("Walk_Loop", 0.18, -rate * 0.85 if back else rate)
			rig.active_anim_id = "AN_WALK_BACK" if back else "AN_WALK"
	elif is_crouching:
		rig.play_studio_clip("Crouch_Idle_Loop", 0.2, 1.0)
		rig.active_anim_id = "AN_CROUCH"
	elif held_prop_id == "phone":
		rig.play_studio_clip("Idle_TalkingPhone_Loop", 0.22, 1.0)
		rig.active_anim_id = "AN_PHONE"
	elif held_prop_id == "scanner":
		rig.play_studio_clip("Pistol_Idle_Loop", 0.2, 1.0)
		rig.active_anim_id = "AN_JOB_SCANNER"
	elif held_prop_id == "box" or held_prop_id == "parcel":
		rig.play_studio_clip("Walk_Carry_Loop", 0.2, 0.0)
		rig.active_anim_id = "AN_HOLD_TWO_HANDS"
	elif held_prop_id == "bucket" or held_prop_id == "food_bag":
		rig.play_studio_clip("Idle_Lantern_Loop", 0.22, 1.0)
		rig.active_anim_id = "AN_HOLD_ONE_HAND"
	elif held_prop_id == "mug":
		rig.play_studio_clip("Idle_Torch_Loop", 0.22, 1.0)
		rig.active_anim_id = "AN_DRINK"
	elif held_prop_id == "broom":
		rig.play_studio_clip("Idle_Loop", 0.18, 1.0)
		rig.active_anim_id = "AN_JOB_SWEEP"
	else:
		rig.play_studio_clip("Idle_Loop", 0.22, 1.0)
		rig.active_anim_id = "AN_IDLE"

	if rig.current_clip != prev_clip:
		studio_clip_changed.emit(
			rig.current_clip,
			rig.anim_player.speed_scale if rig.anim_player else 1.0,
		)


func _get_target_eye_height() -> float:
	if is_seated:
		return 1.24 if seated_is_pc_desk else 1.16
	if is_crouching:
		return 1.22
	return 1.66


func _update_camera(delta: float, interp_pos: Vector3, interp_bike_yaw: float, snap := false) -> void:
	var k := 1.0 if snap else 1.0 - exp(-16.0 * delta)
	var smooth_pos := Vector3(interp_pos.x, _cam_y_smooth, interp_pos.z)
	var third_person := camera_mode == CameraMode.THIRD_PERSON
	_third_person_blend = lerpf(_third_person_blend, 1.0 if third_person else 0.0, k)
	var eye_pos := smooth_pos + Vector3.UP * _eye_h_smooth
	var look_height := 1.12 if is_seated else (0.98 if is_crouching else 1.38)
	var chase_focus := smooth_pos + Vector3.UP * look_height
	var chase_distance := third_distance
	var first_fov := 72.0
	var chase_fov := 54.0
	var roll := 0.0

	if is_riding_bike and is_instance_valid(active_bike):
		_bike_mouse_idle_timer += delta
		if absf(bike_speed) > 0.65 and _bike_mouse_idle_timer > 0.30:
			var recenter_rate := 3.4 if third_person else 5.2
			_bike_look_offset_yaw = lerp_angle(
				_bike_look_offset_yaw,
				0.0,
				1.0 - exp(-recenter_rate * delta),
			)
		var spd_ratio := clampf(absf(bike_speed) / BIKE_MAX_SPEED, 0.0, 1.0)
		_bike_chase_yaw = lerp_angle(_bike_chase_yaw, interp_bike_yaw, 1.0 - exp(-7.2 * delta))
		yaw = wrapf(lerp_angle(interp_bike_yaw, _bike_chase_yaw, _third_person_blend) + _bike_look_offset_yaw, -PI, PI)
		eye_pos = smooth_pos + Vector3(0.0, 1.44, 0.16).rotated(Vector3.UP, interp_bike_yaw)
		chase_focus = smooth_pos + Vector3.UP * 1.52
		chase_distance = lerpf(3.9, 4.55, spd_ratio)
		first_fov = lerpf(72.0, 80.0, spd_ratio)
		chase_fov = lerpf(56.0, 64.0, spd_ratio)
		roll = _bike_lean_roll * lerpf(0.28, 0.14, _third_person_blend)
	elif not greenbound_fp_mode or (is_seated and seated_is_pc_desk) or hands_raised:
		var head_pos := rig.get_bone_world_pos("Head")
		if head_pos != Vector3.ZERO:
			var fwd := model_root.global_basis.z.normalized()
			eye_pos = head_pos + Vector3.UP * 0.145 + fwd * (0.075 if hide_head_in_fp else 0.195)

	_cam_roll_smooth = lerpf(_cam_roll_smooth, roll, k)
	cam_pivot.rotation = Vector3(pitch, yaw, _cam_roll_smooth)
	var view_basis := cam_pivot.global_basis

	if camera_mode == CameraMode.HAND_CLOSEUP:
		var left := rig.get_bone_world_pos("LeftHandMiddle1")
		var right := rig.get_bone_world_pos("RightHandMiddle1")
		var focus := smooth_pos + Vector3.UP * 1.15
		if closeup_target_hand == 1 and left != Vector3.ZERO:
			focus = left
		elif closeup_target_hand == 2 and right != Vector3.ZERO:
			focus = right
		elif left != Vector3.ZERO and right != Vector3.ZERO:
			focus = left.lerp(right, 0.5)
		cam_pivot.global_position = cam_pivot.global_position.lerp(focus + view_basis.x * 0.075 + view_basis.z * closeup_distance, k)
		camera.fov = lerpf(camera.fov, 46.0, k)
		_camera_arm_distance = 0.0
		_camera_body_limited = false
		return

	# Cast the shoulder camera from the character every render frame. A spring arm
	# updates its child at the physics rate, which made mouse orbit visibly step.
	var focus := eye_pos.lerp(chase_focus, _third_person_blend)
	var offset := (view_basis.z * chase_distance + view_basis.x * 0.34) * _third_person_blend
	var distance := offset.length()
	var clearance := distance
	if distance > 0.001:
		_camera_probe.transform = Transform3D(Basis.IDENTITY, focus)
		_camera_probe.motion = offset
		var hit := get_world_3d().direct_space_state.cast_motion(_camera_probe)
		if not hit.is_empty() and hit[0] < 1.0:
			clearance = maxf(0.0, distance * hit[0] - 0.035)
	_camera_arm_distance = clearance if snap else minf(clearance, lerpf(_camera_arm_distance, clearance, k))
	cam_pivot.global_position = focus + offset.normalized() * _camera_arm_distance
	camera.fov = lerpf(first_fov, chase_fov, _third_person_blend)
	# Hide the body with hysteresis if a wall brings the lens inside its shoulders.
	_camera_body_limited = third_person and _camera_arm_distance < (0.66 if _camera_body_limited else 0.46)


# ==============================================================================
# Input Handling — Direct FPS Look, 3-Slot Physical Carry/Throw, Bike & Menus
# ==============================================================================
func _unhandled_input(event: InputEvent) -> void:
	# While NPC Subtitle/Choice Dialogue is open, yield ALL keys/mouse cleanly to HUD!
	if dialogue_open:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = event.physical_keycode
		if kc in [KEY_ENTER, KEY_KP_ENTER] and seated_is_pc_desk and not phone_app_open and not menu_open:
			if arena and arena.has_method("use_forex_terminal"):
				arena.use_forex_terminal(self)
				return
		if kc == KEY_ESCAPE:
			if phone_app_open:
				set_phone_app_open(false)
			elif placement_mode:
				cancel_furniture_placement()
			elif dev_panel_open and not menu_open:
				set_dev_panel_open(false)
			else:
				set_menu_open(not menu_open)
			return
		if kc == KEY_M and not rig.live_typing_enabled:
			if phone_app_open:
				set_phone_app_open(false)
			set_menu_open(not menu_open)
			return
		if kc == KEY_P and not rig.live_typing_enabled and not menu_open and not is_using_toilet:
			set_phone_app_open(not phone_app_open)
			return
		if kc == KEY_F2:
			set_dev_panel_open(not dev_panel_open)
			return

	# Block gameplay inputs while Map/Pause Menu or Android Phone Overlay is open
	if menu_open or phone_app_open:
		return

	# During comedic Toilet sequence only allow camera toggle (V)
	if is_using_toilet:
		if (
			event is InputEventKey and event.pressed
			and not event.echo and event.physical_keycode == KEY_V
		):
			toggle_fp_tp()
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and not mouse_locked:
				set_mouse_locked(true)
				return
			if placement_mode and event.pressed:
				if arena and arena.has_method("confirm_furniture_place"):
					var placed_ok: bool = bool(
						arena.confirm_furniture_place(pending_furniture_id, pending_furniture_rot, placing_carried_parcel)
					)
					if placed_ok:
						if placing_carried_parcel:
							release_carried_item("parcel")
						placement_mode = false
						pending_furniture_id = ""
						placing_carried_parcel = false
						state_changed.emit()
				return
			if (
				event.pressed and held_prop_id == "phone" and not is_riding_bike
			):
				set_phone_app_open(true)
				return
			if (
				event.pressed and active_hotbar_idx == 2 and carried_item_id == "food_bag"
				and not is_riding_bike and not is_seated
			):
				_consume_carried_food_bag()
				return
			if fp_viewmodel:
				fp_viewmodel.set_action_pressed(event.pressed)
			if event.pressed:
				_trigger_tp_item_action()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if placement_mode and event.pressed:
				cancel_furniture_placement()
				return
			orbiting = event.pressed
			if not mouse_locked and DisplayServer.get_name() != "headless":
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if orbiting else Input.MOUSE_MODE_VISIBLE
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if camera_mode == CameraMode.FIRST_PERSON and greenbound_fp_mode and not is_riding_bike:
				select_hotbar((active_hotbar_idx - 1 + 3) % 3)
			elif camera_mode == CameraMode.THIRD_PERSON:
				third_distance = maxf(1.4, third_distance - 0.28)
			elif camera_mode == CameraMode.HAND_CLOSEUP:
				closeup_distance = maxf(0.24, closeup_distance - 0.06)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if camera_mode == CameraMode.FIRST_PERSON and greenbound_fp_mode and not is_riding_bike:
				select_hotbar((active_hotbar_idx + 1) % 3)
			elif camera_mode == CameraMode.THIRD_PERSON:
				third_distance = minf(6.8, third_distance + 0.28)
			elif camera_mode == CameraMode.HAND_CLOSEUP:
				closeup_distance = minf(1.6, closeup_distance + 0.06)

	elif event is InputEventMouseMotion and (mouse_locked or orbiting):
		var motion: Vector2 = event.screen_relative
		if is_riding_bike:
			_bike_mouse_idle_timer = 0.0
			if camera_mode == CameraMode.FIRST_PERSON:
				_bike_look_offset_yaw = clampf(
					_bike_look_offset_yaw - motion.x * mouse_sensitivity,
					-1.25,
					1.25,
				)
				pitch = clampf(pitch - motion.y * mouse_sensitivity, -0.65, 0.52)
			else:
				_bike_look_offset_yaw = wrapf(
					_bike_look_offset_yaw - motion.x * mouse_sensitivity,
					-PI,
					PI,
				)
				pitch = clampf(pitch - motion.y * mouse_sensitivity, -0.75, 0.42)
		else:
			yaw = wrapf(yaw - motion.x * mouse_sensitivity, -PI, PI)
			var min_p := -1.35 if camera_mode == CameraMode.FIRST_PERSON else -1.22
			var max_p := 1.25 if camera_mode == CameraMode.FIRST_PERSON else 1.06
			pitch = clampf(pitch - motion.y * mouse_sensitivity, min_p, max_p)
			if fp_viewmodel and camera_mode == CameraMode.FIRST_PERSON:
				fp_viewmodel.add_mouse_sway(motion)

	elif event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = event.physical_keycode
		if kc == KEY_TAB:
			set_mouse_locked(not mouse_locked)
			return

		if rig.live_typing_enabled:
			var slot := _keycode_to_finger_slot(kc)
			if slot >= 0:
				rig.trigger_live_finger_tap(slot)
				return

		# Physical 3-slot Hotbar: [1] Tay không, [2] Điện thoại, [3] Đang cầm
		if (
			not hands_raised and not is_seated and not is_riding_bike
		):
			if kc == KEY_1:
				select_hotbar(0)
				return
			elif kc == KEY_2:
				select_hotbar(1)
				return
			elif kc == KEY_3:
				select_hotbar(2)
				return

		match kc:
			KEY_V:
				toggle_fp_tp()
			KEY_G:
				if not is_riding_bike and not is_seated and not placement_mode:
					if carried_item_id != "":
						throw_carried_item()
					elif active_hotbar_idx == 1:
						toast_requested.emit(
							"📱 Điện thoại luôn mang theo người, không thể ném!",
							Color("#94a3b8"),
						)
			KEY_F:
				if (
					not is_riding_bike and not is_seated and not placement_mode and arena
					and arena.has_method("pickup_aimed_furniture") and camera
				):
					arena.pickup_aimed_furniture(
						camera.global_position,
						-camera.global_transform.basis.z,
						self,
					)
			KEY_SPACE:
				if is_riding_bike:
					return
				if is_seated:
					stand_up_from_desk()
					return
				if rig.preview_anim_id != "":
					stop_preview_anim()
				if is_on_floor():
					velocity.y = JUMP_VELOCITY
					is_crouching = false
					rig.play_oneshot_clip("Jump_Start", 0.06, 1.2)
					_oneshot_timer = 0.22
					_play_sfx("jump", -5.0)
			KEY_C:
				if not is_seated and not is_riding_bike:
					stop_preview_anim()
					is_crouching = not is_crouching
					state_changed.emit()
			KEY_T:
				set_hands_raised(not hands_raised)
			KEY_B:
				if placement_mode:
					cancel_furniture_placement()
				elif arena and arena.has_method("start_parcel_placement"):
					arena.start_parcel_placement(self)
				else:
					set_debug_bones(not rig.debug_bones_visible)
			KEY_E:
				if is_riding_bike:
					exit_motorbike()
				elif is_seated:
					stand_up_from_desk()
				elif not placement_mode:
					_handle_interact()
			KEY_R:
				if placement_mode:
					pending_furniture_rot = fmod(pending_furniture_rot + 45.0, 360.0)
					_play_sfx("ui_click", -5.0, 1.05)
				elif (
					held_prop_id == "bucket"
					and camera_mode == CameraMode.FIRST_PERSON and fp_viewmodel
				):
					fp_viewmodel.refill_water()
					toast_requested.emit("💧 Đã đổ đầy xô nước (6.0 L)", Color("#38bdf8"))
				elif not arena or not arena.has_method("start_parcel_placement"):
					reset_all()
			KEY_1:
				set_hand_pose(StudioAnimRig.HandPose.RELAXED)
			KEY_2:
				set_hand_pose(StudioAnimRig.HandPose.OPEN)
			KEY_3:
				set_hand_pose(StudioAnimRig.HandPose.FIST)
			KEY_4:
				set_hand_pose(StudioAnimRig.HandPose.POINT)
			KEY_5:
				set_hand_pose(StudioAnimRig.HandPose.THUMBS_UP)
			KEY_6:
				set_hand_pose(StudioAnimRig.HandPose.PEACE)
			KEY_7:
				set_hand_pose(StudioAnimRig.HandPose.TYPING)
			KEY_8:
				set_hand_pose(StudioAnimRig.HandPose.WAVE)
			KEY_9:
				set_hand_pose(StudioAnimRig.HandPose.COUNT)


func _trigger_tp_item_action() -> void:
	if camera_mode == CameraMode.FIRST_PERSON and greenbound_fp_mode:
		return
	match held_prop_id:
		"scanner":
			_tp_scanner_timer = 0.35
			if scanner_beam_node and is_instance_valid(scanner_beam_node):
				scanner_beam_node.visible = true
			rig.play_oneshot_clip("Pistol_Shoot", 0.06, 1.0)
			_oneshot_timer = 0.55
		"bucket":
			rig.play_oneshot_clip("Farm_Watering", 0.12, 1.1)
			_oneshot_timer = 1.4
		"mug":
			rig.play_oneshot_clip("Consume", 0.12, 1.0)
			_oneshot_timer = 1.2


func _keycode_to_finger_slot(kc: Key) -> int:
	match kc:
		KEY_Q, KEY_A, KEY_Z, KEY_1, KEY_SHIFT:
			return 0
		KEY_W, KEY_S, KEY_X, KEY_2:
			return 1
		KEY_E, KEY_D, KEY_C, KEY_3:
			return 2
		KEY_R, KEY_T, KEY_F, KEY_G, KEY_V, KEY_B, KEY_4, KEY_5:
			return 3
		KEY_SPACE:
			return 4 if randi() % 2 == 0 else 5
		KEY_Y, KEY_U, KEY_H, KEY_J, KEY_N, KEY_M, KEY_6, KEY_7:
			return 6
		KEY_I, KEY_K, KEY_COMMA, KEY_8:
			return 7
		KEY_O, KEY_L, KEY_PERIOD, KEY_9:
			return 8
		KEY_P, KEY_SEMICOLON, KEY_SLASH, KEY_0, KEY_ENTER, KEY_BACKSPACE:
			return 9
	return -1


# ==============================================================================
# Physical Carry & Throw System API
# ==============================================================================
func get_carried_label() -> String:
	if carried_item_id == "":
		return "Trống"
	if carried_item_label != "":
		return carried_item_label
	return _default_item_label(carried_item_id)


func _default_item_label(item_id: String) -> String:
	if DEFAULT_ITEM_LABELS.has(item_id):
		return String(DEFAULT_ITEM_LABELS[item_id])
	return item_id.capitalize()


func pickup_world_item(item_id: String, label: String = "", meta: Dictionary = { }) -> bool:
	if item_id == "":
		return false
	if item_id == "phone":
		select_hotbar(1)
		return true

	# If already carrying another physical item, drop the old one cleanly first!
	if carried_item_id != "":
		_drop_carried_item_internal(2.1)

	stop_preview_anim()
	if is_seated:
		stand_up_from_desk()
	hands_raised = false
	if rig:
		rig.finger_override_active = false

	carried_item_id = item_id
	carried_item_label = label if label != "" else String(
		meta.get("label", _default_item_label(item_id))
	)
	carried_item_meta = meta.duplicate(true)
	if not carried_item_meta.has("label"):
		carried_item_meta["label"] = carried_item_label

	active_hotbar_idx = 2
	_set_held_prop_internal(carried_item_id)
	_play_sfx("ui_click", -5.0, 1.12)
	toast_requested.emit("✋ Đã cầm: %s  |  [G] Ném" % carried_item_label, Color("#38bdf8"))
	state_changed.emit()
	return true


func throw_carried_item(throw_strength: float = 7.2) -> void:
	# Phone is permanently owned and can NEVER be dropped or thrown!
	if carried_item_id == "" or carried_item_id == "phone":
		return
	if carried_item_id == "parcel" and arena and camera and arena.has_method("open_held_parcel_at_floor"):
		var aim := -camera.global_transform.basis.z.normalized()
		if arena.open_held_parcel_at_floor(self, aim):
			return
	_drop_carried_item_internal(throw_strength)
	if rig:
		rig.play_oneshot_clip("OverhandThrow", 0.08, 1.25)
		_oneshot_timer = 0.42
	_play_sfx("jump", -4.5, 1.18)
	state_changed.emit()

func release_carried_item(expected_id: String) -> bool:
	if expected_id.is_empty() or carried_item_id != expected_id:
		return false
	carried_item_id = ""
	carried_item_label = ""
	carried_item_meta = { }
	if active_hotbar_idx == 2:
		active_hotbar_idx = 0
		_set_held_prop_internal("")
	state_changed.emit()
	return true

func _drop_carried_item_internal(throw_strength: float) -> void:
	var item_id := carried_item_id
	if item_id == "" or item_id == "phone":
		return
	var meta := carried_item_meta.duplicate(true)
	if not meta.has("label") and carried_item_label != "":
		meta["label"] = carried_item_label

	var aim_origin := global_position + Vector3.UP * (1.05 if is_crouching else 1.45)
	var aim_fwd := -camera.global_transform.basis.z.normalized() if (
		camera and is_instance_valid(camera)
	) else Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, yaw)
	var aim_right := camera.global_transform.basis.x.normalized() if (
		camera and is_instance_valid(camera)
	) else Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, yaw)
	var spawn_pos := aim_origin + aim_fwd * 0.68 + aim_right * 0.10 - Vector3(0.0, 0.12, 0.0)

	# Prevent throwing items through thin interior walls
	if is_inside_tree() and get_world_3d() != null:
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(aim_origin, spawn_pos, 1)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			spawn_pos = (hit.position as Vector3) - aim_fwd * 0.20

	var upward_boost := 1.65 if throw_strength >= 4.0 else 0.55
	var throw_vel := aim_fwd * throw_strength + Vector3(0.0, upward_boost, 0.0) + Vector3(
		velocity.x,
		0.0,
		velocity.z,
	) * 0.35

	release_carried_item(item_id)

	if arena and arena.has_method("spawn_thrown_item"):
		arena.spawn_thrown_item(item_id, spawn_pos, throw_vel, meta)


func _consume_carried_food_bag() -> void:
	var food_name := String(carried_item_meta.get("label", carried_item_label))
	if food_name == "":
		food_name = "Túi đồ ăn GrabBite"
	var effects: Vector3 = carried_item_meta.get("food_effects", Vector3(45.0, 30.0, 12.0))
	if not release_carried_item("food_bag"):
		return
	_play_sfx("eat_crunch", -3.5, 1.0)
	if rig:
		rig.play_oneshot_clip("Consume", 0.10, 1.1)
		_oneshot_timer = 0.8
	modify_stats(
		effects.x,
		effects.y,
		10.0,
		effects.z,
		0,
		"🍔 GRABBITE · %s · No +%d, Khát +%d, Vui +%d" % [food_name, int(effects.x), int(effects.y), int(effects.z)],
	)
	state_changed.emit()


# ==============================================================================
# Sofa / Chair / PC Desk Seating & Comedic Toilet Sequence API
# ==============================================================================
func _seat_yaw_from_transform(xf: Transform3D) -> float:
	# Godot forward is -Z; camera looks along -Z rotated by yaw -> yaw = atan2(basis.z.x, basis.z.z)
	return atan2(xf.basis.z.x, xf.basis.z.z)


func sit_at_spot(
	seat_xf: Transform3D,
	seat_label: String = "Ghế",
	is_pc_desk: bool = false,
) -> void:
	stop_preview_anim()
	if is_riding_bike:
		exit_motorbike()
	if placement_mode:
		cancel_furniture_placement()
	if is_using_toilet:
		_cancel_toilet_sequence()
	if not is_seated:
		saved_stand_pos = global_position
	is_seated = true
	seated_is_pc_desk = is_pc_desk
	seated_label = tr(seat_label)
	_active_seat_xf = seat_xf
	is_crouching = false
	hands_raised = false
	# Keep carried_item_id safe in slot 2 while resting hands empty on seat
	active_hotbar_idx = 0
	_set_held_prop_internal("")
	if rig:
		rig.hand_pose = StudioAnimRig.HandPose.TYPING if is_pc_desk else StudioAnimRig \
				.HandPose \
				.RELAXED
		rig.finger_override_active = is_pc_desk
	global_position = seat_xf.origin
	velocity = Vector3.ZERO
	move_speed_cur = 0.0
	yaw = _seat_yaw_from_transform(seat_xf)
	pitch = (-0.30 if camera_mode == CameraMode.FIRST_PERSON else -0.24) if is_pc_desk else -0.05
	if model_root:
		model_root.rotation.y = yaw + PI
	_sync_interp_snap()
	_play_sfx("ui_click", -6.0, 0.96)
	if not is_pc_desk:
		var rest := "🛋️ Đang thư giãn tại %s (+3 Cảm xúc/giây)  ·  [E] / [Space] Đứng dậy" % seat_label
		if seat_label.begins_with("SHOP_"):
			rest = tr("SHOP_REST").format({"seat": seated_label})
		toast_requested.emit(rest, Color("#38bdf8"))
	state_changed.emit()


func sit_at_desk() -> void:
	if not arena or not arena.has_method("get_seat_transform"):
		return
	var seat_xf: Transform3D = arena.get_seat_transform()
	sit_at_spot(seat_xf, "Bàn Trading PC", true)


func stand_up() -> void:
	stand_up_from_desk()


func stand_up_from_desk() -> void:
	if not is_seated:
		return
	is_seated = false
	seated_is_pc_desk = false
	seated_label = ""
	if rig:
		rig.live_typing_enabled = false
		rig.finger_override_active = false
	if saved_stand_pos != Vector3.ZERO:
		global_position = saved_stand_pos
	else:
		var back_out := -_active_seat_xf.basis.z.normalized() * 0.72
		global_position = _active_seat_xf.origin + Vector3(back_out.x, 0.05, back_out.z)
	velocity = Vector3.ZERO
	if rig:
		rig.hand_pose = StudioAnimRig.HandPose.RELAXED
	_sync_interp_snap()
	_play_sfx("ui_click", -6.5, 1.04)
	state_changed.emit()


func start_toilet_sequence(stand_pos: Vector3, bowl_pos: Vector3) -> void:
	if is_using_toilet:
		return
	if is_seated:
		stand_up_from_desk()
	if is_riding_bike:
		exit_motorbike()
	if placement_mode:
		cancel_furniture_placement()
	if phone_app_open:
		set_phone_app_open(false)
	stop_preview_anim()

	is_using_toilet = true
	is_crouching = false
	hands_raised = false
	_toilet_timer = TOILET_DURATION
	_toilet_stand_pos = stand_pos
	_toilet_bowl_pos = bowl_pos
	_toilet_start_bladder = bladder

	var eye_from := stand_pos + Vector3(0.0, 1.60, 0.0)
	var to_bowl := bowl_pos - eye_from
	var horiz_len := Vector2(to_bowl.x, to_bowl.z).length()
	if horiz_len > 0.05:
		_toilet_target_yaw = atan2(-to_bowl.x, -to_bowl.z)
	else:
		_toilet_target_yaw = yaw
	_toilet_target_pitch = clampf(atan2(to_bowl.y, maxf(0.18, horiz_len)), -1.15, -0.40)

	velocity = Vector3.ZERO
	move_speed_cur = 0.0

	if fp_viewmodel:
		fp_viewmodel.set_action_pressed(false)
		fp_viewmodel.start_pee_vfx(_get_pee_stream_origin(global_position), _toilet_bowl_pos)

	var sm := _get_sound_manager()
	if sm and sm.has_method("set_pee_stream"):
		sm.call("set_pee_stream", true)
	toast_requested.emit("🚽 Đang giải quyết nỗi buồn...", Color("#fde047"))
	state_changed.emit()


func _get_pee_stream_origin(base_pos: Vector3) -> Vector3:
	var fwd := Vector3(-sin(_toilet_target_yaw), 0.0, -cos(_toilet_target_yaw))
	return base_pos + Vector3(0.0, 0.90, 0.0) + fwd * 0.20


func _process_toilet_visuals(dt: float, interp_pos: Vector3) -> void:
	yaw = lerp_angle(yaw, _toilet_target_yaw, 1.0 - exp(-9.0 * dt))
	pitch = lerpf(pitch, _toilet_target_pitch, 1.0 - exp(-9.0 * dt))
	var elapsed := TOILET_DURATION - _toilet_timer
	var fade_in := clampf(elapsed / 0.22, 0.0, 1.0)
	var fade_out := clampf(_toilet_timer / 0.28, 0.0, 1.0)
	var intensity := minf(fade_in, fade_out)
	if fp_viewmodel:
		fp_viewmodel.update_pee_vfx(
			dt,
			_get_pee_stream_origin(interp_pos),
			_toilet_bowl_pos,
			intensity,
		)


func _tick_toilet_sequence(delta: float) -> void:
	_toilet_timer = maxf(0.0, _toilet_timer - delta)
	var frac := clampf(_toilet_timer / TOILET_DURATION, 0.0, 1.0)
	bladder = lerpf(0.0, _toilet_start_bladder, frac)
	if _toilet_timer <= 0.0:
		_finish_toilet_sequence()


func _finish_toilet_sequence() -> void:
	is_using_toilet = false
	if fp_viewmodel:
		fp_viewmodel.stop_pee_vfx()
	var sm := _get_sound_manager()
	if sm and sm.has_method("set_pee_stream"):
		sm.call("set_pee_stream", false)
	_play_sfx("wc_flush", -3.0, 1.0)
	bladder = 0.0
	_bladder_warned = false
	modify_stats(0.0, 0.0, 0.0, 14.0, 0, "🚽 Nhẹ cả người! Buồn ỉa → 0%, Cảm xúc +14%")
	state_changed.emit()


func _cancel_toilet_sequence() -> void:
	if not is_using_toilet:
		return
	is_using_toilet = false
	_toilet_timer = 0.0
	if fp_viewmodel:
		fp_viewmodel.stop_pee_vfx()
	var sm := _get_sound_manager()
	if sm and sm.has_method("set_pee_stream"):
		sm.call("set_pee_stream", false)


# ==============================================================================
# Public Survival, Waypoint, Dialogue & Menu API (for GtaDistrictHUD & DistrictAWorld)
# ==============================================================================
func _can_capture_mouse() -> bool:
	return not menu_open and not dev_panel_open and not phone_app_open and not dialogue_open


func set_menu_open(open: bool) -> void:
	menu_open = open
	if open:
		orbiting = false
		mouse_locked = false
		if fp_viewmodel:
			fp_viewmodel.set_action_pressed(false)
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif _can_capture_mouse() and DisplayServer.get_name() != "headless":
		mouse_locked = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	state_changed.emit()


func set_phone_app_open(open: bool) -> void:
	if phone_app_open == open:
		return
	phone_app_open = open
	if fp_viewmodel:
		fp_viewmodel.set_phone_ui_open(open)
	_play_sfx("ui_open" if open else "ui_click", -5.0)
	if open:
		orbiting = false
		mouse_locked = false
		if fp_viewmodel:
			fp_viewmodel.set_action_pressed(false)
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif _can_capture_mouse() and DisplayServer.get_name() != "headless":
		mouse_locked = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	state_changed.emit()


func set_dialogue_open(open: bool) -> void:
	if dialogue_open == open:
		return
	dialogue_open = open
	if open:
		orbiting = false
		mouse_locked = false
		velocity.x = 0.0
		velocity.z = 0.0
		move_speed_cur = 0.0
		if fp_viewmodel:
			fp_viewmodel.set_action_pressed(false)
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif _can_capture_mouse() and DisplayServer.get_name() != "headless":
		mouse_locked = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	state_changed.emit()


func set_dev_panel_open(open: bool) -> void:
	dev_panel_open = open
	if open:
		orbiting = false
		mouse_locked = false
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif _can_capture_mouse() and DisplayServer.get_name() != "headless":
		mouse_locked = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	state_changed.emit()


func start_furniture_placement(furn_id: String, from_parcel: bool = false) -> void:
	if is_seated:
		stand_up_from_desk()
	if is_riding_bike:
		exit_motorbike()
	if is_using_toilet:
		_cancel_toilet_sequence()
	if phone_app_open:
		set_phone_app_open(false)
	if menu_open:
		set_menu_open(false)
	if not mouse_locked:
		set_mouse_locked(true)
	placement_mode = true
	placing_carried_parcel = from_parcel
	pending_furniture_id = furn_id
	pending_furniture_rot = 0.0
	_play_sfx("ui_open", -5.0)
	toast_requested.emit(
		"🛋️ PHÒNG 101 · Nhìn xuống sàn. [Chuột trái] Kê  |  [R] Xoay  |  [Esc] Hủy",
		Color("#38bdf8"),
	)
	state_changed.emit()


func cancel_furniture_placement() -> void:
	if not placement_mode:
		return
	placement_mode = false
	placing_carried_parcel = false
	pending_furniture_id = ""
	if arena and arena.has_method("clear_furniture_preview"):
		arena.clear_furniture_preview()
	_play_sfx("ui_click", -6.0)
	state_changed.emit()


func enter_motorbike(bike_node: Node3D) -> void:
	if not bike_node or is_riding_bike:
		return
	if is_seated:
		stand_up_from_desk()
	if placement_mode:
		cancel_furniture_placement()
	if phone_app_open:
		set_phone_app_open(false)
	if is_using_toilet:
		_cancel_toilet_sequence()
	is_riding_bike = true
	is_crouching = false
	hands_raised = false
	active_bike = bike_node
	bike_speed = 0.0
	_bike_steer_smooth = 0.0
	_bike_lean_roll = 0.0
	_bike_cash_warned = false
	_bike_yaw = bike_node.global_rotation.y
	_bike_prev_yaw = _bike_yaw
	_bike_chase_yaw = _bike_yaw
	_bike_look_offset_yaw = 0.0
	_bike_mouse_idle_timer = 1.0
	yaw = _bike_yaw
	pitch = -0.07 if camera_mode == CameraMode.FIRST_PERSON else -0.22
	global_position = bike_node.global_position + Vector3(0.0, 0.04, 0.0)
	velocity = Vector3.ZERO
	_sync_interp_snap()

	_bike_disabled_cols.clear()
	for c in bike_node.find_children("*", "CollisionShape3D", true, false):
		if c is CollisionShape3D and not c.disabled:
			c.disabled = true
			_bike_disabled_cols.append(c)

	var sm := _get_sound_manager()
	if sm:
		sm.set_motorbike_audio(true, 0.0)
	toast_requested.emit(
		"🏍️ Đã lên Xe Máy Thuê! [W/S] Ga/Phanh | [A/D] Lái | [Space] Phanh tay | [E] Xuống xe",
		Color("#2dd4bf"),
	)
	state_changed.emit()


func exit_motorbike() -> void:
	if not is_riding_bike:
		return
	var bike := active_bike
	is_riding_bike = false
	active_bike = null
	bike_speed = 0.0
	_bike_steer_smooth = 0.0
	_bike_lean_roll = 0.0
	_bike_look_offset_yaw = 0.0
	for c in _bike_disabled_cols:
		if is_instance_valid(c):
			c.disabled = false
	_bike_disabled_cols.clear()
	if bike and is_instance_valid(bike):
		bike.global_position = global_position
		bike.global_rotation = Vector3(0.0, _bike_yaw, 0.0)
		var right_v := Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, _bike_yaw)
		var back_v := Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, _bike_yaw)
		var dismount_candidates: Array[Vector3] = [-right_v * 0.95, right_v * 0.95, back_v * 1.15]
		var chosen_offset := dismount_candidates[0]
		if is_inside_tree():
			for cand in dismount_candidates:
				if not test_move(global_transform, cand + Vector3(0.0, 0.08, 0.0)):
					chosen_offset = cand
					break
		global_position = bike.global_position + chosen_offset + Vector3(0.0, 0.08, 0.0)
	yaw = _bike_yaw
	if model_root:
		model_root.position = Vector3.ZERO
		model_root.rotation.y = yaw + PI
	velocity = Vector3.ZERO
	_sync_interp_snap()
	var sm := _get_sound_manager()
	if sm:
		sm.set_motorbike_audio(false, 0.0)
	toast_requested.emit("🅿️ Đã xuống Xe Máy Thuê", Color("#94a3b8"))
	state_changed.emit()


func set_time_preset(preset: Variant) -> void:
	if preset is String:
		match String(preset).to_lower():
			"morning":
				game_minutes = 480.0 # 08:00
			"afternoon":
				game_minutes = 990.0 # 16:30
			"sunset":
				game_minutes = 1095.0 # 18:15
			"night":
				game_minutes = 1290.0 # 21:30
			_:
				if String(preset).is_valid_float():
					game_minutes = fposmod(String(preset).to_float(), 1440.0)
	else:
		game_minutes = fposmod(maxf(0.0, float(preset)), 1440.0)
	stats_changed.emit()
	state_changed.emit()


func set_waypoint(pos: Vector3, label: String) -> void:
	active_waypoint = pos
	active_waypoint_label = label
	if arena and arena.has_method("set_waypoint_beacon"):
		arena.set_waypoint_beacon(pos, label)
	toast_requested.emit("📍 Đã ghim GPS: %s" % label, Color("#38bdf8"))
	stats_changed.emit()
	state_changed.emit()


func modify_stats(
	d_hunger: float,
	d_thirst: float,
	d_bladder: float,
	d_mood: float,
	d_cash: int = 0,
	toast: String = "",
) -> void:
	hunger = clampf(hunger + d_hunger, 0.0, 100.0)
	thirst = clampf(thirst + d_thirst, 0.0, 100.0)
	bladder = clampf(bladder + d_bladder, 0.0, 100.0)
	mood = clampf(mood + d_mood, 0.0, 100.0)
	cash = maxi(0, cash + d_cash)
	if d_cash != 0:
		_play_sfx("cash_register", -5.0)
	if bladder < 65.0:
		_bladder_warned = false
	if hunger > 35.0:
		_hunger_warned = false
	if thirst > 35.0:
		_thirst_warned = false
	stats_changed.emit()
	if toast != "":
		var col := Color("#4ade80") if (d_cash >= 0 and d_mood >= 0.0) else Color("#fbbf24")
		toast_requested.emit(toast, col)


func advance_time(minutes: float) -> void:
	game_minutes += minutes
	while game_minutes >= 1440.0:
		game_minutes -= 1440.0
		day_number += 1
	stats_changed.emit()


# ==============================================================================
# Public Camera / 3-Slot Hotbar / Catalog Preview API
# ==============================================================================
func select_hotbar(idx: int) -> void:
	idx = clampi(idx, 0, 2)
	active_hotbar_idx = idx
	stop_preview_anim()
	if is_seated:
		stand_up_from_desk()
	hands_raised = false
	if rig:
		rig.finger_override_active = false
	match idx:
		0:
			_set_held_prop_internal("")
		1:
			_set_held_prop_internal("phone")
		2:
			_set_held_prop_internal(carried_item_id)
	state_changed.emit()


func play_catalog_anim(anim_id: String) -> void:
	if (
		is_seated
		and anim_id not in ["AN_TYPE", "AN_MOUSE", "AN_SIT_IDLE", "AN_DESK_SLEEP", "AN_DESK_SLAM"]
	):
		stand_up_from_desk()
	hands_raised = false
	if rig:
		rig.finger_override_active = false
	rig.preview_anim_id = anim_id
	var info := IanAnimCatalog.find_anim(anim_id)
	var prop_id: String = info.get("prop", "")
	hold_hand_pref = int(info.get("hand", 0))
	_set_held_prop_internal(prop_id)
	rig.play_gdd_anim(anim_id, 0.18, 1.0)
	studio_clip_changed.emit(rig.current_clip, 1.0)
	state_changed.emit()


func play_raw_studio_clip(clip_name: String) -> void:
	if is_seated:
		stand_up_from_desk()
	hands_raised = false
	if rig:
		rig.finger_override_active = false
	rig.preview_anim_id = clip_name
	rig.active_anim_id = clip_name
	rig.play_studio_clip(clip_name, 0.18, 1.0)
	studio_clip_changed.emit(clip_name, 1.0)
	state_changed.emit()


func stop_preview_anim() -> void:
	if not rig or rig.preview_anim_id == "":
		return
	rig.preview_anim_id = ""
	state_changed.emit()


func set_greenbound_fp_mode(val: bool) -> void:
	greenbound_fp_mode = val
	state_changed.emit()


func toggle_fp_tp() -> void:
	if camera_mode == CameraMode.FIRST_PERSON:
		set_camera_mode(CameraMode.THIRD_PERSON)
	else:
		set_camera_mode(CameraMode.FIRST_PERSON)


func cycle_camera_mode() -> void:
	set_camera_mode(((int(camera_mode) + 1) % 3) as CameraMode)


func set_camera_mode(mode: CameraMode) -> void:
	camera_mode = mode
	if mode == CameraMode.FIRST_PERSON:
		if is_seated and seated_is_pc_desk:
			pitch = -0.32
	elif mode == CameraMode.THIRD_PERSON and is_riding_bike:
		_bike_chase_yaw = _bike_yaw
		pitch = -0.22
	elif mode == CameraMode.HAND_CLOSEUP:
		hands_raised = true
		rig.finger_override_active = true
		yaw = model_root.rotation.y
		pitch = -0.18
	state_changed.emit()


func set_hide_head_in_fp(val: bool) -> void:
	hide_head_in_fp = val
	state_changed.emit()


func set_debug_bones(val: bool) -> void:
	rig.set_debug_bones(val)
	state_changed.emit()


func set_hands_raised(val: bool) -> void:
	if val:
		stop_preview_anim()
	hands_raised = val
	rig.finger_override_active = val
	if val and is_seated:
		stand_up_from_desk()
	state_changed.emit()


func set_hand_pose(pose: StudioAnimRig.HandPose) -> void:
	stop_preview_anim()
	rig.hand_pose = pose
	rig.finger_override_active = (pose != StudioAnimRig.HandPose.RELAXED)
	if pose != StudioAnimRig.HandPose.RELAXED and pose != StudioAnimRig.HandPose.TYPING:
		hands_raised = true
	state_changed.emit()


func equip_prop(prop_id: String) -> void:
	stop_preview_anim()
	if is_seated:
		stand_up_from_desk()
	hands_raised = false
	if rig:
		rig.finger_override_active = false
	if prop_id == "":
		active_hotbar_idx = 0
		_set_held_prop_internal("")
	elif prop_id == "phone":
		active_hotbar_idx = 1
		_set_held_prop_internal("phone")
	else:
		carried_item_id = prop_id
		carried_item_label = _default_item_label(prop_id)
		carried_item_meta = { "label": carried_item_label }
		active_hotbar_idx = 2
		_set_held_prop_internal(prop_id)
	state_changed.emit()


func _set_held_prop_internal(prop_id: String) -> void:
	held_prop_id = prop_id
	_clear_tp_prop_meshes()
	if fp_viewmodel:
		fp_viewmodel.set_item(prop_id)
		fp_viewmodel.set_phone_ui_open(phone_app_open)
	if arena:
		if prop_id == "" and arena.has_method("show_all_table_props"):
			arena.show_all_table_props()
		elif prop_id != "" and arena.has_method("set_prop_visible_on_table"):
			arena.set_prop_visible_on_table(prop_id, false)
	if prop_id != "":
		_spawn_tp_prop_meshes(prop_id)


func set_hold_hand_pref(pref: int) -> void:
	hold_hand_pref = pref
	if held_prop_id != "":
		_clear_tp_prop_meshes()
		_spawn_tp_prop_meshes(held_prop_id)
	state_changed.emit()


func reset_all() -> void:
	stop_preview_anim()
	if is_riding_bike:
		exit_motorbike()
	if placement_mode:
		cancel_furniture_placement()
	if phone_app_open:
		set_phone_app_open(false)
	if dialogue_open:
		set_dialogue_open(false)
	if is_using_toilet:
		_cancel_toilet_sequence()
	is_seated = false
	seated_is_pc_desk = false
	seated_label = ""
	is_crouching = false
	hands_raised = false
	if rig:
		rig.live_typing_enabled = false
		rig.finger_override_active = false
	rig.wrist_twist_offset = 0.0
	if arena and arena.has_method("start_parcel_placement") and not carried_item_id.is_empty():
		select_hotbar(2)
	else:
		release_carried_item(carried_item_id)
		select_hotbar(0)
	if rig:
		rig.hand_pose = StudioAnimRig.HandPose.RELAXED
	global_position = initial_spawn_pos
	velocity = Vector3.ZERO
	yaw = initial_spawn_yaw
	pitch = initial_spawn_pitch
	if model_root:
		model_root.position = Vector3.ZERO
		model_root.rotation.y = yaw + PI
	set_camera_mode(CameraMode.FIRST_PERSON)
	snap_camera_now()
	state_changed.emit()


func set_mouse_locked(val: bool) -> void:
	mouse_locked = val
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mouse_locked else Input.MOUSE_MODE_VISIBLE
	state_changed.emit()


func release_mouse() -> void:
	orbiting = false
	mouse_locked = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	state_changed.emit()


func _handle_interact() -> void:
	if not arena or menu_open or dialogue_open or is_using_toilet:
		return
	if carried_item_id == "parcel" and arena.has_method("start_parcel_placement") and arena.start_parcel_placement(self):
		return
	var target: String = arena.get_nearest_target_id()
	if target == "":
		return
	if target == "stand_up":
		stand_up_from_desk()
		return
	if arena.has_method("handle_world_interaction"):
		var handled: bool = arena.handle_world_interaction(target, self)
		if handled:
			return
	if target == "sit_desk":
		sit_at_desk()
	elif target.begins_with("prop:"):
		var pid := target.substr(5)
		if held_prop_id == pid and pid != "phone":
			carried_item_id = ""
			carried_item_label = ""
			carried_item_meta = { }
			select_hotbar(0)
		else:
			pickup_world_item(pid, _default_item_label(pid))


func _clear_tp_prop_meshes() -> void:
	scanner_beam_node = null
	_broom_mesh = null
	_broom_phase = 0.0
	_broom_blend = 0.0
	if is_instance_valid(_broom_ik):
		_broom_ik.active = false
	for n in active_prop_nodes:
		if is_instance_valid(n):
			n.queue_free()
	active_prop_nodes.clear()


func _spawn_tp_prop_meshes(prop_id: String) -> void:
	if prop_id == "":
		return
	if prop_id == "broom" and rig.preview_anim_id in ["", "AN_JOB_SWEEP"]:
		_broom_mesh = RigTestArena.create_prop_mesh("broom")
		_broom_mesh.name = "HeldBroom"
		_broom_mesh.top_level = true
		add_child(_broom_mesh)
		active_prop_nodes.append(_broom_mesh)
		_update_broom_pose(0.0, model_root.visible)
		return
	var use_left := (hold_hand_pref == 1)
	var socket := left_prop_socket if use_left else right_prop_socket
	if not socket:
		return
	var prop_node: Node3D
	if prop_id == "bucket":
		prop_node = _create_simple_bucket()
	elif prop_id == "parcel":
		prop_node = GreenboundViewmodel.create_parcel_mesh()
	elif prop_id == "food_bag":
		prop_node = GreenboundViewmodel.create_food_bag_mesh()
	elif prop_id == "trash":
		prop_node = GreenboundViewmodel.create_trash_mesh()
	else:
		prop_node = RigTestArena.create_prop_mesh(prop_id)

	var s := 1.0 if use_left else -1.0
	match prop_id:
		"scanner":
			var grip_basis := Basis(
				Vector3(0.0, 0.0, -s),
				Vector3(-s, 0.0, 0.0),
				Vector3(0.0, 1.0, 0.0),
			)
			prop_node.basis = grip_basis
			prop_node.position = grip_basis * Vector3(0.0, -0.072, 0.006) + Vector3(0.0, 0.0, 0.012)
			scanner_beam_node = prop_node.find_child("ScanLaserBeam", true, false)
		"phone":
			prop_node.rotation_degrees = Vector3(0.0, 0.0, 10.0 * s)
			prop_node.position = Vector3(-0.006 * s, -0.055, 0.014)
		"mug":
			prop_node.position = Vector3(0.032 * s, 0.012, 0.036)
			prop_node.rotation_degrees = Vector3(0.0, 0.0, 90.0 * s)
		"bucket":
			prop_node.position = Vector3(0.11 * s, 0.02, 0.04)
			prop_node.rotation_degrees = Vector3(0.0, 0.0, 90.0 * s)
		"food_bag", "trash":
			prop_node.position = Vector3(0.08 * s, -0.04, 0.04)
			prop_node.rotation_degrees = Vector3(0.0, 0.0, 90.0 * s)
		"pen", "screwdriver":
			prop_node.position = Vector3(0.045 * s, 0.015, 0.016)
			prop_node.rotation_degrees = Vector3(18.0, 0.0, 58.0 * s)
		"can":
			prop_node.position = Vector3(0.062 * s, 0.01, 0.030)
			prop_node.rotation_degrees = Vector3(0.0, 0.0, 90.0 * s)
		"box", "parcel":
			prop_node.position = Vector3(0.11 * s, 0.0, 0.16)
			prop_node.rotation_degrees = Vector3(0.0, 0.0, 90.0 * s)
		"brick":
			prop_node.position = Vector3(0.045 * s, 0.0, 0.11)
			prop_node.rotation_degrees = Vector3(0.0, 0.0, 90.0 * s)
		"broom":
			prop_node.position = Vector3(0.0, 0.01, 0.03)
			prop_node.rotation_degrees = Vector3(15.0, 0.0, 72.0 * s)
		"trash_bag":
			prop_node.position = Vector3(0.02 * s, 0.01, 0.03)
			prop_node.rotation_degrees = Vector3(0.0, 0.0, 90.0 * s)
		"plate", "bowl":
			prop_node.position = Vector3(0.0, 0.03, 0.045)
			prop_node.rotation_degrees = Vector3(90.0, 0.0, 0.0)

	socket.add_child(prop_node)
	active_prop_nodes.append(prop_node)


func _update_broom_pose(delta: float, show_body: bool) -> void:
	if not is_instance_valid(_broom_mesh):
		return
	var available := not is_seated and not is_riding_bike and not is_using_toilet and not hands_raised
	_broom_mesh.visible = available and (show_body or camera_mode == CameraMode.FIRST_PERSON)
	if is_instance_valid(_broom_ik):
		_broom_ik.active = available and show_body
	if not available:
		return

	var action_held := fp_viewmodel.action_hold or rig.preview_anim_id == "AN_JOB_SWEEP"
	var sweeping := (action_held and is_on_floor() and not menu_open
		and not phone_app_open and not dialogue_open and not dev_panel_open)
	var stroke_contact := false
	_broom_blend = move_toward(_broom_blend, 1.0 if sweeping else 0.0, delta * 6.0)
	if sweeping:
		var prev_phase := _broom_phase
		_broom_phase = fposmod(_broom_phase + delta / 0.82, 1.0)
		if prev_phase < 0.16 and _broom_phase >= 0.16:
			_play_sfx("broom_sweep", -6.0, randf_range(0.94, 1.06))
		stroke_contact = prev_phase < 0.43 and _broom_phase >= 0.43
	elif _broom_blend <= 0.0:
		_broom_phase = 0.0

	# One inward stroke along the floor, then lift on the return.
	var inward := smoothstep(0.04, 0.65, _broom_phase)
	var returning := smoothstep(0.65, 1.0, _broom_phase)
	var stroke := (inward - returning) * _broom_blend
	var lift := sin(returning * PI) * 0.075 * _broom_blend
	var dominant_side := 1.0 if hold_hand_pref == 1 else -1.0
	var low := model_root.to_global(Vector3(
		dominant_side * (0.39 - stroke * 0.64), 0.08, 0.42 + _broom_blend * 0.20 - stroke * 0.15,
	))
	if is_on_floor() and _broom_blend > 0.0:
		var floor_probe := PhysicsRayQueryParameters3D.create(
			low + Vector3.UP * 0.30, low + Vector3.DOWN * 0.30, 1, [get_rid()],
		)
		var contact := get_world_3d().direct_space_state.intersect_ray(floor_probe)
		if not contact.is_empty():
			low.y = (contact.position as Vector3).y + 0.081
	low.y += lift + (1.0 - _broom_blend) * 0.11
	if stroke_contact and rig.preview_anim_id.is_empty() and arena and arena.has_method("sweep_street_at"):
		arena.sweep_street_at(low, self)

	var upper := model_root.to_global(Vector3(
		dominant_side * (0.11 + stroke * 0.13), 1.03 if is_crouching else 1.36, 0.27,
	))
	var up := low.direction_to(upper)
	var fwd := model_root.global_basis.z.normalized()
	var right := up.cross(fwd).normalized()
	_broom_mesh.global_transform = Transform3D(Basis(right, up, right.cross(up)), low + up * 0.64)
	for i in 2:
		var wrist_side := -1.0 if i == 0 else 1.0
		var grip := _broom_grips[i]
		var grip_height := (1.14 if wrist_side == dominant_side else 0.88) * (0.80 if is_crouching else 1.0)
		grip.global_position = low + up * grip_height + right * wrist_side * 0.028 - fwd * 0.034
		var elbow := grip.get_child(0) as Marker3D
		elbow.global_position = model_root.to_global(Vector3(wrist_side * 0.50, 0.96 if is_crouching else 1.12, 0.02))


func _create_simple_bucket() -> Node3D:
	var root := Node3D.new()
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.11
	cyl.bottom_radius = 0.085
	cyl.height = 0.20
	m.mesh = cyl
	m.position = Vector3(0.0, 0.10, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#9aa6b5")
	mat.metallic = 0.75
	mat.roughness = 0.32
	m.material_override = mat
	root.add_child(m)
	return root


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and (orbiting or mouse_locked):
		release_mouse()


# ==============================================================================
# Clean Non-Hitching Step-Up (runs move_and_slide first; steps ONLY when blocked!)
# ==============================================================================
func _move_with_step_up(delta: float, was_grounded: bool, max_step_h: float) -> Vector3:
	var start := global_position
	var requested := velocity
	var horizontal := Vector3(requested.x, 0.0, requested.z) * delta
	var stepped := was_grounded and requested.y <= 0.0 and _try_step_up(horizontal, max_step_h)
	if stepped:
		# Ground the body after the step so it can immediately step again or jump.
		velocity = Vector3(0.0, -0.5, 0.0)
	move_and_slide()
	if stepped:
		velocity.x = requested.x
		velocity.z = requested.z
	return (global_position - start) / delta


func _try_step_up(motion: Vector3, max_step_h: float) -> bool:
	if motion.length_squared() < 0.000004:
		return false
	var origin := global_transform
	var obstacle := KinematicCollision3D.new()
	if not test_move(origin, motion, obstacle):
		return false
	var normal := obstacle.get_normal()
	var min_floor_y := cos(floor_max_angle)
	if normal.y >= min_floor_y or normal.dot(motion.normalized()) > -0.08:
		return false

	var lift := Vector3.UP * (max_step_h + 0.025)
	if test_move(origin, lift):
		return false
	var raised := origin.translated(lift)
	# Sample slightly past the edge along its normal so a diagonal approach still
	# puts the round foot of the capsule over the curb's flat surface.
	var inward := -Vector3(normal.x, 0.0, normal.z).normalized()
	var advance := motion + inward * 0.055
	if test_move(raised, advance):
		return false
	var forward := raised.translated(advance)
	var landing := KinematicCollision3D.new()
	if not test_move(forward, Vector3.DOWN * (lift.y + 0.03), landing):
		return false
	if landing.get_normal().y < min_floor_y:
		return false
	var landed := forward.origin + landing.get_travel()
	var height := landed.y - origin.origin.y
	if height < 0.015 or height > max_step_h + 0.005:
		return false
	global_position = landed
	_prev_phys_pos.y = landed.y
	_cam_y_offset = maxf(-CURB_STEP_HEIGHT, _cam_y_offset - height)
	return true


# ==============================================================================
# Arcade-Smooth Rental Motorbike Physics (GTA / Schedule I Scooter Feel!)
# ==============================================================================
func _update_motorbike(delta: float, steer: Vector2) -> void:
	var throttle := -steer.y # W = +1, S = -1
	var turn_in := -steer.x # A = +1 (LEFT), D = -1 (RIGHT)
	var handbrake := Input.is_key_pressed(KEY_SPACE)

	var max_fwd := BIKE_LOW_CASH_SPEED if cash <= 0 else BIKE_MAX_SPEED
	if handbrake:
		bike_speed = move_toward(bike_speed, 0.0, BIKE_HANDBRAKE * delta)
	elif throttle > 0.05:
		if bike_speed < -0.1:
			bike_speed = move_toward(bike_speed, 0.0, BIKE_BRAKE * delta)
		else:
			bike_speed = move_toward(bike_speed, max_fwd * throttle, BIKE_ACCEL * delta)
	elif throttle < -0.05:
		if bike_speed > 0.15:
			bike_speed = move_toward(bike_speed, 0.0, BIKE_BRAKE * delta)
		else:
			bike_speed = move_toward(bike_speed, BIKE_MAX_REVERSE, BIKE_REV_ACCEL * delta)
	else:
		bike_speed = move_toward(bike_speed, 0.0, BIKE_COAST_DECEL * delta)

	# Smooth responsive steering (effortless at slow speeds + planted at full speed!)
	var steer_target := turn_in if (absf(bike_speed) > 0.06 or absf(throttle) > 0.05) else 0.0
	_bike_steer_smooth = lerpf(_bike_steer_smooth, steer_target, 1.0 - exp(-12.0 * delta))

	var spd_abs := absf(bike_speed)
	var low_spd_fac := clampf(lerpf(0.58, 1.0, spd_abs / 3.2), 0.58, 1.0)
	var high_spd_fac := lerpf(1.0, 0.84, clampf((spd_abs - 7.5) / 6.0, 0.0, 1.0))
	var dir_sign := -1.0 if bike_speed < -0.15 else 1.0
	if spd_abs > 0.05 or absf(throttle) > 0.05:
		var dyaw := _bike_steer_smooth * BIKE_MAX_STEER_RATE * low_spd_fac * high_spd_fac * dir_sign * delta
		_bike_yaw = wrapf(_bike_yaw + dyaw, -PI, PI)

	# Gentle visual banking lean (±14 deg into turns!)
	var lean_spd_fac := clampf(spd_abs / 6.0, 0.0, 1.0)
	var target_lean := _bike_steer_smooth * lean_spd_fac * BIKE_MAX_LEAN_RAD * dir_sign
	_bike_lean_roll = lerpf(_bike_lean_roll, target_lean, 1.0 - exp(-9.5 * delta))

	var fwd := Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, _bike_yaw)
	velocity.x = fwd.x * bike_speed
	velocity.z = fwd.z * bike_speed

	var was_grounded := is_on_floor()
	if was_grounded:
		if velocity.y < 0.0:
			velocity.y = -0.5
	else:
		velocity.y = maxf(velocity.y - GRAVITY * delta, -22.0)

	var real_v := _move_with_step_up(delta, was_grounded, 0.18)
	if not real_v.is_finite():
		real_v = Vector3.ZERO
	var real_xz := Vector3(real_v.x, 0.0, real_v.z)
	move_speed_cur = real_xz.length()

	# Smoothly bleed off forward speed when sliding against a wall so bike never jitters!
	if get_slide_collision_count() > 0:
		for i in get_slide_collision_count():
			var n := get_slide_collision(i).get_normal()
			if absf(n.y) < 0.45:
				var projected := real_xz.dot(fwd)
				bike_speed = lerpf(bike_speed, projected, 1.0 - exp(-10.0 * delta))
				break

	# Rental meter: deducts $1 every 18m traveled while moving
	if move_speed_cur > 0.5:
		bike_rental_meter += move_speed_cur * delta
		while bike_rental_meter >= BIKE_RENTAL_METERS_PER_DOLLAR:
			bike_rental_meter -= BIKE_RENTAL_METERS_PER_DOLLAR
			if cash > 0:
				cash = maxi(0, cash - 1)
				_play_sfx("cash_register", -8.5, 1.12)
				stats_changed.emit()
				if cash == 0 and not _bike_cash_warned:
					_bike_cash_warned = true
					toast_requested.emit(
						"💸 Hết tiền thuê xe! Tốc độ bị giới hạn, hãy đi làm kiếm thêm $!",
						Color("#ef4444"),
					)
				else:
					toast_requested.emit(
						"🏍️ Cước xe máy thuê: -$1 (còn $%d)" % cash,
						Color("#2dd4bf"),
					)
			elif not _bike_cash_warned:
				_bike_cash_warned = true
				toast_requested.emit("💸 Hết tiền thuê xe!", Color("#ef4444"))

	var sm := _get_sound_manager()
	if sm:
		sm.set_motorbike_audio(true, clampf(spd_abs / BIKE_MAX_SPEED, 0.0, 1.0))


func _get_sound_manager() -> SoundManager:
	if not is_inside_tree():
		return null
	return SoundManager.get_or_create(get_tree().root)


func _play_sfx(sfx_name: String, volume_db: float = -4.0, pitch: float = 1.0) -> void:
	var sm := _get_sound_manager()
	if sm:
		sm.play_sfx(sfx_name, volume_db, pitch)
