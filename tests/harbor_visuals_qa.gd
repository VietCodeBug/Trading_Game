extends "res://tests/district_a_qa.gd"
## godot --headless --fixed-fps 60 --script tests/harbor_visuals_qa.gd

func _run() -> void:
	if not _use_isolated_profile():
		quit(2)
		return
	_load_city()
	await _frames(4)
	var sky := world._sky_mat
	var water := world.district_b.sea
	var atlas: Texture2D = sky.get_shader_parameter("cumulus")
	_check("HV01", atlas != null and atlas == water.get_shader_parameter("cumulus"),
			"Reflections share the sky lookup")
	world.set_weather("clear")
	player.game_minutes = 720
	world._wind_phase = .99995
	world._update_day_night_and_weather(1.)
	_check("HV02", is_equal_approx(world._wind_phase, .00014)
			and is_equal_approx(sky.get_shader_parameter("wind_phase"), water.get_shader_parameter("wind_phase")),
			"Wind wraps and both shaders stay synchronized")
	_check("HV07", is_zero_approx(world.district_b.quay_caps.emission_energy_multiplier),
			"Quay edge markers stay off in daylight")
	_key(KEY_M)
	var frozen := world._wind_phase
	await _frames(6)
	_check("HV03", player.menu_open and world._wind_phase == frozen,
			"Map menu pauses drift")
	_key(KEY_M)
	world.set_weather("rain")
	player.game_minutes = 1350
	world._update_day_night_and_weather(1.)
	_check("HV04", world._wind_phase - frozen > .00019
			and sky.get_shader_parameter("daylight") == 0.
			and water.get_shader_parameter("daylight") == 0.
			and sky.get_shader_parameter("cloud_coverage") > .9,
			"Rain increases drift, night reaches sea and sky")
	_check("HV08", world.district_b.quay_caps.emission_enabled and world.district_b.quay_caps.emission_energy_multiplier > 0.,
			"Edge markers light up at night")
	for facade in ["MinaFront", "BigAlService", "PortShed"]:
		var trim := world.get_node_or_null(facade)
		_check("HV09/" + facade, trim != null
				and not trim.find_children("*", "MultiMeshInstance3D", true, false).is_empty()
				and trim.find_children("*", "CollisionObject3D", true, false).is_empty(),
				"Decorative trim is present without new collision bodies")
	world._update_plaza_clock()
	var hands := world._clock_hands
	var synced := hands.size() == 8
	for i in range(0, hands.size(), 2):
		synced = synced and is_equal_approx(cos(hands[i].rotation.z), cos(-TAU * 10.5 / 12.))
		synced = synced and is_equal_approx(cos(hands[i+1].rotation.z), -1.)
	_check("HV05", synced, "Four clock faces show 22:30")
	_check("HV06", world.district_b.launch.find_child("PilotBoat", true, false) is MeshInstance3D
			and world.district_b.launch.find_children("*", "Label3D", true, false).is_empty(),
			"Pilot boat loaded without floating text")
	print("HARBOR QA: %d passed, %d failed" % [passed, failed])
	world._get_sound_manager().set_city_ambient(false)
	world._get_sound_manager().set_weather_rain(false)
	for sound in root.find_children("*", "AudioStreamPlayer", true, false):
		sound.stop()
	city.queue_free()
	# Give the audio thread wall time to retire stopped streams under --fixed-fps.
	var deadline := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(10)
		await process_frame
	quit(0 if failed == 0 else 1)
