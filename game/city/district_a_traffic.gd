extends Node3D

const LANE_DIRECTIONS: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
const LANE_OFFSET := 1.34
const ROAD_END := 56.0
# Southbound vehicles leave inside the market loading bay. Even the longest
# van must disappear before reaching its rear wall at z=37.8.
const LOADING_BAY := 32.0
const STOP_LINE := -7.9
const JUNCTION_EDGE := 5.0
const GREEN_TIME := 8.0
const AMBER_TIME := 1.5
const CLEAR_TIME := 1.2
const HALF_CYCLE := GREEN_TIME + AMBER_TIME + CLEAR_TIME
const BRAKE := 8.0
const SIGNAL_COLORS: Array[Color] = [Color("#ff453a"), Color("#ffc043"), Color("#38f48b")]

class Vehicle:
	var body: AnimatableBody3D
	var collider: CollisionShape3D
	var headlight: SpotLight3D
	var engine: AudioStreamPlayer3D
	var engine_tone: float
	var axles: Array[Node3D] = []
	var lane: int
	var progress: float
	var speed: float
	var cruise: float
	var half_length: float
	var respawn_delay := 0.0
	var active := true


# The optional port curve starts on the outward bridge lane and ends on the
# return lane. Straight-only callers (e.g. the traffic test rig) have no port.
const BRIDGE_X := 36.3
const CROSSING := Vector2(126.5,-16)
var _port: Curve3D
var _junction_owner: Vehicle
var _yaw_offset: float
var _vehicles: Array[Vehicle] = []
var _ew_lamps: Array[StandardMaterial3D] = []
var _ns_lamps: Array[StandardMaterial3D] = []
var _clock := 0.0
var _phase := -1
var _engine_loop: AudioStreamWAV


func setup(spawn_model: Callable, yaw_offset_degrees: float, sidewalk_y: float) -> void:
	_yaw_offset = deg_to_rad(yaw_offset_degrees)
	var source: AudioStreamWAV = load("res://game/assets/audio/traffic_motor_loop.wav")
	if source != null:
		_engine_loop = source.duplicate()
		_engine_loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_engine_loop.loop_end = int(roundf(_engine_loop.get_length() * _engine_loop.mix_rate))
	_build_signals(sidewalk_y)
	_add_vehicle(spawn_model, "CarSedanBlue", 0, -24.0, 7.8, Vector3(1.85, 1.45, 4.15), yaw_offset_degrees)
	_add_vehicle(spawn_model, "PortPickup", 0, -44.0, 6.8, Vector3(1.94, 1.53, 4.45), yaw_offset_degrees)
	_add_vehicle(spawn_model, "CarSedanRed", 1, -20.0, 8.2, Vector3(1.82, 1.45, 4.14), yaw_offset_degrees)
	_add_vehicle(spawn_model, "WaterfrontTaxi", 1, -37.0, 7.3, Vector3(1.81, 1.75, 3.86), yaw_offset_degrees)
	_add_vehicle(spawn_model, "VanDelivery", 2, -23.0, 6.9, Vector3(2.15, 2.43, 5.00), yaw_offset_degrees)
	_add_vehicle(spawn_model, "ScooterDelivery", 2, -45.0, 8.4, Vector3(0.72, 1.50, 1.90), yaw_offset_degrees)
	_add_vehicle(spawn_model, "BayShuttle", 3, -30.0, 6.4, Vector3(2.12, 2.46, 5.15), yaw_offset_degrees)
	_set_signal_phase(0)


func connect_port(line: PackedVector2Array) -> void:
	_port = Curve3D.new()
	_port.bake_interval = .25
	for p in line:
		var y := lerpf(.021,.188,clampf((p.x-36.)/24.5,0.,1.))
		_port.add_point(Vector3(p.x,y,p.y))
	# Spread the fleet along the new route on first load.
	for vehicle in _vehicles:
		if vehicle.lane == 1 and vehicle.progress < -BRIDGE_X:
			vehicle.lane = 0
			vehicle.progress = BRIDGE_X + _port.get_baked_length()*.46
			_move_in_port(vehicle)


func _in_port(vehicle: Vehicle) -> bool:
	return _port != null and vehicle.lane == 0 and vehicle.progress >= BRIDGE_X


func _tangent(offset: float) -> Vector3:
	return (_port.sample_baked(offset+.65)-_port.sample_baked(offset-.65)).normalized()


func _move_in_port(vehicle: Vehicle) -> void:
	var along := vehicle.progress - BRIDGE_X
	var heading := _tangent(along)
	vehicle.body.position = _port.sample_baked(along)
	vehicle.body.position.y = lerpf(.021,.188,clampf((vehicle.body.position.x-36.)/24.5,0.,1.))
	vehicle.body.rotation.y = atan2(-heading.x,-heading.z) + _yaw_offset


