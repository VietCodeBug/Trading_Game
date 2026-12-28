extends RefCounted

signal changed
signal bulletin_published(index: int)
signal fill_recorded(fill: Dictionary)

const SAVE_PATH := "user://district_a_forex.json"
const VERSION := 1
const INITIAL_BALANCE := 2000
const FEE := 5
const QUOTES := [Vector2i(10800, 10802), Vector2i(10811, 10813), Vector2i(10802, 10804)]
const BULLETINS := [
	{
		"id": "rumb_headline", "offset": 5, "source": "Đài Margin Bay · họp báo trực tiếp",
		"title": "Rumb nói áp thuế lên toàn bộ hàng nhập…",
		"body": "Micro tắt đúng giữa câu. Đài đang đợi văn bản ký để xác nhận phạm vi.",
	},
	{
		"id": "rumb_canteen_signed", "offset": 35, "source": "Ban quản lý căn tin · văn bản ký",
		"title": "Đính chính · Thuế chỉ áp cho máy bán nước tầng hai",
		"body": "Phụ lục ghi đúng một máy. Máy vẫn chỉ nhận tiền lẻ và từ chối bình luận về EUR/USD.",
	},
]

var session_id := ""
var start_minute := 0
var clock_minute := 0
var quote_index := 0
var balance := INITIAL_BALANCE
var position: Dictionary = {}
var fills: Array[Dictionary] = []
var _save_path: String
var campaign_managed := false


func _init(path := SAVE_PATH) -> void:
	_save_path = path


func has_session() -> bool:
	return not session_id.is_empty()


func can_replay() -> bool:
	return quote_index == BULLETINS.size() and position.is_empty()


func start(at_minute: int, replay := false) -> bool:
	if has_session() and (not replay or not can_replay()):
		return false
	session_id = "rumb-%d-%d" % [int(Time.get_unix_time_from_system() * 1000), Time.get_ticks_usec()]
	start_minute = at_minute
	clock_minute = at_minute
	quote_index = 0
	balance = INITIAL_BALANCE
	position.clear()
	fills.clear()
	_save()
	changed.emit()
	return true


func quote() -> Vector2i:
	return QUOTES[quote_index]


func advance_to(at_minute: int) -> void:
	if not has_session() or at_minute <= clock_minute:
		return
	var first_new := quote_index
	var limit_fill: Dictionary = {}
	while quote_index < BULLETINS.size():
		var event_minute := start_minute + int(BULLETINS[quote_index].offset)
		if event_minute > at_minute:
			break
		quote_index += 1
		clock_minute = event_minute
		var reason := _triggered_limit()
		if not reason.is_empty():
			limit_fill = _close(reason)
	clock_minute = at_minute
	if quote_index < BULLETINS.size() or first_new != quote_index or not position.is_empty():
		_save()
	if first_new != quote_index:
		changed.emit()
		for i in range(first_new, quote_index):
			bulletin_published.emit(i)
	if not limit_fill.is_empty():
		fill_recorded.emit(limit_fill)


func open_position(side: int, stop: int, target := 0) -> String:
	if not has_session():
		return "Bắt đầu phiên tập trước khi đặt lệnh."
	if not position.is_empty():
		return "Đóng vị thế hiện tại trước khi mở lệnh mới."
	if side != 1 and side != -1:
		return "Chiều lệnh không hợp lệ."
	var current := quote()
	var error := _validate_limits(side, stop, target)
	if not error.is_empty():
		return error
	var entry := current.y if side == 1 else current.x
	var margin := margin_for(entry)
	if balance < margin + FEE:
		return "Số dư demo không đủ ký quỹ và phí vào lệnh."

	var uid := "%s-%d" % [session_id, fills.size() + 1]
	position = {"id": uid, "side": side, "entry": entry, "stop": stop, "target": target, "margin": margin}
	balance -= FEE
	var fill := _append_fill("entry", entry, "manual", -FEE)
	_save()
	changed.emit()
	fill_recorded.emit(fill)
	return ""


func close_position() -> String:
	if position.is_empty():
		return "Hiện không có vị thế để đóng."
	var fill := _close("manual")
	_save()
	changed.emit()
	fill_recorded.emit(fill)
	return ""


func update_limits(stop: int, target: int) -> String:
	if position.is_empty():
		return "Mở vị thế trước khi đặt chốt lời hoặc cắt lỗ."
	var error := _validate_limits(int(position.side), stop, target)
	if not error.is_empty():
		return error
	position["stop"] = stop
	position["target"] = target
	_save()
	changed.emit()
	return ""


