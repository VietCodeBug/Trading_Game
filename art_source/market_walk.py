"""Blender 4.3. Run blender -b -t 2 -P art_source/market_walk.py.
Y-up metres in the live compact District B. Visuals only, matching its solid footprints.
"""

import random
import sys
from math import cos, sin, pi, tau
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from harbor_details import V, box, lathe, rod, loft, rect, finish, export, out, glass, verts, face, ring

rng = random.Random(731)
ink, pine, jade, jade_light = "182f3c", "124e51", "187469", "49ac92"
gold, light, cream, chalk = "cd8936", "f6c465", "ffe7b5", "fff2db"
oak, teak, umber = "aa5c34", "80432e", "4d2e29"
red, terra, rose = "a23028", "df5132", "f06d58"


def stem(points, radius, color, n=7):
    for a, b in zip(points, points[1:]):
        rod(a, b, radius, color, n)


def entrance():
    # Hipped canopy with a stepped copper seam, carved knees and a compass on each face.
    for x, d in ((22.4, 1), (27.6, -1)):
        for y, w, h, col in [
            (0.31, 0.32, 0.36, ink),
            (0.54, 0.30, 0.10, gold),
            (0.67, 0.26, 0.17, pine),
            (2.94, 0.29, 0.08, light),
            (3.06, 0.36, 0.16, jade),
            (3.18, 0.48, 0.09, gold),
        ]:
            box(x, y, 29, w, h, w, col)
        for f in (-1, 1):
            box(x, 1.85, 29 + f * 0.106, 0.066, 2.07, 0.022, jade_light)
            stem(
                [
                    (
                        x + d * (0.1 + 0.63 * (1 - cos(t * pi / 16))),
                        2.53 + 0.68 * sin(t * pi / 16),
                        29 + f * 0.06,
                    )
                    for t in range(9)
                ],
                0.047,
                gold,
            )
    box(25, 3.48, 29, 5.95, 0.56, 0.42, pine)
    for y, w, h, b, col in [
        (3.2, 5.96, 0.06, 0.49, light),
        (3.74, 6.12, 0.08, 0.61, gold),
        (3.82, 6.28, 0.11, 0.84, teak),
        (3.91, 6.42, 0.08, 1.12, jade),
    ]:
        box(25, y, 29, w, h, b, col)
    for i in range(21):
        box(22 + i * 0.30, 3.84, 29, 0.11, 0.125, 1.02, oak)
    loft(
        [rect(25, 3.94, 29, 3.25, 0.6), rect(25, 4.08, 29, 2.95, 0.35), rect(25, 4.38, 29, 2.58, 0.04)],
        ["24776d", pine],
    )
    for d in (-1, 1):
        for i in range(-8, 9):
            x = 25 + i * 0.30
            stem(
                [(x, 3.94, 29 + 0.60 * d), (x, 4.10, 29 + 0.345 * d), (x, 4.39, 29 + 0.04 * d)],
                0.021,
                "499584",
            )
        for i in (-1, 1):
            x = 25 + 2.15 * i
            z = 29 + d * 0.23
            rod((x, 3.47, z), (x, 3.47, z + d * 0.043), 0.22, light, 20)
            rod((x, 3.47, z), (x, 3.47, z + d * 0.055), 0.19, ink, 20)
            for k in range(8):
                a = tau * k / 8
                v = V((cos(a), sin(a), 0))
                p = V((x, 3.47, z + d * 0.06))
                rod(p, p + v * (0.17 if k % 2 == 0 else 0.103), 0.046, light, 4, 0.003)
        lathe(25 + d * 2.61, 29, [(4.29, 0.11), (4.46, 0.085), (4.64, 0.001)], light, 10)
    box(25, 4.38, 29, 5.4, 0.09, 0.12, gold)
    # Raise the span to let players on the pier see the clock face below it.
    verts[:] = [(x, z, y + 1.43 if y > 2 else y) for x, z, y in verts]
    for x in (22.4, 27.6):
        box(x, 4.16, 29, 0.2, 1.04, 0.2, ink)
    finish("Portico")


