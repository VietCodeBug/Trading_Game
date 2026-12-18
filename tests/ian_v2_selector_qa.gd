extends SceneTree

# godot --headless --script res://tests/ian_v2_selector_qa.gd
const IanMesh := RigTestPlayer.IanMesh
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var player := RigTestPlayer.new()
	root.add_child(player)
	_check("original by default", player.current_char_key == "ian")
	var target := player.model_instance.get_node(IanMesh.MODEL) as MeshInstance3D
	var original := target.mesh
	var skin := target.skin
	var skeleton := player.rig.skeleton
	var camera := player.camera
	var collider := player.get_node("Collider") as CollisionShape3D
	var shape := collider.shape
	var socket := player.right_prop_socket
	var anim := player.rig.anim_player
	anim.seek(0.25, true)
	var time := anim.current_animation_position

	player.load_character("ian_v2")
	var loaded := player.current_char_key == "ian_v2" and target.mesh != original
	_check("V2 actually loaded", loaded)
	_check("preserves live rig", target.skin == skin and skeleton == player.rig.skeleton
		and player.right_prop_socket == socket and player.rig.anim_player == anim
		and is_equal_approx(time, anim.current_animation_position))
	_check("preserves camera and collider", player.camera == camera and collider.shape == shape)
	player.load_character("ian_original")
	_check("immediate rollback", player.current_char_key == "ian" and target.mesh == original)

	# Exercise rejection on isolated scene instances. Never edit imported resources.
	if loaded:
		var packed := load(IanMesh.V2_PATH) as PackedScene
		var copy := packed.instantiate()
		var model := copy.get_node(IanMesh.MODEL) as MeshInstance3D
		var rig := model.get_parent() as Skeleton3D
		var check := IanMesh.check_compatibility.bind(player.model_instance, copy, anim)
		_check("valid candidate", check.call() == "")
		var extra := MeshInstance3D.new()
		copy.add_child(extra)
		_check("unexpected extra mesh", check.call() != "")
		extra.free()
		var transform := model.transform
		model.position.y += 0.4
		_check("unexpected mesh transform", check.call() != "")
		model.transform = transform
		var textured := model.mesh
		model.mesh = textured.duplicate()
		model.mesh.surface_set_material(0, StandardMaterial3D.new())
		_check("missing PBR maps", check.call() != "")
		model.mesh = textured
		_check("missing scene", IanMesh.check_compatibility(player.model_instance, null, anim) != "")
		_check("missing animations", IanMesh.check_compatibility(player.model_instance, copy, null) != "")
		# StudioAnimRig duplicates clips per model. Restore this player's test track.
		var clip := anim.get_animation(anim.get_animation_list()[0])
		var path := clip.track_get_path(0)
		clip.track_set_path(0, ^"Armature/Skeleton3D:Missing")
		_check("invalid track", check.call() != "")
		clip.track_set_path(0, path)
		var rest := rig.get_bone_rest(0)
		rig.set_bone_rest(0, Transform3D.IDENTITY)
		_check("changed rest pose", check.call() != "")
		rig.set_bone_rest(0, rest)
		model.skin = model.skin.duplicate()
		model.skin.set_bind_name(0, model.skin.get_bind_name(1))
		_check("wrong bind order", check.call() != "")
		model.skin = skin
		var mesh := model.mesh
		model.mesh = null
		_check("missing mesh", check.call() != "")
		model.mesh = mesh
		rig.clear_bones()
		_check("missing bones", check.call() != "")
		copy.free()
	player.free()
	print("IAN selector QA finished with %d failure(s)" % failures)
	quit(1 if failures else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print("%s %s" % ["PASS" if ok else "FAIL", label])
