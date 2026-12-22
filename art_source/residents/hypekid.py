"""Build HypeKid with Blender 4.3 from the project root.
blender -b -t 2 --python-exit-code 1 -P art_source/residents/hypekid.py
Sculpt in millimetres, Y up and +Z forward, in the IAN bind pose.
"""

import sys
from math import cos, sin, sqrt, tau
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art_source/ian_v2/blender"))
from glb import GLB

rig = GLB(ROOT / "game/characters/ian_v2/ian_v2.glb")
skin = rig.doc["skins"][0]
# Mesh weights reference the skin's joint array, which differs from the node array.
names = [rig.doc["nodes"][i]["name"] for i in skin["joints"]]
expected = ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"]
for side in ("Left", "Right"):
    expected.extend(side + joint for joint in ("Shoulder", "Arm", "ForeArm", "Hand"))
    expected.extend(
        f"{side}Hand{digit}{j}" for digit in ("Thumb", "Index", "Middle", "Ring", "Pinky") for j in (1, 2, 3)
    )
for side in ("Left", "Right"):
    expected.extend(side + joint for joint in ("UpLeg", "Leg", "Foot", "ToeBase"))
if names != expected:
    raise ValueError("The source skeleton changed. Check skin indices before building HypeKid.")
bind = rig.read(skin["inverseBindMatrices"]).copy()
pivots = np.linalg.inv(bind.reshape(-1, 4, 4).transpose(0, 2, 1))[:, :3, 3] * 1000
positions = []
colors = []
weights = []
faces = []
bone = 5
peach = "f1ad76"
brown = "482826"
blue = "1b515b"
rib = "123d49"
cream = "ffe3bb"
white = "fff6e8"
gold = "ffb333"
ink = "292c42"
dark = "613024"


def color(code):
    if not isinstance(code, str):
        return code
    return V(tuple(c / 255 for c in bytes.fromhex(code)))


def vertex(p, c):
    p = V(p)
    positions.append(p)
    colors.append(color(c))
    weights.append(bone(p) if callable(bone) else {bone: 1.0})
    return len(positions) - 1


def surface(rows, c, cap=True):
    prev = None
    for k, row in enumerate(rows):
        ids = [vertex(p, c(k, i, p) if callable(c) else c) for i, p in enumerate(row)]
        if prev is not None:
            for j in range(len(ids)):
                faces.append((prev[j - 1], prev[j], ids[j], ids[j - 1]))
        elif cap:
            faces.append(tuple(reversed(ids)))
        prev = ids
    if cap:
        faces.append(tuple(prev))


def curve(keys, n=3):
    pts = np.array(keys, dtype=float)
    path = []
    for i in range(len(keys) - 1):
        a, b, c, d = pts[max(0, i - 1)], pts[i], pts[i + 1], pts[min(len(keys) - 1, i + 2)]
        for t in np.arange(n) / n:
            path.append(b + 0.5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a))))
    return path + [pts[-1]]


def oval(at, r, c, n=14, h=9):
    x, y, z = at
    a, b, d = r
    surface(
        [
            [
                (x + a * cos(u) * sin(t * tau / n), y + b * sin(u), z + d * cos(u) * cos(t * tau / n))
                for t in range(n)
            ]
            for u in np.linspace(-1.546, 1.546, h)
        ],
        c,
    )


def lathe(keys, c, n=32, steps=2, warp=None):
    rows = []
    for y, x, z, w, d in curve(keys, steps):
        row = []
        for i in range(n):
            t = tau * i / n
            p = V((x + w * sin(t), y, z + d * cos(t)))
            row.append(warp(p, t) if warp else p)
        rows.append(row)
    surface(rows, c)


