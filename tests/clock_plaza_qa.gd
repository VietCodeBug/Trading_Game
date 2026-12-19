extends "res://tests/district_b_walk_qa.gd"
## Same real controller and optional frame recorder as the Chartwell walk.
## One continuous loop from the market, past the reading area and back via the west path.


func _start_walk() -> void:
	player.game_minutes = 925
	player.teleport_to(Vector3(24.65, 0.16, 28.26), -0.14, 0.225)


func _walk_route() -> void:
	_test_edges()
	await _look(-0.14, 0.225, 30)
	await _pass(Vector2(28.74, 24.37), -0.78, -0.09)
	await _pass(Vector2(29.75, 22.78), -0.43, -0.04)
	await _look(0.94, -0.06, 66)
	await _pass(Vector2(27.18, 22.52), 1.18, -0.04)
	await _pass(Vector2(27.15, 20.5), 0.11, -0.04)
	_landmark("wire")
	await _pass(Vector2(26.15, 17.48), -1.12, -0.035)
	await _pass(Vector2(24.28, 16.4), -1.99, -0.03)
	await _look(-2.91, 0.235, 47)
	await _pass(Vector2(23.72, 20.83), -2.48, 0.31)
	await _pass(Vector2(21.9, 21.1), -1.83, 0.26)
	await _look(-1.83, 0.26, 21)
	await _pass(Vector2(25, 28), -0.09, 0.237)
	_check("Gate", player.is_on_floor() and player.global_position.z > 27.7,
			"Walk from the western approach to the market gate")
	await _look(-0.09, 0.237, 35)


# Strafe while facing the square. Only the camera is steered directly.
func _pass(goal: Vector2, yaw: float, pitch: float) -> void:
	var start := Vector2(player.yaw, player.pitch)
	var distance := goal.distance_to(Vector2(player.position.x, player.position.z))
	var axes := [&"move_up", &"move_down", &"move_left", &"move_right"]
	for i in 240:
		var offset := goal - Vector2(player.position.x, player.position.z)
		var weight := smoothstep(0.0, 1.0, 1.0 - offset.length() / distance)
		player.yaw = lerp_angle(start.x, yaw, weight)
		player.pitch = lerpf(start.y, pitch, weight)
		if offset.length() < 0.22:
			for axis in axes:
				Input.action_release(axis)
			_check(str(goal), player.is_on_floor(), "Reached waypoint on foot")
			return
		var steer := Vector3(offset.x, 0, offset.y).normalized().rotated(Vector3.UP, -player.yaw)
		var inputs := [-steer.z, steer.z, -steer.x, steer.x]
		for j in 4:
			if inputs[j] > 0.0:
				Input.action_press(axes[j], inputs[j])
			else:
				Input.action_release(axes[j])
		await physics_frame
		ticks += 1
	printerr("Blocked at ", player.global_position, " walking to ", goal)
	quit(1)


func _test_edges() -> void:
	var pose := player.global_transform
	pose.origin = Vector3(23.3, player.position.y, 15)
	_check("North", not player.test_move(pose, Vector3.BACK * 9.0), "Clear north approach")
	pose.origin = Vector3(18.5, player.position.y, 21.9)
	_check("West", not player.test_move(pose, Vector3(3.4, 0, -0.8)), "West footpath joins the square")
	for arc in DistrictAWorld.CLOCK_BEDS:
		var radial := Vector3.RIGHT.rotated(Vector3.UP, -deg_to_rad((arc.x + arc.y) * 0.5))
		pose.origin = DistrictAWorld.CLOCK_PLAZA + radial * (arc.z - 1.0) + Vector3.UP * 0.01
		var hit := KinematicCollision3D.new()
		var solid := player.test_move(pose, radial * 1.1, hit)
		_check("Edge", solid and hit.get_travel().length() > 0.45,
				"Seat or planter stops the player at its visible edge, angle %d" % arc.x)
