extends "res://tests/district_b_walk_qa.gd"
## Headless, fixed 60 Hz. Only the start is a teleport.
const Port := preload("res://game/city/district_c.gd")


func _start_walk() -> void:
	player.game_minutes = 950
	player.teleport_to(Vector3(-14, .17, -9.4), -PI*.5, 0)


func _follow_port(points: PackedVector2Array) -> void:
	for goal in points:
		var start := Vector2(player.global_position.x,player.global_position.z)
		var n := ceili(start.distance_to(goal)/6.0)
		for i in range(1,n+1):
			await _walk(start.lerp(goal, float(i)/n))


func _walk_route() -> void:
	var port := world.get_node("DistrictC")
	for key in Port.FITTINGS.data.batches:
		var group := port.get_node_or_null(NodePath(key)) as MultiMeshInstance3D
		_check("C00", group != null and group.multimesh.instance_count == Port.FITTINGS.data.batches[key].size(),
			"Loaded all instances of " + key)
	var cash := player.cash
	var bridge: PackedVector2Array = hud.build_gps_route_world(Vector2(-14,-9.4),Vector2(76,3.7))
	var shore := Port.points(Port.PLAN.data.shore)
	await _follow_port(bridge)
	_check("C01",player.global_position.distance_to(Port.GATE)<.4,"Cross from A to C")
	await _follow_port(Port.points(Port.PLAN.data.yard))
	# Approach the counter between the queue rails, then return to the main aisle.
	await _follow_port(PackedVector2Array([Vector2(101.34,3.7), Vector2(101.34,-5.13),
		Vector2(101.34,3.7), Vector2(90,3.7), Vector2(76,3.7)]))
	var loop := Port.points(Port.PLAN.data.loop)
	await _follow_port(loop.slice(0,5))
	var ferry := Port.points(Port.PLAN.data.ferry)
	await _follow_port(ferry)
	_check("C01F", player.global_position.distance_to(Vector3(103,.18,-41))<.4, "Walk to ferry")
	ferry.reverse()
	await _follow_port(ferry)
	await _follow_port(loop.slice(5))
	await _follow_port(Port.points(Port.PLAN.data.cafe))
	await _walk(Vector2(81.6,20.8))
	await _walk(Vector2(81.6,17.4))
	await _walk(Vector2(76,17.4))
	await _walk(Vector2(76,21))
	var reverse := Port.points(Port.PLAN.data.promenade)
	var garden := reverse.find(Vector2(105,32))
	await _follow_port(reverse.slice(0, garden+1))
	# The sheltered seat is reached through the gap between the two eastern posts.
	await _follow_port(PackedVector2Array([Vector2(106,29.33), Vector2(106,27.51),
		Vector2(106,29.33), Vector2(105,32)]))
	await _follow_port(reverse.slice(garden+1))
	reverse.reverse()
	await _follow_port(reverse)
	shore.reverse()
	await _follow_port(shore.slice(1))
	_check("C02",player.global_position.distance_to(Vector3(26,.16,42))<.4,"Reach Chartwell")
	shore.reverse()
	await _follow_port(shore)
	bridge.reverse()
	await _follow_port(bridge)
	_check("C03",player.cash==cash and player.global_position.x < -13.,"Return to A on foot")
	var onward: PackedVector2Array = hud.build_gps_route_world(Vector2(26,42),Vector2(103,-41))
	_check("C04",onward.has(Vector2(56,34)) and onward.has(Vector2(103,-10.9)), "B to ferry via quay crossing")
	var back: PackedVector2Array = hud.build_gps_route_world(Vector2(103,-41),Vector2(26,42))
	onward.reverse()
	_check("C05",onward == back,"Reverse GPS route matches")
