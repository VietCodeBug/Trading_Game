extends "res://tests/district_a_qa.gd"
## Check atlas switching and a real save/reload on the new ferry pontoon.
const Store := preload("res://game/save/campaign_store.gd")
const Port := preload("res://game/city/district_c.gd")
const Cleanup := preload("res://tests/city_qa_cleanup.gd")


func _run() -> void:
	if not _use_isolated_profile():
		quit(2)
		return
	_load_city()
	await _frames(8)
	_key(KEY_M)
	await _frames(3)
	hud.district_buttons["C"].pressed.emit()
	await _frames(3)
	_check("MAPC", hud.full_map_ctrl.port and hud._get_active_waypoint().distance_to(Port.GATE) < .1,
		"Atlas C selects port and sets pin")
	hud.district_buttons["B"].pressed.emit()
	await _frames(2)
	_check("MAPB", hud.full_map_ctrl.harbor and not hud.full_map_ctrl.port, "Back to market")
	_key(KEY_M)
	await _frames(4)
	player.teleport_to(Vector3(103, .22, -41), -PI/2, 0)
	await _frames(6)
	_key(KEY_M)
	await _frames(3)
	_check("FERRY", hud.full_map_ctrl.port, "M opens East Port on the ferry pontoon")
	hud._set_waypoint_safe(Port.GATE, "Gate")
	_key(KEY_M)
	await _frames(3)
	var p := player.global_position
	_key(KEY_F5)
	await _frames(3)
	var saved: Dictionary = city.saves.read(Store.MANUAL)
	_check("SAVEC", not saved.is_empty() and saved.player.pos.distance_to(p) < .25, "F5 inside C")
	if not saved.is_empty():
		_key(KEY_F9)
		await _frames(3)
		var manual: Button = city.confirmation.find_child("manual", true, false)
		manual.pressed.emit()
		await scene_changed
		city = current_scene
		player = city.get_node("RigPlayer")
		await _frames(12)
		_check("LOADC", player.global_position.distance_to(p) < .2 and player.is_on_floor()
			and player.active_waypoint.distance_to(Port.GATE) < .1, "F9 restores ferry position and pin")
	print("MAP/SAVE QA: ", passed, " passed, ", failed, " failed")
	await Cleanup.release(city)
	quit(0 if failed == 0 else 1)