def lights():
    for z in (32, 39):

        def cable(x):
            return (5.59 if z == 32 else 3.72) + 0.38 * ((x - 26) / 4) ** 2

        stem([(22 + i * 0.5, cable(22 + i * 0.5), z) for i in range(17)], 0.017, ink)
        if z == 32:
            for x in (22, 30):
                rod((x, 4.1, z), (x, 6.02, z), 0.048, ink, 8)
                lathe(x, z, [(5.96, 0.08), (6.05, 0.08), (6.13, 0.017)], gold, 8)
        for j in range(11):
            x = 22.5 + j * 0.7
            y = cable(x) - 0.27
            tint = (terra, cream, light, cream)[j % 4]
            lathe(
                x,
                z,
                [
                    (y - 0.18, 0.07),
                    (y - 0.14, 0.122),
                    (y - 0.04, 0.146),
                    (y + 0.068, 0.146),
                    (y + 0.15, 0.12),
                    (y + 0.18, 0.07),
                ],
                tint,
                12,
            )
            for h in (-0.184, 0.184):
                lathe(x, z, [(y + h - 0.023, 0.08), (y + h + 0.023, 0.08)], gold, 10)
            rod((x, y + 0.19, z), (x, y + 0.27, z), 0.012, ink, 6)
            rod((x, y - 0.2, z), (x, y - 0.304, z), 0.014, red, 6, 0.026)
    finish("LanternString")


def sprig(x, y, z, height, blossom=False):
    # Folded leaves arranged as a curved fan. Randomize the reach and the tip height.
    for i in range(7):
        a = i * 2.4 + rng.random() * 0.66
        v, w = V((cos(a), 0, sin(a))), V((-sin(a), 0, cos(a)))
        p = V((x, y, z))
        h = height * rng.uniform(0.62, 1.17)
        end = p + v * h * 0.62 + V((0, h * rng.uniform(0.33, 0.96), 0))
        mid = p.lerp(end, 0.52) + V((0, h * 0.22, 0))
        tip = V((0, 0.012, 0))
        color = rng.choice(["376637", "648936", "9aae41", "256445", "30946a", "548533"])
        loft(
            [
                [p, p + tip, p + w * 0.005],
                [mid - w * h * 0.122, mid + tip * 2, mid + w * h * 0.122],
                [end, end + tip, end + w * 0.006],
            ],
            color,
        )
    if blossom:
        for i in range(4):
            p = V(
                (
                    x + rng.uniform(-0.09, 0.09),
                    y + height * rng.uniform(0.8, 1.17),
                    z + rng.uniform(-0.07, 0.07),
                )
            )
            rod((x, y, z), p, 0.008, "51823b", 5)
            lathe(
                p.x,
                p.z,
                [(p.y - 0.046, 0.024), (p.y, 0.066), (p.y + 0.028, 0.03)],
                rng.choice(["db4368", "fb6680", "ed6c35", cream]),
                6,
            )


def planting():
    for x in (20, 30):
        box(x, 0.77, 30.4, 3.97, 0.065, 0.70, gold)
        box(x, 0.82, 30.4, 3.85, 0.06, 0.62, umber)
        for i in range(12):
            sprig(
                x - 1.7 + i * 0.31, 0.83, 30.4 + rng.uniform(-0.08, 0.08), rng.uniform(0.34, 0.64), i % 3 != 0
            )
        for side in (-1, 1):
            for j in range(11):
                box(x - 1.75 + j * 0.35, 0.48, 30.4 + 0.331 * side, 0.32, 0.43, 0.024, pine)
    finish("PlanterGarden")


def canopy(z, accent, shade):
    for i in range(11):
        c = z + (i - 5) * 0.34
        tint = accent if i % 2 == 0 else cream

        # Curved canvas cut in individual gores, with a scalloped welt at the front.
        def strip(x, y):
            return [(x, y, c - 0.17), (x, y, c + 0.17), (x, y - 0.034, c + 0.17), (x, y - 0.034, c - 0.17)]

        loft(
            [
                strip(18.18, 3.44),
                strip(19.65, 3.3),
                strip(20.94, 3.1),
                strip(21.49, 2.96),
                strip(21.75, 2.82),
                strip(21.86, 2.68),
            ],
            tint,
        )
        scallop = [(21.865, 2.54 - 0.10 * sin(k * pi / 8), c - 0.17 + k * 0.0425) for k in range(9)]
        loft(
            [[(x, 2.684, t), (x, y, t), (x - 0.03, y, t), (x - 0.03, 2.684, t)] for x, y, t in scallop], tint
        )
        stem(scallop, 0.012, light, 5)
    for d in (-1, 1):
        t = z + d * 1.56
        box(20.8, 1.97, t, 0.115, 2.21, 0.115, umber)
        for y in (1.28, 2.68, 2.91):
            box(20.8, y, t, 0.156, 0.08, 0.156, gold)
        rod((20.8, 2.25, t), (21.79, 2.70, t), 0.037, shade)
        rod((19.18, 2.88, t), (20.8, 2.25, t), 0.048, teak)
        rod((18.45, 3.32, t), (21.77, 2.7, t), 0.055, oak)
    box(20.8, 2.88, z, 0.15, 0.15, 3.52, teak)


