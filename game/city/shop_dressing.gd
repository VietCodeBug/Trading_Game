extends RefCounted
## Decorative objects are children of the existing building or hidden shop root.
## The DistrictAWorld fixtures remain authoritative for physics and interactions.

const StreetFronts := preload("res://game/city/street_fronts.gd")
const KIT := "res://game/assets/harbor/shop_streets.glb"
const BAY := preload("res://game/assets/counters/prints/bay.svg")
const PIER := preload("res://game/assets/counters/prints/pier.svg")
const FRUIT := preload("res://game/assets/counters/prints/citrus.svg")
const COFFEE := preload("res://game/assets/counters/prints/coffee.svg")
const SOUP := preload("res://game/assets/counters/prints/broth.svg")
const CHIP := preload("res://game/assets/counters/prints/chip.svg")
const CIRCUIT := preload("res://game/assets/counters/prints/circuit.svg")
const MAIL := preload("res://game/assets/counters/prints/mail.svg")
const CRATE := preload("res://game/assets/counters/prints/crate.svg")

var _finish := ShaderMaterial.new()
var _glass := ShaderMaterial.new()
var _prints := {}
var _screens: Array[ShaderMaterial] = []


func _init() -> void:
	_finish.shader = preload("res://game/assets/counters/shop_trim.gdshader")
	_glass.shader = preload("res://game/assets/counters/window.gdshader")
	for i in 4:
		var screen := ShaderMaterial.new()
		screen.shader = preload("res://game/assets/counters/demo.gdshader")
		screen.set_shader_parameter("variant", float(i))
		_screens.append(screen)


func piece(city: Node3D, parent: Node3D, key: String, pos := Vector3.ZERO, yaw := 0.0) -> Node3D:
	var obj: Node3D = city._spawn_glb_object(KIT, key, parent, pos, yaw)
	for part in obj.find_children("*", "MeshInstance3D", true, false):
		part.material_override = _finish
	return obj


func _panel(parent: Node3D, pos: Vector3, yaw: float, size: Vector2, mat: Material) -> void:
	var art := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = size
	art.name = "DisplayPanel"
	art.mesh = panel
	art.material_override = mat
	art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.position = pos
	art.rotation_degrees.y = yaw
	parent.add_child(art)


func print_art(parent: Node3D, image: Texture2D, pos: Vector3, yaw: float, size: Vector2) -> void:
	if not _prints.has(image):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = image
		mat.roughness = .78
		mat.emission_enabled = true
		mat.emission_texture = image
		mat.emission_energy_multiplier = .19
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_prints[image] = mat
	_panel(parent, pos, yaw, size, _prints[image])


func room(city: Node3D, parent: Node3D, key: String, half_width: float, motif: Texture2D) -> void:
	piece(city, parent, key + "Room")
	for side in [-1, 1]:
		var x: float = (half_width - .119) * side
		print_art(parent, BAY if side < 0 else PIER, Vector3(x, 2.036, 0),
				-90 * side, Vector2(3.023, 1.532))
		for z in [-2.94, 2.94]:
			var print_motif := motif
			if z * side < 0:
				print_motif = CHIP if motif == CIRCUIT else (COFFEE if motif == FRUIT else FRUIT)
			print_art(parent, print_motif, Vector3(x, 2.036, z), -90 * side, Vector2(1.464, 1.464))


func demonstration(city: Node3D, parent: Node3D, side_x: float, index: int) -> void:
	var yaw := 90.0 if side_x < 0 else -90.0
	var rig := piece(city, parent, "DemoRig", Vector3(side_x, .84, -1.3 + 1.5 * index), yaw)
	_panel(rig, Vector3(0, .391, -.019), 0, Vector2(.705, .395), _screens[index + int(side_x > 0)])


