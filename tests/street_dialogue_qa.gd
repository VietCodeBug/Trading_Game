extends "res://tests/district_a_qa.gd"
## godot --headless --fixed-fps 60 --script tests/street_dialogue_qa.gd

func _run() -> void:
	if not _use_isolated_profile():
		quit(2)
		return
	_load_city()
	await _frames(5)
	var panel = hud.dialogue_panel
	for name in ["MinaFlats", "RoasteryFlat", "TechFlats", "RitaFlat", "RepairFlats",
			"BinderyFlat", "EastService", "WestService"]:
		var part := world.find_child(name, true, false) as MeshInstance3D
		_check(name, part != null and part.material_override is ShaderMaterial
				and part.get_parent().find_children("*", "CollisionObject3D", true, false).is_empty(),
				"Visual mesh is mounted, with no new collision")
	_check("Old row", world.find_child("ShopHouses", true, false) == null, "One row behind stalls")

	for id in ["mina_mart", "coffee", "diner", "tech247"]:
		world.enter_shop_interior(id, player, true)
		var npc: NpcResident = world._shop_interiors[id].npc
		var offer: Dictionary = DistrictAWorld.SHOP_OFFERS[npc.npc_id]
		var pos := npc.global_position + Vector3.BACK * 2.55
		for locale in ["vi", "en"]:
			TranslationServer.set_locale(locale)
			player.teleport_to(pos, .0, .12)
			player.snap_camera_now()
			world.open_npc_dialogue(npc, player)
			await _frames(5)
			var case := "%s/%s" % [id,locale]
			_check(case, panel.visible and not hud.gameplay_layer.visible and not npc.name_label.visible,
					"No duplicate role badge, map or prompt")
			_check_layout(panel, case)
			_key(KEY_SPACE)
			_check(case, panel.subtitle.visible_characters == -1, "Reveal with Space")
			var sale: Control = panel.replies.get_child(0)
			var chips: Control = sale.find_child("Effects", true, false)
			var correct := _has_text(sale, "$%d" % offer.cost) and chips != null
			for key in ["food", "drink", "mood"]:
				var chip := chips.get_node_or_null(key) as Label
				if offer[key] > 0:
					correct = correct and chip != null and chip.text.begins_with("+%d " % offer[key])
				else:
					correct = correct and chip == null
			_check(case, correct, "Price and nonzero effects match the offer")
			_key(KEY_2)
			await _frames(5)
			_check(case, hud._dialogue_choices.size() == 1 and panel.replies.get_child_count() == 1
					and panel.hint.text.contains("[1]"), "Follow-up replaces all previous choices")
			_check_layout(panel, case)
			_key(KEY_ESCAPE)
			await _frames(2)
			_check(case, not panel.visible and hud.gameplay_layer.visible and not player.dialogue_open
					and npc.name_label.visible, "Escape returns control and restores badge")
		if id == "diner":
			for yaw in [-.52, .52]:
				player.teleport_to(pos, yaw, .08)
				player.snap_camera_now()
				world.open_npc_dialogue(npc, player)
				await _frames(6)
				_check_layout(panel, "Side approach")
				_key(KEY_ESCAPE)
			player.teleport_to(pos, 0, .12)
			world.open_npc_dialogue(npc, player)
			await _frames(5)
			var wallet := player.cash
			var first: Control = panel.replies.get_child(0)
			_click_at(first.get_global_rect().get_center())
			await _frames(3)
			_check("Click", not hud.is_dialogue_open() and player.cash == wallet - offer.cost,
					"Pointer activates exactly one purchase")
		world.exit_shop_interior(player, true)
		await _frames(4)

	for locale in ["vi", "en"]:
		TranslationServer.set_locale(locale)
		await _frames(2)
		for item in world.interactables:
			if item.id in ["bay:barry", "bay:wire", "bay:prints", "bay:quay"]:
				world.update_nearest_interactable(item.pos, false)
				var key: String = item.id.trim_prefix("bay:")
				_check(key, world.nearest_prompt.begins_with("[E] ") and world.nearest_prompt == tr(item.prompt),
						"Localised interaction prompt in " + locale)
				world.district_b.interact(key, player)
				await _frames(4)
				_check(key, panel.visible and not panel._tail.visible and panel.replies.get_child_count() == 1
						and not panel.subtitle.text.contains("SHOP_BAY_") and not panel.subtitle.text.is_empty()
						and _has_text(panel.replies, "Quay lại phố" if locale == "vi" else "Back to the street"),
						"Information and return button in " + locale)
				_check_layout(panel, key)
				_key(KEY_ESCAPE)
				await _frames(2)
	# Tables own the dialogue focus but render their own controls.
	player.game_minutes = 1200
	world.enter_shop_interior("second_chance", player, true)
	await _frames(4)
	for locale in ["vi", "en"]:
		TranslationServer.set_locale(locale)
		world.district_b.interact("0", player)
		await _frames(5)
		_check("B", not panel.visible and hud.club_panel.buttons.size() == 6
				and hud.club_panel.buttons[5].text.contains("Nai" if locale == "vi" else "Deer"),
				"All six symbols accessible in " + locale)
		_key(KEY_6)
		_check("B", world.district_b.games.pick == 5, "Sixth symbol selected")
		_key(KEY_ESCAPE)
		await _frames(2)
		_check("B", not player.dialogue_open and hud.club_panel == null, "Escape during a roll")
	print("STREET DIALOGUE QA: %d passed, %d failed" % [passed, failed])
	world._get_sound_manager().set_city_ambient(false)
	for sound in root.find_children("*", "AudioStreamPlayer", true, false):
		sound.stop()
	city.queue_free()
	var deadline := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(10)
		await process_frame
	await _frames(3)
	quit(0 if failed == 0 else 1)


func _check_layout(panel: Control, label: String) -> void:
	var a: Rect2 = panel.speech.get_global_rect()
	var b: Rect2 = panel.replies.get_global_rect()
	var screen := panel.get_global_rect()
	_check(label, screen.encloses(a) and screen.encloses(b) and not a.intersects(b)
			and screen.encloses(panel.hint.get_global_rect()) and screen.encloses(panel.badge.get_global_rect()),
			"Both panels fit without overlap")


func _has_text(container: Control, value: String) -> bool:
	for label: Label in container.find_children("*", "Label", true, false):
		if label.text == value:
			return true
	return false


func _click_at(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = point
		click.pressed = down
		root.push_input(click, true)
