"""Repeatable lighting, cameras and Cycles CPU renders. Studio objects are never exported."""

from math import radians, tan

import bpy
from mathutils import Euler, Vector

# Direction from asset to camera in Blender axes. Front is -Y.
VIEWS = {"front": ((0, -1, 0.0), 0), "back": ((0, 1, 0.0), 180), "left": ((-1, 0, 0.0), -90), "right": ((1, 0, 0.0), 90)}
HERO = Vector((0.62, -1.0, 0.27)).normalized()


def _bounds(objects):
    pts = [o.matrix_world @ Vector(c) for o in objects for c in o.bound_box]
    return Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)])


def _link(collection, name, data):
    obj = bpy.data.objects.new(name, data)
    collection.objects.link(obj)
    return obj


def _camera(collection, name, direction, lo, hi, aspect, ortho):
    data = bpy.data.cameras.new(name)
    cam = _link(collection, name, data)
    direction, mid = Vector(direction).normalized(), (lo + hi) / 2
    rot = direction.to_track_quat("Z", "Y")
    cam.rotation_euler = rot.to_euler()
    corners = [Vector((x, y, z)) - mid for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]
    local = [rot.inverted() @ c for c in corners]
    if ortho:
        data.type = "ORTHO"
        data.ortho_scale = 1.08 * max(max(abs(p.x) for p in local) * 2, max(abs(p.y) for p in local) * 2 * aspect)
        cam.location = mid + direction * 40
    else:
        data.lens = 45
        t = tan(data.angle / 2)
        dist = max(max(abs(p.x) / t, abs(p.y) * aspect / t) + p.z for p in local)
        cam.location = mid + direction * dist * 0.98
    data.clip_end = 300
    return cam


def setup(objects, width, samples):
    scene = bpy.context.scene
    aspect = 1.6
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 6
    scene.cycles.transparent_max_bounces = 12
    scene.cycles.seed = 7
    scene.render.use_persistent_data = True
    scene.render.resolution_x, scene.render.resolution_y = width, int(width / aspect)
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"

    world = bpy.data.worlds.new("Studio")
    world.use_nodes = True
    background = world.node_tree.nodes["Background"]
    background.inputs["Color"].default_value = (0.50, 0.72, 1.0, 1)
    background.inputs["Strength"].default_value = 0.6
    scene.world = world

    studio = bpy.data.collections.new("Studio")
    scene.collection.children.link(studio)
    lo, hi = _bounds(objects)
    sun = bpy.data.lights.new("Sun", "SUN")
    sun.energy, sun.angle, sun.color = 2.7, radians(1.5), (1.0, 0.93, 0.82)
    _link(studio, "Sun", sun)
    for i, x in enumerate((-2.6, 0, 2.6)):
        lamp = bpy.data.lights.new(f"Interior{i}", "POINT")
        lamp.energy, lamp.shadow_soft_size, lamp.color = 70, 0.25, (1.0, 0.82, 0.6)
        _link(studio, lamp.name, lamp).location = (x, 0.2, 2.75)

    mesh = bpy.data.meshes.new("Ground")
    mesh.from_pydata([(-60, -60, -0.002), (60, -60, -0.002), (60, 60, -0.002), (-60, 60, -0.002)], [], [(0, 1, 2, 3)])
    ground = bpy.data.materials.new("StudioGround")
    ground.use_nodes = True
    ground.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.42, 0.40, 0.36, 1)
    ground.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
    mesh.materials.append(ground)
    _link(studio, "Ground", mesh)

    cams = {name: _camera(studio, name, d, lo, hi, aspect, True) for name, (d, _) in VIEWS.items()}
    cams["perspective"] = _camera(studio, "perspective", HERO, lo, hi, aspect, False)
    cams["wireframe"] = cams["perspective"]
    _aim_sun(0)
    return cams


def _aim_sun(yaw):
    # Keep each elevation lit from the camera's upper left.
    bpy.data.objects["Sun"].rotation_euler = (Euler((radians(48), 0, radians(-32))).to_matrix().to_4x4()
                                              if yaw == 0 else
                                              Euler((0, 0, radians(yaw))).to_matrix().to_4x4()
                                              @ Euler((radians(48), 0, radians(-32))).to_matrix().to_4x4()).to_euler()


def _wire_material():
    mat = bpy.data.materials.new("StudioWire")
    mat.use_nodes = True
    n, link = mat.node_tree.nodes, mat.node_tree.links.new
    n.clear()
    wire, mix, out = n.new("ShaderNodeWireframe"), n.new("ShaderNodeMixShader"), n.new("ShaderNodeOutputMaterial")
    clay, line = n.new("ShaderNodeBsdfDiffuse"), n.new("ShaderNodeEmission")
    wire.use_pixel_size = True
    wire.inputs["Size"].default_value = 0.8
    clay.inputs["Color"].default_value = (0.75, 0.77, 0.8, 1)
    line.inputs["Color"].default_value = (0.01, 0.06, 0.12, 1)
    link(wire.outputs[0], mix.inputs[0])
    link(clay.outputs[0], mix.inputs[1])
    link(line.outputs[0], mix.inputs[2])
    link(mix.outputs[0], out.inputs["Surface"])
    return mat


def render(view, camera, path):
    scene = bpy.context.scene
    wire = view == "wireframe"
    bpy.context.view_layer.material_override = _wire_material() if wire else None
    scene.cycles.use_denoising = not wire
    _aim_sun(VIEWS.get(view, (None, 0))[1])
    scene.camera = camera
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