func _validate_limits(side: int, stop: int, target: int) -> String:
	var exit_price := quote().x if side == 1 else quote().y
	if stop < 0 or (stop > 0 and (stop - exit_price) * side >= 0):
		return "Cắt lỗ Long phải dưới Bid. Cắt lỗ Short phải trên Ask."
	if target < 0 or (target > 0 and (target - exit_price) * side <= 0):
		return "Chốt lời Long phải trên Bid. Chốt lời Short phải dưới Ask."
	return ""


func _triggered_limit() -> String:
	if position.is_empty():
		return ""
	var side := int(position.side)
	var exit_price := quote().x if side == 1 else quote().y
	var stop := int(position.stop)
	var target := int(position.target)
	if stop > 0 and (exit_price - stop) * side <= 0:
		return "stop"
	if target > 0 and (exit_price - target) * side >= 0:
		return "target"
	return ""


func _close(reason: String) -> Dictionary:
	var exit_quote := quote().x if int(position.side) == 1 else quote().y
	# With a size of 100 EUR, one pip of movement is one USD cent.
	var price_pnl := (exit_quote - int(position.entry)) * int(position.side)
	balance += price_pnl - FEE
	var fill := _append_fill("exit", exit_quote, reason, price_pnl - 2 * FEE)
	fill["price_pnl"] = price_pnl
	position.clear()
	return fill


func _append_fill(kind: String, price: int, reason: String, net: int) -> Dictionary:
	var fill := {
		"id": "%s-%s" % [position.id, kind], "minute": clock_minute, "kind": kind,
		"quote": quote_index, "side": position.side, "entry": position.entry, "price": price,
		"stop": position.stop, "target": position.target, "reason": reason, "fee": FEE, "net": net, "balance": balance,
	}
	fills.append(fill)
	return fill


func load_saved() -> bool:
	if not FileAccess.file_exists(_save_path):
		return false
	return restore(JSON.parse_string(FileAccess.get_file_as_string(_save_path)))


func restore(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != VERSION:
		return false
	for key in ["start", "clock", "quote", "balance"]:
		var value: Variant = data.get(key)
		if not (value is int or value is float):
			return false
	var loaded_id := str(data.get("session_id", ""))
	var initial := int(data.get("start", -1))
	var current := int(data.get("clock", -1))
	var cursor := int(data.get("quote", -1))
	var saved_position: Variant = data.get("position")
	var saved_fills: Variant = data.get("fills")
	if loaded_id.is_empty() or initial < 0 or current < initial or not saved_position is Dictionary or not saved_fills is Array:
		return false
	var expected := 0
	for news: Dictionary in BULLETINS:
		if initial + int(news.offset) <= current:
			expected += 1
	if cursor != expected or not _valid_trade_log(saved_position, saved_fills):
		return false
	session_id = loaded_id
	start_minute = initial
	clock_minute = current
	quote_index = cursor
	balance = int(data.balance)
	position = saved_position
	if not position.is_empty() and not position.has("target"):
		position["target"] = 0
	fills.assign(saved_fills)
	return true


func _valid_trade_log(saved_position: Dictionary, saved_fills: Array) -> bool:
	if not saved_position.is_empty():
		if absf(float(saved_position.get("side", 0))) != 1.0:
			return false
		for field in ["id", "entry", "stop", "margin"]:
			if not saved_position.has(field):
				return false
	for fill: Variant in saved_fills:
		if not fill is Dictionary:
			return false
		for field in ["id", "minute", "kind", "quote", "side", "entry", "price", "stop", "reason", "fee", "net", "balance"]:
			if not fill.has(field):
				return false
		if fill.kind not in ["entry", "exit"] or (fill.kind == "exit" and not fill.has("price_pnl")):
			return false
	return true


func snapshot() -> Dictionary:
	return {
		"version": VERSION, "session_id": session_id, "start": start_minute,
		"clock": clock_minute, "quote": quote_index, "balance": balance,
		"position": position, "fills": fills,
	}


func _save() -> void:
	if campaign_managed:
		return
	var temp_path := _save_path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_warning("Could not write District A forex session")
		return
	file.store_string(JSON.stringify(snapshot()))
	file.close()
	if DirAccess.rename_absolute(temp_path, _save_path) != OK:
		push_warning("Could not replace District A forex session save")


static func margin_for(price: int) -> int:
	# At 100 EUR, the notional in USD cents is the integer quote. Leverage is 10×.
	return ceili(price / 10.0)


static func format_quote(pips: int) -> String:
	return "%d,%04d" % [floori(pips / 10000.0), pips % 10000]


static func format_money(cents: int) -> String:
	var amount := absi(cents)
	return "%s$%d,%02d" % ["−" if cents < 0 else "", floori(amount / 100.0), amount % 100]


static func format_clock(minutes: int) -> String:
	var minute_of_day := minutes % 1440
	return "N%d · %02d:%02d" % [floori(minutes / 1440.0) + 1, floori(minute_of_day / 60.0), minute_of_day % 60]
