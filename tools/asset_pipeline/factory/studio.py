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


def _camera(collection, name, direction, points, lo, hi, aspect, ortho):
    data = bpy.data.cameras.new(name)
    cam = _link(collection, name, data)
    direction, mid = Vector(direction).normalized(), (lo + hi) / 2
    rot = direction.to_track_quat("Z", "Y")
    cam.rotation_euler = rot.to_euler()
    local = [rot.inverted() @ (p - mid) for p in points]
    if ortho:
        data.type = "ORTHO"
        data.ortho_scale = 1.08 * max(max(abs(p.x) for p in local) * 2, max(abs(p.y) for p in local) * 2 * aspect)
        cam.location = mid + direction * 40
    else:
        data.lens = 45
        # Fit the real silhouette, recentring as the distance settles.
        t, x, y = tan(data.angle / 2) * 0.93, 0.0, 0.0
        for _ in range(8):
            dist = max(max(abs(p.x - x), abs(p.y - y) * aspect) / t + p.z for p in local)
            u = [(p.x - x) / (dist - p.z) for p in local]
            v = [(p.y - y) / (dist - p.z) for p in local]
            x += (min(u) + max(u)) / 2 * dist
            y += (min(v) + max(v)) / 2 * dist
        cam.location = mid + rot @ Vector((x, y, dist))
    data.clip_end = 2000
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
    points = [o.matrix_world @ v.co for o in objects for v in o.data.vertices[::5]]
    sun = bpy.data.lights.new("Sun", "SUN")
    sun.energy, sun.angle, sun.color = 2.7, radians(1.5), (1.0, 0.93, 0.82)
    _link(studio, "Sun", sun)
    for i, x in enumerate((-2.6, 0, 2.6)):
        lamp = bpy.data.lights.new(f"Interior{i}", "POINT")
        lamp.energy, lamp.shadow_soft_size, lamp.color = 70, 0.25, (1.0, 0.82, 0.6)
        _link(studio, lamp.name, lamp).location = (x, 0.2, 2.75)

    mesh = bpy.data.meshes.new("Ground")
    mesh.from_pydata([(-900, -900, -0.002), (900, -900, -0.002), (900, 900, -0.002), (-900, 900, -0.002)], [], [(0, 1, 2, 3)])
    ground = bpy.data.materials.new("StudioGround")
    ground.use_nodes = True
    ground.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.42, 0.40, 0.36, 1)
    ground.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
    mesh.materials.append(ground)
    _link(studio, "Ground", mesh)

    cams = {name: _camera(studio, name, d, points, lo, hi, aspect, True) for name, (d, _) in VIEWS.items()}
    cams["perspective"] = _camera(studio, "perspective", HERO, points, lo, hi, aspect, False)
    cams["wireframe"] = cams["perspective"]
    # Player's view from the street, a little under IAN's 1.88 m capsule.
    eye = _link(studio, "eye_level", bpy.data.cameras.new("eye_level"))
    eye.data.lens, eye.data.clip_end = 30, 2000
    eye.location = (0.7, lo.y - 2.2, 1.75)
    eye.rotation_euler = (Vector((-0.1, 0, 2.0)) - eye.location).to_track_quat("-Z", "Y").to_euler()
    cams["eye_level"] = eye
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
    wire.inputs["Size"].default_value = 1.0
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
