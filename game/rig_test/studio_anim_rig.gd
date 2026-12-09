class_name StudioAnimRig
extends Node

# Hybrid Real Studio AnimationPlayer + Optional 10-Finger Rig Inspector!
# Loads ALL 85 real retargeted Quaternius CC0 studio animations from shared_anims.glb
# onto Ian & Mina's canonical 52-bone T-pose Skeleton3D with smooth crossfades,
# while preserving live 10-finger slider inspection, 1st-person Head hide, and 52-bone debug overlay!

signal keyboard_finger_hit(finger_slot: int)

enum HandPose {
	RELAXED = 0,
	OPEN = 1,
	FIST = 2,
	POINT = 3,
	THUMBS_UP = 4,
	PEACE = 5,
	TYPING = 6,
	WAVE = 7,
	COUNT = 8,
	CUSTOM = 9,
}

const SHARED_ANIMS_PATH := "res://game/characters/ian_orig_anims.glb"
const FINGER_NAMES := ["Thumb", "Index", "Middle", "Ring", "Pinky"]

# Map Broke Trader GDD Animation IDs -> Real Studio Retargeted Quaternius Clips!
const GDD_TO_STUDIO_CLIP := {
	# Group A: Movement P0
	"AN_TPOSE": "A_TPose",
	"AN_IDLE": "Idle_Loop",
	"AN_WALK": "Walk_Loop",
	"AN_RUN": "Sprint_Loop",
	"AN_TURN_LEFT": "Walk_Formal_Loop",
	"AN_TURN_RIGHT": "Walk_Formal_Loop",
	"AN_WALK_BACK": "Walk_Loop",
	"AN_STRAFE_LEFT": "Walk_Formal_Loop",
	"AN_STRAFE_RIGHT": "Walk_Formal_Loop",
	"AN_JUMP": "Jump_Loop",
	"AN_LAND": "Jump_Land",
	"AN_CROUCH": "Crouch_Idle_Loop",
	"AN_CROUCH_WALK": "Crouch_Fwd_Loop",
	# Group B: Interactions P0
	"AN_PICKUP_LOW": "Farm_Harvest",
	"AN_PICKUP_MID": "PickUp_Table",
	"AN_REACH_HIGH": "Interact",
	"AN_HOLD_ONE_HAND": "Idle_Lantern_Loop",
	"AN_HOLD_TWO_HANDS": "Walk_Carry_Loop",
	"AN_CARRY_WALK": "Walk_Carry_Loop",
	"AN_PLACE": "PickUp_Table",
	"AN_DROP": "Interact",
	"AN_THROW": "OverhandThrow",
	"AN_PUSH": "Push_Loop",
	"AN_PULL": "Chest_Open",
	"AN_OPEN_DOOR": "Chest_Open",
	"AN_CLOSE_DOOR": "Interact",
	"AN_HANDOFF": "Interact",
	"AN_PRESS_BUTTON": "Interact",
	# Group C: Daily Life P0
	"AN_SIT_DOWN": "Sitting_Enter",
	"AN_SIT_IDLE": "Sitting_Idle_Loop",
	"AN_STAND_UP": "Sitting_Exit",
	"AN_LIE_DOWN": "Death01",
	"AN_SLEEP": "Death01",
	"AN_WAKE_UP": "LayToIdle",
	"AN_EAT": "Consume",
	"AN_EAT_NOODLES": "Consume",
	"AN_DRINK": "Consume",
	"AN_COOK": "Farm_Watering",
	"AN_WASH_HANDS": "Fixing_Kneeling",
	"AN_SHOWER": "Idle_Talking_Loop",
	"AN_PHONE": "Idle_TalkingPhone_Loop",
	"AN_TYPE": "Driving_Loop",
	"AN_MOUSE": "Sitting_Idle_Loop",
	"AN_INSTALL_PC": "Fixing_Kneeling",
	# Group D: 8 Part-Time Jobs + 3D Scanner!
	"AN_JOB_SCANNER": "Pistol_Idle_Loop",
	"AN_JOB_SWEEP": "Idle_Loop",
	"AN_JOB_PICKUP_TRASH": "Farm_Harvest",
	"AN_JOB_CARRY_TRASH": "Idle_Lantern_Loop",
	"AN_JOB_DUMP_TRASH": "OverhandThrow",
	"AN_JOB_WASH_DISH": "Fixing_Kneeling",
	"AN_JOB_RINSE_DISH": "Farm_Watering",
	"AN_JOB_STACK_DISH": "PickUp_Table",
	"AN_JOB_WIPE_TABLE": "Interact",
	"AN_JOB_CARRY_BOX": "Walk_Carry_Loop",
	"AN_JOB_PUSH_CART": "Push_Loop",
	"AN_JOB_STACK_BRICK": "PickUp_Table",
	"AN_JOB_SHOVEL": "Farm_PlantSeed",
	"AN_JOB_WHEELBARROW": "Push_Loop",
	"AN_JOB_KNOCK_DOOR": "Interact",
	"AN_JOB_SCREWDRIVER": "Fixing_Kneeling",
	# Group E: Comedy
	"AN_RAGE": "Idle_No_Loop",
	"AN_VICTORY_DANCE": "Dance_Loop",
	"AN_FACEPALM": "Hit_Head",
	"AN_CRY": "Zombie_Idle_Loop",
	"AN_SLIP": "Slide_Loop",
	"AN_HIDE": "Crouch_Idle_Loop",
	"AN_DESK_SLEEP": "Sitting_Idle_Loop",
	"AN_EMPTY_POCKET": "Idle_No_Loop",
	"AN_FLEX": "Idle_FoldArms_Loop",
	"AN_DESK_SLAM": "Punch_Cross",
	# Group F: Slapstick Combat
	"AN_FIGHT_IDLE": "Sword_Idle",
	"AN_PUNCH_LEFT": "Punch_Jab",
	"AN_PUNCH_RIGHT": "Punch_Cross",
	"AN_SHOVE": "Shield_Dash",
	"AN_GRAB_ITEM": "PickUp_Table",
	"AN_TUG_ITEM": "Push_Loop",
	"AN_BLOCK": "Idle_Shield_Loop",
	"AN_HIT_FRONT": "Hit_Chest",
	"AN_HIT_BACK": "Hit_Knockback",
	"AN_STUMBLE": "Zombie_Walk_Fwd_Loop",
	"AN_FALL_FRONT": "Roll",
	"AN_FALL_BACK": "Death01",
	"AN_GET_UP": "LayToIdle",
	"AN_SURRENDER": "Idle_Rail_Call",
	"AN_ESCORT": "Zombie_Walk_Fwd_Loop",
}

