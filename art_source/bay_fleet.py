"""Build the Margin Bay fleet in Blender 4.3 from the Rgsdev CC0 vehicle pack.
See game/assets/district_a/FLEET.md for the source URL, checksum and command.
Geometry helpers use metres, Y up and -Z forward (Godot coordinates).
"""

import hashlib
import sys
from math import cos, sin, pi, tau
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

import bmesh
import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from harbor_details import V, box, rod, circle, loft, finish, export, out, verts, faces, paint

SHA256 = "9091e478bd211a7cf8b562f04e8f061a2188d323e2fa0878f3f1641e5e67c800"
# FBX, enamel, body width (excluding wing mirrors), height, length, tyre radius, plate
FLEET = {
    "CarSedanBlue": ("Sedan", "346d98", 1.78, 1.45, 4.15, 0.318, "4038"),
    "CarSedanRed": ("Sports", "c54234", 1.79, 1.328, 4.14, 0.317, "6210"),
    "WaterfrontTaxi": ("Taxi", "f8b83e", 1.72, 1.74, 3.86, 0.308, "0386"),
    "PortPickup": ("Pickup", "4a837e", 1.87, 1.53, 4.45, 0.318, "2517"),
    "VanDelivery": ("Van", "f5f1df", 2.015, 2.41, 5.0, 0.365, "5019"),
    "BayShuttle": ("Bus", "157c83", 2.008, 2.45, 5.15, 0.357, "3078"),
    "ParkHatch": ("Hatchback", "b3d1c4", 1.75, 1.49, 4.05, 0.314, "1035"),
    "ParkWagon": ("SUV", "d9c2a2", 1.855, 1.52, 4.34, 0.323, "9605"),
}
rubber, trim, chrome, alloy = "222631", "172230", "dbe2e3", "8798a6"
glass, lamp, stop, amber, ivory = "334860", "fff7d5", "e62932", "ffa936", "fff4d7"
marine, gold, red = "116873", "ffae47", "bf3932"
# UV.x selects the surface response on a single shared shader, including lamps.
tags = {glass: 1, lamp: 2, stop: 3, chrome: 4, alloy: 4, rubber: 5, trim: 5, amber: 6}


def part(name, parent, pos=(0, 0, 0)):
    finish(name)
    obj = bpy.data.objects[name]
    obj.parent = parent
    obj.location = (pos[0], -pos[2], pos[1])
    mesh = obj.data
    uv = mesh.uv_layers.new(name="Surface")
    tint = mesh.color_attributes.active_color.data
    for i, loop in enumerate(uv.data):
        color = "".join("%02x" % round(v * 255) for v in tint[i].color_srgb[:3])
        loop.uv = (tags.get(color, 0) / 10, 0)
    return obj


def root(name):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    return obj


