"""
Exact Mathematical Retargeter to ORIGINAL UNTOUCHED 3D/base_basic_pbr.glb (ZERO decimation, ZERO mesh edits!).
Reads Ian's original A-pose 52-bone skeleton directly from 3D/base_basic_pbr.glb, computes exact canonical
T-pose alignment in math only, retargets all 85 real CC0 studio animations from Quaternius UAL1 + UAL2,
and exports an animation-only GLB (game/characters/ian_orig_anims.glb) that plays directly on 3D/base_basic_pbr.glb!
"""
import os
import bpy
from mathutils import Vector, Quaternion

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
ORIG_IAN = os.path.join(ROOT, "3D", "base_basic_pbr.glb")
UAL_FILES = [
    os.path.join(ROOT, "game", "rig_test", "anim_lib", "UAL1_Standard.glb"),
    os.path.join(ROOT, "game", "rig_test", "anim_lib", "UAL2_Standard.glb"),
]
OUT_DIR = os.path.join(ROOT, "game", "characters")
os.makedirs(OUT_DIR, exist_ok=True)
OUT_ANIMS = os.path.join(OUT_DIR, "ian_orig_anims.glb")

BONE_MAP = {
    "pelvis": "Hips",
    "spine_01": "Spine",
    "spine_02": "Spine1",
    "spine_03": "Spine2",
    "neck_01": "Neck",
    "Head": "Head",
    "clavicle_l": "LeftShoulder",
    "upperarm_l": "LeftArm",
    "lowerarm_l": "LeftForeArm",
    "hand_l": "LeftHand",
    "thumb_01_l": "LeftHandThumb1",
    "thumb_02_l": "LeftHandThumb2",
    "thumb_03_l": "LeftHandThumb3",
    "index_01_l": "LeftHandIndex1",
    "index_02_l": "LeftHandIndex2",
    "index_03_l": "LeftHandIndex3",
    "middle_01_l": "LeftHandMiddle1",
    "middle_02_l": "LeftHandMiddle2",
    "middle_03_l": "LeftHandMiddle3",
    "ring_01_l": "LeftHandRing1",
    "ring_02_l": "LeftHandRing2",
    "ring_03_l": "LeftHandRing3",
    "pinky_01_l": "LeftHandPinky1",
    "pinky_02_l": "LeftHandPinky2",
    "pinky_03_l": "LeftHandPinky3",
    "clavicle_r": "RightShoulder",
    "upperarm_r": "RightArm",
    "lowerarm_r": "RightForeArm",
    "hand_r": "RightHand",
    "thumb_01_r": "RightHandThumb1",
    "thumb_02_r": "RightHandThumb2",
    "thumb_03_r": "RightHandThumb3",
    "index_01_r": "RightHandIndex1",
    "index_02_r": "RightHandIndex2",
    "index_03_r": "RightHandIndex3",
    "middle_01_r": "RightHandMiddle1",
    "middle_02_r": "RightHandMiddle2",
    "middle_03_r": "RightHandMiddle3",
    "ring_01_r": "RightHandRing1",
    "ring_02_r": "RightHandRing2",
    "ring_03_r": "RightHandRing3",
    "pinky_01_r": "RightHandPinky1",
    "pinky_02_r": "RightHandPinky2",
    "pinky_03_r": "RightHandPinky3",
    "thigh_l": "LeftUpLeg",
    "calf_l": "LeftLeg",
    "foot_l": "LeftFoot",
    "ball_l": "LeftToeBase",
    "thigh_r": "RightUpLeg",
    "calf_r": "RightLeg",
    "foot_r": "RightFoot",
    "ball_r": "RightToeBase",
}


def topo_order(arm_obj):
    order, visited = [], set()
    def visit(b):
        if b.name in visited: return
        if b.parent: visit(b.parent)
        visited.add(b.name)
        order.append(b.name)
    for b in arm_obj.data.bones:
        visit(b)
    return order


