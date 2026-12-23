extends VBoxContainer

const ForexSession := preload("res://game/trading/district_forex_session.gd")

var session: ForexSession
var trade: Callable
var terminal := false
var side := 0
var summary: Label
var bid: Label
var ask: Label
var chart: QuoteChart
var result_card: PanelContainer
var last_result: Label
var report: Label
var receipt: Label
var status: Label
var position_summary: Label
var position_card: PanelContainer
var controls: VBoxContainer
var stop_field: LineEdit
var target_field: LineEdit
var limit_fields: HBoxContainer
var update_button: Button
var edited_position_id := ""
var start_button: Button
var replay_button: Button
var open_button: Button
var close_button: Button
var long_button: Button
var short_button: Button


func setup(source: ForexSession, submit: Callable = Callable()) -> void:
	session = source
	trade = submit
	terminal = submit.is_valid()
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 7 if terminal else 14)
	if terminal:
		summary = _text(15, Color("#b7dfba"))
		add_child(summary)
	else:
		_build_phone_quotes()
	chart = QuoteChart.new()
	chart.mobile = not terminal
	chart.custom_minimum_size.y = 116 if terminal else 168
	chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(chart)
	if terminal:
		_build_trade_controls()
	else:
		var note := _text(13, Color("#a8b3c3"))
		note.text = "TX_PC"
		add_child(note)
	position_card = PanelContainer.new()
	position_card.add_theme_stylebox_override("panel", _stamped_card(Color("#284238"), Color("#96b690")))
	add_child(position_card)
	position_summary = _text(13 if terminal else 11, Color("#e3eac8"))
	position_card.add_child(position_summary)
	result_card = PanelContainer.new()
	result_card.add_theme_stylebox_override("panel", _stamped_card(Color("#3b3426"), Color("#c49b60")))
	add_child(result_card)
	last_result = _text(13 if terminal else 11, Color("#ffdaa0"))
	result_card.add_child(last_result)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var history := VBoxContainer.new()
	history.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history.add_theme_constant_override("separation", 11)
	scroll.add_child(history)
	report = _text(12, Color("#9fc2de"))
	history.add_child(report)
	receipt = _text(13 if terminal else 12, Color("#f0eadb"))
	history.add_child(receipt)
	if not terminal:
		position_card.add_theme_stylebox_override("panel", _stamped_card(Color("#1b232f"), Color("#12c994")))
		result_card.add_theme_stylebox_override("panel", _stamped_card(Color("#1b232f"), Color("#f6c64d")))
		for label in [position_summary, last_result, receipt]:
			label.add_theme_font_size_override("font_size", 14)
			label.add_theme_color_override("font_color", Color("#f2f5fa"))
		report.add_theme_font_size_override("font_size", 15)
		report.add_theme_color_override("font_color", Color("#f6c64d"))
	session.changed.connect(_refresh)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and not terminal and session and receipt:
		_refresh()


func _build_phone_quotes() -> void:
	var row := HBoxContainer.new()
	add_child(row)
	var title := _text(22, Color("#f2f5fa"))
	title.text = "EUR / USD"
	row.add_child(title)
	var badge := _text(15, Color("#f6c64d"))
	badge.text = "TX_DEMO"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(badge)
	var quotes := HBoxContainer.new()
	add_child(quotes)
	bid = _text(19, Color("#12c994"))
	ask = _text(19, Color("#f95971"))
	summary = _text(19, Color("#f2f5fa"))
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for label in [bid, ask, summary]:
		quotes.add_child(label)


