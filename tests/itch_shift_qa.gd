extends "res://tests/district_a_qa.gd"

const Shift := preload("res://game/itch/shift.gd")

func tap(point: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
		await _frames(2)


func _test_belt() -> void:
	var perfect := Shift.new()
	perfect.begin(1439)
	for i in Shift.COUNT:
		var t := 1439 + Shift.INTERVAL * i
		if perfect.launch(t):
			perfect.land(perfect.lanes[i])
			perfect.land(perfect.lanes[i])
	_check("POST01", perfect.wages == 24 and perfect.done == 8 and not perfect.launch(1500), "Perfect batch across midnight, duplicate land ignored")
	var mixed := Shift.new()
	mixed.begin(0)
	mixed.launch(6.99)
	mixed.advance(7)
	mixed.land(mixed.lanes[0])
	mixed.launch(8)
	mixed.land(-1)
	mixed.advance(15)
	mixed.finish_early()
	_check("POST02", mixed.wages == 3 and mixed.results.count(Shift.Outcome.WRONG) == 1 and mixed.results.count(Shift.Outcome.LATE) == 1 and mixed.results.count(Shift.Outcome.LEFT) == 5, "Release before cutoff counts. Wrong, expired and unworked are separate")


func _run() -> void:
	if not _use_isolated_profile():
		quit(2)
		return
	_test_belt()
	_load_city()
	await _frames(6)
	TranslationServer.set_locale("vi")
	player.game_minutes = 1002.0
	hud._init_tradex_stocks(22)
	var before := player.cash
	var fx := world.forex_session.balance
	_check("POST03", _interact_at("shipping_station") and not paused and hud.post_counter != null and player.cash == before, "E opens a live desk without advancing wages")
	var app = hud.post_counter
	await tap(Vector2(275,667))
	_check("POST04", app.run.phase == Shift.Phase.WORK and not hud.phone_panel.visible, "Click accepts shift")
	await tap(Vector2(340+300*app.run.lanes[0],305))
	await _frames(125)
	_check("POST05", app.run.hits == 1 and app.latest.get("id") == "BUTIN" and not app.browsing and player.cash == before, "Market event without input or instant payout")
	_key(KEY_N)
	await _frames(4)
	_check("POST06", hud.phone_screens.news.is_visible_in_tree() and hud._market_news.get_child(2).get_meta("story") == "BUTIN", "N opens the same story in MarginNews")
	_key(KEY_ESCAPE)
	_key(KEY_P)
	await _frames(4)
	var oil: Dictionary = hud._stocks[0]
	var cost := roundi(oil.price)
	hud.tradex.buy.pressed.emit()
	_check("POST07", hud.tradex.is_visible_in_tree() and oil.shares == 1 and player.cash == before-cost, "P opens the real ticket and debits wallet")
	player.advance_time(10)
	await _frames(4)
	_check("POST08", app.run.done == 2 and app.run.results[1] == Shift.Outcome.LATE and oil.price != app.latest.price, "Phone time costs a parcel and changes the quote")
	hud._nav_buttons[2].pressed.emit()
	await _frames(3)
	_check("POST09", not app.browsing and not hud.phone_panel.visible and player.phone_app_open, "Stowing the phone returns to desk")
	await tap(Vector2(340+300*app.run.lanes[2],305))
	_key(KEY_P)
	await _frames(60)
	player.advance_time(35)
	await _frames(4)
	app.run.settle(player)
	_check("POST10", app.run.paid and app.browsing and hud.tradex.is_visible_in_tree() and player.cash == before-cost+6 and fx == world.forex_session.balance, "In-flight shot counts. Pay exactly once, keep ticket open, no demo money")
	_key(KEY_P)
	_key(KEY_ESCAPE)
	_key(KEY_E)
	_check("POST11", not player.phone_app_open and hud.post_counter == null and player.cash == before-cost+6, "Receipt closes and cannot farm a second batch")
	player.advance_time(20)
	_check("POST12", _interact_at("shipping_station") and hud.post_counter != null, "Restock after an hour")
	var next = hud.post_counter
	var baseline := player.cash
	await tap(Vector2(275,667))
	await tap(Vector2(340 + 300 * next.run.lanes[0],305))
	await _frames(60)
	await tap(Vector2(1000,75))
	_check("POST13", next.run.paid and next.run.hits == 1 and player.cash == baseline+3 and next.run.results.count(Shift.Outcome.LEFT) == 7, "Stopping early pays actual work without trading")
	_key(KEY_ESCAPE)
	print("POST QA: %d passed, %d failed" % [passed,failed])
	await preload("res://tests/city_qa_cleanup.gd").release(city)
	quit(int(failed > 0))
