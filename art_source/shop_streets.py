"""Blender 4.3: blender -b -t 2 --python-exit-code 1 -P art_source/shop_streets.py
Godot Y-up metres. Each independent trim assembly has one vertex-colour surface.
"""

from math import cos, sin, tau, pi
from pathlib import Path
import random
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from harbor_details import box, export, finish, lathe, loft, out, rod, rect
from shop_interiors import (
    brass,
    cold,
    copper,
    dark,
    green,
    honey,
    ink,
    ivory,
    jade,
    oak,
    red,
    saffron,
    slate,
    steel,
    warm,
    jar,
    pc_case,
    pot,
    stroke,
)
from market_walk import sprig

rng = random.Random(421)
wine, pine, cream, pearl, mist, amber = "872d23", "183d3c", "f1d6a7", "fff2d3", "96c1bc", "da7334"


def rail_arc(x, y, z, r, start, end, tint, tube, n=12):
    stroke(
        [(x + sin(a) * r, y, z + cos(a) * r) for a in [start + (end - start) * j / n for j in range(n + 1)]],
        tube,
        tint,
    )


def furniture():
    # A rounded, upholstered bentwood chair. The open front faces -Z.
    for s in (-1, 1):
        for j in (-1, 1):
            rod((s * 0.204, 0.012, j * 0.2), (s * 0.152, 0.42, j * 0.15), 0.018, dark, 8, 0.027)
            rod((s * 0.204, 0.011, j * 0.2), (s * 0.198, 0.071, j * 0.194), 0.019, brass, 8)
        stroke([(s * 0.159, 0.38, 0.123), (s * 0.206, 0.62, 0.075), (s * 0.207, 0.863, 0.086)], 0.022, oak)
    rail_arc(0, 0.211, 0, 0.174, 0, tau, oak, 0.014, 16)
    for y, r, h, c in [(0.36, 0.214, 0.064, oak), (0.416, 0.222, 0.013, brass), (0.428, 0.218, 0.034, green)]:
        lathe(0, 0, [(y, r * 0.95), (y + 0.01, r), (y + h, r * 0.98)], c, 24)
    for i in range(9):
        a = (i - 4) * 0.228
        rod(
            (sin(a) * 0.209, 0.44, cos(a) * 0.209),
            (sin(a) * 0.22, 0.85, cos(a) * 0.22 + 0.009),
            0.011,
            honey,
            7,
        )
    for y in (0.664, 0.81, 0.86):
        rail_arc(0, y, 0.011, 0.22, -1.23, 1.23, oak, 0.024)
    finish("BistroChair")

    for i in range(4):
        a = tau * i / 4 + 0.785
        rod(
            (0.196 * sin(a), 0.004, 0.196 * cos(a)),
            (0.142 * sin(a), 0.406, 0.142 * cos(a)),
            0.024,
            oak,
            8,
            0.031,
        )
    rail_arc(0, 0.157, 0, 0.177, 0, tau, brass, 0.015, 16)
    lathe(
        0,
        0,
        [(0.356, 0.16), (0.379, 0.195), (0.402, 0.202), (0.417, 0.201), (0.44, 0.188)],
        [dark, oak, brass, wine],
        20,
    )
    finish("NoodleStool")

    # Keep the mug and bowl positions set by the existing scenes.
    lathe(
        0,
        0,
        [(0.694, 0.448), (0.708, 0.477), (0.727, 0.5), (0.746, 0.523), (0.755, 0.523)],
        [dark, oak, brass, oak],
        32,
    )
    lathe(
        0,
        0,
        [(0.01, 0.23), (0.038, 0.214), (0.066, 0.147), (0.128, 0.077), (0.146, 0.07)],
        [dark, pine, pine, brass],
        18,
    )
    lathe(0.14, -0.08, [(0.786, 0.083), (0.791, 0.128), (0.798, 0.132)], ivory, 18)
    pot(-0.236, 0.786, -0.166, 0.57)
    box(-0.13, 0.793, 0.203, 0.275, 0.014, 0.155, pine, 0.01)
    box(-0.13, 0.802, 0.203, 0.253, 0.006, 0.133, cream, 0.01)
    for j in range(3):
        box(-0.14, 0.806, 0.162 + j * 0.036, 0.173 - 0.028 * j, 0.003, 0.006, oak)
    finish("CafeSetting")

    box(0, 0.688, 0, 1.245, 0.075, 0.76, dark)
    box(0, 0.712, 0, 1.308, 0.013, 0.83, brass)
    for x in (-0.55, 0.55):
        box(x, 0.06, 0, 0.102, 0.057, 0.727, dark)
    box(0.2, 0.763, 0, 0.643, 0.006, 0.498, cream)
    for i in (-1, 1):
        box(0.2, 0.767, 0.218 * i, 0.636, 0.003, 0.018, red)
        rod((0.414 + i * 0.015, 0.778, -0.166), (0.421 + i * 0.016, 0.778, 0.117), 0.008, dark, 7)
    box(-0.392, 0.79, -0.085, 0.346, 0.063, 0.314, oak)
    for k in (-1, 1):
        jar(-0.397 + 0.079 * k, 0.822, -0.142, 0.222, 0.054, red if k < 0 else green)
    lathe(-0.378, 0.005, [(0.82, 0.04), (0.955, 0.055)], ivory, 10)
    for j in range(7):
        rod(
            (-0.376, 0.927, 0.004),
            (-0.377 + 0.05 * cos(j), 1.087 + 0.009 * (j % 3), 0.01 + 0.05 * sin(j)),
            0.005,
            honey,
            5,
        )
    finish("NoodleSetting")


