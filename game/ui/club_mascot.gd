extends Control
## Miu lives in the corner of the HUD and never consumes player input or RNG.
const Game := preload("res://game/city/second_chance.gd")
const CAT := preload("res://game/assets/club/miu.svg")
const INK := Color("#41283e")
enum Mood { WATCH, WAIT, WINK, CHEER, TILT }

var mood := Mood.WATCH
var elapsed := 0.
var blinking := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	position = Vector2(18, 532)
	size = Vector2(160, 140)


func react(game: Game) -> void:
	match game.phase:
		Game.Phase.CHOOSE, Game.Phase.REVIEW: mood = Mood.WATCH
		Game.Phase.MOVING: mood = Mood.WAIT
		Game.Phase.HOLD: mood = Mood.WINK
		Game.Phase.RESULT:
			var net: int = game.history.back()
			mood = Mood.CHEER if net > 0 else Mood.WATCH if game.cash_play and net == 0 else Mood.TILT
	elapsed = 0.
	blinking = false
	queue_redraw()


func _process(delta: float) -> void:
	var previous := elapsed
	elapsed += delta
	var blink := fmod(elapsed, 3.4) > 3.26
	if blink != blinking or mood == Mood.WAIT or (mood in [Mood.CHEER, Mood.TILT] and previous < 1.):
		blinking = blink
		queue_redraw()


func _eye(center: Vector2, shut: bool, gaze: float) -> void:
	if shut:
		draw_arc(center + Vector2(0, 5), 8, -2.8, -.34, 18, INK, 4., true)
		return
	var pupil := center + Vector2(gaze, -1)
	draw_circle(pupil, 8.5, INK, true, -1., true)
	draw_circle(pupil + Vector2(-2, -3), 3.1, Color.WHITE, true, -1., true)
	draw_circle(pupil + Vector2(3, 3), 1.4, Color("#ffc991"), true, -1., true)


func _draw() -> void:
	var jump := 0.
	var tilt := 0.
	var gaze := 1.
	if mood == Mood.WAIT:
		gaze = 3. * sin(elapsed * 8.)
		tilt = gaze * .02
	elif mood == Mood.TILT:
		tilt = -.11 * smoothstep(0., .28, elapsed)
	elif mood == Mood.CHEER:
		jump = absf(sin(PI * 2. * elapsed)) * 19. * maxf(0., 1. - elapsed)
	var pivot := Vector2(80, 80)
	draw_set_transform(pivot - pivot.rotated(tilt) - Vector2(0, jump), tilt)
	draw_texture_rect(CAT, Rect2(Vector2.ZERO, size), false)
	_eye(Vector2(55, 76), blinking or mood == Mood.CHEER, gaze)
	_eye(Vector2(105, 76), blinking or mood in [Mood.CHEER, Mood.WINK], gaze)
	draw_colored_polygon(PackedVector2Array([Vector2(76,81), Vector2(84,81), Vector2(80,85)]), INK)
	if mood == Mood.CHEER:
		draw_circle(Vector2(80, 92), 8, INK, true, -1., true)
		draw_circle(Vector2(80, 95), 4, Color("#ff8191"), true, -1., true)
	elif mood == Mood.TILT:
		draw_circle(Vector2(80, 92), 4, INK, true, -1., true)
		draw_string(ThemeDB.fallback_font, Vector2(131, 28), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#ffe49c"))
	else:
		for x in [75, 85]:
			draw_arc(Vector2(x, 85), 5, 0, PI, 14, INK, 2.8, true)
	if mood == Mood.CHEER or mood == Mood.WINK:
		for i in 5:
			var angle := -2.9 + i * .64
			var pos := pivot + Vector2.RIGHT.rotated(angle) * (83. + jump * 1.3)
			var col := Color("#ff99a2") if i % 2 else Color("#ffe28e")
			for dir in [Vector2.RIGHT, Vector2.DOWN]:
				draw_line(pos-dir*5, pos+dir*5, col, 3., true)
