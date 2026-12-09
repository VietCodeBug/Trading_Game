class_name RigTestHUD
extends CanvasLayer

var player: RigTestPlayer
var arena: Node

var lbl_status: Label
var lbl_prompt: Label
var prompt_panel: PanelContainer
var inspector_panel: PanelContainer
var btn_toggle_panel: Button

# Greenbound-style Bottom-Center Simulator Hotbar + Water Gauge!
var hotbar_buttons: Array[Button] = []
var lbl_item_hint: Label
var water_panel: PanelContainer
var water_bar: ProgressBar
var lbl_water: Label

# Tabs inside inspector
var tab_buttons: Array[Button] = []
var tab_containers: Array[VBoxContainer] = []

# Tab 1: Controls & Greenbound Viewmodel
var cam_buttons: Array[Button] = []
var chk_greenbound: CheckBox
var chk_hide_head: CheckBox
var chk_bones: CheckBox
var btn_model_swap: Button
var btn_sit_desk: Button

# Tab 2: Real Studio Animations (85 clips + GDD Groups)
var group_buttons: Dictionary = {}
var anim_buttons: Dictionary = {}
var anim_list_box: VBoxContainer
var btn_stop_preview: Button
var active_anim_group := "STUDIO"

var _syncing_ui := false

func setup(target_player: RigTestPlayer, target_arena: Node) -> void:
	player = target_player
	arena = target_arena
	_build_ui()
	if player:
		if not player.state_changed.is_connected(_refresh_ui_state):
			player.state_changed.connect(_refresh_ui_state)
		if player.fp_viewmodel and not player.fp_viewmodel.water_level_changed.is_connected(_on_water_changed):
			player.fp_viewmodel.water_level_changed.connect(_on_water_changed)
	if arena and arena.has_signal("interact_target_changed"):
		arena.connect("interact_target_changed", _on_interact_target_changed)
	_select_tab(0)
	_populate_anim_group("STUDIO")
	_refresh_ui_state()

func _process(_delta: float) -> void:
	if not player or not lbl_status:
		return
	var fps := Engine.get_frames_per_second()
	var cam_names: Array[String] = ["Góc nhìn thứ 3", "Góc nhìn thứ 1 (Greenbound)" if player.greenbound_fp_mode else "Góc nhìn thứ 1 (Full Body)", "Soi cận cảnh"]
	var cam_name: String = cam_names[int(player.camera_mode)]
	var lock_txt := " | Chuột: KHÓA (Tab/Esc)" if player.mouse_locked else ""
	var clip_str := player.rig.current_clip if player.rig.current_clip != "" else player.rig.active_anim_id
	lbl_status.text = "IAN (Model gốc nguyên bản)  |  %d FPS\nCAMERA: %s  |  STUDIO ANIM: %s  |  %.2f m/s%s" % [
		fps,
		cam_name,
		clip_str,
		player.move_speed_cur,
		lock_txt,
	]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if player and player.rig.live_typing_enabled:
			return
		if event.physical_keycode == KEY_H and inspector_panel:
			inspector_panel.visible = not inspector_panel.visible
			if btn_toggle_panel:
				btn_toggle_panel.text = "Ẩn bảng [H]" if inspector_panel.visible else "Mở bảng [H]"

func _on_interact_target_changed(prompt_text: String, _target_id: String) -> void:
	if not prompt_panel or not lbl_prompt:
		return
	prompt_panel.visible = prompt_text != ""
	lbl_prompt.text = prompt_text

func _on_water_changed(cur: float, max_v: float, active: bool) -> void:
	if not water_panel:
		return
	water_panel.visible = active
	if water_bar:
		water_bar.max_value = max_v
		water_bar.value = cur
	if lbl_water:
		lbl_water.text = "water   %.1f / %.1f L   |   Giữ Chuột trái: Đổ nước   |   [R]: Đổ đầy" % [cur, max_v]

