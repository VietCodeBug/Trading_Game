extends TextureRect
## An isolated close-up of the active table, redrawn only while a move is in progress.
const Game := preload("res://game/city/second_chance.gd")
const ANIMALS := [
	preload("res://game/assets/club/gourd.svg"), preload("res://game/assets/club/crab.svg"),
	preload("res://game/assets/club/shrimp.svg"), preload("res://game/assets/club/fish.svg"),
	preload("res://game/assets/club/rooster.svg"), preload("res://game/assets/club/deer.svg")]
const FRUIT := [
	preload("res://game/assets/club/cherry.svg"), preload("res://game/assets/club/gem.svg"),
	preload("res://game/assets/club/bell.svg"), preload("res://game/assets/club/seven.svg")]
const FACES := [Vector3.ZERO, Vector3(0, PI/2, 0), Vector3(-PI/2, 0, 0),
	Vector3(PI/2, 0, 0), Vector3(0, -PI/2, 0), Vector3(PI, 0, 0)]
var game: Game
var viewport := SubViewport.new()
var meshes := {}
var paint := ShaderMaterial.new()
var pieces: Array[Node3D] = []
var initial: Array[Basis] = []
var ball: MeshInstance3D
var angle := 0.
var active := ShaderMaterial.new()
var bold: Font


func setup(model: Game, font: Font) -> void:
	game = model
	bold = font
	mouse_filter = MOUSE_FILTER_IGNORE
	viewport.size = Vector2i(720, 520)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	texture = viewport.get_texture()
	size = viewport.size
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 520
	camera.position.z = 900
	camera.far = 1500
	viewport.add_child(camera)
	paint.shader = preload("res://game/assets/club/enamel.gdshader")
	active.shader = paint.shader
	active.set_shader_parameter("tint", Color("#4af0c6"))
	var kit := preload("res://game/assets/club/pieces.glb").instantiate()
	for item in kit.find_children("*", "MeshInstance3D", true, false):
		meshes[item.name] = item.mesh
	kit.free()
	match game.table:
		Game.Table.LUCKY, Game.Table.HIGH_LOW: _dice()
		Game.Table.ROULETTE, Game.Table.PRIZE: _wheel()
		Game.Table.SLOTS: _machine()
		Game.Table.BINGO: _bingo()
	refresh()


func _model(key: String, parent: Node) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = meshes[key]
	part.material_override = paint
	parent.add_child(part)
	return part


