extends Control
## Shared navigation for the stock market and the read-only currency journal.
var journal: bool
var hud: CanvasLayer
var stocks: Button
var forex: Button
var icon: Texture2D


func setup(host: CanvasLayer, in_journal: bool) -> void:
	hud = host
	journal = in_journal
	custom_minimum_size.y = 50
	icon = hud._load_phone_icon_texture("tradex.svg")
	stocks = _tab("TX_STOCKS", "invest", -218, -124, not journal)
	if hud._forex:
		forex = _tab("EUR/USD", "forex", -122, -43, journal)
		forex.tooltip_text = "TX_JOURNAL"


func _tab(caption: String, screen: String, left: int, right: int, active: bool) -> Button:
	var b := Button.new()
	b.text = caption
	b.focus_mode = FOCUS_NONE
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_override("font", hud.font_bold)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color("#f6c64d") if active else Color("#f2f5fa"))
	for state in ["hover", "pressed"]:
		b.add_theme_stylebox_override(state, hud._flat_style(Color("#1b232f"), 7, Color.TRANSPARENT, 0, 0, 0))
	add_child(b)
	b.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	b.offset_left = left
	b.offset_right = right
	b.offset_top = 4
	b.offset_bottom = 44
	b.pressed.connect(hud._open_phone_screen.bind(screen))
	return b


func _draw() -> void:
	draw_texture_rect(icon, Rect2(10,7,36,36), false)
	draw_string(hud.font_bold, Vector2(48,32), "TradeX", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#f2f5fa"))
	draw_rect(Rect2(0,48,size.x,1), Color("#293340"))
	draw_rect(Rect2(size.x-(105 if journal else 193),46,45,3), Color("#f6c64d"))
	if forex:
		draw_string(hud.font_bold, Vector2(size.x-45,28), "DEMO", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f6c64d"))