func _build_ui() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 1. Top-left compact status banner
	var top_panel := PanelContainer.new()
	top_panel.position = Vector2(16, 14)
	top_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.07, 0.10, 0.14, 0.84), 8))
	top_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_panel)

	var top_vb := VBoxContainer.new()
	top_vb.add_theme_constant_override("separation", 3)
	top_panel.add_child(top_vb)
	top_vb.add_child(_make_label("BROKE TRADER — MARGIN BAY 3D & GREENBOUND ITEM TEST", 14, Color("#7fe8ff")))
	lbl_status = _make_label("Loading...", 12, Color("#dce6f2"))
	top_vb.add_child(lbl_status)

	# 2. Subtle center crosshair dot for 1st-person Greenbound feel
	var cross := ColorRect.new()
	cross.color = Color(1, 1, 1, 0.65)
	cross.custom_minimum_size = Vector2(4, 4)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.offset_left = -2; cross.offset_right = 2; cross.offset_top = -2; cross.offset_bottom = 2
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross)

	# 3. Context interaction prompt
	prompt_panel = PanelContainer.new()
	prompt_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_panel.offset_left = -280; prompt_panel.offset_right = 280
	prompt_panel.offset_top = -152; prompt_panel.offset_bottom = -114
	prompt_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.09, 0.22, 0.30, 0.92), 8, Color("#4fd1ff")))
	prompt_panel.visible = false
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(prompt_panel)
	lbl_prompt = _make_label("", 14, Color("#ffffff"))
	lbl_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_panel.add_child(lbl_prompt)

	# 4. Greenbound-style Water Gauge (visible when holding Water Bucket!)
	water_panel = PanelContainer.new()
	water_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	water_panel.offset_left = -230; water_panel.offset_right = 230
	water_panel.offset_top = -110; water_panel.offset_bottom = -64
	water_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.13, 0.19, 0.88), 8, Color("#5ce1ff")))
	water_panel.visible = false
	water_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(water_panel)

	var wvb := VBoxContainer.new()
	wvb.add_theme_constant_override("separation", 4)
	water_panel.add_child(wvb)
	lbl_water = _make_label("water 4.8 / 6.0 L", 12, Color("#99f0ff"))
	lbl_water.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wvb.add_child(lbl_water)
	water_bar = ProgressBar.new()
	water_bar.min_value = 0.0; water_bar.max_value = 6.0; water_bar.value = 4.8
	water_bar.show_percentage = false
	water_bar.custom_minimum_size = Vector2(0, 10)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color("#46d4ff")
	fill_sb.set_corner_radius_all(4)
	water_bar.add_theme_stylebox_override("fill", fill_sb)
	wvb.add_child(water_bar)

	# 5. Greenbound-style Bottom-Center Indie Hotbar ([1]-[7]) — shifted cleanly clear of right panel!
	var hotbar_panel := PanelContainer.new()
	hotbar_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hotbar_panel.offset_left = 18; hotbar_panel.offset_right = 930
	hotbar_panel.offset_top = -62; hotbar_panel.offset_bottom = -10
	hotbar_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.07, 0.10, 0.14, 0.86), 9, Color(0.32, 0.45, 0.58, 0.7)))
	root.add_child(hotbar_panel)

	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 3)
	hotbar_panel.add_child(hvb)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 4)
	hvb.add_child(hrow)

	for i in GreenboundViewmodel.HOTBAR_ITEMS.size():
		var item: Dictionary = GreenboundViewmodel.HOTBAR_ITEMS[i]
		var b := _make_button("[%d] %s" % [i + 1, item.name])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		b.pressed.connect(func() -> void: player.select_hotbar(idx))
		hrow.add_child(b)
		hotbar_buttons.append(b)

	lbl_item_hint = _make_label("WASD: Đi  |  Shift: Chạy  |  Space: Nhảy  |  C: Cúi  |  V: Đổi Góc nhìn 1 / 3  |  Chuột phải / Tab: Xoay cam", 11, Color("#b8ccde"))
	lbl_item_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hvb.add_child(lbl_item_hint)

	# 6. Toggle right panel button
	btn_toggle_panel = _make_button("Ẩn bảng [H]")
	btn_toggle_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	btn_toggle_panel.offset_left = -130; btn_toggle_panel.offset_right = -14
	btn_toggle_panel.offset_top = 14; btn_toggle_panel.offset_bottom = 40
	btn_toggle_panel.pressed.connect(func() -> void:
		inspector_panel.visible = not inspector_panel.visible
		btn_toggle_panel.text = "Ẩn bảng [H]" if inspector_panel.visible else "Mở bảng [H]"
	)
	root.add_child(btn_toggle_panel)

	# 7. Right-side 2-Tab Clean Studio Panel
	inspector_panel = PanelContainer.new()
	inspector_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	inspector_panel.offset_left = -318; inspector_panel.offset_right = -14
	inspector_panel.offset_top = 46; inspector_panel.offset_bottom = -14
	inspector_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.07, 0.09, 0.13, 0.88), 10, Color(0.25, 0.36, 0.48, 0.7)))
	root.add_child(inspector_panel)

	var main_vb := VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 8)
	inspector_panel.add_child(main_vb)

	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 4)
	main_vb.add_child(tab_bar)
	for i in 2:
		var tb := _make_button(["Điều khiển & Map", "85 Anim Studio"][i])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		tb.pressed.connect(func() -> void: _select_tab(idx))
		tab_bar.add_child(tb)
		tab_buttons.append(tb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_vb.add_child(scroll)

	var tab_host := VBoxContainer.new()
	tab_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(tab_host)

	var t0 := _build_tab_controls()
	var t1 := _build_tab_anims()
	for tc in [t0, t1]:
		tc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_host.add_child(tc)
		tab_containers.append(tc)

func _build_tab_controls() -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)

	vb.add_child(_section_header("1. GÓC NHÌN (PHÍM V)"))
	var cam_row := HBoxContainer.new()
	cam_row.add_theme_constant_override("separation", 4)
	vb.add_child(cam_row)
	for i in 3:
		var b := _make_button(["Thứ 3", "Thứ 1 (Indie)", "Soi cận cảnh"][i])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		b.pressed.connect(func() -> void: player.set_camera_mode(idx as RigTestPlayer.CameraMode))
		cam_row.add_child(b)
		cam_buttons.append(b)

	chk_greenbound = _make_checkbox("Cầm đồ kiểu Greenbound ở góc nhìn 1 (mượt, không vướng tay)", true)
	chk_greenbound.toggled.connect(func(v: bool) -> void:
		if not _syncing_ui: player.set_greenbound_fp_mode(v)
	)
	vb.add_child(chk_greenbound)

	chk_hide_head = _make_checkbox("Ẩn đầu khi bật Full-Body góc nhìn 1", true)
	chk_hide_head.toggled.connect(func(v: bool) -> void:
		if not _syncing_ui: player.set_hide_head_in_fp(v)
	)
	vb.add_child(chk_hide_head)

	chk_bones = _make_checkbox("Hiện khung xương 52 bones [B]", false)
	chk_bones.toggled.connect(func(v: bool) -> void:
		if not _syncing_ui: player.set_debug_bones(v)
	)
	vb.add_child(chk_bones)

	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 4)
	vb.add_child(qrow)
	btn_sit_desk = _make_button("Ngồi bàn Trading")
	btn_sit_desk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_sit_desk.pressed.connect(func() -> void:
		if player.is_seated: player.stand_up_from_desk()
		else: player.sit_at_desk()
	)
	qrow.add_child(btn_sit_desk)
	var btn_reset := _make_button("Reset [R]")
	btn_reset.pressed.connect(func() -> void: player.reset_all())
	qrow.add_child(btn_reset)

	btn_model_swap = _make_button("Model gốc: PBR <-> Shaded")
	btn_model_swap.pressed.connect(func() -> void:
		player.load_character("ian_shaded" if player.current_char_key == "ian" else "ian")
	)
	vb.add_child(btn_model_swap)

	vb.add_child(_section_header("2. CHUYỂN NHANH BẢN ĐỒ"))
	var btn_city := _make_button("Thành phố Margin Bay (5 khu GDD)")
	btn_city.pressed.connect(func() -> void:
		player.release_mouse()
		get_tree().change_scene_to_file("res://game/city/margin_bay_city.tscn")
	)
	vb.add_child(btn_city)

	var btn_gym := _make_button("Phòng Test Grid & Vật cản")
	btn_gym.pressed.connect(func() -> void:
		player.release_mouse()
		get_tree().change_scene_to_file("res://game/rig_test/rig_test.tscn")
	)
	vb.add_child(btn_gym)

	var btn_apt := _make_button("Phòng trọ của Ian (apartment.tscn)")
	btn_apt.pressed.connect(func() -> void:
		player.release_mouse()
		get_tree().change_scene_to_file("res://game/apartment.tscn")
	)
	vb.add_child(btn_apt)
	return vb