static var _cached_raw_anims: Dictionary = {} # clean_name -> Animation
static var _clip_lookup: Dictionary = {}      # normalized_key -> clean_name

static func _norm_key(s: String) -> String:
	var k := s.to_lower()
	if k.ends_with("_001"):
		k = k.substr(0, k.length() - 4)
	if k.ends_with("_loop"):
		k = k.substr(0, k.length() - 5)
	return k

var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var bone_idx: Dictionary = {}
var rest_rot: Dictionary = {}
var rest_global_q: Dictionary = {}

# Current playback state
var current_clip := ""
var active_anim_id := "AN_IDLE"
var preview_anim_id := ""
var hide_head_fp := false
var finger_override_active := false
var hand_pose: HandPose = HandPose.RELAXED
var live_typing_enabled := false

# Manual 10-finger inspector controls
var manual_curl_l: Array[float] = [0.18, 0.22, 0.26, 0.30, 0.34]
var manual_curl_r: Array[float] = [0.18, 0.22, 0.26, 0.30, 0.34]
var manual_spread_l := 0.1
var manual_spread_r := 0.1
var wrist_twist_offset := 0.0

var live_tap_timers: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _auto_tap_timers: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _time := 0.0
var _typing_timer := 0.0

# 3D Skeleton bone debug overlay
var debug_bones_visible := false
var _debug_mesh_inst: MeshInstance3D
var _debug_imm: ImmediateMesh

