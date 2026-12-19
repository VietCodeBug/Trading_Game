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
	var rooms := {
		"mina_mart": "MinaStock", "coffee": "CoffeeBar",
		"diner": "RitaKitchen", "tech247": "TechService",
	}
	for id in rooms:
		var room: Node3D = world._shop_interiors[id].root
		var trim := room.find_child(rooms[id], true, false) as MeshInstance3D
		_check(id, trim != null and trim.material_override is ShaderMaterial
				and not trim.is_visible_in_tree()
				and trim.get_parent().find_children("*", "CollisionObject3D", true, false).is_empty(),
				"Back wall decor is visual only and hidden from the street")
	var tech: Node3D = world._shop_interiors["tech247"].root
	var laptops := world.find_children("Laptop", "MeshInstance3D", true, false)
	_check("Workstation", laptops.size() == 1 and tech.is_ancestor_of(laptops[0]),
			"Only the indoor Tech 24/7 service desk has a laptop")
	var stock := world.district_b.find_child("BarryStockGlass", true, false) as MeshInstance3D
	var showcase := world.district_b.find_child("BarryShowcase", true, false) as MeshInstance3D
	_check("Barry", stock != null and showcase != null and stock.position.x < showcase.position.x - 1.5
			and showcase.position.x + showcase.get_aabb().size.x * 0.5 <= 21.451,
			"Rear display is recessed and the glass stops at the edge of the stall")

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
