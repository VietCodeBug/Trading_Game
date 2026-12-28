extends "res://tests/district_a_qa.gd"
## godot --headless --fixed-fps 60 --script tests/spot_market_qa.gd
const Market := preload("res://game/trading/spot_market.gd")
const Flash := preload("res://game/ui/market_flash.gd")


func _run() -> void:
	if not _use_isolated_profile():
		quit(2)
		return
	_test_quotes()
	_test_events()
	_test_local_feed()
	_load_city()
	await _frames(6)
	TranslationServer.set_locale("vi")
	await _test_shift()
	_test_ticket()
	_test_story()
	await _test_related_story()
	await _test_copy()
	print("SPOT MARKET QA: %d passed, %d failed" % [passed, failed])
	await preload("res://tests/city_qa_cleanup.gd").release(city)
	quit(int(failed > 0))


func _test_quotes() -> void:
	var fast := Market.new(990, 22)
	var slow := Market.new(990, 22)
	for i in range(991, 1061):
		slow.advance_to(i)
	fast.advance_to(1060)
	_check("OIL01", slow.instruments == fast.instruments and slow.headlines == fast.headlines,
			"Skipping time processes the same bars, releases and reactions as walking")
	var oil := slow.instruments[0]
	oil.day_open = 9999.
	oil.shares = 15
	slow.advance_to(1200)
	fast.advance_to(1200)
	_check("OIL02", oil.candles == fast.instruments[0].candles,
			"Day reference and player inventory have no influence on quotes")
	slow.advance_to(1439)
	var last: float = oil.price
	slow.advance_to(1440)
	_check("OIL03", oil.day_open == last and oil.candles.back().o == last
			and is_equal_approx(Market.change_pct(oil), (oil.price / last - 1.) * 100.),
			"Midnight changes the daily comparison without resetting the price")
	var valid := true
	for asset in slow.instruments:
		valid = valid and asset.candles.size() == Market.HISTORY
		var prev: Dictionary = asset.candles.front()
		for bar in asset.candles.slice(1):
			valid = valid and bar.at == prev.at + 1 and bar.o == prev.c and bar.l > 0. \
					and bar.l <= minf(bar.o, bar.c) and bar.h >= maxf(bar.o, bar.c) and is_finite(bar.h)
			prev = bar
	_check("OIL04", valid, "All OHLC series bounded, contiguous and positive")


func _test_events() -> void:
	var control := Market.new(920, 22)
	var news := Market.new(920, 22)
	_check("OIL05", news.schedule(922,"BUTIN") and not news.schedule(922,"BUTIN")
			and not news.schedule(921,"UNKNOWN") and not news.schedule(920,"DELAY"),
			"A repeated callback, an unknown story and a past story are rejected")
	news.advance_to(921)
	_check("OIL06", news.headlines[0].at < 920, "Scheduled headlines remain private until release")
	var reaction := 922 + Market.REACTION_LAG
	news.advance_to(reaction - 1)
	control.advance_to(reaction - 1)
	_check("OIL07", news.headlines[0].id == "BUTIN" and news.price_of("OIL") == control.price_of("OIL")
			and news.price_of("DOCK") == control.price_of("DOCK") and news.instruments[0].pressure == control.instruments[0].pressure,
			"Release precedes impact and the ordinary quote noise continues")
	control.advance_to(reaction)
	news.advance_to(reaction)
	_check("OIL08", news.instruments[0].pressure > control.instruments[0].pressure
			and news.instruments[3].pressure < control.instruments[3].pressure
			and news.instruments[1] == control.instruments[1], "Supply fear pushes OIL and DOCK oppositely and leaves CHIP alone")
	var a := Market.new(990, 22)
	var b := Market.new(990, 13)
	a.advance_to(1060)
	b.advance_to(1060)
	_check("OIL09", a.headlines[1].id == "BUTIN" and b.headlines[1].id == "BUTIN" and a.headlines[1].at != b.headlines[1].at
			and a.headlines[0].id == "CHAIR" and b.headlines[0].id == "MAINTENANCE",
			"Different release times and both flow outcomes for the same initial rumour")
	a.schedule(1061, "RUMB_HEADLINE")
	a.schedule(1061, "RESERVE_LOW")
	a.advance_to(1061)
	_check("OIL10", a.instruments[0].candles.back().news.size() == 2
			and a.headlines[0].at == a.headlines[1].at, "Overlapping stories keep both markers and archive entries")


func _test_local_feed() -> void:
	# Exercise the same story with and without supporting evidence. Nothing
	# about the player's holdings or actions enters the source draw.
	var solid := 0
	var tips := 0
	var valid := true
	for run_seed in 64:
		for story in ["SHELF","SHELF_TIP"]:
			var sim := Market.new(0,run_seed)
			sim.schedule(1,story)
			sim.advance_to(12)
			valid = valid and sim.headlines.size() == 1 and sim.headlines[0].id == story
			sim.advance_to(25)
			var check: Dictionary = sim.headlines[0]
			valid = valid and sim.headlines.size() == 2 and check.at >= 13 and check.at <= 24 and check.id in ["SHELF_OK","SHELF_NO"]
			if check.id == "SHELF_OK":
				if story == "SHELF":
					solid += 1
				else:
					tips += 1
	_check("WIRE01", valid and solid > tips and tips > 0 and solid < 64, "Confirmation after 12-23 minutes, stronger source %d/64 vs tip %d/64" % [solid,tips])
	var live := Market.new(0,102)
	var skipped := Market.new(0,102)
	var seen := {}
	for window in Market.LOCAL_WINDOWS:
		live.advance_to(window+16)
		for event in live.headlines:
			var topic := str(event.id).trim_suffix("_TIP")
			if event.at > window and Market.LOCAL.has(topic):
				seen[topic] = true
	skipped.advance_to(live.minute)
	_check("WIRE02", seen.size() == Market.LOCAL.size() and skipped.headlines == live.headlines and skipped.instruments == live.instruments, "All eight local themes, identical results when skipping time")