def compute_canonical_tpose_rotations(arm_tgt, tgt_order):
    """Pose arm_tgt temporarily into canonical T-pose (arms horizontal +-X palm-down, legs vertical)
    ONLY to record its world-space T-pose bone orientations R_T_tpose[b], then reset pose back to original A-pose!"""
    bpy.context.view_layer.objects.active = arm_tgt
    arm_tgt.select_set(True)
    bpy.ops.object.mode_set(mode="POSE")
    for pb in arm_tgt.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion((1, 0, 0, 0))
        pb.location = Vector((0, 0, 0))
    bpy.context.view_layer.update()

    def pose_world_rot(bname, q_world_delta):
        pb = arm_tgt.pose.bones.get(bname)
        if not pb: return
        m_cur = pb.matrix.to_3x3().to_quaternion()
        m_target = q_world_delta @ m_cur
        if pb.parent:
            m_par = pb.parent.matrix.to_3x3().to_quaternion()
            m_rest_local = (pb.parent.bone.matrix_local.to_3x3().inverted() @ pb.bone.matrix_local.to_3x3()).to_quaternion()
            q_basis = (m_par @ m_rest_local).inverted() @ m_target
        else:
            q_basis = pb.bone.matrix_local.to_3x3().to_quaternion().inverted() @ m_target
        pb.rotation_quaternion = q_basis
        bpy.context.view_layer.update()

    def align(bname, ch_name, tgt_dir):
        pb = arm_tgt.pose.bones.get(bname)
        ch = arm_tgt.pose.bones.get(ch_name)
        if pb and ch:
            pose_world_rot(bname, (ch.head - pb.head).normalized().rotation_difference(Vector(tgt_dir).normalized()))

    align("LeftUpLeg", "LeftLeg", (0, 0, -1))
    align("LeftLeg", "LeftFoot", (0, 0, -1))
    align("RightUpLeg", "RightLeg", (0, 0, -1))
    align("RightLeg", "RightFoot", (0, 0, -1))
    align("LeftArm", "LeftForeArm", (1, 0, 0))
    align("LeftForeArm", "LeftHand", (1, 0, 0))
    align("LeftHand", "LeftHandMiddle1", (1, 0, 0))
    align("RightArm", "RightForeArm", (-1, 0, 0))
    align("RightForeArm", "RightHand", (-1, 0, 0))
    align("RightHand", "RightHandMiddle1", (-1, 0, 0))

    tgt_world_m = arm_tgt.matrix_world.to_3x3()
    R_T_tpose = {}
    for bname in tgt_order:
        pb = arm_tgt.pose.bones[bname]
        R_T_tpose[bname] = (tgt_world_m @ pb.matrix.to_3x3()).to_quaternion().normalized()

    # Reset back to ORIGINAL UNTOUCHED A-pose rest!
    for pb in arm_tgt.pose.bones:
        pb.rotation_quaternion = Quaternion((1, 0, 0, 0))
    bpy.context.view_layer.update()
    bpy.ops.object.mode_set(mode="OBJECT")
    return R_T_tpose


