extends Control
## Small vector glyphs shared by the street HUD.
const INK := Color("#121b2b")
const GOLD := Color("#ffcf65")
const MINT := Color("#59e3be")
var kind: String
var accent: Color


func _init(symbol: String, side: int, tint: Color = GOLD) -> void:
	kind = symbol
	accent = tint
	custom_minimum_size = Vector2.ONE * side
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, size / 24.)
	match kind:
		"food":
			draw_circle(Vector2(12,11), 9, GOLD, true, -1, true)
			draw_rect(Rect2(2,12,20,9), INK)
			draw_line(Vector2(4,14),Vector2(20,14),MINT,3,true)
			draw_line(Vector2(5,19),Vector2(19,19),GOLD,4,true)
			draw_line(Vector2(8,7),Vector2(11,6),Color.WHITE,2,true)
		"water":
			draw_colored_polygon(PackedVector2Array([Vector2(12,1),Vector2(5,12),Vector2(19,12)]),accent)
			draw_circle(Vector2(12,14),7.5,accent,true,-1,true)
			draw_arc(Vector2(12,14),4,1.7,3.,8,Color.WHITE,2,true)
		"wc":
			draw_line(Vector2(4,4),Vector2(4,12),accent,5,true)
			draw_line(Vector2(4,12),Vector2(21,12),accent,3,true)
			draw_arc(Vector2(13,11),6,0,PI,12,accent,4,true)
			draw_line(Vector2(7,21),Vector2(15,21),accent,3,true)
		"mood":
			draw_circle(Vector2(12,12),10,MINT,true,-1,true)
			for x in [8,16]:
				draw_circle(Vector2(x,10),1.6,INK)
			draw_arc(Vector2(12,12),5,.35,2.8,10,INK,2,true)
		"wallet":
			draw_colored_polygon(PackedVector2Array([Vector2(2,8),Vector2(17,1),Vector2(20,9)]),MINT)
			draw_rect(Rect2(1,7,20,14), GOLD)
			draw_rect(Rect2(13,11,10,7), Color("#bc6737"))
			draw_circle(Vector2(16,14.5),1.6,Color.WHITE,true,-1,true)
		_:
			draw_circle(Vector2(12,12),11,accent,true,-1,true)
			if kind == "warning":
				draw_line(Vector2(12,5),Vector2(12,13),INK,3,true)
				draw_circle(Vector2(12,17),1.6,INK)
			else:
				draw_polyline(PackedVector2Array([Vector2(6,12),Vector2(10,16),Vector2(18,8)]),INK,2.6,true)