def shop(z, tech):
    accent, shade = (jade, pine) if tech else (terra, red)
    canopy(z, accent, shade)
    # The counter and stock are separate PBR models. Keep a hardwood worktop,
    # a suspended shop name below the scallops and an open vendor bay in between.
    box(20.99, 1.17, z, 1.15, 0.06, 3.42, teak)
    box(20.99, 1.226, z, 1.18, 0.078, 3.45, oak)
    box(21.58, 1.19, z, 0.019, 0.034, 3.38, gold)
    box(21.82, 2.356, z, 0.079, 0.24, 2.19, gold)
    box(21.86, 2.356, z, 0.049, 0.203, 2.15, shade)
    for d in (-1, 1):
        rod((21.82, 2.43, z + d * 0.94), (21.82, 2.67, z + d * 0.94), 0.016, ink, 6)
    box(18.39, 1.98, z, 0.12, 2.8, 3.46, shade)
    for i in range(17):
        box(18.47, 2.18, z + (i - 8) * 0.196, 0.052, 2.18, 0.185, (teak, umber, teak)[i % 3])
    if tech:
        repair_window(z)
    else:
        for y in (1.31, 1.98):
            box(18.84, y, z, 0.65, 0.086, 3.34, teak)
            box(19.17, y, z, 0.035, 0.04, 3.36, light)
        for j in (-1, 0, 1):
            periodicals(z + j * 0.99, j)
    finish("Barry" if tech else "Prints")


def repair_window(z):
    # Enclose the stock under the deep awning. The customer side is a collection
    # ledge with a shallow audio display, clear in the middle for handovers.
    for side in (-1, 1):
        t = z + side * 1.675
        box(19.55, 1.60, t, 2.17, 2.93, 0.11, pine)
        for i in range(13):
            box(18.56 + i * 0.164, 1.63, t + side * 0.07, 0.143, 2.80, 0.042, (jade, pine)[i % 2])
        box(20.59, 2.10, t, 0.175, 1.73, 0.18, teak)
        for h in (1.31, 2.71):
            box(20.59, h, t, 0.206, 0.055, 0.205, gold)
    for y in (1.435, 2.33):
        box(18.91, y, z, 0.82, 0.072, 3.25, ink)
        box(19.32, y, z, 0.03, 0.042, 3.26, gold)
    for t in (-1.57, -0.51, 0.51, 1.57):
        box(19.32, 1.88, z + t, 0.071, 0.885, 0.043, oak)
    for i in range(3):
        box(19.32, 2.31, z + (i - 1) * 1.04, 0.065, 0.027, 0.87, cream)
    for j in (-1, 0, 1):
        monitor(z + j * 1.04, j)
    # Brass tracks, glass lid and flush corner joints for the low display.
    for y in (1.285, 1.757):
        for x in (20.74, 21.45):
            box(x, y, z, 0.03, 0.031, 2.76, gold)
        for k in (-1, 0, 1):
            box(21.095, y, z + k * 1.364, 0.71, 0.032, 0.027, teak)
    for k in (-1, 0, 1):
        for x in (20.74, 21.45):
            box(x, 1.52, z + k * 1.364, 0.024, 0.469, 0.024, gold)
    box(21.095, 1.284, z, 0.68, 0.035, 2.7, ink)
    for i in range(5):
        box(20.71, 2.665 + i * 0.059, z, 0.095, 0.052, 3.13, pine if i % 2 else jade)
    box(20.71, 2.63, z, 0.14, 0.04, 3.19, gold)


