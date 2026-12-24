extends TextureRect
## Weather and survival stickers, row-major on a three-column sheet.
const SHEET := preload("res://game/assets/ui/status.png")
var _cell := -1

func _init(index: int, side: int) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2.ONE * side
	size_flags_vertical = SIZE_SHRINK_CENTER
	select(index)


func select(index: int) -> void:
	if index == _cell:
		return
	_cell = index
	var tile := AtlasTexture.new()
	tile.atlas = SHEET
	var edge := SHEET.get_width() / 3.0
	tile.region = Rect2(index % 3 * edge, floori(index / 3.) * edge, edge, edge)
	tile.filter_clip = true
	texture = tile
