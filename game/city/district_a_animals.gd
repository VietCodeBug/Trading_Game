extends Node3D

class Pet:
	var root: Node3D
	var torso: Node3D
	var head: Node3D
	var tail: Node3D
	var legs: Array[Node3D] = []
	var path: PackedVector3Array
	var point := 1
	var rest := 0.0
	var walk_speed: float
	var clock := 0.0
	var is_cat: bool
	var animation: AnimationPlayer
	var idle_animation: StringName
	var walk_animation: StringName

class Bird:
	var root: Node3D
	var left_wing: Node3D
	var right_wing: Node3D
	var clock: float
	var perch: Vector3
	var flying := false
	var flight_time := 0.0

var _pets: Array[Pet] = []
var _birds: Array[Bird] = []
var _player: Node3D


func setup(pedestrian_height: float) -> void:
	var y := pedestrian_height
	_add_pet(false, PackedVector3Array([
		Vector3(-26.5, y, -13.2), Vector3(-31.0, y, -15.2),
		Vector3(-30.7, y, -22.9), Vector3(-29.5, y, -24.4),
		Vector3(-29.25, y, -19.7), Vector3(-26.75, y, -17.2),
	]))
	_add_pet(true, PackedVector3Array([
		Vector3(24.5, y, 23.8), Vector3(29.2, y, 23.8),
		Vector3(30.6, y, 18.6), Vector3(27.6, y, 16.7), Vector3(24.4, y, 20.2),
	]))
	_add_bird(Vector3(-24.3, y, -19.9), 0.5)
	_add_bird(Vector3(-22.8, y, -20.8), 1.8)
	_add_bird(Vector3(21.7, y, 21.8), 4.4)
	_add_bird(Vector3(-19.8, y, -8.0), 2.3)
	_add_bird(Vector3(21.8, y + 0.62, 25.4), 7.2, true)
	_add_bird(Vector3(-25.5, y, 22.6), 9.3, true)
	_add_animated_pet("ShibaInu", PackedVector3Array([
		Vector3(-18.8, y, -7.2), Vector3(-22.4, y, -6.65),
		Vector3(-25.8, y, -6.65), Vector3(-22.3, y, -7.5),
	]), 0.21, 0.90)
	_add_animated_pet("Fox", PackedVector3Array([
		Vector3(28.8, y, 24.3), Vector3(31.3, y, 25.8),
		Vector3(30.2, y, 28.2), Vector3(26.0, y, 26.1),
	]), 0.22, 1.18)


func _add_animated_pet(model: String, path: PackedVector3Array, size_factor: float, speed: float) -> void:
	var scene: PackedScene = load("res://game/assets/district_a/animals/%s.glb" % model)
	if scene == null:
		return
	var pet := Pet.new()
	pet.root = Node3D.new()
	pet.root.name = "Bay%s" % model
	pet.path = path
	pet.walk_speed = speed
	pet.root.position = path[0]
	add_child(pet.root)
	var mesh := scene.instantiate() as Node3D
	mesh.scale = Vector3.ONE * size_factor
	mesh.rotation.y = PI
	pet.root.add_child(mesh)
	pet.animation = mesh.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if pet.animation == null:
		pet.root.queue_free()
		return
	for clip in pet.animation.get_animation_list():
		if clip.ends_with("Walk"):
			pet.walk_animation = clip
		elif clip.ends_with("Idle"):
			pet.idle_animation = clip
	for clip in [pet.walk_animation, pet.idle_animation]:
		if not clip.is_empty():
			pet.animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_pets.append(pet)


func set_player(player: Node3D) -> void:
	_player = player


func _process(delta: float) -> void:
	for pet in _pets:
		_advance_pet(pet, delta)
	for bird in _birds:
		_advance_bird(bird, delta)