def sweep(keys, c, n=10, steps=3, axis=(0, 0, 1)):
    # An elliptical brush, with a guided depth axis for swept locks and creases.
    points = curve(keys, steps)
    rows = []
    for i, p in enumerate(points):
        a = V(points[max(i - 1, 0)][:3])
        b = V(points[min(len(points) - 1, i + 1)][:3])
        tangent = (b - a).normalized()
        cross = tangent.cross(V(axis))
        if cross.length < 0.001:
            cross = tangent.orthogonal()
        cross.normalize()
        along = cross.cross(tangent)
        r = max(0.1, p[3])
        depth = max(0.1, p[4]) if len(p) > 4 else r
        rows.append(
            [V(p[:3]) + cross * (r * sin(t * tau / n)) + along * (depth * cos(t * tau / n)) for t in range(n)]
        )
    surface(rows, c)


def ends(a, b, y0, y1, t):
    f = min(1, max(0, (t - y0) / (y1 - y0)))
    f = f * f * (3 - 2 * f)
    return {a: 1 - f, b: f}


def head():
    global bone
    bone = 5
    profile = [
        (1436, 0, 14, 7, 17),
        (1443, 0, 14, 46, 59),
        (1461, 0, 10, 82, 89),
        (1486, 0, 5, 103, 105),
        (1518, 0, 0, 111, 115),
        (1560, 0, -3, 117, 122),
        (1607, 0, -4, 123, 128),
        (1668, 0, -6, 133, 134),
        (1725, 0, -10, 124, 122),
        (1768, 0, -17, 95, 97),
        (1802, 0, -12, 32, 37),
        (1804, 0, -9, 6, 8),
    ]

    def blush(k, i, p):
        x, y, z = p
        warmth = max(0, 1 - ((abs(x) - 72) / 46) ** 2 - ((y - 1541) / 29) ** 2) * max(0, min(1, z / 60))
        return color(peach).lerp(color("e77959"), warmth * 0.41)

    lathe(profile, blush, 60, 4)

    def front(x, y):
        _, _, z, w, d = min(curve(profile, 18), key=lambda a: abs(a[0] - y))
        return z + d * sqrt(max(0.03, 1 - (x / w) ** 2))

    for s in (-1, 1):
        # Concha, tragus, outer helix.
        rows = []
        for w, h, z in [
            (2, 3, -23),
            (23, 30, -15),
            (32, 42, 3),
            (30, 40, 18),
            (24, 33, 24),
            (18, 26, 19),
            (12, 19, 12),
            (3, 4, 11),
        ]:
            rows.append(
                [(s * (122 + w * sin(t) + 7 * cos(t)), 1543 + h * cos(t), z) for t in np.arange(18) * tau / 18]
            )
        surface(rows, lambda i, j, p: peach if i < 5 else "cf7e55")
        oval((s * 112, 1533, 20), (10, 13, 8), peach)
        if s == 1:
            oval((135, 1518, 23), (9, 9, 8), gold)
            oval((132, 1521, 29), (2.1, 2.1, 2), white, 9, 5)
        # The lids and lash line follow the same sphere as the whites.
        eye_start = len(positions)
        eye = V((s * 51, 1595, 101))
        oval(eye + V((0, 0, -5)), (41, 40, 32), "de8f61", 26, 14)
        oval(eye, (39, 38, 30), "fff5e7", 32, 18)
        tilt = 0.17 if s < 0 else 0.29
        rows = []
        for u in np.linspace(tilt, 1.56, 10):
            rows.append(
                [
                    eye
                    + V(
                        (40 * cos(u) * sin(t), 39 * sin(u) + s * 3.8 * cos(u) * sin(t), 31.2 * cos(u) * cos(t))
                    )
                    for t in np.arange(32) * tau / 32
                ]
            )
        surface(rows, peach)
        sweep(
            [
                (
                    *(
                        eye
                        + V(
                            (
                                40 * cos(tilt) * sin(t),
                                39 * sin(tilt) + s * 3.8 * cos(tilt) * sin(t),
                                31.3 * cos(tilt) * cos(t),
                            )
                        )
                    ),
                    1.25,
                )
                for t in np.linspace(-1.4, 1.4, 10)
            ],
            "853d26",
            7,
            2,
        )
        px = s * 49
        oval((px, 1595, 129), (13.5, 14.5, 4), "38211e", 18)
        oval((px + 1, 1595, 132), (9, 10, 2), "291c1a")
        oval((px - 4, 1601, 134), (3.15, 3.15, 1.6), white, 10, 6)
        # Tuck the outer corners into the cheek without burying the pupils.
        for p in positions[eye_start:]:
            p.z -= 0.34 * (s * p.x - 51)
        brows = (
            [(14, 1645, 3), (22, 1642, 10), (51, 1646, 11), (80, 1654, 9), (93, 1649, 2)]
            if s < 0
            else [(14, 1653, 3), (22, 1658, 10), (52, 1674, 11), (74, 1676, 9), (91, 1665, 1)]
        )
        sweep([(s * x, y, front(x, y) + 4, r, r * 0.74) for x, y, r in brows], brown, 14, 4)
    oval((0, 1547, 118), (17, 13, 15), "eda06b", 20, 12)
    for s in (-1, 1):
        oval((s * 10, 1541, 126), (3, 1.8, 3), "b96043", 10, 5)
    smile = [
        (-39, 1498, 0.5),
        (-20, 1496, 1.7),
        (7, 1497, 1.8),
        (30, 1503, 1.8),
        (44, 1512, 1.9),
        (50, 1522, 1),
    ]
    sweep([(x, y, front(x, y) + 1.2, r) for x, y, r in smile], "6a3425", 9, 4)
    sweep(
        [(x, y, front(x, y) + 1.2, r) for x, y, r in [(43, 1524, 0.6), (50, 1522, 1.9), (56, 1517, 0.5)]],
        "833b26",
        8,
        3,
    )

    # Barbered sides, then individual copper waves through the crown.
    def cut(p, t):
        p.y -= max(0, 1 - (p.y - 1680) / 118) * (1 - cos(t)) * 86
        p.z += max(0, 1 - (p.y - 1508) / 182) * 20
        return p

    lathe(
        [
            (1680, 0, -10, 130, 131),
            (1700, 0, -9, 143, 142),
            (1751, 0, -9, 137, 139),
            (1792, 0, -12, 99, 105),
            (1807, 0, -10, 16, 18),
        ],
        dark,
        36,
        3,
        cut,
    )
    for s in [-1, 1]:
        sweep(
            [
                (s * 128, 1721, 37, 28, 34),
                (s * 129, 1652, 37, 17, 31),
                (s * 118, 1600, 39, 11, 19),
                (s * 112, 1546, 41, 1, 6),
            ],
            dark,
        )
    locks = [
        [(-90, 1686, -26, 37, 82), (-73, 1772, -21, 53, 121), (-13, 1816, -41, 38, 78), (37, 1821, -51, 4, 7)],
        [(48, 1704, -38, 34, 99), (87, 1753, -51, 44, 89), (122, 1778, -47, 23, 44), (145, 1816, -43, 1, 2)],
        [(-82, 1704, 46, 36, 71), (-133, 1694, 40, 34, 70), (-171, 1664, 25, 18, 43), (-173, 1640, 23, 1, 3)],
        [(48, 1741, 53, 38, 75), (111, 1713, 47, 38, 63), (150, 1716, 35, 22, 34), (177, 1757, 32, 2, 2)],
        [(99, 1718, 38, 29, 67), (142, 1682, 25, 20, 46), (153, 1641, 4, 2, 5)],
        [(-53, 1708, 96, 14, 21), (-105, 1731, 92, 28, 45), (-126, 1759, 59, 17, 28), (-111, 1799, 52, 1, 2)],
        [(-24, 1705, 92, 14, 28), (-62, 1751, 92, 41, 55), (-50, 1802, 57, 29, 54), (-19, 1840, 32, 1, 3)],
        [(-35, 1701, 118, 12, 15), (-49, 1746, 124, 26, 45), (-5, 1793, 116, 30, 49), (62, 1810, 81, 2, 5)],
        [
            (-30, 1688, 125, 1, 4),
            (-12, 1745, 119, 34, 44),
            (84, 1784, 103, 45, 65),
            (114, 1821, 78, 33, 46),
            (89, 1852, 79, 19, 29),
            (48, 1856, 78, 1, 2),
        ],
    ]
    for j, lock in enumerate(locks):

        def sheen(k, i, p, j=j):
            band = (1 + cos(tau * i / 18)) * 0.5
            return color("773119").lerp(color("bd622e"), 0.13 + (j % 3) * 0.08 + 0.61 * band)

        sweep(lock, sheen, 18, 6)


