extends "res://tests/district_a_qa.gd"
## godot --headless --fixed-fps 60 --script tests/club_cash_qa.gd

const Game := preload("res://game/city/second_chance.gd")
const Miu := preload("res://game/ui/club_mascot.gd")


func _run() -> void:
	if not _use_isolated_profile():
		quit(2)
		return
	_load_city()
	await _frames(5)
	player.game_minutes = 1200
	world.enter_shop_interior("second_chance", player, true)
	await _frames(5)
	var game := world.district_b.games
	var demo := world.forex_session.balance
	var original := player.cash
	game.rng.seed = 12345
	TranslationServer.set_locale("vi")
	for table in Game.OPTIONS.size():
		if table == Game.Table.SLOTS:
			TranslationServer.set_locale("en")
		await _round(game, table)
		_check("C01", game.wagered == 10 * (table + 1) and player.cash == original + game.returned - game.wagered,
				"All tables share one session total and one cash balance")
	_check("C02", player.cash == original - 20, "Seeded path loses $20 over six tables")
	_test_invest(game, original)
	await _test_early_exit(game)
	_test_five_rounds(game)
	await _test_shortfall(game)
	_check("C03", world.forex_session.balance == demo, "EUR/USD practice balance stays separate")
	print("CLUB CASH QA: %d passed, %d failed" % [passed, failed])
	await preload("res://tests/city_qa_cleanup.gd").release(city)
	quit(int(failed > 0))


func _round(game: Game, table: int) -> void:
	var before := player.cash
	var state := game.rng.state
	_interact_at("bay:" + str(table))
	await _frames(3)
	_key(KEY_1)
	_key(KEY_ENTER)
	_check("C04", game.phase == Game.Phase.REVIEW and player.cash == before and game.values.is_empty()
			and game.rng.state == state, "Preview draws nothing and cannot debit immediately")
	_key(KEY_4)
	_check("C05", game.phase == Game.Phase.CHOOSE and player.cash == before, "Change pick without cost")
	_key(KEY_1)
	_key(KEY_2)
	await _frames(24)
	_check("C06", not game.confirm(player, -5) and not game.confirm(player, 7)
			and hud.club_panel.confirm_button.text.contains("$10")
			and hud.club_panel.rule.text.contains("%.2f" % Game.Odds.risk(table, 0).win),
			"Offer an allowed stake and show the odds for the selected pick")
	_key(KEY_ENTER)
	state = game.rng.state
	_key(KEY_ENTER)
	_key(KEY_B)
	_key(KEY_1)
	_check("C07", player.cash == before - 10 and game.phase == Game.Phase.MOVING and game.cash_play
			and game.rng.state == state and not game.confirm(player, 10), "A single draw and debit while moving")
	var paid := Game.Odds.gross(table, 0, Game.points(table, 0, game.values), 10)
	await _frames(180)
	_check("C08", game.phase == Game.Phase.RESULT and not game.can_retry() and game.history == [paid - 10]
			and player.cash == before - 10 + paid and hud.club_panel.score.text == "$%d" % player.cash,
			"Settle once, no hold or retry at table %d" % table)
	if table == Game.Table.LUCKY:
		_check("C09", hud.club_panel.rule.text.contains("1 tô phở"), "Loss uses the price of Rita's pho")
	game.settle()
	_key(KEY_ESCAPE)
	_check("C10", player.cash == before - 10 + paid and not player.dialogue_open, "No double payment on exit")


func _test_invest(game: Game, original: int) -> void:
	var before := player.cash
	var stock: Dictionary = hud._stocks[0]
	hud.open_phone_app("invest")
	_check("C11", hud.lbl_tradex_cash.text.contains("$%d" % before), "TradeX shows the same remaining cash")
	stock.price = float(original)
	hud._trade_stock(0, true)
	_check("C12", stock.shares == 0 and player.cash == before, "A loss can make a share unaffordable")
	stock.price = 115.0
	hud._trade_stock(0, true)
	_check("C13", stock.shares == 1 and player.cash == before - 115
			and hud.lbl_tradex_cash.text.contains("$%d" % player.cash), "Buying a share uses the remaining cash")
	hud.close_phone()
	_interact_at("bay:0")
	_check("C14", hud.club_panel.score.text == "$%d" % player.cash and game.returned - game.wagered == -20,
			"Buying stock changes the available balance but not casino results")
	_key(KEY_ESCAPE)


func _test_early_exit(game: Game) -> void:
	var before := player.cash
	_interact_at("bay:2")
	_key(KEY_3)
	_key(KEY_ESCAPE)
	_check("C15", player.cash == before, "Leaving during review costs nothing")
	# On Godot 4.7 these seeds give a pair, a miss, then a triple.
	# Exercise Esc during the two nonzero outcomes and inspect the pair in the HUD.
	for sample in [[0, 0], [3, -20], [5, 100]]:
		_interact_at("bay:3")
		game.rng.seed = sample[0]
		_key(KEY_1)
		_key(KEY_3)
		await _frames(24)
		_key(KEY_ENTER)
		var net: int = sample[1]
		if net == 0:
			await _frames(120)
			_check("C16", hud.club_panel.miu.mood == Miu.Mood.WATCH, "No celebration on break-even")
		_key(KEY_ESCAPE)
		game.settle()
		before += net
		_check("C17", game.history == [net] and player.cash == before, "Esc settles the locked result")
	_check("C18", hud._stocks[0].shares == 1, "Casino never liquidates holdings")


func _test_five_rounds(game: Game) -> void:
	var before := player.cash
	var previous_bets := game.wagered
	var previous_returns := game.returned
	var receipts := 0
	game.start(Game.Table.BINGO, true)
	for turn in Game.ROUNDS:
		game.choose(turn % 3)
		_check("C21", game.values.is_empty() and game.confirm(player, 5), "No paid Bingo preview on any round")
		game.settle()
		receipts += game.payout
		_check("C22", game.history.size() == turn + 1 and player.cash == before + receipts - 5 * (turn + 1),
				"Bingo history follows the cash transactions")
		game.choose(0)
	_check("C23", game.cash_play and game.phase == Game.Phase.CHOOSE and game.history.is_empty()
			and game.wagered == previous_bets + 5 * Game.ROUNDS and game.returned == previous_returns + receipts,
			"A new five-round set keeps the casino totals without automatically betting")


func _test_shortfall(game: Game) -> void:
	var wagered := game.wagered
	var paid := game.returned
	player.cash = 5
	_interact_at("bay:4")
	_key(KEY_2)
	await _frames(24)
	player.modify_stats(0, 0, 0, 0, -1)
	_key(KEY_ENTER)
	await _frames(2)
	_check("C19", game.phase == Game.Phase.REVIEW and player.cash == 4 and game.values.is_empty()
			and hud.club_panel.confirm_button.disabled, "Recheck funds at confirmation, no credit")
	_key(KEY_B)
	_key(KEY_1)
	await _frames(130)
	_check("C20", not game.cash_play and game.phase == Game.Phase.RESULT and player.cash == 4
			and game.wagered == wagered and game.returned == paid, "Practice remains available without funds")
	_key(KEY_ESCAPE)