func _advance_pet(pet: Pet, delta: float) -> void:
	var next := pet.path[pet.point]
	var direction := next - pet.root.position
	pet.rest = maxf(pet.rest - delta, 0.0)
	if pet.rest <= 0.0 and direction.length() < 0.08:
		pet.point = (pet.point + 1) % pet.path.size()
		pet.rest = 1.2 if pet.is_cat else 0.6
	var walking := pet.rest <= 0.0
	if walking:
		pet.root.position = pet.root.position.move_toward(next, pet.walk_speed * delta)
		var target_yaw := atan2(-direction.x, -direction.z)
		pet.root.rotation.y = lerp_angle(pet.root.rotation.y, target_yaw, 1.0 - exp(-6.0 * delta))
	if pet.animation:
		var clip := pet.walk_animation if walking else pet.idle_animation
		if not clip.is_empty() and clip != pet.animation.current_animation:
			pet.animation.play(clip, 0.15)
		return
	pet.clock += delta * (7.5 if walking else 2.2)
	pet.torso.position.y = sin(pet.clock * 2.0) * (0.019 if walking else 0.008)
	pet.tail.rotation.y = sin(pet.clock) * (0.2 if pet.is_cat else 0.48)
	for i in pet.legs.size():
		var swing := sin(pet.clock + (PI if i in [1, 2] else 0.0)) * 0.28 if walking else 0.0
		pet.legs[i].rotation.x = lerpf(pet.legs[i].rotation.x, swing, 1.0 - exp(-11.0 * delta))
	var player_near := is_instance_valid(_player) and _player.position.distance_squared_to(pet.root.position) < 9.0
	pet.head.rotation.x = lerpf(pet.head.rotation.x, -0.14 if player_near else sin(pet.clock * 0.7) * 0.07, 1.0 - exp(-5.0 * delta))


func _advance_bird(bird: Bird, delta: float) -> void:
	bird.clock += delta
	if not bird.flying:
		var close_player := is_instance_valid(_player) and _player.position.distance_squared_to(bird.perch) < 5.4
		if close_player or bird.clock > 13.0:
			bird.flying = true
			bird.flight_time = 0.0
		else:
			bird.root.rotation.y += delta * 0.45
			bird.root.position = bird.perch + Vector3.UP * absf(sin(bird.clock * 5.2)) * 0.028
			return

	bird.flight_time += delta
	var lap := clampf(bird.flight_time / 5.3, 0.0, 1.0)
	var travel := lap * TAU
	var pitch := sin(lap * PI)
	var target := bird.perch + Vector3(sin(travel) * 3.3, pitch * 3.4, (cos(travel) - 1.0) * 2.2)
	var direction := target - bird.root.position
	if direction.length_squared() > 0.00001:
		bird.root.rotation.y = atan2(-direction.x, -direction.z)
	bird.root.position = target
	var flap := sin(bird.flight_time * 26.0) * 0.64 * smoothstep(0.0, 0.14, pitch)
	bird.left_wing.rotation.z = flap
	bird.right_wing.rotation.z = -flap
	if lap >= 1.0:
		bird.clock = 0.0
		bird.flying = false


