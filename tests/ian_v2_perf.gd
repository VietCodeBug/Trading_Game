extends "res://tests/district_a_qa.gd"
## Run with a real display and -- --ian=ian_v2 --mode=bench|soak|stills|movie|review|curb.
## Use --fixed-fps 12 for stills, movie, review or curb. Results live in the isolated QA profile.

const Camera := RigTestPlayer.CameraMode
const SOAK_SECONDS := 600.0
var mode := "bench"
var model := "ian_original"
var started: int
var frames_file: FileAccess
var memory_file: FileAccess


func _run() -> void:
	var cache := ProjectSettings.globalize_path("user://shader_cache")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ian="):
			model = arg.trim_prefix("--ian=")
		if arg.begins_with("--mode="):
			mode = arg.trim_prefix("--mode=")
	if (
		DisplayServer.get_name() == "headless" or model not in ["ian_original", "ian_v2"]
		or mode not in ["bench", "soak", "stills", "movie", "review", "curb"]
		or not _use_isolated_profile()
	):
		printerr("Requires a display, a valid model and mode, and a fresh QA profile")
		quit(2)
		return
	# The GL renderer creates its directories before _use_isolated_profile changes user://.
	if DirAccess.dir_exists_absolute(cache):
		for shader in DirAccess.get_directories_at(cache):
			for version in DirAccess.get_directories_at(cache.path_join(shader)):
				DirAccess.make_dir_recursive_absolute("user://shader_cache".path_join(shader).path_join(version))
	frames_file = FileAccess.open("user://frames.csv", FileAccess.WRITE)
	memory_file = FileAccess.open("user://memory.csv", FileAccess.WRITE)
	frames_file.store_line("camera,frame_ms")
	memory_file.store_line("seconds,iteration,objects,nodes,orphans,resources,static_bytes,vram_bytes,rss_kib")
	await _start_city()
	if failed == 0:
		started = Time.get_ticks_usec()
		match mode:
			"bench":
				await _bench(30)
			"review", "soak":
				await _soak()
			"stills":
				await _stills()
			"movie":
				await _movie()
			"curb":
				await _curb()
	print("Finished %s %s, %.2f s, %d failure(s)" % [mode, model, _elapsed(), failed])
	await _stop_city()
	quit(0 if failed == 0 else 1)


func _start_city() -> void:
	seed(121)
	_load_city()
	await _draw(4)
	_check("Model", player.current_char_key == ("ian_v2" if model == "ian_v2" else "ian"),
		"Loaded %s, rendered viewport %s" % [player.current_char_key, root.size])
	_check("Skeleton", player.rig.get_bone_count() == 52 and player.rig.get_studio_clip_list().size() == 85,
		"%d bones, %d clips" % [player.rig.get_bone_count(), player.rig.get_studio_clip_list().size()])


func _stop_city() -> void:
	world._get_sound_manager().set_city_ambient(false)
	for sound in root.find_children("*", "AudioStreamPlayer", true, false):
		sound.stop()
	city.queue_free()
	await _draw(3)


func _elapsed() -> float:
	return (Time.get_ticks_usec() - started) / 1000000.0


func _draw(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw


func _record_memory(i: int) -> void:
	# Optional Linux resident set, in addition to cross-platform Godot counters.
	var rss_kib := -1
	var file := FileAccess.open("/proc/self/status", FileAccess.READ)
	while file and not file.eof_reached():
		var line := file.get_line()
		if line.begins_with("VmRSS:"):
			rss_kib = line.to_int()
			break
	var row := "%.3f,%d,%d,%d,%d,%d,%d,%d,%d" % [_elapsed(), i,
		Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.MEMORY_STATIC),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED), rss_kib]
	print("MEMORY ", row)
	memory_file.store_line(row)
	memory_file.flush()


func _check_view() -> void:
	var visible := player.camera_mode != Camera.FIRST_PERSON
	_check("View", player.model_root.is_visible_in_tree() == visible
		and player.camera.is_current() and player.camera.global_transform.is_finite(),
		"Camera %d, body visible %s" % [player.camera_mode, player.model_root.is_visible_in_tree()])


func _bench(count: int) -> void:
	for view in [Camera.FIRST_PERSON, Camera.THIRD_PERSON, Camera.HAND_CLOSEUP]:
		player.set_camera_mode(view)
		await _draw(6)
		_check_view()
		var last := Time.get_ticks_usec()
		for n in count:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			frames_file.store_line("%s,%.3f" % [Camera.keys()[view], (now - last)/1000.0])
			last = now
		frames_file.flush()
		print("SAMPLED %d frames, %.3f s elapsed" % [count, _elapsed()])
	_record_memory(0)


func _soak() -> void:
	var iteration := 0
	var switches := 0
	var start_frames := Engine.get_frames_drawn()
	_record_memory(iteration)
	if mode == "review":
		await _stills()
		await _stop_city()
		await _start_city()
		iteration += 1
		_record_memory(iteration)
		await _movie()
		await _stop_city()
		await _start_city()
		iteration += 1
		_record_memory(iteration)
	var next_reload := _elapsed() + 75.0
	while _elapsed() < SOAK_SECONDS and failed == 0:
		for view in [Camera.THIRD_PERSON, Camera.HAND_CLOSEUP, Camera.FIRST_PERSON]:
			if view == Camera.FIRST_PERSON:
				player.set_hands_raised(false)
			var before := Time.get_ticks_usec()
			player.set_camera_mode(view)
			await RenderingServer.frame_post_draw
			frames_file.store_line("%s,%.3f" % [Camera.keys()[view], (Time.get_ticks_usec() - before)/1000.0])
			switches += 1
			var until := _elapsed() + 3.0
			await _draw(3)
			while _elapsed() < until:
				await RenderingServer.frame_post_draw
			_check_view()
		frames_file.flush()
		if _elapsed() >= next_reload:
			await _stop_city()
			await _start_city()
			iteration += 1
			_record_memory(iteration)
			next_reload += 75.0
	_record_memory(iteration)
	print("SOAK %.2f seconds, %d switches, %d reloads, %d frames" % [
		_elapsed(), switches, iteration, Engine.get_frames_drawn() - start_frames])
	_check("Soak", _elapsed() >= SOAK_SECONDS and switches > 3 and iteration > 1,
		"At least ten minutes with camera and scene changes")


