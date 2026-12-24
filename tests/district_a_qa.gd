extends SceneTree

const CITY_SCENE := preload("res://game/city/margin_bay_city.tscn")
const QA_DIR := "Broke Trader QA/"
const SIMULATION_SECOND := 60

var city: Node3D
var world: DistrictAWorld
var player: RigTestPlayer
var hud: CanvasLayer
var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not _use_isolated_profile():
		quit(2)
		return
	var watchdog := Timer.new()
	watchdog.one_shot = true
	watchdog.timeout.connect(_on_timeout)
	root.add_child(watchdog)
	watchdog.start(20.0)

	seed(121)
	_load_city()
	await physics_frame
	_check("DA-01", player.cash == 420 and player.day_number == 1 and world.npcs.size() == 3,
		"Fresh District A spawn with $420 and three outdoor NPCs")
	var missing := []
	var icon = hud.hotbar_item_icon
	for item in RigTestPlayer.DEFAULT_ITEM_LABELS:
		var key: String = "fist" if item == "" else item
		if not icon.CELLS.has(key) and not icon.TOOLS.has(key):
			missing.append(key)
	_check("HUD-01", missing.is_empty(), "All default items have illustrated icons. Missing %s" % [missing])
	_test_sky_icons()
	await _test_controls()
	await _test_shops()
	_test_mina()
	_test_apartment_and_jobs()
	_test_tradex()
	_test_food()
	await _test_parcel()
	_test_furniture()
	_test_office_setup()
	await _test_litter()
	_test_post_desk()
	await _test_pause()
	await _test_toast_fit()
	await _test_layout_reload()

	print("DISTRICT A QA: %d passed, %d failed" % [passed, failed])
	watchdog.stop()
	await preload("res://tests/city_qa_cleanup.gd").release(city)
	quit(0 if failed == 0 else 1)


func _on_timeout() -> void:
	printerr("District A QA timed out before reporting results")
	quit(2)


func _use_isolated_profile() -> bool:
	var profile := QA_DIR + "%d-%d" % [OS.get_process_id(), int(Time.get_unix_time_from_system())]
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", profile)
	var save_dir := ProjectSettings.globalize_path("user://").replace("\\", "/").trim_suffix("/")
	if not save_dir.ends_with("/" + profile) or DirAccess.dir_exists_absolute(save_dir):
		printerr("Could not isolate the District A QA profile: ", save_dir)
		return false
	if DirAccess.make_dir_recursive_absolute(save_dir) != OK:
		printerr("Could not create the District A QA profile: ", save_dir)
		return false
	print("QA profile: ", save_dir)
	return true


func _load_city() -> void:
	city = CITY_SCENE.instantiate()
	root.add_child(city)
	current_scene = city
	world = city.get_node("DistrictAWorld") as DistrictAWorld
	player = city.get_node("RigPlayer") as RigTestPlayer
	hud = city.get_node("GtaHUD") as CanvasLayer


func _test_sky_icons() -> void:
	var original_time := player.game_minutes
	var original_weather := world.weather_mode
	for sample in [[359, "clear", 3], [360, "clear", 0], [1020, "clear", 4],
			[1110, "clear", 3], [1200, "rain", 2], [1200, "cloudy", 1]]:
		player.game_minutes = sample[0]
		world.set_weather(sample[1])
		hud._update_header_live()
		_check("HUD-02", hud.weather_icon._cell == sample[2], "Sky at %d minutes in %s" % [sample[0], sample[1]])
	player.game_minutes = original_time
	world.set_weather(original_weather)
	hud._update_header_live()


func _test_controls() -> void:
	var from := player.global_position
	Input.action_press("move_up")
	await _frames(20)
	Input.action_release("move_up")
	var moved := Vector2(from.x, from.z).distance_to(Vector2(player.position.x, player.position.z)) > 0.25
	_key(KEY_V)
	var changed_view := player.camera_mode == RigTestPlayer.CameraMode.THIRD_PERSON
	_key(KEY_P)
	var phone_opened := player.phone_app_open
	_key(KEY_ESCAPE)
	_check("DA-02", moved and changed_view and phone_opened and not player.phone_app_open,
		"Movement, V camera toggle, P phone, Escape closes phone")
	_key(KEY_V)


