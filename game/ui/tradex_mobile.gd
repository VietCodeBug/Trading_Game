extends Control
## TradeX phone view. One order ticket follows the selected symbol in either orientation.
const Header := preload("res://game/ui/tradex_header.gd")
const Market := preload("res://game/trading/spot_market.gd")
const Chart := preload("res://game/ui/tradex_chart.gd")
const BG := Color("#10151e")
const WASH := Color("#1b232f")
const LINE := Color("#293340")
const INK := Color("#f2f5fa")
const SOFT := Color("#9caabd")
const GOLD := Chart.GOLD
const UP := Chart.UP
const DOWN := Chart.DOWN
const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const CENTER := HORIZONTAL_ALIGNMENT_CENTER

var hud: CanvasLayer
var chart := Chart.new()
var window := 20
var wide := false
var positions := false
var selected := 0
var stocks: Array[Dictionary]
var toolbar: Array[Button] = []
var rows: Array[Button] = []
var chips: Array[Button] = []
var header := Header.new()
var market_tab: Button
var position_tab: Button
var wire: Button
var deck := Control.new()
var holding := Control.new()
var save: Button
var buy: Button
var sell: Button
var cash: Label
var portfolio: Label
var stop: LineEdit
var target: LineEdit
var editing_symbol := ""
var drafts := {}
var min_px := 0


func setup(owner_hud: CanvasLayer) -> void:
	hud = owner_hud
	name = "TradeX"
	chart.font = hud.font_regular
	chart.bold = hud.font_bold
	add_child(chart)
	header.setup(hud, false)
	add_child(header)
	for i in 6:
		var b := _button(self, ["10", "20", "MA 5", "", "", ""][i], _tool.bind(i))
		toolbar.append(b)
		if i >= 3:
			b.draw.connect(_tool_icon.bind(b, i))
	wire = _button(self, "", hud._open_market_story, 13)
	wire.alignment = HORIZONTAL_ALIGNMENT_LEFT
	wire.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	wire.add_theme_color_override("font_color", GOLD)
	wire.add_theme_stylebox_override("normal", hud._flat_style(Color("#202532"), 5, Color.TRANSPARENT, 0, 8, 0))
	deck.draw.connect(_draw_deck)
	add_child(deck)
	market_tab = _button(deck, "TX_MARKET", _market)
	position_tab = _button(deck, "TX_POSITIONS", _positions)
	for i in hud._stocks.size():
		var row := _button(deck, "", _select.bind(i))
		row.draw.connect(_draw_stock.bind(row, i))
		rows.append(row)
	deck.add_child(holding)
	holding.draw.connect(_draw_position)
	for i in hud._stocks.size():
		chips.append(_button(holding, hud._stocks[i].sym, _select.bind(i), 12))
	stop = _field("TX_STOP")
	target = _field("TX_TARGET")
	save = _button(holding, "TX_SAVE", hud._save_stock_limits, 14, GOLD)
	save.tooltip_text = "TX_LIMIT_INFO"
	stop.text_changed.connect(func(_text): holding.queue_redraw())
	target.text_changed.connect(func(_text): holding.queue_redraw())
	cash = _amount()
	portfolio = _amount()
	buy = _button(deck, "TX_BUY", _order.bind(true), 17, UP)
	sell = _button(deck, "TX_SELL", _order.bind(false), 17, DOWN)
	resized.connect(_layout)
	refresh()


func _ready() -> void:
	get_viewport().size_changed.connect(_adapt_text)
	_adapt_text()


func _adapt_text() -> void:
	# On small outputs the 1280×800 canvas can scale a 12px caption down to 7px.
	min_px = 15 if get_window().size.y < 640 else 0
	for row in rows:
		row.queue_redraw()
	for chip in chips:
		chip.add_theme_font_size_override("font_size", maxi(12, min_px))
	_layout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


