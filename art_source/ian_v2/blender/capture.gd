extends SceneTree

func _initialize() -> void:
	check.call_deferred()

var output := {}

func capture(key: String, a) -> void:
	var palette: Dictionary = {}
	for i in a.bones.size():
		var transform: Transform3D = a.skeleton.global_transform * a.skeleton.get_bone_global_pose(a.bones[i])
		var xf: Transform3D = transform * a.skin.get_bind_pose(i)
		var rows := []
		for r in 3:
			rows.append([xf.basis.x[r], xf.basis.y[r], xf.basis.z[r], xf.origin[r]])
		palette[a.skeleton.get_bone_name(a.bones[i])] = rows
	output[key] = palette

func check() -> void:
	var a := preload("res://tests/ian_v2_qa.gd").Rig.new()
	root.add_child(a)
	if not a.inspect_skin("res://3D/base_basic_pbr.glb"):
		quit(1)
		return
	for clip in ["Walk", "Sprint", "Crouch_Fwd", "Idle_TalkingPhone", "Driving", "Sitting_Idle", "Interact"]:
		var anim: Animation = a.anim_player.get_animation(clip)
		for f in 31:
			a.sample(clip, f * anim.length / 30.)
			capture("%s/%02d" % [clip, f], a)
	for pose in ["open", "fist", "typing", "broom"]:
		a.sample("Idle",0.)
		a.hand_pose = StudioAnimRig.HandPose.FIST if pose == "fist" else StudioAnimRig.HandPose.OPEN
		a.live_typing_enabled = true
		if pose == "typing":
			a.trigger_live_finger_tap(3)
			a.trigger_live_finger_tap(6)
		a.post_anim_update(0.0, pose in ["open", "fist"],pose=="typing",pose=="broom")
		a.skeleton.force_update_all_bone_transforms()
		capture(pose, a)
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or FileAccess.file_exists(args[0]):
		printerr("Specify a new JSON output file after --")
		quit(2)
		return
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if not file:
		quit(2)
		return
	file.store_string(JSON.stringify(output,"",true,true))
	file.close()
	print("Palettes ",output.size())
	quit()
