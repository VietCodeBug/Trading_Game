extends SceneTree

const City := preload("res://game/city/margin_bay_city.tscn")
const Forex := preload("res://game/trading/district_forex_session.gd")
const Shift := preload("res://game/city/district_street_shift.gd")

var failures := 0
var city: Node3D
var player: RigTestPlayer
var world: DistrictAWorld
var hud: GtaDistrictHUD


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var profile := "Broke Trader Forex QA/%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", profile)
	var save_dir := ProjectSettings.globalize_path("user://").replace("\\", "/").trim_suffix("/")
	if not save_dir.ends_with(profile) or DirAccess.make_dir_recursive_absolute(save_dir) != OK:
		push_error("Could not isolate the Forex QA profile")
		quit(2)
		return
	print("Forex QA profile: ", save_dir)
	_test_quote_fixtures()
	_load_city()
	await _frames(8)
	await _test_room_101()
	await _test_street_shift()
	await _test_resume()
	print("FOREX / DISTRICT A QA: %d failures" % failures)
	await preload("res://tests/city_qa_cleanup.gd").release(city)
	quit(0 if failures == 0 else 1)


func _test_quote_fixtures() -> void:
	var long_session := _fixture("long")
	var pending := long_session.open_position(1, 10806).is_empty()
	long_session.advance_to(1025)
	_expect(pending and long_session.position.is_empty() and long_session.balance == 1979
		and long_session.fills.size() == 2 and int(long_session.fills.back().price) == 10802
		and long_session.fills.back().reason == "stop", "FX-01 Long stop fills at bid 1.0802, net −$0.21")

	var short_session := _fixture("short")
	var short_opened := short_session.open_position(-1, 0).is_empty()
	short_session.advance_to(1025)
	var short_closed := short_session.close_position().is_empty()
	_expect(short_opened and short_closed and short_session.fills.size() == 2
		and int(short_session.fills.back().price) == 10804 and int(short_session.fills.back().price_pnl) == 7
		and int(short_session.fills.back().net) == -3 and short_session.balance == 1997,
		"FX-02 Short gains $0.07 at the quote and nets −$0.03 after fees")

	var flat := _fixture("flat")
	var refused := not flat.open_position(1, 10820).is_empty() and flat.balance == 2000 and flat.fills.is_empty()
	flat.advance_to(1025)
	_expect(refused and flat.balance == 2000 and flat.fills.is_empty()
		and flat.quote() == long_session.quote() and flat.quote() == short_session.quote(),
		"FX-03 Invalid ticket and no-trade leave no charges and receive the same quote")

	var recover := _fixture("recover")
	var opened := recover.open_position(1, 10806).is_empty()
	var restored := Forex.new("user://recover.json")
	var loaded := (restored.load_saved() and restored.clock_minute == 995 and restored.quote_index == 1
		and int(restored.position.get("stop", 0)) == 10806 and restored.fills.size() == 1)
	if loaded:
		restored.advance_to(1035)
	var loaded_again := Forex.new("user://recover.json")
	var resumed := loaded_again.load_saved()
	loaded_again.advance_to(1035)
	_expect(opened and loaded and resumed and loaded_again.balance == 1979 and loaded_again.fills.size() == 2,
		"FX-05 Reload before and after the stop without duplicating fills or fees")

	var target := _fixture("target")
	var short_target := target.open_position(-1, 0).is_empty()
	var wrong_side := not target.update_limits(0, 10814).is_empty()
	var updated := target.update_limits(10820, 10806).is_empty()
	var reloaded := Forex.new("user://target.json")
	var persisted := reloaded.load_saved() and int(reloaded.position.get("target", 0)) == 10806
	reloaded.advance_to(1025)
	reloaded.advance_to(1040)
	_expect(short_target and wrong_side and updated and persisted and reloaded.position.is_empty()
		and reloaded.fills.size() == 2 and reloaded.fills.back().reason == "target"
		and int(reloaded.fills.back().price) == 10804, "FX-06 Edited short take profit persists and fills once at the ask")


