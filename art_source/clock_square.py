"""Blender 4.3: blender -b -t 2 -P art_source/clock_square.py
Local Y-up metres from the tower. The news cabinet's cap is local to Bay Wire.
"""

from math import sin, cos, radians, ceil
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from harbor_details import V, rod, lathe, loft, finish, export, out, box, rect, ring, face
from market_walk import sprig, rng

bronze, iron, enamel = "c1883e", "1b3538", "24695e"
sand, shell, shadow = "bc9370", "e0c29d", "825641"
wood = ["ab5930", "c58045", "ad6337", "ce884e", "a55531"]


def point(r, a, y):
    return V((r * cos(radians(a)), y, r * sin(radians(a))))


def sweep(a, b, r1, r2, y, h, color):
    steps = ceil((b - a) / 3)
    loft(
        [
            [point(r, a + (b - a) * i / steps, v) for r, v in [(r1, y), (r2, y), (r2, y + h), (r1, y + h)]]
            for i in range(steps + 1)
        ],
        color,
    )


def seat(a, b, r):
    # Five curved oak battens, open ends, bronze rail and cast brackets.
    for i, c in enumerate(wood):
        sweep(a, b, r + 0.092 * i, r + 0.092 * i + 0.081, 0.424, 0.051, c)
    for i in range(3):
        sweep(a, b, r + 0.416 + i * 0.019, r + 0.455 + i * 0.019, 0.57 + i * 0.105, 0.087, wood[3 - i])
    for theta in (a + 1, (a + b) / 2, b - 1):
        for start, end, w, c in [
            ((0.12, 0.04), (0.12, 0.41), 0.038, iron),
            ((0.02, 0.412), (0.49, 0.412), 0.028, iron),
            ((0.12, 0.20), (0.4, 0.408), 0.021, iron),
            ((0.42, 0.39), (0.53, 0.89), 0.03, iron),
            ((0.06, 0.47), (0.09, 0.664), 0.022, iron),
            ((0.09, 0.664), (0.46, 0.664), 0.023, bronze),
        ]:
            rod(point(r + start[0], theta, start[1]), point(r + end[0], theta, end[1]), w, c, 8)
        x, _, z = point(r + 0.12, theta, 0)
        lathe(x, z, [(0.01, 0.083), (0.08, 0.083), (0.116, 0.05)], iron, 8)