func _test_shops() -> void:
	var round_trips: Array[String] = []
	for shop in ["mina_mart", "coffee", "diner", "tech247"]:
		var prompted := _interact_at("enter_shop:" + shop)
		await _frames(32)
		var entered: bool = world.active_interior_id == shop and player.global_position.y < -40.0
		var exit_prompted := _interact_at("exit_shop:" + shop)
		await _frames(32)
		if prompted and entered and exit_prompted and world.active_interior_id == "" and player.global_position.y > -1.0:
			round_trips.append(shop)
	_check("DA-03", round_trips.size() == 4, "Shop round trips: %s" % [round_trips])


func _test_mina() -> void:
	var mina := world.npcs[0]
	player.cash = 10
	player.hunger = 20.0
	player.thirst = 20.0
	var player_pos := mina.global_position
	player.teleport_to(player_pos, 0.0)
	world.update_nearest_interactable(player_pos, false)
	_key(KEY_E)
	var dialogue_opened := player.dialogue_open and mina.dialogue_active
	_key(KEY_1)
	var bought := player.cash == 0 and is_equal_approx(player.hunger, 65.0) and is_equal_approx(player.thirst, 55.0)
	_key(KEY_E)
	_key(KEY_1)
	_check("DA-04", dialogue_opened and bought and player.cash == 0 and is_equal_approx(player.hunger, 65.0),
		"Mina charges $10 once at exact balance and rejects an unaffordable second combo")
	_key(KEY_E)
	var reopened := player.dialogue_open and mina.dialogue_active
	_key(KEY_ESCAPE)
	_check("DA-05", reopened and not player.dialogue_open and not mina.dialogue_active,
		"After Escape: player dialogue=%s, Mina dialogue=%s" % [player.dialogue_open, mina.dialogue_active])


func _test_apartment_and_jobs() -> void:
	player.cash = 0
	var actions: Array[String] = ["shipping_station", "warehouse_job"]
	var rewards: Array[int] = [15, 22]
	var paid_once := true
	for i in actions.size():
		var wallet := player.cash
		var prompted := _interact_at(actions[i])
		_key(KEY_E)
		paid_once = paid_once and prompted and player.cash == wallet + rewards[i]
	_check("DA-06", paid_once and player.cash == 37, "Shipping and warehouse pay once with immediate repeat; wallet $%d" % player.cash)

	player.hunger = 30.0
	player.thirst = 30.0
	player.mood = 40.0
	player.day_number = 1
	player.game_minutes = 1410.0
	var bed_used := _interact_at(_furniture_action("FurnBed"))
	var bed_correct := player.day_number == 2 and is_equal_approx(player.game_minutes, 15.0) and is_equal_approx(player.mood, 65.0)
	var fridge_used := _interact_at(_furniture_action("FurnFridge"))
	var fridge_open_only: bool = hud._fridge_overlay.visible and player.hunger == 25.0 and player.thirst == 24.0
	var consumed := _press_button(hud._fridge_overlay, "Dùng")
	var restored := player.hunger == 80.0 and player.thirst == 39.0 and world.fridge.items.size() == 2
	hud.close_phone()
	var desk_used := _interact_at(_furniture_action("FurnDeskPC"))
	var seated := player.is_seated and player.seated_is_pc_desk
	_key(KEY_E)
	_check("DA-07", bed_used and bed_correct and fridge_used and fridge_open_only and consumed and restored and desk_used and seated and not player.is_seated,
		"Bed rolls over midnight, opening the fridge only shows inventory, Dùng restores needs, PC seat and stand work")
	_interact_at(_furniture_action("FurnFridge"))
	player.advance_time(56)
	hud._refresh_fridge_freshness()
	var expired: bool = hud._fridge_use_buttons[0].disabled and not world.use_fridge_item(0, true)
	var removed := _press_button(hud._fridge_overlay, "Bỏ")
	var loaded := load("res://game/city/district_fridge.gd").new() as RefCounted
	loaded.initialize(world.fridge_now())
	_check("DA-22", expired and removed and loaded.items.size() == 1 and loaded.items[0].id == "tra_sua",
		"Expired food cannot be eaten, can be discarded, and the rest persists")
	hud.close_phone()


