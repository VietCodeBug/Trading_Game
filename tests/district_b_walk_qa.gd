extends "res://tests/district_a_qa.gd"
## Run with --headless --fixed-fps 60, or with a renderer and -- <empty capture directory>.
## One spawn only. From here on the player's controller and physics do all the walking.

var capture_dir := ""
var captured := 0
var ticks := 0
var trace: FileAccess


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var cache := ProjectSettings.globalize_path("user://shader_cache")
	if not _use_isolated_profile():
		quit(2)
		return
	if not args.is_empty():
		capture_dir = args[0]
		if (DisplayServer.get_name() == "headless" or not DirAccess.dir_exists_absolute(capture_dir)
				or not DirAccess.get_files_at(capture_dir).is_empty()):
			printerr("Recording requires a renderer and an empty capture folder")
			quit(2)
			return
		# The renderer set up its cache before QA switched profiles. Recreate empty
		# GLES3 directories in this profile so shader writes have a destination.
		if DirAccess.dir_exists_absolute(cache):
			for shader in DirAccess.get_directories_at(cache):
				if shader.ends_with("GLES3"):
					for key in DirAccess.get_directories_at(cache.path_join(shader)):
						DirAccess.make_dir_recursive_absolute("user://shader_cache".path_join(shader).path_join(key))
		trace = FileAccess.open(capture_dir.path_join("route.csv"), FileAccess.WRITE)
		if not trace:
			quit(2)
			return
	seed(731)
	_load_city()
	await physics_frame
	hud.visible = false
	player.set_camera_mode(RigTestPlayer.CameraMode.FIRST_PERSON)
	world.set_weather("clear")
	_start_walk()
	await _frames(4)
	if trace:
		RenderingServer.frame_post_draw.connect(_capture)

	await _walk_route()
	if trace:
		RenderingServer.frame_post_draw.disconnect(_capture)
		trace.close()
	print("WALK QA: %d passed, %d failed, %d ticks, %d frames" % [passed, failed, ticks, captured])
	world._get_sound_manager().set_city_ambient(false)
	for sound in root.find_children("*", "AudioStreamPlayer", true, false):
		sound.stop()
	city.queue_free()
	# Give the audio thread wall time to retire stopped streams under --fixed-fps.
	var deadline := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(10)
		await process_frame
	quit(0 if failed == 0 else 1)


func _start_walk() -> void:
	player.game_minutes = 970
	player.teleport_to(Vector3(22.65, 0.16, 24.85), -0.77, 0.48)


func _walk_route() -> void:
	await _look(-0.77, 0.48, 48)
	await _look(-2.58, 0.194, 84)
	await _walk(Vector2(24.95, 28.65), 0.052)
	await _walk(Vector2(24.95, 30.8))
	await _walk(Vector2(22.74, 33.4))
	await _look(PI / 2, -0.065, 48)
	_landmark("barry")
	await _look(PI / 2, -0.065, 42)
	await _look(3.69, 0.02, 93)
	await _walk(Vector2(24.92, 36.85))
	await _walk(Vector2(26.57, 42.4))
	await _look(2.82, 0.09, 50)
	_landmark("quay")
	_check("Rail", player.test_move(player.global_transform, Vector3.BACK * 2.0),
		"The seaward boundary stops the player")
	await _look(2.82, 0.09, 60)
	await _look(0.27, 0.08, 110)
	await _walk(Vector2(25, 36.25))
	await _walk(Vector2(25, 30.7))
	await _walk(Vector2(25, 25.5), 0.32)
	await _look(-0.16, 0.54, 44)
	_check("Clock", player.global_position.distance_to(DistrictAWorld.CLOCK_PLAZA) < 4.2,
		"Returned on foot to Clock Plaza")
	await _look(-0.16, 0.54, 45)


func _capture() -> void:
	var file := capture_dir.path_join("%04d.jpg" % captured)
	if root.get_texture().get_image().save_jpg(file, 0.95) != OK:
		quit(2)
	var p := player.global_position
	trace.store_csv_line([str(captured), str(p.x), str(p.y), str(p.z), str(player.yaw)])
	captured += 1


func _landmark(key: String) -> void:
	world.update_nearest_interactable(player.global_position, false)
	_check(key, world.get_nearest_target_id() == "bay:" + key, "Reached " + key + " on foot")


func _look(heading: float, pitch: float, duration: int) -> void:
	Input.action_release("move_up")
	var start := Vector2(player.yaw, player.pitch)
	for i in duration:
		var t := smoothstep(0, duration, i + 1)
		player.yaw = lerp_angle(start.x, heading, t)
		player.pitch = lerpf(start.y, pitch, t)
		await physics_frame
		ticks += 1


func _walk(goal: Vector2, pitch := -0.025) -> void:
	for i in 240:
		var p := player.global_position
		var delta := goal - Vector2(p.x, p.z)
		if delta.length() < 0.22:
			print("Walk ", ticks, " ", p)
			_check(str(goal), player.is_on_floor(), "Reached waypoint on foot")
			return
		var heading := atan2(-delta.x, -delta.y)
		player.yaw = rotate_toward(player.yaw, heading, 0.033)
		player.pitch = move_toward(player.pitch, pitch, 0.004)
		if absf(angle_difference(player.yaw, heading)) < 0.19:
			Input.action_press("move_up")
		else:
			Input.action_release("move_up")
		await physics_frame
		ticks += 1
	Input.action_release("move_up")
	printerr("Blocked at ", player.global_position, " walking to ", goal)
	quit(1)
