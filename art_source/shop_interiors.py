"""Blender 4.3: blender -b -t 2 -P art_source/shop_interiors.py
Each backbar is one static mesh in local metres, facing +Z. Root at the rear wall.
"""

import sys
from math import sin, cos, tau
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from harbor_details import box, rod, lathe, loft, rect, finish, export, out

oak, dark, honey, ivory = "975636", "462a24", "cc864b", "f5e3bf"
slate, ink, steel, copper = "34495a", "17202d", "93a3ab", "be6840"
green, jade, red, saffron = "145343", "158172", "b33124", "ed9a28"
brass, warm, cold = "d9a24f", "ffdb89", "50d6ff"


def stroke(points, width, tint):
    for p, q in zip(points, points[1:]):
        rod(p, q, width, tint, 6)


def trim(width, fill, rim, glow):
    # A recessed menu panel with a perimeter lip and concealed light below it.
    box(0, 2.82, 0.082, width + 0.2, 0.802, 0.145, rim)
    box(0, 2.82, 0.158, width + 0.114, 0.72, 0.044, fill)
    box(0, 3.245, 0.157, width + 0.23, 0.052, 0.26, rim)
    box(0, 2.413, 0.20, width + 0.10, 0.044, 0.23, rim)
    box(0, 2.386, 0.27, width - 0.09, 0.024, 0.074, glow)
    for s in (-1, 1):
        for i in range(3):
            box(s * (width / 2 - 0.22), 2.71 + i * 0.106, 0.185, 0.27 - 0.073 * i, 0.018, 0.019, rim)


def rack(x, w, ys, wood, edge, light):
    # Light channels face the stock underneath, separate lips catch highlights.
    for s in (-1, 1):
        box(x + s * w * 0.5, 1.32, 0.123, 0.065, 1.88, 0.21, wood)
    for y in ys:
        box(x, y - 0.033, 0.21, w + 0.12, 0.066, 0.388, wood)
        box(x, y - 0.028, 0.407, w + 0.10, 0.032, 0.012, edge)
        box(x, y - 0.07, 0.343, w - 0.04, 0.01, 0.061, light)
        for s in (-1, 1):
            t = x + s * (w * 0.5 - 0.08)
            rod((t, y - 0.24, 0.102), (t, y - 0.066, 0.326), 0.016, edge, 6)


def jar(x, y, z, h, r, col, lid=brass):
    def profile(k, s):
        return y + h * k, r * s

    lathe(
        x,
        z,
        [
            profile(0, 0.85),
            profile(0.045, 1),
            profile(0.26, 1),
            profile(0.68, 1),
            profile(0.76, 1),
            profile(0.84, 0.78),
            profile(0.88, 0.78),
            profile(0.89, 0.88),
            profile(1, 0.88),
        ],
        [dark, col, ivory, col, col, col, lid, lid],
        10,
    )
    box(x, y + h * 0.48, z + r * 0.99, r * 0.83, h * 0.17, 0.009, col)


def crock(x, y, z, n, color):
    for i in range(n):
        a = y + i * 0.047
        lathe(
            x,
            z,
            [(a, 0.062), (a + 0.013, 0.073), (a + 0.062, 0.124), (a + 0.073, 0.126), (a + 0.075, 0.106)],
            [color, color, red, ivory],
            12,
        )


def pot(x, y, z, size):
    lathe(
        x,
        z,
        [(y, 0.105 * size), (y + 0.23 * size, 0.158 * size), (y + 0.25 * size, 0.158 * size)],
        [copper, ivory],
        12,
    )
    for i in range(12):
        a = 2.4 * i
        lx, lz = cos(a), sin(a)
        d = size * (0.15 + 0.11 * (i % 3) / 2)
        h = size * (0.55 + 0.19 * sin(i))
        tip = (x + d * lx, y + h, z + d * lz)
        p = (x, y + 0.24 * size, z)
        mid = (x + d * lx * 0.51, y + h * 0.85, z + d * lz * 0.51)
        r = size * 0.058
        loft(
            [
                [p, (x + 0.01, p[1], z), (x, p[1], z + 0.008)],
                [
                    (mid[0] - lz * r, mid[1], mid[2] + lx * r),
                    (mid[0], mid[1] + 0.047, mid[2]),
                    (mid[0] + lz * r, mid[1], mid[2] - lx * r),
                ],
                [tip, (tip[0] + 0.006, tip[1], tip[2]), (tip[0], tip[1], tip[2] + 0.008)],
            ],
            ("649339", "34753e", "96b93a", "4b8c42")[i % 4],
        )


