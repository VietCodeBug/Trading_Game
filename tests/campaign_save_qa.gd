extends "res://tests/district_a_qa.gd"
## godot --headless --fixed-fps 60 --script tests/campaign_save_qa.gd
const Store := preload("res://game/save/campaign_store.gd")
const Market := preload("res://game/trading/spot_market.gd")
const Cleanup := preload("res://tests/city_qa_cleanup.gd")


func _run() -> void:
	if not _use_isolated_profile():
		quit(2)
		return
	var legacy := FileAccess.open("user://room101_layout.json",FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"theme":{"wall":"mint","floor":"tile_white"},"furniture":[]}))
	legacy.close()
	_load_city()
	await _frames(6)
	_check("SAVE00", world.room101_wall_theme == "mint" and world.room_layout().furniture.is_empty(), "Use existing room on the first launch")
	player.day_number = 2
	player.game_minutes = 990
	hud._init_tradex_stocks(22)
	world.set_weather("rain")
	world.fridge.initialize(world.fridge_now())
	world.fridge.remove(0,world.fridge_now())
	world.street_shift.accept(player)
	world._pickup_world_item_by_uid(world._world_items[0].uid,player)
	world.street_shift.sweep_at(world.street_shift.SPOTS[1],player)
	world.order_online_item("furniture","FurnPlantPot",20,"Cây")
	world.forex_session.start(hud._market_minute())
	player.advance_time(5)
	await _frames(3)
	world.forex_session.open_position(1,10806)
	hud._trade_stock(0,true)
	var oil: Dictionary = hud._stocks[0]
	oil.stop = 1
	oil.target = 9999
	hud.market.schedule(hud.market.minute+1,"DELAY")
	player.advance_time(1)
	await _frames(4)
	var balance := player.cash
	var minute := player.game_minutes
	var items := world._world_items.size()
	var pos := player.global_position
	var fridge := world.fridge.items.duplicate(true)
	var cash_fx := world.forex_session.balance
	var tape: Dictionary = hud.market.snapshot().duplicate(true)
	_key(KEY_F5)
	var saved: Dictionary = city.saves.read(Store.MANUAL)
	_check("SAVE01", not saved.is_empty() and city.saves.sequence == 1, "F5 saves a populated city")
	if saved.is_empty():
		quit(1)
		return
	_test_files(saved)
	# Move beyond the manual checkpoint, then explicitly load it.
	player.cash = 9
	world.fridge.remove(0,world.fridge_now())
	world.set_room101_theme("cream","wood_warm")
	city.elapsed = 61
	await _frames(3)
	_check("SAVE02", city.saves.read(Store.AUTO).player.cash == 9 and city.saves.read(Store.MANUAL).player.cash == balance, "Auto and manual slots independent")
	_key(KEY_F9)
	await _frames(3)
	_check("SAVE03", city.confirmation.visible and player.cash == 9, "F9 requests confirmation before replacing state")
	_key(KEY_ESCAPE)
	await _frames(2)
	_check("SAVE03b", not paused and player.cash == 9, "Cancel resumes the same game")
	_key(KEY_F9)
	await _frames(3)
	var manual: Button = city.confirmation.find_child("manual",true,false)
	manual.pressed.emit()
	await scene_changed
	city = current_scene
	world = city.get_node("DistrictAWorld")
	player = city.get_node("RigPlayer")
	hud = city.get_node("GtaHUD")
	_check("SAVE04", player.day_number == 2 and absf(player.game_minutes-minute) < .1 and player.cash == balance and player.global_position.distance_to(pos)<.1, "Day, clock, wallet and location restored together")
	_check("SAVE05", world.weather_mode == "rain" and world.room101_wall_theme == "mint" and world.fridge.items == fridge, "Weather, room and food expiry restored")
	_check("SAVE06", player.carried_item_id == "broom" and world._world_items.size() == items and world._world_items.filter(func(item): return item.meta.get("post_pickup",false)).size() == 1 and world.street_shift.cleaned == 1 and world.street_shift.spots[1] == null, "Pending delivery and partially cleaned street, no duplicate broom")
	_check("SAVE07", hud._stocks[0].stop == 1 and hud._stocks[0].target == 9999 and hud._stocks[0].shares == 1 and hud.market.snapshot() == tape, "Exact quote, inventory, stops, news and RNG state")
	var control := Market.new(0)
	control.restore(tape)
	control.advance_to(control.minute+40)
	_check("SAVE08", world.forex_session.balance == cash_fx and world.forex_session.fills.size() == 1, "Open demo ticket restored")
	player.advance_time(40)
	await _frames(4)
	_check("SAVE09", hud.market.snapshot() == control.snapshot(), "Pending impulses and next 40 minutes match uninterrupted play")
	_check("SAVE10", world.forex_session.fills.size() == 2 and world.forex_session.position.is_empty() and world.forex_session.balance == 1979, "One stop after reload, no duplicate fee")
	await _test_batch()
	await _test_interior()
	await _test_time_preset()
	print("CAMPAIGN QA: %d passed, %d failed" % [passed,failed])
	await Cleanup.release(city)
	quit(int(failed > 0))


