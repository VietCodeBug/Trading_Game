extends Control
## A passive live report. Time, quotes and the story belong to SpotMarket.
const Market := preload("res://game/trading/spot_market.gd")
const BEAR := preload("res://game/assets/ui/news/butin.svg")
const ROOSTER := preload("res://game/assets/club/rooster.svg")
const CRAB := preload("res://game/assets/club/crab.svg")
const FISH := preload("res://game/assets/club/fish.svg")
const DURATION := 8
const MINT := Color("#55e6b2")
const ROSE := Color("#ff8793")
const LIGHT := Color("#f5f6ff")
const GOLD := Color("#ffd16a")

var story := {}
var reacted := false
var _stamp: Label
var _headline: Label
var _quote: Label
var _delta: Label
var _icon: TextureRect
var _enter: Tween


static func sticker(id: String) -> Texture2D:
	match id.trim_suffix("_TIP").trim_suffix("_OK").trim_suffix("_NO"):
		"BUTIN", "CHAIR", "MAINTENANCE", "RESERVE_LOW", "RESERVE_HIGH": return BEAR
		"RUMB_HEADLINE", "RUMB_CANTEEN_SIGNED", "LUNCH", "FLOUR", "SHELF", "RENT", "BEAN": return ROOSTER
		"ORDERS", "CANCEL", "BULK", "SPEED", "HYPE": return CRAB
		_: return FISH


func setup(hud: CanvasLayer) -> void:
	name = "MarginNewsFlash"
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()
	size = Vector2(374, 112)
	var backing := Panel.new()
	backing.size = size
	backing.mouse_filter = MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = hud._flat_style(Color("#101927f7"), 19, Color("#49586a"), 1, 0, 0)
	style.shadow_color = Color("#090e1b63")
	style.shadow_size = 6
	style.shadow_offset = Vector2(1, 4)
	backing.add_theme_stylebox_override("panel", style)
	add_child(backing)
	var patch := Panel.new()
	patch.position = Vector2(9, 10)
	patch.size = Vector2(92, 92)
	patch.mouse_filter = MOUSE_FILTER_IGNORE
	patch.add_theme_stylebox_override("panel", hud._flat_style(GOLD, 14, Color("#ffe9ae"), 2, 0, 0))
	add_child(patch)
	_icon = TextureRect.new()
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = MOUSE_FILTER_IGNORE
	_icon.position = Vector2(5, 2)
	_icon.size = Vector2(100, 100)
	_icon.pivot_offset = Vector2(50, 87)
	add_child(_icon)
	_stamp = hud._make_label("", 12, GOLD, hud.font_black)
	_stamp.position = Vector2(114, 9)
	add_child(_stamp)
	_headline = hud._make_label("", 17, LIGHT, hud.font_bold)
	_headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_headline.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_headline.position = Vector2(114, 27)
	_headline.size = Vector2(251, 51)
	add_child(_headline)
	_quote = hud._make_label("", 14, LIGHT, hud.font_black)
	_quote.position = Vector2(114, 81)
	add_child(_quote)
	_delta = hud._make_label("", 12, GOLD, hud.font_bold)
	_delta.position = Vector2(114, 82)
	_delta.size.x = 247
	_delta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_delta)


func announce(event: Dictionary) -> void:
	story = event
	_icon.texture = sticker(event.id)
	_format_caption()
	show()
	if _enter:
		_enter.kill()
	position = Vector2(-size.x, 16)
	_icon.rotation = -.22
	_enter = create_tween().set_parallel()
	_enter.tween_property(self, "position:x", 16., .32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_enter.tween_property(_icon, "rotation", 0., .58).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and visible and not story.is_empty():
		_format_caption()


func _format_caption() -> void:
	_stamp.text = "%s    /    MarginNews     %s" % [tr("TX_FLASH"), Market.time_label(story.at)]
	var key := "TX_FLASH_" if str(story.id).begins_with("RUMB_") else "TX_"
	var caption := tr(key + str(story.id))
	# Give the punchline its own line if it fits.
	var font := _headline.get_theme_font("font")
	var split := caption.find(". ")
	if split < 0:
		split = caption.find("… ")
	if split >= 0 and font.get_string_size(caption.substr(split + 2), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x < _headline.size.x:
		caption = caption.left(split + 1) + "\n" + caption.substr(split + 2)
	_headline.text = caption


func refresh(market: Market) -> void:
	if not visible:
		return
	var age := market.minute - int(story.at)
	if age >= DURATION or age < 0:
		hide()
		return
	reacted = age >= Market.REACTION_LAG
	var price := market.price_of(story.sym) if reacted else float(story.price)
	var pct := (price / float(story.price) - 1.) * 100.
	var ink := MINT if pct > 0 else ROSE if pct < 0 else GOLD
	_quote.text = "%s   $%.2f" % [story.sym, price]
	_quote.add_theme_color_override("font_color", ink)
	_delta.text = "%+.2f%%  %s" % [pct, tr("TX_SINCE")] if reacted else tr("TX_AT_RELEASE")
	_delta.add_theme_color_override("font_color", ink)
