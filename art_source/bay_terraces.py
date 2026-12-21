"""Blender 4.3: blender -b -t 2 -P art_source/bay_terraces.py
Flats above the shops and the two homes behind the market. Local +Z faces the
street. Model as one vertex-painted mesh per frontage for Godot frustum culling.
"""

import random
import sys
from math import cos, sin
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from harbor_details import V, loft, box, rod, lathe, finish, export, out, verts

rng = random.Random(1207)
chalk, putty, shadow = "f4e9d7", "c5b9aa", "876f68"
steel, metal, dark = "837f7b", "cacbca", "383d4b"
jade, tile = "4d8b86", "c4644a"
# Glass colour codes are read by bay_terraces.gdshader. Mark whole windows,
# including the stairwells, so illumination never cuts across a single pane.
pane, unlit = "428199", "426299"


def slab(x, y, z, w, h, d, color):
    # Square profiles keep the slats, mullions and pickets inexpensive.
    loft(
        [
            [(x + i * w / 2, k, z + j * d / 2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            for k in [y - h / 2, y + h / 2]
        ],
        color,
    )


def pipe(path, radius, color):
    for a, b in zip(path, path[1:]):
        rod(a, b, radius, color, 6)


def plant(x, y, z, size, bloom=False):
    for i in range(6):
        a = i * 2.4 + rng.uniform(-0.5, 0.5)
        u = V((cos(a), 0, sin(a)))
        v = V((-sin(a), 0, cos(a)))
        p = V((x, y, z))
        h = size * rng.uniform(0.72, 1.24)
        m = p + u * h * 0.335 + V((0, h * 0.59, 0))
        t = p + u * h * 0.55 + V((0, h * rng.uniform(0.17, 1.03), 0))
        color = rng.choice(["498660", "326244", "69893d", "77a451", "357068"])
        loft(
            [
                [p, p + v * 0.01, p + u * 0.01],
                [m - v * h * 0.18, m + V((0, 0.042, 0)), m + v * h * 0.18],
                [t, t + u * 0.01, t + v * 0.01],
            ],
            color,
        )
        if bloom and i % 2 == 0:
            rod(m, m + V((0.01, 0.072, 0.03)), 0.056, rng.choice(["ff7761", "ffac96", "ffbf7a"]), 5, 0.032)


def trough(x, y, z, w, color, flowers):
    box(x, y + 0.13, z, w, 0.26, 0.31, color)
    slab(x, y + 0.24, z, w + 0.04, 0.062, 0.36, chalk)
    slab(x, y + 0.28, z, w - 0.06, 0.029, 0.276, "604136")
    n = max(2, int(w / 0.31))
    for i in range(n):
        plant(x + w * ((i + 0.5) / n - 0.5), y + 0.263, z, rng.uniform(0.32, 0.57), flowers)
    for i in range(2):
        t = x + rng.uniform(-0.39, 0.39) * w
        for k in range(rng.randint(3, 6)):
            rod(
                (t, y + 0.29 - k * 0.10, z + 0.21),
                (t + (-1) ** k * 0.103, y + 0.15 - k * 0.10, z + 0.26),
                0.062,
                rng.choice(["66a45f", "407949", "3d6643"]),
                5,
                0.01,
            )


def rail(x, y, z, width, color):
    for t in [0.09, 0.9]:
        slab(x, y + t, z, width, 0.044, 0.049, color)
    n = int(width / 0.145)
    for i in range(n + 1):
        r = 0.042 if i % 6 == 0 else 0.022
        slab(x + width * (i / n - 0.5), y + 0.49, z, r, 0.90, r, color)
    slab(x, y + 0.959, z, width + 0.032, 0.039, 0.079, steel)


def laundry(x, y, z):
    # A pole rests on the two projecting wall hooks.
    for s in [-1, 1]:
        rod((x + s * 0.94, y + 0.07, z - 0.57), (x + s * 0.94, y, z + 0.03), 0.027, steel, 6)
    rod((x - 1.03, y, z), (x + 1.03, y, z), 0.021, metal, 6)
    for i, (t, c) in enumerate([(-0.54, "ffd5a0"), (0.01, "efe6db"), (0.62, "7db2c6")]):
        rod((x + t, y, z), (x + t, y - 0.13, z), 0.014, steel, 5)
        width = 0.215 if i < 2 else 0.249
        panels = []
        for j, scale in enumerate([0.05, 1.0, 0.92, 1.04]):
            h = y - [0.11, 0.219, 0.49, 0.824 + i * 0.11][j]
            panels.append(
                [
                    (x + t + a * width * scale + 0.02 * j, h + 0.011 * cos(k * 2), z + d + 0.04 * j)
                    for k, (a, d) in enumerate(
                        [(-1, -0.032), (1, -0.032), (1, 0.04), (0.36, 0.02), (-0.29, 0.074), (-1, 0.04)]
                    )
                ]
            )
        loft(panels, c)


def condenser(x, y, z):
    # Recessed fan behind the grille, service lid on its right.
    box(x, y + 0.35, z, 0.985, 0.61, 0.394, "dbd7c8")
    slab(x, y + 0.352, z + 0.201, 0.89, 0.535, 0.023, "c1bcb3")
    a = x - 0.121
    rod((a, y + 0.36, z + 0.21), (a, y + 0.36, z + 0.232), 0.242, dark, 16)
    rod((a, y + 0.36, z + 0.232), (a, y + 0.36, z + 0.246), 0.074, steel, 10)
    for i in range(-4, 5):
        slab(a, y + 0.36 + 0.05 * i, z + 0.254, 2 * (0.239**2 - (i * 0.05) ** 2) ** 0.5, 0.013, 0.017, metal)
    slab(x + 0.328, y + 0.35, z + 0.23, 0.173, 0.525, 0.042, chalk)
    slab(x + 0.329, y + 0.528, z + 0.256, 0.109, 0.045, 0.014, jade)
    for s in [-1, 1]:
        slab(x + 0.322 * s, y + 0.04, z, 0.095, 0.093, 0.413, steel)


def window(x, y, z, w, h, frame, shade):
    # Shadow well, sliding tracks, glass, fabric behind one leaf, drip hood.
    slab(x, y, z + 0.041, w + 0.18, h + 0.18, 0.126, shadow)
    slab(x, y, z + 0.112, w + 0.094, h + 0.09, 0.056, dark)
    lit = (round(y * 0.34) + int(x < 0) + int(z * 2)) % 3
    slab(x, y, z + 0.148, w, h, 0.039, pane if lit and w > 1 else unlit)
    if shade:
        slab(x - w * 0.259, y, z + 0.176, w * 0.413, h - 0.042, 0.02, shade)
        for i in range(4):
            slab(x - w * (0.413 - i * 0.094), y, z + 0.193, 0.027, h - 0.064, 0.016, putty)
    for s in [-1, 0, 1]:
        slab(x + s * w * 0.5, y, z + 0.206, 0.05, h + 0.117, 0.061, frame)
    for v in [-h * 0.5, h * 0.5 - 0.32, h * 0.5]:
        slab(x, y + v, z + 0.211, w + 0.124, 0.048, 0.075, frame)
    slab(x, y + h * 0.5 + 0.12, z + 0.199, w + 0.34, 0.091, 0.45, putty)
    slab(x, y + h * 0.5 + 0.169, z + 0.201, w + 0.37, 0.029, 0.455, frame)


def veranda(x, base, z, width, frame, kind):
    rail_z = z + 1.02
    window(x, base + 1.13, z, width - 0.44, 2.055, frame, "cdbd9e" if kind % 3 else None)
    slab(x, base - 0.027, z + 0.522, width + 0.12, 0.15, 1.11, putty)
    slab(x, base - 0.046, z + 1.073, width + 0.158, 0.138, 0.098, chalk)
    slab(x, base - 0.124, z + 1.051, width + 0.124, 0.044, 0.091, steel)
    rail(x, base, rail_z, width, frame)
    for s in [-1, 1]:
        for t in [0.09, 0.9, 0.955]:
            slab(x + s * width * 0.5, base + t, z + 0.51, 0.038, 0.039, 1.02, frame)
        for i in range(1, 7):
            slab(x + s * width * 0.5, base + 0.486, z + i * 0.145, 0.024, 0.84, 0.024, frame)
    if kind == 1:
        laundry(x, base + 2.16, z + 0.58)
    elif kind % 3 != 0:
        trough(x + width * 0.185, base + 0.688, rail_z + 0.148, width * 0.46, tile, kind % 2)
        for k in [-1, 1]:
            slab(x + width * (0.185 + k * 0.176), base + 0.8, rail_z + 0.146, 0.04, 0.26, 0.368, steel)
    else:
        lathe(x - 0.57, z + 0.61, [(base + 0.056, 0.165), (base + 0.45, 0.228)], "ba7652", 9)
        plant(x - 0.57, base + 0.435, z + 0.61, 0.81)


def service(x, base, z, top, handed):
    pipe(
        [
            (x, base, z + 0.1),
            (x, base + 1, z + 0.1),
            (x + 0.19 * handed, base + 1.35, z + 0.1),
            (x + 0.19 * handed, top - 0.54, z + 0.1),
            (x + 0.44 * handed, top - 0.54, z + 0.1),
        ],
        0.05,
        metal,
    )
    for i in range(2, int(top - base), 2):
        slab(x + 0.19 * handed, base + i, z + 0.092, 0.162, 0.049, 0.16, steel)


def home(name, width, depth, front, base, stories, wall, frame, kind, market=False):
    top = base + 2.93 * stories
    half = width / 2
    centre = front - depth / 2
    floor = 0.15 if market else base - 0.435
    slab(0, (top + floor) / 2, centre, width, top - floor, depth, wall)
    slab(0, base - 0.122, centre, width + 0.116, 0.22, depth + 0.12, putty)
    if market:
        slab(0, 1.923, front + 0.025, width - 0.29, 3.28, 0.094, "37625e" if kind == 2 else "88574a")
        for x in [-half + 0.16, half - 0.16]:
            slab(x, 1.91, front + 0.14, 0.235, 3.49, 0.231, chalk)
        slab(0, base - 0.28, front + 0.08, width + 0.11, 0.093, 0.39, shadow)
        for x in [-1.48, 1.48]:
            window(x, 1.85, front, 0.66, 1.51, frame, None)
        # Recessed service shutters on the two exposed ends, behind the side rail.
        gable = 1 if kind == 2 else -1
        slab(0, 0.334, centre, width + 0.076, 0.37, depth + 0.054, steel)
        for dx, w, h, col in [
            (0.034, 1.58, 2.49, putty),
            (0.092, 1.394, 2.39, dark),
            (0.132, 1.31, 2.32, frame),
        ]:
            slab(gable * (half + dx), 0.146 + h * 0.5, centre - 0.88, 0.064, h, w, col)
        for i in range(13):
            slab(gable * (half + 0.176), 0.30 + i * 0.164, centre - 0.88, 0.028, 0.027, 1.3, steel)
        slab(gable * (half + 0.23), 2.72, centre, 0.564, 0.096, 3.92, frame)
        slab(gable * (half + 0.078), 1.786, centre + 0.879, 0.126, 1.185, 1.932, frame)
        pipe(
            [(gable * (half + 0.069), 0.24, centre - 1.851), (gable * (half + 0.069), base, centre - 1.851)],
            0.05,
            metal,
        )
    bays = 1 if market else 2
    span = 2.77 if market else min(3.21, width * 0.36)
    for f in range(stories):
        y = base + 2.93 * f
        for i in range(bays):
            x = (i - (bays - 1) * 0.5) * width * 0.492
            veranda(x, y + 0.185, front, span, frame, (kind + i + f * 2) % 6)
        for side in [-1, 1]:
            # Only the exposed sides have windows along the party wall.
            if market and side != gable and f == 0:
                continue
            # Return windows break up the silhouette from the cross street.
            for dz in [-0.23, 0.21]:
                z = centre + depth * dz
                slab(side * (half + 0.027), y + 1.45, z, 0.14, 1.66, 1.38, putty)
                slab(side * (half + 0.11), y + 1.45, z, 0.06, 1.47, 1.23, pane if dz * side > 0 else unlit)
                slab(side * (half + 0.148), y + 1.45, z, 0.04, 1.52, 0.051, frame)
                slab(side * (half + 0.185), y + 2.28, z, 0.374, 0.078, 1.55, frame)
                slab(side * (half + 0.118), y + 0.66, z, 0.26, 0.096, 1.42, chalk)
        if not market:
            condenser((0.16 if f == 0 else -0.19), y + 0.04, front + 0.31)
            slab(0, y + 0.019, front + 0.27, 1.31, 0.084, 0.62, putty)
            window(0, y + 1.65, front, 0.82, 0.827, frame, None)
        else:
            # A protected utility shelf on each exposed gable, beyond the glazing.
            x = gable * (half + 0.32)
            start = len(verts)
            condenser(0, y + 0.062, 0)
            # Builders store Blender (x, -z, y). Turn the grille out to the lane.
            for i in range(start, len(verts)):
                u, v, height = verts[i]
                verts[i] = (x - gable * v, gable * u - centre, height)
            slab(x, y + 0.021, centre, 0.64, 0.108, 1.094, putty)
        # Narrow lintel and warm stone band under the next floor.
        slab(0, y + 2.896, centre, width + 0.049, 0.062, depth + 0.045, putty)
    service(-half + 0.142, base, front, top, 1)
    if not market:
        service(half - 0.142, base, front, top, -1)
    slab(0, top + 0.04, centre, width + 0.28, 0.169, depth + 0.28, chalk)
    slab(0, top + 0.141, centre, width + 0.357, 0.061, depth + 0.34, frame)
    # Skylight stair housing with standing seams on the zinc cap.
    corner = (half - 1.018) * (-1 if kind % 2 else 1)
    roof = front - 1.66
    slab(corner, top + 0.985, roof, 1.731, 1.725, 2.28, wall)
    slab(corner, top + 0.94, roof + 1.156, 0.801, 1.551, 0.079, metal)
    slab(corner, top + 1.09, roof + 1.201, 0.641, 0.64, 0.03, unlit)
    slab(corner, top + 1.854, roof, 1.913, 0.101, 2.46, jade if kind % 2 == 0 else tile)
    for j in range(-2, 3):
        slab(corner + j * 0.369, top + 1.917, roof, 0.031, 0.041, 2.44, frame)
    rail(0, top + 0.16, front - 0.1, width - 0.232, frame)
    for side in [-1, 1]:
        for y in [0.28, 1.095]:
            slab(side * (half - 0.11), top + y, centre, 0.047, 0.052, depth, frame)
        for j in range(10):
            slab(side * (half - 0.11), top + 0.645, front - depth * (j + 1) * 0.1, 0.033, 0.93, 0.033, frame)
    for i in range(1 if market else 2):
        x = (-0.183 + i * 0.562) * width if not market else -0.61
        trough(x, top + 0.19, front - 0.42, 1.9 if not market else 1.46, frame, True)
    finish(name)


def wires(name, left, right):
    # Cleats attach to the front corners of the actual buildings, clear of traffic.
    for x, y, z in [left, right]:
        rod((x, y - 2.0, z), (x, y + 0.52, z), 0.061, steel, 8)
        for h in [-1.57, -0.92]:
            slab(x, y + h, z - 0.29, 0.121, 0.092, 0.68, dark)
        for h in [0, 0.4]:
            slab(x, y + h, z, 0.138, 0.083, 0.63, steel)
            for k in [-1, 1]:
                rod((x, y + h, z + k * 0.24), (x, y + h + 0.139, z + k * 0.24), 0.055, putty, 6)
    for index, (dy, dz, sag) in enumerate([(0, -0.24, 0.66), (0, 0.24, 0.924), (0.4, 0.24, 0.593)]):
        path = []
        for i in range(17):
            t = i / 16
            p = V(left).lerp(V(right), t)
            path.append((p.x, p.y + dy + 0.104 - 4 * sag * t * (1 - t), p.z + dz))
        pipe(path, 0.018 if index else 0.023, dark)
    finish(name)


if __name__ == "__main__":
    home("MinaFlats", 10.84, 6.72, 3.62, 6.19, 2, "ddc7b5", metal, 0)
    home("RoasteryFlat", 7.65, 6.08, 3.02, 5.61, 1, "becabb", "476467", 4)
    home("RitaFlat", 9.78, 6.73, 3.32, 5.8, 1, "efc6a0", "7a5440", 2)
    home("TechFlats", 7.94, 6.17, 2.97, 5.61, 2, "b6bec6", "465267", 1)
    home("BinderyFlat", 4.17, 4.18, 0, 3.64, 1, "e8ad8f", "465866", 3, True)
    home("RepairFlats", 4.17, 4.18, 0, 3.64, 2, "e8d0ac", "496660", 2, True)
    wires("EastService", (-5.30, 8.13, 4.16), (16.17, 7.44, 3.56))
    wires("WestService", (-4.78, 7.68, 3.87), (16.31, 8.22, 3.5))
    export(out.with_name("bay_terraces.glb"))
