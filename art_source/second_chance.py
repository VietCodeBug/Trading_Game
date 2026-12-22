"""Blender 4.3: blender -b -t 2 -P art_source/second_chance.py
Room-local metres, +Y up. Visual batches only. Colliders live in district_b.gd.
"""

import sys
from math import cos, pi, sin, tau
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from harbor_details import box, export, finish, lathe, loft, out, rod, verts

ink, wood, walnut, teal, wine = "121727", "622e29", "381e29", "155154", "81203d"
gold, bronze, lamp, ivory, red = "dea353", "975026", "ffeaa5", "f5dfb9", "da3451"
jade = "39c7ae"


def line(a, b, c=gold, r=0.018):
    rod(a, b, r, c, 6)


def disk(x, y, z, r, c, d=0.025, n=24):
    rod((x, y, z), (x, y, z + d), r, c, n)


def gem(x, y, z, w, h, c):
    loft([[(x - w, y, k), (x, y + h, k), (x + w, y, k), (x, y - h, k)] for k in (z, z + 0.012)], c)


def panel(x, y, z, w, h, c):
    box(x, y, z, w, h, 0.055, gold)
    box(x, y, z + 0.028, w - 0.055, h - 0.055, 0.035, c)


def fan(x, y, z, r):
    # Graduated sunbursts behind each opal glass fixture.
    for i in range(-6, 7):
        a = i * pi / 14
        l = r * (1 if i % 2 == 0 else 0.76)
        line((x, y, z), (x + l * sin(a), y + l * cos(a), z), gold if i % 2 == 0 else bronze, 0.014)
    disk(x, y, z, 0.20 * r, bronze, 0.04)
    disk(x, y, z + 0.04, 0.145 * r, lamp, 0.035)


def wall(width, side):
    start = len(verts)
    for j in range(-width, width):
        x = j + 0.5
        if side == 2 and abs(x) < 1.5:
            continue
        box(x, 0.62, 0.038, 0.99, 1.18, 0.06, wood)
        box(x, 0.62, 0.072, 0.85, 0.94, 0.032, walnut)
        box(x, 2.74, 0.024, 0.99, 3.03, 0.027, teal if j % 2 else "19484c")
        box(x - 0.48, 2.69, 0.055, 0.025, 3.20, 0.047, bronze)
        if j % 2 == 0 and not (side == 0 and abs(x) < 3.8):
            fan(x, 2.34, 0.081, 0.87)
            gem(x, 2.03, 0.072, 0.11, 0.32, gold)
            box(x, 2.37, 0.145, 0.14, 0.51, 0.11, lamp)
            for y in [2.1, 2.64]:
                box(x, y, 0.15, 0.18, 0.05, 0.14, bronze)
    for y, d, h, c in [
        (0.14, 0.107, 0.25, walnut),
        (1.18, 0.12, 0.12, wood),
        (1.27, 0.126, 0.045, gold),
        (4.25, 0.15, 0.16, bronze),
        (4.38, 0.18, 0.06, lamp),
        (4.6, 0.24, 0.32, wood),
        (4.84, 0.32, 0.13, gold),
    ]:
        if side == 2 and y < 2:
            for s in [-1, 1]:
                box(s * (width + 1.5) / 2, y, d / 2, width - 1.5, h, d, c)
        else:
            box(0, y, d / 2, width * 2, h, d, c)
    # Blender stores the kit coordinates as (x,-z,y).
    for i in range(start, len(verts)):
        x, b, y = verts[i]
        verts[i] = [(x, 7 + b, y), (9 + b, -x, y), (-x, -7 - b, y), (-9 - b, x, y)][side]
    finish("Gallery" + str(side))


def stage():
    for j in range(-32, 33):
        x = j * 0.103
        lathe(x, -6.72, [(0.43, 0.076), (2.5, 0.074), (4.26, 0.075)], ["761534", "a12645"][j % 2], 8)
    for s in (-1, 1):
        x = 3.28 * s
        for k in [-1, 0, 1]:
            lathe(x + k * 0.13, -6.44, [(0.43, 0.083), (4.25, 0.083)], gold if k else lamp, 10)
        for y in [0.58, 4.08]:
            box(x, y, -6.44, 0.58, 0.31, 0.42, bronze)
    fan(0, 2.63, -6.54, 1.59)
    panel(0, 3.11, -6.41, 3.65, 0.5, ink)
    for i in range(-13, 14):
        disk(i * 0.234, 4.03, -6.48, 0.035, lamp, 0.07, 8)
    for y in [0.09, 0.36]:
        box(0, y, -4.84, 6.5, 0.032, 0.05, gold)
    panel(-1.65, 1.5, -5.45, 2.07, 1.76, teal)
    for x in [-2.37, -0.93]:
        box(x, 0.67, -5.49, 0.115, 0.7, 0.11, bronze)
    box(1.65, 0.92, -5.55, 0.19, 1.04, 0.12, bronze)
    box(1.65, 0.51, -5.55, 1.12, 0.16, 0.46, walnut)
    finish("VelvetStage")