func _build_trade_controls() -> void:
	var actions := HBoxContainer.new()
	add_child(actions)
	start_button = _button(actions, "Bắt đầu phiên tập", func() -> void: _submit("start"))
	replay_button = _button(actions, "Chơi lại phiên tập", func() -> void: _submit("replay"))
	close_button = _button(actions, "Đóng vị thế tại giá hiện tại", func() -> void: _submit("close"))
	controls = VBoxContainer.new()
	add_child(controls)
	var ticket := HBoxContainer.new()
	controls.add_child(ticket)
	var direction := ButtonGroup.new()
	long_button = _button(ticket, "Long 100 EUR", func() -> void: _pick_side(1))
	short_button = _button(ticket, "Short 100 EUR", func() -> void: _pick_side(-1))
	for choice in [long_button, short_button]:
		choice.toggle_mode = true
		choice.button_group = direction
	open_button = _button(ticket, "Xác nhận lệnh", func() -> void: _submit("open"))
	_button(ticket, "Đứng ngoài", func() -> void: _clear_ticket("Đứng ngoài. Phiên và bản tin vẫn tiếp diễn."))
	limit_fields = HBoxContainer.new()
	add_child(limit_fields)
	stop_field = _price_field("Cắt lỗ · SL", Color("#f2a795"))
	target_field = _price_field("Chốt lời · TP", Color("#8ef1cb"))
	update_button = _button(limit_fields, "Lưu SL / TP", func() -> void: _submit("limits"))
	status = _text(12, Color("#efc481"))
	add_child(status)


