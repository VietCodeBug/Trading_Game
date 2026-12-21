extends "res://tests/district_b_walk_qa.gd"
## Headless. Walk from the entrance to each service area and back, then
## activate each seating hotspot separately. Reuse the normal player and HUD.

const ROOMS := {
	"mina_mart": ["PantryRoom", 0],
	"coffee": ["RoastRoom", 3],
	"diner": ["KitchenRoom", 4],
	"tech247": ["CircuitRoom", 0],
}


func _start_walk() -> void:
	player.game_minutes = 917


func _walk_route() -> void:
	for id in ROOMS:
		world.enter_shop_interior(id, player, true)
		await _frames(4)
		var room: Node3D = world._shop_interiors[id].root
		var kit := room.find_child(ROOMS[id][0], true, false) as MeshInstance3D
		_check(id, kit != null and kit.is_visible_in_tree() and kit.material_override is ShaderMaterial,
				"Loaded shop dressing under the current room")
		var x := room.position.x
		if id == "mina_mart":
			# Pass the west end of the gondola on the way to the scanner.
			await _walk(Vector2(x - 1.14, 2.99))
			await _walk(Vector2(x - 2.28, -0.64))
			await _walk(Vector2(x - 1.14, 2.99))
		else:
			await _walk(Vector2(x, -0.83))
		await _walk(Vector2(x, 3.08))
		Input.action_release("move_up")
		await _frames(3)
		world.update_nearest_interactable(player.global_position, false)
		_check(id, world.get_nearest_target_id() == "exit_shop:" + id, "Exit reachable on foot")
		for i in ROOMS[id][1]:
			var seat := "sit_spot:%s_%d" % [id, i]
			var prompted := _interact_at(seat)
			await _frames(4)
			var sat := player.is_seated
			if sat:
				_key(KEY_E)
				await _frames(4)
			_check(seat, prompted and sat and not player.is_seated, "Sit and stand using E")
		world.exit_shop_interior(player, true)
		await _frames(3)
		_check(id, not room.is_visible_in_tree() and world.active_interior_id == "", "Room hidden after exit")
