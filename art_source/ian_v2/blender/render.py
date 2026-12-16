"""Blender 4.3 batch orthographic studio for the IAN review."""

import sys
from math import cos, radians, sin
from pathlib import Path

import bpy
from mathutils import Vector

source, directory, *shots = sys.argv[sys.argv.index("--") + 1 :]
out = Path(directory)
out.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
bpy.ops.import_scene.gltf(
    filepath=str(Path(source).resolve()), merge_vertices=True, import_pack_images=True
)
rig = next(o for o in scene.objects if o.type == "ARMATURE")
model = next(o for o in scene.objects if o.type == "MESH")
rig.animation_data_clear()
for bone in rig.pose.bones:
    bone.matrix_basis.identity()
bpy.context.view_layer.update()
print("MESH", len(model.data.vertices), len(model.data.polygons), model.matrix_world, model.dimensions)
for name in ["Head", "RightArm", "LeftArm", "RightHand", "LeftHand", "LeftHandMiddle3"]:
    b = rig.pose.bones[name]
    print(name, rig.matrix_world @ b.head, rig.matrix_world @ b.tail)
scene.render.engine = "CYCLES"
scene.cycles.samples = 24 if not shots else 12
scene.cycles.max_bounces = 2
scene.cycles.use_denoising = False
scene.cycles.use_adaptive_sampling = False
scene.view_settings.exposure = -0.45
scene.render.film_transparent = True
scene.render.use_persistent_data = True
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"
scene.world = bpy.data.worlds.new("Studio")
scene.world.color = (0.4,) * 3
scene.use_nodes = True
tree = scene.node_tree
tree.nodes.clear()
over = tree.nodes.new("CompositorNodeAlphaOver")
over.inputs[1].default_value = (0.82, 0.82, 0.82, 1)
tree.links.new(tree.nodes.new("CompositorNodeRLayers").outputs["Image"], over.inputs[2])
tree.links.new(over.outputs[0], tree.nodes.new("CompositorNodeComposite").inputs[0])


def aim(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()


for p, energy, size in [((-2, -3, 4), 300, 3), ((2, -1, 2), 80, 3), ((1, 2, 3), 220, 2)]:
    bpy.ops.object.light_add(type="AREA", location=p)
    light = bpy.context.object
    light.data.energy = energy
    light.data.shape = "DISK"
    light.data.size = size
    aim(light, (0, 0, 1))
bpy.ops.object.camera_add()
camera = scene.camera = bpy.context.object
camera.data.type = "ORTHO"
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "WEBP"
scene.render.image_settings.quality = 94


def shot(label, angle=0, center=(0, 0, 0.95), scale=2.04, size=(644, 1000), elev=0):
    if shots and label not in shots:
        return
    a = radians(angle)
    camera.location = Vector(center) + Vector((sin(a), -cos(a), elev)) * 4
    aim(camera, center)
    camera.data.ortho_scale = scale
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = str(out / (label + ".webp"))
    bpy.ops.render.render(write_still=True)


for i, label in enumerate(
    ("front", "front45", "left", "back45", "back", "back315", "right", "front315")
):
    shot(label, i * 45)
shot("face", 0, (0, -0.05, 1.655), 0.61, (768, 768))
shot("hands", 30, (0.44, 0, 0.835), 0.375, (720, 720))
shot("clothing", -18, (0, 0, 1.08), 0.86, (720, 720))
shot("right_hand", -60, (-0.44, 0, 0.835), 0.375, (720, 720))
shot("shoes", 28, (0, 0, 0.20), 0.70, (800, 558), 0.1)
# Rotate only this temporary pose, never apply as rest.
if "study" in shots:
    sys.path.insert(0, str(Path(__file__).parent))
    import expressions

    shots = ["portrait", "wireframe", "wire_face", "smile", "sleepy", "worried"]
    scene.cycles.samples = 18
    shot("portrait", 20, (0, 0, 1.49), 0.99, (900, 900))
    expressions.save_study(model, rig, out.parent.parent / "blender" / "ian_v2.blend")
    for expression in ["Smile", "Sleepy", "Worried"]:
        key = model.data.shape_keys.key_blocks[expression]
        key.value = 1.0
        shot(expression.lower(), 0, (0, 0, 1.65), 0.58, (560, 560))
        key.value = 0.0
    expressions.wire(model)
    shot("wireframe", -15, size=(1000, 1500))
    shot("wire_face", 10, (0, 0, 1.65), 0.58, (850, 850))
if not shots or "t_pose" in shots:
    for side, sign in [("Left", 1), ("Right", -1)]:
        for parent, child in [("Arm", "ForeArm"), ("ForeArm", "Hand"), ("Hand", "HandMiddle1")]:
            b = rig.pose.bones[side + parent]
            v = rig.pose.bones[side + child].head - b.head
            mat = b.matrix.copy()
            rotated = (v.rotation_difference(Vector((sign, 0, 0))).to_matrix() @ mat.to_3x3()).to_4x4()
            rotated.translation = mat.translation
            b.matrix = rotated
            bpy.context.view_layer.update()
    shot("t_pose", 0, scale=2.04, size=(1000, 1000))
