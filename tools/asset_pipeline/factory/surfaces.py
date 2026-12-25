"""Material library and tileable texture synthesis (NumPy only, original work).

Image rows run bottom to top, matching Blender's pixel order and UV V axis.
"""

import numpy as np

# tile: metres covered by one texture repeat. Textured surfaces ignore face tint.
MATERIALS = {
    "siding": {"texture": "siding", "tile": 1.6, "normal": 0.8},
    "shingle": {"texture": "shingle", "tile": 1.6, "normal": 1.0},
    "stone": {"texture": "stone", "tile": 1.6, "normal": 1.0},
    "deck": {"texture": "deck", "tile": 1.2, "normal": 0.8},
    "tile": {"texture": "tile", "tile": 1.6, "normal": 0.5},
    "paint": {"tile": 1.0, "rough": 0.52, "metal": 0.0},
    "metal": {"tile": 1.0, "rough": 0.32, "metal": 0.85},
    "glass": {"tile": 1.0, "rough": 0.06, "metal": 0.0, "color": "9fc9cf", "alpha": 0.2},
    "glow": {"tile": 1.0, "rough": 0.5, "metal": 0.0, "color": "ffd9a0", "emit": 3.0},
}
SIZE = 512


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def noise(seed, su, sv, n=SIZE):
    """Periodic Gaussian noise in 0..1; su/sv are feature sizes in pixels."""
    f = np.fft.fft2(np.random.default_rng(seed).standard_normal((n, n)))
    fy, fx = np.meshgrid(np.fft.fftfreq(n), np.fft.fftfreq(n), indexing="ij")
    a = np.fft.ifft2(f * np.exp(-2 * (np.pi ** 2) * ((fx * su) ** 2 + (fy * sv) ** 2))).real
    return np.clip(0.5 + a / (a.std() * 5), 0, 1)


def _grid():
    c = (np.arange(SIZE) + 0.5) / SIZE
    return np.meshgrid(c, c)  # u, v


def _tone(seed, ids):
    return np.random.default_rng(seed).random(4096)[ids.astype(int) % 4096]


def _mix(a, b, t):
    return a + (b - a) * t[..., None]


def siding():
    u, v = _grid()
    row = np.floor(v * 8)
    f = v * 8 - row
    grain = noise(3, 60, 1.6)
    lap = np.clip(f / 0.07, 0, 1)
    height = (1 - f) * 0.75 * lap + grain * 0.05
    base = _mix(rgb("e6dcc4"), rgb("fbf3df"), 0.55 * grain + 0.45 * _tone(5, row))
    base = base * (0.72 + 0.28 * np.clip((1 - f) / 0.09, 0, 1))[..., None]
    return base, height, 0.6 + 0.12 * grain, 5.0


def shingle():
    u, v = _grid()
    rows = v * 8

    def cell(r):
        x = u * 8 + 0.5 * (r % 2)
        f = x - np.floor(x)
        return f, np.floor(x) % 8, 0.5 * np.abs(2 * f - 1) ** 2.4

    r = np.floor(rows)
    f, c, curve = cell(r)
    low = rows - r < curve
    r = np.where(low, r - 1, r)
    f, c, curve = cell(r)
    d = rows - r - curve
    n = noise(11, 3, 22)
    edge = np.clip(d / 0.09, 0, 1) * np.clip(np.minimum(f, 1 - f) / 0.035, 0, 1)
    tone = _tone(12, (r % 8) * 8 + c)
    base = _mix(rgb("1f5a63"), rgb("3f8a8c"), 0.7 * tone + 0.3 * n) * (0.5 + 0.5 * edge)[..., None]
    return base, np.clip(1 - d / 1.6, 0, 1) * edge + n * 0.05, 0.5 + 0.25 * n, 6.0


def stone():
    u, v = _grid()
    r = np.floor(v * 8)
    x = u * 4 + 0.5 * (r % 2) + 0.13 * np.sin(r * 2.4)
    f, g = x - np.floor(x), v * 8 - r
    edge = np.clip(np.minimum(np.minimum(f, 1 - f) * 2, np.minimum(g, 1 - g)) / 0.09, 0, 1)
    n, m = noise(21, 4, 4), noise(22, 26, 26)
    base = _mix(rgb("8f8878"), rgb("c9bfa8"), 0.5 * _tone(23, r * 4 + np.floor(x) % 4) + 0.3 * m + 0.2 * n)
    return _mix(np.broadcast_to(rgb("6a6459"), base.shape), base, edge), edge * 0.8 + n * 0.25, 0.82 + 0.1 * n, 5.0


def deck():
    u, v = _grid()
    r = np.floor(v * 8)
    g = v * 8 - r
    edge = np.clip(np.minimum(g, 1 - g) / 0.05, 0, 1)
    n = noise(31, 70, 1.8)
    base = _mix(rgb("9c6238"), rgb("d29a60"), 0.55 * _tone(32, r) + 0.45 * n) * (0.35 + 0.65 * edge)[..., None]
    return base, edge * 0.8 + n * 0.16, 0.62 + 0.16 * n, 4.0


def tile():
    u, v = _grid()
    x, y = u * 4, v * 4
    f, g = x % 1, y % 1
    edge = np.clip(np.minimum(np.minimum(f, 1 - f), np.minimum(g, 1 - g)) / 0.03, 0, 1)
    dark = ((np.floor(x) + np.floor(y)) % 2).astype(float)
    n = noise(41, 14, 14)
    base = _mix(rgb("efe4cb"), rgb("2f6e70"), dark) * (0.93 + 0.12 * n)[..., None]
    return _mix(np.broadcast_to(rgb("b5a88f"), base.shape), base, edge), edge * 0.5, 0.28 + 0.3 * (1 - edge) + 0.06 * n, 3.0


def maps(name):
    """Return base colour, tangent-space normal (+Y) and roughness/metal maps as HxWx3 floats."""
    base, height, rough, depth = globals()[name]()
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * depth / 2
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * depth / 2
    n = np.stack([-dx, -dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    rm = np.stack([np.ones_like(rough), rough, np.zeros_like(rough)], -1)
    return {"base": np.clip(base, 0, 1), "normal": n * 0.5 + 0.5, "roughmetal": np.clip(rm, 0, 1)}