static func _ensure_shared_anims_loaded() -> void:
	if not _cached_raw_anims.is_empty():
		return
	var packed: PackedScene = load(SHARED_ANIMS_PATH)
	if not packed:
		push_error("StudioAnimRig: Failed to load " + SHARED_ANIMS_PATH)
		return
	var inst := packed.instantiate()
	var ap := _find_anim_player(inst)
	if ap:
		for aname in ap.get_animation_list():
			var anim: Animation = ap.get_animation(aname)
			if anim:
				var clean := String(aname)
				if clean.ends_with("_001"):
					clean = clean.substr(0, clean.length() - 4)
				_cached_raw_anims[clean] = anim.duplicate(true)
				_clip_lookup[_norm_key(clean)] = clean
	inst.free()
	print("StudioAnimRig: Cached %d real studio animations! Sample: %s" % [_cached_raw_anims.size(), str(_cached_raw_anims.keys().slice(0, 6))])

func bind_model(model_root: Node3D) -> void:
	_ensure_shared_anims_loaded()
	skeleton = _find_skeleton(model_root)
	bone_idx.clear()
	rest_rot.clear()
	rest_global_q.clear()

	if _debug_mesh_inst and is_instance_valid(_debug_mesh_inst):
		_debug_mesh_inst.queue_free()
		_debug_mesh_inst = null

	if anim_player and is_instance_valid(anim_player):
		anim_player.queue_free()
		anim_player = null

	if not skeleton:
		push_error("StudioAnimRig: No Skeleton3D found!")
		return

	for i in skeleton.get_bone_count():
		var bname := skeleton.get_bone_name(i)
		bone_idx[bname] = i
		rest_rot[bname] = skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
		rest_global_q[bname] = skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()

	# Attach native Godot AnimationPlayer directly onto model_root and bind ALL 85 retargeted clips!
	anim_player = AnimationPlayer.new()
	anim_player.name = "StudioAnimPlayer"
	model_root.add_child(anim_player)
	anim_player.root_node = anim_player.get_path_to(model_root)

	var skel_rel := String(model_root.get_path_to(skeleton))
	var lib := AnimationLibrary.new()
	for cname in _cached_raw_anims.keys():
		var src: Animation = _cached_raw_anims[cname]
		var dup: Animation = src.duplicate(true)
		# Rewrite every track path cleanly to match this model's exact Skeleton3D path!
		for ti in dup.get_track_count():
			var orig_path := String(dup.track_get_path(ti))
			var colon := orig_path.find(":")
			if colon >= 0:
				var sub := orig_path.substr(colon) # e.g. ":Hips"
				dup.track_set_path(ti, NodePath(skel_rel + sub))
		# Auto-loop all looping clips cleanly (Godot strips "_Loop" on import!)
		var nk := _norm_key(cname)
		var should_loop: bool = (
			cname.ends_with("_Loop")
			or dup.loop_mode == Animation.LOOP_LINEAR
			or nk in [
				"walk", "walk_formal", "walk_carry", "jog_fwd", "sprint", "idle", "idle_talking",
				"idle_foldarms", "idle_no", "idle_lantern", "idle_torch", "idle_talkingphone",
				"idle_rail", "idle_shield", "dance", "push", "driving", "fixing_kneeling",
				"farm_watering", "farm_harvest", "farm_plantseed", "treechopping", "sword_idle",
				"a_tpose", "crouch_idle", "crouch_fwd", "jump_loop", "sitting_idle", "sitting_talking",
				"pistol_idle", "spell_simple_idle", "swim_idle", "swim_fwd", "slide", "zombie_idle",
				"zombie_walk_fwd", "ninjajump_idle"
			]
		)
		dup.loop_mode = Animation.LOOP_LINEAR if should_loop else Animation.LOOP_NONE
		lib.add_animation(cname, dup)

	anim_player.add_animation_library("", lib)
	current_clip = ""
	play_studio_clip("Idle_Loop", 0.0, 1.0)
	_setup_debug_mesh()