def torso(p):
    y = p.y
    if y < 1050:
        return ends(0, 1, 940, 1050, y)
    if y < 1160:
        return ends(1, 2, 1050, 1160, y)
    return ends(2, 3, 1160, 1275, y)


def jacket():
    global bone
    bone = lambda p: ends(3, 4, 1350, 1430, p.y) if p.y < 1430 else ends(4, 5, 1430, 1500, p.y)
    lathe([(1332, 0, -14, 73, 69), (1370, 0, -11, 64, 62), (1426, 0, -9, 52, 52), (1490, 0, 0, 57, 54)], peach)
    bone = torso
    lathe(
        [
            (892, 0, 0, 141, 104),
            (910, 0, 0, 158, 115),
            (963, 0, 0, 163, 119),
            (984, 0, 0, 184, 130),
            (1024, 0, -3, 181, 123),
            (1102, 0, -7, 164, 121),
            (1185, 0, -12, 172, 133),
            (1270, 0, -18, 198, 139),
            (1312, 0, -14, 198, 126),
            (1346, 0, -13, 162, 99),
            (1374, 0, -11, 96, 73),
            (1379, 0, -12, 64, 63),
        ],
        blue,
        36,
        3,
    )
    # Ribbed waistband with two woven stripes.
    lathe([(893, 0, 0, 151, 113), (899, 0, 0, 164, 119), (951, 0, 0, 166, 121), (965, 0, 0, 161, 119)], rib)
    for y in (910, 933):
        lathe([(y - 5, 0, 0, 165, 121), (y, 0, 0, 167, 123), (y + 5, 0, 0, 165, 121)], cream, 36, 1)
    # Inner shirt visible between two sides of the folded collar.
    sweep(
        [
            (0, 1270, 120, 3, 3),
            (0, 1317, 109, 35, 7),
            (0, 1357, 80, 66, 13),
            (0, 1375, 38, 72, 19),
            (0, 1374, -25, 74, 12),
        ],
        white,
        24,
        3,
    )
    lathe(
        [(1342, 0, -11, 91, 85), (1383, 0, -11, 83, 71), (1418, 0, -12, 77, 69)],
        rib,
        32,
        2,
        lambda p, t: p - V((0, 111 * max(0, cos(t)) ** 2, 0)),
    )
    for i, t in enumerate(np.linspace(-1.15, 1.15, 23)):
        oval((74 * sin(t), 1374 - 27 * cos(t), 35 + 68 * cos(t)), (5, 5, 5), gold if i % 2 else "ffc95c", 8, 6)
    for s in (-1, 1):
        edge = [
            (s * 7, 1263, 125, 8, 8),
            (s * 31, 1315, 115, 17, 12),
            (s * 75, 1382, 57, 20, 15),
            (s * 81, 1405, -8, 21, 19),
            (s * 54, 1404, -60, 21, 20),
            (0, 1404, -78, 20, 18),
        ]
        sweep(edge, rib, 12, 4, axis=(0.45 * s, 0.6, 1))
        for q in (-1, 1):
            sweep(
                [
                    (s * (8 + q * 6), 1265, 132, 2.3),
                    (s * (31 + q * 7), 1315, 126, 3.5),
                    (s * (78 + q * 7), 1383, 68, 3.5),
                    (s * 100, 1405 + q * 7, -8, 3.5),
                    (s * 67, 1404 + q * 7, -74, 3.5),
                    (0, 1404 + q * 7, -96, 3.5),
                ],
                cream,
                8,
                4,
                axis=(0.45 * s, 0.6, 1),
            )
        for off, col, r in [(0, rib, 14), (0, cream, 10), (1, "d79e5c", 1.8)]:
            sweep(
                [
                    (s * (x + off), y, z + (0 if r == 14 else (5 if r == 10 else 8)), r, r * 0.48)
                    for x, y, z in [(141, 1014, 77), (121, 1051, 85), (96, 1096, 95)]
                ],
                col,
            )
    strip = [
        (0, y, z, 14, 6)
        for y, z in [
            (895, 119),
            (948, 122),
            (983, 130),
            (1040, 117),
            (1102, 114),
            (1185, 121),
            (1264, 121),
            (1290, 120),
        ]
    ]
    sweep(strip, rib, 12, 4)
    for y, z in [(925, 124), (1009, 128), (1091, 119), (1174, 125), (1251, 127)]:
        oval((1, y, z), (12, 12, 6), "b4611a")
        oval((1, y + 2, z + 3), (10, 10, 6), gold)
    # Lightning patch cut from two layers of felt; follows the chest curvature.
    contour = [(77, 1304), (115, 1304), (88, 1272), (108, 1272), (54, 1213), (70, 1257), (49, 1257)]
    for scale, z, col in [(1.13, 1, rib), (1.0, 5, gold)]:
        rows = []
        for shrink, d in [(1, 0), (1, 4), (0.93, 6)]:
            row = []
            for a, b in contour:
                x = 80 + (a - 80) * scale * shrink
                y = 1260 + (b - 1260) * scale * shrink
                row.append((x, y, 122 + z + d - 0.002 * x * x - 0.0025 * (y - 1260) ** 2))
            rows.append(row)
        surface(rows, col)


