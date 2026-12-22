extends "res://tests/district_a_qa.gd"


func _run() -> void:
	if not _use_isolated_profile():
		quit(2)
		return
	_load_city()
	await _frames(4)
	var bay := world.district_b
	player.game_minutes = 900
	await _frames(2)
	var facade := bay.get_node("SecondChance/Exterior")
	var door := facade.get_node("DoubleDoor") as MeshInstance3D
	var hall: Node3D = world._shop_interiors.second_chance.root
	var exit_door := hall.get_node("Interior/ExitDoor") as MeshInstance3D
	_check("B01D", door.mesh == exit_door.mesh and not hall.has_node("ExitDoorGlass"),
			"Street and hall share one double-door mesh without a shop door overlay")
	_check("B01F", bay.get_node("Theater_Body").find_children("*", "MeshInstance3D", true, false).is_empty()
			and world._load_glb_template("res://game/assets/harbor/market_walk.glb").find_child("EntryTrim", true, false) == null,
			"No competing facade in the collider or market kit")
	_check("B01", not bay.clock_open and _interact_at("bay:door") and player.dialogue_open, "Closed before 18:00")
	hud.close_dialogue()
	player.teleport_to(Vector3(25, 0.19, 25), PI)
	await _frames(3)
	var path_clear := not player.test_move(player.global_transform, Vector3(0, 0, 17))
	var sea_blocked := player.test_move(player.global_transform, Vector3(0, 0, 21))
	_check("B02", path_clear and sea_blocked, "Open gate and solid sea wall")
	var route: PackedVector2Array = hud.build_gps_route_world(Vector2(-11, 5), Vector2(30, 35))
	_check("B03", route.has(Vector2(4.72, 22.5)) and route.has(Vector2(25, 28)) and route.has(Vector2(25, 32)), "GPS via gate")
	var back: PackedVector2Array = hud.build_gps_route_world(Vector2(30, 35), Vector2(-11, 5))
	back.reverse()
	_check("B03R", back == route, "Return route follows the crossing")
	var canvas := GtaDistrictHUD.FullMapCanvas.new()
	canvas.size = Vector2(560, 440)
	var pin := canvas._map_to_world(canvas._world_to_map(30.5, 35))
	_check("B03M", pin.is_equal_approx(Vector2(30.5, 35)), "Map pin at casino entrance")
	canvas.free()
	var session := world.forex_session
	session.start(900)
	for minute in [904, 905, 934, 935]:
		session.advance_to(minute)
		bay.tick(player)
		var issue := 0 if minute < 905 else (1 if minute < 935 else 2)
		_check("B04", bay.last_issue == issue, "Published news at %d" % minute)
	for key in ["wire", "barry", "prints", "quay"]:
		_check("B05", _interact_at("bay:" + key) and player.dialogue_open, key)
		hud.close_dialogue()
	player.game_minutes = 1080
	await _frames(2)
	var entered := _interact_at("bay:door")
	await _frames(36)
	_check("B06", entered and world.active_interior_id == "second_chance" and player.global_position.y < -40, "Enter at night")
	_check("B06D", exit_door.is_visible_in_tree() and bay.facade.get_shader_parameter("lights_on"),
			"Opening lights the existing building and shows the matching hall door")
	var balance := session.balance
	var cash := player.cash
	for i in 6:
		var shown := _interact_at("bay:" + str(i)) and player.dialogue_open
		hud._trigger_dialogue_choice(0)
		_check("B07", shown and hud._dialogue_choices.size() == 1 and player.dialogue_open, "Result for table %d" % i)
		hud.close_dialogue()
	_check("B08", cash == player.cash and balance == session.balance, "Wallet and forex unchanged")
	var host := bay.host
	var mina: NpcResident = world._shop_interiors.mina_mart.npc
	_check("B09M", host.model_inst.scene_file_path == NpcResident.HYPEKID_MODEL_PATH
			and mina.model_inst.scene_file_path == NpcResident.MINA_MODEL_PATH,
			"HypeKid and Mina have separate models")
	var skin := host.model_inst.find_child("HypeKid", true, false) as MeshInstance3D
	var cloth := skin.get_active_material(0) as StandardMaterial3D if skin else null
	_check("B09C", cloth != null and cloth.vertex_color_use_as_albedo and cloth.vertex_color_is_srgb,
			"Godot imports painted vertex colours")
	var ap := host.rig.anim_player
	_check("B09R", host.rig.get_bone_count() == 52 and host.rig.get_finger_bone_count() == 30
			and ap.get_animation_list().size() == 85 and ap.has_animation("Walk")
			and ap.current_animation == "Idle", "Shared skeleton, fingers and animation library")
	_check("B09", _interact_at("bay:hype") and player.dialogue_open, "HypeKid")
	await _frames(3)
	_check("B09T", host.dialogue_active and not host.name_label.visible
			and ap.current_animation == "Idle_Talking", "Conversation hides the badge and starts the talk clip")
	hud.close_dialogue()
	await _frames(18)
	_check("B09I", not host.dialogue_active and host.name_label.visible
			and ap.current_animation == "Idle", "Closing dialogue restores the badge and idle clip")
	var original_locale := TranslationServer.get_locale()
	for locale in ["en", "vi"]:
		TranslationServer.set_locale(locale)
		_interact_at("bay:hype")
		var goodbye := "Hẹn gặp lại nhé!" if locale == "vi" else "See you around!"
		_check("B09L", hud._dialogue_choices[0].label == goodbye and host.role_label != "SHOP_BAY_HYPE_ROLE",
				"Translated role and reply in " + locale)
		hud._trigger_dialogue_choice(0)
		await _frames(2)
		_check("B09E", not player.dialogue_open and world.active_interior_id == "second_chance",
				"Goodbye ends the conversation without leaving the hall")
	TranslationServer.set_locale(original_locale)
	_interact_at("exit_shop:second_chance")
	await _frames(36)
	_check("B10", world.active_interior_id == "" and player.global_position.distance_to(bay.DOOR) < 0.5, "Return to street")
	_check("B10F", bay.get_node("SecondChance/Exterior") == facade and door.is_visible_in_tree()
			and not exit_door.is_visible_in_tree(), "Returning from the hall keeps the original street model")
	player.game_minutes = 170
	world.enter_shop_interior("second_chance", player, true)
	_interact_at("bay:2")
	player.game_minutes = 180
	await _frames(36)
	_check("B11", world.active_interior_id == "" and not player.dialogue_open and not bay.neon.visible, "03:00 closing")
	_check("B11F", bay.get_node("SecondChance/Exterior") == facade and door.is_visible_in_tree()
			and not bay.facade.get_shader_parameter("lights_on"), "Closing switches off lights without replacing the facade")
	print("DISTRICT B QA: %d passed, %d failed" % [passed, failed])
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