func get_studio_clip_list() -> Array[String]:
	_ensure_shared_anims_loaded()
	var list: Array[String] = []
	for k in _cached_raw_anims.keys():
		list.append(String(k))
	list.sort()
	return list

func get_bone_count() -> int:
	return skeleton.get_bone_count() if skeleton else 0

func get_finger_bone_count() -> int:
	var c := 0
	for bname in bone_idx.keys():
		if _is_finger_bone(bname):
			c += 1
	return c

func get_bone_world_pos(bname: String) -> Vector3:
	if not skeleton or not bone_idx.has(bname):
		return Vector3.ZERO
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone_idx[bname]).origin

func play_gdd_anim(gdd_id: String, blend := 0.18, rate := 1.0) -> void:
	active_anim_id = gdd_id
	var clip_name: String = GDD_TO_STUDIO_CLIP.get(gdd_id, gdd_id)
	var play_rate := rate
	if gdd_id == "AN_WALK_BACK":
		play_rate = -absf(rate) * 0.85
	play_studio_clip(clip_name, blend, play_rate)

func _resolve_clip_name(requested: String) -> String:
	if anim_player and anim_player.has_animation(requested):
		return requested
	var nk := _norm_key(requested)
	if _clip_lookup.has(nk):
		var resolved: String = _clip_lookup[nk]
		if anim_player and anim_player.has_animation(resolved):
			return resolved
	return ""

func play_studio_clip(clip_name: String, blend := 0.18, rate := 1.0) -> void:
	if not anim_player:
		return
	var resolved := _resolve_clip_name(clip_name)
	if resolved == "":
		return
	if resolved != current_clip or not anim_player.is_playing():
		anim_player.play(resolved, blend)
		current_clip = resolved
	anim_player.speed_scale = rate

func play_oneshot_clip(clip_name: String, blend := 0.10, rate := 1.0) -> void:
	if not anim_player:
		return
	var resolved := _resolve_clip_name(clip_name)
	if resolved == "":
		return
	anim_player.stop()
	anim_player.play(resolved, blend)
	anim_player.speed_scale = rate
	current_clip = resolved

func trigger_live_finger_tap(finger_slot: int) -> void:
	if finger_slot < 0 or finger_slot >= 10:
		return
	live_tap_timers[finger_slot] = 1.0
	keyboard_finger_hit.emit(finger_slot)

func set_debug_bones(enabled: bool) -> void:
	debug_bones_visible = enabled
	if _debug_mesh_inst:
		_debug_mesh_inst.visible = enabled

func post_anim_update(delta: float, raise_hands_inspect: bool, is_typing_desk: bool, gripping_broom := false) -> void:
	if not skeleton or bone_idx.is_empty():
		return

	_time += delta
	for i in 10:
		if live_tap_timers[i] > 0.0:
			live_tap_timers[i] = maxf(0.0, live_tap_timers[i] - delta * 6.5)
		if _auto_tap_timers[i] > 0.0:
			_auto_tap_timers[i] = maxf(0.0, _auto_tap_timers[i] - delta * 7.2)

	if (hand_pose == HandPose.TYPING or is_typing_desk) and not live_typing_enabled:
		_typing_timer -= delta
		if _typing_timer <= 0.0:
			_typing_timer = randf_range(0.065, 0.14)
			var slot := randi() % 10
			_auto_tap_timers[slot] = 1.0
			keyboard_finger_hit.emit(slot)

	# 1. First-person Head collapse (only when FP mode hides head!)
	if bone_idx.has("Head"):
		var h_idx: int = bone_idx["Head"]
		skeleton.set_bone_pose_scale(h_idx, Vector3(0.0005, 0.0005, 0.0005) if hide_head_fp else Vector3.ONE)

	# 2. Optional Hand Close-up / Typing / 10-Finger Inspector Override
	if raise_hands_inspect:
		_overlay_raise_hands_tpose()
	elif is_typing_desk:
		_overlay_typing_hands_tpose()

	if finger_override_active or raise_hands_inspect or is_typing_desk:
		_overlay_fingers(is_typing_desk)
	elif gripping_broom:
		var grip: Array[float] = [0.62, 0.72, 0.78, 0.82, 0.84]
		_write_hand_fingers_tpose(false, grip, 0.0, 0.65, 0.0)
		_write_hand_fingers_tpose(true, grip, 0.0, 0.65, 0.0)

	if debug_bones_visible:
		_update_debug_mesh()

