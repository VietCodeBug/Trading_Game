extends "res://tests/district_a_qa.gd"

const Rules := preload("res://game/city/second_chance.gd")
const Miu := preload("res://game/ui/club_mascot.gd")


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
	bay.games.rng.seed = 12345
	for i in 6:
		var shown := _interact_at("bay:" + str(i)) and player.dialogue_open
		await _frames(2)
		_key(KEY_B)
		var miu: Miu = hud.club_panel.miu
		_check("B07M", miu.mood == Miu.Mood.WATCH and miu.mouse_filter == Control.MOUSE_FILTER_IGNORE,
				"Mascot starts idle and ignores mouse input at table %d" % i)
		_key(KEY_1)
		_check("B07W", miu.mood == Miu.Mood.WAIT, "Miu watches the draw at table %d" % i)
		var draw := bay.games.values.duplicate()
		_key(KEY_2)
		_check("B07A", shown and bay.games.phase == Rules.Phase.MOVING and bay.games.values == draw
				and not hud.dialogue_panel.visible, "No duplicate draw during animation %d" % i)
		await _frames(180)
		if bay.games.phase == Rules.Phase.HOLD:
			_check("B07K", miu.mood == Miu.Mood.WINK, "Miu signals the hold phase")
			_key(KEY_1)
			_key(KEY_4)
			await _frames(115)
			_check("B07H", draw[0] == bay.games.values[0], "Held reel is unchanged")
		_check("B07", bay.games.phase == Rules.Phase.RESULT and bay.games.history.size() == 1
				and hud.club_panel.visible and player.dialogue_open, "Exactly one result for table %d" % i)
		var reaction := Miu.Mood.CHEER if bay.games.history.back() else Miu.Mood.TILT
		_check("B07R", miu.mood == reaction
				and not miu.get_global_rect().intersects(hud.club_panel.status.get_global_rect())
				and not miu.get_global_rect().intersects(hud.club_panel.ticker.get_global_rect()),
				"Miu reacts to the actual points and keeps the outcome clear at table %d" % i)
		_check("B07V", _visible_result(hud.club_panel.stage, bay.games),
				"3D pieces agree with scored values at table %d" % i)
		_key(KEY_ESCAPE)
		_check("B07E", not player.dialogue_open and hud.club_panel == null, "Leave table %d" % i)
	_check("B08", cash == player.cash and balance == session.balance, "Practice leaves wallet and forex unchanged")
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
	_key(KEY_2)
	await _frames(24)
	_key(KEY_ENTER)
	var pending := bay.games.phase == Rules.Phase.MOVING and player.cash == cash - 5
	var won := Rules.color_index(bay.games.values[0]) == 1
	player.game_minutes = 180
	await _frames(36)
	_check("B11", world.active_interior_id == "" and not player.dialogue_open and hud.club_panel == null and not bay.neon.visible, "03:00 closing")
	_check("B11C", pending and bay.games.history.size() == 1 and player.cash == cash + (5 if won else -5),
			"03:00 closing settles an active roulette bet exactly once")
	_check("B11F", bay.get_node("SecondChance/Exterior") == facade and door.is_visible_in_tree()
			and not bay.facade.get_shader_parameter("lights_on"), "Closing switches off lights without replacing the facade")
	print("DISTRICT B QA: %d passed, %d failed" % [passed, failed])
	await preload("res://tests/city_qa_cleanup.gd").release(city)
	quit(0 if failed == 0 else 1)

# Verify transforms independently of the animation timing and the outcome label.
func _visible_result(stage: Control, game: Rules) -> bool:
	var values := game.values
	match game.table:
		Rules.Table.LUCKY, Rules.Table.HIGH_LOW:
			for i in 3:
				var face := stage.pieces[i].get_child(values[i]-1) as Node3D
				if face.global_basis.z.z < .9:
					return false
		Rules.Table.ROULETTE, Rules.Table.PRIZE:
			var sector: int = Rules.TRACK.find(values[0]) if game.table == Rules.Table.ROULETTE else values[0]
			var pivot := stage.pieces[0].get_child(sector) as Node3D
			if pivot.global_basis.y.y < .999:
				return false
			if game.table == Rules.Table.ROULETTE and not stage.ball.position.is_equal_approx(Vector3(0,185,22)):
				return false
		Rules.Table.SLOTS:
			for i in 3:
				var drum: Node3D = stage.pieces[i]
				var shown := false
				for j in [values[i],values[i]+4]:
					var symbol := drum.get_child(j) as Node3D
					shown = shown or symbol.global_basis.z.z > .999
				if not shown:
					return false
		Rules.Table.BINGO:
			for i in 9:
				if (stage.pieces[i].material_override == stage.active) != (i+1 in values):
					return false
	return true