func _build_tab_anims() -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)

	vb.add_child(_section_header("85 REAL STUDIO ANIMATIONS (CC0 QUATERNIUS)"))
	btn_stop_preview = _make_button("← Trở về Tự do (WASD Live)")
	btn_stop_preview.pressed.connect(func() -> void: player.stop_preview_anim())
	vb.add_child(btn_stop_preview)

	var grp_grid := GridContainer.new()
	grp_grid.columns = 2
	grp_grid.add_theme_constant_override("h_separation", 4)
	grp_grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(grp_grid)

	var grp_defs := [
		["STUDIO", "★ Tất cả 85 Clip Studio"],
		["A", "A. Di chuyển (GDD)"],
		["B", "B. Tương tác đồ"],
		["C", "C. Sinh hoạt"],
		["D", "D. 8 Nghề làm thêm"],
		["E", "E. Hài hước Comedy"],
		["F", "F. Đánh nhau hài"],
	]
	for gd in grp_defs:
		var gid: String = gd[0]
		var b := _make_button(gd[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: _populate_anim_group(gid))
		grp_grid.add_child(b)
		group_buttons[gid] = b

	vb.add_child(HSeparator.new())
	anim_list_box = VBoxContainer.new()
	anim_list_box.add_theme_constant_override("separation", 4)
	vb.add_child(anim_list_box)
	return vb

func _populate_anim_group(gid: String) -> void:
	active_anim_group = gid
	for child in anim_list_box.get_children():
		child.queue_free()
	anim_buttons.clear()

	if gid == "STUDIO":
		for clip in player.rig.get_studio_clip_list():
			var b := _make_button(clip)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var c_ref := clip
			b.pressed.connect(func() -> void: player.play_raw_studio_clip(c_ref))
			anim_list_box.add_child(b)
			anim_buttons[clip] = b
	else:
		for entry in IanAnimCatalog.get_by_group(gid):
			var aid: String = entry.id
			var b := _make_button("%s — %s" % [aid, entry.label])
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(func() -> void: player.play_catalog_anim(aid))
			anim_list_box.add_child(b)
			anim_buttons[aid] = b
	_refresh_ui_state()

func _select_tab(idx: int) -> void:
	for i in tab_containers.size():
		tab_containers[i].visible = (i == idx)
	for i in tab_buttons.size():
		_set_button_active(tab_buttons[i], i == idx)

func _refresh_ui_state() -> void:
	if not player:
		return
	_syncing_ui = true
	for i in cam_buttons.size():
		_set_button_active(cam_buttons[i], int(player.camera_mode) == i)
	for i in hotbar_buttons.size():
		_set_button_active(hotbar_buttons[i], player.active_hotbar_idx == i)
	for gid in group_buttons.keys():
		_set_button_active(group_buttons[gid], active_anim_group == gid)
	for aid in anim_buttons.keys():
		_set_button_active(anim_buttons[aid], player.rig.preview_anim_id == aid)
	if btn_stop_preview:
		_set_button_active(btn_stop_preview, player.rig.preview_anim_id == "")
	if lbl_item_hint and player.active_hotbar_idx < GreenboundViewmodel.HOTBAR_ITEMS.size():
		var h: String = GreenboundViewmodel.HOTBAR_ITEMS[player.active_hotbar_idx].hint
		lbl_item_hint.text = h if h != "" else "WASD: Đi  |  Shift: Chạy  |  Space: Nhảy  |  V: Đổi Góc nhìn 1 / 3  |  Chuột phải / Tab: Xoay cam"
	chk_greenbound.button_pressed = player.greenbound_fp_mode
	chk_hide_head.button_pressed = player.hide_head_in_fp
	chk_bones.button_pressed = player.rig.debug_bones_visible
	btn_sit_desk.text = "Đứng dậy" if player.is_seated else "Ngồi bàn Trading"
	btn_model_swap.text = "Ian gốc: PBR -> Đổi Shaded" if player.current_char_key == "ian" else "Ian gốc: Shaded -> Đổi PBR"
	_syncing_ui = false

func _section_header(text_val: String) -> Label:
	var l := Label.new()
	l.text = text_val
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color("#7fe8ff"))
	return l