# ==============================================================================
# Clean Upper-Arm & 10-Finger Inspector Overlay (works cleanly on canonical T-pose rest!)
# ==============================================================================
func _set_char_pose(bname: String, pitch_deg: float, yaw_deg: float, roll_deg: float) -> void:
	if not bone_idx.has(bname):
		return
	var idx: int = bone_idx[bname]
	var q_char := (
		Quaternion(Vector3.UP, deg_to_rad(yaw_deg))
		* Quaternion(Vector3.RIGHT, deg_to_rad(pitch_deg))
		* Quaternion(Vector3.BACK, deg_to_rad(roll_deg))
	)
	var rg: Quaternion = rest_global_q[bname]
	var q_local := rg.inverse() * q_char * rg
	skeleton.set_bone_pose_rotation(idx, rest_rot[bname] * q_local)

func _overlay_raise_hands_tpose() -> void:
	# Starting from canonical T-pose (arms horizontal +-X, palms down):
	# Bring arms forward (+Z) and slightly down & inward, bend elbows up, supinate wrists toward face!
	var tw := wrist_twist_offset * 85.0
	_set_char_pose("LeftArm", 12.0, -56.0, -48.0)
	_set_char_pose("RightArm", 12.0, 56.0, 48.0)
	_set_char_pose("LeftForeArm", -52.0, -34.0, -14.0)
	_set_char_pose("RightForeArm", -52.0, 34.0, 14.0)
	_set_char_pose("LeftHand", -18.0, 0.0, 95.0 + tw)
	_set_char_pose("RightHand", -18.0, 0.0, -95.0 - tw)

func _overlay_typing_hands_tpose() -> void:
	# Starting from canonical T-pose (palms already face DOWN!):
	# Bring arms down-forward over keyboard keys cleanly!
	_set_char_pose("LeftArm", 14.0, -42.0, -58.0)
	_set_char_pose("RightArm", 14.0, 42.0, 58.0)
	_set_char_pose("LeftForeArm", -28.0, -32.0, 12.0)
	_set_char_pose("RightForeArm", -28.0, 32.0, -12.0)
	_set_char_pose("LeftHand", -12.0, 0.0, 0.0)
	_set_char_pose("RightHand", -12.0, 0.0, 0.0)

