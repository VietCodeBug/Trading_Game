extends RefCounted


static func release(city: Node3D) -> void:
	var tree := city.get_tree()
	var world := city.get_node("DistrictAWorld") as DistrictAWorld
	var sound_manager := world._get_sound_manager()
	if sound_manager:
		sound_manager.set_city_ambient(false)
	for sound in tree.root.find_children("*", "AudioStreamPlayer", true, false):
		sound.stop()
	city.queue_free()
	# The mixer needs wall time to retire stopped streams even with --fixed-fps.
	var deadline := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(10)
		await tree.process_frame