def pendant(x, z, c):
    rod((x, 2.56, z), (x, 3.39, z), 0.012, ink, 7)
    lathe(
        x,
        z,
        [(2.06, 0.065), (2.105, 0.112), (2.225, 0.161), (2.413, 0.163), (2.503, 0.112), (2.53, 0.061)],
        [brass, warm, warm, warm, brass],
        16,
    )
    for i in range(8):
        a = tau * i / 8
        stroke(
            [
                (x + r * cos(a), y, z + r * sin(a))
                for r, y in [(0.107, 2.095), (0.164, 2.222), (0.166, 2.41), (0.11, 2.51)]
            ],
            0.006,
            c,
        )
    lathe(x, z, [(2.527, 0.084), (2.554, 0.09), (2.59, 0.046)], c, 12)
    lathe(x, z, [(3.332, 0.057), (3.387, 0.082)], brass, 10)


def room(name, w, d, base, accent, glow):
    # Side dado, picture lights and pilasters. Furniture and passages stay independent.
    is_tech = name == "Circuit"
    rim = steel if is_tech else brass
    for side in (-1, 1):
        x = side * w
        for h, y, c in [
            (0.84, 0.48, base),
            (0.104, 0.935, accent),
            (0.019, 1.0, rim),
            (0.15, 0.082, base),
            (0.18, 3.26, base),
        ]:
            box(x - side * 0.029, y, 0, 0.065, h, 2 * d, c)
        for j in range(-7, 8):
            box(x - side * 0.071, 0.47, 0.542 * j, 0.05, 0.67, 0.057, accent)
        for z in (-d + 0.22, -1.79, 1.79, d - 0.22):
            box(x - side * 0.075, 1.646, z, 0.143, 3.28, 0.168, base)
            for y in (0.22, 1.0, 3.08):
                box(x - side * 0.09, y, z, 0.183, 0.083, 0.225, rim)
        # Picture frames and cotter pins around the original prints.
        for z in (-2.94, 0, 2.94):
            width = 3.24 if z == 0 else 1.68
            box(x - side * 0.042, 2.036, z, 0.087, 1.8, width, base)
            box(x - side * 0.086, 2.036, z, 0.025, 1.74, width - 0.068, rim)
            box(x - side * 0.102, 2.036, z, 0.019, 1.703, width - 0.1, cream if not is_tech else ink)
            box(x - side * 0.166, 3.03, z, 0.305, 0.057, width * 0.49, base)
            box(x - side * 0.247, 2.999, z, 0.097, 0.027, width * 0.47, glow)
        box(x - side * 0.16, 3.315, 0, 0.333, 0.166, d * 2, accent)
        box(x - side * 0.255, 3.221, 0, 0.048, 0.021, d * 2, glow)
        box(side * 1.2, 3.35, 0, 0.13, 0.102, d * 2, base)
        for j in range(6):
            box(side * (1.29 + j * 0.067), 3.358, 0, 0.046, 0.076, d * 2, accent)
        for z in (-1.575, 1.536):
            box(x - side * 0.18, 1.2, z, 0.249, 0.166, 0.224, accent)
            if not is_tech:
                pot(x - side * 0.184, 1.268, z, 0.62)
        # Tall frosted sidelights and transoms around the original exit.
        x = side * 2.431
        box(x, 1.54, d - 0.03, 2.696, 2.98, 0.084, base)
        box(x, 1.8, d - 0.08, 2.464, 2.18, 0.032, "547d85" if is_tech else "c4b69a")
        for k in (-1, 0, 1):
            box(x + 1.226 * k, 1.8, d - 0.117, 0.049, 2.276, 0.063, base)
        for y in (0.676, 2.45, 2.92):
            box(x, y, d - 0.111, 2.508, 0.062, 0.083, rim)
        for j in range(9):
            box(x, 2.338 - j * 0.097, d - 0.138, 2.39, 0.046, 0.07, accent)
        box(x, 0.653, d - 0.14, 2.73, 0.064, 0.235, accent)
    for y in (3.16, 3.24):
        box(0, y, -d + 0.087, w * 2, 0.035, 0.12, accent)
    for z in (-3.56, -1.8, 1.8, 3.56):
        box(0, 3.34, z, w * 2, 0.094, 0.114, base)
    # Flush welcome mat with a narrow woven border.
    box(0, 0.005, d - 0.78, 1.83, 0.01, 1.08, base)
    for y in (-0.42, 0.42):
        box(0, 0.012, d - 0.78 + y, 1.71, 0.005, 0.027, rim)
    for i in range(-7, 8):
        box(0.105 * i, 0.012, d - 0.78, 0.053, 0.005, 0.645, accent)
    if name == "Roast":
        for x in (-2.7, 2.7):
            pendant(x, 0.8, green)
    if name == "Kitchen":
        for x in (-2.8, 2.8):
            for z in (0, 2.1):
                pendant(x, z, wine)
        for x in (-3.89, 3.89):
            for j in range(10):
                box(x + (j - 4.5) * 0.134, 1.59, -d + 0.06, 0.101, 3.01, 0.101, oak if j % 2 else dark)
            for y in (0.86, 1.52, 2.2):
                box(x, y, -d + 0.2, 1.414, 0.079, 0.396, oak)
                for i in (-1, 0, 1):
                    jar(x + i * 0.404, y + 0.043, -d + 0.21, 0.314, 0.12, red if y > 2 else jade)
    if name == "Circuit":
        for i in range(-2, 3):
            for s in (-1, 1):
                box(s * 1.05, 3.276, i * 1.44, 0.07, 0.022, 0.92, cold)
        for x in (-3.077, 3.077):
            for y in (1.05, 1.96):
                box(x, y, -d + 0.21, 1.118, 0.068, 0.42, slate)
                box(x, y - 0.034, -d + 0.382, 1.125, 0.017, 0.041, cold)
                for k in (-1, 1):
                    pc_case(x + 0.26 * k, y + 0.034, -d + 0.19, cold if k < 0 else "ab7eec")
    finish(name + "Room")


