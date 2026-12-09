extends Node3D

const COLLISION_FILE := "res://game/room/collision.json"
const ITEMS := [
	["Máy tính cũ", Vector3(-.62,0,-2.84), "Chiếc quạt kêu trước cả khi màn hình sáng."],
	["Giường của Ian", Vector3(-3.28,0,-2.08), "Một bên đệm đã lún theo đúng dáng người."],
	["Tủ lạnh", Vector3(3.60,0,-2.43), "Tiền thuê nhà đến hạn thứ Sáu. Bên trong còn một lát bánh mì."],
	["Cửa ra hành lang", Vector3(2.24,0,3.43), "Tầng dưới có bảng tuyển người làm theo ca."]
]
var hint: Label
var detail: Label
var current_item := -1
var note_timer := 0.0
@onready var ian: CharacterBody3D = $Ian

func _ready() -> void:
	build_collisions()
	light_room()
	build_hud()

func build_collisions() -> void:
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string(COLLISION_FILE))
	for entry: Dictionary in data:
		var p: Array = entry.center
		var dims: Array = entry.size
		var solid := StaticBody3D.new()
		solid.name = entry.name
		add_child(solid,true)
		solid.position = Vector3(p[0],p[1],p[2])
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3(dims[0],dims[1],dims[2])
		var collider := CollisionShape3D.new()
		collider.shape = box_shape
		solid.add_child(collider)

func light_room() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#729cb5")
	sky_mat.sky_horizon_color = Color("#f3d7ae")
	sky_mat.ground_horizon_color = Color("#e0cab2")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e5ded8")
	env.ambient_light_energy = .64
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_intensity = 2.1
	env.ssao_radius = .35
	env.ssao_light_affect = .45
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.position = Vector3(-2.2,4.1,-8.4)
	sun.look_at(Vector3(0,.3,0))
	sun.light_energy = 1.6
	sun.light_color = Color("#ffe2b2")
	sun.light_angular_distance = .70
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 23
	var fill := OmniLight3D.new()
	add_child(fill)
	fill.position = Vector3(1.32,2.62,1.44)
	fill.omni_range = 7.5
	fill.light_energy = .92
	fill.light_color = Color("#ffeddb")
	var window := OmniLight3D.new()
	add_child(window)
	window.position = Vector3(-1.65,2.14,-2.84)
	window.omni_range = 5.6
	window.light_energy = .65
	window.light_color = Color("#dbeaff")

func text_label(content: String, size_value: int, ink: Color) -> Label:
	var l := Label.new()
	l.text = content
	l.add_theme_font_size_override("font_size",size_value)
	l.add_theme_color_override("font_color",ink)
	l.add_theme_constant_override("shadow_outline_size",3)
	l.add_theme_color_override("font_shadow_color",Color("#17252ac0"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := Control.new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := text_label("BROKE TRADER",23,Color("#fff0d9"))
	hud.add_child(title)
	title.position = Vector2(28,20)
	var caption := text_label("PHÒNG TRỌ CỦA IAN  /  SÁNG NGÀY 01",13,Color("#f7e8cb"))
	hud.add_child(caption)
	caption.position = Vector2(29,53)
	var panel := PanelContainer.new()
	hud.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_top = -65
	panel.offset_bottom = -22
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#28332ff2")
	style.set_corner_radius_all(6)
	style.content_margin_left = 16
	style.content_margin_right = 16
	panel.add_theme_stylebox_override("panel",style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint = text_label("",16,Color("#f3e8d4"))
	panel.add_child(hint)
	detail = text_label("",18,Color("#ffedcc"))
	hud.add_child(detail)
	detail.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.offset_left = -520
	detail.offset_right = 520
	detail.offset_top = -126
	detail.offset_bottom = -85

func _process(delta: float) -> void:
	var nearest := -1
	var distance := 1.66
	for i in ITEMS.size():
		var dest: Vector3 = ITEMS[i][1]
		var d := ian.global_position.distance_to(dest)
		if d < distance:
			nearest = i
			distance = d
	if nearest != current_item:
		note_timer = 0
	current_item = nearest
	note_timer = maxf(0,note_timer-delta)
	detail.visible = note_timer>0
	hint.text = "WASD  Đi bộ      Shift  Chạy      Chuột phải / Q E  Xoay góc nhìn      Cuộn  Thu phóng"
	if nearest>=0:
		hint.text = "F   Xem • %s       |       WASD  Di chuyển      Shift  Chạy      Q E  Xoay" % ITEMS[nearest][0]

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inspect") and current_item>=0:
		detail.text = ITEMS[current_item][2]
		note_timer = 4.0