func _port_gap(vehicle: Vehicle, player: Node3D, bike: Node3D) -> float:
	var gap := 80.
	var distance := vehicle.progress - BRIDGE_X
	var p := vehicle.body.position
	var radius := Vector2(p.x,p.z).distance_to(CROSSING)
	for other in _vehicles:
		if not other.active or vehicle == other:
			continue
		# Count the next car even across the join back to the westbound lane.
		var separation := other.progress - vehicle.progress
		if other.lane == 1:
			separation = _port.get_baked_length()-distance+other.progress+BRIDGE_X
		elif not _in_port(other):
			continue
		if separation > 0.:
			gap = minf(gap,separation-other.half_length-vehicle.half_length-1.5)
	# Reserve the whole junction, including the opposing left turns. Two
	# cars approaching in the same tick cannot both cross the stop line.
	var ahead := _port.sample_baked(distance+1.)
	var closing := Vector2(ahead.x,ahead.z).distance_to(CROSSING)<radius
	if _junction_owner == vehicle:
		if radius > 10. and not closing:
			_junction_owner = null
	elif radius < 17. and closing:
		if _junction_owner == null:
			_junction_owner = vehicle
		else:
			gap = minf(gap,radius-10.5)
	for obstacle in [player,bike]:
		if not is_instance_valid(obstacle) or absf(obstacle.global_position.y)>2.2:
			continue
		var q: Vector3 = obstacle.global_position
		if p.distance_squared_to(q)>225.:
			continue
		for i in range(1,16):
			var sample := _port.sample_baked(distance+i)
			if Vector2(sample.x-q.x,sample.z-q.z).length()<1.65:
				gap = minf(gap,i-vehicle.half_length-.57)
				break
	return maxf(0.,gap)


func advance(delta: float, player: Node3D, bike: Node3D, hear_traffic := true) -> void:
	_clock = fposmod(_clock + delta, HALF_CYCLE * 2.0)
	var direction_group := 0 if _clock < HALF_CYCLE else 1
	var direction_time := fmod(_clock, HALF_CYCLE)
	var stage := 0 if direction_time < GREEN_TIME else 1 if direction_time < GREEN_TIME + AMBER_TIME else 2
	var phase := direction_group * 3 + stage
	if phase != _phase:
		_set_signal_phase(phase)

	for vehicle in _vehicles:
		if not vehicle.active:
			vehicle.respawn_delay -= delta
			if vehicle.respawn_delay <= 0.0 and _is_spawn_clear(vehicle):
				_begin_route(vehicle)
			continue

		var gap := _port_gap(vehicle,player,bike) if _in_port(vehicle) else _clear_distance(vehicle, player, bike)
		var target_speed := minf(vehicle.cruise, sqrt(2.0 * BRAKE * gap))
		if _in_port(vehicle):
			var offset := vehicle.progress - BRIDGE_X
			var bend := _tangent(offset).angle_to(_tangent(offset+5.))
			target_speed = minf(target_speed,lerpf(8.,3.6,smoothstep(.07,.8,bend)))
		vehicle.speed = move_toward(vehicle.speed, target_speed, (BRAKE if target_speed < vehicle.speed else 3.7) * delta)
		var travel := minf(vehicle.speed * delta, gap)
		vehicle.progress += travel
		roll_wheels(vehicle.axles, travel)
		if _in_port(vehicle):
			var remaining := BRIDGE_X + _port.get_baked_length() - vehicle.progress
			if remaining > 0.:
				_move_in_port(vehicle)
				_update_engine(vehicle,player,hear_traffic)
				continue
			vehicle.lane = 1
			vehicle.progress = -BRIDGE_X - remaining
			vehicle.body.rotation.y = PI*.5 + _yaw_offset
		var exit_at := LOADING_BAY if vehicle.lane == 2 else ROAD_END
		if vehicle.progress >= exit_at + vehicle.half_length:
			if _port != null and vehicle.lane == 1:
				vehicle.lane = 0
				vehicle.body.rotation.y = -PI*.5 + _yaw_offset
			vehicle.active = false
			vehicle.body.hide()
			vehicle.collider.set_deferred("disabled", true)
			vehicle.respawn_delay = 1.4 + float(vehicle.lane) * 0.45
			if vehicle.engine:
				vehicle.engine.stop()
		else:
			vehicle.body.position = _lane_position(vehicle.lane, vehicle.progress)
			_update_engine(vehicle, player, hear_traffic)