def sample_pack(x, y, z, tint, i):
    h = 0.248 + 0.027 * (i % 3)
    if i % 4 == 1:
        # Heat sealed foil pouch with a folded top.
        loft(
            [
                rect(x, y, z, 0.073, 0.121),
                rect(x, y + 0.066, z, 0.096, 0.151),
                rect(x, y + h - 0.04, z, 0.058, 0.144),
                rect(x, y + h - 0.03, z, 0.011, 0.14),
                rect(x, y + h, z, 0.011, 0.14),
            ],
            [tint, tint, tint, cream],
        )
    else:
        box(x, y + 0.5 * h, z, 0.193, h, 0.284, tint, 0.012)
        box(x, y + h - 0.017, z, 0.195, 0.022, 0.283, cream)
    for s in (-1, 1):
        # Paper label with a citrus motif and two lines of print.
        u = x + 0.099 * s
        box(u, y + 0.123, z, 0.008, 0.149, 0.216, cream, 0.002)
        rod((u, y + 0.126, z + 0.05), (u + 0.009 * s, y + 0.126, z + 0.05), 0.042, tint, 9)
        box(u + s * 0.006, y + 0.145, z - 0.049, 0.006, 0.022, 0.077, green)
        box(u + s * 0.006, y + 0.114, z - 0.046, 0.006, 0.008, 0.063, dark)


