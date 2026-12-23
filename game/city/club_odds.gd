extends RefCounted
## Fixed pay tables. Each score maps to (number of outcomes, gross return per $5).
## Gross includes the stake. A pair of slot symbols returns exactly the stake.
enum Table { LUCKY, HIGH_LOW, ROULETTE, SLOTS, BINGO, PRIZE }
const UNIT := 5
const STAKES := [UNIT, 10, 20]
const LUCKY := {0:Vector2i(125,0), 100:Vector2i(75,10), 200:Vector2i(15,15), 300:Vector2i(1,20)}
const HIGH_LOW := {0:Vector2i(111,0), 100:Vector2i(105,10)}
const TRIPLES := {0:Vector2i(210,0), 600:Vector2i(6,155)}
const COLOR := {0:Vector2i(19,0), 100:Vector2i(18,10)}
const ZERO := {0:Vector2i(36,0), 1000:Vector2i(1,180)}
const REELS := {0:Vector2i(24,0), 40:Vector2i(36,5), 250:Vector2i(4,30)}
const ROW := {0:Vector2i(64,0), 150:Vector2i(20,20)}
const EMBLEM := {0:Vector2i(6,0), 200:Vector2i(2,19)}
const PAYOUTS := [LUCKY, HIGH_LOW, COLOR, REELS, ROW, EMBLEM]


static func schedule(table: int, pick: int) -> Dictionary:
	if table == Table.HIGH_LOW and pick == 2:
		return TRIPLES
	if table == Table.ROULETTE and pick == 2:
		return ZERO
	return PAYOUTS[table]


static func gross(table: int, pick: int, points: int, stake: int) -> int:
	var entry: Vector2i = schedule(table, pick)[points]
	return entry.y * stake / UNIT


static func risk(table: int, pick: int) -> Dictionary:
	var total := 0
	var losses := 0
	var pushes := 0
	var returned := 0
	for entry: Vector2i in schedule(table, pick).values():
		total += entry.x
		returned += entry.x * entry.y
		if entry.y == 0:
			losses += entry.x
		elif entry.y == UNIT:
			pushes += entry.x
	return {
		"loss": 100. * losses / total,
		"push": 100. * pushes / total,
		"win": 100. * (total - losses - pushes) / total,
		"edge": 1. - float(returned) / (UNIT * total),
	}
