extends "res://tests/district_a_qa.gd"
## godot --headless --fixed-fps 60 --script tests/tradex_mobile_qa.gd
const Mobile := preload("res://game/ui/tradex_mobile.gd")


func _tap(button: Control) -> void:
	# Deliver real viewport events so an overlapping control cannot silently pass QA.
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = point
		click.pressed = down
		root.push_input(click, true)
	await _frames(3)


func _run() -> void:
	if not _use_isolated_profile():
		quit(2)
		return
	_load_city()
	await _frames(6)
	TranslationServer.set_locale("vi")
	hud.open_phone_app("invest")
	await _frames(5)
	var app: Mobile = hud.tradex
	var original := player.cash
	var fx := world.forex_session.balance
	var start := hud.phone_panel.get_global_rect() as Rect2
	_check("TX01", start.size.x > 330 and start.size.y > 610 and root.get_visible_rect().encloses(start)
			and app.sell.disabled, "Larger portrait phone with selling disabled until shares are owned")
	for row in app.rows:
		_check("TX02", app.get_global_rect().encloses(row.get_global_rect()) and row.is_visible_in_tree(),
				"All symbols visible without scrolling")
	await _tap(app.rows[1])
	var stock: Dictionary = hud._stocks[1]
	_check("TX03", app.selected == 1 and hud._selected_stock_idx == 1 and app.chart.ticks == stock.candles
			and player.cash == original, "Selecting CHIP changes the chart without trading")
	await _tap(app.toolbar[0])
	await _tap(app.toolbar[2])
	await _tap(app.toolbar[4])
	_check("TX04", app.chart.count == 10 and not app.chart.show_ma and app.chart.line_mode,
			"Chart range, moving average and line mode respond to clicks")
	var motion := InputEventMouseMotion.new()
	motion.position = app.chart.global_position + Vector2(12, 35)
	root.push_input(motion, true)
	_check("TX04H", app.chart.index == 0, "Hover reads the first visible quote")
	var price := roundi(float(stock.price))
	await _tap(app.buy)
	_check("TX05", stock.shares == 1 and hud._stocks[0].shares == 0 and player.cash == original-price
			and app.holding.is_visible_in_tree() and not app.sell.disabled, "One buy targets the active stock and exposes exit controls")
	app.stop.text = "1"
	app.target.text = "999"
	await _tap(app.toolbar[5])
	var expanded := hud.phone_panel.get_global_rect() as Rect2
	_check("TX06", app.wide and expanded.size.x > expanded.size.y and root.get_visible_rect().encloses(expanded)
			and app.chart.size.y > 300 and not app.chart.get_global_rect().intersects(app.deck.get_global_rect())
			and app.stop.text == "1", "Landscape retains fields and separates ticket and chart")
	await _tap(app.rows[2])
	_check("TX07", app.selected == 2 and not app.stop.visible and app.sell.disabled, "Draft cannot leak into another symbol")
	await _tap(app.rows[1])
	player.advance_time(1)
	hud._tick_tradex_market()
	_check("TX08", app.stop.text == "1" and app.target.text == "999" and not stock.has("stop"),
			"Draft survives selection and ticks without arming a sell")
	await _tap(app.save)
	_check("TX09", stock.get("stop") == 1 and stock.get("target") == 999
			and app.chart.stop == 1 and app.chart.target == 999, "Only Save arms the two levels")
	await _tap(app.toolbar[1])
	await _tap(app.toolbar[3])
	await _tap(app.toolbar[2])
	_check("TX10", not app.chart.line_mode and app.chart.show_ma and app.chart.count == 20,
			"Back to 20 candles with MA5")
	var sum := 0.
	for i in range(1,6):
		sum += stock.candles[-i].c
	_check("TX11", is_equal_approx(app.chart.average(stock.candles.size()-1), sum/5.), "MA5 uses the last five closes")
	await _tap(app.header.forex)
	_check("TX12", hud.phone_screens.forex.is_visible_in_tree() and not app.is_visible_in_tree()
			and hud.phone_panel.get_global_rect() == start and world.forex_session.balance == fx,
			"Demo journal stays read-only and uses portrait")
	await _tap(hud._nav_buttons[0])
	_check("TX13", app.is_visible_in_tree() and hud.phone_panel.get_global_rect() == expanded
			and hud._selected_stock_idx == 1, "Back restores the selected stock and orientation")
	var exit_price := roundi(float(stock.price))
	await _tap(app.sell)
	_check("TX14", stock.shares == 0 and player.cash == original-price+exit_price
			and not stock.has("stop") and not app.stop.visible, "Sell closes the one selected share")
	await _tap(app.toolbar[5])
	await _tap(app.market_tab)
	TranslationServer.set_locale("en")
	await _frames(2)
	_check("TX15", app.buy.text == "Buy 1" and app.market_tab.text == "Markets" and not app.wide,
			"English controls in portrait")
	player.modify_stats(0,0,0,0,-player.cash)
	await _tap(app.buy)
	_check("TX16", app.buy.disabled and stock.shares == 0 and player.cash == 0,
			"Insufficient cash disables the order and does not create shares")
	await _tap(app.header.forex)
	world.forex_session.start(990)
	world.forex_session.advance_to(1025)
	var journal: Node = hud.phone_screens.forex
	_check("TX16E", _journal_contains(journal, "Correction") and _journal_contains(journal, "SESSION JOURNAL"),
			"Phone journal follows English without changing the quote history")
	TranslationServer.set_locale("vi")
	await _frames(2)
	_check("TX16V", _journal_contains(journal, "Đính chính") and _journal_contains(journal, "NHẬT KÝ PHIÊN"),
			"Switching language refreshes an already open journal")
	await _tap(hud._nav_buttons[1])
	_check("TX17", hud.phone_screens.home.is_visible_in_tree() and hud.phone_panel.size == Vector2(330,610)
			and hud._wallpaper.visible and not hud._trade_dim.visible, "Home restores standard phone, wallpaper and HUD")
	hud.close_phone()
	print("TRADEX MOBILE QA: %d passed, %d failed" % [passed,failed])
	await preload("res://tests/city_qa_cleanup.gd").release(city)
	quit(int(failed != 0))


func _journal_contains(panel: Node, needle: String) -> bool:
	for label in panel.find_children("*", "Label", true, false):
		if needle in label.text:
			return true
	return false