func _button(parent: Control, caption: String, action: Callable, px := 14, tint := Color.TRANSPARENT) -> Button:
	var b := Button.new()
	b.text = tr(caption) if caption.begins_with("TX_") else caption
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.focus_mode = FOCUS_NONE
	b.add_theme_font_override("font", hud.font_bold)
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_constant_override("outline_size", 0)
	var fg := BG if tint.a > 0 else INK
	var hover := tint.lightened(.12) if tint.a > 0 else WASH
	for state in ["normal", "hover", "pressed", "disabled"]:
		var fill := tint
		if state == "hover":
			fill = hover
		if state == "pressed":
			fill = hover.darkened(.18)
		if state == "disabled":
			fill = tint.darkened(.64)
		b.add_theme_stylebox_override(state, hud._flat_style(fill, 7, Color.TRANSPARENT, 0, 0, 0))
		b.add_theme_color_override("font_" + ("" if state == "normal" else state+"_") + "color",
			tint.lightened(.36) if state == "disabled" else fg)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _field(key: String) -> LineEdit:
	var field := LineEdit.new()
	field.max_length = 6
	field.placeholder_text = "—"
	field.tooltip_text = tr(key)
	field.add_theme_font_override("font", hud.font_semibold)
	field.add_theme_font_size_override("font_size", 15)
	field.add_theme_color_override("font_color", INK)
	field.add_theme_color_override("caret_color", GOLD)
	field.add_theme_stylebox_override("normal", hud._flat_style(WASH, 6, LINE, 1, 9, 3))
	field.add_theme_stylebox_override("focus", hud._flat_style(Color.TRANSPARENT, 6, GOLD, 1, 9, 3))
	holding.add_child(field)
	return field


func _amount() -> Label:
	var label: Label = hud._make_label("", 16, INK, hud.font_bold)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	deck.add_child(label)
	return label


func _select(i: int) -> void:
	hud._play_ui_sfx("ui_click")
	hud._selected_stock_idx = i
	refresh()


func _order(is_buy: bool) -> void:
	hud._trade_stock(selected, is_buy)
	if int(stocks[selected].shares) > 0:
		_positions()
	else:
		_market()


func _market() -> void:
	positions = false
	refresh()


func _positions() -> void:
	positions = true
	refresh()


func _tool(i: int) -> void:
	hud._play_ui_sfx("ui_click")
	match i:
		0, 1: window = 10 if i == 0 else 20
		2: chart.show_ma = not chart.show_ma
		3, 4: chart.line_mode = i == 4
		5:
			wide = not wide
			hud._fit_phone()
	chart.index = -1
	refresh()


func _place(node: Control, x: float, y: float, w: float, h: float) -> void:
	node.position = Vector2(roundf(x), roundf(y))
	node.size = Vector2(roundf(w), roundf(h))


func _layout() -> void:
	if not hud or size.x < 300 or size.y < 410 or stocks.is_empty():
		return
	var w := size.x
	var side := 399. if wide else w
	var plot := w - side if wide else w
	var y := 155. if not wide else 190.
	var deck_y := 50. if wide else size.y - 307.
	_place(header, 0, 0, w, 50)
	for i in 6:
		var x: float = [14., 54., 108., plot-148., plot-105., plot-55.][i]
		_place(toolbar[i], x, y-35, 40 if i != 2 else 63, 31)
	_place(chart, 17, y+5, plot-34, (size.y if wide else deck_y) - y-45)
	_place(wire, 14, (size.y if wide else deck_y)-35, plot-28, 30)
	_place(deck, w-side, deck_y, side, size.y-deck_y)
	_place(market_tab, 12, 2, 111, 35)
	_place(position_tab, 126, 2, 110, 35)
	position_tab.visible = not wide
	var row_h := 43 if wide else 35
	for i in rows.size():
		_place(rows[i], 7, 41 + i*row_h, side-14, row_h)
		rows[i].visible = wide or not positions
	holding.visible = wide or positions
	_place(holding, 15, 219 if wide else 42, side-30, 148 if wide else 137)
	var pw := holding.size.x
	for i in chips.size():
		chips[i].visible = not wide
		_place(chips[i], i*pw/chips.size(), 0, pw/chips.size()-3, 27)
	var inputs := 92 if wide else 91
	var width := (pw-88.) / 2.
	_place(stop, 0, inputs, width, 36)
	_place(target, width+7, inputs, width, 36)
	_place(save, pw-74, inputs, 74, 36)
	var bottom := deck.size.y
	_place(cash, 17, bottom-95, 130, 23)
	_place(portfolio, side*.36, bottom-95, 130, 23)
	_place(buy, 15, bottom-60, (side-40)/2., 47)
	_place(sell, side/2.+5, bottom-60, (side-40)/2., 47)
	queue_redraw()
	deck.queue_redraw()
	holding.queue_redraw()


func discard_limits(symbol: String) -> void:
	drafts.erase(symbol)
	if symbol == editing_symbol:
		editing_symbol = ""


