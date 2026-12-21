extends Control
## Presentation only. The HUD owns input, typewriter timing and choice callbacks.

signal chosen(index: int)
signal reveal_requested

const PAPER := Color("#fff9ea")
const INK := Color("#26272b")
const SMOKE := Color("#231f1ddc")
const BENEFITS := [
	["food", "SHOP_FOOD", "#e1f3e7", "#245936"],
	["drink", "SHOP_DRINK", "#e3effc", "#234e79"],
	["mood", "SHOP_MOOD", "#fff0ce", "#78551d"],
]

var speech := PanelContainer.new()
var subtitle := Label.new()
var badge := Label.new()
var replies := VBoxContainer.new()
var hint := Label.new()
var _tail := Polygon2D.new()
var _regular: Font
var _strong: Font
var _speaker: Node3D
var _accent: Color
var _rows: Array[Dictionary] = []


func setup(regular: Font, strong: Font) -> void:
	_regular = regular
	_strong = strong
	name = "StreetDialogue"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()
	_tail.polygon = PackedVector2Array([Vector2(0, -15), Vector2(22, 7), Vector2(0, 8)])
	_tail.color = PAPER
	add_child(_tail)
	speech.name = "Speech"
	speech.add_theme_stylebox_override("panel", _paper(PAPER, 16, 22, 20))
	speech.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			reveal_requested.emit()
	)
	add_child(speech)
	_type(subtitle, 20, INK)
	subtitle.add_theme_constant_override("line_spacing", 4)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	speech.add_child(subtitle)
	_type(badge, 15, Color.WHITE, true)
	badge.name = "Speaker"
	add_child(badge)
	replies.name = "Replies"
	replies.add_theme_constant_override("separation", 9)
	add_child(replies)
	_type(hint, 14, Color.WHITE)
	var hint_paper := _paper(Color("#19191bdc"), 6, 10, 4)
	hint_paper.shadow_size = 0
	hint.add_theme_stylebox_override("normal", hint_paper)
	add_child(hint)


func _paper(color: Color, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_y
	style.content_margin_bottom = pad_y
	style.shadow_color = Color(0.10, 0.07, 0.05, .24)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 4)
	return style


func _type(label: Label, pixels: int, color: Color, strong := false) -> void:
	label.add_theme_font_override("font", _strong if strong else _regular)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = MOUSE_FILTER_IGNORE


func present(title: String, accent: Color, text: String, choices: Array[Dictionary], speaker: Node3D) -> void:
	_speaker = speaker
	_accent = accent.darkened(.42) if accent.get_luminance() > .40 else accent
	badge.text = title.to_upper()
	var tag := _paper(_accent, 6, 13, 6)
	tag.shadow_size = 3
	tag.shadow_offset = Vector2(0, 2)
	badge.add_theme_stylebox_override("normal", tag)
	badge.reset_size()
	subtitle.text = text
	for child in replies.get_children():
		replies.remove_child(child)
		child.queue_free()
	_rows.clear()
	for i in choices.size():
		_add_reply(i, choices[i])
	_highlight(0)
	var keys := "1" if choices.size() == 1 else "1–%d" % choices.size()
	hint.text = tr("SHOP_KEYS").format({"keys": keys})
	hint.reset_size()
	show()
	_place()