def grocery():
    trim(4.44, green, brass, warm)
    for side in (-1, 1):
        x = 1.54 * side
        rack(x, 1.47, [0.72, 1.2, 1.67, 2.14], green, brass, warm)
        for j in range(6):
            t = x + (j - 2.5) * 0.215
            jar(t, 1.67, 0.24, 0.31 + (j % 3) * 0.024, 0.082, [red, saffron, jade][j // 2], green)
            # Die-cut carry grips on kraft grocery packs.
            box(t, 0.90, 0.246, 0.19, 0.355, 0.186, honey)
            box(t, 1.062, 0.246, 0.192, 0.067, 0.194, ivory)
            box(t, 1.064, 0.345, 0.084, 0.021, 0.009, dark)
            box(t, 0.90, 0.341, 0.15, 0.133, 0.01, green if j < 3 else red)
        for j in (-1, 1):
            box(x + j * 0.51, 1.141, 0.414, 0.218, 0.105, 0.018, ivory)
            box(x + j * 0.51, 1.146, 0.425, 0.156, 0.025, 0.009, red)
    for j in range(11):
        box((j - 5) * 0.128, 1.21, 0.053, 0.109, 1.97, 0.101, green if j % 2 else jade)
    finish("MinaStock")


def coffee():
    trim(3.74, "24302b", brass, warm)
    for side in (-1, 1):
        x = side * 2.37
        rack(x, 2.14, [1.05, 1.57, 2.11], dark, honey, warm)
        for j in range(7):
            t = x + (j - 3) * 0.266
            if not (side > 0 and j >= 5):
                jar(t, 1.57, 0.236, 0.364 + 0.032 * cos(j * 1.2), 0.102, (dark, copper, green)[(j // 2) % 3])
            for k in range(1 + j % 2):
                y = 1.05 + k * 0.164
                lathe(
                    t,
                    0.257,
                    [
                        (y, 0.072),
                        (y + 0.022, 0.087),
                        (y + 0.15, 0.111),
                        (y + 0.163, 0.109),
                        (y + 0.164, 0.092),
                    ],
                    [dark, ivory if side < 0 else jade, brass, dark],
                    12,
                )
                rod((t + 0.11, y + 0.105, 0.257), (t + 0.145, y + 0.105, 0.257), 0.026, ivory, 6)
        pot(side * 3.23, 2.11, 0.21, 1.03)
        if side > 0:
            pot(2.99, 1.57, 0.236, 0.68)
        # Low cupboards, below the shelves.
        box(x, 0.53, 0.224, 2.19, 1, 0.436, oak)
        for i in range(4):
            t = x + (i - 1.5) * 0.529
            box(t, 0.532, 0.46, 0.506, 0.926, 0.052, dark)
            box(t, 0.532, 0.487, 0.437, 0.854, 0.016, oak)
            box(t, 0.789, 0.516, 0.136, 0.026, 0.036, brass)
        for i in range(4):
            box(side * (2.032 + 0.269 * i), 2.294, 0.219, 0.224, 0.367, 0.17, honey)
            box(side * (2.032 + 0.269 * i), 2.458, 0.232, 0.233, 0.058, 0.151, dark)
            box(side * (2.032 + 0.269 * i), 2.288, 0.309, 0.15, 0.162, 0.016, green)
    # Two spun shades above the ends of the work surface.
    for x in (-2.06, 2.06):
        z = 1.83
        rod((x, 3.4, z), (x, 2.62, z), 0.012, ink)
        lathe(
            x,
            z,
            [
                (2.346, 0.094),
                (2.386, 0.167),
                (2.405, 0.232),
                (2.441, 0.232),
                (2.532, 0.126),
                (2.618, 0.082),
                (2.683, 0.056),
            ],
            [warm, warm, brass, green, green, brass],
            18,
        )
    finish("CoffeeBar")


def diner():
    trim(3.91, "8c291d", honey, warm)
    # Cooking pass with rolled metal hood, vent ribs and a rack of hanging ladles.
    box(-2.5, 1.215, 0.056, 2.62, 1.68, 0.104, slate)
    for i in range(12):
        box(-3.664 + i * 0.21, 1.232, 0.12, 0.193, 1.47, 0.047, "70867e")
    loft(
        [
            rect(-2.5, 1.978, 0.391, 1.398, 0.383),
            rect(-2.5, 2.12, 0.391, 1.398, 0.383),
            rect(-2.5, 2.32, 0.228, 1.17, 0.22),
        ],
        [steel, "617686"],
    )
    box(-2.5, 1.958, 0.671, 2.58, 0.036, 0.08, warm)
    box(-2.5, 1.816, 0.31, 2.451, 0.04, 0.052, slate)
    for j in range(6):
        x = -3.5 + j * 0.347
        rod((x, 1.837, 0.32), (x, 1.336, 0.32), 0.016, ink)
        rod((x, 1.369, 0.328), (x, 1.264, 0.366), 0.04, steel, 10, 0.108)
        rod((x, 1.29, 0.37), (x, 1.279, 0.436), 0.094, steel, 10, 0.049)
    box(-2.5, 0.55, 0.218, 2.75, 1.1, 0.421, steel)
    rack(2.43, 2.62, [0.83, 1.29, 1.78, 2.256], oak, brass, warm)
    for j in range(7):
        x = 1.339 + j * 0.352
        crock(x, 1.29, 0.219, 3 + (j % 4), ivory)
        jar(x, 0.83, 0.226, 0.304, 0.116, red if j % 2 else dark)
        if j < 5:
            jar(x, 1.78, 0.216, 0.29 + (j % 2) * 0.049, 0.128, [copper, jade, red, dark, green][j])
    pot(3.273, 1.78, 0.215, 0.71)
    for x in (-2.42, 2.42):
        z = 1.772
        rod((x, 3.4, z), (x, 2.8, z), 0.013, ink)
        lathe(
            x,
            z,
            [
                (2.314, 0.075),
                (2.37, 0.097),
                (2.431, 0.204),
                (2.551, 0.239),
                (2.718, 0.221),
                (2.797, 0.126),
                (2.838, 0.073),
            ],
            [brass, red, "e95430", "df4928", red, brass],
            16,
        )
        for y, r in [(2.434, 0.21), (2.55, 0.245), (2.709, 0.226)]:
            lathe(x, z, [(y - 0.01, r), (y + 0.01, r)], brass, 16)
        rod((x, 2.319, z), (x, 2.156, z), 0.018, red, 7, 0.041)
    finish("RitaKitchen")


def pc_case(x, y, z, color):
    box(x, y + 0.293, z, 0.325, 0.586, 0.36, ink)
    box(x, y + 0.309, z + 0.19, 0.286, 0.543, 0.043, slate)
    for h in (0.196, 0.442):
        rod((x, y + h, z + 0.214), (x, y + h, z + 0.223), 0.116, color, 16)
        rod((x, y + h, z + 0.224), (x, y + h, z + 0.23), 0.098, ink, 16)
        rod((x, y + h, z + 0.225), (x, y + h, z + 0.237), 0.028, color, 8)
        for i in range(6):
            a = i * tau / 6
            rod(
                (x, y + h, z + 0.233),
                (x + 0.077 * cos(a), y + h + 0.077 * sin(a), z + 0.233),
                0.008,
                slate,
                4,
                0.026,
            )


def tech():
    trim(4.24, ink, slate, cold)
    for side in (-1, 1):
        for i in range(4):
            x = side * (3.42 + i * 0.17)
            box(x, 1.68, 0.154, 0.099, 3.36, 0.161, slate)
            box(x, 1.52, 0.242, 0.039, 1.57 + i * 0.41, 0.031, cold if side < 0 else "9471ed")
        x = side * 2.15
        rack(x, 2.016, [0.76, 1.492, 2.183], ink, steel, cold)
        for j in range(4):
            t = x + (j - 1.5) * 0.458
            pc_case(t, 0.76, 0.217, cold if j % 2 else "bd6bee")
            # Flat packed boards and vertically racked component cartons.
            for k in range(1 + j % 2):
                y = 1.61 + k * 0.232
                box(t, y, 0.204, 0.404, 0.213, 0.286, slate)
                box(t - 0.127, y, 0.354, 0.057, 0.192, 0.011, cold if side > 0 else saffron)
                box(t + 0.058, y + 0.034, 0.354, 0.193, 0.029, 0.011, steel)
                box(t + 0.032, y - 0.03, 0.354, 0.136, 0.019, 0.011, ink)
    # Recessed ribbed central panel and two traces framing the service bay.
    for i in range(-8, 9):
        box(i * 0.118, 1.218, 0.064, 0.091, 1.87, 0.114, ink)
    for side in (-1, 1):
        for d in (0, 0.104):
            x = side * (0.932 - d)
            stroke(
                [
                    (x, 0.322, 0.155),
                    (x, 1.837 - d, 0.155),
                    (x - 0.199 * side, 2.016 - d, 0.155),
                    (side * 0.48, 2.016 - d, 0.155),
                ],
                0.012,
                cold,
            )
    finish("TechService")


if __name__ == "__main__":
    grocery()
    coffee()
    diner()
    tech()
    export(out.with_name("shop_interiors.glb"))
