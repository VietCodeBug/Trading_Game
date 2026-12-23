extends RefCounted
## TradeX and shops use the same personal cash. Practice never touches that balance.
const Odds := preload("res://game/city/club_odds.gd")
const Table := Odds.Table
enum Phase { CHOOSE, MOVING, HOLD, RESULT, REVIEW }
const ROUNDS := 5
const TRACK := [0,32,15,19,4,21,2,25,17,34,6,27,13,36,11,30,8,23,10,5,24,16,33,1,20,14,31,9,22,18,29,7,28,12,35,3,26]
const OPTIONS := [6, 3, 3, 1, 3, 4]
const DURATION := [1.35, 1.35, 2.8, 1.8, 2.0, 2.45]

# Session totals survive changing tables and switching to practice.
var wagered := 0
var returned := 0
var cash_play := false
var stake := 0
var payout := 0
var _payer: RigTestPlayer

var rng := RandomNumberGenerator.new()
var records := [0, 0, 0, 0, 0, 0]
var table: int
var phase: Phase
var values: Array[int] = []
var held := [false, false, false]
var retry_used := false
var rerolled := false
var pick := -1
var score := 0
var history: Array[int] = []


func _init() -> void:
	rng.randomize()


func start(index: int, use_cash := false) -> void:
	if _payer != null:
		settle()
	table = index
	cash_play = use_cash
	retry_used = false
	history.clear()
	score = 0
	_next_round()


func _next_round() -> void:
	stake = 0
	payout = 0
	phase = Phase.CHOOSE
	held.fill(false)
	rerolled = false
	pick = -1
	values.clear()
	if table == Table.BINGO and not cash_play:
		_draw_unique(2)


func _draw_unique(count: int) -> void:
	var pool := range(1, 10)
	for v in values:
		pool.erase(v)
	for i in count:
		values.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))


func can_retry() -> bool:
	return not cash_play and phase == Phase.RESULT and table != Table.SLOTS and not retry_used and history.back() == 0


func option_count() -> int:
	match phase:
		Phase.CHOOSE: return OPTIONS[table]
		Phase.HOLD: return 5
		Phase.RESULT: return 2 if can_retry() else 1
	return 0


func cancel_review() -> void:
	if phase == Phase.REVIEW:
		pick = -1
		phase = Phase.CHOOSE


func confirm(player: RigTestPlayer, amount: int) -> bool:
	if phase != Phase.REVIEW or not cash_play or amount not in Odds.STAKES:
		return false
	if not is_instance_valid(player) or player.cash < amount:
		return false
	# Lock the draw before modify_stats emits any signals. Esc settles the same draw.
	_payer = player
	stake = amount
	wagered += amount
	_draw()
	player.modify_stats(0, 0, 0, 0, -stake)
	return true


func choose(index: int) -> void:
	if index < 0 or index >= option_count():
		return
	if phase == Phase.RESULT:
		if index == 0:
			if history.size() == ROUNDS:
				start(table, cash_play)
			else:
				_next_round()
			return
		# Only a miss (zero points) can be replaced. Keep the pick and Bingo preview.
		retry_used = true
		history.pop_back()
		if table == Table.BINGO:
			values.resize(2)
	elif phase == Phase.HOLD:
		if index < 3:
			if held[index] or held.count(true) < 2:
				held[index] = not held[index]
			return
		if index == 4:
			_score()
			return
		rerolled = true
	else:
		pick = index
		if cash_play:
			phase = Phase.REVIEW
			return
	_draw()


func _draw() -> void:
	phase = Phase.MOVING
	match table:
		Table.LUCKY, Table.HIGH_LOW:
			values.clear()
			for i in 3:
				values.append(rng.randi_range(1, 6))
		Table.ROULETTE:
			values.assign([rng.randi_range(0, 36)])
		Table.SLOTS:
			values.resize(3)
			for i in 3:
				if not held[i]:
					values[i] = rng.randi_range(0, 3)
		Table.BINGO:
			_draw_unique(6 if cash_play else 4)
		Table.PRIZE:
			values.assign([rng.randi_range(0, 7)])


func settle() -> void:
	if phase != Phase.MOVING:
		return
	if not cash_play and table == Table.SLOTS and not rerolled and values.count(values[0]) != 3:
		phase = Phase.HOLD
	else:
		_score()


func _score() -> void:
	phase = Phase.RESULT
	var earned := points(table, pick, values)
	if cash_play:
		payout = Odds.gross(table, pick, earned, stake)
		returned += payout
		history.append(payout - stake)
		var player := _payer
		_payer = null
		if payout > 0:
			player.modify_stats(0, 0, 0, 0, payout)
		return
	history.append(earned)
	score += earned
	records[table] = maxi(records[table], score)


# Pocket 0 is green. Odd positions on the European wheel are red.
static func color_index(number: int) -> int:
	return 2 if number == 0 else 1 - TRACK.find(number) % 2


static func points(game: int, choice: int, roll: Array) -> int:
	match game:
		Table.LUCKY:
			return roll.count(choice + 1) * 100
		Table.HIGH_LOW:
			if roll.count(roll[0]) == 3:
				return 600 if choice == 2 else 0
			return 100 if choice == int(roll[0] + roll[1] + roll[2] >= 11) else 0
		Table.ROULETTE:
			return (1000 if choice == 2 else 100) if color_index(roll[0]) == choice else 0
		Table.SLOTS:
			var matches := maxi(roll.count(roll[0]), roll.count(roll[1]))
			return [0, 0, 40, 250][matches]
		Table.BINGO:
			var first := 1 + choice * 3
			return 150 if first in roll and first + 1 in roll and first + 2 in roll else 0
		Table.PRIZE:
			return 200 if roll[0] % 4 == choice else 0
	return 0