def sleeve(s):
    global bone
    a = 7 if s == 1 else 26

    def blend(p):
        if p.y < 1190:
            return ends(a, a + 1, 1190, 1080, p.y)
        return ends(a - 1, a, 124, 219, s * p.x)

    bone = blend

    def stroke(keys, c):
        sweep([(s * x, y, z, r, r * 1.06) for x, y, z, r in keys], c, 18, 3)

    stroke(
        [
            (118, 1338, -20, 22),
            (162, 1302, -20, 77),
            (194, 1266, -23, 89),
            (241, 1196, -24, 75),
            (252, 1181, -24, 77),
            (271, 1156, -24, 71),
            (285, 1138, -20, 78),
            (300, 1114, -20, 68),
            (316, 1095, -17, 74),
            (342, 1050, -12, 70),
            (361, 1022, -7, 76),
            (375, 997, -4, 72),
            (387, 983, -3, 53),
        ],
        cream,
    )
    stroke([(375, 1001, -3, 53), (384, 989, 0, 58), (416, 939, 2, 52), (420, 931, 3, 45)], rib)
    for j in (0, 1):
        x, y, r = 391 + j * 12, 979 - j * 19, 58 - j * 2
        stroke([(x - 2, y + 3, 0, r), (x, y, 0, r + 1), (x + 3, y - 4, 0, r)], cream)
    # Palm, opposed thumb and four fingers use the existing individual finger chains.
    bone = a + 2
    sweep(
        [
            (407 * s, 959, 1, 31, 35),
            (426 * s, 922, 6, 38, 43),
            (454 * s, 876, 15, 36, 57),
            (470 * s, 840, 16, 27, 61),
            (474 * s, 823, 16, 16, 47),
        ],
        peach,
        16,
        3,
    )
    for j in range(a + 3, a + 16, 3):
        start, mid, end = [V(p) for p in pivots[j : j + 3]]
        r = 20 if j == a + 3 else (13.5 if j == a + 15 else 16)
        tip = end + (end - mid).normalized() * 18 + V((-5 * s, 0, 0))

        def finger(p, j=j, mid=mid, end=end):
            if p.y > mid.y:
                return ends(j, j + 1, mid.y + 14, mid.y, p.y)
            return ends(j + 1, j + 2, end.y + 14, end.y, p.y)

        bone = finger
        sweep(
            [
                (*(start + (start - mid) * 0.32), r * 0.77),
                (*start, r),
                (*mid, r * 0.93),
                (*end, r * 0.84),
                (*tip, r * 0.73),
                (*(tip + V((-4 * s, -7, 0))), r * 0.5),
                (*(tip + V((-7 * s, -10, 0))), 1),
            ],
            peach,
            10,
            2,
        )


