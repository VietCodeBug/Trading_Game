extends "res://tests/district_a_qa.gd"
## godot --headless --fixed-fps 60 --script tests/bay_fleet_qa.gd

func _run() -> void:
	if not _use_isolated_profile():
		quit(2)
		return
	_load_city()
	await _frames(5)
	var traffic := world._traffic
	_check("Traffic", traffic._vehicles.size() == 7, "All traffic slots present")
	world.set_physics_process(false)
	for vehicle in traffic._vehicles:
		var id := String(vehicle.body.name)
		var model := vehicle.body.find_child(id + "Coachwork", true, false) as MeshInstance3D
		_check(id, model != null and model.material_override == world._fleet_paint, "Uses the fleet model")
		_check(id, vehicle.axles.size() == 2 and vehicle.body.find_children(
				"*", "CollisionShape3D", true, false).size() == 1, "Two axles, one original collision shape")
		if model == null:
			continue
		var size := (vehicle.collider.shape as BoxShape3D).size
		var bounds := model.get_aabb()
		_check(id, bounds.size.z <= size.z + .09 and bounds.size.x <= size.x + .25
				and bounds.end.y <= size.y + .05, "Body fits the lane with wing mirror clearance")
		for axle in vehicle.axles:
			var tyre := (axle as MeshInstance3D).get_aabb()
			_check(id, absf(tyre.position.y + axle.position.y) < .004
					and absf(tyre.size.z - tyre.size.y) < .008, "Round tyres at road height")
	var sedan := traffic._vehicles[0]
	if sedan.axles.size() == 2:
		var wheel := sedan.axles[0]
		var initial := wheel.rotation.x
		var start := sedan.progress
		traffic.advance(1.0 / 60.0, null, null, false)
		_check("Motion", absf(wrapf(wheel.rotation.x - initial + (sedan.progress - start)
				/ wheel.position.y, -PI, PI)) < .001, "Rotation follows distance travelled")
		var obstacle := Node3D.new()
		root.add_child(obstacle)
		obstacle.global_position = sedan.body.global_position + Vector3.RIGHT * (sedan.half_length + .9)
		var angle := wheel.rotation.x
		traffic.advance(1.0 / 60.0, obstacle, null, false)
		_check("Motion", is_equal_approx(angle, wheel.rotation.x), "Wheels stop at a blocked lane")
		obstacle.queue_free()
	var riders := world.find_children("Courier", "MeshInstance3D", true, false)
	var on_duty := 0
	for rider in riders:
		if rider.is_visible_in_tree():
			on_duty += 1
	_check("Scooters", riders.size() == 3 and on_duty == 1, "Only the moving delivery scooter carries a rider")
	for name in ["ParkHatch", "ParkWagon"]:
		var body := world.find_child(name + "Coachwork", true, false) as MeshInstance3D
		_check(name, body != null and body.material_override == world._parked_paint,
				"Parked car with lamps off")
	_check("Parking", world.find_children("VehCol_*", "StaticBody3D", true, false).size() == 6,
			"All six kerbside colliders remain")
	world.set_physics_process(true)
	player.game_minutes = 1200
	await _frames(3)
	_check("Light", world._fleet_paint.get_shader_parameter("night") > .65,
			"Headlight lenses use the city clock")
	var rental := world.rental_bike_node
	var axles := world._rental_axles
	_check("Rental", axles.size() == 2 and not rental.find_child("Courier", true, false), "Rider seat is free")
	player.enter_motorbike(rental)
	var from := player.global_position
	Input.action_press("move_up")
	await _frames(29)
	Input.action_release("move_up")
	_check("Rental", player.is_riding_bike and player.global_position.distance_to(from) > .25
			and axles.size() == 2 and absf(axles[0].rotation.x) > .01, "Rides and turns both wheels")
	player.exit_motorbike()
	await _frames(2)
	_check("Rental", not player.is_riding_bike and player.active_bike == null, "Can dismount")
	print("BAY FLEET QA: %d passed, %d failed" % [passed, failed])
	world._get_sound_manager().set_city_ambient(false)
	city.queue_free()
	await _frames(3)
	quit(0 if failed == 0 else 1)