func _test_tradex() -> void:
	hud.open_phone_app("invest")
	var invest_screen: Control = hud.phone_screens["invest"]
	var stock: Dictionary = hud._stocks[0]
	stock.price = 115.0
	player.cash = 114
	var buy_found := _press_button(invest_screen, "Mua 1")
	var rejected_buy: bool = player.cash == 114 and stock.shares == 0
	var sell_found := _press_button(invest_screen, "Bán 1")
	var rejected_sell: bool = player.cash == 114 and stock.shares == 0
	_check("DA-08", buy_found and sell_found and rejected_buy and rejected_sell,
		"TradeX rejects insufficient cash and selling without holdings")

	player.cash = 420
	_press_button(invest_screen, "Mua 1")
	var buy_cash := player.cash
	var bought_shares: int = stock.shares
	stock.price = 120.0
	_press_button(invest_screen, "Bán 1")
	_check("DA-09", buy_cash == 305 and bought_shares == 1 and player.cash == 425 and stock.shares == 0,
		"Buy $115 / sell $120: wallet $420 -> $%d -> $%d, shares 0 -> %d -> %d" % [buy_cash, player.cash, bought_shares, stock.shares])
	stock.price = 100.0
	_press_button(invest_screen, "Mua 1")
	_press_button(invest_screen, "Mua 1")
	hud._stock_stop.text = "90"
	hud._stock_target.text = "110"
	var armed := _press_button(invest_screen, "Lưu")
	stock.price = 114.0
	hud._check_stock_limits(stock)
	hud._check_stock_limits(stock)
	var target_hit: bool = player.cash == 453 and stock.shares == 0 and not stock.has("target")
	_press_button(invest_screen, "Mua 1")
	hud._stock_stop.text = "110"
	_press_button(invest_screen, "Lưu")
	stock.price = 105.0
	hud._check_stock_limits(stock)
	_check("DA-23", armed and target_hit and player.cash == 444 and stock.shares == 0 and not stock.has("stop"),
		"TradeX automatically closes the full holding once on the next executable quote")
	hud.close_phone()


func _test_food() -> void:
	hud.open_phone_app("food")
	var screen: Control = hud.phone_screens["food"]
	var items_before := world._world_items.size()
	var unread_before: int = hud._unread_sms_count
	player.cash = 3
	var button_found := _press_button(screen, "Đặt $4")
	var rejected: bool = player.cash == 3 and world._world_items.size() == items_before and hud._unread_sms_count == unread_before
	player.cash = 4
	_press_button(screen, "Đặt $4")
	var ordered: bool = player.cash == 0 and world._world_items.size() == items_before + 1 and hud._unread_sms_count == unread_before + 1
	hud.close_phone()
	var picked_up := _pickup_last_item("food_bag")
	_check("DA-10", button_found and rejected and ordered and picked_up, "GrabBite exact-funds buy, rejection, SMS and pickup")

	player.hunger = 20.0
	player.thirst = 20.0
	player.mood = 20.0
	player.set_mouse_locked(true)
	_click()
	_check("DA-11", player.carried_item_id.is_empty() and is_equal_approx(player.hunger, 52.0)
		and is_equal_approx(player.thirst, 20.0) and is_equal_approx(player.mood, 26.0),
		"Bánh Mì Trứng from 20/20/20: satiety %.0f, hydration %.0f, mood %.0f" % [player.hunger, player.thirst, player.mood])

	player.cash = 4
	hud.open_phone_app("food")
	_press_button(screen, "Đặt $4")
	hud.close_phone()
	var picked_for_storage := _pickup_last_item("food_bag")
	var hunger := player.hunger
	var opened_fridge := _interact_at(_furniture_action("FurnFridge"))
	var stored := _press_button(hud._fridge_overlay, "Cất phần ăn đang mang")
	var last := world.fridge.items.back() as Dictionary
	_check("DA-24", picked_for_storage and opened_fridge and stored and last.id == "banh_mi"
		and int(last.expires) > world.fridge_now() and player.carried_item_id.is_empty() and player.hunger == hunger,
		"GrabBite order moves from the player's hands to the fridge without eating it")
	hud.close_phone()