def wheel(x, y, z, upright):
    start = len(verts)
    lathe(
        0,
        0,
        [
            (-0.06, 0.77),
            (-0.02, 0.83),
            (0.07, 0.83),
            (0.11, 0.79),
            (0.11, 0.74),
            (0.06, 0.715),
            (0.06, 0.01),
        ],
        [walnut, bronze, gold, wood, gold, ink],
        64,
    )
    count = 20 if upright else 37
    for i in range(count):
        a = tau * i / count

        def point(delta, r, h, a=a):
            t = a + delta * tau / count
            return (r * sin(t), h, r * cos(t))

        c = [red, teal, gold, ink][i % 4] if upright else (jade if not i else red if i % 2 else ink)
        loft(
            [
                [point(k, r, h) for k, r in [(-0.47, 0.21), (-0.47, 0.71), (0.47, 0.71), (0.47, 0.21)]]
                for h in [0.063, 0.076]
            ],
            c,
        )
        line(point(0.5, 0.29, 0.08), point(0.5, 0.71, 0.08), gold, 0.007)
        line(point(0, 0.62, 0.078), point(0, 0.62, 0.085), ivory, 0.032 if upright else 0.019)
    lathe(
        0,
        0,
        [(0.07, 0.29), (0.105, 0.26), (0.12, 0.19), (0.16, 0.16), (0.20, 0.085), (0.23, 0.065)],
        [gold, wood, walnut, bronze, gold],
        32,
    )
    if not upright:
        lathe(0, 0, [(0.22, 0.04), (0.31, 0.023), (0.34, 0.05), (0.373, 0.022)], gold, 16)
        for t in [0, pi / 2]:
            line((0.22 * sin(t), 0.29, 0.22 * cos(t)), (-0.22 * sin(t), 0.29, -0.22 * cos(t)), gold, 0.02)
    for i in range(start, len(verts)):
        a, b, c = verts[i]
        verts[i] = (x + a, -z - c, y + b) if upright else (x + a, b - z, y + c)
    if upright:
        gem(x, y + 0.8, z + 0.13, 0.067, 0.142, lamp)


def cabinet(x, z, c):
    # The back and sides fit the existing 1 x 2 x .8 m machine.
    box(x, 1, z, 0.995, 2, 0.795, walnut, 0.08)
    panel(x, 0.43, z + 0.41, 0.87, 0.69, ink)
    gem(x, 0.43, z + 0.46, 0.23, 0.27, bronze)
    gem(x, 0.43, z + 0.48, 0.18, 0.22, c)
    gem(x, 0.43, z + 0.5, 0.075, 0.14, lamp)
    for s in [-1, 1]:
        box(x + s * 0.457, 1.04, z + 0.374, 0.047, 1.92, 0.086, gold)
        for j in range(8):
            disk(x + s * 0.457, 1.03 + j * 0.124, z + 0.424, 0.018, lamp, 0.012, 8)
    panel(x, 1.39, z + 0.42, 0.88, 0.7, ink)
    panel(x, 1.87, z + 0.42, 0.86, 0.215, c)
    for j in [-1, 0, 1]:
        u = x + j * 0.265
        box(u, 1.395, z + 0.477, 0.244, 0.516, 0.057, ivory)
        symbol = (j + 1 + round((x - 4) / 1.1)) % 3
        if symbol == 1:
            gem(u, 1.398, z + 0.51, 0.102, 0.14, red)
            gem(u, 1.398, z + 0.53, 0.05, 0.075, gold)
        elif symbol == 0:
            for k in [-1, 1]:
                line((u + k * 0.052, 1.37, z + 0.514), (u + 0.02, 1.49, z + 0.514), teal, 0.011)
                disk(u + k * 0.047, 1.363, z + 0.52, 0.049, red, 0.012, 14)
        else:
            line((u - 0.075, 1.485, z + 0.523), (u + 0.074, 1.485, z + 0.523), red, 0.028)
            line((u + 0.074, 1.483, z + 0.523), (u - 0.024, 1.292, z + 0.523), red, 0.028)
    box(x, 0.913, z + 0.451, 0.907, 0.144, 0.264, bronze)
    box(x, 0.969, z + 0.485, 0.87, 0.05, 0.228, ink)
    for i in range(4):
        lathe(
            x - 0.315 + i * 0.128,
            z + 0.505,
            [(0.99, 0.048), (1.018, 0.044)],
            [jade, red, lamp, gold][i],
            12,
        )
    box(x + 0.235, 1.007, z + 0.51, 0.26, 0.042, 0.11, c)
    box(x, 0.15, z + 0.448, 0.48, 0.09, 0.07, bronze)
    box(x, 0.15, z + 0.49, 0.414, 0.048, 0.027, ink)