func _add_reply(index: int, choice: Dictionary) -> void:
	var card := PanelContainer.new()
	card.name = "Reply%d" % (index + 1)
	replies.add_child(card)
	var inset := MarginContainer.new()
	inset.mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED
	for edge in ["left", "right", "top", "bottom"]:
		inset.add_theme_constant_override("margin_" + edge, 17 if edge in ["left", "right"] else 12)
	card.add_child(inset)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	inset.add_child(column)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	column.add_child(line)
	var number := Label.new()
	_type(number, 17, INK)
	number.text = "[%d]" % (index + 1)
	line.add_child(number)
	var title := Label.new()
	_type(title, 18, INK)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.text = choice.get("caption", choice.label)
	line.add_child(title)
	var labels := [title]
	if choice.has("offer"):
		var offer: Dictionary = choice.offer
		var price := Label.new()
		_type(price, 18, INK, true)
		price.text = "$%d" % offer.cost
		line.add_child(price)
		labels.append(price)
		var chips := HFlowContainer.new()
		chips.name = "Effects"
		chips.add_theme_constant_override("h_separation", 7)
		column.add_child(chips)
		for stat in BENEFITS:
			var amount: int = offer[stat[0]]
			if amount <= 0:
				continue
			var chip := Label.new()
			chip.name = stat[0]
			_type(chip, 14, Color(stat[3]))
			chip.text = tr(stat[1]).format({"value": amount})
			var tint := _paper(Color(stat[2]), 5, 8, 3)
			tint.shadow_size = 0
			tint.shadow_offset = Vector2.ZERO
			chip.add_theme_stylebox_override("normal", tint)
			chips.add_child(chip)
	# Keep the whole card clickable including price and effects.
	var hit := Button.new()
	hit.name = "Choose"
	hit.accessibility_name = choice.label
	hit.focus_mode = FOCUS_NONE
	hit.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed"]:
		hit.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	hit.pressed.connect(func() -> void: chosen.emit(index))
	hit.mouse_entered.connect(_highlight.bind(index))
	card.add_child(hit)
	_rows.append({"card": card, "number": number, "labels": labels})


func _highlight(index: int) -> void:
	for i in _rows.size():
		var row := _rows[i]
		var active := i == index
		var style := _paper(Color("#fffefd") if active else SMOKE, 10, 0, 0)
		style.border_color = _accent if active else Color("#ffffff3d")
		style.set_border_width_all(0 if active else 1)
		style.border_width_left = 6 if active else 1
		row.card.add_theme_stylebox_override("panel", style)
		row.number.add_theme_color_override("font_color", Color("#656361") if active else Color("#ccc7c0"))
		for label in row.labels:
			label.add_theme_color_override("font_color", INK if active else Color("#fffdfa"))


func _process(_delta: float) -> void:
	if visible:
		_place()


func _place() -> void:
	# Keep the head clear when the player approaches from either end of the counter.
	var face := size * Vector2(.5, .55)
	var camera := get_viewport().get_camera_3d()
	var anchored := camera != null and is_instance_valid(_speaker)
	if anchored:
		var mouth := _speaker.global_position + Vector3.UP * 1.53
		if camera.is_position_behind(mouth):
			anchored = false
		else:
			var projected := camera.unproject_position(mouth)
			anchored = get_viewport_rect().has_point(projected)
			if anchored:
				face = projected
	var margin := maxf(20., size.x * .052)
	var reflected := face.x < size.x * .465
	var max_width := size.x * .415
	speech.size = Vector2(minf(404, max_width), 0)
	replies.size = Vector2(minf(446, max_width), 0)
	# If the actor is near a screen edge, stack both panels on the free side.
	var shared_side := absf(face.x - size.x * .5) > size.x * .152
	var answers_at_left := reflected != shared_side
	var x := margin if answers_at_left else size.x - margin - replies.size.x
	replies.position = Vector2(x, size.y - replies.size.y - 78).round()
	hint.position = replies.position + Vector2(2, replies.size.y + 10)
	var bottom := replies.position.y - 34 if shared_side else size.y - 50
	var y := clampf(face.y - speech.size.y * .76, 48, maxf(48, bottom - speech.size.y))
	var start := maxf(margin, face.x - speech.size.x - size.x * .095)
	if reflected:
		start = minf(size.x - margin - speech.size.x, face.x + size.x * .095)
	speech.position = Vector2(start, y).round()
	badge.position = speech.position + Vector2(20, -badge.size.y * .5)
	_tail.visible = anchored
	_tail.scale.x = -1.0 if reflected else 1.0
	_tail.position = speech.position + Vector2(1 if reflected else speech.size.x - 1, speech.size.y * .76)