func _test_parcel() -> void:
	player.cash = 100
	hud.open_phone_app("shop")
	var screen: Control = hud.phone_screens["shop"]
	var ordered := _press_button(screen, "Mua $45") and player.cash == 55
	hud.close_phone()
	var picked_up := _pickup_last_item("parcel")
	var sofa_before := _furniture_count("FurnSofa")
	player.teleport_to(DistrictAWorld.APT_POS + Vector3(0.0, 0.04, 1.8), 0.0, -0.45)
	_key(KEY_G)
	await _frames(SIMULATION_SECOND * 2)
	_check("DA-12", ordered and picked_up and player.carried_item_id.is_empty() and _furniture_count("FurnSofa") == sofa_before + 1,
		"ShopZone sofa charged, picked up and unboxed; sofas=%d" % _furniture_count("FurnSofa"))

	hud.open_phone_app("shop")
	var plant_ordered := _press_button(screen, "Mua $20") and player.cash == 35
	hud.close_phone()
	var plant_picked_up := _pickup_last_item("parcel")
	var loose_before := world._world_items.size()
	_key(KEY_R)
	_check("DA-13", plant_ordered and plant_picked_up and (player.carried_item_id == "parcel" or world._world_items.size() > loose_before),
		"After R with a paid plant parcel: carried='%s', loose items %d -> %d, wallet $%d" %
		[player.carried_item_id, loose_before, world._world_items.size(), player.cash])
	if player.carried_item_id == "parcel":
		player.teleport_to(DistrictAWorld.APT_POS + Vector3(0.0, 0.04, 1.6), 0.0, -0.45)
		player.select_hotbar(1)
		_key(KEY_G)


func _test_furniture() -> void:
	var door := DistrictAWorld.APT_POS + Vector3(0.0, 2.0, 3.4)
	var door_preview := world.update_furniture_preview(door, Vector3.DOWN, "FurnSofa", 0.0)
	var door_placed := world.confirm_furniture_place("FurnSofa", 0.0)
	world.clear_furniture_preview()
	_check("DA-14", not door_preview and not door_placed, "Sofa centered at Room 101 doorway is rejected")

	var bed := DistrictAWorld.APT_POS + Vector3(-3.2, 2.0, -2.1)
	var overlap_preview := world.update_furniture_preview(bed, Vector3.DOWN, "FurnSofa", 0.0)
	var overlap_placed := world.confirm_furniture_place("FurnSofa", 0.0)
	world.clear_furniture_preview()
	_check("DA-15", not overlap_preview and not overlap_placed,
		"Sofa over the existing bed: preview accepted=%s, placement accepted=%s" % [overlap_preview, overlap_placed])