def monitor(z, j):
    # Rear stock only. No keyboard or computer on the public counter.
    shell = (ink, "e4c89d", "344554")[j + 1]
    box(18.87, 1.496, z, 0.39, 0.05, 0.5, ink)
    box(18.87, 1.565, z, 0.13, 0.095, 0.12, "64737f")
    box(18.8, 1.78, z, 0.31, 0.446, 0.61, ink)
    box(18.95, 1.78, z, 0.154, 0.57, 0.896, shell)
    box(19.034, 1.8, z, 0.025, 0.474, 0.829, ink)
    box(19.058, 1.8, z, 0.023, 0.433, 0.79, "173347")
    for k in range(7):
        box(19.034, 1.53, z - 0.36 + 0.029 * k, 0.015, 0.014, 0.012, umber)
    if j == -1:
        for k in range(4):
            box(19.079, 1.65 + k * 0.1, z, 0.008, 0.004, 0.73, pine)
        stem(
            [(19.09, 1.8 + 0.128 * sin(k * pi / 8), z - 0.36 + k * 0.0225) for k in range(33)],
            0.008,
            "73efc8",
            5,
        )
    if j == 1:
        # A tiny sunset test image, bounded by the screen bezel.
        for k, col in enumerate((pine, jade, rose, "e9723d", "c04058", "722f57")):
            box(19.078, 1.64 + k * 0.064, z, 0.012, 0.064, 0.742, col)
        rod((19.081, 1.79, z + 0.083), (19.102, 1.79, z + 0.083), 0.091, light, 16)
        for k in range(3):
            box(19.105, 1.71 - k * 0.03, z + 0.08, 0.009, 0.009, 0.27 - k * 0.07, cream)
    box(19.036, 1.526, z + 0.36, 0.02, 0.017, 0.027, "66ff99")


def periodicals(z, j):
    h = 1.50 + j * 0.066
    box(20.84, (1.265 + h) / 2, z, 0.902, h - 1.265, 0.67, cream)
    for i in range(4):
        box(20.84, h - 0.025 - i * 0.032, z, 0.913, 0.01, 0.677, "d2aa7c")
    box(20.84, h + 0.006, z, 0.906, 0.015, 0.68, chalk)
    box(20.49, h + 0.018, z, 0.074, 0.01, 0.59, red)
    box(20.77, h + 0.018, z - 0.134, 0.32, 0.011, 0.32, jade)
    for k in range(8):
        box(20.61 + k * 0.081, h + 0.02, z + 0.18, 0.019, 0.01, 0.21, ink)
    for side in (-1, 1):
        box(20.844, (1.29 + h) / 2, z + side * 0.225, 0.92, h - 1.23, 0.021, teak)