func _update_engine(vehicle: Vehicle, listener: Node3D, enabled: bool) -> void:
	var engine := vehicle.engine
	if engine == null:
		return
	var audible := enabled and is_instance_valid(listener) and listener.global_position.distance_squared_to(vehicle.body.global_position) < 2025.0
	if not audible:
		if engine.playing:
			engine.stop()
		return
	var throttle := clampf(vehicle.speed / vehicle.cruise, 0.0, 1.0)
	engine.pitch_scale = vehicle.engine_tone * lerpf(0.78, 1.20, throttle)
	engine.volume_db = lerpf(-21.0, -9.0, throttle)
	if not engine.playing:
		engine.play(fposmod(float(vehicle.lane) * 0.29 + vehicle.half_length, 1.8))


func set_night(amount: float) -> void:
	for vehicle in _vehicles:
		vehicle.headlight.light_energy = 0.2 + 1.8 * amount


func get_vehicle_positions() -> Array[Vector3]:
	var positions: Array[Vector3] = []
	for vehicle in _vehicles:
		if vehicle.active:
			positions.append(vehicle.body.global_position)
	return positions


func _lane_position(lane: int, progress: float) -> Vector3:
	var direction := LANE_DIRECTIONS[lane]
	return direction * progress + direction.cross(Vector3.UP) * LANE_OFFSET


func _is_spawn_clear(vehicle: Vehicle) -> bool:
	for other in _vehicles:
		if other.active and other.lane == vehicle.lane and other.progress + (LOADING_BAY if vehicle.lane == 3 else ROAD_END) < vehicle.half_length + other.half_length + 3.0:
			return false
	return true


func _begin_route(vehicle: Vehicle) -> void:
	vehicle.progress = -LOADING_BAY if vehicle.lane == 3 else -ROAD_END
	vehicle.speed = vehicle.cruise * 0.65
	vehicle.body.position = _lane_position(vehicle.lane, vehicle.progress)
	vehicle.body.reset_physics_interpolation()
	vehicle.body.show()
	vehicle.collider.set_deferred("disabled", false)
	vehicle.active = true


func _clear_distance(vehicle: Vehicle, player: Node3D, bike: Node3D) -> float:
	var gap := 80.0
	var front := vehicle.progress + vehicle.half_length
	var direction := LANE_DIRECTIONS[vehicle.lane]
	var axis := 0 if vehicle.lane < 2 else 1
	var green := _phase == axis * 3
	var cross_axis_occupied := false
	for other in _vehicles:
		if other == vehicle or not other.active:
			continue
		if other.lane == vehicle.lane and other.progress > vehicle.progress:
			gap = minf(gap, other.progress - other.half_length - front - 1.1)
		elif (other.lane < 2) != (vehicle.lane < 2):
			var other_front := other.progress + other.half_length
			var other_rear := other.progress - other.half_length
			cross_axis_occupied = cross_axis_occupied or (other_front > STOP_LINE + 0.08 and other_rear < JUNCTION_EDGE)

	# Once the bumper passes the line on green the driver clears the junction.
	if front <= STOP_LINE + 0.015 and (not green or cross_axis_occupied):
		gap = minf(gap, STOP_LINE - front)

	for obstacle in [player, bike]:
		if not is_instance_valid(obstacle) or absf(obstacle.global_position.y) > 2.2:
			continue
		var to_obstacle: Vector3 = obstacle.global_position - vehicle.body.global_position
		if absf(to_obstacle.dot(direction.cross(Vector3.UP))) < 1.47:
			var longitudinal := to_obstacle.dot(direction)
			if longitudinal > 0.2:
				gap = minf(gap, longitudinal - vehicle.half_length - 1.15)
	return maxf(gap, 0.0)


func _build_signals(sidewalk_y: float) -> void:
	for color in SIGNAL_COLORS:
		_ew_lamps.append(_paint(color))
		_ns_lamps.append(_paint(color))
	for lane in LANE_DIRECTIONS.size():
		var direction := LANE_DIRECTIONS[lane]
		var right := direction.cross(Vector3.UP)
		var pole := Node3D.new()
		pole.name = "TrafficSignal_%d" % lane
		pole.position = direction * -7.2 + right * 5.18 + Vector3.UP * sidewalk_y
		pole.rotation.y = atan2(-direction.x, -direction.z)
		add_child(pole)
		var steel := _paint(Color("#374044"), 0.6)
		_box(pole, Vector3(0.0, 1.92, 0.0), Vector3(0.14, 3.84, 0.14), steel)
		_box(pole, Vector3(-1.45, 3.78, 0.0), Vector3(2.95, 0.12, 0.14), steel)
		_box(pole, Vector3(-2.75, 3.32, 0.18), Vector3(0.48, 1.17, 0.25), _paint(Color("#24292d")))
		var lamps := _ew_lamps if lane < 2 else _ns_lamps
		for lens_index in SIGNAL_COLORS.size():
			var height := 3.7 - float(lens_index) * 0.38
			var lens := _cylinder(pole, Vector3(-2.75, height, 0.34), 0.129, 0.08, lamps[lens_index])
			lens.rotation_degrees.x = 90.0
			_box(pole, Vector3(-2.75, height + 0.14, 0.39), Vector3(0.33, 0.055, 0.25), steel)
		var foot := StaticBody3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.24, 3.8, 0.24)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 1.9
		foot.add_child(collider)
		pole.add_child(foot)