func _test_office_setup() -> void:
	player.cash = 28
	hud.open_phone_app("shop")
	var ordered := _press_button(hud.phone_screens["shop"], "Mua $28") and player.cash == 0
	hud.close_phone()
	var received: bool = _interact_at("post_pickup") and player.carried_item_meta.get("furn_id") == "FurnOfficeChair"
	player.teleport_to(DistrictAWorld.APT_POS + Vector3(0.0, 0.04, 1.7), 0.0, -0.7)
	_key(KEY_E)
	var preview_started := player.placement_mode and player.pending_furniture_id == "FurnOfficeChair"
	_key(KEY_ESCAPE)
	var cancelled_safely := not player.placement_mode and _furniture_count("FurnOfficeChair") == 0 and player.carried_item_id == "parcel"
	_key(KEY_E)
	_key(KEY_R)
	var free_floor := DistrictAWorld.APT_POS + Vector3(2.9, 2.0, 2.6)
	var valid := world.update_furniture_preview(free_floor, Vector3.DOWN, "FurnOfficeChair", player.pending_furniture_rot)
	player.set_mouse_locked(true)
	_click()
	var placed := valid and player.carried_item_id.is_empty() and _furniture_count("FurnOfficeChair") == 1
	var rotated := placed and is_equal_approx(world._placed_furniture.back().rot, 45.0)
	_check("DA-18", ordered and received and preview_started and cancelled_safely and placed and rotated,
		"Order, receive by E, preview, cancel, rotate, and confirm exactly one office chair")
	if placed:
		_test_move_office_chair()
	else:
		_check("DA-21", false, "Office chair placement is required to test moving it")


func _test_move_office_chair() -> void:
	var current: Dictionary = world._placed_furniture.back()
	var chair_pos: Vector3 = current.node.global_position
	var standing_pos := chair_pos + Vector3(0.0, 0.0, 1.2)
	player.teleport_to(standing_pos, 0.0, -0.68)
	_key(KEY_F)
	var picked_up := player.placement_mode and player.pending_furniture_id == "FurnOfficeChair" and _furniture_count("FurnOfficeChair") == 0
	_key(KEY_ESCAPE)
	var restored: bool = _furniture_count("FurnOfficeChair") == 1 and world._placed_furniture.back().node.global_position.is_equal_approx(chair_pos)
	_key(KEY_F)
	var next := DistrictAWorld.APT_POS + Vector3(-1.1, 2.0, 1.7)
	var preview_ok := world.update_furniture_preview(next, Vector3.DOWN, "FurnOfficeChair", player.pending_furniture_rot)
	player.set_mouse_locked(true)
	if player.placement_mode:
		_click()
	var moved: bool = preview_ok and _furniture_count("FurnOfficeChair") == 1 and not world._placed_furniture.back().node.global_position.is_equal_approx(chair_pos)
	_check("DA-21", picked_up and restored and moved, "F move, cancel restores original, confirm moves the same chair")


func _test_litter() -> void:
	var start_count := _world_item_count("trash")
	if start_count == 0:
		player.advance_time(DistrictAWorld.ROOM_LITTER_INTERVAL + 1.0)
		await _frames(3)
	var count_before := _world_item_count("trash")
	var picked := _pickup_world_item("trash")
	var cash_before := player.cash
	var current_mood := player.mood
	player.teleport_to(DistrictAWorld.TRASH_BIN_POS + Vector3(0.0, 0.01, 2.8), 0.0, -0.10)
	player.select_hotbar(1)
	_key(KEY_G)
	await _frames(42)
	var discarded := _world_item_count("trash") == count_before - 1 and player.carried_item_id.is_empty()
	_check("DA-19", count_before > 0 and picked and discarded and player.cash == cash_before and player.mood > current_mood,
		"Litter spawns indoors, can be picked up, and G discards it at the bin with phone selected")


func _test_post_desk() -> void:
	var messages: Array[String] = []
	var collect_message := func(message: String, _color: Color) -> void: messages.append(message)
	player.toast_requested.connect(collect_message)
	var prompted := _interact_at("post_pickup")
	player.toast_requested.disconnect(collect_message)
	_check("DA-20", prompted and not messages.is_empty() and messages.back().contains("không có hàng"),
		"Post pickup empty state says there are no parcels awaiting collection")


func _test_pause() -> void:
	_key(KEY_M)
	var time_before := player.game_minutes
	var candles_before: Array = hud._stocks[0].candles.duplicate()
	await _frames(SIMULATION_SECOND * 2)
	var clock_froze := is_equal_approx(player.game_minutes, time_before)
	var candles_froze: bool = hud._stocks[0].candles == candles_before
	_check("DA-16", player.menu_open and clock_froze and candles_froze,
		"Map/Pause menu: clock frozen=%s, TradeX chart frozen=%s" % [clock_froze, candles_froze])
	_key(KEY_M)


