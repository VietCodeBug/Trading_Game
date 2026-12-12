extends RefCounted
## Free-play tables. Keep the city's market and wallet independent of every draw.
const TITLES := ["Lucky Six Dice", "High or Low", "Roulette", "Slot Machines", "Bingo", "Prize Wheel"]
const SYMBOLS := ["Gourd", "Crab", "Shrimp", "Fish", "Rooster", "Deer"]
const REELS := ["Bull", "Bear", "Noodles", "Rent"]
const RED := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()


func show_table(hud: CanvasLayer, table: int, page := 0) -> void:
	var choices := []
	var prompts := [
		"Choose a symbol. Match any of three dice.",
		"Three dice. Low: 4-10. High: 11-17. Triples lose.",
		"Pick a color. Zero is green. HypeKid calls this diversification.",
		"Match three symbols on the payline.",
		"Pick a row. The MC draws six numbers from 1 to 9. Match your entire row.",
		"Spin for a souvenir title. No inventory required."
	]
	var options := [["Gourd", "Crab", "Shrimp"], ["Low", "High"], ["Red", "Black"], ["Spin"],
		["1  2  3", "4  5  6", "7  8  9"], ["Spin"]]
	if table == 0:
		options[0] = SYMBOLS.slice(page * 3, page * 3 + 3)
	for i in options[table].size():
		choices.append({"label": options[table][i], "callback": _play.bind(hud, table, page * 3 + i)})
	if table == 0:
		choices.append({"label": "Other symbols", "callback": show_table.bind(hud, table, 1 - page)})
	choices.append({"label": "Leave"})
	hud.call("open_dialogue", TITLES[table], Color("#ffcf72"), "Free play • " + prompts[table], choices)


func _play(hud: CanvasLayer, table: int, pick: int) -> void:
	var result := draw(table, pick)
	hud.call("open_dialogue", TITLES[table], Color("#78edce"), result, [{"label": "Leave table"}])


func draw(table: int, pick: int) -> String:
	match table:
		0, 1:
			var a := rng.randi_range(1, 6)
			var b := rng.randi_range(1, 6)
			var c := rng.randi_range(1, 6)
			if table == 0:
				return "%s / %s / %s  •  %s" % [SYMBOLS[a-1], SYMBOLS[b-1], SYMBOLS[c-1],
					"Match!" if pick + 1 in [a, b, c] else "No match."]
			var total := a + b + c
			var hit := not (a == b and b == c) and (total >= 11) == (pick == 1)
			return "%d + %d + %d = %d  •  %s" % [a, b, c, total, "Hit!" if hit else "Miss."]
		2:
			var n := rng.randi_range(0, 36)
			var color := "Green" if n == 0 else ("Red" if n in RED else "Black")
			return "%d • %s • %s" % [n, color, "Hit!" if color == ["Red", "Black"][pick] else "Miss."]
		3:
			var reels := []
			for i in 3:
				reels.append(REELS[rng.randi_range(0, 3)])
			return " / ".join(reels) + (" • Triple!" if reels.count(reels[0]) == 3 else " • No line.")
		4:
			var pool := range(1, 10)
			var calls := []
			for i in 6:
				calls.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
			var start := 1 + 3 * pick
			var hit := start in calls and start + 1 in calls and start + 2 in calls
			return "Called: %s • %s" % [str(calls), "Bingo!" if hit else "No line."]
		5:
			return "Tonight's honorary title: " + ["Chief Noodle Officer", "Margin Magician",
				"Rent Survivor", "Chairman of the Bears"][rng.randi_range(0, 3)]
	return ""
