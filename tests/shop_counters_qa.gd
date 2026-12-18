extends "res://tests/district_a_qa.gd"
## Run with godot --headless --fixed-fps 60 --script tests/shop_counters_qa.gd.
## This also detects missing imports when running from a fresh checkout.

const FITTINGS := [
	"Fluted", "OakDrawers", "Painted", "ServiceDesk", "Register", "Brewer",
	"Pots", "Books", "Laptop", "Stereo", "Stationery", "Clipboard", "Box",
	"Toolcase", "Shelf", "Groceries", "Cake", "Pastry", "Lime",
]


func _run() -> void:
	if not _use_isolated_profile():
		quit(2)
		return
	_load_city()
	await _frames(4)
	for part in FITTINGS:
		var instances := world.find_children(part, "MeshInstance3D", true, false)
		var ok := not instances.is_empty()
		for instance: MeshInstance3D in instances:
			var bounds := instance.get_aabb()
			var mat := instance.get_active_material(0) as StandardMaterial3D
			ok = ok and bounds.position.distance_to(Vector3(-0.5, 0, -0.5)) < 0.01
			ok = ok and bounds.size.distance_to(Vector3.ONE) < 0.01
			ok = ok and mat != null and mat.albedo_texture != null
			ok = ok and instance.find_children("*", "CollisionObject3D", true, false).is_empty()
		_check(part, ok, "Bottom-centred textured fittings in live city (%d)" % instances.size())

	for part in ["MinaCheckoutCounter", "FrontCounter", "CheckoutBase", "CafeBarBase",
			"PhoCounter", "TechCounter", "TechBench", "Noticeboard", "Counter", "BuuCucPalletBase"]:
		var body := world.find_child(part + "_Body", true, false) as StaticBody3D
		_check(part, body != null and body.find_children("*", "CollisionShape3D", true, false).size() == 1,
				"Original solid footprint has one collision shape")
	print("SHOP QA: %d passed, %d failed" % [passed, failed])
	world._get_sound_manager().set_city_ambient(false)
	for sound in root.find_children("*", "AudioStreamPlayer", true, false):
		sound.stop()
	city.queue_free()
	# Give the audio thread wall time to retire stopped streams under --fixed-fps.
	var deadline := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(10)
		await process_frame
	quit(0 if failed == 0 else 1)