func _set_signal_phase(phase: int) -> void:
	_phase = phase
	var ew_index := 2 if phase == 0 else 1 if phase == 1 else 0
	var ns_index := 2 if phase == 3 else 1 if phase == 4 else 0
	for index in SIGNAL_COLORS.size():
		_apply_lamp_state(_ew_lamps[index], SIGNAL_COLORS[index], index == ew_index)
		_apply_lamp_state(_ns_lamps[index], SIGNAL_COLORS[index], index == ns_index)


func _apply_lamp_state(material: StandardMaterial3D, color: Color, lit: bool) -> void:
	material.albedo_color = color if lit else color.darkened(0.81)
	material.emission_enabled = lit
	material.emission = color
	material.emission_energy_multiplier = 1.75


static func find_axles(visual: Node3D, model: String) -> Array[Node3D]:
	var axles: Array[Node3D] = []
	for suffix in ["Front", "Rear"]:
		var axle := visual.find_child(model + suffix, true, false) as Node3D
		if axle and axle.position.y > 0.0:
			axles.append(axle)
	return axles


static func roll_wheels(axles: Array[Node3D], travel: float) -> void:
	# Each axle pivot sits one tyre radius above the road.
	for axle in axles:
		axle.rotate_x(-travel / axle.position.y)


func _add_vehicle(spawn_model: Callable, model: String, lane: int, progress: float, speed: float, size: Vector3, yaw_offset: float) -> void:
	var vehicle := Vehicle.new()
	vehicle.body = AnimatableBody3D.new()
	vehicle.body.name = model
	vehicle.body.sync_to_physics = false
	vehicle.lane = lane
	vehicle.progress = progress
	vehicle.cruise = speed
	vehicle.speed = speed
	vehicle.half_length = size.z * 0.5
	vehicle.body.position = _lane_position(lane, progress)
	var dir := LANE_DIRECTIONS[lane]
	vehicle.body.rotation.y = atan2(-dir.x, -dir.z) + deg_to_rad(yaw_offset)
	add_child(vehicle.body)

	var visual: Node3D = spawn_model.call(model, vehicle.body)
	if visual:
		vehicle.axles = find_axles(visual, model)
	else:
		push_error("Missing traffic model " + model)
		_box(vehicle.body, Vector3.UP * size.y * .5, size, _paint(Color("#486476")))

	vehicle.collider = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	vehicle.collider.shape = shape
	vehicle.collider.position.y = size.y * 0.5
	vehicle.body.add_child(vehicle.collider)

	vehicle.headlight = SpotLight3D.new()
	vehicle.headlight.position = Vector3(0.0, 0.68, -vehicle.half_length - 0.1)
	vehicle.headlight.light_color = Color("#fff3c8")
	vehicle.headlight.light_energy = 0.2
	vehicle.headlight.spot_range = 13.0
	vehicle.headlight.spot_angle = 33.0
	vehicle.body.add_child(vehicle.headlight)
	if _engine_loop != null:
		vehicle.engine = AudioStreamPlayer3D.new()
		vehicle.engine.name = "EngineAudio"
		vehicle.engine.stream = _engine_loop
		vehicle.engine.position = Vector3(0.0, 0.42, -vehicle.half_length * 0.58)
		vehicle.engine.unit_size = 9.0
		vehicle.engine.max_distance = 45.0
		vehicle.engine.panning_strength = 1.15
		vehicle.engine.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
		vehicle.engine_tone = clampf(1.13 - (size.z - 3.5) * 0.16, 0.80, 1.48)
		vehicle.body.add_child(vehicle.engine)
	_vehicles.append(vehicle)


func _paint(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.62
	material.metallic = metallic
	return material


func _box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, pos, mesh, material)


func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	return _mesh(parent, pos, mesh, material)


func _mesh(parent: Node3D, pos: Vector3, mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	parent.add_child(instance)
	return instance