func _load_limits(stock: Dictionary) -> void:
	if editing_symbol == stock.sym:
		return
	# An unsaved draft is local to the view and never drives a sell.
	if not editing_symbol.is_empty():
		drafts[editing_symbol] = [stop.text, target.text]
	editing_symbol = stock.sym
	var values: Array = drafts.get(editing_symbol, [
		str(stock.stop) if stock.get("stop", 0) else "",
		str(stock.target) if stock.get("target", 0) else ""])
	stop.text = values[0]
	target.text = values[1]


func refresh() -> void:
	stocks = hud._stocks
	selected = hud._selected_stock_idx
	if stocks.is_empty():
		return
	var stock := stocks[selected]
	var total := 0.
	var held := 0
	for i in stocks.size():
		var item := stocks[i]
		total += float(item.price) * int(item.shares)
		held += int(item.shares > 0)
		rows[i].tooltip_text = tr("TX_" + str(item.sym)) + "\n" + tr("TX_OPEN_HINT")
		rows[i].queue_redraw()
		chips[i].text = "%s  ·  %d" % [item.sym, item.shares]
		_accent(chips[i], i == selected)
	wire.text = tr("TX_WIRE")
	for event in hud.market.headlines:
		if Market.IMPACT[event.id].has(stock.sym):
			var stamp := Market.time_label(event.at)
			if int(event.at) / Market.MINUTES < hud.market.minute / Market.MINUTES:
				stamp = "N%d · %s" % [int(event.at) / Market.MINUTES + 1, stamp]
			wire.text = "%s    /    %s" % [stamp, tr("TX_" + str(event.id))]
			break
	wire.tooltip_text = wire.text + "\n" + tr("TX_WIRE") + "  ›  MarginNews"
	chart.set_prices(stock.candles, window)
	chart.tint = UP if float(stock.price) >= float(stock.day_open) else DOWN
	chart.stop = int(stock.get("stop", 0))
	chart.target = int(stock.get("target", 0))
	var shares := int(stock.shares)
	_load_limits(stock)
	for field in [stop, target, save]:
		field.visible = shares > 0
	sell.disabled = shares == 0
	update_cash(hud._p_int("cash", 420))
	portfolio.text = "$%d" % roundi(total)
	market_tab.text = tr("TX_MARKET")
	position_tab.text = "%s (%d)" % [tr("TX_POSITIONS"), held]
	buy.text = tr("TX_BUY")
	sell.text = tr("TX_SELL")
	save.text = tr("TX_SAVE")
	_accent(market_tab, wide or not positions)
	_accent(position_tab, positions)
	var active := [window == 10, window == 20, chart.show_ma, not chart.line_mode, chart.line_mode, false]
	for i in toolbar.size():
		_accent(toolbar[i], active[i])
		toolbar[i].tooltip_text = tr(["TX_TEN","TX_TWENTY","TX_MA","TX_CANDLES","TX_LINE","TX_SMALL" if wide else "TX_WIDE"][i])
		toolbar[i].queue_redraw()
	_layout()


func update_cash(amount: int) -> void:
	if cash.text != "$%d" % amount:
		cash.text = "$%d" % amount
		holding.queue_redraw()
	buy.disabled = amount < roundi(float(stocks[selected].price))
	buy.tooltip_text = tr("TX_FUNDS") if buy.disabled else ""
	sell.tooltip_text = tr("TX_EMPTY").format({"sym":stocks[selected].sym}) if sell.disabled else ""


func _accent(button: Button, on: bool) -> void:
	button.add_theme_color_override("font_color", GOLD if on else SOFT)


func _text(node: Control, s: String, x: float, y: float, px: int, color: Color, w := -1.,
		align := LEFT, strong := false) -> void:
	node.draw_string(hud.font_bold if strong else hud.font_regular, Vector2(roundf(x), roundf(y)),
			s, align, w, maxi(px,min_px), color)


func _bar(node: Control, x: float, y: float, w: float, color: Color, height := 1.) -> void:
	node.draw_rect(Rect2(roundf(x), roundf(y), roundf(w), height), color)


