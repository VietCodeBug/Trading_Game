extends "res://tests/district_b_walk_qa.gd"
## godot --headless --fixed-fps 60 --script tests/south_quay_qa.gd
const Quay := preload("res://game/city/quay_layout.gd")


func _walk_route() -> void:
	await _walk(Vector2(25,29))
	await _walk(Quay.EAST)
	var old_wallet := player.cash
	await _follow(Vector2(26,42))
	await _follow(Quay.STAND)
	await _follow(Vector2(0,41.5))
	await _follow(Vector2(-31,40))
	await _follow(Vector2(-38.7,37))
	await _follow(Vector2(-38.7,43.7))
	await _follow(Vector2(-35,66))
	_check("WEST", player.test_move(player.global_transform, Vector3.BACK*3.),"Western jetty has a solid edge")
	Input.action_release("move_up")
	_key(KEY_M)
	await _frames(4)
	_check("ZOOM",hud.full_map_ctrl.harbor,"West jetty opens the detailed chart")
	hud.harbor_focus.pressed.emit()
	_check("BOTH",not hud.full_map_ctrl.harbor,"Switch back to both districts")
	_key(KEY_M)
	await _frames(4)
	await _follow(Quay.WEST)
	await _walk(Vector2(-25,27))
	await _walk(Vector2(-25,23))
	_check("TREE", player.global_position.z < 24, "Return to A through the second gate")
	await _walk(Vector2(-25,27))
	await _walk(Quay.WEST)
	await _follow(Quay.EAST)
	await _walk(Vector2(25,26))
	Input.action_release("move_up")
	_check("LOOP",player.cash == old_wallet,"Round trip from plaza to west pier and back")
	_check("GPS",hud.build_gps_route_world(Vector2(-25,23),Vector2(-35,66)).has(Quay.WEST),"West gate selected from tree walk")
	for stop in Quay.STOPS.values():
		var spot: Vector2 = stop[1]
		var canvas = hud.full_map_ctrl
		var pin: Vector2 = canvas._map_to_world(canvas._world_to_map(spot.x,spot.y))
		_check("PIN",pin.is_equal_approx(spot),"Pin round trip for "+stop[0])


func _follow(target: Vector2) -> void:
	var start := Vector2(player.position.x,player.position.z)
	for point in hud.build_gps_route_world(start,target):
		var here := Vector2(player.position.x,player.position.z)
		if here.distance_to(point) < .23:
			continue
		var count := ceili(here.distance_to(point)/5.)
		for step in range(1,count+1):
			await _walk(here.lerp(point,float(step)/count))
			_check("Ground", absf(player.position.y-.14)<.055,"Walking on the deck above the water")
