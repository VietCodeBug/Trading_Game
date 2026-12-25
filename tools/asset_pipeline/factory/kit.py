"""Pure-Python mesh kit. No bpy import, so geometry can be tested without Blender.

Units are metres in Godot space: +Y up, +Z towards the street (the front).
Every primitive is a closed shell so normals can be recalculated reliably.
"""

from math import cos, hypot, pi, sin, sqrt, tau

EPS = 1e-6


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def add(a, b, s=1.0):
    return (a[0] + b[0] * s, a[1] + b[1] * s, a[2] + b[2] * s)


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(a):
    n = sqrt(dot(a, a)) or 1.0
    return (a[0] / n, a[1] / n, a[2] / n)


class Part:
    def __init__(self, name, pivot=(0, 0, 0)):
        self.name, self.pivot = name, pivot
        self.verts, self.faces, self.mats, self.colors = [], [], [], []

    def normal(self, face):
        """Newell normal, robust for n-gons."""
        n = [0.0, 0.0, 0.0]
        for i, idx in enumerate(face):
            a, b = self.verts[idx], self.verts[face[(i + 1) % len(face)]]
            n[0] += (a[1] - b[1]) * (a[2] + b[2])
            n[1] += (a[2] - b[2]) * (a[0] + b[0])
            n[2] += (a[0] - b[0]) * (a[1] + b[1])
        return unit(n)

    def uvs(self, face, tile):
        """World-scale planar projection: V always climbs the surface."""
        n = self.normal(face)
        if abs(n[1]) > 0.96:
            u, v = (1, 0, 0), (0, 0, -1)
        else:
            u = unit(cross((0, 1, 0), n))
            v = cross(n, u)
        return [(dot(self.verts[i], u) / tile, dot(self.verts[i], v) / tile) for i in face]