func _add_pet(is_cat: bool, path: PackedVector3Array) -> void:
	var pet := Pet.new()
	pet.is_cat = is_cat
	pet.path = path
	pet.walk_speed = 0.91 if is_cat else 1.24
	pet.root = Node3D.new()
	pet.root.name = "HarborCat" if is_cat else "CourtyardDog"
	pet.root.position = path[0]
	pet.root.scale = Vector3.ONE * (0.73 if is_cat else 1.0)
	add_child(pet.root)
	pet.torso = Node3D.new()
	pet.root.add_child(pet.torso)
	var coat := _paint(Color("#f49d56") if is_cat else Color("#9a643b"))
	var accent := _paint(Color("#fff1d6") if is_cat else Color("#ecc088"))
	var dark := _paint(Color("#322825"))
	var coat_dark := _paint(Color("#9e512e") if is_cat else Color("#533a32"))
	_sphere(pet.torso, Vector3(0.0, 0.43, 0.05), Vector3(0.26, 0.30, 0.63), coat)
	_sphere(pet.torso, Vector3(0.0, 0.46, -0.22), Vector3(0.20, 0.28, 0.22), accent)
	pet.head = Node3D.new()
	pet.head.position = Vector3(0.0, 0.57, -0.31)
	pet.torso.add_child(pet.head)
	_sphere(pet.head, Vector3.ZERO, Vector3(0.27, 0.25, 0.25), coat)
	_sphere(pet.head, Vector3(0.0, -0.054, -0.111), Vector3(0.16, 0.113, 0.15 if is_cat else 0.21), accent)
	_sphere(pet.head, Vector3(0.0, -0.033, -0.192 if is_cat else -0.211), Vector3(0.06, 0.04, 0.03), dark)
	for side in [-1.0, 1.0]:
		_sphere(pet.head, Vector3(side * 0.071, 0.031, -0.102), Vector3(0.043, 0.044, 0.027), dark)
		var eye_glint := _paint(Color("#f6faec"))
		_sphere(pet.head, Vector3(side * 0.071 + 0.007, 0.040, -0.117), Vector3(0.013, 0.013, 0.006), eye_glint)
		if is_cat:
			var ear := _cone(pet.head, Vector3(side * 0.090, 0.122, 0.01), 0.061, 0.16, coat_dark)
			ear.rotation.z = side * -0.24
		else:
			var ear := _sphere(pet.head, Vector3(side * 0.123, 0.005, 0.041), Vector3(0.08, 0.24, 0.111), coat_dark)
			ear.rotation.z = side * 0.24
		for side_of_body in [-1.0, 1.0]:
			var leg := Node3D.new()
			leg.position = Vector3(side * 0.078, 0.36, side_of_body * 0.183 + 0.041)
			pet.root.add_child(leg)
			pet.legs.append(leg)
			_sphere(leg, Vector3(0.0, -0.14, 0.0), Vector3(0.082, 0.31, 0.081), coat)
			_sphere(leg, Vector3(0.0, -0.312, -0.019), Vector3(0.077, 0.073, 0.113), accent)
	pet.tail = Node3D.new()
	pet.tail.position = Vector3(0.0, 0.49, 0.31)
	pet.torso.add_child(pet.tail)
	var tail := _sphere(pet.tail, Vector3(0.0, 0.14, 0.12), Vector3(0.061, 0.37, 0.065), coat_dark)
	tail.rotation.x = 0.56 if is_cat else 0.92
	_pets.append(pet)


func _add_bird(perch: Vector3, phase: float, gull := false) -> void:
	var bird := Bird.new()
	bird.root = Node3D.new()
	bird.root.name = "BayGull" if gull else "BayPigeon"
	add_child(bird.root)
	bird.perch = perch
	bird.clock = phase
	bird.root.position = perch
	bird.root.scale = Vector3(1.27, 1.12, 1.12) if gull else Vector3.ONE
	var feathers := _paint(Color("#e2e1d5") if gull else Color("#78808b"))
	var dark := _paint(Color("#606a73") if gull else Color("#424c64"))
	var neck := _paint(Color("#eee7d5") if gull else Color("#5a7779"))
	var beak := _paint(Color("#efa64a") if gull else Color("#db9665"))
	_sphere(bird.root, Vector3(0.0, 0.116, 0.0), Vector3(0.15, 0.17, 0.29), feathers)
	_sphere(bird.root, Vector3(0.0, 0.176, -0.092), Vector3(0.101, 0.124, 0.109), neck)
	_sphere(bird.root, Vector3(0.0, 0.222, -0.121), Vector3(0.096, 0.091, 0.104), neck if gull else dark)
	var bill := _cone(bird.root, Vector3(0.0, 0.219, -0.185), 0.021, 0.067, beak)
	bill.rotation_degrees.x = -90.0
	_sphere(bird.root, Vector3(0.0, 0.069, 0.138), Vector3(0.08, 0.035, 0.14), dark)
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(side * 0.05, 0.13, 0.014)
		bird.root.add_child(wing)
		var feather := _sphere(wing, Vector3(side * 0.075, 0.0, 0.034), Vector3(0.182, 0.031, 0.153), dark)
		feather.rotation.y = side * -0.20
		if side < 0.0:
			bird.left_wing = wing
		else:
			bird.right_wing = wing
	_birds.append(bird)


func _paint(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.92
	return mat


func _sphere(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 10
	mesh.rings = 6
	var instance := _mesh(parent, pos, mesh, mat)
	instance.scale = size
	return instance


func _cone(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = 0.0
	mesh.height = height
	mesh.radial_segments = 6
	return _mesh(parent, pos, mesh, mat)


func _mesh(parent: Node3D, pos: Vector3, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = pos
	parent.add_child(instance)
	return instance