def retarget_to_original():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = 30

    # 1. Load ORIGINAL UNTOUCHED Ian armature (discard mesh so output is lightweight anim-only GLB!)
    bpy.ops.import_scene.gltf(filepath=ORIG_IAN)
    arm_tgt = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    arm_tgt.name = "Armature"
    for obj in list(bpy.data.objects):
        if obj.type == "MESH":
            bpy.data.objects.remove(obj, do_unlink=True)

    tgt_order = topo_order(arm_tgt)
    tgt_world_m = arm_tgt.matrix_world.to_3x3()

    # Record ORIGINAL UNTOUCHED rest orientations & parent-relative rest rotations
    R_T_orig_rest = {}
    R_T_orig_local = {}
    tgt_parent = {}
    for bname in tgt_order:
        b = arm_tgt.data.bones[bname]
        R_T_orig_rest[bname] = (tgt_world_m @ b.matrix_local.to_3x3()).to_quaternion().normalized()
        if b.parent:
            tgt_parent[bname] = b.parent.name
            R_T_orig_local[bname] = (R_T_orig_rest[b.parent.name].inverted() @ R_T_orig_rest[bname]).normalized()
        else:
            tgt_parent[bname] = None
            R_T_orig_local[bname] = R_T_orig_rest[bname]

    # Compute virtual canonical T-pose orientation in math ONLY (original rest pose stays 100% untouched!)
    R_T_tpose = compute_canonical_tpose_rotations(arm_tgt, tgt_order)

    tgt_hips_head = arm_tgt.matrix_world @ arm_tgt.data.bones["Hips"].head_local
    tgt_hips_z = max(0.5, float(tgt_hips_head.z))
    print(f"Original Ian Armature ready (UNTOUCHED A-pose rest): {len(tgt_order)} bones, Hips Z={tgt_hips_z:.4f}")

    for pb in arm_tgt.pose.bones:
        pb.rotation_mode = "QUATERNION"

    arm_tgt.animation_data_create()
    retargeted_actions = []
    seen_names = set()

    for ual_path in UAL_FILES:
        print(f"\n=== Importing {os.path.basename(ual_path)} ===")
        before_objs = set(bpy.data.objects)
        before_acts = set(bpy.data.actions)
        bpy.ops.import_scene.gltf(filepath=ual_path)
        new_objs = [o for o in bpy.data.objects if o not in before_objs]
        new_acts = [a for a in bpy.data.actions if a not in before_acts]

        arm_src = next((o for o in new_objs if o.type == "ARMATURE"), None)
        if not arm_src:
            continue

        src_actions = []
        if arm_src.animation_data:
            for tr in arm_src.animation_data.nla_tracks:
                for st in tr.strips:
                    if st.action and st.action not in src_actions:
                        src_actions.append(st.action)
                tr.mute = True
        for a in new_acts:
            if a not in src_actions:
                src_actions.append(a)

        src_world_m = arm_src.matrix_world.to_3x3()
        R_S_tpose = {}
        tpose_act = next((a for a in src_actions if "TPose" in a.name), None)
        if tpose_act and arm_src.animation_data:
            arm_src.animation_data.action = tpose_act
            scene.frame_set(int(tpose_act.frame_range[0]))
            bpy.context.view_layer.update()
            for sname in BONE_MAP.keys():
                pb = arm_src.pose.bones.get(sname)
                if pb:
                    R_S_tpose[sname] = (src_world_m @ pb.matrix.to_3x3()).to_quaternion().normalized()
            src_hips_rest_pos = arm_src.matrix_world @ arm_src.pose.bones["pelvis"].head
        else:
            for sname in BONE_MAP.keys():
                b = arm_src.data.bones.get(sname)
                if b:
                    R_S_tpose[sname] = (src_world_m @ b.matrix_local.to_3x3()).to_quaternion().normalized()
            src_hips_rest_pos = arm_src.matrix_world @ arm_src.data.bones["pelvis"].head_local

        height_ratio = tgt_hips_z / max(0.5, float(src_hips_rest_pos.z))
        tgt_to_src = {t: s for s, t in BONE_MAP.items() if s in R_S_tpose}

        for src_act in src_actions:
            base_name = src_act.name.split(".")[0]
            if base_name in seen_names:
                continue
            seen_names.add(base_name)

            f_start = int(round(src_act.frame_range[0]))
            f_end = max(f_start + 1, int(round(src_act.frame_range[1])))
            step = 1 if (f_end - f_start) <= 180 else 2

            arm_src.animation_data.action = src_act
            tgt_act = bpy.data.actions.new(name=base_name)
            arm_tgt.animation_data.action = tgt_act

            prev_q = {}
            for frame in range(f_start, f_end + 1, step):
                scene.frame_set(frame)
                bpy.context.view_layer.update()

                # Compute exact target world orientation using T-pose reference alignment!
                R_T_cur = {}
                for tname in tgt_order:
                    sname = tgt_to_src.get(tname)
                    if sname and sname in arm_src.pose.bones:
                        pb_s = arm_src.pose.bones[sname]
                        R_S_cur = (src_world_m @ pb_s.matrix.to_3x3()).to_quaternion().normalized()
                        delta_w = (R_S_cur @ R_S_tpose[sname].inverted()).normalized()
                        R_T_cur[tname] = (delta_w @ R_T_tpose[tname]).normalized()
                    else:
                        par = tgt_parent[tname]
                        R_T_cur[tname] = (R_T_cur[par] @ R_T_orig_local[tname]).normalized() if par else R_T_orig_rest[tname]

                # Convert back into ORIGINAL UNTOUCHED A-pose rest basis!
                out_f = frame - f_start + 1
                for tname in tgt_order:
                    pb_t = arm_tgt.pose.bones[tname]
                    par = tgt_parent[tname]
                    if par:
                        q_basis = ((R_T_cur[par] @ R_T_orig_local[tname]).inverted() @ R_T_cur[tname]).normalized()
                    else:
                        q_basis = (R_T_orig_rest[tname].inverted() @ R_T_cur[tname]).normalized()

                    if tname in prev_q and q_basis.dot(prev_q[tname]) < 0.0:
                        q_basis = -q_basis
                    prev_q[tname] = q_basis.copy()

                    pb_t.rotation_quaternion = q_basis
                    pb_t.keyframe_insert(data_path="rotation_quaternion", frame=out_f)

                cur_pelvis = arm_src.matrix_world @ arm_src.pose.bones["pelvis"].head
                delta_p = (cur_pelvis - src_hips_rest_pos) * height_ratio
                hips_loc = R_T_orig_rest["Hips"].inverted() @ delta_p
                pb_hips = arm_tgt.pose.bones["Hips"]
                pb_hips.location = hips_loc
                pb_hips.keyframe_insert(data_path="location", frame=out_f)

            retargeted_actions.append(tgt_act)
            arm_tgt.animation_data.action = None
            print(f"  Retargeted [{len(retargeted_actions):2d}] {base_name}")

        for obj in new_objs:
            if obj.name in bpy.data.objects:
                bpy.data.objects.remove(obj, do_unlink=True)
        for a in new_acts:
            if a.name in bpy.data.actions and a not in retargeted_actions:
                bpy.data.actions.remove(a, do_unlink=True)

    for act in retargeted_actions:
        tr = arm_tgt.animation_data.nla_tracks.new()
        tr.name = act.name
        st = tr.strips.new(act.name, 1, act)
        st.name = act.name

    # Add a tiny 1-triangle skinned dummy mesh so glTF exports a real skin (all 52 joints)
    # and Godot imports proper Skeleton3D:BoneName animation tracks!
    dummy_mesh = bpy.data.meshes.new("DummySkinMesh")
    dummy_mesh.from_pydata([(0.0, 0.0, 0.0), (0.0005, 0.0, 0.0), (0.0, 0.0005, 0.0)], [], [(0, 1, 2)])
    dummy_mesh.update()
    dummy_obj = bpy.data.objects.new("DummySkin", dummy_mesh)
    bpy.context.collection.objects.link(dummy_obj)
    dummy_obj.parent = arm_tgt
    vg = dummy_obj.vertex_groups.new(name="Hips")
    vg.add([0, 1, 2], 1.0, "REPLACE")
    mod = dummy_obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_tgt

    bpy.ops.object.select_all(action="DESELECT")
    arm_tgt.select_set(True)
    dummy_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_tgt

    bpy.ops.export_scene.gltf(
        filepath=OUT_ANIMS,
        export_format="GLB",
        export_yup=True,
        export_skins=True,
        export_def_bones=False,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_nla_strips=True,
        export_force_sampling=True,
        export_sampling_interpolation_fallback="LINEAR",
        export_optimize_animation_size=True,
        use_selection=True,
    )
    print(f"\nEXPORTED {len(retargeted_actions)} REAL ANIMATIONS FOR ORIGINAL UNTOUCHED IAN -> {OUT_ANIMS} ({os.path.getsize(OUT_ANIMS)/1e6:.2f} MB)!")


if __name__ == "__main__":
    retarget_to_original()
