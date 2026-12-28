extends Node3D

signal sound_requested(key: String, volume: float, pitch: float)

const WAGE := 12
const SPOTS := [
	Vector3(7.3, 0.16, 4.88),
	Vector3(13.0, 0.16, 5.04),
	Vector3(18.2, 0.16, 6.45),
]

var active := false
var cleaned := 0
var last_paid_day := 0
var spots: Array[Node3D] = []


func interaction_text(day: int) -> String:
	if active:
		if cleaned == SPOTS.size():
			return "[E] Lĩnh công ca quét phố · $%d" % WAGE
		return "[E] Xem ca quét phố · %d/%d vệt rác" % [cleaned, SPOTS.size()]
	return "[E] Xem phiếu công hôm nay" if last_paid_day == day else "[E] Nhận ca quét phố · $%d" % WAGE


func interact(player: RigTestPlayer) -> void:
	if active and cleaned == SPOTS.size():
		active = false
		last_paid_day = player.day_number
		player.modify_stats(-3.0, -4.0, 3.0, 4.0, WAGE, "BIG AL · Đường sạch, phiếu ký. Cộng $%d vào ví." % WAGE)
		return
	if active:
		player.toast_requested.emit("BIG AL · %d/%d vệt rác. Cầm chổi, đứng sát vệt và giữ chuột trái." % [cleaned, SPOTS.size()], Color("#ffcd78"))
		return
	if not accept(player):
		player.toast_requested.emit("BIG AL · Phiếu hôm nay đã ký. Mai quay lại nhé.", Color("#a7d5bc"))


func accept(player: RigTestPlayer) -> bool:
	if active or last_paid_day == player.day_number:
		return false
	active = true
	cleaned = 0
	spots.clear()
	for i in SPOTS.size():
		spots.append(_make_spot(SPOTS[i], i + 1))
	sound_requested.emit("ui_open", -7.0, 0.87)
	player.toast_requested.emit("BIG AL · Quét %d vệt trên vỉa hè rồi quay về lĩnh $%d. Chổi ở cạnh kho." % [SPOTS.size(), WAGE], Color("#ffcd78"))
	return true


func sweep_at(head_pos: Vector3, player: RigTestPlayer) -> void:
	if not active or player.held_prop_id != "broom":
		return
	for i in spots.size():
		var spot := spots[i]
		if not is_instance_valid(spot) or head_pos.distance_to(spot.global_position) > 0.95:
			continue
		var pos := spot.global_position
		spots[i] = null
		spot.queue_free()
		cleaned += 1
		_dust_puff(pos)
		sound_requested.emit("broom_sweep", -12.0, 0.75)
		var info := "BIG AL · Đã quét %d/%d vệt" % [cleaned, SPOTS.size()]
		if cleaned == SPOTS.size():
			info += ". Về quầy việc lĩnh công."
		player.toast_requested.emit(info, Color("#a7d5bc"))
		return


func _make_spot(pos: Vector3, number: int) -> Node3D:
	var root := Node3D.new()
	root.name = "SweepSpot%d" % number
	root.position = pos
	add_child(root)
	var marker := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.35
	ring.outer_radius = 0.39
	marker.mesh = ring
	marker.material_override = _material(Color("#e8aa59"))
	root.add_child(marker)
	var paper := BoxMesh.new()
	paper.size = Vector3(0.18, 0.015, 0.12)
	for i in range(5):
		var chip := MeshInstance3D.new()
		chip.mesh = paper
		chip.material_override = _material(Color("#b49c79") if i % 2 else Color("#726049"))
		chip.position = Vector3(cos(i * 2.0), 0.02, sin(i * 2.0)) * 0.26 + Vector3.UP * 0.01
		chip.rotation.y = i * 1.4
		root.add_child(chip)
	var label := Label3D.new()
	label.text = "VỆT %d" % number
	label.font_size = 20
	label.pixel_size = 0.004
	label.modulate = Color("#ffe1a2")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 0.31
	root.add_child(label)
	return root


func _dust_puff(pos: Vector3) -> void:
	var puff := Node3D.new()
	puff.position = pos
	add_child(puff)
	var dust := SphereMesh.new()
	dust.radial_segments = 6
	dust.rings = 3
	dust.radius = 0.065
	dust.height = 0.13
	var tint := _material(Color("#dec3a0"))
	var animation := puff.create_tween().set_parallel()
	for i in range(8):
		var mote := MeshInstance3D.new()
		mote.mesh = dust
		mote.material_override = tint
		mote.position.y = 0.07
		puff.add_child(mote)
		var angle := float(i) * TAU / 8.0
		animation.tween_property(mote, "position", Vector3(cos(angle) * 0.52, 0.25, sin(angle) * 0.52), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		animation.tween_property(mote, "scale", Vector3.ONE * 0.02, 0.42)
	animation.chain().tween_callback(puff.queue_free)


func _material(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.88
	return mat


func snapshot() -> Dictionary:
	var remaining := []
	for i in spots.size():
		if is_instance_valid(spots[i]):
			remaining.append(i)
	return {"active":active, "cleaned":cleaned, "paid_day":last_paid_day, "remaining":remaining}


func restore(data: Dictionary) -> void:
	active = data.active
	cleaned = data.cleaned
	last_paid_day = data.paid_day
	if active:
		spots.resize(SPOTS.size())
		for i in data.remaining:
			spots[i] = _make_spot(SPOTS[i], i+1)
