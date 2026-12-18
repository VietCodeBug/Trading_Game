extends SceneTree
## Deterministic studio capture with the real Godot skin and animation library.
## Supply an empty frame directory after -- and encode at 24 fps.

var model: Node3D
var rig: StudioAnimRig
var destination: String
var caption: Label
var camera: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _light(at: Vector3, energy: float, color: Color, shadow := false) -> void:
	var lamp := DirectionalLight3D.new()
	root.add_child(lamp)
	lamp.position = at
	lamp.look_at(Vector3.ZERO)
	lamp.light_energy = energy
	lamp.light_color = color
	lamp.shadow_enabled = shadow
	lamp.directional_shadow_max_distance = 7.0
	lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	lamp.shadow_blur = 2.0


func _label(y: int, font_size: int, color: Color) -> Label:
	var label := Label.new()
	root.add_child(label)
	label.position = Vector2(28,y)
	label.add_theme_font_size_override("font_size",font_size)
	label.modulate = color
	return label


func _setup() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.msaa_3d = Viewport.MSAA_2X
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#e2e8e6")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff7ee")
	env.ambient_light_energy = .40
	camera = Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = env
	camera.size = 2.36
	camera.position = Vector3(0,1.43,4)
	camera.look_at(Vector3(0,1,0))
	camera.current = true
	_light(Vector3(-3,5,4),.47,Color("#fff2df"),true)
	_light(Vector3(3,2,1),.22,Color("#d6e4fc"))
	_light(Vector3(1,2,-4),.44,Color("#fffbf7"))
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	floor_mesh.mesh.size = Vector2(80,80)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#9aa9ac")
	mat.roughness = 1.0
	floor_mesh.material_override = mat
	floor_mesh.position.y = -.006
	root.add_child(floor_mesh)
	model = load("res://game/characters/ian_v2/ian_v2.glb").instantiate()
	root.add_child(model)
	var bar := ColorRect.new()
	bar.color = Color("#eff5f5")
	bar.size = Vector2(640,88)
	root.add_child(bar)
	bar.visible = "detail" in OS.get_cmdline_user_args()
	_label(19,16,Color("#23605c")).text = "BROKE TRADER     /     IAN V2"
	caption = _label(40,26,Color("#182b3c"))


func _frame(sequence: String, index: int) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var path := destination.path_join(sequence).path_join("%04d.png" % index)
	if root.get_texture().get_image().save_png(path) != OK:
		printerr("Write failed ", path)
		quit(1)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty():
		quit(2)
		return
	destination = args[0]
	_setup()
	if args.size() > 1 and args[1] == "detail":
		await _details()
		quit()
		return
	caption.text = "A-pose   /   360°"
	for i in 144:
		model.rotation.y = TAU*i/144
		await _frame("turn", i)
	model.rotation.y = 0
	rig = StudioAnimRig.new()
	root.add_child(rig)
	rig.bind_model(model)
	var ap := rig.anim_player
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var index := 0
	for shot in [["Idle", 8], ["Walk", 35], ["Sprint", 68], ["Crouch_Fwd", 20],
			["Interact", 37], ["Sitting_Enter", 52], ["Sitting_Idle", 52],
			["Sitting_Exit", 52], ["Jump_Start", 30], ["Jump_Land", 30], ["Dance", -16]]:
		var clip: String = shot[0]
		if not ap.has_animation(clip):
			printerr("Missing ",clip)
			quit(1)
			return
		model.rotation_degrees.y = shot[1]
		caption.text = clip.replace("_"," ")
		camera.size = 2.36 if not clip.begins_with("Jump") else 2.92
		ap.stop()
		ap.play(clip)
		var duration := ap.get_animation(clip).length
		var frames := roundi(24*duration)
		for i in frames:
			ap.seek(duration*i/frames,true,true)
			await _frame("clips",index)
			index += 1
	print("Captured 144 turntable + %s animation frames" % index)
	quit()


func _details() -> void:
	# Force the close-up inspection LOD except during the controlled LOD sweep.
	root.mesh_lod_threshold = 0
	var slot := model.get_node("Armature/Skeleton3D/model") as MeshInstance3D
	var enhanced := slot.mesh
	var source: Node3D = load("res://3D/base_basic_pbr.glb").instantiate()
	var original: Mesh = source.get_node("Armature/Skeleton3D/model").mesh
	source.free()
	for i in 2:
		slot.mesh = original if i == 0 else enhanced
		for threshold in [0.0, 1.0, 2.5, 5.0, 10.0, 18.0, 30.0]:
			root.mesh_lod_threshold = threshold
			await process_frame
			await RenderingServer.frame_post_draw
			var triangles := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
			print("Mesh ", i, " LOD threshold ", threshold, " visible primitives ", triangles)
	root.mesh_lod_threshold = 0
	rig = StudioAnimRig.new()
	root.add_child(rig)
	rig.bind_model(model)
	var ap := rig.anim_player
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	rig.live_typing_enabled = true
	camera.size = .40
	for pose in ["open","fist","typing","phone","driving"]:
		var clip: String = {"driving":"Driving","phone":"Idle_TalkingPhone"}.get(pose,"Idle")
		ap.stop()
		ap.play(clip)
		ap.seek(ap.get_animation(clip).length*.5,true,true)
		rig.hand_pose = StudioAnimRig.HandPose.FIST if pose == "fist" else StudioAnimRig.HandPose.OPEN
		if pose == "typing":
			rig.trigger_live_finger_tap(3)
			rig.trigger_live_finger_tap(6)
		rig.post_anim_update(0,pose in ["open","fist"],pose == "typing")
		rig.skeleton.force_update_all_bone_transforms()
		for side in ["Left","Right"]:
			var focus := rig.get_bone_world_pos(side+"HandMiddle1")
			var sign_x := 1 if side=="Left" else -1
			var direction := Vector3(sign_x*.74,.28,1).normalized()
			if pose in ["open","fist","typing"]:
				print(side, " ", pose, " focus ",focus)
				direction = Vector3(sign_x*.32,-.38,-1).normalized()
			focus.y += .022
			camera.position = focus + direction*.38
			camera.look_at(focus)
			for i in 2:
				slot.mesh = original if i == 0 else enhanced
				var variant := "Original" if i == 0 else "V2"
				caption.text = "%s   /   %s   /   %s" % [variant,side,pose]
				await process_frame
				await RenderingServer.frame_post_draw
				var path := destination.path_join("%s_%s_%s.webp" % [variant,side,pose])
				if root.get_texture().get_image().save_webp(path,true,.93) != OK:
					quit(1)