def houses():
    # Row houses beyond the west rail. Vary the setback and the eave heights.
    for z, x, height, stucco, trim in [
        (33.35, 17.84, 7.1, "eeb566", pine),
        (37.68, 17.52, 6.17, "e57e54", "304965"),
    ]:
        box(x - 2.1, height / 2, z, 4.2, height, 4.32, stucco)
        for y in (3.55, height - 0.17):
            box(x - 2.03, y, z, 4.42, 0.18, 4.43, cream)
            box(x - 2.03, y - 0.128, z, 4.38, 0.082, 4.39, teak)
        for d in (-1, 1):
            box(x, 1.81, z + d * 2, 0.33, 3.6, 0.28, cream)
            box(x, height / 2 + 1.75, z + d * 2, 0.24, height - 3.5, 0.21, cream)
            # Wrap the shutters around each exposed gable end.
            for i in (1, 3):
                y = height - 1.44
                box(x - i, y, z + d * 2.165, 1.14, 1.73, 0.14, cream)
                box(x - i, y, z + d * 2.24, 0.94, 1.52, 0.05, trim)
                box(x - i, y, z + d * 2.273, 0.78, 1.38, 0.04, glass)
                box(x - i, y, z + d * 2.30, 0.054, 1.44, 0.052, cream)
                box(x - i, y + 0.24, z + d * 2.30, 0.94, 0.058, 0.052, cream)
        for t in (z - 0.93, z + 0.93):
            y = height - 1.49
            box(x + 0.035, y, t, 0.19, 1.96, 1.15, cream)
            box(x + 0.137, y, t, 0.048, 1.78, 0.973, trim)
            box(x + 0.166, y, t, 0.031, 1.63, 0.82, glass)
            box(x + 0.2, y, t, 0.08, 1.76, 0.052, cream)
            box(x + 0.2, y + 0.36, t, 0.08, 0.066, 0.84, cream)
            box(x + 0.135, y + 0.965, t, 0.32, 0.11, 1.34, cream)
            for side in (-1, 1):
                c = t + side * 0.68
                box(x + 0.18, y, c, 0.113, 1.76, 0.279, trim)
                for j in range(10):
                    box(x + 0.246, y - 0.72 + j * 0.16, c, 0.035, 0.051, 0.241, jade)
        # Wrought-iron balcony, brackets and planted troughs.
        y = height - 2.49
        box(x + 0.43, y, z, 0.99, 0.127, 3.8, cream)
        for t in (z - 1.7, z, z + 1.7):
            rod((x, y - 0.54, t), (x + 0.83, y, t), 0.067, teak)
        for j in range(21):
            t = z - 1.77 + j * 0.177
            rod((x + 0.84, y + 0.04, t), (x + 0.84, y + 0.94, t), 0.022, ink, 6)
        for h in (0.16, 0.74, 0.94):
            box(x + 0.84, y + h, z, 0.063, 0.061, 3.69, ink)
            for d in (-1, 1):
                box(x + 0.45, y + h, z + d * 1.77, 0.86, 0.058, 0.058, ink)
        for t in (z - 0.96, z + 0.96):
            box(x + 0.98, y + 0.72, t, 0.33, 0.3, 1.18, teak)
            box(x + 0.98, y + 0.86, t, 0.36, 0.073, 1.23, terra)
            for j in (-1, 0, 1):
                sprig(x + 0.98, y + 0.88, t + j * 0.37, 0.46, True)
        loft([rect(x - 2.1, height, z, 2.47, 2.28), rect(x - 2.1, height + 1.09, z, 0.13, 0.88)], terra)
        for j in range(-9, 10):
            rod((x + 0.38, height, z + j * 0.24), (x - 1.96, height + 1.1, z + j * 0.09), 0.054, red, 7)
        box(x - 2.1, height + 1.09, z, 0.3, 0.16, 1.96, teak)
    finish("ShopHouses")


def palm(x, z, h, direction):
    # Tapered arch above each existing circular tree bed. No new obstacle on the quay.
    def trunk(t):
        return V((x + direction * t * t * 0.65, 0.39 + h * t, z + 0.21 * sin(t * pi)))

    for i in range(16):
        t = i / 16
        rod(
            trunk(t),
            trunk(t + 1 / 16),
            0.174 - 0.082 * t,
            (umber, teak, "935939")[i % 3],
            10,
            0.146 - 0.08 * t,
        )
    crown = trunk(1)
    for i in range(19):
        a = i * 2.4
        v, w = V((cos(a), 0, sin(a))), V((-sin(a), 0, cos(a)))
        size = 2.28 - i * 0.054
        col = rng.choice(["24634a", "32774a", "49833a", "5e943a", "749832"])

        def frond(t):
            return crown + v * size * t + V((0, t * (1.62 + i * 0.06) - t * t * 3.15, 0))

        stem([frond(j / 6) for j in range(7)], 0.021, "9b9a42", 5)
        for j in range(10):
            t = j * 0.093
            p, q = frond(t), frond(t + 0.095)
            width = (0.22 + 0.215 * sin(pi * t)) * (1 - 0.37 * t)
            for side in (-1, 1):
                tip = p + (w * side + v * 0.72) * width - V((0, 0.225, 0))
                loft([[p, q, p + V((0, 0.03, 0))], [tip, tip + v * 0.115, tip + V((0, 0.018, 0))]], col)
    for j in range(6):
        sprig(x + 0.36 * cos(j), 0.41, z + 0.36 * sin(j), 0.52, j % 3 == 0)