class Kit:
    def __init__(self):
        self.parts = {}
        self.part = None
        self._frames = [(0.0, (0.0, 0.0, 0.0))]

    # -- structure ---------------------------------------------------------
    def begin(self, name, pivot=(0, 0, 0)):
        self.part = self.parts.setdefault(name, Part(name, pivot))

    def at(self, x=0.0, y=0.0, z=0.0, yaw=0.0):
        """Context manager: build in a local frame turned about Y, then moved."""
        kit = self

        class Frame:
            def __enter__(self):
                kit._frames.append((yaw * pi / 180, (x, y, z)))

            def __exit__(self, *_):
                kit._frames.pop()

        return Frame()

    def _place(self, p):
        for yaw, (tx, ty, tz) in reversed(self._frames):
            c, s = cos(yaw), sin(yaw)
            p = (p[0] * c + p[2] * s + tx, p[1] + ty, -p[0] * s + p[2] * c + tz)
        return p

    def ring(self, points):
        start = len(self.part.verts)
        self.part.verts.extend(self._place(p) for p in points)
        return list(range(start, start + len(points)))

    def face(self, idx, mat, color):
        clean = [i for k, i in enumerate(idx) if i != idx[k - 1]]
        if len(clean) >= 3:
            self.part.faces.append(tuple(clean))
            self.part.mats.append(mat)
            self.part.colors.append(color)

    # -- primitives --------------------------------------------------------
    def loft(self, rings, mat, colors, closed=False):
        """Skin matching sections. A one-point section becomes a pole."""
        rows = [self.ring(r) for r in rings]
        n = max(len(r) for r in rows)
        spans = len(rows) if closed else len(rows) - 1
        if isinstance(colors, str):
            colors = [colors] * spans
        for k in range(spans):
            a, b = rows[k], rows[(k + 1) % len(rows)]
            for j in range(n):
                i = (j + 1) % n
                self.face([a[j % len(a)], a[i % len(a)], b[i % len(b)], b[j % len(b)]], mat, colors[k])
        if not closed:
            self.face(rows[0][::-1], mat, colors[0])
            self.face(rows[-1], mat, colors[-1])

    def box(self, x, y, z, w, h, d, mat="paint", color="ffffff", bevel=0.0):
        a, b, c = w / 2, h / 2, d / 2
        if bevel <= 0:
            r = [[(x + sx * a, y + sy * b, z + sz * c) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                 for sy in (-1, 1)]
            self.loft(r, mat, color)
            return
        e = min(bevel, a * 0.45, b * 0.45, c * 0.45)

        def section(yy, inset):
            p, q = a - inset, c - inset
            return [(x + u, yy, z + v) for u, v in
                    ((-p + e, -q), (p - e, -q), (p, -q + e), (p, q - e), (p - e, q), (-p + e, q), (-p, q - e), (-p, -q + e))]

        self.loft([section(y - b, e * 0.6), section(y - b + e, 0), section(y + b - e, 0), section(y + b, e * 0.6)],
                  mat, color)

    def rod(self, a, b, r, mat="paint", color="ffffff", n=8, r2=None):
        self.tube([a, b], r, mat, color, n, r2=r2)

    def tube(self, pts, r, mat="paint", color="ffffff", n=6, closed=False, r2=None):
        """Swept circle with parallel-transported frames."""
        count = len(pts)
        rings, u = [], None
        for i, p in enumerate(pts):
            before = pts[i - 1] if (i or closed) else p
            after = pts[(i + 1) % count] if (i < count - 1 or closed) else p
            t = unit(sub(after, before))
            if u is None:
                u = cross(t, (0, 1, 0) if abs(t[1]) < 0.9 else (1, 0, 0))
            u = unit(add(u, t, -dot(u, t)))
            v = cross(t, u)
            rad = r if r2 is None else r + (r2 - r) * i / (count - 1)
            rings.append([add(add(p, u, rad * cos(tau * j / n)), v, rad * sin(tau * j / n)) for j in range(n)])
        self.loft(rings, mat, color, closed)

    def lathe(self, x, z, sections, mat="paint", colors="ffffff", n=16):
        """Turned shape about a vertical axis from (y, radius) pairs."""
        self.loft([[(x, y, z)] if r < 1e-4 else
                   [(x + r * cos(tau * j / n), y, z + r * sin(tau * j / n)) for j in range(n)]
                   for y, r in sections], mat, colors)

    def disc(self, x, y, z, r, depth, mat="paint", color="ffffff", n=20):
        """Coin facing +Z."""
        self.loft([[(x + r * cos(tau * j / n), y + r * sin(tau * j / n), zz) for j in range(n)]
                   for zz in (z, z + depth)], mat, color)

    def prism(self, poly, z0, z1, mat="paint", color="ffffff"):
        """Extrude a convex XY outline along Z."""
        self.loft([[(px, py, zz) for px, py in poly] for zz in (z0, z1)], mat, color)

    def leaf(self, base, tip, width, color, sag=0.0):
        """Closed blade, eight triangles."""
        d = unit(sub(tip, base))
        side = unit(cross(d, (0, 1, 0) if abs(d[1]) < 0.95 else (1, 0, 0)))
        up = cross(side, d)
        mid = add(add(base, sub(tip, base), 0.45), (0, 1, 0), sag)
        w, t = width / 2, width * 0.09
        self.loft([[base], [add(mid, side, w), add(mid, up, t), add(mid, side, -w), add(mid, up, -t)], [tip]],
                  "paint", color)

    def ribbon(self, pts, width, z0, z1, mat="paint", color="ffffff", closed=False):
        """Extruded, mitred XY stroke. Used for raised lettering."""
        n, left, right = len(pts), [], []
        for i, p in enumerate(pts):
            a = pts[i - 1] if (i or closed) else p
            b = pts[(i + 1) % n] if (i < n - 1 or closed) else p
            dirs = [(q[0] / hypot(*q), q[1] / hypot(*q))
                    for q in ((p[0] - a[0], p[1] - a[1]), (b[0] - p[0], b[1] - p[1])) if hypot(*q) > EPS]
            tx, ty = sum(d[0] for d in dirs), sum(d[1] for d in dirs)
            m = hypot(tx, ty) or 1.0
            tx, ty = tx / m, ty / m
            k = width / 2 / max(0.5, tx * dirs[0][0] + ty * dirs[0][1])
            left.append((p[0] - ty * k, p[1] + tx * k))
            right.append((p[0] + ty * k, p[1] - tx * k))
        self.loft([[(*l, z0), (*l, z1), (*r, z1), (*r, z0)] for l, r in zip(left, right)], mat, color, closed)

    def wall(self, x0, x1, y0, y1, thick, holes, outer, inner):
        """Wall with rectangular holes. Outer face at local z=0, facing +Z.

        One welded manifold: no hidden seams between piers, sills and heads.
        """
        xs = sorted({x0, x1, *(h[0] for h in holes), *(h[1] for h in holes)})
        ys = sorted({y0, y1, *(h[2] for h in holes), *(h[3] for h in holes)})
        nx, ny = len(xs), len(ys)

        def solid(i, j):
            if not (0 <= i < nx - 1 and 0 <= j < ny - 1):
                return False
            cx, cy = (xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2
            return not any(h[0] < cx < h[1] and h[2] < cy < h[3] for h in holes)

        index = {}

        def v(i, j, k):
            if (i, j, k) not in index:
                index[i, j, k] = self.ring([(xs[i], ys[j], 0.0 if k else -thick)])[0]
            return index[i, j, k]

        for i in range(nx - 1):
            for j in range(ny - 1):
                if not solid(i, j):
                    continue
                self.face([v(i, j, 1), v(i + 1, j, 1), v(i + 1, j + 1, 1), v(i, j + 1, 1)], *outer)
                self.face([v(i, j, 0), v(i, j + 1, 0), v(i + 1, j + 1, 0), v(i + 1, j, 0)], *inner)
                for di, dj, a, b in ((-1, 0, (i, j), (i, j + 1)), (1, 0, (i + 1, j + 1), (i + 1, j)),
                                     (0, -1, (i + 1, j), (i, j)), (0, 1, (i, j + 1), (i + 1, j + 1))):
                    if not solid(i + di, j + dj):
                        self.face([v(*a, 0), v(*b, 0), v(*b, 1), v(*a, 1)], *inner)

    # -- lettering ---------------------------------------------------------
    def text(self, s, x, y, z, height, weight, depth, mat, color, track=0.24):
        """Raised capitals centred on x, baseline y. Original stroke alphabet, so no font licence."""
        total = sum(GLYPHS[c][0] for c in s) + track * (len(s) - 1)
        cx = x - total * height / 2
        for c in s:
            w, strokes = GLYPHS[c]
            for pts, closed in strokes:
                self.ribbon([(cx + px * height, y + py * height) for px, py in pts], weight, z, z + depth, mat, color, closed)
            cx += (w + track) * height


def _arc(cx, cy, rx, ry, a0, a1, n):
    return [(cx + rx * cos((a0 + (a1 - a0) * i / n) * pi / 180), cy + ry * sin((a0 + (a1 - a0) * i / n) * pi / 180))
            for i in range(n + 1)]


_O = (_arc(0.36, 0.5, 0.36, 0.5, 0, 360, 24)[:-1], True)
_BOWL = [(0, 1.0), (0.3, 1.0), *_arc(0.3, 0.75, 0.25, 0.25, 80, -80, 8), (0.3, 0.5), (0, 0.5)]
GLYPHS = {
    " ": (0.3, []),
    "&": (0.62, [([(0.62, 0), (0.12, 0.72), *_arc(0.29, 0.82, 0.17, 0.18, 180, 0, 8), (0.05, 0.36),
                   *_arc(0.24, 0.21, 0.22, 0.21, 160, 300, 8), (0.62, 0.4)], False)]),
    "A": (0.7, [([(0, 0), (0.35, 1), (0.7, 0)], False), ([(0.13, 0.33), (0.57, 0.33)], False)]),
    "B": (0.56, [([(0, 0), (0, 1), (0.28, 1), *_arc(0.28, 0.76, 0.23, 0.24, 80, -80, 8), (0.28, 0.52)], False),
                 ([(0, 0.52), (0.3, 0.52), *_arc(0.3, 0.26, 0.26, 0.26, 80, -80, 8), (0.3, 0), (0, 0)], False)]),
    "C": (0.64, [(_arc(0.36, 0.5, 0.36, 0.5, 48, 312, 18), False)]),
    "D": (0.62, [([(0, 0), (0, 1), (0.2, 1), *_arc(0.2, 0.5, 0.42, 0.5, 80, -80, 14), (0.2, 0)], True)]),
    "E": (0.5, [([(0.5, 1), (0, 1), (0, 0), (0.5, 0)], False), ([(0, 0.52), (0.42, 0.52)], False)]),
    "F": (0.5, [([(0.5, 1), (0, 1), (0, 0)], False), ([(0, 0.52), (0.42, 0.52)], False)]),
    "G": (0.68, [([*_arc(0.36, 0.5, 0.36, 0.5, 48, 335, 18), (0.68, 0.46), (0.42, 0.46)], False)]),
    "H": (0.6, [([(0, 0), (0, 1)], False), ([(0.6, 0), (0.6, 1)], False), ([(0, 0.52), (0.6, 0.52)], False)]),
    "I": (0.08, [([(0.04, 0), (0.04, 1)], False)]),
    "K": (0.58, [([(0, 0), (0, 1)], False), ([(0.56, 1), (0.03, 0.42)], False), ([(0.2, 0.6), (0.58, 0)], False)]),
    "L": (0.5, [([(0, 1), (0, 0), (0.5, 0)], False)]),
    "M": (0.76, [([(0, 0), (0, 1), (0.38, 0.35), (0.76, 1), (0.76, 0)], False)]),
    "N": (0.62, [([(0, 0), (0, 1), (0.62, 0), (0.62, 1)], False)]),
    "O": (0.72, [_O]),
    "P": (0.55, [([(0, 0), *_BOWL], False)]),
    "Q": (0.72, [_O, ([(0.42, 0.26), (0.74, -0.08)], False)]),
    "R": (0.58, [([(0, 0), *_BOWL], False), ([(0.28, 0.5), (0.58, 0)], False)]),
    "S": (0.54, [([*_arc(0.27, 0.75, 0.25, 0.25, 30, 270, 12), *_arc(0.27, 0.25, 0.27, 0.25, 80, -150, 12)], False)]),
    "T": (0.6, [([(0, 1), (0.6, 1)], False), ([(0.3, 1), (0.3, 0)], False)]),
    "U": (0.6, [([(0, 1), *_arc(0.3, 0.3, 0.3, 0.3, 180, 360, 12), (0.6, 1)], False)]),
    "V": (0.66, [([(0, 1), (0.33, 0), (0.66, 1)], False)]),
    "W": (0.96, [([(0, 1), (0.24, 0), (0.48, 0.75), (0.72, 0), (0.96, 1)], False)]),
    "Y": (0.64, [([(0, 1), (0.32, 0.46), (0.64, 1)], False), ([(0.32, 0.46), (0.32, 0)], False)]),
}