def dice(x, z, j):
    # Offset the ivory bevels and pips as one rigid die. Opposite faces total seven.
    from harbor_details import rect

    start = len(verts)
    loft(
        [
            rect(0, h, 0, r, r, 0.014)
            for h, r in [(-0.12, 0.106), (-0.106, 0.12), (0.106, 0.12), (0.12, 0.106)]
        ],
        ivory,
    )
    for axis in range(3):
        for side in (-1, 1):
            n = (axis + j) % 3 + 1
            if side < 0:
                n = 7 - n
            points = [(0, 0)] if n % 2 else []
            if n >= 2:
                points.extend([(-1, -1), (1, 1)])
            if n >= 4:
                points.extend([(-1, 1), (1, -1)])
            if n == 6:
                points.extend([(1, 0), (-1, 0)])
            for u, v in points:
                a = [u * 0.064, v * 0.064]
                a.insert(axis, side * 0.118)
                b = a.copy()
                b[axis] = side * 0.122
                rod(a, b, 0.02, red if n == 1 else ink, 10)
    t = [0.28, -0.13, 0.58][j]
    for i in range(start, len(verts)):
        u, v, w = verts[i]
        verts[i] = (x + u * cos(t) - v * sin(t), -z + u * sin(t) + v * cos(t), w + 1.23)


def room():
    for i in range(4):
        wall(7 if i % 2 else 9, i)
    stage()
    for x in [-4, 4]:
        for z in [-3, 3]:
            lathe(
                x,
                z,
                [
                    (3.61, 0.24),
                    (3.71, 0.57),
                    (3.78, 0.58),
                    (4.02, 0.57),
                    (4.06, 0.58),
                    (4.15, 0.32),
                    (4.21, 0.043),
                    (5, 0.043),
                ],
                [gold, bronze, lamp, gold, teal, gold, bronze],
                24,
            )
    for x in [-1.22, 1.22]:
        box(x, 4.94, 0, 0.072, 0.1, 14, gold)
    for z in [-4, 0, 4]:
        lathe(
            0,
            z,
            [
                (3.79, 0.24),
                (3.84, 0.27),
                (4.08, 0.27),
                (4.1, 0.49),
                (4.28, 0.49),
                (4.31, 0.68),
                (4.45, 0.68),
                (4.5, 0.71),
                (4.53, 0.05),
                (5, 0.05),
            ],
            [gold, lamp, gold, lamp, gold, lamp, gold, bronze, bronze],
            32,
        )
    finish("Luminaires")
    for x, c in [(2.9, wine), (4, teal), (5.1, wine)]:
        cabinet(x, -1.8, c)
    finish("Reels")
    for x, z in [(-4, 2.6), (-4, -1.8), (4, 2.6)]:
        lathe(
            x,
            z,
            [
                (0.01, 0.57),
                (0.085, 0.57),
                (0.14, 0.49),
                (0.24, 0.42),
                (0.69, 0.42),
                (0.77, 0.49),
                (0.9, 0.66),
                (0.922, 1.09),
                (0.966, 1.147),
                (1.025, 1.147),
                (1.068, 1.14),
                (1.095, 1.07),
            ],
            [walnut, gold, wood, walnut, gold, wood, bronze, gold, wood, gold, walnut],
            48,
        )
        for j in range(18):
            a = tau * j / 18
            u, v = x + 0.42 * cos(a), z + 0.42 * sin(a)
            line((u, 0.23, v), (u, 0.7, v), bronze, 0.016)
        for r in [0.91, 0.935]:
            for j in range(48):
                line(
                    *[(x + r * sin(t * tau / 48), 1.111, z + r * cos(t * tau / 48)) for t in [j, j + 1]],
                    gold,
                    0.004,
                )
        if x < 0:
            for j, (dx, dz) in enumerate([(-0.39, 0.06), (0.02, -0.16), (0.28, 0.23)]):
                dice(x + dx, z + dz, j)
        for j, c in enumerate([red, ivory, teal]):
            for k in range(4 + j):
                h = 1.111 + k * 0.018
                lathe(
                    x - 0.47 + j * 0.118,
                    z + (0.771 + j * 0.048 if x > 0 else 0.64),
                    [(h, 0.052), (h + 0.013, 0.052), (h + 0.018, 0.052)],
                    [c, bronze],
                    12,
                )
    wheel(4, 1.15, 2.6, False)
    wheel(1.65, 1.45, -5.45, True)
    finish("Tables")


if __name__ == "__main__":
    room()
    export(out.with_name("second_chance.glb"))
