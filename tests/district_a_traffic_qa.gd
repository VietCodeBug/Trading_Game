extends SceneTree

const Traffic := preload("res://game/city/district_a_traffic.gd")
const STEP_SECONDS := 1.0 / 60.0
const STEPS := 4800


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var traffic := Traffic.new()
	root.add_child(traffic)
	traffic.setup(_placeholder_model, 0.0, 0.14)
	var player := Node3D.new()
	root.add_child(player)

	var exited := {}
	var respawned := {}
	var phases := {}
	var stopped_on_red := 0
	var violations := 0
	var initial_yaws := {}
	for vehicle in traffic._vehicles:
		initial_yaws[vehicle.body.name] = vehicle.body.rotation.y

	for frame in STEPS:
		# For five seconds a pedestrian briefly blocks the eastbound lane just beyond the signal.
		player.position = Vector3(-3.0, 0.0, 1.34) if frame >= 180 and frame < 480 else Vector3(12.0, -42.0, 0.0)
		var previous := {}
		for vehicle in traffic._vehicles:
			previous[vehicle.body.name] = Vector2(vehicle.progress, 1.0 if vehicle.active else 0.0)
		traffic.advance(STEP_SECONDS, player, null)
		phases[traffic._phase] = true

		var crossing_ew := false
		var crossing_ns := false
		for vehicle in traffic._vehicles:
			var vehicle_id: StringName = vehicle.body.name
			var before: Vector2 = previous[vehicle_id]
			if not vehicle.active:
				exited[vehicle_id] = true
				continue
			if before.y == 0.0:
				respawned[vehicle_id] = true
			else:
				var distance: float = vehicle.progress - before.x
				if distance < -0.001 or distance > 0.15:
					violations += 1
			if not is_equal_approx(vehicle.body.rotation.y, initial_yaws[vehicle_id]):
				violations += 1

			var axis := 0 if vehicle.lane < 2 else 1
			var front: float = vehicle.progress + vehicle.half_length
			var rear: float = vehicle.progress - vehicle.half_length
			if traffic._phase != axis * 3:
				if absf(front - Traffic.STOP_LINE) < 0.015:
					stopped_on_red += 1
				var before_front: float = before.x + vehicle.half_length
				if before_front <= Traffic.STOP_LINE + 0.015 and front > Traffic.STOP_LINE + 0.03:
					violations += 1
			if front > -3.1 and rear < 3.1:
				crossing_ew = crossing_ew or axis == 0
				crossing_ns = crossing_ns or axis == 1
		if crossing_ew and crossing_ns:
			violations += 1

	var count: int = traffic._vehicles.size()
	print("TRAFFIC QA | variants ", count, " | signal phases ", phases.size(),
		" | exited ", exited.size(), " | respawned ", respawned.size(),
		" | red-stop frames ", stopped_on_red, " | violations ", violations)
	var passed := count == 7 and phases.size() == 6 and exited.size() == count \
		and respawned.size() == count and stopped_on_red > 100 and violations == 0
	quit(0 if passed else 1)


func _placeholder_model(_model: String, parent: Node3D) -> Node3D:
	var visual := Node3D.new()
	parent.add_child(visual)
	return visual
