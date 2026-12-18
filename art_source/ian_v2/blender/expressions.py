"""Prototype local facial shapes for the editable Blend only. Never change bind matrices."""

import bpy
import numpy as np


def add_shapes(obj):
    verts = np.empty((len(obj.data.vertices), 3), "f")
    obj.data.vertices.foreach_get("co", verts.ravel())
    x, depth, y = verts.T * 1000
    u = abs(x)
    front = np.clip((-depth - 97) / 42, 0, 1)

    def mask(cx, cy, rx, ry):
        return front * np.exp(-(((u - cx) / rx) ** 2) - ((y - cy) / ry) ** 2)

    brow = mask(55, 1712, 54, 22)
    eye = np.clip((u - 4) / 11, 0, 1) * np.clip((106 - u) / 13, 0, 1) * front
    blink = (1641 - y) * np.exp(-(((y - 1641) / 34) ** 6)) * eye
    lid = mask(54, 1666, 38, 15)
    corner = mask(29, 1555, 18, 15)
    lips = mask(0, 1554, 39, 16)
    mouth = (y - 1555) * lips
    spread = x * lips
    obj.shape_key_add(name="Basis")

    def put(name, vertical, horizontal=0, lift=0):
        key = obj.shape_key_add(name=name, from_mix=False)
        v = verts.copy()
        v[:, 0] += horizontal * 0.001
        v[:, 1] -= lift * 0.001
        v[:, 2] += vertical * 0.001
        if not np.isfinite(v).all() or np.max(abs(v - verts)) < 0.0005:
            raise ValueError(name)
        key.data.foreach_set("co", v.ravel())

    slope = (u - 55) / 35
    put("Blink Left", 0.91 * blink * (x > 0))
    put("Blink Right", 0.91 * blink * (x < 0))
    put("Smile", 9 * corner, np.sign(x) * 6 * corner, 2 * mask(67, 1580, 28, 25))
    put("Angry", (10 * slope - 4) * brow - 3 * lid - 3 * corner)
    put("Sad", -10 * slope * brow - 6 * corner)
    put("Surprised", 11 * brow + 6 * lid + 1.2 * mouth, -0.25 * spread, lips * 2)
    put("Sleepy", 0.46 * blink - 5 * brow - 3 * lips)
    put("Worried", (4 - 7 * slope) * brow - 3 * corner - 2 * lid)
    put("Confused", np.where(x > 0, 11, -5) * brow + np.sign(x) * 3 * corner)
    put("Mouth A", 1.5 * mouth - 4 * lips, -0.1 * spread, 1.6 * lips)
    put("Mouth E", 0.48 * mouth, 0.27 * spread)
    put("Mouth O", mouth, -0.43 * spread, 5 * lips)
    put("Brow Up", 12 * brow)
    put("Brow Down", -9 * brow)
    return obj.data.shape_keys.key_blocks


def save_study(model, rig, target):
    add_shapes(model)
    rig.show_in_front = True
    rig.data.display_type = "STICK"
    rig.hide_set(True)
    bpy.ops.object.select_all(action="DESELECT")
    model.select_set(True)
    bpy.context.view_layer.objects.active = model
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(target.resolve()), compress=True)


def wire(model):
    mat = bpy.data.materials.new("Topology")
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    line = nodes.new("ShaderNodeWireframe")
    line.use_pixel_size = True
    line.inputs["Size"].default_value = 0.64
    mix = nodes.new("ShaderNodeMixRGB")
    mix.inputs[1].default_value = (0.42, 0.64, 0.62, 1)
    mix.inputs[2].default_value = (0.006, 0.023, 0.033, 1)
    links.new(line.outputs[0], mix.inputs[0])
    links.new(mix.outputs[0], nodes["Principled BSDF"].inputs["Base Color"])
    model.data.materials[0] = mat