func facade(city: Node3D, shop: Node3D, key: String, warm: Color, depth: float) -> void:
	if not shop:
		return
	# Work on each instance. Other buildings share the packed scene.
	for part: MeshInstance3D in shop.find_children("*", "MeshInstance3D", true, false):
		for index in part.mesh.get_surface_count():
			var src := part.get_active_material(index) as StandardMaterial3D
			if not src:
				continue
			if src.resource_name == "Mat_ShopGlassClear":
				part.set_surface_override_material(index, _glass)
			elif src.resource_name in ["Mat_NeonCyan", "Mat_LanternRed", "Mat_LanternGold",
					"Mat_FasciaGlowCream", "Mat_StoreLED", "Mat_LitWarm", "Mat_LitCool"]:
				var lit := src.duplicate() as StandardMaterial3D
				lit.emission_energy_multiplier = .49
				part.set_surface_override_material(index, lit)
	var front := piece(city, shop, key)
	for side in [-1, 1]:
		var source := Vector3(2.48 * side, 2.49, depth + .65)
		city._street_lights.append(city._add_omni_light(front, "ValanceLight", source, warm, .9, 5.2))
	# Deep glazed doors reveal the stock or dining nook set into the rear wall.
	match key:
		"TechCanopy":
			_panel(front, Vector3(-2.46, 1.802, 3.47), 0, Vector2(1.795, 1.02), _screens[3])
			_niche(city, front, Vector3(0, 0, 2.165), 1.772, "Steel", CIRCUIT)
		"BrewCanopy":
			print_art(front, COFFEE, Vector3(1.278, .539, 4.526), -14, Vector2(.469, .488))
			_niche(city, front, Vector3(0, 0, 2.165), 1.48, "Timber", COFFEE)
		"RitaCanopy":
			_niche(city, front, Vector3(-2.23, 0, 2.17), 2.92, "Timber", BAY)
		"MinaCanopy":
			_niche(city, front, Vector3(0, 0, 2.268), 2.442, "Enamel", BAY)
			for x in [-4.888, 4.888]:
				print_art(front, FRUIT, Vector3(x, 4.67, 4.65), 0, Vector2(.75, .75))


func _niche(city: Node3D, front: Node3D, pos: Vector3, width: float, finish: String, art: Texture2D) -> void:
	StreetFronts.new().entry_display(front, pos, width, finish)
	var image_width := width * .818 if art == BAY else 1.04
	print_art(front, art, pos + Vector3(0, 1.785, .141), 0, Vector2(image_width, 1.063))
	if art == CIRCUIT:
		city._fixture(front, "Toolcase", pos + Vector3(.35, 1.002, .232), Vector3(.49, .369, .31))
	elif art == COFFEE:
		city._fixture(front, "Cake", pos + Vector3(-.13, 1.002, .237), Vector3(.416, .19, .416))
	else:
		city._fixture(front, "Groceries", pos + Vector3(.388, 1.002, .237), Vector3(.696, .324, .178))


func services(city: Node3D, pos: Vector3, postal: bool) -> void:
	var front := piece(city, city, "MailHood" if postal else "LoadingApron", pos, 0.0 if postal else 180.0)
	var size := Vector2(4.24,.643) if postal else Vector2(8.2,1.19)
	var center := Vector3(0,2.66,1.219) if postal else Vector3(0,5.25,4.74)
	var outer := Color("#b97839") if postal else Color("#d69936")
	var paint := city._mat(Color("#163848"), .46, .19, Color("#193f4c"), .27) as Material
	city._box(front, "Rim", center, Vector3(size.x+.092,size.y+.075,.102), city._mat(outer,.32,.34), false)
	city._box(front, "Enamel", center+Vector3.BACK*.058, Vector3(size.x,size.y,.042), paint, false)
	print_art(front, MAIL if postal else CRATE, center + Vector3(-size.x*.366,0,.087),
			0, Vector2.ONE*size.y*.959)
	var name := city._label3d("BƯU CỤC" if postal else "KHO BIG AL", 94, Color("#ffe5b6"), false) as Label3D
	name.pixel_size = .0043 if postal else .008
	name.position = center + Vector3(.073*size.x,0,.092)
	name.outline_size = 1
	front.add_child(name)
	if not postal:
		for side in [-1, 1]:
			var window := Vector3(2.8 * side, 3.19, 4.927)
			city._street_lights.append(city._add_omni_light(front, "LoadingLight", window, Color("#ffe5ac"), 1., 5.))
		print_art(front, CRATE, Vector3(0,2.42,4.451), 0, Vector2(.91,.91))