func _test_toast_fit() -> void:
	hud.open_phone_app("invest")
	hud._show_toast("Margin Bay ".repeat(30))
	await _frames(8)
	var long_height: float = hud.toast_panel.size.y
	hud.close_phone()
	_key(KEY_M)
	await _frames(6)
	var rect: Rect2 = hud.toast_panel.get_global_rect()
	_check("HUD-03", long_height <= 128 and rect.end.y <= root.get_visible_rect().end.y,
			"Wrapped notification stays on screen after opening the map")
	_key(KEY_M)
	hud._show_toast("Đã cầm: Chổi quét   |   [G] Ném")
	await _frames(16)
	rect = hud.toast_panel.get_global_rect()
	_check("HUD-04", hud.toast_panel.is_visible_in_tree() and rect.size.y < long_height
			and rect.size.y <= 64 and rect.position.y < 25, "Pickup returns to a compact strip %s" % rect)


func _test_layout_reload() -> void:
	world.set_room101_theme("mint", "tile_white")
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(DistrictAWorld.ROOM101_SAVE_PATH))
	city.queue_free()
	await process_frame
	await process_frame
	_load_city()
	await physics_frame
	var theme := world.get_room101_theme()
	var restored := saved is Dictionary and _matches_saved_furniture(saved.furniture)
	_check("DA-17", theme.wall == "mint" and theme.floor == "tile_white" and restored,
		"Room 101 theme and %d furniture entries restore from JSON" % world._placed_furniture.size())


func _matches_saved_furniture(saved: Array) -> bool:
	if saved.size() != world._placed_furniture.size():
		return false
	for i in saved.size():
		var entry := world._placed_furniture[i]
		var snapshot: Dictionary = saved[i]
		var saved_pos := Vector3(snapshot.pos[0], snapshot.pos[1], snapshot.pos[2])
		if entry.id != snapshot.id or not is_equal_approx(entry.rot, snapshot.rot):
			return false
		if saved_pos.distance_to(entry.node.position) > 0.01:
			return false
	return true


func _frames(count: int) -> void:
	for frame in count:
		await process_frame


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event)


func _click() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event)


func _interact_at(action_id: String) -> bool:
	for action in world.interactables:
		if action.id == action_id:
			var pos: Vector3 = action.pos
			player.teleport_to(pos, 0.0)
			world.update_nearest_interactable(pos, false)
			if world.get_nearest_target_id() == action_id:
				_key(KEY_E)
				return true
	return false


func _furniture_action(item_id: String) -> String:
	for entry in world._placed_furniture:
		if entry.id == item_id:
			return entry.interact.id
	return ""


func _furniture_count(item_id: String) -> int:
	var total := 0
	for entry in world._placed_furniture:
		if entry.id == item_id:
			total += 1
	return total


func _pickup_last_item(item_id: String) -> bool:
	var entry: Dictionary = world._world_items.back()
	if entry.item_id != item_id:
		return false
	return _pickup_item(entry)


func _pickup_world_item(item_id: String) -> bool:
	for entry in world._world_items:
		if entry.item_id == item_id:
			return _pickup_item(entry)
	return false


func _pickup_item(entry: Dictionary) -> bool:
	var pos: Vector3 = entry.body.global_position
	player.teleport_to(pos, 0.0)
	world.update_nearest_interactable(pos, false)
	_key(KEY_E)
	return player.carried_item_id == entry.item_id


func _world_item_count(item_id: String) -> int:
	var count := 0
	for entry in world._world_items:
		if entry.item_id == item_id:
			count += 1
	return count


func _press_button(container: Node, caption: String) -> bool:
	for child in container.find_children("*", "Button", true, false):
		if child is Button and child.text == caption:
			child.pressed.emit()
			return true
	return false


func _check(id: String, ok: bool, details: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", id, details])
