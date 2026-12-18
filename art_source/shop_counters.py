"""Build the CC0 shop kit with Blender 4.3, without importing scripts from downloaded files.
Run blender -b -t 2 -P art_source/shop_counters.py -- /path/to/polyhaven
Input layout per asset: <asset>/<asset>.gltf and its original Poly Haven 1K dependencies.
"""

import sys
from pathlib import Path
from math import cos, sin

import bpy
import bmesh
from mathutils import Matrix, Vector

ASSETS = {
    "Fluted": "modern_wooden_cabinet",
    "OakDrawers": "vintage_wooden_drawer_01",
    "Painted": "painted_wooden_cabinet",
    "ServiceDesk": "metal_office_desk",
    "Register": "CashRegister_01",
    "Brewer": "CoffeeCart_01",
    "Pots": "pot_enamel_01",
    "Books": "book_encyclopedia_set_01",
    "Laptop": "classic_laptop",
    "Stereo": "boombox",
    "Stationery": "stationery_supplies",
    "Clipboard": "clipboard",
    "Box": "wooden_crate_01",
    "Toolcase": "metal_toolbox",
    "Shelf": "wooden_display_shelves_01",
    "Groceries": "long_life_food",
    "Cake": "carrot_cake",
    "Pastry": "croissant",
    "Lime": "food_lime_01",
}

src = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
out = Path(__file__).resolve().parents[1] / "game/assets/counters/shop_kit.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)


def prepare(name, key):
    bpy.ops.object.select_all(action="DESELECT")
    old_images = set(bpy.data.images)
    bpy.ops.import_scene.gltf(filepath=str(src / key / (key + ".gltf")))
    objects = [o for o in bpy.context.selected_objects if o.type == "MESH"]
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    if name == "Stationery":
        # The download is an exploded catalogue layout. Stand the pens inside the cup.
        for i, item in enumerate(objects):
            if "pencilcup" in item.name:
                continue
            points = [item.matrix_world @ Vector(p) for p in item.bound_box]
            center = sum(points, Vector()) / 8
            if "eraser" in item.name:
                item.matrix_world = (
                    Matrix.Translation(Vector((0.013, 0, -0.067)) - center) @ item.matrix_world
                )
                continue
            angle = i * 2.4
            base = Vector((0.097 + 0.017 * cos(angle), 0.017 * sin(angle), -0.061))
            rot = Matrix.Rotation(angle, 4, "Z") @ Matrix.Rotation(-1.43, 4, "Y")
            center.x = min(p.x for p in points)
            item.matrix_world = (
                Matrix.Translation(base) @ rot @ Matrix.Translation(-center) @ item.matrix_world
            )
    if name in (
        "Stationery",
        "Pots",
        "Toolcase",
        "Clipboard",
        "Lime",
        "Pastry",
        "Cake",
        "Groceries",
        "Box",
        "Books",
    ):
        for image in set(bpy.data.images) - old_images:
            if image.size[0] > 512:
                image.scale(512, 512)
    bpy.ops.object.join()
    obj = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    mesh = obj.data
    if name == "Brewer":
        # Keep the complete countertop load, omit the trolley and its trailing wall cord.
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < 1.052 or v.co.y > 0.25], context="VERTS")
        bm.to_mesh(mesh)
        bm.free()
    if name == "Shelf":
        mesh.transform(Matrix.Rotation(-1.57079633, 4, "Z"))
    if name in ("Brewer", "Laptop", "Books", "Fluted", "Toolcase", "Clipboard", "Pots", "Cake", "Lime"):
        mod = obj.modifiers.new("Street LOD", "DECIMATE")
        budget = {"Brewer": 11000, "Lime": 920, "Cake": 3600}.get(name, 5600)
        mod.ratio = min(1, budget / len(mesh.polygons))
        bpy.ops.object.modifier_apply(modifier=mod.name)
    # Bottom-centred unit bounds. The game fits each mesh to the original collision body.
    points = [v.co for v in obj.data.vertices]
    lo = Vector(min(p[i] for p in points) for i in range(3))
    hi = Vector(max(p[i] for p in points) for i in range(3))
    center = (lo + hi) * 0.5
    center.z = lo.z
    diagonal = Matrix.Diagonal(Vector(1.0 / d for d in hi - lo)).to_4x4()
    obj.data.transform(diagonal @ Matrix.Translation(-center))
    obj.data.update()
    obj.name = obj.data.name = name
    print("KIT", name, hi - lo, len(obj.data.polygons))


for name, key in ASSETS.items():
    prepare(name, key)
for obj in list(bpy.context.scene.objects):
    if obj.name not in ASSETS:
        bpy.data.objects.remove(obj, do_unlink=True)
bpy.ops.export_scene.gltf(
    filepath=str(out),
    export_format="GLB",
    export_animations=False,
    export_image_format="JPEG",
    export_jpeg_quality=90,
)