func _make_label(text_val: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text_val
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _make_checkbox(text_val: String, checked: bool) -> CheckBox:
	var c := CheckBox.new()
	c.text = text_val
	c.button_pressed = checked
	c.focus_mode = Control.FOCUS_NONE
	c.autowrap_mode = TextServer.AUTOWRAP_WORD
	c.add_theme_font_size_override("font_size", 11)
	return c

func _make_button(text_val: String) -> Button:
	var b := Button.new()
	b.text = text_val
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 11)
	b.custom_minimum_size = Vector2(0, 26)
	_set_button_active(b, false)
	return b

func _set_button_active(b: Button, active: bool) -> void:
	var bg := Color(0.16, 0.50, 0.68, 0.95) if active else Color(0.15, 0.19, 0.26, 0.92)
	var border := Color("#6ce5ff") if active else Color(0.28, 0.35, 0.44, 0.8)
	b.add_theme_stylebox_override("normal", _panel_style(bg, 5, border))
	b.add_theme_stylebox_override("hover", _panel_style(bg.lightened(0.12), 5, Color("#8cf0ff")))
	b.add_theme_stylebox_override("pressed", _panel_style(bg.darkened(0.1), 5, Color("#ffffff")))

func _panel_style(bg: Color, radius: int, border := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(radius)
	if border.a > 0.0:
		st.set_border_width_all(1)
		st.border_color = border
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	return st