def bed(a, b, r, seats):
    # Recessed plinth, stem wall and jointed coping, clipped to the seat backs.
    for near, far, y, h, c in [
        (0.51, 1.29, 0.002, 0.097, shadow),
        (0.48, 1.32, 0.099, 0.333, sand),
        (0.463, 1.337, 0.404, 0.044, shadow),
        (0.455, 1.345, 0.441, 0.029, bronze),
        (0.51, 1.29, 0.47, 0.019, "463329"),
    ]:
        sweep(a, b, r + near, r + far, y, h, c)
    count = ceil(radians(b - a) * r / 0.57)
    for i in range(count):
        t = a + (b - a) * i / count
        for u in (0.44, 1.19):
            sweep(
                t,
                t + (b - a) / count - 0.065,
                r + u,
                r + u + 0.17,
                0.47,
                0.08,
                rng.choice([shell, "e4c699", "d4b28e"]),
            )
    for t in (a, b - 0.98):
        sweep(t, t + 0.98, r + 0.61, r + 1.19, 0.47, 0.08, shell)
    for start, end in seats:
        seat(start, end, r)
    for j in range(count * 2):
        t = a + 1 + (b - a - 2) * (j + 0.5) / (count * 2)
        for k in range(2):
            x, _, z = point(r + 0.71 + k * 0.36 + rng.uniform(-0.07, 0.07), t + rng.uniform(-0.48, 0.48), 0)
            sprig(x, 0.482, z, rng.uniform(0.31, 0.62), (j // 3 + k) % 3 == 0)


def tree():
    """Open fork, asymmetric crown and small sprays of flame-coloured flowers."""
    base = V((0, 0, 0))
    fork = V((0.13, 1.65, 0.07))
    rod(base, fork, 0.143, "604033", 9, 0.089)
    for i in range(8):
        angle = i * 137.5
        tip = point(1.16 if i else 0.09, angle, rng.uniform(2.52, 3.15) if i else 3.54)
        elbow = fork.lerp(tip, 0.53) + V((0, 0.15, 0.04))
        rod(fork, elbow, 0.073, "614432", 8, 0.045)
        rod(elbow, tip, 0.048, "684637", 7, 0.017)
        for j in range(7):
            p = tip + point(0.54 if j else 0, j * 137.5, rng.uniform(-0.32, 0.3))
            if j % 2:
                rod(elbow, p, 0.026, "684637", 6, 0.01)
            lathe(
                p.x,
                p.z,
                [(p.y - 0.29, 0.105), (p.y, 0.406), (p.y + 0.24, 0.197)],
                rng.choice(["365a2e", "436633", "3c692e"]),
                7,
            )
            for k in range(36):
                a = k * 137.5
                h = rng.uniform(-0.33, 0.36)
                center = p + point(0.43 - abs(h) * 0.42, a, h)
                u = point(0.157, a, rng.uniform(-0.09, 0.05))
                v = point(0.102, a + 90, 0)
                shade = rng.choice(["4e8132", "7f9e3a", "609546", "276543", "436f33", "497e41"])
                if j in (2, 4) and h > 0.167:
                    shade = rng.choice(["e97043", "e13a29", "f79945"])
                idx = ring(
                    [center - u, center - v, center + u, center + v, center + V((0, 0.068, 0)), center]
                )
                for n in range(4):
                    face([idx[n], idx[(n + 1) % 4], idx[4]], shade)
                    face([idx[(n + 1) % 4], idx[n], idx[5]], shade)
    finish("FlameTree")


def paper_roof():
    # Match the narrow board without changing its reading face or reach.
    for s in (-1, 1):
        box(0, 1.135, 1.16 * s, 0.275, 2.27, 0.105, iron)
        box(0, 1.937, 1.16 * s, 0.284, 0.069, 0.117, bronze)
        for x in (-0.342, 0.342):
            rod((0, 1.98, s * 1.16), (x, 2.235, s * 1.16), 0.027, bronze, 8)
    for i in range(13):
        box(0.13, 1.08, (i - 6) * 0.17, 0.026, 2.08, 0.16, enamel, 0.006)
    loft(
        [
            rect(0, 2.156, 0, 0.414, 1.341),
            rect(0, 2.218, 0, 0.421, 1.35),
            rect(0, 2.24, 0, 0.443, 1.362),
            rect(0, 2.453, 0, 0.085, 1.048),
        ],
        [iron, bronze, enamel],
    )
    for i in range(-6, 7):
        for side in (-1, 1):
            rod((side * 0.443, 2.249, i * 0.198), (side * 0.08, 2.46, i * 0.152), 0.011, "519181", 6)
    box(0, 2.477, 0, 0.145, 0.067, 2.13, bronze)
    # Slim trough attached to the timber back panel.
    for h, width, color in [(0.20, 0.28, iron), (0.37, 0.31, bronze), (0.41, 0.30, enamel)]:
        box(0.26, h, 0, width, 0.38 if h < 0.3 else 0.04, 2.35, color)
    for j in range(10):
        sprig(0.28, 0.427, (j - 4.5) * 0.226, rng.uniform(0.32, 0.62), j % 3 == 0)
    finish("WireCanopy")


def lantern():
    """A fluted foot and enamel hood. A separate Godot material lights the frosted glass."""
    lathe(
        0,
        0,
        [
            (0, 0.14),
            (0.1, 0.14),
            (0.13, 0.105),
            (0.32, 0.087),
            (0.35, 0.097),
            (0.39, 0.059),
            (1.49, 0.043),
            (1.52, 0.076),
            (1.59, 0.073),
            (1.65, 0.156),
            (1.70, 0.156),
        ],
        [iron, bronze, iron, bronze, iron, iron, bronze, iron, enamel, bronze],
        12,
    )
    lathe(
        0,
        0,
        [(2.09, 0.219), (2.124, 0.222), (2.14, 0.24), (2.251, 0.091), (2.27, 0.063), (2.37, 0.018)],
        [bronze, iron, enamel, bronze, bronze],
        12,
    )
    for i in range(6):
        rod(point(0.145, 60 * i, 1.69), point(0.188, 60 * i, 2.10), 0.013, iron, 6)
    finish("GardenLamp")


if __name__ == "__main__":
    bed(-140, -124, 4.58, [])
    bed(128, 157, 4.98, [(131, 154)])
    bed(-27, 22, 6.36, [(-22, -5), (1, 18)])
    finish("ClockGardens")
    tree()
    paper_roof()
    lantern()
    export(out.with_name("clock_square.glb"))
