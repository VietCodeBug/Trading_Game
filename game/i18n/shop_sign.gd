extends Label3D
## Single-line lettering on a fixed panel. Always fit from the original scale,
## including after a longer translation has been displayed.

var _message: StringName
var _values: Dictionary
var _width: float


func _init(message: StringName, width: float, size: int, tint: Color, values := {}) -> void:
	_message = message
	_values = values
	_width = width
	font_size = size
	modulate = tint
	outline_size = 1
	outline_modulate = Color("#080d14")


func _notification(what: int) -> void:
	if what == NOTIFICATION_READY or (what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready()):
		text = tr(_message).format(_values)
		var face := font if font else ThemeDB.fallback_font
		var pixels := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		pixel_size = minf(.004, _width / maxf(1.0, pixels + 2 * outline_size))
