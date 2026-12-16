extends SceneTree

# godot --headless --fixed-fps 60 --script res://tests/ian_v2_qa.gd
# Use the raw candidate directly. An integration fallback could hide a missing V2.
const ORIGINAL := "res://3D/base_basic_pbr.glb"
const CANDIDATE := "res://game/characters/ian_v2/ian_v2.glb"
const SAMPLES := [0.0, 0.25, 0.5, 0.75, 1.0]
const MAX_CORNER_DRIFT := 0.06
const HIPS := ^"Armature/Skeleton3D:Hips"

var tracks := 0
var samples := 0
var max_drift := 0.0
var max_root_delta := 0.0

# The headless renderer cannot bake skeleton poses. Reconstruct all vertex
# positions on the CPU from Godot's imported arrays, skin and evaluated poses.
class Surface:
	var vertices: PackedVector3Array
	var weights: PackedFloat32Array
	var joints: PackedInt32Array
	var stride: int
	var ends := PackedInt32Array()

	func read(arrays: Array, used: PackedByteArray) -> bool:
		vertices = arrays[Mesh.ARRAY_VERTEX]
		weights = arrays[Mesh.ARRAY_WEIGHTS]
		joints = arrays[Mesh.ARRAY_BONES]
		stride = 8 if weights.size() == 8 * vertices.size() else 4
		if vertices.is_empty() or joints.size() != weights.size() or weights.size() != stride * vertices.size():
			return false
		# Skip trailing zeroes when evaluating hundreds of poses per rig.
		ends.resize(vertices.size())
		for i in vertices.size():
			var total := 0.0
			for k in stride:
				var j := i * stride + k
				if joints[j] < 0 or joints[j] >= used.size() or not is_finite(weights[j]) or weights[j] < 0:
					return false
				if weights[j] > 0:
					ends[i] = j + 1
					used[joints[j]] = 1
				total += weights[j]
			# Imported UNORM16 weights can lose one quantization step per influence.
			if absf(total - 1.0) > stride / 65535.0:
				push_error("Vertex %d has total weight %.8f" % [i, total])
				return false
		return true

	func bounds(palette: Array[Transform3D]) -> AABB:
		var box := AABB()
		for i in vertices.size():
			var vertex := vertices[i]
			var offset := i * stride
			var position := Vector3.ZERO
			for j in range(offset, ends[i]):
				position += weights[j] * (palette[joints[j]] * vertex)
			if not position.is_finite():
				return AABB()
			box = AABB(position, Vector3.ZERO) if i == 0 else box.expand(position)
		return box

class Rig extends StudioAnimRig:
	var model: Node3D
	var skin: Skin
	var bones := PackedInt32Array()
	var surfaces: Array[Surface] = []

	func inspect_skin(path: String) -> bool:
		var scene := load(path) as PackedScene
		if not scene:
			return false
		model = scene.instantiate()
		add_child(model)
		skeleton = model.get_node_or_null("Armature/Skeleton3D")
		if not skeleton:
			return false
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		if meshes.size() != 1:
			return false
		var mesh: MeshInstance3D = meshes[0]
		skin = mesh.skin
		if not mesh.mesh or not skin or mesh.get_node_or_null(mesh.skeleton) != skeleton:
			return false
		for i in skin.get_bind_count():
			var bone := skin.get_bind_bone(i)
			if not skin.get_bind_name(i).is_empty():
				bone = skeleton.find_bone(skin.get_bind_name(i))
			if bone < 0 or bone >= skeleton.get_bone_count() or not skin.get_bind_pose(i).is_finite():
				return false
			bones.append(bone)
		var used := PackedByteArray()
		used.resize(bones.size())
		for i in mesh.mesh.get_surface_count():
			var surface := Surface.new()
			if not surface.read(mesh.mesh.surface_get_arrays(i), used):
				return false
			surfaces.append(surface)
			print("%s | %d vertices × %d weights" % [path, surface.vertices.size(), surface.stride])
		for i in used.size():
			if not used[i]:
				push_error("No skin influence for %s" % skeleton.get_bone_name(bones[i]))
				return false
		bind_model(model)
		return not surfaces.is_empty() and anim_player != null

	func sample(clip: String, time: float) -> void:
		if time == 0.0:
			anim_player.stop()
			skeleton.reset_bone_poses()
			anim_player.play(clip)
		anim_player.seek(time, true, true)
		skeleton.force_update_all_bone_transforms()

	func bounds() -> AABB:
		var palette: Array[Transform3D] = []
		for i in bones.size():
			var transform := skeleton.global_transform * skeleton.get_bone_global_pose(bones[i])
			palette.append(transform * skin.get_bind_pose(i))
		var box := AABB()
		for surface in surfaces:
			var part := surface.bounds(palette)
			if part == AABB():
				return part
			box = part if box == AABB() else box.merge(part)
		return box

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var ok := _check()
	quit(0 if ok else 1)

func _same_rig(a: Rig, b: Rig) -> bool:
	if (a.skeleton.get_bone_count() != 52 or b.skeleton.get_bone_count() != 52
			or a.bones.size() != 52 or a.bones != b.bones):
		return false
	for i in a.bones.size():
		if not a.skin.get_bind_pose(i).is_equal_approx(b.skin.get_bind_pose(i)):
			push_error("Inverse bind mismatch at %d" % i)
			return false
	for i in a.skeleton.get_bone_count():
		if (a.skeleton.get_bone_name(i) != b.skeleton.get_bone_name(i)
				or a.skeleton.get_bone_parent(i) != b.skeleton.get_bone_parent(i)
				or not a.skeleton.get_bone_rest(i).is_equal_approx(b.skeleton.get_bone_rest(i))):
			push_error("Bone mismatch at %d" % i)
			return false
	return true