def leg(s):
    global bone
    hip = 44 if s == 1 else 48

    def trousers(p):
        if p.y > 778:
            return ends(hip, 0, 778, 915, p.y)
        return ends(hip, hip + 1, 598, 427, p.y)

    bone = trousers

    def side(keys, c):
        lathe([(y, s * x, z, w, d) for y, x, z, w, d in keys], c, 22, 2)

    side(
        [
            (187, 143, -32, 63, 76),
            (213, 143, -31, 71, 82),
            (242, 142, -31, 68, 82),
            (273, 141, -29, 72, 87),
            (355, 133, -25, 74, 89),
            (409, 124, -21, 83, 94),
            (454, 118, -14, 75, 87),
            (479, 116, -12, 83, 94),
            (512, 119, -7, 76, 82),
            (561, 119, -5, 82, 91),
            (670, 103, 1, 87, 99),
            (779, 87, 3, 92, 105),
            (849, 80, 5, 91, 108),
            (915, 79, 4, 75, 90),
        ],
        ink,
    )
    side(
        [(179, 144, -31, 69, 80), (183, 144, -31, 77, 88), (218, 143, -30, 78, 91), (225, 142, -30, 72, 86)],
        "3b4057",
    )
    bone = lambda p: ends(hip + 2, hip + 3, 80, 163, p.z)

    def skate(keys, c):
        lathe(
            [(y, s * (152 + z * 0.19), z, w, d) for y, z, w, d in keys],
            c,
            28,
            2,
            lambda p, t: V((p.x + s * 0.19 * cos(t) * (139 if p.y < 66 else 83), p.y, p.z)),
        )

    skate([(7, 25, 68, 139), (9, 25, 81, 151), (24, 25, 82, 153), (27, 25, 81, 151)], rib)
    skate([(24, 25, 82, 152), (27, 25, 83, 153), (53, 25, 82, 151), (60, 22, 79, 148)], cream)
    skate(
        [
            (52, 24, 78, 148),
            (74, 25, 77, 145),
            (93, 16, 73, 127),
            (138, -18, 70, 97),
            (171, -31, 66, 86),
            (190, -32, 62, 79),
        ],
        white,
    )
    for k in [-1, 1]:
        for j in [0, 1]:
            sweep(
                [
                    (s * (152 + 0.19 * z) + k * w, y, z, 11, 3)
                    for w, y, z in [
                        (65, 68 + j * 29, -93),
                        (76, 73 + j * 30, -27),
                        (74, 58 + j * 33, 31),
                        (66, 83 + j * 27, 78),
                    ]
                ],
                blue,
                9,
                3,
                axis=(1, 0, 0),
            )
    for j in range(5):
        y = 105 + j * 13
        z = 125 - j * 16
        sweep(
            [
                (s * (152 + 0.19 * z) + dx, y - 0.006 * dx * dx, z - 0.004 * dx * dx, 5)
                for dx in (-49, -26, 14, 49)
            ],
            cream,
            8,
            2,
        )
    oval((s * 163, 168, 54), (18, 19, 6), gold)


