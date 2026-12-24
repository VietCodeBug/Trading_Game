extends PanelContainer
## Contextual hints only. The world owns the bindings and work progress.
const GOLD := Color("#ffcf65")
const MINT := Color("#59e3be")
const INK := Color("#131b2b")
var row := HBoxContainer.new()
var hud: CanvasLayer


func setup(owner_hud: CanvasLayer) -> void:
	hud = owner_hud
	name = "InteractPromptPill"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	grow_horizontal = GROW_DIRECTION_BOTH
	grow_vertical = GROW_DIRECTION_BEGIN
	var shell: StyleBoxFlat = hud._flat_style(Color("#121b2bf7"), 17, Color("#506074"), 1, 12, 9)
	shell.shadow_size = 6
	shell.shadow_offset = Vector2(0, 4)
	shell.shadow_color = Color("#06091266")
	add_theme_stylebox_override("panel", shell)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	hide()


func place(water: bool) -> void:
	offset_left = 0
	offset_right = 0
	offset_bottom = -136 if water else -84
	offset_top = offset_bottom


func present(message: String, target: String) -> void:
	visible = not message.is_empty()
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	if not visible:
		return
	var shift = hud.world.street_shift if target == "street_shift" else null
	var progress: bool = shift != null and shift.active and shift.cleaned < shift.SPOTS.size()
	var actions := message.split("|", false)
	for i in actions.size():
		var action := actions[i].strip_edges()
		var end := action.find("]")
		if action.begins_with("[") and end > 1:
			_key(action.substr(1, end - 1), i == 0)
			action = action.substr(end + 1).strip_edges()
		if shift != null:
			var icon := Control.new()
			icon.custom_minimum_size = Vector2(38, 40)
			icon.mouse_filter = MOUSE_FILTER_IGNORE
			row.add_child(icon)
			icon.draw.connect(_broom.bind(icon))
		if progress:
			action = action.get_slice(" · ", 0)
		var title: Label = hud._make_label(action, 17 if i == 0 else 15, Color("#fff6df") if i == 0 else Color("#c6d4e2"), hud.font_bold)
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(title)
		if i + 1 < actions.size() or progress:
			var divider := VSeparator.new()
			divider.mouse_filter = MOUSE_FILTER_IGNORE
			row.add_child(divider)
	if progress:
		_progress(shift.cleaned, shift.SPOTS.size())


func _key(text: String, primary: bool) -> void:
	var key: Label = hud._make_label(text, 19 if primary else 15, INK, hud.font_black)
	var cap: StyleBoxFlat = hud._flat_style(GOLD if primary else Color("#c1d5e6"), 9, Color.TRANSPARENT, 0, 10, 3)
	cap.border_color = Color("#be792d") if primary else Color("#708da7")
	cap.border_width_bottom = 4
	cap.content_margin_bottom = 7
	key.add_theme_stylebox_override("normal", cap)
	key.custom_minimum_size = Vector2(38, 38)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(key)


func _progress(done: int, total: int) -> void:
	var stack := VBoxContainer.new()
	stack.mouse_filter = MOUSE_FILTER_IGNORE
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(stack)
	var label: Label = hud._make_label("%d / %d" % [done, total], 14, MINT, hud.font_black)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(label)
	var bars := HBoxContainer.new()
	bars.mouse_filter = MOUSE_FILTER_IGNORE
	stack.add_child(bars)
	for i in total:
		var bar := Panel.new()
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		bar.custom_minimum_size = Vector2(18, 6)
		bar.add_theme_stylebox_override("panel", hud._flat_style(MINT if i < done else Color("#43576b"), 3, Color.TRANSPARENT, 0, 0, 0))
		bars.add_child(bar)


func _broom(icon: Control) -> void:
	icon.draw_circle(Vector2(19,20), 19, Color("#20434a"), true, -1, true)
	icon.draw_line(Vector2(17,22), Vector2(29,6), Color("#ffebc3"), 4, true)
	icon.draw_colored_polygon(PackedVector2Array([Vector2(14,17),Vector2(23,23),Vector2(17,35),Vector2(4,26)]), GOLD)
	for i in 3:
		icon.draw_line(Vector2(7+i*4,28+i*3), Vector2(11+i*4,23+i*3), Color("#d88a39"), 1.5, true)
	icon.draw_line(Vector2(13,17),Vector2(24,24), MINT, 4, true)
	for p in [Vector2(10,10), Vector2(30,26)]:
		icon.draw_line(p-Vector2(0,4),p+Vector2(0,4), MINT, 2, true)
		icon.draw_line(p-Vector2(3,0),p+Vector2(3,0), MINT, 2, true)