func _check() -> bool:
	var original := Rig.new()
	var candidate := Rig.new()
	root.add_child(original)
	root.add_child(candidate)
	if not original.inspect_skin(ORIGINAL) or not candidate.inspect_skin(CANDIDATE):
		push_error("Cannot validate mesh, skin, weights or animation player")
		return false
	if not _same_rig(original, candidate):
		push_error("Incompatible skeleton or binds")
		return false
	var clips := original.anim_player.get_animation_list()
	if clips.size() != 85 or clips != candidate.anim_player.get_animation_list():
		push_error("Expected all 85 studio clips on both rigs")
		return false
	var failed := PackedStringArray()
	for clip in clips:
		if not _check_clip(original, candidate, clip):
			failed.append(clip)
			push_error("Failed clip %s" % clip)
	for pose in ["open", "fist", "typing", "broom"]:
		for rig: Rig in [original, candidate]:
			rig.sample("Idle", 0.0)
			rig.hand_pose = StudioAnimRig.HandPose.FIST if pose == "fist" else StudioAnimRig.HandPose.OPEN
			rig.live_typing_enabled = true
			if pose == "typing":
				rig.trigger_live_finger_tap(3)
				rig.trigger_live_finger_tap(6)
			rig.post_anim_update(0.0, pose in ["open", "fist"], pose == "typing", pose == "broom")
			rig.skeleton.force_update_all_bone_transforms()
		if not _same_pose(original, candidate):
			failed.append(pose)
	print("IAN V2 QA | %d clips | %d track pairs | %d clip samples + 4 hand poses | max corner drift %.6f m | max root delta %.6f m | %d failures %s" %
		[clips.size(), tracks, samples, max_drift, max_root_delta, failed.size(), failed])
	return failed.is_empty() and samples == clips.size() * SAMPLES.size()

func _check_clip(a: Rig, b: Rig, clip: String) -> bool:
	var src := a.anim_player.get_animation(clip)
	var dst := b.anim_player.get_animation(clip)
	# Godot 4.7.2 drops immutable tracks. The original has one Hips translation
	# plus all rotations except Spine, whose transform is constant.
	if (not src or not dst or src.length <= 0.0 or src.length != dst.length
			or src.get_track_count() != 52 or dst.get_track_count() != 52):
		return false
	var seen := {}
	for i in src.get_track_count():
		var path := src.track_get_path(i)
		var kind := src.track_get_type(i)
		if (path != dst.track_get_path(i) or path.get_subname_count() != 1
				or kind != dst.track_get_type(i) or not src.track_is_enabled(i) or not dst.track_is_enabled(i)
				or src.track_get_key_count(i) <= 0 or src.track_get_key_count(i) != dst.track_get_key_count(i)):
			push_error("Incompatible track %s" % path)
			return false
		var bone := path.get_subname(0)
		if kind == Animation.TYPE_ROTATION_3D and bone != &"Spine" and not seen.has(bone):
			seen[bone] = true
		elif kind != Animation.TYPE_POSITION_3D or path != HIPS:
			push_error("Unexpected track %s" % path)
			return false
		for rig: Rig in [a, b]:
			var node := rig.anim_player.get_node(rig.anim_player.root_node)
			if (node.get_node_or_null(NodePath(path.get_concatenated_names())) != rig.skeleton
					or rig.skeleton.find_bone(bone) < 0):
				push_error("Invalid track %s" % path)
				return false
		for k in src.track_get_key_count(i):
			var value: Variant = src.track_get_key_value(i, k)
			if (not value.is_finite() or value != dst.track_get_key_value(i, k)
					or src.track_get_key_time(i, k) != dst.track_get_key_time(i, k)):
				push_error("Invalid key %d in %s" % [k, path])
				return false
		tracks += 1
	if seen.size() != 51:
		return false
	for fraction: float in SAMPLES:
		var time := src.length * fraction
		a.sample(clip, time)
		b.sample(clip, time)
		if not _same_pose(a, b):
			push_error("Bad sample at %.3fs" % time)
			return false
		samples += 1
	print("%s | %d tracks | %d samples" % [clip, src.get_track_count(), SAMPLES.size()])
	return true

func _same_pose(a: Rig, b: Rig) -> bool:
	var posed := false
	for i in a.skeleton.get_bone_count():
		# World-space comparison includes Hips root motion and parent transforms.
		var ref := a.skeleton.global_transform * a.skeleton.get_bone_global_pose(i)
		var test := b.skeleton.global_transform * b.skeleton.get_bone_global_pose(i)
		if a.skeleton.get_bone_name(i) == &"Hips":
			max_root_delta = maxf(max_root_delta, ref.origin.distance_to(test.origin))
		if (not ref.is_finite() or not test.is_finite() or not ref.is_equal_approx(test)
				or absf(test.basis.determinant() - 1.0) > 0.01):
			push_error("%s pose mismatch" % a.skeleton.get_bone_name(i))
			return false
		if not test.is_equal_approx(b.skeleton.get_bone_global_rest(i)):
			posed = true
	var ref_box := a.bounds()
	var box := b.bounds()
	var drift := maxf(box.position.distance_to(ref_box.position), box.end.distance_to(ref_box.end))
	max_drift = maxf(max_drift, drift)
	if (not box.has_volume() or not ref_box.has_volume() or not box.is_finite()
			or box.size.length() > 3.0 or drift > MAX_CORNER_DRIFT):
		push_error("Bounds %s vs %s" % [ref_box, box])
		return false
	return posed
