extends "res://tests/district_a_qa.gd"
## godot --headless --fixed-fps 60 --script tests/shop_language_qa.gd

const SHOPS := {
	"mina_mart": ["SHOP_MINA", "SIÊU THỊ", "GROCERIES", 10, 3.66],
	"coffee": ["SHOP_CAFE", "Cà phê đá $5", "Iced coffee $5", 5, 2.96],
	"diner": ["SHOP_RITA", "Phở bò $8", "Beef pho $8", 8, 3.13],
	"tech247": ["SHOP_TECH", "CHƠI GAME", "GAMING", 4, 3.46],
}
var picker: OptionButton
var last_message := ""


func _run() -> void:
	if not _use_isolated_profile():
		quit(2)
		return
	var language := root.get_node("Language")
	language.restore()
	_check("Default", TranslationServer.get_locale() == "vi", "No saved preference")
	_load_city()
	await _frames(5)
	player.toast_requested.connect(func(msg: String, _color: Color): last_message = msg)
	picker = hud.find_child("ShopLanguage", true, false) as OptionButton
	if picker == null:
		printerr("Language picker missing")
		quit(2)
		return
	_check("Menu", picker.get_item_text(picker.selected) == "Tiếng Việt", "Default selection")
	for id in SHOPS:
		world.enter_shop_interior(id, player, true)
		await _frames(4)
		var room: Node3D = world._shop_interiors[id].root
		var detail := room.find_child("StoreDetail", true, false) as Label3D
		var initial := detail.pixel_size
		for locale in ["en", "vi"]:
			await _select(locale)
			var key: String = SHOPS[id][0]
			var title := room.find_child("StoreName", true, false) as Label3D
			var door := room.find_child("ShopExit", true, false) as Label3D
			var sample: String = SHOPS[id][2 if locale == "en" else 1]
			_check(id, title.text == tr(key + "_TITLE") and detail.text.contains(sample)
					and door.text.begins_with("EXIT" if locale == "en" else "LỐI RA"),
					"Live sign change to " + locale + " in the same room")
			_check(id, _fits(title, SHOPS[id][4]) and _fits(detail, SHOPS[id][4]) and _fits(door, 1.33),
					"Lettering stays inside the frame")
			for item in world.interactables:
				if item.id == "exit_shop:" + id or item.id == "sit_spot:" + id + "_0":
					world.update_nearest_interactable(item.pos, false)
					_check(id, world.nearest_prompt == tr(item.prompt) and world.nearest_prompt.begins_with("[E]"),
							"Translated " + item.id)
					if item.id.begins_with("sit_spot:"):
						world.handle_world_interaction(item.id, player)
						world.update_nearest_interactable(item.pos, true)
						_check(id, player.is_seated and world.nearest_prompt == tr("SHOP_STAND")
								and last_message == tr("SHOP_REST").format({"seat": tr(item.seat_label)}),
								"Seat name and stand hint")
						player.stand_up()
			_check_offer(id, key, SHOPS[id][3])
		_check(id, is_equal_approx(detail.pixel_size, initial), "Original type size restored")
		world.exit_shop_interior(player, true)
		await _frames(3)
	await _select("en")
	_check_checkout()
	TranslationServer.set_locale("vi")
	language.restore()
	_check("Save", TranslationServer.get_locale() == "en", "English restored from isolated user profile")
	var invalid := ConfigFile.new()
	invalid.set_value("language", "locale", "xx_invalid")
	invalid.save(language.SETTINGS)
	language.restore()
	_check("Fallback", TranslationServer.get_locale() == "vi", "Unsupported locale falls back to Vietnamese")
	print("SHOP LANGUAGE QA: %d passed, %d failed" % [passed, failed])
	world._get_sound_manager().set_city_ambient(false)
	city.queue_free()
	await _frames(3)
	quit(0 if failed == 0 else 1)


func _fits(sign_label: Label3D, width: float) -> bool:
	var size := sign_label.get_aabb().size.x
	return size > 0 and size <= width + .01 and not sign_label.text.contains("{")


func _select(locale: String) -> void:
	_key(KEY_ESCAPE)
	await _frames(2)
	hud.menu_tab_buttons[3].pressed.emit()
	await _frames(2)
	for i in picker.item_count:
		if picker.get_item_metadata(i) == locale:
			picker.select(i)
			picker.item_selected.emit(i)
			break
	await _frames(2)
	_check("Picker", picker.is_visible_in_tree() and TranslationServer.get_locale() == locale, locale)
	_key(KEY_ESCAPE)
	await _frames(2)


func _check_offer(id: String, key: String, cost: int) -> void:
	var npc: NpcResident = world._shop_interiors[id].npc
	world.update_nearest_interactable(npc.global_position, false)
	_check(id, world.nearest_prompt == tr("SHOP_TALK").format({"name": npc.npc_name})
			and npc.role_label == tr(key + "_ROLE"), "Localized talk prompt and staff role")
	world.open_npc_dialogue(npc, player)
	var buy: String = hud._dialogue_choices[0].label
	_check(id, hud._dialogue_full_text == tr(key + "_HELLO") and buy.contains("$%d" % cost)
			and not buy.contains("{"), "Offer displays the price")
	hud._trigger_dialogue_choice(1)
	_check(id, hud._dialogue_full_text == tr(key + "_TIP") and hud._dialogue_choices[0].label == tr(key + "_THANKS"),
			"Follow-up and reply")
	hud._trigger_dialogue_choice(0)
	player.cash = cost
	for suffix in ["_OK", "_SHORT"]:
		world.open_npc_dialogue(npc, player)
		hud._trigger_dialogue_choice(0)
		_check(id, player.cash == 0 and not player.dialogue_open
				and last_message == tr(key + suffix).format(DistrictAWorld.SHOP_OFFERS[npc.npc_id]),
				"Exact-price sale then insufficient funds " + suffix)


func _check_checkout() -> void:
	for item in world.interactables:
		if item.id.begins_with("enter_shop:") or item.id == "mina_mart":
			world.update_nearest_interactable(item.pos, false)
			_check(item.id, world.nearest_prompt == tr(item.prompt).format(DistrictAWorld.SHOP_OFFERS.mina)
					and world.nearest_prompt.begins_with("[E]"), "Street interaction in English")
	for offer in [["mina_mart", 10, 8], ["shop_coffee", 5, 15], ["shop_diner", 8, 18]]:
		player.cash = offer[1]
		player.mood = 0.0
		world.handle_world_interaction(offer[0], player)
		_check(offer[0], player.cash == 0 and player.mood == offer[2]
				and last_message.contains("-$%d" % offer[1]), "Unchanged checkout price and mood")