func _stamped_card(paper: Color, stripe: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = paper
	style.border_color = stripe
	style.border_width_left = 3
	style.content_margin_left = 11.0
	style.content_margin_right = 10.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	return style


func _price_field(caption: String, color: Color) -> LineEdit:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	limit_fields.add_child(column)
	var caption_label := _text(12, color)
	caption_label.text = caption
	column.add_child(caption_label)
	var field := LineEdit.new()
	field.placeholder_text = "Ví dụ 1,0806"
	field.max_length = 10
	field.custom_minimum_size.y = 31
	field.add_theme_stylebox_override("normal", _stamped_card(Color("#192c26"), color.darkened(0.40)))
	field.add_theme_stylebox_override("focus", _stamped_card(Color("#233931"), color))
	column.add_child(field)
	return field


func _pick_side(value: int) -> void:
	side = value
	long_button.set_pressed_no_signal(value == 1)
	short_button.set_pressed_no_signal(value == -1)
	_refresh_ticket()


func _clear_ticket(message := "") -> void:
	side = 0
	long_button.set_pressed_no_signal(false)
	short_button.set_pressed_no_signal(false)
	stop_field.clear()
	target_field.clear()
	_refresh_ticket()
	status.text = message


func _refresh_ticket() -> void:
	open_button.disabled = side == 0
	var quote := session.quote()
	if side == 0:
		status.text = "Chọn chiều hoặc đứng ngoài · 100 EUR · phí $0,05/lần khớp"
	else:
		var entry := quote.y if side == 1 else quote.x
		status.text = "Giá vào %s · ký quỹ %s · phí vào $0,05" % [
			ForexSession.format_quote(entry), ForexSession.format_money(ForexSession.margin_for(entry)),
		]


func _submit(action: String) -> void:
	var stop := 0
	var target := 0
	if action in ["open", "limits"]:
		stop = _parse_price(stop_field.text)
		target = _parse_price(target_field.text)
		if stop < 0 or target < 0:
			status.text = "Nhập giá tối đa 4 chữ số thập phân. Để trống nếu bỏ mức đó."
			return
	var error: String = trade.call(action, side, stop, target)
	if error.is_empty():
		if action == "limits":
			status.text = "Đã lưu mức chốt lời và cắt lỗ."
		else:
			_clear_ticket("Lệnh đã ghi vào nhật ký." if action in ["open", "close"] else "")
			_refresh_limits()
	else:
		status.text = error


func _parse_price(value: String) -> int:
	var clean := value.strip_edges().replace(",", ".")
	if clean.is_empty():
		return 0
	var parts := clean.split(".")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or parts[1].length() > 4:
		return -1
	var pips := int(parts[0]) * 10000 + int(parts[1].rpad(4, "0"))
	return pips if pips > 0 and not clean.contains("-") and not clean.contains("+") else -1


func _refresh() -> void:
	var started := session.has_session()
	var has_position := not session.position.is_empty()
	if terminal:
		start_button.visible = not started
		replay_button.visible = started and session.can_replay()
		close_button.visible = has_position
		controls.visible = started and not has_position
		limit_fields.visible = started
		update_button.visible = has_position
		status.visible = started
		_refresh_ticket()
		_refresh_limits()
		if has_position:
			status.text = "Thoát theo báo giá kế tiếp chạm mức. Xóa số và lưu để bỏ mức."
	chart.cursor = session.quote_index if started else -1
	chart.queue_redraw()
	result_card.hide()
	position_card.visible = has_position
	var prices := session.quote()
	if not terminal:
		bid.text = "Bid " + (ForexSession.format_quote(prices.x) if started else "—")
		ask.text = "Ask " + (ForexSession.format_quote(prices.y) if started else "—")
		summary.text = ForexSession.format_money(session.balance)
	if not started:
		if terminal:
			summary.text = "EUR/USD  ·  DEMO $20,00"
			report.text = "Phiên tập tại bàn PC Phòng 101. Tin đầu sau 5 phút game, văn bản sau 35 phút."
			receipt.text = ""
		else:
			report.text = "TX_START"
			receipt.text = "TX_NOTE"
		return
	if terminal:
		summary.text = "Bid %s  ·  Ask %s   |   Demo %s" % [
			ForexSession.format_quote(prices.x), ForexSession.format_quote(prices.y), ForexSession.format_money(session.balance),
		]
	var note := tr("TX_SESSION") + "  /  " + ForexSession.format_clock(session.start_minute)
	if has_position:
		var direction := int(session.position.side)
		var exit_quote := prices.x if direction == 1 else prices.y
		var floating := direction * (exit_quote - int(session.position.entry))
		position_summary.text = "%s 100 EUR @ %s  ·  %s %s\nSL %s  ·  TP %s  ·  P/L %s" % [
			"Long" if direction == 1 else "Short", ForexSession.format_quote(int(session.position.entry)),
			tr("TX_MARGIN"), ForexSession.format_money(int(session.position.margin)),
			_limit_text(int(session.position.stop), "—"),
			_limit_text(int(session.position.target), "—"),
			ForexSession.format_money(floating),
		]
	else:
		note += "\n" + tr("TX_FLAT") % [session.fills.size(), ForexSession.format_money(ForexSession.FEE * session.fills.size())]
		if not session.fills.is_empty() and session.fills.back().kind == "exit":
			last_result.text = _format_fill(session.fills.back())
			result_card.show()
	report.text = note
	receipt.text = _build_journal()


func _refresh_limits() -> void:
	var current_id := String(session.position.get("id", ""))
	if current_id == edited_position_id:
		return
	edited_position_id = current_id
	stop_field.text = _limit_text(int(session.position.get("stop", 0)))
	target_field.text = _limit_text(int(session.position.get("target", 0)))


func _limit_text(value: int, empty := "") -> String:
	return ForexSession.format_quote(value) if value > 0 else empty


func _build_journal() -> String:
	var records: Array[Dictionary] = []
	for i in session.quote_index:
		var news: Dictionary = ForexSession.BULLETINS[i]
		var key := "TX_" + str(news.id).to_upper()
		var headline := tr(key) + "\n" + tr(key + "_SOURCE")
		records.append({"minute": session.start_minute + int(news.offset), "order": i, "text": headline})
	for i in session.fills.size():
		var fill := session.fills[i]
		records.append({"minute": int(fill.minute), "order": i + ForexSession.BULLETINS.size(), "text": _format_fill(fill)})
	records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.order < b.order if a.minute == b.minute else a.minute < b.minute
	)
	var lines: PackedStringArray = [tr("TX_LEDGER")]
	for record in records:
		lines.append("%s  ·  %s" % [ForexSession.format_clock(record.minute), record.text])
	return "\n\n".join(lines)


func _format_fill(fill: Dictionary) -> String:
	var direction := "Long" if int(fill.side) == 1 else "Short"
	var price := ForexSession.format_quote(int(fill.price))
	if fill.kind == "entry":
		return tr("TX_ENTRY") % [direction, price, ForexSession.format_money(int(fill.fee))]
	var reason := "Stop %s" % ForexSession.format_quote(int(fill.stop)) if fill.reason == "stop" else tr("TX_CLOSED")
	if fill.reason == "target":
		reason = tr("TX_TP") + " " + ForexSession.format_quote(int(fill.target))
	return (tr("TX_EXIT") + "\n" + tr("TX_RESULT") + "\n" + tr("TX_BALANCE") + " %s") % [
		reason, direction, ForexSession.format_quote(int(fill.entry)), price,
		ForexSession.format_money(int(fill.price_pnl)), ForexSession.format_money(int(fill.fee) * 2),
		ForexSession.format_money(int(fill.net)), ForexSession.format_money(int(fill.balance)),
	]


