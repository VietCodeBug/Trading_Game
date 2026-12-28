extends ColorRect
## Pause the whole city, including in-flight parcels, until a slot is chosen.
signal chosen(slot: String)
const Store := preload("res://game/save/campaign_store.gd")
const Market := preload("res://game/trading/spot_market.gd")
const INK := Color("#203140")
const PAPER := Color("#f6edd9")
const RUST := Color("#993d30")

var old_mouse: Input.MouseMode
var was_paused: bool


func present(hud: CanvasLayer, saves: Store) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color = Color("#06131edb")
	old_mouse = Input.mouse_mode
	was_paused = get_tree().paused
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	var sheet := PanelContainer.new()
	sheet.custom_minimum_size.x = 574
	sheet.add_theme_stylebox_override("panel",hud._flat_style(PAPER,6,Color("#dbc590"),2,28,22))
	center.add_child(sheet)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",14)
	sheet.add_child(column)
	column.add_child(hud._make_label("MARGIN BAY     /     "+tr("SAVE_PICK"),21,INK,hud.font_black))
	column.add_child(hud._make_label("SAVE_CONFIRM",16,RUST,hud.font_bold))
	for slot in [Store.MANUAL, Store.AUTO]:
		var data := saves.read(slot)
		if data.is_empty():
			continue
		var p: Dictionary = data.player
		var row := HBoxContainer.new()
		column.add_child(HSeparator.new())
		column.add_child(row)
		var details := VBoxContainer.new()
		details.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(details)
		var heading := tr("SAVE_MANUAL" if slot == Store.MANUAL else "SAVE_AUTO")
		if saves.latest[slot].seq == saves.sequence:
			heading += "   ·   " + tr("SAVE_NEWEST")
		details.add_child(hud._make_label(heading,15,Color("#30614d"),hud.font_black))
		var line := tr("SAVE_INFO") % [p.day_number,Market.time_label(int(p.game_minutes)),p.cash]
		details.add_child(hud._make_label(line,20,INK,hud.font_bold))
		var load_button: Button = hud._make_button("SAVE_ACCEPT",16,44)
		load_button.name = slot
		load_button.custom_minimum_size.x = 126
		hud._style_button(load_button,true,Color("#4f9377"))
		load_button.pressed.connect(_choose.bind(slot))
		row.add_child(load_button)
	var cancel: Button = hud._make_button(tr("SAVE_CANCEL")+"   [Esc]",15,38)
	cancel.pressed.connect(dismiss)
	column.add_child(cancel)


func _choose(slot: String) -> void:
	dismiss()
	chosen.emit(slot)


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		dismiss()


func dismiss() -> void:
	hide()
	get_tree().paused = was_paused
	Input.mouse_mode = old_mouse
	queue_free()
