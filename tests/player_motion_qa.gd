extends SceneTree


class QuietPlayer extends RigTestPlayer:
	func _play_sfx(_sfx_name: String, _volume_db: float = -4.0, _pitch: float = 1.0) -> void:
		pass


var player: RigTestPlayer
var failures := 0
var grip_error := Vector2.ZERO
var grip_samples := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_make_box(Vector3(0.0, -0.25, 0.0), Vector3(30.0, 0.5, 30.0))
	_make_box(Vector3(0.0, 0.07, -2.0), Vector3(12.0, 0.14, 4.0))
	var wall := _make_box(Vector3(0.0, 0.80, 5.12), Vector3(5.0, 2.0, 0.24))
	player = QuietPlayer.new()
	root.add_child(player)

	await _test_curbs()
	await _test_camera(wall)
	await _test_broom()

	print("Player motion QA finished with %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)


func _test_curbs() -> void:
	for heading in [0.0, 0.42, 0.98, -0.55]:
		player.teleport_to(Vector3(0.0, 0.03, 0.75), heading, 0.0)
		await _frames(8)
		Input.action_press("move_up")
		await _frames(53)
		Input.action_release("move_up")
		await _frames(10)
		_check("14 cm curb at yaw %s" % heading,
			player.position.y > 0.125 and player.position.z < -0.10 and player.is_on_floor())


func _test_camera(wall: StaticBody3D) -> void:
	player.teleport_to(Vector3(0.0, 0.05, 4.57), PI, 0.0)
	await _frames(8)
	Input.action_press("move_up")
	await _frames(22)
	Input.action_release("move_up")
	_check("A full-height wall remains solid", player.position.y < 0.05 and player.position.z < 4.75)
	player.teleport_to(Vector3(0.0, 0.05, 4.57), 0.0, 0.0)
	player.set_camera_mode(RigTestPlayer.CameraMode.THIRD_PERSON)
	await _frames(40)
	_check("Third-person camera stays clear of the wall and body",
		player.camera.global_position.z < 4.999 and not player.model_root.visible)
	wall.queue_free()
	await _frames(40)
	_check("Third-person camera restores its distance in the clear",
		player.camera.global_position.z > 7.25 and player.model_root.visible)

	player.set_mouse_locked(true)
	var orbit := InputEventMouseMotion.new()
	orbit.screen_relative = Vector2(780, -180)
	root.push_input(orbit)
	await _frames(18)
	_check("Third-person orbit follows yaw and pitch off the rear axis (x=%.2f, yaw=%.2f, pitch=%.2f)" %
		[player.camera.global_position.x, player.yaw, player.pitch],
		absf(player.camera.global_position.x) > 1.4 and player.pitch > 0.4)
	player.set_camera_mode(RigTestPlayer.CameraMode.FIRST_PERSON)
	await _frames(40)
	_check("Switching back settles at first-person eye height",
		absf(player.camera.global_position.z - player.global_position.z) < 0.05
		and absf(player.camera.global_position.y - player.global_position.y - 1.66) < 0.05)


func _test_broom() -> void:
	player.set_camera_mode(RigTestPlayer.CameraMode.THIRD_PERSON)
	player.teleport_to(Vector3(0.0, 0.03, 1.0), 0.0, -0.3)
	player.pickup_world_item("broom")
	await _frames(30)
	player._broom_ik.modification_processed.connect(_measure_grip)
	player.fp_viewmodel.set_action_pressed(true)
	var left := INF
	var right := -INF
	var lowest := INF
	for frame in 49:
		await process_frame
		var head := player._broom_mesh.to_global(Vector3.DOWN * 0.64)
		left = minf(left, head.x)
		right = maxf(right, head.x)
		lowest = minf(lowest, head.y)
	player.fp_viewmodel.set_action_pressed(false)
	player._broom_ik.modification_processed.disconnect(_measure_grip)
	var average_error := grip_error / float(maxi(1, grip_samples))
	_check("Broom sweeps near the floor while both hands track its shaft",
		grip_samples > 0 and lowest < 0.10 and right - left > 0.50 and average_error.length() < 0.085)

	player.set_camera_mode(RigTestPlayer.CameraMode.FIRST_PERSON)
	await _frames(30)
	_check("The broom remains visible in first person with the body hidden",
		player._broom_mesh.visible and not player.model_root.visible)
	player.throw_carried_item()
	await _frames(8)
	_check("Throwing clears the held broom and disables its grip solver",
		not is_instance_valid(player._broom_mesh) and not player._broom_ik.active)


func _measure_grip() -> void:
	var right := player.rig.get_bone_world_pos("RightHand")
	var left := player.rig.get_bone_world_pos("LeftHand")
	grip_error.x += right.distance_to(player._broom_grips[0].global_position)
	grip_error.y += left.distance_to(player._broom_grips[1].global_position)
	grip_samples += 1


func _make_box(pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	body.add_child(collision)
	body.position = pos
	root.add_child(body)
	return body


func _frames(count: int) -> void:
	for frame in count:
		await physics_frame


func _check(name: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print("%s %s" % ["PASS" if ok else "FAIL", name])
