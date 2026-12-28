extends "res://tests/district_a_qa.gd"

const Shift := preload("res://game/itch/shift.gd")

func tap(point: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
		await _frames(2)

func _run() -> void:
	if not _use_isolated_profile():
		quit(1)
		return
	var trial := Shift.new()
	trial.begin(-1,10)
	trial.land(-1)
	trial.inspect()
	trial.decide("add")
	for i in 3:
		trial.land(-1)
	trial.settle()
	trial.settle()
	_check("IT01", trial.cash == 54 and trial.hits == 0, "Correct + add pays once")
	trial = Shift.new(false)
	trial.begin(0,20)
	for i in 3:
		trial.land(trial.lanes[i])
	trial.inspect()
	trial.decide("keep")
	_check("IT02", trial.total() == 46, "No bet, replay phone fee")
	_load_city()
	await _frames(6)
	hud.open_phone_app("jobs")
	await _frames(4)
	var cash = player.cash
	var minute = hud.market.minute
	_check("IT03", _press_button(hud.phone_screens.jobs,"Ca thử  ·  Tin vịt ở Bưu Cục") and paused, "Open via Jobs")
	if paused:
		var app = hud.hud_root.get_child(-1)
		await tap(Vector2(260,665))
		for n in 8:
			if n == 1:
				await tap(Vector2(310,663))
				await tap(Vector2(510,665))
				_check("IT04", app.run.cash == 34, "Withdraw 70 percent")
			await tap(Vector2(340+300*app.run.lanes[n],305))
			await _frames(90)
			if n == 3:
				await tap(Vector2(260,665))
		_check("IT05", app.run.phase == Shift.Phase.RESULT and app.run.total() == 58, "Eight accurate throws")
		_check("IT06", player.cash == cash and minute == hud.market.minute, "Isolated campaign")
		app.leave()
		await _frames(2)
		_check("IT07", not paused, "Resume")
	print("ITCH QA: %d passed, %d failed" % [passed,failed])
	await preload("res://tests/city_qa_cleanup.gd").release(city)
	quit(int(failed > 0))