def slab(x, y, z, w, h, d, c):
    loft(
        [
            [(x + i * w / 2, k, z + j * d / 2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            for k in (y - h / 2, y + h / 2)
        ],
        c,
    )


def line(a, b, r, c):
    rod(a, b, r, c, 6)


def wheel_pair(parent, axle, z, r, offset, width, spokes):
    # Both wheels rotate about one local pivot. Radial bands form rolled
    # sidewalls, a recessed brake disc and a machined rim.
    for s in (-1, 1):

        def section(u, rad):
            return circle((s * (offset + width * u), 0, 0), V((0, r * rad, 0)), V((0, 0, r * rad)), 24)

        profile = [
            (-0.47, 0.70),
            (-0.48, 0.91),
            (-0.33, 1.0),
            (0.33, 1.0),
            (0.47, 0.945),
            (0.49, 0.81),
            (0.46, 0.71),
            (0.49, 0.685),
            (0.49, 0.64),
            (0.365, 0.605),
        ]
        if offset == 0:
            profile = [(0.0, 1.0)] + profile[3:]
        loft([section(*a) for a in profile], [rubber] * (len(profile) - 4) + [alloy, chrome, alloy], False)
        loft([section(-0.45 if offset else 0.0, 0.72), section(0.375, 0.615)], "333c46")
        cx = s * (offset + 0.49 * width)
        for j in range(spokes):
            a = j * tau / spokes
            u = V((0, cos(a), sin(a))) * r
            v = V((0, -sin(a), cos(a))) * r
            p = V((cx, 0, 0))
            loft(
                [
                    [
                        p + V((k, 0, 0)) + u * d + v * e
                        for d, e in ((0.14, -0.12), (0.64, -0.052), (0.66, 0.09), (0.19, 0.087))
                    ]
                    for k in (-0.019, 0.006)
                ],
                chrome if j % 2 == 0 or spokes == 5 else alloy,
            )
        rod((cx - s * 0.035, 0, 0), (cx + s * 0.012, 0, 0), r * 0.245, alloy, 12)
        rod((cx + s * 0.012, 0, 0), (cx + s * 0.02, 0, 0), r * 0.116, trim, 12)
    part(parent.name + axle, parent, (0, r, z))


def plate(x, y, z, side, number):
    slab(x, y, z, 0.437, 0.15, 0.024, trim)
    slab(x, y, z + side * 0.013, 0.41, 0.128, 0.006, ivory)
    slab(x + side * 0.179, y, z + side * 0.017, 0.042, 0.128, 0.005, marine)
    segments = ("abcdef", "bc", "abdeg", "abcdg", "bcfg", "acdfg", "acdefg", "abc", "abcdefg", "abcdfg")
    for j, n in enumerate(number):
        for k, (u, v) in enumerate([(0, 1), (1, 0.5), (1, -0.5), (0, -1), (-1, -0.5), (-1, 0.5), (0, 0)]):
            if "abcdefg"[k] in segments[int(n)]:
                slab(
                    x + side * ((j - 1.5) * 0.076 + 0.02 * u - 0.016),
                    y + v * 0.039,
                    z + side * 0.018,
                    0.01 if u else 0.044,
                    0.04 if u else 0.011,
                    0.004,
                    trim,
                )


def build_car(name, source):
    kind, enamel, w, h, length, r, number = FLEET[name]
    bus, van, truck, sport = kind == "Bus", kind == "Van", kind == "Pickup", kind == "Sports"
    parent = root(name)
    bpy.ops.import_scene.fbx(filepath=str(source))
    imported = list(bpy.context.selected_objects)
    body = bpy.data.objects[kind]
    coords = [body.matrix_world @ v.co for v in body.data.vertices]
    front, back = min(v.y for v in coords), max(v.y for v in coords)
    sx = w / (3.2 if bus else 2.28 if sport else 2.2)
    sy = h / max(v.z for v in coords)
    sz = length / (back - front)

    def xform(x, y, z):
        # Reduce the mirror overhang and taper the skirt into the rocker panel.
        half = 1.6 if bus else 1.14 if sport else 1.1
        xx = min(abs(x), half) + max(0, abs(x) - half) * 0.41
        xx -= min(xx, 0.08) * 0.41 * max(0, 1 - z / 0.76)
        return V((xx * sx * (-1 if x > 0 else 1), z * sy, (y - (front + back) * 0.5) * sz))

    # Reprofile the beltline, windscreen and nose in metres. Apply the same
    # deformation to trim as to the FBX to avoid detached seams and lamps.
    def shape(v):
        x, y, z = v
        end = abs(z) / (length * 0.5)
        corner = max(0.0, (end - 0.77) / 0.23)
        rim = min(1.0, abs(x) / (w * 0.5))
        if bus:
            return v
        z -= 0.157 * corner * rim**3 * (1 if z > 0 else -1)
        x *= 1.0 - (0.026 if van else 0.064) * corner**2
        belt = 1.58 if van else 1.01 if truck else 0.96 if kind == "SUV" else 0.862
        cabin = max(0.0, min(1.0, (y - belt) / (h - belt)))
        if not sport:
            x *= 1.0 - 0.033 * cabin
            # Pull the top corners of the windshield back towards the seats.
            z += cabin * (0.14 if van or truck else 0.225) * min(1.0, max(0.0, (-z + 0.16) * 2.1))
            if kind in ("Sedan", "Taxi"):
                z -= cabin * 0.21 * max(0.0, min(1.0, (z - 0.36) * 1.9))
        y -= 0.038 * rim**3 * cabin
        if z < 0 and not sport:
            nose = max(0.0, min(1.0, (end - 0.37) / 0.63))
            y -= (0.126 if not van else 0.081) * nose**2 * max(0.0, min(1.0, (y - 0.4) / 0.42))
        if z > 0 and not van:
            y -= 0.052 * corner * max(0.0, min(1.0, (y - 0.41) / 0.29))
        return x, y, z

    bm = bmesh.new()
    bm.from_mesh(body.data)
    for v in bm.verts:
        v.co = xform(*(body.matrix_world @ v.co))
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.00025)
    bm.normal_update()
    # Remove triangulation diagonals before rounding exposed hard corners.
    flat = [
        e
        for e in bm.edges
        if e.is_manifold
        and e.calc_face_angle() < 0.002
        and e.link_faces[0].material_index == e.link_faces[1].material_index
    ]
    bmesh.ops.dissolve_edges(bm, edges=flat, use_verts=False)
    bm.normal_update()
    names = [m.name.split(".")[0] for m in body.data.materials]
    # Window seals follow each boundary rather than outlining triangulation.
    for e in bm.edges:
        mats = [names[f.material_index] for f in e.link_faces]
        if mats.count("windows") == 1 and e.calc_length() > 0.126:
            a, b = [v.co for v in e.verts]
            if max(abs(a.x), abs(b.x)) > 0.03:
                line(a, b, 0.012 if not bus else 0.017, trim)
    edges = [e for e in bm.edges if e.is_manifold and e.calc_face_angle() > 0.52 and e.calc_length() > 0.09]
    bmesh.ops.bevel(bm, geom=edges, offset=0.034, segments=3, affect="EDGES", clamp_overlap=True)
    long_edges = [e for e in bm.edges if e.calc_length() > 0.54]
    bmesh.ops.subdivide_edges(bm, edges=long_edges, cuts=2, use_grid_fill=True)
    bm.verts.index_update()
    base = len(verts)
    verts.extend((v.co.x, -v.co.z, v.co.y) for v in bm.verts)
    materials = {
        "windows": glass,
        "body black": trim,
        "body white": ivory,
        "headlights": lamp,
        "rear lights": stop,
    }
    for f in bm.faces:
        x, y, z = f.calc_center_median()
        c = materials.get(names[f.material_index], enamel)
        if c == ivory and y < 1.0:
            c = trim
        if c == enamel:
            if abs(x) > w * 0.504 and 0.465 * h < y < 0.69 * h and abs(z) < 1.12:
                c = chrome
            if y < 0.30 and not sport:
                c = trim
            if (bus and y > 2.29) or (kind in ("Hatchback", "Pickup") and y > h * 0.947):
                c = ivory
        faces.append([base + v.index for v in f.verts])
        paint.append(c)
    plate_pads = [
        xform(*coords[i])
        for f in body.data.polygons
        if names[f.material_index] == "body white"
        for i in f.vertices
        if coords[i].z < 1.0
    ]
    bm.free()
    axles = []
    for obj in imported:
        if "wheel" in obj.name.lower():
            points = [(obj.matrix_world @ v.co).y for v in obj.data.vertices]
            axles.append(xform(0, (min(points) + max(points)) * 0.5, 0).z)
        bpy.data.objects.remove(obj, do_unlink=True)
    for side in (-1, 1):
        x = side * (w * 0.5 + 0.005)
        if not sport:
            skirt = 0.355 if bus else 0.33
            slab(x, skirt, 0.0, 0.025, 0.063, length * 0.41, trim)
            slab(x, skirt + 0.035, 0.0, 0.023, 0.015, length * 0.41, alloy)
        if bus:
            for y, dy, c in [(1.087, 0.19, ivory), (0.939, 0.045, gold), (0.894, 0.018, ivory)]:
                slab(x, y, 0, 0.025, dy, 4.704, c)
            for z in [-2.01, -1.82, -1.62, -1.42, 1.41, 1.61, 1.81, 2.01]:
                slab(x, 0.738, z, 0.025, 0.102, 0.094, amber if abs(z) > 2 else trim)
            for i in range(8):
                slab(x, 0.485 + i * 0.044, 1.87, 0.026, 0.022, 0.59, trim)
            for z in (-0.83, -0.277, 0.277, 0.83):
                slab(x, 0.624, z, 0.022, 0.47, 0.013, trim)
        elif van:
            for y, dy, c in [(1.146, 0.22, marine), (0.984, 0.062, gold), (1.325, 0.042, marine)]:
                slab(x, y, 0.6, 0.026, dy, 3.36, c)
            for z in (-0.59, 1.85):
                slab(x, 1.29, z, 0.02, 1.65, 0.012, alloy)
            slab(x, 1.49, 0.486, 0.023, 0.025, 1.83, alloy)
            slab(x, 1.52, -0.42, 0.048, 0.063, 0.182, trim)
        elif not sport:
            top = xform(0, 0, 1.2 if not truck and kind != "SUV" else 1.4).y
            for j in [-1.13, 0.369] + ([] if truck else [1.097]):
                slab(x, (0.36 + top) / 2, xform(0, j, 0).z, 0.014, top - 0.36, 0.011, "40505b")
            slab(x, top - 0.006, 0, 0.024, 0.023, 1.968 if truck else 2.605, chrome)
            if kind == "Taxi":
                for j in range(18):
                    slab(
                        x + side * 0.012,
                        0.673 + (0.031 if j % 2 == 0 else -0.031),
                        -0.78 + j * 0.091,
                        0.026,
                        0.062,
                        0.091,
                        trim,
                    )
    if van:
        # A circular seal with a parcel icon on each sliding door.
        for side in [-1, 1]:
            x = side * (w * 0.5 + 0.004)
            rod((x - side * 0.028, 1.938, 0.62), (x + side * 0.014, 1.938, 0.62), 0.322, marine, 32)
            for i in range(6):
                a, b = pi / 3 * i, pi / 3 * (i + 1)

                def corner(t):
                    return V((x + side * 0.021, 1.938 + 0.21 * cos(t), 0.62 + 0.21 * sin(t)))

                line(corner(a), corner(b), 0.015, ivory)
                if i % 2:
                    line(corner(a), (x + side * 0.021, 1.938, 0.62), 0.015, ivory)
    if kind == "Taxi":
        # The original roof light is a long solid white block. An enamel
        # surround and amber lenses echo the checker motif without a wordmark.
        for side in [-1, 1]:
            for j in range(8):
                slab(0.142 * side, 1.611 + 0.038 * (j % 2), -0.064 + j * 0.099, 0.016, 0.064, 0.093, trim)
        slab(0, 1.612, -0.129, 0.224, 0.104, 0.03, amber)

    if truck:
        # Strapped timber fish crates inside the port pickup.
        for i in [-1, 1]:
            for k in range(5):
                box(i * 0.374, 1.016 + k * 0.069, 1.257, 0.688, 0.057, 0.817, "b47c49" if k % 2 else "d8a165")
            for x in [-0.234, 0.234]:
                box(i * 0.374 + x, 1.157, 1.257, 0.058, 0.356, 0.839, marine)
    if bus:
        for j in range(5):
            slab(0, 0.686 + j * 0.047, -2.438, 1.117, 0.032, 0.069, trim)
        for side in (-1, 1):
            line((side * 0.68, 1.081, -2.451), (side * 0.13, 1.223, -2.442), 0.014, trim)
        slab(0, 2.046, -2.377, 1.24, 0.178, 0.134, trim)
        for j in range(10):
            slab((j - 4.5) * 0.085, 2.046 + 0.023 * sin(j * 0.91), -2.449, 0.059, 0.045, 0.014, amber)
    if not sport and not bus:
        fy = xform(0, (-2.728 if van else -2.49 if truck or kind == "SUV" else -2.526), 0).z
        height = 0.965 if van else 0.843 if truck else 0.804 if kind == "SUV" else 0.69
        for j in range(4):
            slab(0, height + (j - 1.5) * 0.043, fy - 0.012, 0.755, 0.019, 0.04, alloy if j < 3 else chrome)
        box(0, height, fy - 0.03, 0.131, 0.097, 0.058, chrome)
        slab(0, height, fy - 0.057, 0.093, 0.052, 0.006, marine)
    # Fit both plates to the actual mounting pads, including asymmetric bumpers.
    for side in (-1, 1):
        pad = [v for v in plate_pads if side * v.z > 0]
        depth = max(v.z * side for v in pad) + 0.011
        plate(0, (min(v.y for v in pad) + max(v.y for v in pad)) * 0.5, depth * side, side, number)
    if not bus and not sport:
        f = -length * 0.5
        level = 0.616 if van else 0.538 if truck else 0.495
        # Separate centre intake and two corner fog-light recesses set
        # into a continuous wraparound bumper.
        box(0, level - 0.112, f + 0.101, 1.44, 0.273, 0.219, trim, 0.072)
        box(0, level + 0.01, f + 0.10, 1.46, 0.029, 0.23, chrome, 0.074)
        for dz in [0, 0.053, 0.106]:
            box(0, level - 0.121 + dz, f + 0.084, 0.886, 0.019, 0.20, "495462")
        box(0, level - 0.243, f + 0.129, 1.322, 0.053, 0.249, trim, 0.06)
        for side in [-1, 1]:
            box(side * 0.531, level - 0.118, f + 0.044, 0.237, 0.114, 0.125, "46525c")
            slab(side * 0.531, level - 0.126, f - 0.024, 0.147, 0.027, 0.021, lamp)
            # Front corner blinkers, along the angled shoulder.
            line(
                xform(side * 0.96, -2.306 if not van else -2.506, 1.026),
                xform(side * 1.037, -2.268 if not van else -2.466, 1.026),
                0.021,
                amber,
            )
    if sport:
        for i in range(3):
            slab(0, 0.222 + 0.042 * i, -1.988, 0.778, 0.012, 0.048, alloy)
        for side in [-1, 1]:
            line((side * 0.844, 0.264, -0.83), (side * 0.844, 0.25, 0.73), 0.027, trim)
    for i, (x, z, y) in enumerate(verts):
        x, y, z = shape((x, y, -z))
        verts[i] = (x, -z, y)
    part(name + "Coachwork", parent)
    spoke_count = 8 if sport or kind == "SUV" else 6 if truck or bus or van else 5
    for label, z in (("Front", min(axles)), ("Rear", max(axles))):
        wheel_pair(parent, label, z, r, w * 0.5 - 0.098, 0.212 if not bus else 0.24, spoke_count)


def oval(p, rx, ry, rz, c):
    x, y, z = p
    loft(
        [
            circle((x, y + ry * sin(t), z), V((rx * cos(t), 0, 0)), V((0, 0, rz * cos(t))), 16)
            for t in [-1.51, -1.27, -0.9, -0.52, 0, 0.52, 0.9, 1.27, 1.51]
        ],
        c,
    )


def sections(rows, colors):
    loft([circle((0, y, z), V((w, 0, 0)), V((0, 0, d)), 20) for y, z, w, d in rows], colors)


def courier():
    # Helmet visor and gloves cover the face and hands. The joints meet
    # the saddle, pegs and grips in the seated delivery pose.
    coat = "cb512b"
    sections(
        [
            (0.731, 0.185, 0.165, 0.182),
            (0.863, 0.158, 0.184, 0.144),
            (0.971, 0.106, 0.166, 0.12),
            (1.145, 0.045, 0.21, 0.135),
            (1.206, 0.029, 0.224, 0.134),
            (1.256, 0.018, 0.181, 0.115),
            (1.297, -0.001, 0.09, 0.084),
        ],
        [trim, coat, coat, gold, coat, coat],
    )
    for side in [-1, 1]:

        def point(x, y, z):
            return V((x * side, y, z))

        shoulder, elbow, hand = (
            point(0.183, 1.19, 0.046),
            point(0.261, 0.982, -0.151),
            point(0.262, 1.055, -0.427),
        )
        hip, knee, ankle = (
            point(0.098, 0.785, 0.184),
            point(0.166, 0.666, -0.184),
            point(0.173, 0.306, -0.109),
        )
        for a, b, r0, r1, c in [
            (shoulder, elbow, 0.086, 0.067, coat),
            (elbow, hand, 0.069, 0.047, coat),
            (hip, knee, 0.108, 0.077, trim),
            (knee, ankle, 0.081, 0.052, trim),
        ]:
            rod(a, b, r0, c, 12, r1)
            oval(a, r0, r0, r0, c)
        rod(elbow.lerp(hand, 0.65), elbow.lerp(hand, 0.76), 0.059, ivory)
        oval(hand, 0.064, 0.056, 0.076, trim)
        oval(point(0.173, 0.277, -0.17), 0.077, 0.068, 0.142, "52382d")
        box(side * 0.173, 0.242, -0.166, 0.139, 0.029, 0.255, trim, 0.048)
    oval((0, 1.371, -0.021), 0.161, 0.162, 0.171, ivory)
    oval((0, 1.388, -0.101), 0.163, 0.103, 0.134, glass)
    sections(
        [(1.25, -0.039, 0.134, 0.178), (1.272, -0.047, 0.16, 0.18), (1.308, -0.052, 0.158, 0.187)],
        [trim, ivory],
    )
    for side in [-1, 1]:
        rod((side * 0.15, 1.365, -0.062), (side * 0.168, 1.365, -0.062), 0.036, trim)


def scooter(name, enamel, delivery=False):
    parent = root(name)
    # Pressed leg shield, saddle, step-through frame and rounded engine shell.
    sections(
        [
            (0.242, -0.386, 0.132, 0.079),
            (0.342, -0.484, 0.193, 0.092),
            (0.526, -0.508, 0.238, 0.086),
            (0.86, -0.439, 0.212, 0.079),
            (0.917, -0.437, 0.18, 0.067),
            (0.956, -0.436, 0.098, 0.071),
        ],
        [trim, enamel, enamel, ivory, enamel],
    )
    box(0, 0.207, -0.047, 0.43, 0.069, 0.875, enamel, 0.082)
    box(0, 0.244, -0.077, 0.412, 0.018, 0.694, rubber, 0.067)
    sections(
        [
            (0.242, 0.316, 0.151, 0.354),
            (0.377, 0.365, 0.22, 0.437),
            (0.513, 0.406, 0.244, 0.457),
            (0.58, 0.399, 0.235, 0.437),
            (0.636, 0.384, 0.208, 0.418),
            (0.682, 0.344, 0.169, 0.377),
        ],
        [enamel, enamel, enamel, ivory, enamel],
    )
    sections(
        [
            (0.652, 0.325, 0.165, 0.352),
            (0.688, 0.321, 0.19, 0.37),
            (0.751, 0.321, 0.182, 0.37),
            (0.781, 0.318, 0.139, 0.343),
        ],
        ["51332b", "784a33", "98644a"],
    )
    oval((0, 0.479, -0.696), 0.124, 0.068, 0.23, enamel)
    for s in [-1, 1]:
        rod((s * 0.091, 0.222, -0.671), (s * 0.088, 0.623, -0.521), 0.028, chrome)
        line((s * 0.102, 0.234, 0.64), (s * 0.112, 0.426, 0.254), 0.035, trim)
        rod((s * 0.161, 0.265, 0.582), (s * 0.163, 0.274, 0.855), 0.052, chrome)
        for j in range(4):
            line((s * 0.238, 0.433, 0.43 + j * 0.041), (s * 0.235, 0.491, 0.454 + j * 0.041), 0.007, alloy)
        oval((s * 0.156, 0.758, -0.515), 0.032, 0.071, 0.025, amber)
        rod((s * 0.157, 1.052, -0.442), (s * 0.34, 1.052, -0.423), 0.026, trim)
        rod((s * 0.095, 1.055, -0.449), (s * 0.204, 1.053, -0.437), 0.034, chrome)
        line((s * 0.19, 1.06, -0.446), (s * 0.292, 1.238, -0.494), 0.009, chrome)
        oval((s * 0.299, 1.232, -0.493), 0.058, 0.051, 0.024, trim)
        oval((s * 0.299, 1.232, -0.484), 0.051, 0.045, 0.026, glass)
        line((s * 0.199, 1.064, -0.467), (s * 0.311, 1.051, -0.489), 0.008, alloy)
    rod((0, 0.806, -0.432), (0, 1.046, -0.457), 0.067, enamel, 16)
    oval((0, 1.052, -0.444), 0.151, 0.106, 0.15, enamel)
    rod((0, 1.064, -0.509), (0, 1.064, -0.598), 0.101, chrome, 24)
    oval((0, 1.064, -0.588), 0.089, 0.089, 0.027, lamp)
    oval((0, 0.54, 0.844), 0.092, 0.043, 0.039, stop)
    # Tipped instrument face visible over the handlebars.
    centre = V((0, 1.116, -0.333))
    normal = V((0, 0.65, 0.76))
    rod(centre - normal * 0.046, centre, 0.072, chrome, 24)
    rod(centre, centre + normal * 0.004, 0.063, trim, 24)

    def dial(a, r):
        return centre + normal * 0.007 + V((cos(a), 0.76 * sin(a), -0.65 * sin(a))) * r

    for j in range(13):
        a = -0.5 + j * 0.345
        line(dial(a, 0.043), dial(a, 0.056), 0.0026, ivory)
    line(dial(0, 0), dial(3.46, 0.042), 0.003, red)
    if delivery:
        box(0, 0.745, 0.709, 0.519, 0.12, 0.452, alloy)
        for y, height, w, c in [
            (0.926, 0.294, 0.531, gold),
            (1.046, 0.03, 0.539, ivory),
            (1.113, 0.077, 0.553, marine),
        ]:
            box(0, y, 0.716, w, height, 0.431 + w - 0.531, c, 0.044)
        slab(0, 0.992, 0.936, 0.103, 0.125, 0.024, trim)
    part(name + "Coachwork", parent)
    if delivery:
        courier()
        part("Courier", parent)
    for suffix, z in (("Front", -0.679), ("Rear", 0.627)):
        # One centred tyre, with the brake disc visible from either side.
        wheel_pair(parent, suffix, z, 0.218, 0, 0.126, 5)


def build(archive):
    if hashlib.sha256(archive.read_bytes()).hexdigest() != SHA256:
        raise ValueError("Expected the original Rgsdev OpenGameArt ZIP")
    with ZipFile(archive) as pack, TemporaryDirectory() as temp:
        for name, (kind, *_) in FLEET.items():
            source = Path(temp) / (kind + ".fbx")
            source.write_bytes(pack.read("Free Low Poly Vehicles Pack by Rgsdev/" + kind + "/" + source.name))
            build_car(name, source)
    scooter("ScooterDelivery", "268d93", True)
    scooter("RentalMotorbike", "429c87")
    export(out.parents[1] / "district_a" / "bay_fleet.glb")


if __name__ == "__main__":
    build(Path(sys.argv[sys.argv.index("--") + 1]))