func _overlay_fingers(is_typing_desk: bool) -> void:
	var curl_l: Array[float] = [0.18, 0.22, 0.26, 0.30, 0.34]
	var curl_r: Array[float] = [0.18, 0.22, 0.26, 0.30, 0.34]
	var spread_l := 0.1
	var spread_r := 0.1
	var thumb_oppose_l := 0.2
	var thumb_oppose_r := 0.2
	var thumb_up_l := 0.0
	var thumb_up_r := 0.0

	if hand_pose == HandPose.TYPING or is_typing_desk:
		var base_c := [0.22, 0.34, 0.36, 0.38, 0.36]
		curl_l = [base_c[0] + _get_tap(4) * 0.42, base_c[1] + _get_tap(3) * 0.55, base_c[2] + _get_tap(2) * 0.55, base_c[3] + _get_tap(1) * 0.55, base_c[4] + _get_tap(0) * 0.55]
		curl_r = [base_c[0] + _get_tap(5) * 0.42, base_c[1] + _get_tap(6) * 0.55, base_c[2] + _get_tap(7) * 0.55, base_c[3] + _get_tap(8) * 0.55, base_c[4] + _get_tap(9) * 0.55]
		spread_l = 0.28; spread_r = 0.28
	else:
		match hand_pose:
			HandPose.RELAXED:
				curl_l = [0.18, 0.20, 0.26, 0.32, 0.38]; curl_r = curl_l.duplicate()
			HandPose.OPEN:
				curl_l = [-0.10, -0.12, -0.12, -0.12, -0.12]; curl_r = curl_l.duplicate()
				spread_l = 1.0; spread_r = 1.0; thumb_up_l = 0.65; thumb_up_r = 0.65
			HandPose.FIST:
				curl_l = [0.75, 1.0, 1.0, 1.0, 1.0]; curl_r = curl_l.duplicate()
				spread_l = -0.15; spread_r = -0.15; thumb_oppose_l = 0.9; thumb_oppose_r = 0.9
			HandPose.POINT:
				curl_l = [0.68, -0.10, 0.98, 1.0, 1.0]; curl_r = curl_l.duplicate()
				thumb_oppose_l = 0.8; thumb_oppose_r = 0.8
			HandPose.THUMBS_UP:
				curl_l = [-0.15, 1.0, 1.0, 1.0, 1.0]; curl_r = curl_l.duplicate()
				thumb_up_l = 1.0; thumb_up_r = 1.0
			HandPose.PEACE:
				curl_l = [0.78, -0.10, -0.10, 1.0, 1.0]; curl_r = curl_l.duplicate()
				spread_l = 0.9; spread_r = 0.9; thumb_oppose_l = 0.85; thumb_oppose_r = 0.85
			HandPose.WAVE:
				var order_l := [4, 3, 2, 1, 0]
				for fi in 5:
					curl_l[fi] = lerpf(-0.10, 0.96, sin(_time * 4.2 - float(order_l[fi]) * 0.58) * 0.5 + 0.5)
					curl_r[fi] = lerpf(-0.10, 0.96, sin(_time * 4.2 - float(5 + fi) * 0.58) * 0.5 + 0.5)
				spread_l = 0.4; spread_r = 0.4
			HandPose.COUNT:
				var step := int(floor(_time * 1.15)) % 6
				var c_arr: Array[float] = [0.78, 1.0, 1.0, 1.0, 1.0]
				if step >= 1: c_arr[1] = -0.10
				if step >= 2: c_arr[2] = -0.10
				if step >= 3: c_arr[3] = -0.10
				if step >= 4: c_arr[4] = -0.10
				if step >= 5: c_arr[0] = -0.12
				curl_l = c_arr.duplicate(); curl_r = c_arr.duplicate()
				spread_l = 0.5 if step >= 2 else 0.0; spread_r = spread_l
			HandPose.CUSTOM:
				curl_l = manual_curl_l.duplicate(); curl_r = manual_curl_r.duplicate()
				spread_l = manual_spread_l; spread_r = manual_spread_r

	_write_hand_fingers_tpose(true, curl_l, spread_l, thumb_oppose_l, thumb_up_l)
	_write_hand_fingers_tpose(false, curl_r, spread_r, thumb_oppose_r, thumb_up_r)