func _label(parent: Node3D, number: int, pixels: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.font = bold
	label.text = str(number)
	label.pixel_size = 1
	label.font_size = pixels
	label.modulate = color
	label.outline_size = 0
	parent.add_child(label)
	return label


func _decal(parent: Node3D, icon: Texture2D, width: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * width
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.albedo_texture = icon
	var part := MeshInstance3D.new()
	part.mesh = quad
	part.material_override = mat
	parent.add_child(part)
	return part


func _dice() -> void:
	for i in 3:
		var die := _model("Bone", viewport)
		pieces.append(die)
		for j in 6:
			var face := Node3D.new()
			die.add_child(face)
			face.rotation = FACES[j]
			if game.table == Game.Table.LUCKY:
				_decal(face, ANIMALS[j], 115).position.z = 72.3
			else:
				_model("Pip%d" % (j+1), face)
		_die_pose(i, [1, 4, 2][i], 1., Basis.IDENTITY)


func _die_pose(i: int, side: int, t: float, start: Basis) -> void:
	var die := pieces[i]
	var target := Basis.from_euler(Vector3(.23, .19 * (1-i), [.14,-.1,-.18][i])) * Basis.from_euler(FACES[side-1]).inverse()
	var bounce := absf(sin(t * PI * 3.)) * (1. - t)
	die.position = Vector3((i-1)*213., (40. if i == 1 else -22.) + bounce * 78., bounce * 80.)
	var spin := Basis(Vector3(1, .52 * (i-1), .2).normalized(), TAU * 3. * (1. - pow(1. - t, 2.)))
	die.basis = (spin * start.slerp(target, t)).scaled(Vector3.ONE * (1. + bounce * .09))


func _wheel() -> void:
	var roulette := game.table == Game.Table.ROULETTE
	var wheel := _model("Roulette" if roulette else "Prize", viewport)
	pieces.append(wheel)
	var count := 37 if roulette else 8
	for i in count:
		var pivot := Node3D.new()
		wheel.add_child(pivot)
		pivot.rotation.z = -TAU * i / count
		if roulette:
			_label(pivot, Game.TRACK[i], 17, Color.WHITE).position = Vector3(0, 151, 13)
		else:
			_decal(pivot, FRUIT[i%4], 82).position = Vector3(0, 129, 15)
	_model("Pointer%d" % count, viewport).position.y = 22 if roulette else 5
	if roulette:
		ball = MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 10
		sphere.height = 20
		ball.mesh = sphere
		ball.material_override = paint
		ball.position = Vector3(0, 185, 21)
		viewport.add_child(ball)


func _machine() -> void:
	_model("Cabinet", viewport).position.x = -12
	for i in 3:
		var drum := _model("Drum", viewport)
		pieces.append(drum)
		drum.position.x = (i-1)*136 - 12
		for j in 8:
			var pivot := Node3D.new()
			drum.add_child(pivot)
			pivot.rotation.x = -TAU * j / 8
			_decal(pivot, FRUIT[j%4], 82).position.z = 114
		drum.rotation.x = TAU * [0, 3, 1][i] / 8


func _bingo() -> void:
	for i in 9:
		var tile := _model("Tile", viewport)
		pieces.append(tile)
		tile.position = Vector3((i%3-1)*150, (1-floori(i/3.))*140, 0)
		_label(tile, i+1, 62, Color("#163039")).position.z = 16


func refresh() -> void:
	initial.clear()
	for part in pieces:
		initial.append(part.basis.orthonormalized())
	if game.table == Game.Table.BINGO:
		_mark(game.values.size())
	if game.table in [Game.Table.ROULETTE, Game.Table.PRIZE]:
		angle = pieces[0].rotation.z
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _mark(count: int) -> void:
	for i in 9:
		var index := game.values.find(i+1)
		var tile := pieces[i] as MeshInstance3D
		tile.material_override = active if index >= 0 and index < count else paint
		tile.scale = Vector3.ONE * (1.075 if count > 0 and index == count-1 else 1.)


func animate(t: float) -> void:
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	match game.table:
		Game.Table.LUCKY, Game.Table.HIGH_LOW:
			for i in 3:
				_die_pose(i, game.values[i], minf(1., t / (.8 + .1*i)), initial[i])
		Game.Table.ROULETTE, Game.Table.PRIZE:
			var target := TAU * Game.TRACK.find(game.values[0]) / 37. if ball else TAU * game.values[0] / 8.
			var ease := 1. - pow(1. - t, 2.5)
			pieces[0].rotation.z = angle + (fposmod(target-angle, TAU) + 2*TAU) * ease
			if ball:
				var radius := 185. + 11. * sin(PI*t)
				ball.position = Vector3(sin(3*TAU*ease)*radius, cos(3*TAU*ease)*radius, 22.)
		Game.Table.SLOTS:
			for i in 3:
				if game.held[i]:
					continue
				var end := game.values[i] * TAU / 8.
				# The X Euler angle wraps at 90°, so recover the full reel angle.
				var start := atan2(initial[i].y.z, initial[i].y.y)
				var u := minf(1., t / (.64 + .18*i))
				pieces[i].rotation.x = start + (fposmod(end-start, TAU) + TAU*(2+i)) * (1.-pow(1.-u, 2.))
		Game.Table.BINGO:
			var first := 0 if game.cash_play else 2
			_mark(mini(6, first + floori(t * (6.5 - first))))
