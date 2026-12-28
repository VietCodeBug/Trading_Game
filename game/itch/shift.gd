extends RefCounted
## Isolated prototype. All sums in whole dollars, stakes in multiples of ten.
const DATA := preload("res://game/itch/news_cards.json")
const FIELDS := ["gio", "nguon", "pham_vi", "loi_ich"]
const LABELS := ["Giờ", "Nguồn", "Chữ nhỏ", "Ai đưa tin"]
enum Phase { MORNING, WORK, PHONE, REVEAL, RESULT }
var phase := Phase.MORNING
var card: Dictionary
var fields := FIELDS.duplicate()
var flaw := ""
var tutorial: bool
var cash := 40
var guess := 0
var stake := 0
var extra := 0
var withdrawn := false
var opened := false
var resolved := false
var profit := 0
var wages: int:
	get: return hits * 3 - (3 if opened and not tutorial else 0)
var done := 0
var hits := 0
var lanes := [1,0,2,0,1,2,1,0]
var odd := 5
var remaining := 45.

func _init(first := true) -> void:
	tutorial = first
	card = DATA.data.tin[0] if first else DATA.data.tin.pick_random()
	if first:
		flaw = "pham_vi"
	else:
		fields.shuffle()
		flaw = fields.pick_random() if randi()%2 else ""
		lanes.shuffle()
		odd = randi_range(0,7)

func clue(i: int) -> String:
	var k: String = fields[i]
	var text: String = card.ho[k] if k == flaw else card.sach[k]
	return "%s   ·   %s" % [LABELS[FIELDS.find(k)], text]

func begin(side: int, amount: int) -> void:
	if phase != Phase.MORNING or side not in [-1,0,1] or amount not in [10,20,30,40]:
		return
	guess = side
	stake = amount if side else 0
	cash -= stake
	remaining = 80.
	phase = Phase.WORK

func ringing() -> bool:
	return phase == Phase.WORK and not opened and done == (1 if tutorial else 3)

func inspect() -> void:
	if not ringing():
		return
	opened = true
	phase = Phase.PHONE

func increase() -> int:
	return mini(stake, 40-stake)

func decide(action: String) -> void:
	if phase != Phase.PHONE:
		return
	match action:
		"withdraw":
			withdrawn = true
			cash += stake * 7 / 10
			profit = cash - 40
		"add":
			extra = increase()
			cash -= extra
		"keep": pass
		_: return
	phase = Phase.WORK

func land(lane: int) -> void:
	if phase != Phase.WORK or done >= 8:
		return
	if lane == lanes[done]:
		hits += 1
	done += 1
	if done == 4 and tutorial:
		phase = Phase.REVEAL
	elif done == 8:
		finish()

func finish() -> void:
	if phase not in [Phase.WORK,Phase.PHONE]:
		return
	phase = Phase.RESULT if resolved else Phase.REVEAL

func settle() -> void:
	if phase != Phase.REVEAL or resolved:
		return
	resolved = true
	if not withdrawn:
		if guess == (1 if flaw.is_empty() else -1):
			cash += stake * 19 / 10 + extra * 15 / 10
		profit = cash - 40
	phase = Phase.WORK if done < 8 and remaining > 0 else Phase.RESULT

func total() -> int:
	return cash + wages
