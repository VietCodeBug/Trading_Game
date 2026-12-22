"""blender -b -t 2 -P art_source/club_front.py
Street elevation of Second Chance. Local origin at the centre of the west wall.
"""

import sys
from math import cos, sin, tau
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from second_chance import (
    box,
    bronze,
    disk,
    export,
    fan,
    finish,
    gem,
    gold,
    ink,
    lamp,
    lathe,
    line,
    out,
    panel,
    red,
    teal,
    walnut,
    wine,
    wood,
)

stone = "e6c299"
glass = "285770"
# Fluted stepped piers and recessed glazing.
box(0, 3.14, 0.012, 7.99, 6, 0.04, teal)
for s in [-1, 1]:
    for j in range(3):
        x = s * (2.96 + j * 0.39)
        h = 6.14 - 0.24 * j
        box(x, 0.14 + h / 2, 0.125, 0.39, h, 0.32, stone)
        box(x, 0.14 + h / 2, 0.294, 0.28, h - 0.17, 0.049, walnut)
        for k in [-1, 0, 1]:
            box(x + k * 0.084, 0.14 + h / 2, 0.335, 0.045, h - 0.28, 0.057, lamp if k == 0 else bronze)
        for y in [0.38, 2.88, h + 0.068]:
            box(x, y, 0.175, 0.41, 0.135, 0.434, gold)
    x = s * 0.647
    box(x, 1.285, 0.058, 1.291, 2.29, 0.102, wood)
    panel(x, 1.3, 0.13, 1.226, 2.19, ink)
    panel(x, 1.57, 0.184, 0.957, 1.402, glass)
    panel(x, 0.546, 0.184, 0.957, 0.484, teal)
    for k in [-1, 1]:
        line((x + 0.437 * k, 1.94, 0.243), (x, 2.22, 0.243), gold, 0.014)
    for y in [0.74, 1.875, 2.18]:
        box(x, y, 0.249, 0.965, 0.029, 0.043, gold)
    line((s * 0.12, 1.018, 0.298), (s * 0.12, 1.73, 0.298), gold, 0.035)
    for y in [1.07, 1.66]:
        line((s * 0.12, y, 0.214), (s * 0.12, y, 0.31), bronze, 0.031)
    x = s * 2.02
    panel(x, 1.53, 0.075, 1.34, 2.71, walnut)
    box(x, 1.55, 0.13, 1.18, 2.47, 0.034, wine)
    fan(x, 2.15, 0.17, 0.59)
    # Framed, wordless enamel posters: dice on the left, a wheel on the right.
    panel(x, 1.28, 0.168, 0.942, 1.34, ink)
    for k in [-1, 1]:
        gem(x, 1.28 + k * 0.502, 0.227, 0.067, 0.086, gold)
    if s < 0:
        for j in [-1, 1]:
            u, v = x + j * 0.145, 1.28 + j * 0.171
            panel(u, v, 0.235, 0.33, 0.33, stone)
            for dx, dy in [(0, 0), (-1, -1), (1, 1)] + ([(-1, 1), (1, -1)] if j < 0 else []):
                disk(u + 0.089 * dx, v + 0.089 * dy, 0.287, 0.03, wine, 0.01, 10)
    else:
        disk(x, 1.28, 0.23, 0.369, gold, 0.03, 36)
        disk(x, 1.28, 0.26, 0.329, teal, 0.025, 36)
        for j in range(16):
            a = j * tau / 16
            line(
                (x + 0.11 * sin(a), 1.28 + 0.11 * cos(a), 0.302),
                (x + 0.28 * sin(a), 1.28 + 0.28 * cos(a), 0.302),
                red if j % 2 else lamp,
                0.029,
            )
        disk(x, 1.28, 0.30, 0.085, gold, 0.016)
    for y in [0.39, 0.47, 1.988]:
        box(x, y, 0.169, 0.999, 0.033, 0.099, gold)
    # Raised side walls, three bays above a continuous plinth.
    for j in range(3):
        z = -1 - j * 2
        box(s * 3.997, 3.05, z, 0.092, 5.76, 1.98, teal)
        for y in [1.69, 4.55]:
            box(s * 4.061, y, z, 0.102, 2.24, 1.58, bronze)
            box(s * 4.118, y, z, 0.028, 2.13, 1.48, ink)
            for k in [-1, 0, 1]:
                box(s * 4.14, y, z + k * 0.458, 0.025, 1.97, 0.392, glass if y > 3 else walnut)
            for k in [-1, 1]:
                box(s * 4.171, y + 0.77 * k, z, 0.067, 0.045, 1.56, gold)
    for y, h, c in [(0.33, 0.38, walnut), (3.03, 0.22, gold), (5.91, 0.19, bronze)]:
        box(s * 4.067, y, -3, 0.222, h, 6.05, c)