func _capture(label: String) -> void:
	var image := root.get_texture().get_image()
	if image.save_png("user://" + label + ".png") != OK:
		printerr("Could not save ", label)
		failed += 1


func _shot(label: String, draws: int = 3) -> void:
	await _draw(draws)
	_capture(label)
	print(label, " ", player.rig.current_clip, " at ", player.global_position, " ", _elapsed())


func _stills() -> void:
	player.game_minutes = 750
	player.set_camera_mode(Camera.THIRD_PERSON)
	player.teleport_to(Vector3(-8.3, 0.2, 4.9), 0.18, -0.1)
	await _shot("district_a_day")
	player.yaw += PI
	player.snap_camera_now()
	await _shot("front")
	player.yaw -= PI
	player.snap_camera_now()
	player.select_hotbar(1)
	await _shot("phone_third")
	player.set_camera_mode(Camera.FIRST_PERSON)
	await _shot("phone_first", 5)
	player.select_hotbar(0)
	player.set_camera_mode(Camera.HAND_CLOSEUP)
	player.closeup_target_hand = 1
	await _shot("left_hand", 5)
	player.closeup_target_hand = 2
	await _shot("right_hand", 5)
	player.closeup_target_hand = 0
	player.set_hands_raised(false)
	player.set_camera_mode(Camera.THIRD_PERSON)
	player.teleport_to(Vector3(25, 0.19, 25), PI, -0.11)
	_key(KEY_C)
	await _shot("crouch")
	_key(KEY_C)
	Input.action_press("move_up")
	await _shot("walk")
	Input.action_press("run")
	await _shot("run")
	_key(KEY_SPACE)
	await _shot("jump", 2)
	Input.action_release("run")
	for i in 45:
		if player.position.z > 32.0:
			break
		await RenderingServer.frame_post_draw
	Input.action_release("move_up")
	_check("Gate", player.position.z > 32.0, "Crossing from District A into B")
	await _shot("district_b_gate")
	player.teleport_to(Vector3(24.4, 0.2, 35), -PI/2, 0.08)
	await _shot("district_b_day")
	player.game_minutes = 1260
	await _shot("district_b_night")
	world.set_weather("rain")
	await _shot("district_b_rain", 7)
	world.set_weather("clear")
	var entered := _interact_at("bay:door")
	await _shot("casino", 9)
	_check("Casino", entered and world.active_interior_id == "second_chance", "Entered")
	var talked := _interact_at("bay:hype")
	await _shot("npc")
	_check("NPC", talked and player.dialogue_open, "HypeKid dialogue")
	hud.close_dialogue()
	var exited := _interact_at("exit_shop:second_chance")
	await _shot("return", 9)
	_check("Casino", exited and world.active_interior_id == "", "Exited")
	player.game_minutes = 750
	player.enter_motorbike(world.rental_bike_node)
	Input.action_press("move_up")
	await _shot("motorbike", 5)
	Input.action_release("move_up")
	_check("Bike", player.is_riding_bike and player.bike_speed > 0.0, "Motorbike moving")
	player.exit_motorbike()
	var desk := _interact_at(_furniture_action("FurnDeskPC"))
	await _shot("desk", 6)
	_check("Desk", desk and player.is_seated and player.seated_is_pc_desk, "Desk seat")
	player.set_camera_mode(Camera.FIRST_PERSON)
	await _shot("desk_first", 6)
	player.stand_up_from_desk()


func _movie() -> void:
	for view in [Camera.FIRST_PERSON, Camera.THIRD_PERSON]:
		var label := "first" if view == Camera.FIRST_PERSON else "third"
		player.game_minutes = 900
		player.set_camera_mode(view)
		player.teleport_to(Vector3(25, 0.19, 24), PI, -0.1)
		await _draw(4)
		Input.action_press("move_up")
		for i in 48:
			if i == 14:
				Input.action_press("run")
			if i == 25:
				Input.action_release("run")
			if i == 41:
				Input.action_release("move_up")
			if i >= 34:
				player.yaw += 0.10
			await RenderingServer.frame_post_draw
			_capture("%s-%04d" % [label, i])
		_check("Crossing", player.position.z > 32.0, "Movie " + label)


func _curb() -> void:
	player.set_camera_mode(Camera.THIRD_PERSON)
	player.teleport_to(Vector3(-8.3, 0.2, 5.1), 0.0, -0.17)
	await _draw(3)
	var initial := player.global_position
	Input.action_press("move_up")
	await _shot("curb_down", 9)
	Input.action_release("move_up")
	var road := player.global_position
	_check("Down", initial.y > 0.12 and road.y < 0.03 and player.is_on_floor(),
		"District A sidewalk to road %s -> %s" % [initial, road])
	Input.action_press("move_down")
	await _shot("curb_up", 11)
	Input.action_release("move_down")
	var returned := player.global_position
	_check("Up", returned.y > 0.12 and returned.z > 4.75 and player.is_on_floor(),
		"Road to sidewalk %s -> %s" % [road, returned])
