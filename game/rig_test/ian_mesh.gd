extends RefCounted

# V2 supplies geometry and materials only. The live skeleton, skin, animation
# player, sockets and camera always belong to the original IAN scene.
const V2_PATH := "res://game/characters/ian_v2/ian_v2.glb"
const MODEL := ^"Armature/Skeleton3D/model"


static func load_v2(original: Node3D, player: AnimationPlayer) -> Mesh:
	var packed: PackedScene
	if ResourceLoader.exists(V2_PATH, "PackedScene"):
		packed = load(V2_PATH) as PackedScene
	var candidate := packed.instantiate() if packed and packed.can_instantiate() else null
	var error := check_compatibility(original, candidate, player)
	var result: Mesh
	if error.is_empty():
		result = (candidate.get_node(MODEL) as MeshInstance3D).mesh
	else:
		push_warning("IAN V2: %s. Using ian_original." % error)
	if candidate:
		candidate.free()
	return result


static func check_compatibility(original: Node3D, candidate: Node, player: AnimationPlayer) -> String:
	if not candidate:
		return "cannot load " + V2_PATH
	var src := original.get_node_or_null(MODEL) as MeshInstance3D
	var dst := candidate.get_node_or_null(MODEL) as MeshInstance3D
	if not src or not dst or not dst.mesh is ArrayMesh or dst.mesh.get_surface_count() == 0:
		return "missing model mesh"
	if candidate.find_children("*", "MeshInstance3D", true, false).size() != 1:
		return "expected a single bound mesh"
	if not dst.transform.is_equal_approx(src.transform):
		return "unexpected mesh transform"
	var mesh := dst.mesh as ArrayMesh
	var required := Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS
	for surface in mesh.get_surface_count():
		var flags := mesh.surface_get_format(surface)
		if mesh.surface_get_array_len(surface) == 0 or (flags & required) != required:
			return "missing skinned vertices"
		var material := mesh.surface_get_material(surface) as StandardMaterial3D
		if not material or not material.albedo_texture or not material.normal_texture or not material.roughness_texture:
			return "missing IAN PBR maps"
	var a := src.get_parent() as Skeleton3D
	var b := dst.get_parent() as Skeleton3D
	if (not a or not b or dst.get_node_or_null(dst.skeleton) != b
			or a.get_bone_count() != b.get_bone_count()):
		return "missing or incompatible skeleton"
	for i in a.get_bone_count():
		if (a.get_bone_name(i) != b.get_bone_name(i) or a.get_bone_parent(i) != b.get_bone_parent(i)
				or not a.get_bone_rest(i).is_equal_approx(b.get_bone_rest(i))):
			return "incompatible bone %s" % a.get_bone_name(i)
	# JOINTS_0 indexes skin binds, which need not follow skeleton bone order.
	if not src.skin or not dst.skin or src.skin.get_bind_count() != dst.skin.get_bind_count():
		return "missing or incompatible skin"
	for i in src.skin.get_bind_count():
		if (src.skin.get_bind_name(i) != dst.skin.get_bind_name(i)
				or src.skin.get_bind_bone(i) != dst.skin.get_bind_bone(i)
				or not src.skin.get_bind_pose(i).is_equal_approx(dst.skin.get_bind_pose(i))):
			return "incompatible skin bind %d" % i
	if not player or player.get_animation_list().size() < 85:
		return "incomplete animation library"
	var target_path := StringName(original.get_path_to(a))
	for clip in player.get_animation_list():
		var anim := player.get_animation(clip)
		if not anim or anim.get_track_count() < 52:
			return "incomplete animation %s" % clip
		for i in anim.get_track_count():
			var path := anim.track_get_path(i)
			if (not anim.track_is_enabled(i) or anim.track_get_key_count(i) == 0
					or path.get_concatenated_names() != target_path
					or path.get_subname_count() != 1 or b.find_bone(path.get_subname(0)) < 0):
				return "incompatible track %s in %s" % [path, clip]
	return ""