panel(0, 2.657, 0.137, 2.57, 0.415, ink)
finish("BoxOffice")

# Crown, radial medallion and stepped illuminated lettering frame.
for y, w, h, c in [
    (6.065, 8.31, 0.21, ink),
    (6.185, 8.37, 0.062, gold),
    (6.31, 6.06, 0.198, teal),
    (6.48, 5.28, 0.188, bronze),
]:
    box(0, y, -2.93, w, h, 6.59, c)
for j in range(-5, 6):
    h = 1.02 - 0.13 * abs(j)
    box(0.38 * j, 6.45 + h * 0.5, 0.075, 0.382, h, 0.46, teal)
    box(0.38 * j, 6.45 + h * 0.5, 0.33, 0.067, h, 0.056, gold)
for r, z, c in [(1.02, 0.39, bronze), (0.965, 0.45, lamp), (0.913, 0.51, ink)]:
    disk(0, 6.16, z, r, c, 0.062, 64)
for i in range(24):
    a = i * tau / 24
    line(
        (0.50 * sin(a), 6.16 + 0.50 * cos(a), 0.593),
        (0.838 * sin(a), 6.16 + 0.838 * cos(a), 0.593),
        gold,
        0.019,
    )
gem(0, 6.16, 0.599, 0.396, 0.548, gold)
gem(0, 6.16, 0.62, 0.324, 0.459, wine)
gem(0, 6.16, 0.64, 0.199, 0.312, lamp)
for j in range(4):
    box(
        0, 4.646, 0.136, 5.43 - j * 0.245, 1.42 + j * 0.17, 0.23 + j * 0.067, bronze if j % 2 == 0 else teal
    )
panel(0, 4.674, 0.368, 5.13, 1.29, ink)
for s in [-1, 1]:
    for j in range(4):
        box(s * 1.77, 3.44 + j * 0.108, 0.156, 1.81 - 0.18 * j, 0.045, 0.195, gold)
        box(s * 1.99, 5.62 + j * 0.103, 0.19, 1.42 - 0.13 * j, 0.036, 0.26, gold)
    gem(s * 2.12, 4.663, 0.435, 0.205, 0.422, bronze)
    gem(s * 2.12, 4.663, 0.459, 0.126, 0.281, lamp)
# Chamfered cantilever and recessed soffit.
for y, h, c, w in [
    (2.971, 0.08, bronze, 7.88),
    (3.04, 0.061, lamp, 7.91),
    (3.17, 0.211, ink, 7.93),
    (3.29, 0.04, gold, 7.98),
]:
    box(0, y, 0.925, w, h, 1.976, c, 0.355)
for j in range(-12, 13):
    disk(j * 0.287, 3.163, 1.917, 0.046, lamp, 0.048, 10)
for j in range(-4, 5):
    lathe(j * 0.809, 0.988, [(2.877, 0.117), (2.902, 0.167), (2.949, 0.167)], [lamp, gold], 16)
for s in [-1, 1]:
    for k in range(3):
        line((s * (1.26 + k * 0.52), 4.012, 0.186), (s * (1.26 + k * 0.52), 3.279, 1.518), bronze, 0.023)
finish("Crown")
export(out.with_name("club_front.glb"))