func _test_room_101() -> void:
	var starting_wallet := player.cash
	if not _use_furniture("FurnDeskPC"):
		_expect(false, "FX-04 Can reach the PC")
		return
	_key(KEY_ENTER)
	var terminal := hud._forex_terminal_overlay
	var started := terminal.visible and _press(terminal, "Bắt đầu phiên tập")
	player.advance_time(5)
	await _frames(2)
	var has_headline := world.forex_session.quote() == Vector2i(10811, 10813)
	var chose_long := _press(terminal, "Long 100 EUR")
	var stop := terminal.find_children("*", "LineEdit", true, false).front() as LineEdit
	stop.text = "1,0806"
	var submitted := _press(terminal, "Xác nhận lệnh")
	_key(KEY_ESCAPE)
	_key(KEY_E)
	var left_desk := not player.is_seated and not player.phone_app_open
	var phone_rejected := not world.capture_forex_order("close").is_empty()
	_key(KEY_M)
	var paused_time := world.forex_session.clock_minute
	var paused_ticks := world.forex_session.quote_index
	await _frames(70)
	var paused := player.menu_open and world.forex_session.clock_minute == paused_time and world.forex_session.quote_index == paused_ticks
	_key(KEY_M)
	var bed_used := _use_furniture("FurnBed")
	await _frames(4)
	hud.open_phone_app("invest")
	var phone_available: bool = _press(hud.phone_screens["invest"], "EUR/USD · Báo giá và nhật ký") and hud.phone_screens["forex"].visible
	var journal: Node = hud.phone_screens["forex"]
	var chart_match := _has_label(journal, "1,0802") and _has_label(journal, "$19,79")
	hud.open_phone_app("news")
	var news: Node = hud.phone_screens["news"]
	var news_match := _has_label(news, "Micro tắt") and _has_label(news, "máy bán nước tầng hai")
	hud.close_phone()
	_expect(started and has_headline and chose_long and submitted and left_desk and phone_rejected
		and paused and bed_used and phone_available and chart_match and news_match and player.cash == starting_wallet,
		"FX-04 PC input, Map pause, 45-minute bed skip, phone quote/news, unchanged wallet")


func _test_street_shift() -> void:
	var previous_cash := player.cash
	hud.open_phone_app("jobs")
	var started := _press(hud.phone_screens["jobs"], "Nhận ca") and world.street_shift.active
	hud.close_phone()
	player.pickup_world_item("broom", "Chổi quét")
	player.set_mouse_locked(true)
	for spot in Shift.SPOTS:
		player.teleport_to(spot + Vector3(0.0, 0.06, 0.55), 0.0)
		await _frames(4)
		_click(true)
		await _frames(38)
		_click(false)
		await _frames(14)
	var finished := world.street_shift.cleaned == Shift.SPOTS.size()
	hud.open_phone_app("jobs")
	var remote_unpaid := hud._jobs_button.disabled and player.cash == previous_cash
	hud.close_phone()
	var paid := _interact_at("street_shift") and player.cash == previous_cash + 12
	var repeated := _interact_at("street_shift") and not world.street_shift.active and player.cash == previous_cash + 12
	_expect(started and finished and remote_unpaid and paid and repeated, "JOB-01 Phone starts the shift, broom clears three spots and Big Al pays $12 once at the desk")


func _test_resume() -> void:
	var session_id := world.forex_session.session_id
	city.queue_free()
	await _frames(2)
	_load_city()
	await _frames(10)
	var resumed := (world.forex_session.session_id == session_id and world.forex_session.quote_index == 2
		and world.forex_session.fills.size() == 2 and world.forex_session.balance == 1979)
	var clock_restored := (player.day_number - 1) * 1440 + floori(player.game_minutes) == world.forex_session.clock_minute
	_expect(resumed and clock_restored, "FX-05B Scene reload restores the same demo, quote, receipt and clock")


func _fixture(name: String) -> Forex:
	var session := Forex.new("user://%s.json" % name)
	session.start(990)
	session.advance_to(995)
	return session


func _load_city() -> void:
	city = City.instantiate()
	root.add_child(city)
	current_scene = city
	world = city.get_node("DistrictAWorld") as DistrictAWorld
	player = city.get_node("RigPlayer") as RigTestPlayer
	hud = city.get_node("GtaHUD") as GtaDistrictHUD


func _use_furniture(id: String) -> bool:
	for entry in world._placed_furniture:
		if entry.id == id:
			return _interact_at(str(entry.interact.id))
	return false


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


func _has_label(container: Node, text: String) -> bool:
	for child in container.find_children("*", "Label", true, false):
		if text in child.text:
			return true
	return false


func _press(container: Node, caption: String) -> bool:
	for child in container.find_children("*", "Button", true, false):
		if child.text == caption and child.visible and not child.disabled:
			child.pressed.emit()
			return true
	return false


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event)


func _click(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	root.push_input(event)


func _frames(count: int) -> void:
	for _frame in count:
		await process_frame


func _expect(ok: bool, description: String) -> void:
	failures += int(not ok)
	print("%s %s" % ["PASS" if ok else "FAIL", description])