def shelf():
    cols = [amber, green, red, "297493", "7c3155", saffron]
    for j in range(4):
        for i in range(8):
            t = (i // 2 + 2 * j) % len(cols)
            z = -1.016 + i * 0.413
            for side in (-1, 1):
                x = side * 0.287
                y = 0.258 + j * 0.41
                if j == 2:
                    for dz in (-0.071, 0.071):
                        jar(x, y, z + dz, 0.205, 0.069, cols[t], green)
                else:
                    sample_pack(x, y, z, cols[t], j + i // 2)
                box(0.451 * side, y - 0.023, z, 0.016, 0.073, 0.125, ivory)
                box(0.46 * side, y - 0.023, z - 0.018, 0.004, 0.022, 0.071, red)
    for side in (-1, 1):
        box(0.433 * side, 0.89, 2.136, 0.053, 1.743, 0.045, green)
    box(0, 0.94, 2.171, 0.83, 1.611, 0.035, oak)
    box(0, 0.918, 2.193, 0.778, 1.544, 0.015, brass)
    for sign in (-1, 1):
        for row in range(3):
            box(
                0,
                1.0 + sign * (0.454 + 0.064 * row),
                2.205,
                0.644 - row * 0.103,
                0.036,
                0.012,
                oak if row else green,
            )
    finish("StockAisle")

    for level in range(4):
        y = 0.298 + level * 0.44
        for index in range(10):
            z = -1.031 + index * 0.372
            color = cols[(index // 3 + level * 2) % len(cols)]
            if level in (1, 3):
                for dz in (-0.084, 0.084):
                    lathe(
                        -4.463,
                        z + dz,
                        [
                            (y, 0.052),
                            (y + 0.031, 0.059),
                            (y + 0.114, 0.068),
                            (y + 0.159, 0.071),
                            (y + 0.166, 0.079),
                            (y + 0.178, 0.079),
                        ],
                        [color, cream, color, brass, ivory],
                        10,
                    )
                    rod((-4.413, y + 0.075, z + dz), (-4.394, y + 0.075, z + dz), 0.031, color, 8)
            else:
                sample_pack(-4.49, y, z, color, index // 3 + level)
            box(-4.319, y - 0.025, z, 0.021, 0.063, 0.112, cream)
            box(-4.305, y - 0.025, z - 0.016, 0.011, 0.021, 0.057, red)
    finish("PantryWall")

    for j in range(4):
        for k in range(6):
            c = [green, red, amber, "37699a"][(j + k // 3) % 4]
            jar(0.157 * k - 0.396, 0.414 + 0.39 * j, -3.606, 0.257, 0.057, c, ivory)
    for x in (-0.549, 0.549):
        box(x, 1.132, -3.52, 0.019, 1.686, 0.025, cold)
    finish("ColdShelf")


def desk():
    pc_case(0.553, 0, -0.108, "9d6bea")
    box(0, 0.016, 0, 0.357, 0.032, 0.169, slate)
    box(0, 0.163, -0.044, 0.056, 0.26, 0.071, steel)
    box(0, 0.391, -0.062, 0.746, 0.444, 0.078, ink)
    box(0, 0.171, -0.015, 0.699, 0.014, 0.01, steel)
    box(0.306, 0.17, -0.011, 0.033, 0.007, 0.01, cold)
    box(0, 0.018, 0.282, 0.544, 0.024, 0.172, ink)
    for row in range(4):
        for i in range(13):
            box((i - 6) * 0.039, 0.036, 0.228 + row * 0.036, 0.032, 0.017, 0.026, slate if i else cold, 0.004)
    lathe(0.351, 0.303, [(0.005, 0.035), (0.018, 0.043), (0.049, 0.035)], ink, 8)
    rod((0.35, 0.048, 0.284), (0.35, 0.048, 0.318), 0.004, cold, 6)
    finish("DemoRig")


def herb_box(x, y, z, w, base):
    box(x, y + 0.112, z, w, 0.224, 0.274, base)
    box(x, y + 0.206, z, w + 0.022, 0.041, 0.3, brass)
    box(x, y + 0.236, z, w - 0.055, 0.026, 0.23, "4a3425")
    count = int(w * 4.8)
    for i in range(count):
        sprig(x + w * ((i + 0.5) / count - 0.5), y + 0.24, z, rng.uniform(0.28, 0.44), i % 3 == 1)


def cornice(w, z, y, c):
    for h, d, dy, t in [
        (0.11, 0.215, 0, c),
        (0.062, 0.225, 0.076, brass),
        (0.152, 0.15, 0.172, c),
        (0.051, 0.223, 0.267, c),
    ]:
        box(0, y + dy, z, w, h, d, t)
    for i in range(-int(w * 0.94), int(w * 0.94) + 1):
        box(i * 0.494, y - 0.105, z - 0.016, 0.103, 0.129, 0.112, c)


def paving(w, z, c):
    for i in (-1, 1):
        box(i * (w * 0.5 - 0.074), 0.009, z + 0.814, 0.094, 0.016, 1.67, c)
        box(i * (w * 0.5 - 0.16), 0.012, z + 0.814, 0.022, 0.018, 1.67, brass)
    box(0, 0.009, z + 1.621, w, 0.016, 0.076, c)
    box(0, 0.009, z + 1.545, w, 0.016, 0.027, brass)
    for i in range(-12, 13):
        a = i * (w - 0.45) / 25
        for j in range(4):
            box(
                a,
                0.006,
                z + 0.187 + j * 0.381,
                (w - 0.45) / 25 - 0.009,
                0.011,
                0.372,
                rng.choice(["b3a89b", "cdb79f", "bfae95", "c3b295"]),
                0.006,
            )


def display(x, y, z, c, w):
    box(x, y, z - 0.192, w, 0.055, 0.398, dark)
    box(x, y, z, w, 0.049, 0.029, brass)
    box(x, y - 0.043, z - 0.06, w - 0.063, 0.021, 0.06, warm)
    n = int(w * 4.5)
    for i in range(n):
        jar(
            x + w * ((i + 0.5) / n - 0.5),
            y + 0.028,
            z - 0.142,
            0.284 + 0.035 * (i % 2),
            0.082,
            c if i % 4 else copper,
            cream,
        )


def citrus(x, z):
    for j in range(3):
        y = 0.795 + j * 0.477
        x0 = x + 0.012 * (j - 1)
        box(x0, y, z, 1.537, 0.064, 0.305, honey)
        for px in (-0.721, 0.721):
            box(x0 + px, y + 0.089, z, 0.062, 0.162, 0.297, oak)
        box(x0, y + 0.074, z + 0.13, 1.542, 0.088, 0.03, oak)
        for k in range(8):
            u = x0 + 0.174 * (k - 3.5) + rng.uniform(-0.014, 0.014)
            t = y + 0.122 + rng.uniform(-0.02, 0.02)
            lathe(
                u,
                z,
                [(t - 0.079, 0.051), (t - 0.012, 0.097), (t + 0.047, 0.086), (t + 0.074, 0.044)],
                [amber, "87a431", red][j],
                8,
            )
            rod((u, t + 0.071, z), (u + 0.038, t + 0.108, z + 0.022), 0.018, green, 5, 0.005)
        box(x0, y + 0.061, z + 0.152, 0.25, 0.112, 0.025, ivory)
        box(x0, y + 0.064, z + 0.167, 0.18, 0.038, 0.008, green)


def shopfronts():
    # +Z faces the pavement. Flower boxes stay on sills, above the solid wall base.
    cornice(11.65, 4.378, 5.514, green)
    for s in (-1, 1):
        for k in (-1, 1):
            x = s * 3.41 + 0.854 * k
            citrus(x, 3.963)
            box(x, 2.44, 4.0, 1.59, 0.051, 0.299, green)
            box(x, 2.406, 4.089, 1.55, 0.018, 0.064, warm)
        herb_box(s * 4.491, 3.889, 4.428, 1.064, green)
    # Join the outdoor fast checkout to the building under a projecting rain hood.
    for x in (-0.26, 2.876):
        stroke([(x, 2.364, 4.346), (x, 2.938, 5.245), (x, 2.938, 6.463), (x, 3.353, 4.346)], 0.024, brass)
    for i in range(13):
        box(-0.272 + i * 0.262, 2.96, 5.46, 0.263, 0.054, 2.264, green if i % 2 == 0 else "216a54")
    box(1.3, 2.876, 6.58, 3.461, 0.156, 0.085, green)
    box(1.3, 2.81, 6.627, 3.48, 0.028, 0.026, brass)
    box(1.3, 2.92, 5.995, 2.462, 0.043, 0.064, warm)
    finish("MinaCanopy")

    cornice(8.364, 3.87, 4.951, dark)
    paving(8.201, 3.866, green)
    for s in (-1, 1):
        x = 2.35 * s
        herb_box(x, 0.482, 3.905, 2.07, green)
        display(x, 1.033, 3.42, jade if s < 0 else wine, 1.88)
        for i in range(2):
            x1 = s * (3.828 if i else 0.995)
            box(x1, 1.469, 3.85, 0.077, 2.872, 0.107, dark)
            for y in (0.17, 0.306, 2.153, 2.649):
                box(x1, y, 3.873, 0.166, 0.055, 0.138, brass)
        # Brass rim around the existing arch.
        stroke(
            [(x + 1.168 * cos(j * pi / 22), 1.92 + 1.168 * sin(j * pi / 22), 3.868) for j in range(23)],
            0.033,
            brass,
        )
        for i in (-1, 1):
            rod((x + i * 1.168, 0.727, 3.87), (x + i * 1.168, 1.923, 3.87), 0.033, brass, 8)
        herb_box(s * 2.43, 4.924, 3.998, 1.779, dark)
    finish("BrewCanopy")

    cornice(10.544, 4.137, 5.399, wine)
    paving(10.356, 4.12, wine)
    for x in (-4.432, -0.064, 4.837):
        box(x, 1.427, 4.128, 0.271, 2.825, 0.194, wine)
        for j in (-1, 1):
            box(x + 0.105 * j, 1.44, 4.233, 0.034, 2.738, 0.042, honey)
        for y in (0.166, 2.487):
            box(x, y, 4.149, 0.342, 0.084, 0.257, brass)
    # Walnut server and stacked ceramics, all behind the eaves.
    box(2.564, 1.037, 4.126, 4.174, 0.086, 0.478, oak)
    box(2.564, 0.976, 4.306, 4.127, 0.058, 0.048, brass)
    for n in range(7):
        x = 0.923 + n * 0.548
        box(x, 2.337, 4.243, 0.47, 0.417, 0.048, wine if n % 2 == 0 else "c24c2d")
        box(x, 2.169, 4.272, 0.421, 0.02, 0.013, cream)
        rod((x, 2.369, 4.267), (x, 2.369, 4.286), 0.103, cream, 14)
        stroke([(x - 0.061, 2.39, 4.291), (x, 2.322, 4.291), (x + 0.061, 2.39, 4.291)], 0.013, wine)
    rod((0.61, 2.594, 4.24), (4.51, 2.594, 4.24), 0.039, oak, 8)
    for i in range(5):
        jar(2.112 + i * 0.21, 1.084, 4.202, 0.257, 0.078, red if i % 2 else green, brass)
    for x in (-3.021, -1.488):
        pot(x, 0, 3.542, 1.94)
    for x in (-2.654, 2.655):
        herb_box(x, 5.386, 4.208, 2.51, wine)
    finish("RitaCanopy")

    paving(8.564, 3.868, slate)
    for s in (-1, 1):
        for i in range(8):
            box(s * (3.79 + 0.061 * i), 1.586, 3.92, 0.036, 3.016, 0.077, slate if i % 3 else steel)
        box(s * 2.462, 0.627, 3.888, 2.541, 0.07, 0.221, steel)
        box(s * 2.462, 0.565, 3.916, 2.493, 0.036, 0.063, cold)
        box(s * 2.462, 2.719, 3.381, 2.469, 0.083, 0.352, ink)
        box(s * 2.462, 2.655, 3.417, 2.434, 0.031, 0.17, cold)
        for j in range(3):
            box(s * 2.461, 0.877 + j * 0.611, 3.234, 2.32, 0.056, 0.42, slate)
            box(s * 2.461, 0.829 + j * 0.611, 3.424, 2.261, 0.012, 0.041, cold)
            if j == 0 or s == 1:
                for k in (-1, 0, 1):
                    pc_case(s * 2.461 + k * 0.69, 0.903 + j * 0.611, 3.233, cold if k else "b57cf8")
        for i in range(9):
            box(s * (0.353 + 0.45 * i), 4.746, 3.827, 0.355, 0.526, 0.109, slate)
    finish("TechCanopy")


def working_fronts():
    # Two translucent strips at eye level in each recessed rolling shutter.
    for x in (-2.8, 2.8):
        for j in range(4):
            u = x + 0.806 * (j - 1.5)
            box(u, 2.2, 4.139, 0.812, 0.682, 0.089, ink)
            box(u, 2.2, 4.191, 0.711, 0.552, 0.028, "518697")
            box(u, 2.38, 4.212, 0.697, 0.127, 0.021, "9dc8c1")
            box(u, 2.292, 4.228, 0.698, 0.042, 0.021, steel)
        for y in (0.735, 1.781, 2.636):
            box(x, y, 4.184, 3.469, 0.058, 0.088, steel)
        box(x, 3.447, 4.438, 2.367, 0.174, 0.236, ink)
        box(x, 3.416, 4.562, 2.16, 0.069, 0.045, warm)
        for k in (-1, 1):
            box(x + k * 1.671, 0.012, 5.544, 0.067, 0.018, 2.408, saffron)
        for j in range(6):
            box(x + (j - 2.5) * 0.537, 0.013, 6.702, 0.321, 0.017, 0.082, saffron)
    box(0, 2.05, 4.349, 1.201, 2.18, 0.15, slate)
    for k in (-1, 1):
        box(k * 0.533, 2.05, 4.446, 0.036, 2.143, 0.026, saffron)
    for k in range(5):
        box(0, 1.235 + 0.078 * k, 4.442, 0.841, 0.042, 0.057, ink)
    finish("LoadingApron")

    for s in (-1, 1):
        box(s * 1.706, 1.202, -0.237, 0.091, 2.34, 0.116, pine)
        for y in (0.34, 1.844, 2.18):
            box(s * 1.706, y, -0.237, 0.117, 0.056, 0.132, brass)
        stroke([(s * 1.706, 1.86, -0.237), (s * 1.706, 2.419, 0.933)], 0.03, brass)
    box(0, 2.976, 0.314, 4.493, 0.089, 1.976, pine)
    box(0, 2.985, 1.306, 4.533, 0.052, 0.079, brass)
    box(0, 2.312, 1.082, 3.681, 0.034, 0.062, warm)
    for i in range(-9, 10):
        box(0.213 * i, 3.041, 0.322, 0.026, 0.047, 1.939, green)
    finish("MailHood")

    # Two display windowsills and ribbed end panels within the market counters.
    for z, accent in [(33.4, pine), (37.7, wine)]:
        for s in (-1, 1):
            u = z + s * 1.526
            box(21.03, 0.659, u, 1.032, 1.006, 0.144, accent)
            for j in range(7):
                box(20.595 + j * 0.14, 0.654, u + s * 0.076, 0.064, 0.928, 0.061, oak)
            for y in (0.24, 1.071):
                box(21.076, y, u + s * 0.097, 0.987, 0.04, 0.056, brass)
            pot(20.942, 1.266, z + s * 1.478, 0.483)
        box(21.52, 0.657, z, 0.053, 0.736, 0.65, accent)
        for y in (0.294, 1.026):
            box(21.56, y, z, 0.037, 0.04, 0.684, brass)
        for s in (-1, 1):
            box(21.559, 0.658, z + s * 0.316, 0.037, 0.722, 0.042, brass)
        box(21.21, 2.662, z, 0.751, 0.062, 2.011, dark)
        box(21.247, 2.617, z, 0.074, 0.038, 1.984, warm)
    finish("MarketJoinery")


if __name__ == "__main__":
    furniture()
    room("Pantry", 5, 4.5, green, oak, warm)
    room("Roast", 4.5, 4.25, dark, oak, warm)
    room("Kitchen", 4.8, 4.3, wine, oak, warm)
    room("Circuit", 4.6, 4.3, ink, slate, cold)
    shelf()
    desk()
    shopfronts()
    working_fronts()
    export(out.with_name("shop_streets.glb"))