func _write_hand_fingers_tpose(is_left: bool, curls: Array[float], spread: float, thumb_oppose: float, thumb_up: float) -> void:
	# In canonical T-pose (arms along +-X, palms facing DOWN -Y):
	# Curling fingers inward toward palm (-Y) rotates around character Z axis:
	#   Left fingers (+X) -> -Y is NEGATIVE Z (-angle around Z)!
	#   Right fingers (-X) -> -Y is POSITIVE Z (+angle around Z)!
	# Spread in palm plane (X-Z) rotates around character Y axis!
	var prefix := "LeftHand" if is_left else "RightHand"
	var s := 1.0 if is_left else -1.0 # +1 Left, -1 Right

	# Thumb curls downward & across palm
	var tc: float = curls[0]
	_set_char_pose(prefix + "Thumb1", tc * 26.0 * s, (thumb_up * 24.0 - thumb_oppose * 34.0) * s, -tc * 34.0 * s)
	_set_char_pose(prefix + "Thumb2", tc * 22.0 * s, -thumb_oppose * 16.0 * s, -tc * 42.0 * s)
	_set_char_pose(prefix + "Thumb3", tc * 18.0 * s, 0.0, -tc * 46.0 * s)

	var spread_weights := [0.0, 14.0, 3.5, -6.5, -16.0]
	for fi in range(1, 5):
		var fname: String = FINGER_NAMES[fi]
		var c: float = curls[fi]
		var splay_y: float = -spread * spread_weights[fi] * s
		_set_char_pose(prefix + fname + "1", 0.0, splay_y, -c * 76.0 * s)
		_set_char_pose(prefix + fname + "2", 0.0, 0.0, -maxf(c, -0.05) * 92.0 * s)
		_set_char_pose(prefix + fname + "3", 0.0, 0.0, -maxf(c, -0.04) * 66.0 * s)

func _get_tap(slot: int) -> float:
	return clampf(maxf(_auto_tap_timers[slot], live_tap_timers[slot]), 0.0, 1.0)

# ==============================================================================
# 3D Skeleton Debug Visualizer
# ==============================================================================
func _setup_debug_mesh() -> void:
	_debug_imm = ImmediateMesh.new()
	_debug_mesh_inst = MeshInstance3D.new()
	_debug_mesh_inst.name = "RigBoneDebugOverlay"
	_debug_mesh_inst.mesh = _debug_imm
	_debug_mesh_inst.visible = debug_bones_visible
	_debug_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	mat.render_priority = 12
	_debug_mesh_inst.material_override = mat
	skeleton.add_child(_debug_mesh_inst)

func _update_debug_mesh() -> void:
	if not _debug_imm or not skeleton:
		return
	_debug_imm.clear_surfaces()
	_debug_imm.surface_begin(Mesh.PRIMITIVE_LINES)
	var body_col := Color(0.18, 0.92, 1.0)
	var finger_col := Color(1.0, 0.88, 0.14)
	for i in skeleton.get_bone_count():
		var is_f := _is_finger_bone(skeleton.get_bone_name(i))
		var col := finger_col if is_f else body_col
		var pos := skeleton.get_bone_global_pose(i).origin
		var parent_i := skeleton.get_bone_parent(i)
		if parent_i >= 0:
			var ppos := skeleton.get_bone_global_pose(parent_i).origin
			_debug_imm.surface_set_color(col)
			_debug_imm.surface_add_vertex(ppos)
			_debug_imm.surface_set_color(col)
			_debug_imm.surface_add_vertex(pos)
		var r := 0.008 if is_f else 0.022
		for axis in [Vector3(r, 0, 0), Vector3(0, r, 0), Vector3(0, 0, r)]:
			_debug_imm.surface_set_color(col)
			_debug_imm.surface_add_vertex(pos - axis)
			_debug_imm.surface_set_color(col)
			_debug_imm.surface_add_vertex(pos + axis)
	_debug_imm.surface_end()

static func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D: return n
	for c in n.get_children():
		var r := _find_skeleton(c)
		if r: return r
	return null

static func _find_anim_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer: return n
	for c in n.get_children():
		var r := _find_anim_player(c)
		if r: return r
	return null

static func _is_finger_bone(bname: String) -> bool:
	return (
		bname.contains("Thumb") or bname.contains("Index")
		or bname.contains("Middle") or bname.contains("Ring") or bname.contains("Pinky")
	)