def paint(bm, verts, normals):
    # The Godot -vcol suffix expects sRGB vertex colours.
    # Short-range occlusion, baked into vertex colours. No run-time effect.
    tree = BVHTree.FromBMesh(bm)
    directions = []
    for i in range(52):
        y = 2 * (i + 0.5) / 52 - 1
        r = sqrt(1 - y * y)
        directions.append(V((r * cos(i * 2.39996), y, r * sin(i * 2.39996))))
    painted = []
    for v, n, c in zip(verts, normals, colors):
        start = v + n * 0.45
        occluded = 0.0
        for ray in directions:
            k = n.dot(ray)
            if k <= 0:
                continue
            hit = tree.ray_cast(start, ray, 55)[3]
            if hit is not None:
                occluded += k * (1 - hit / 55)
        painted.append(np.array(c) * sqrt(max(0.36, 1.0 - 0.047 * occluded)))
    return painted


def export():
    assert len(positions) < 65535, "Use 32-bit glTF indices for larger meshes"
    mesh = bpy.data.meshes.new("HypeKid")
    mesh.from_pydata(positions, [], faces)
    mesh.update()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    bm.normal_update()
    bm.verts.index_update()
    triangles = [[v.index for v in f.verts] for f in bm.faces]
    normals = [v.normal.copy() for v in bm.verts]
    painted = paint(bm, positions, normals)
    bm.free()
    joints = np.zeros((len(positions), 4), dtype=np.uint16)
    factors = np.zeros((len(positions), 4))
    for i, influences in enumerate(weights):
        for j, (joint, value) in enumerate(influences.items()):
            if value == 0:
                continue
            joints[i, j] = joint
            factors[i, j] = value
    assert np.allclose(factors.sum(axis=1), 1.0)
    # Keep only the skeleton and hierarchy from the character library.
    d = rig.doc
    rig.bin = b""
    d["accessors"] = []
    d["bufferViews"] = []
    for key in ("textures", "images", "samplers"):
        d.pop(key, None)
    d["asset"] = {"version": "2.0", "generator": "Margin Bay / Blender"}
    mesh_node = next(node for node in d["nodes"] if node.get("mesh") == 0)
    mesh_node["name"] = "HypeKid"
    skin["inverseBindMatrices"] = rig.append(bind, "MAT4")
    attributes = {
        "POSITION": rig.append(np.array(positions) * 0.001, "VEC3", bounds=True),
        "NORMAL": rig.append(normals, "VEC3"),
        "COLOR_0": rig.append(painted, "VEC3"),
        "WEIGHTS_0": rig.append(factors, "VEC4"),
        "JOINTS_0": rig.append(joints, "VEC4", 5123),
    }
    d["materials"] = [
        {
            "name": "CopperVarsity-vcol",
            "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.76},
        }
    ]
    indices = rig.append(triangles, "SCALAR", 5123)
    for index in attributes.values():
        d["bufferViews"][d["accessors"][index]["bufferView"]]["target"] = 34962  # ARRAY_BUFFER
    d["bufferViews"][d["accessors"][indices]["bufferView"]]["target"] = 34963  # ELEMENT_ARRAY_BUFFER
    d["meshes"] = [
        {
            "name": "HypeKid",
            "primitives": [{"attributes": attributes, "material": 0, "indices": indices}],
        }
    ]
    target = ROOT / "game/characters/residents/hypekid.glb"
    target.parent.mkdir(exist_ok=True)
    rig.save(target)
    print(target, len(positions), "vertices,", len(triangles), "triangles")


if __name__ == "__main__":
    head()
    jacket()
    bone = 0
    oval((0, 859, 0), (158, 86, 105), ink, 28, 12)
    for sign in (-1, 1):
        sleeve(sign)
        leg(sign)
    export()