func _draw() -> void:
	if stocks.is_empty() or size.x < 300:
		return
	var w := size.x
	draw_rect(Rect2(Vector2.ZERO,size), BG)
	var stock := stocks[selected]
	var pct := Market.change_pct(stock)
	var col := UP if pct >= 0. else DOWN
	var right := deck.position.x if wide else w
	if wide:
		_bar(self, right, 49, 1, LINE, size.y-49)
	_coin(self, selected, Vector2(31, 74 if not wide else 84), 13.)
	_text(self, stock.sym + " / USD", 52, 80 if not wide else 90, 18 if not wide else 21, INK, -1, LEFT, true)
	var price := "%.2f" % stock.price
	var px := 29 if not wide else 38
	var end: float = 17. + hud.font_bold.get_string_size(price, LEFT, -1, px).x
	_text(self, price, 17, 111 if not wide else 133, px, col, -1, LEFT, true)
	_text(self, "%+.2f%%" % pct, end+11, 109 if not wide else 130, 15 if not wide else 18, col, -1, LEFT, true)
	var labels := ["TX_DAY_OPEN", "TX_HIGH", "TX_LOW"]
	var values := [stock.day_open, chart.high, chart.low]
	for i in 3:
		var y := (69 if not wide else 78) + i*(21 if not wide else 28)
		_text(self, tr(labels[i]), right-160, y, 13, SOFT)
		_text(self, "%.2f" % values[i], right-95, y, 14, INK, 76, RIGHT, true)
	var ty := chart.position.y - 25
	_bar(self, 102, ty-8, 1, LINE, 16)
	_bar(self, right-61, ty-8, 1, LINE, 16)
	if chart.show_ma and chart.count >= 5:
		_text(self, "%.2f" % chart.average(chart.ticks.size()-1), 166, ty+5, 13,
			Color("#ac91ff") if chart.line_mode else GOLD)


func _tool_icon(b: Button, i: int) -> void:
	var c := GOLD if (i == 3 and not chart.line_mode) or (i == 4 and chart.line_mode) else SOFT
	if i == 3:
		for n in 3:
			var x := 13 + n*7
			var y: int = [14, 9, 12][n]
			_bar(b, x, y-4, 1, c, 16)
			_bar(b, x-2, y, 5, c, 8)
	elif i == 4:
		b.draw_polyline(PackedVector2Array([Vector2(10,22),Vector2(16,14),Vector2(22,18),Vector2(30,8)]), c, 2., true)
	else:
		for x in [-1,1]:
			for y in [-1,1]:
				var corner := Vector2(20+x*9, 16+y*8)
				if wide:
					corner -= Vector2(x*6,y*6)
				var signum := -1 if wide else 1
				b.draw_polyline(PackedVector2Array([corner-Vector2(x*6*signum,0),corner,corner-Vector2(0,y*6*signum)]), c, 2.)


func _coin(node: Control, i: int, center: Vector2, r: float) -> void:
	var color: Color = [Color("#f6c64d"), Color("#8ace50"), Color("#f9754e"), Color("#66c9ed")][i]
	node.draw_circle(center, r, color, true, -1., true)
	var x := center.x
	var y := center.y
	if i == 0:
		var drop := PackedVector2Array([center + Vector2(0,-10)])
		for step in 21:
			drop.append(center + Vector2.from_angle(-.68 + step * (PI+1.36)/20.) * 6.5 + Vector2(0,2))
		node.draw_colored_polygon(drop, BG)
		node.draw_arc(center+Vector2(0,2), 4., 1.6, 2.8, 8, GOLD, 1.5, true)
	elif i == 3:
		_bar(node, x-1, y-8, 2, BG, 14)
		_bar(node, x-5, y-3, 10, BG, 2)
		node.draw_arc(center, 7., 0., PI, 18, BG, 2., true)
		node.draw_circle(Vector2(x,y-7), 2., BG, false, 1.5, true)
	elif i == 1:
		node.draw_rect(Rect2(x-6,y-6,12,12), BG)
		node.draw_rect(Rect2(x-3,y-3,6,6), color)
		for k in [-4,0,4]:
			_bar(node, x+k, y-9, 1, BG, 18)
			_bar(node, x-9, y+k, 18, BG)
		node.draw_rect(Rect2(x-3,y-3,6,6), color)
	else:
		node.draw_arc(center, 5, 0, PI, 12, INK, 5., true)
		_bar(node, x-8, y-1, 16, INK, 2)
		for k in [-3,1]:
			node.draw_line(center + Vector2(k,-3), center + Vector2(k+4,-8), INK, 1.5, true)