func _text(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _button(parent: Node, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 32
	button.pressed.connect(action)
	parent.add_child(button)
	return button


class QuoteChart extends Control:
	var cursor := -1
	var mobile := false

	func _draw() -> void:
		if mobile:
			_draw_mobile()
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color("#101f1b"))
		draw_rect(Rect2(Vector2.ZERO, size), Color("#486454"), false)
		for fraction in [0.28, 0.48, 0.68, 0.88]:
			draw_line(Vector2(0.0, size.y * fraction), Vector2(size.x, size.y * fraction), Color("#2e4438"))
		var labels := ["Mở phiên", "Bản tin", "Đính chính"]
		for i in labels.size():
			var x := lerpf(13.0, size.x - 70.0, float(i) / 2.0)
			draw_line(Vector2(x, 24), Vector2(x, size.y - 15), Color("#31493c"))
			var ink := Color("#e8d3a6") if i == cursor else Color("#819889")
			draw_string(ThemeDB.fallback_font, Vector2(x, size.y - 4), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink)
		_draw_quote_line(false, Color("#67e1ba"))
		_draw_quote_line(true, Color("#e9b776"))
		draw_string(ThemeDB.fallback_font, Vector2(size.x - 66.0, 15.0), "Bid", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#67e1ba"))
		draw_string(ThemeDB.fallback_font, Vector2(size.x - 32.0, 15.0), "Ask", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#e9b776"))

	func _draw_quote_line(ask: bool, color: Color) -> void:
		var points := PackedVector2Array()
		for i in range(cursor + 1):
			var prices: Vector2i = ForexSession.QUOTES[i]
			var normalized := (float(prices.y if ask else prices.x) - 10797.0) / 17.0
			points.append(Vector2(13.0 + (size.x - 83.0) * float(i) / 2.0, 24.0 + (size.y - 44.0) * (1.0 - normalized)))
		if points.size() > 1:
			draw_polyline(points, color, 2.2, true)
		for point in points:
			draw_circle(point, 3.0, color)

	func _draw_mobile() -> void:
		var ink := Color("#a8b3c3")
		var gold := Color("#f6c64d")
		var grid := Color("#293340")
		var names := [tr("TX_OPEN"), tr("TX_NEWS"), tr("TX_UPDATE")]
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), Color("#161d28"))
		if cursor < 0:
			draw_line(Vector2(45,103), Vector2(size.x-45,103), grid, 2.)
		for j in 3:
			var x := 52. + (size.x - 104.) * j * .5
			var tint := gold if cursor == j else ink
			draw_string(font, Vector2(x-51, size.y-12), names[j], HORIZONTAL_ALIGNMENT_CENTER, 102, 13, tint)
			if cursor < 0:
				var offset := 0 if j == 0 else int(ForexSession.BULLETINS[j-1].offset)
				draw_string(font, Vector2(x-48,75), "+%02d" % offset, HORIZONTAL_ALIGNMENT_CENTER, 96, 18, ink)
				draw_circle(Vector2(x,103),5.,gold,true,-1.,true)
			else:
				draw_line(Vector2(x,14), Vector2(x,size.y-34), grid)
		if cursor < 0:
			draw_string(font, Vector2(0,30), tr("TX_WAIT"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, gold)
			return
		for j in 5:
			var y := 16 + j*(size.y-55.)/4.
			draw_line(Vector2(0,y), Vector2(size.x,y), grid)
		for ask_side in [false, true]:
			var color := Color("#f95971") if ask_side else Color("#12c994")
			var points := PackedVector2Array()
			for i in cursor+1:
				var q: Vector2i = ForexSession.QUOTES[i]
				var value := q.y if ask_side else q.x
				var y := 16. + (10815. - value) / 18. * (size.y - 55.)
				points.append(Vector2(52. + (size.x - 104.)*i*.5, y))
			if points.size() > 1:
				draw_polyline(points, color, 2.2, true)
			for point in points:
				draw_circle(point, 4.,color,true,-1.,true)
