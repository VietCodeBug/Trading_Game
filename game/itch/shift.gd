extends RefCounted
## One batch on a running conveyor. All times are absolute campaign minutes.
const COUNT := 8
const RATE := 3
const INTERVAL := 4.0
const TRAVEL := 7.0
const RESTOCK := 60.0
enum Phase { OFFER, WORK, RESULT }
enum Outcome { CORRECT, WRONG, LATE, LEFT }

var phase := Phase.OFFER
var start := 0.0
var lanes: Array[int] = []
var results: Array[int] = []
var hits := 0
var in_flight := false
var paid := false
var done: int:
	get: return results.size()
var wages: int:
	get: return hits * RATE


func begin(now: float) -> void:
	if phase != Phase.OFFER:
		return
	phase = Phase.WORK
	start = now
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# Shuffle full sets of destinations. Every route gets parcels.
	while lanes.size() < COUNT:
		var bag := [0, 1, 2]
		while not bag.is_empty() and lanes.size() < COUNT:
			lanes.append(bag.pop_at(rng.randi_range(0,bag.size()-1)))


func age(now: float) -> float:
	return now - start - done * INTERVAL


func advance(now: float) -> void:
	while phase == Phase.WORK and not in_flight and age(now) >= TRAVEL:
		_record(Outcome.LATE)


func launch(now: float) -> bool:
	advance(now)
	if phase != Phase.WORK or in_flight or age(now) < 0:
		return false
	in_flight = true
	return true


func land(lane: int) -> void:
	if not in_flight or phase != Phase.WORK:
		return
	in_flight = false
	_record(Outcome.CORRECT if lane == lanes[done] else Outcome.WRONG)


func finish_early() -> void:
	if in_flight:
		return
	while phase == Phase.WORK:
		_record(Outcome.LEFT)


func _record(outcome: Outcome) -> void:
	results.append(outcome)
	if outcome == Outcome.CORRECT:
		hits += 1
	if done == COUNT:
		phase = Phase.RESULT


func settle(player: RigTestPlayer) -> void:
	if phase != Phase.RESULT or paid:
		return
	paid = true
	if wages > 0:
		player.modify_stats(0, 0, 0, 0, wages)