func _test_files(data: Dictionary) -> void:
	var folder := "user://qa-files"
	var store := Store.new(folder)
	var first := data.duplicate(true)
	first.player.cash = 81
	store.write(Store.MANUAL,first)
	store.write(Store.MANUAL,data)
	var broken := data.duplicate(true)
	broken.player.cash = -1
	_check("FILE01", store.write(Store.MANUAL,broken) != OK and store.sequence == 2, "Invalid cash rejected before replacing either file")
	var f := FileAccess.open(folder+"/manual-1.sav",FileAccess.WRITE)
	f.store_string("truncated")
	f.close()
	var recovered := Store.new(folder)
	_check("FILE02", recovered.damaged and recovered.read().player.cash == 81, "Corrupt latest falls back to previous generation")
	var older := FileAccess.open(folder+"/manual-0.sav",FileAccess.WRITE)
	older.store_string("also truncated")
	older.close()
	var blocked := Store.new(folder)
	_check("FILE03", blocked.blocked and blocked.write(Store.AUTO,data) != OK, "Unrecoverable profile blocks automatic overwrite")


func _test_batch() -> void:
	var before := player.cash
	_interact_at("shipping_station")
	var desk = hud.post_counter
	desk.begin()
	desk.run.launch(desk.now())
	desk.run.land(desk.run.lanes[0])
	_key(KEY_F5)
	await Cleanup.release(city)
	_load_city()
	await _frames(4)
	desk = hud.post_counter
	_check("SAVE11", desk != null and desk.run.hits == 1 and player.cash == before, "Cold scene resumes unpaid batch")
	if desk:
		desk.leave()
		desk.leave()
		_check("SAVE12", player.cash == before+3, "One credit when finishing the restored batch")
		city.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		await Cleanup.release(city)
		_load_city()
		_check("SAVE13", player.cash == before+3 and not hud.post_counter and hud.post_restock > hud._market_minute(), "Close and reopen preserves settled batch and cooldown")


func _test_interior() -> void:
	world.enter_shop_interior("coffee",player,true)
	player.cash = 77
	world.district_b.games.wagered = 25
	_key(KEY_F5)
	player.cash = 57
	city.elapsed = 61
	await _frames(3)
	_key(KEY_F9)
	await _frames(3)
	var auto_button: Button = city.confirmation.find_child("auto",true,false)
	auto_button.pressed.emit()
	await scene_changed
	city = current_scene
	world = city.get_node("DistrictAWorld")
	player = city.get_node("RigPlayer")
	hud = city.get_node("GtaHUD")
	_check("SAVE14", world.active_interior_id == "coffee" and player.global_position.y < -35 and world._shop_interiors.coffee.root.visible, "Restore the indoor map as well as position")
	_check("SAVE15", player.cash == 57 and world.district_b.games.wagered == 25 and city.saves.read(Store.MANUAL).player.cash == 77, "Picking auto leaves manual untouched and restores casino totals")


func _test_time_preset() -> void:
	var market_before: Dictionary = hud.market.snapshot().duplicate(true)
	var fx_before: Dictionary = world.forex_session.snapshot().duplicate(true)
	hud._apply_weather_preset("clear","morning")
	_key(KEY_F5)
	await Cleanup.release(city)
	_load_city()
	await _frames(4)
	_check("SAVE16", floori(player.game_minutes) == 480 and hud.market.snapshot() == market_before and world.forex_session.snapshot() == fx_before, "Morning preset persists without replaying market news or fees")