func _draw_stock(row: Button, i: int) -> void:
	var item := stocks[i]
	var pct := Market.change_pct(item)
	var tint := UP if pct >= 0. else DOWN
	var w := row.size.x
	var y := row.size.y * .5
	if selected == i:
		_bar(row, 0, 1, w, Color(GOLD,.065), row.size.y-2.)
		_bar(row, 0, 7, 3, GOLD, row.size.y-14.)
	_coin(row, i, Vector2(24,y), 13)
	_text(row, item.sym, 46, y+5, 14, INK, -1, LEFT, true)
	var series: Array = item.candles
	var lo := INF
	var hi := -INF
	for tick in series:
		lo = minf(lo, tick.c)
		hi = maxf(hi, tick.c)
	var path := PackedVector2Array()
	for j in series.size():
		var x := 124. + j * (w-304.) / maxi(1,series.size()-1)
		var v := float(series[j].c)
		path.append(Vector2(x, y+10.-(v-lo)/maxf(.01,hi-lo)*20.))
	if path.size() > 1:
		row.draw_polyline(path, tint, 1.65, true)
	_text(row, "%.2f" % item.price, w-167, y+5, 15, INK, 70, RIGHT, true)
	var tag: StyleBoxFlat = hud._flat_style(Color(tint,.15), 5, Color.TRANSPARENT, 0)
	row.draw_style_box(tag, Rect2(w-85, y-14, 76, 28))
	_text(row, "%+.2f%%" % pct, w-85, y+5, 13, tint, 76, CENTER, true)


func _draw_deck() -> void:
	var w := deck.size.x
	var bottom := deck.size.y
	_bar(deck, 0, 0, w, LINE)
	_bar(deck, 0, 39, w, LINE)
	_bar(deck, 26 if wide or not positions else 146, 37, 83 if wide or not positions else 70, GOLD, 3)
	if wide or not positions:
		_text(deck, tr("TX_LAST"), w-174, 25, 12, SOFT, 70, RIGHT)
		_text(deck, tr("TX_DAY_PCT"), w-92, 25, 12, SOFT, 76, CENTER)
	_bar(deck, 0, bottom-126, w, Color("#161d28"), 126)
	_bar(deck, 0, bottom-126, w, LINE)
	_text(deck, tr("TX_CASH"), 17, bottom-98, 13, SOFT)
	_text(deck, tr("TX_ASSETS"), w*.36, bottom-98, 13, SOFT)
	_text(deck, tr("TX_OIL_FILL" if stocks[selected].sym == "OIL" else "TX_FILL"), w-158, bottom-98, 13, SOFT, 141, RIGHT)
	var item := stocks[selected]
	var execution := "%s   $%d" % [item.sym,roundi(float(item.price))]
	_text(deck, execution, w-158, bottom-78, 15, GOLD, 141, RIGHT, true)


func _draw_position() -> void:
	var item := stocks[selected]
	var qty := int(item.shares)
	var unit := tr("TX_BARREL" if item.sym == "OIL" else "TX_SHARES")
	var w := holding.size.x
	if wide:
		_bar(holding, 0, 0, w, LINE)
		_text(holding, tr("TX_POSITIONS") + "   /   " + item.sym, 0, 22, 14, GOLD, -1, LEFT, true)
	var gain := (roundi(float(item.price))-float(item.avg_cost)) * qty
	_text(holding, "%d %s" % [qty,unit], 1, 51, 15, INK, -1, LEFT, true)
	if qty == 0:
		_text(holding, tr("TX_EMPTY").format({"sym":item.sym}), 0, 88, 14, SOFT, w, CENTER)
		_text(holding, tr("TX_CAPACITY").format({"n":int(hud.player.cash) / maxi(1,roundi(item.price)), "unit":unit}), 0, 114, 13, GOLD, w, CENTER)
		return
	_text(holding, "%s  $%.2f" % [tr("TX_AVG"),item.avg_cost], 84, 51, 14, INK)
	_text(holding, "P/L   %+.2f" % gain, w-133, 51, 14, UP if gain >= 0. else DOWN, 133, RIGHT, true)
	var dirty: bool = hud._whole_stock_price(stop.text) != chart.stop or hud._whole_stock_price(target.text) != chart.target
	if dirty:
		_text(holding, tr("TX_DRAFT"), save.position.x, 80, 11, GOLD, 74, CENTER, true)
	if wide:
		_text(holding, tr("TX_LIMIT_INFO"), 0, 153, 12, SOFT, w)
	_text(holding, tr("TX_STOP"), 0, 80, 13, DOWN)
	_text(holding, tr("TX_TARGET"), target.position.x, 80, 13, UP)
