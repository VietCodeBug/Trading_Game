extends "res://tests/ian_v2_perf.gd"
## Complement the real-time rendering test with ten minutes of physics ticks.
## godot --headless --fixed-fps 15 --script res://tests/ian_v2_simulation.gd -- --ian=ian_v2


func _run() -> void:
	if not _use_isolated_profile() or not "--ian=ian_v2" in OS.get_cmdline_user_args():
		quit(2)
		return
	var ticks := Engine.physics_ticks_per_second
	var started_at := Time.get_ticks_msec()
	var total := 0
	model = "ian_v2"
	for minute in 10:
		await _start_city()
		for cycle in 4:
			for view in [Camera.THIRD_PERSON, Camera.HAND_CLOSEUP, Camera.FIRST_PERSON]:
				player.set_hands_raised(false)
				player.set_camera_mode(view)
				var start := Engine.get_physics_frames()
				while Engine.get_physics_frames() - start < ticks * 5:
					await physics_frame
				total += Engine.get_physics_frames() - start
				_check_view()
				if not player.global_transform.is_finite() or player.current_char_key != model:
					_check("V2", false, "Invalid player after camera switch")
		print("Minute %d | %d ticks | %d nodes | %d resources | %d orphans | %d bytes" %
			[minute + 1, total, Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
			Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
			Performance.get_monitor(Performance.MEMORY_STATIC)])
		await _stop_city()
		if failed > 0:
			quit(1)
			return
	print("Simulation %.2fs | elapsed %.2fs | %d passed, %d failed" %
		[float(total)/ticks, (Time.get_ticks_msec() - started_at)/1000.0, passed, failed])
	quit(0 if total >= ticks * 600 and failed == 0 else 1)


func _draw(count: int) -> void:
	for i in count:
		await process_frame
