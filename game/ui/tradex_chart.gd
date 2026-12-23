extends Control
## Plot the selected stock's actual ticks. No synthetic volume or wall-clock intervals.
const Market := preload("res://game/trading/spot_market.gd")
const UP := Color("#12c994")
const DOWN := Color("#f95971")
const GOLD := Color("#f6c64d")
const GRID := Color("#26303d")
const TEXT := Color("#a8b3c3")
const SIDE := 66.0
var ticks: Array = []
var tint := UP
var stop := 0
var target := 0
var count := 20
var line_mode := false
var show_ma := true
var index := -1
var font: Font
var bold: Font
var high := 0.
var low := 0.


func _ready() -> void:
	mouse_default_cursor_shape = CURSOR_CROSS
	mouse_exited.connect(func(): _inspect(-1))


func set_prices(data: Array, window: int) -> void:
	ticks = data
	count = mini(window, ticks.size())
	high = -INF
	low = INF
	for i in range(ticks.size() - count, ticks.size()):
		high = maxf(high, ticks[i].h)
		low = minf(low, ticks[i].l)
	_update_hint()
	queue_redraw()


func _inspect(value: int) -> void:
	if value != index:
		index = value
		_update_hint()
		queue_redraw()


func _update_hint() -> void:
	var lines := PackedStringArray()
	if index >= 0 and index < count:
		for story in ticks[ticks.size() - count + index].news:
			lines.append(tr("TX_" + str(story)))
	tooltip_text = "\n".join(lines)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		var x := float(event.position.x)
		_inspect(floori(x / (size.x - SIDE) * count) if x >= 0 and x < size.x - SIDE else -1)


func average(i: int) -> float:
	var total := 0.
	for j in range(i - 4, i + 1):
		total += float(ticks[j].c)
	return total / 5.


func _draw() -> void:
	if count < 2 or size.x <= SIDE or size.y < 64:
		return
	var wide := size.x > 460
	var px := 14 if wide or get_window().size.y < 640 else 12
	var top := 32. if wide else 24.
	var h := size.y - top - (35. if wide else 17.)
	var w := size.x - SIDE
	var step := w / count
	var origin := ticks.size() - count
	var ceiling := high
	var floor_price := low
	if show_ma:
		for i in range(maxi(4, origin), ticks.size()):
			var mean := average(i)
			ceiling = maxf(ceiling, mean)
			floor_price = minf(floor_price, mean)
	var span := maxf(ceiling - floor_price, .01)
	var k := 6 if wide else 4
	for j in k + 1:
		var y := roundf(top + j * h / k)
		draw_line(Vector2(0,y), Vector2(w,y), GRID, -1)
	for j in 5:
		var x := roundf(w * (j + 1) / 5.)
		draw_line(Vector2(x,top), Vector2(x,top+h), GRID, -1)
	var closes := PackedVector2Array()
	var ma_line := PackedVector2Array()
	for j in count:
		var i := origin + j
		var bar: Dictionary = ticks[i]
		var x := roundf(step * (j + .5))
		var yo := roundf(top + (ceiling - bar.o) / span * h)
		var yc := roundf(top + (ceiling - bar.c) / span * h)
		closes.append(Vector2(x, yc))
		if show_ma and i >= 4:
			ma_line.append(Vector2(x, top + clampf((ceiling - average(i)) / span, 0., 1.) * h))
		if not line_mode:
			var body_color := UP if bar.c >= bar.o else DOWN
			var wick_top := roundf(top + (ceiling - bar.h) / span * h)
			var wick_bottom := roundf(top + (ceiling - bar.l) / span * h)
			draw_line(Vector2(x,wick_top), Vector2(x,wick_bottom), body_color, 1. if not wide else 1.5)
			var half := floorf(step * .31)
			draw_rect(Rect2(x-half, minf(yo,yc), half*2 + 1, maxf(absf(yc-yo), 2.)), body_color)
	if line_mode:
		var area := closes.duplicate()
		area.append(Vector2(closes[-1].x, size.y - 3))
		area.append(Vector2(closes[0].x, size.y - 3))
		var colors := PackedColorArray()
		for point in area:
			colors.append(Color(GOLD, .26 * (1. - point.y / size.y)))
		draw_polygon(area, colors)
		draw_polyline(closes, GOLD, 2.2, true)
		draw_circle(closes[-1], 3.5, GOLD, true, -1., true)
	if ma_line.size() > 1:
		draw_polyline(ma_line, Color("#ac91ff") if line_mode else GOLD, 1.65, true)
	for j in count:
		if not ticks[origin + j].news.is_empty():
			var marker := Vector2(closes[j].x, top+h+6)
			draw_circle(marker, 4., GOLD, true, -1., true)
			draw_circle(marker, 2., Color("#10151e"), true, -1., true)
	var last := closes[-1]
	var color := tint
	if wide:
		for level in [stop, target]:
			if level <= 0 or level < floor_price or level > ceiling:
				continue
			var y := roundf(top + (ceiling - level) / span * h)
			var marker := DOWN if level == stop else UP
			draw_dashed_line(Vector2(0,y), Vector2(w,y), Color(marker,.85), 1., 5.)
			draw_rect(Rect2(0,y-10,78,20), Color("#0c111a"))
			draw_string(bold, Vector2(5,y+4), ("SL " if level == stop else "TP ") + "$%d" % level,
					HORIZONTAL_ALIGNMENT_LEFT, -1, 13, marker)
	draw_dashed_line(last, Vector2(w+3,last.y), color, 1., 3.)
	for j in k + 1:
		var y := roundf(top + j * h / k)
		if absf(y - last.y) > 18:
			draw_string(font, Vector2(w+4,y+4), "%.2f" % (ceiling - span * j / k), HORIZONTAL_ALIGNMENT_CENTER, SIDE-5, px, TEXT)
	draw_rect(Rect2(w+3, last.y-10, SIDE-4, 20), color)
	draw_string(bold, Vector2(w+3,last.y+4), "%.2f" % ticks[-1].c, HORIZONTAL_ALIGNMENT_CENTER, SIDE-4, px, Color("#080e16"))
	if wide:
		for j in 5:
			var i := roundi(j*(count-1)/4.)
			var label := Market.time_label(ticks[origin+i].at) if i < count-1 else tr("TX_LATEST")
			draw_string(font, Vector2(closes[i].x-16, size.y-7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TEXT)
	# The OHLC readout has a reserved line, so it never covers a candle.
	var active := index >= 0 and index < count
	var selected := index if active else count - 1
	var c: Dictionary = ticks[origin + selected]
	var ink := UP if c.c >= c.o else DOWN
	var quote := "O %.2f    H %.2f    L %.2f    C %.2f" % [c.o, c.h, c.l, c.c]
	draw_string(font, Vector2(0,px), quote, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink if active else TEXT)
	if active:
		var focus := closes[selected]
		var guide := Color("#98a6bb")
		draw_dashed_line(Vector2(focus.x,top-4), Vector2(focus.x,top+h+5), guide, 1., 4.)
		draw_dashed_line(Vector2(0,focus.y), Vector2(w,focus.y), guide, 1., 4.)
		draw_circle(focus, 4., Color.WHITE, true, -1., true)
		draw_circle(focus, 2., ink, true, -1., true)