func _test_shift() -> void:
	world.street_shift.accept(player)
	player.pickup_world_item("broom", "Chổi quét")
	player.teleport_to(world.street_shift.SPOTS[0] + Vector3(0, .06, .55), 0.)
	player.set_mouse_locked(true)
	await _frames(5)
	player.game_minutes = 1003.
	hud._init_tradex_stocks(22)
	player.advance_time(1)
	hud._tick_tradex_market()
	var flash: Flash = hud.market_flash
	_check("OIL11", flash.is_visible_in_tree() and flash.story.id == "BUTIN" and not flash.reacted
			and not player.phone_app_open and flash.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"Breaking news while carrying the broom takes neither focus nor controls")
	_click()
	await _frames(42)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	root.push_input(release)
	_check("OIL12", world.street_shift.cleaned == 1 and hud.lbl_toast.text.contains("1/3")
			and flash.is_visible_in_tree() and not flash.reacted, "Sweeping progress and the flash coexist")
	player.advance_time(Market.REACTION_LAG)
	hud._tick_tradex_market()
	var price: float = hud.market.price_of("OIL")
	var pct := (price / float(flash.story.price) - 1.) * 100.
	_check("OIL13", flash.reacted and flash._quote.text.contains("%.2f" % price)
			and flash._delta.text.contains("%+.2f%%" % pct), "The flash measures the actual price move since publication")


func _test_ticket() -> void:
	var before := player.cash
	var demo := world.forex_session.balance
	hud.open_phone_app("invest")
	var app = hud.tradex
	var oil: Dictionary = hud.market.instruments[0]
	var paid := roundi(oil.price)
	app.buy.pressed.emit()
	_check("OIL14", oil.shares == 1 and player.cash == before-paid and world.forex_session.balance == demo
			and app.wire.text.contains("Butin"), "One barrel uses the personal wallet, not demo funds")
	app.stop.text = "55"
	app.target.text = ""
	app.save.pressed.emit()
	app.wire.pressed.emit()
	_check("OIL15", hud.phone_screens.news.visible and hud._market_news.get_child_count() == hud.market.headlines.size()+2,
			"TradeX opens the released stories on MarginNews")
	hud.close_phone()
	player.advance_time(45)
	hud._tick_tradex_market()
	hud._tick_tradex_market()
	_check("OIL16", oil.shares == 0 and not oil.has("stop") and player.cash == before-paid+55
			and world.forex_session.balance == demo, "Skip fills the first stop at $55 exactly once")
	_check("OIL17", hud.market.headlines[0].id == "CHAIR" and not hud.market_flash.visible,
			"Missed follow-up stays in the archive with no stale popup")


func _test_story() -> void:
	world.forex_session.start(hud.market.minute)
	hud._schedule_market_story()
	player.advance_time(35)
	world.forex_session.advance_to(hud._market_minute())
	hud._tick_tradex_market()
	var ids := []
	for event in hud.market.headlines:
		if event.id.begins_with("RUMB_"):
			ids.append(event.id)
	_check("OIL18", ids == ["RUMB_CANTEEN_SIGNED","RUMB_HEADLINE"],
			"Room 101 story feeds both releases to the market without duplicates")


func _test_related_story() -> void:
	player.game_minutes = 1022.
	hud._init_tradex_stocks(22)
	hud.open_phone_app("invest")
	hud.tradex.rows[1].pressed.emit()
	hud.tradex.wire.pressed.emit()
	await _frames(5)
	var visible := false
	for card in hud._market_news.get_children():
		if card.get_meta("story", "") == "CANCEL":
			visible = hud._news_scroll.get_global_rect().encloses(card.get_global_rect())
	_check("OIL20", visible, "Ticker opens the selected CHIP story below newer oil headlines")
	hud.close_phone()


func _test_copy() -> void:
	var flash: Flash = hud.market_flash
	for locale in ["vi","en"]:
		TranslationServer.set_locale(locale)
		var missing := []
		for id in Market.IMPACT:
			flash.announce({"id":id, "at":990, "sym":"OIL", "price":78.})
			await _frames(1)
			if tr("TX_DETAIL_"+id) == "TX_DETAIL_"+id or tr("TX_"+id) == "TX_"+id \
					or flash._headline.text.begins_with("TX_") or flash._headline.get_line_count() > 2 or not flash._icon.texture:
				missing.append(id)
		_check("OIL19-"+locale, missing.is_empty(), "Sticker, two-line flash and detail for every release. Issues %s" % [missing])