def flowering_tree(x, z, height, direction):
    # Crown fans away from the gate. Keep trunk roots inside the long planter.
    base = V((x, 0.825, z))
    fork = base + V((direction * 0.17, 1.42, 0))
    rod(base, fork, 0.128, umber, 9, 0.087)
    for i in range(7):
        a = i * 2.39
        radial = V((cos(a), 0, sin(a)))
        tip = V((x + direction * 0.23, height + rng.uniform(-0.33, 0.41), z)) + radial * (1.15 if i else 0.17)
        knee = fork.lerp(tip, 0.53) + V((0, 0.21, 0))
        rod(fork, knee, 0.069, teak, 7, 0.048)
        rod(knee, tip, 0.05, umber, 7, 0.018)
        for k in range(9):
            b = k * 2.39
            leaf = tip + V((0.48 * cos(b), rng.uniform(-0.27, 0.4), 0.45 * sin(b)))
            if k in (0, 3, 6):
                rod(knee, leaf, 0.031, teak, 6, 0.014)
            tint = rng.choice(["346740", "427440", "719530", "4f8534", "366430"])
            # Dense dark core and small folded leaves along the silhouette.
            lathe(leaf.x, leaf.z, [(leaf.y - 0.21, 0.07), (leaf.y, 0.34), (leaf.y + 0.19, 0.21)], tint, 6)
            for m in range(42):
                a = m * 2.4
                u = V((cos(a), 0, sin(a)))
                v = V((-sin(a), 0, cos(a)))
                h = rng.uniform(-0.30, 0.34)
                length = rng.uniform(0.16, 0.27)
                p = leaf + u * (0.24 - abs(h) * 0.28) + V((0, h, 0))
                tip = p + u * length + V((0, rng.uniform(-0.14, 0.1), 0))
                mid = p.lerp(tip, 0.5) + V((0, 0.052, 0))
                shade = rng.choice(["437244", "427d38", "568e33", "799f37", "38774b", "629435"])
                if k % 3 and h > 0.23:
                    shade = rng.choice(["e14655", "f67d6b", "bf3155", "e63d60"])
                idx = ring([p, mid + v * 0.096, tip, mid - v * 0.096, mid + V((0, 0.055, 0)), mid])
                for n in range(4):
                    face([idx[n], idx[(n + 1) % 4], idx[4]], shade)
                    face([idx[(n + 1) % 4], idx[n], idx[5]], shade)
    finish("CoralTree" if direction < 0 else "EastTree")


def entry_trim():
    # A thin, non-interactive facing around the existing door and marquee.
    for d in (-1, 1):
        for offset, w, col in [
            (1.41, 0.13, gold),
            (1.55, 0.13, ink),
            (2.02, 0.79, "612637"),
            (2.49, 0.13, gold),
        ]:
            box(31.41, 1.58, 35 + d * offset, 0.19, 2.82, w, col)
        t = 35 + d * 2.02
        for k in range(-3, 4):
            rod((31.296, 0.42, t), (31.296, 2.78, t + k * 0.117), 0.018, gold, 6)
        box(31.28, 1.11, t, 0.043, 1.63, 0.56, ink)
        box(31.25, 1.16, t, 0.03, 1.44, 0.47, glass)
        for h in (0.39, 1.89):
            box(31.22, h, t, 0.07, 0.062, 0.59, light)
        t = 35 + d * 0.692
        box(31.352, 1.33, t, 0.051, 1.96, 1.27, gold)
        box(31.321, 1.33, t, 0.022, 1.89, 1.20, ink)
        box(31.303, 1.61, 35 + d * 0.782, 0.018, 1.11, 0.842, glass)
        box(31.28, 0.69, t, 0.03, 0.054, 1.20, gold)
        for k in range(4):
            box(31.388, 3.54 + 0.092 * k, 35 + d * 1.88, 0.13, 0.037, 1.97 - 0.22 * k, gold)
        for k in range(-2, 3):
            box(31.386, 4.81, 35 + d * 2.86 + k * 0.11, 0.12, 2.23, 0.042, light)
    for y in (2.968, 3.262):
        box(30.631, y, 35, 2.06, 0.041, 7.97, gold)
    box(31.363, 5.72, 35, 0.26, 0.112, 6.15, gold)
    finish("EntryTrim")


if __name__ == "__main__":
    flowering_tree(19.63, 30.4, 3.31, -1)
    flowering_tree(30.48, 30.4, 3.84, 1)
    entry_trim()
    entrance()
    lights()
    planting()
    shop(33.4, True)
    shop(37.7, False)
    houses()
    palm(19.4, 41, 4.1, -1)
    palm(32.6, 41, 4.8, 1)
    finish("QuayPalms")
    export(out.with_name("market_walk.glb"))
