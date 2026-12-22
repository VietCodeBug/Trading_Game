"""Original moving props for the Second Chance close-up. Blender 4.3.
blender -b -t 2 --python-exit-code 1 -P art_source/club_games.py
Y up, front towards +Z. One unit equals one point on the table display.
"""

import sys
from math import cos, pi, sin, tau
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from harbor_details import box, export, finish, loft, out, rod

gold, brass, honey = "efb65a", "a9662e", "ffe5a1"
ivory, cream = "fff1d3", "dec699"
wine, red, ink, wood = "771b31", "d92e3c", "152032", "482437"
jade, green = "15706b", "169455"


def disc(x, y, z, radius, h, color, n=32, end=None):
    rod((x, y, z), (x, y, z + h), radius, color, n, end)


def ring(r, z, width, color, n=128):
    for j in range(n):
        a, b = j * tau / n, (j + 1) * tau / n
        rod((r * sin(a), r * cos(a), z), (r * sin(b), r * cos(b), z), width, color, 6)


def rounded(name, w, h, d, radius, color):
    # The bevel modifier interpolates the corner paint over the rounded edge.
    loft(
        [
            [
                (x * w / 2, y * h / 2, z * d / 2)
                for x, y in [(-1, -1), (1, -1), (1, 1), (-1, 1)]
            ]
            for z in [-1, 1]
        ],
        color,
    )
    finish(name)
    obj = bpy.data.objects[name]
    bevel = obj.modifiers.new("Rounded edge", "BEVEL")
    bevel.width = radius
    bevel.segments = 7
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    for f in obj.data.polygons:
        f.use_smooth = True
    obj.data.set_sharp_from_angle(angle=pi / 3)
    obj.modifiers.new("Polish", "WEIGHTED_NORMAL")
    bpy.ops.object.modifier_apply(modifier="Polish")


def dice():
    rounded("Bone", 144, 144, 144, 18, ivory)
    for n in range(1, 7):
        points = [(0, 0)] if n % 2 else []
        if n > 1:
            points.extend([(-1, 1), (1, -1)])
        if n >= 4:
            points.extend([(-1, -1), (1, 1)])
        if n == 6:
            points.extend([(-1, 0), (1, 0)])
        for i, j in points:
            r = 18 if n == 1 else 11.6
            disc(i * 36, j * 36, 72.04, r + 1.7, 0.55, cream)
            disc(i * 36, j * 36, 72.6, r, 0.45, red if n in (1, 4) else ink)
        finish(f"Pip{n}")


def wheel(count):
    # Sector zero is at twelve o'clock, increasing clockwise.
    step = tau / count
    disc(0, 0, -23, 219, 21, wood, 128, 222)
    disc(0, 0, -2, 221, 6, brass, 128, 216)
    disc(0, 0, 4, 216, 4, ink, 128)
    for r in (214, 201, 170, 132, 121):
        ring(r, 8, 2, gold, 96)
    for i in range(count):
        a = i * step
        tone = (
            (green if i == 0 else red if i % 2 else ink)
            if count == 37
            else [wine, jade, ink, "305aa3"][i % 4]
        )
        for r1, r2, col in (
            [(133, 169, tone), (171, 200, tone)] if count == 37 else [(55, 200, tone)]
        ):
            sections = []
            for j in range(1 + (3 if count == 37 else 10)):
                angle = a + step * (j / (3 if count == 37 else 10) - 0.5)
                sections.append(
                    [
                        (r * sin(angle), r * cos(angle), z)
                        for r, z in [(r1, 8), (r2, 8), (r2, 10), (r1, 10)]
                    ]
                )
            loft(sections, col)
        t = a + 0.5 * step
        rod(
            (r1 * sin(t), r1 * cos(t), 11),
            (200 * sin(t), 200 * cos(t), 11),
            1.5 if count == 37 else 3,
            gold,
            8,
        )
        disc(207 * sin(a), 207 * cos(a), 9, 3 if count == 37 else 5, 2, honey, 10)
    if count == 37:
        disc(0, 0, 8, 131, 6, brass, 96, 120)
        disc(0, 0, 14, 120, 13, wood, 96, 94)
        disc(0, 0, 27, 94, 8, wine, 96, 78)
        ring(91, 29, 1.6, gold, 72)
        for j in range(12):
            a = tau * j / 12
            rod(
                (42 * sin(a), 42 * cos(a), 36),
                (72 * sin(a), 72 * cos(a), 36),
                1.4,
                brass,
                6,
            )
    else:
        ring(65, 11, 2, gold, 64)
    for z, r, s, h, c in [
        (11, 51, 44, 28, brass),
        (39, 44, 42, 6, gold),
        (45, 42, 36, 4, ink),
        (49, 25, 16, 16, gold),
        (65, 17, 21, 6, honey),
    ]:
        disc(0, 0, z, r, h, c, 48, s)
    if count == 37:
        for i in range(4):
            a = (i + 0.5) * pi / 2
            rod((0, 0, 54), (74 * sin(a), 74 * cos(a), 54), 5, gold, 12)
            disc(74 * sin(a), 74 * cos(a), 48, 9, 11, honey, 16, 7)
    finish("Roulette" if count == 37 else "Prize")
    loft([[(0, 181, z), (-18, 222, z), (18, 222, z)] for z in [26, 32]], gold)
    disc(0, 213, 33, 6, 2, wine)
    finish("Pointer" + str(count))


def machine():
    # The front opening masks the curved reel strips behind the two rails.
    box(0, 0, -110, 539, 376, 40, wood, 16)
    for side in (-1, 1):
        x = side * 240
        box(x, 0, 0, 65, 374, 230, wine, 12)
        for dx, c, w in [
            (-27, brass, 8),
            (-20, gold, 4),
            (0, red, 22),
            (20, gold, 6),
            (26, brass, 6),
        ]:
            box(x + side * dx, 0, 118, w, 354, 14, c)
        for j in range(-4, 5):
            disc(x, j * 38, 126, 8, 4, brass, 12)
            disc(x, j * 38, 130, 5.6, 3, honey, 12)
        y = side * 142
        for z, w, h, c in [
            (118, 549, 106, brass),
            (127, 542, 96, gold),
            (135, 530, 87, wine),
            (141, 482, 64, ink),
        ]:
            box(0, y, z, w, h, 10, c, 4)
        for j in range(-6, 7):
            disc(31 * j, y, 149, 5, 3, honey, 10)
        for k in (-1, 1):
            box(0, y + k * 25, 149, 465, 3, 3, gold)
        loft(
            [
                [(side * x, y, z) for x, y in [(212, -19), (212, 19), (182, 0)]]
                for z in [136, 141]
            ],
            honey,
        )
        box(side * 68, 0, 117, 12, 186, 32, brass)
        box(side * 68, 0, 134, 7, 186, 4, gold)
    disc(283, -55, 0, 27, 16, brass)
    rod((283, -55, 10), (309, 80, 12), 8, gold, 16)
    disc(309, 80, 0, 24, 25, red)
    disc(303, 87, 26, 6, 2, ivory)
    finish("Cabinet")
    rod((-66, 0, 0), (66, 0, 0), 112, ivory, 64)
    for i in [-1, 1]:
        rod((i * 56, 0, 0), (i * 62, 0, 0), 113, cream, 64)
    finish("Drum")


if __name__ == "__main__":
    dice()
    wheel(37)
    wheel(8)
    machine()
    rounded("Tile", 130, 121, 28, 12, ivory)
    export(out.parents[1] / "club" / "pieces.glb")
