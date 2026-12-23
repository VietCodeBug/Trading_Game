extends SceneTree
## godot --headless --script tests/club_rules_qa.gd
const Game := preload("res://game/city/second_chance.gd")
const Table := Game.Table
const Phase := Game.Phase
var failed := 0
var checks := 0


func _initialize() -> void:
	_dice()
	_wheels()
	_slots()
	_sessions()
	_pay_tables()
	print("CLUB RULES: %d checks, %d failed" % [checks, failed])
	quit(int(failed > 0))


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(message)


func _dice() -> void:
	var hits := [0, 0, 0]
	for a in range(1,7):
		for b in range(1,7):
			for c in range(1,7):
				var roll := [a,b,c]
				var expected := 2 if a == b and b == c else int(a + b + c > 10)
				hits[expected] += 1
				for pick in 3:
					var award := 600 if pick == 2 else 100
					_check(Game.points(Table.HIGH_LOW, pick, roll) == (award if pick == expected else 0), "High/Low")
				for pick in 6:
					var count := int(a == pick+1) + int(b == pick+1) + int(c == pick+1)
					_check(Game.points(Table.LUCKY, pick, roll) == count*100, "Symbol count")
	_check(hits == [105,105,6], "Triples are excluded from both ranges")


func _wheels() -> void:
	var red := [1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36]
	for n in 37:
		_check(Game.TRACK.count(n) == 1, "Each pocket appears once")
		var color := 2 if n == 0 else 0 if n in red else 1
		for i in 3:
			var expected := 1000 if n == 0 else 100
			_check(Game.points(Table.ROULETTE, i, [n]) == (expected if i == color else 0), "Roulette pocket")
	for n in 8:
		for i in 4:
			_check(Game.points(Table.PRIZE, i, [n]) == (200 if i == n%4 else 0), "Wheel sector")


func _slots() -> void:
	var g := Game.new()
	g.rng.seed = 73
	for a in 4:
		for b in 4:
			for c in 4:
				g.start(Table.SLOTS)
				g.choose(0)
				g.values.assign([a,b,c])
				g.settle()
				if a == b and b == c:
					_check(g.score == 250 and g.phase == Phase.RESULT, "Triple automatically banked")
					continue
				_check(g.phase == Phase.HOLD, "Offer one hold")
				g.choose(0)
				g.choose(2)
				g.choose(1)
				_check(g.held == [true,false,true], "Two holds maximum")
				g.choose(3)
				g.settle()
				_check(g.phase == Phase.RESULT and not g.can_retry() and g.values[0] == a and g.values[2] == c,
						"Locked reels survive a single respin")
				g.start(Table.SLOTS)
				g.choose(0)
				g.values.assign([a,b,c])
				g.settle()
				g.choose(4)
				_check(g.score == (40 if a == b or b == c or a == c else 0), "Keep a pair or miss")


func _sessions() -> void:
	var g := Game.new()
	g.rng.seed = 912
	for table in 6:
		g.start(table)
		for turn in Game.ROUNDS:
			var preview := g.values.duplicate()
			var choice := turn % g.option_count()
			g.choose(choice)
			var state := g.rng.state
			g.choose(0)
			_check(g.phase == Phase.MOVING and g.rng.state == state, "No second draw while moving")
			g.settle()
			if g.phase == Phase.HOLD:
				g.choose(4)
			if g.can_retry():
				g.choose(1)
				_check(g.pick == choice and g.history.size() == turn, "Retry replaces one miss")
				g.settle()
				_check(not g.can_retry(), "At most one retry per session")
			if table == Table.BINGO:
				_check(g.values.size() == 6 and g.values.slice(0,2) == preview, "Retain both opening calls")
				for v in g.values:
					_check(v in range(1,10) and g.values.count(v) == 1, "Unique Bingo call")
				var complete := true
				for j in 3:
					complete = complete and (choice*3+j+1 in g.values)
				_check(g.history.back() == (150 if complete else 0), "Bingo row")
			g.settle()
			_check(g.history.size() == turn+1 and g.score == g.history.reduce(func(a,b): return a+b),
					"Each round scored once")
			var total := g.score
			g.choose(0)
			if turn == Game.ROUNDS-1:
				_check(g.score == 0 and g.history.is_empty() and g.records[table] == total and not g.retry_used,
						"Replay resets points but keeps the table record")


# Count all equally likely outcomes independently of the displayed probabilities.
func _pay_tables() -> void:
	var dice := []
	var reels := []
	var pockets := []
	var sectors := []
	var bingo := []
	for a in range(1, 7):
		for b in range(1, 7):
			for c in range(1, 7):
				dice.append([a, b, c])
				if a <= 4 and b <= 4 and c <= 4:
					reels.append([a - 1, b - 1, c - 1])
	for n in 37:
		pockets.append([n])
	for n in 8:
		sectors.append([n])
	for mask in 512:
		var calls := []
		for n in 9:
			if mask & (1 << n):
				calls.append(n + 1)
		if calls.size() == 6:
			bingo.append(calls)
	var outcomes := [dice, dice, pockets, reels, bingo, sectors]
	for table in outcomes.size():
		for pick in Game.OPTIONS[table]:
			var observed := {}
			for roll in outcomes[table]:
				var points := Game.points(table, pick, roll)
				observed[points] = observed.get(points, 0) + 1
			var rates := Game.Odds.schedule(table, pick)
			var label := "Table %d, choice %d" % [table, pick]
			_check(observed.size() == rates.size(), label + " has all payout tiers")
			for points in rates:
				_check(rates[points].x == observed.get(points, 0), label + " outcome count")
			var risk := Game.Odds.risk(table, pick)
			for stake in Game.Odds.STAKES:
				var net := 0
				var wins := 0
				var ties := 0
				var count: int = outcomes[table].size()
				for points in observed:
					var paid := Game.Odds.gross(table, pick, points, stake)
					net += (paid - stake) * observed[points]
					if paid > stake:
						wins += observed[points]
					elif paid == stake:
						ties += observed[points]
				_check(net < 0 and is_equal_approx(-float(net) / (stake * count), risk.edge), label + " expected loss")
				_check(is_equal_approx(risk.win, 100. * wins / count)
						and is_equal_approx(risk.push, 100. * ties / count)
						and is_equal_approx(risk.loss, 100. * (count - wins - ties) / count), label + " odds")
