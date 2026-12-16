"""Paint IAN's existing UV atlas in rest space. Run with CPython, NumPy, SciPy and Pillow."""

from argparse import ArgumentParser
from hashlib import sha256
from io import BytesIO
from itertools import pairwise
from pathlib import Path

import numpy as np
from glb import GLB
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter


def rest_map(g, size):
    """Interpolate positions at covered texel centers. Do not bridge unrelated UV charts."""
    mesh = g.doc["meshes"][0]["primitives"][0]
    attrs = mesh["attributes"]
    pos = g.read(attrs["POSITION"]) * 1000
    uv = g.read(attrs["TEXCOORD_0"]) * size - 0.5
    tris = g.read(mesh["indices"]).reshape(-1, 3)
    out = np.full((size, size, 3), np.nan, np.float32)
    for tri in np.array_split(tris, len(tris) // 20000 + 1):
        points = uv[tri]
        a, b, c = points.transpose(1, 0, 2)
        ab, ac = b - a, c - a
        det = ab[:, 0] * ac[:, 1] - ab[:, 1] * ac[:, 0]
        lo = np.ceil(points.min(1)).astype(int)
        hi = np.floor(points.max(1)).astype(int)
        sizes = hi - lo + 1
        n = sizes.prod(1)
        n[abs(det) < 1e-7] = 0
        ids = np.repeat(np.arange(len(n)), n)
        idx = np.arange(len(ids)) - np.repeat(np.cumsum(n) - n, n)
        u = lo[ids, 0] + idx % sizes[ids, 0]
        v = lo[ids, 1] + idx // sizes[ids, 0]
        x = u - a[ids, 0]
        y = v - a[ids, 1]
        w1 = (x * ac[ids, 1] - y * ac[ids, 0]) / det[ids]
        w2 = (ab[ids, 0] * y - ab[ids, 1] * x) / det[ids]
        w0 = 1 - w1 - w2
        keep = (w0 >= 0) & (w1 >= 0) & (w2 >= 0)
        weights = np.stack([w0[keep], w1[keep], w2[keep]], axis=1)
        out[v[keep], u[keep]] = np.einsum("ij,ijk->ik", weights, pos[tri[ids[keep]]])
    return out


def ramp(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(base, color, mask):
    base += (np.asarray(color, dtype=np.float32) - base) * mask[..., None]


def paint_face(rgb, rough, xyz):
    """Rebuild missing mouth pigment over the sculpted lip line and retain tired eyes."""
    x, y, z = xyz.T
    u = abs(x)
    front = ramp(70, 120, z)
    # Remove brown smears and the long stray line at the jaw. Retain chin stubble.
    cheeks = ramp(53, 69, u) * ramp(1510, 1527, y) * ramp(1605, 1577, y)
    mix(rgb, [226, 160, 105], cheeks * ramp(48, 84, z) * 0.93)
    # Even out narrow tan flecks in the front hair above the brows.
    sideburn = ramp(100, 117, u) * ramp(139, 124, u) * ramp(1600, 1650, y)
    mix(
        rgb,
        [42, 34, 29],
        sideburn * ramp(60, 102, z) * ramp(32, 72, rgb[:, 0]) * ramp(157, 99, rgb[:, 0]) * 0.80,
    )
    mouth = y - (1557 - 2 * (u / 34) ** 2)
    mix(rgb, [235, 168, 110], ramp(12, 4, abs(mouth)) * ramp(48, 36, u) * front)
    mix(rgb, [182, 92, 60], np.exp(-(((mouth + 1) / 5) ** 2)) * ramp(36, 24, u) * front * 0.52)
    lip = np.hypot(mouth * 0.88, np.maximum(u - 30, 0))
    mix(rgb, [63, 33, 25], ramp(2.25, 0.62, lip) * front)
    # Warm up cheekbones. A slightly muted sclera keeps the sleepy eye shape.
    flush = np.exp(-(((u - 81) / 33) ** 2) - ((y - 1587) / 18) ** 2)
    mix(rgb, [218, 126, 94], flush * front * 0.32)
    lid = 1663.2 - 0.0015 * (u - 41) ** 2
    eyelid = y - lid
    span = ramp(9, 19, u) * ramp(101, 87, u) * ramp(100, 128, z)
    white = ramp(130, 224, rgb[:, 2]) * ramp(1580, 1610, y) * ramp(1669, 1663, y)
    depth = np.exp(-abs(eyelid) / 7) * 0.16 + 0.08 * ((u - 52) / 50) ** 2
    mix(rgb, np.array([249, 244, 233]) * (1 - depth[:, None]), white * front)
    # Black pupils with warm bounced light and one small catchlight. No eye enlargement.
    dx = x - np.sign(x) * 51.6
    dy = y - 1650
    radius = np.hypot(dx, dy)
    pupil = ramp(12.7, 10.5, radius) * front
    mix(rgb, [26, 22, 21], pupil)
    mix(rgb, [68, 51, 42], pupil * ramp(-1, -11, dy) * ramp(12, 8, radius))
    mix(rgb, [248, 238, 216], ramp(2.55, 0.7, np.hypot(dx + 4, dy - 6)) * front * 0.86)
    mix(rgb, [88, 47, 32], ramp(2.4, 0.5, abs(eyelid)) * span * 0.85)
    mix(rgb, [151, 83, 61], np.exp(-(((eyelid - 5) / 4) ** 2)) * span * 0.23)
    rough += (0.45 - rough) * np.maximum(white * front, pupil)


def paint_hands(rgb, rough, xyz):
    x, y, z = xyz.T
    x = abs(x)
    skin = ramp(121, 205, rgb[:, 0])
    # Knuckle creases are local to the original four finger chains.
    for depth, top, mid, end in [
        (62, 838, 800, 766),
        (30, 834, 793, 755),
        (-5, 834, 795, 759),
        (-40, 845, 807, 776),
    ]:
        seg = np.exp(-(((z - depth) / 15) ** 2)) * ramp(436, 466, x) * skin
        for joint in (top, mid, end):
            mix(rgb, [202, 116, 80], seg * np.exp(-(((y - joint) / 10) ** 2)) * 0.29)
            mix(rgb, [165, 97, 65], seg * np.exp(-(((y - joint) / 2) ** 2)) * 0.13)
    thumb = ramp(66, 76, z) * ramp(447, 431, x) * skin
    mix(rgb, [196, 116, 85], np.exp(-(((y - 817) / 3) ** 2)) * thumb * 0.4)
    nail = ((abs(x - 411) / 8) ** 3 + (abs(y - 800) / 9) ** 3) ** (1 / 3)
    mix(rgb, [184, 115, 80], ramp(1.45, 0.98, nail) * thumb * 0.48)
    polish = ramp(1.11, 0.77, nail) * thumb
    mix(rgb, [250, 189, 145], polish)
    rough -= 0.16 * polish


def build(source, out):
    g = GLB(source)
    if (
        sha256(g.view(9)).hexdigest()
        != "9c5d15d8c4c6054d3c26146a5e8322b043fbc18b6fd47f469edf2903e0ee352e"
    ):
        raise ValueError("This paint pass is calibrated to IAN 3D/base_basic_pbr.glb")
    normal, rgb, orm = [np.array(Image.open(BytesIO(g.view(i))), dtype="f") for i in (8, 9, 10)]
    xyz = rest_map(g, 2048)
    valid = np.isfinite(xyz[..., 0])
    # Extend island edges for bilinear filtering and mipmaps.
    near = tuple(distance_transform_edt(~valid, return_distances=False, return_indices=True))
    x, y, z = xyz[near].transpose(2, 0, 1)
    r, _green, blue = rgb.transpose(2, 0, 1)
    top = ramp(7, 27, blue - r)
    trousers = ramp(160, 200, y) * ramp(910, 855, y) * ramp(267, 230, abs(x))
    shoe = ramp(185, 125, y)
    skin = ramp(138, 206, r) * ramp(61, 99, r - blue) * ramp(608, 745, y)
    hair = ramp(1445, 1550, y) * ramp(91, 51, r)
    fabric = np.maximum(top, trousers)
    # Muted slate cotton, slightly faded at the elbows, knee creases and waistband.
    rgb += top[..., None] * np.array([9, 7, 3])
    wear = top * (
        np.exp(-(((y - 1120) / 60) ** 2)) * ramp(179, 230, abs(x))
        + 0.6 * np.exp(-(((y - 923) / 35) ** 2))
    )
    wear += trousers * np.exp(-(((y - 519) / 85) ** 2)) * ramp(12, 70, z)
    mix(rgb, [164, 150, 134], wear * 0.075)
    rgb += hair[..., None] * np.array([6, 6, 7])
    rgb += skin[..., None] * np.array([0, -3, 2])
    # Cloth texture follows the garment in rest space, independent of chart orientation.
    yarn = (np.sin(1.62 * x + 1.32 * z + 0.48 * y) * np.sin(1.68 * y - 0.43 * x + 0.27 * z)) * fabric
    rgb += 3.0 * yarn[..., None]
    # A recessed line along the cream outsole and woven grooves in the pale laces.
    sole = ramp(124, 185, r) * np.exp(-(((y - 35) / 1.8) ** 2))
    laces = shoe * ramp(162, 218, r) * ramp(79, 100, y) * ramp(49, 86, z)
    braid = laces * np.cos(1.73 * abs(x) + 1.49 * z)
    rgb += 5 * braid[..., None]
    mix(rgb, [109, 83, 61], sole * 0.37)
    # Bring back folds already present in the base color. Keep white laces clean.
    luminance = rgb.mean(2)
    valley = np.clip((gaussian_filter(luminance, 5) - luminance) / 50, 0, 1)
    rgb -= valley[..., None] * (fabric + shoe)[..., None] * 6
    rough = 0.49 + 0.37 * (orm[..., 1] / 255)
    rough += (0.88 - rough) * top + (0.84 - rough) * trousers + (0.74 - rough) * skin
    rough += (0.71 - rough) * hair + (0.76 - rough) * shoe * 0.4 + 0.03 * yarn
    for paint, mask in ((paint_face, (y > 1490) & (z > 48)), (paint_hands, (abs(x) > 365) & (y < 940))):
        color, finish = rgb[mask], rough[mask]
        paint(color, finish, xyz[near][mask])
        rgb[mask], rough[mask] = color, finish
    # Raised topstitch tracing the actual pocket and the repair patch, in UV pixels.
    height = yarn * 0.018 + braid * 0.032 - sole * 0.18
    for path, thread in [
        ([(1395, 447), (1478, 449), (1466, 554), (1411, 545), (1394, 538), (1395, 447)], [110, 91, 72]),
        (
            [
                (518, 1498),
                (518, 1519),
                (512, 1548),
                (502, 1577),
                (497, 1599),
                (545, 1654),
                (601, 1695),
                (622, 1689),
                (650, 1678),
                (680, 1671),
                (700, 1667),
            ],
            [111, 122, 143],
        ),
    ]:
        for p, q in pairwise(path):
            x0, y0 = p
            dx, dy = q[0] - x0, q[1] - y0
            length = np.hypot(dx, dy)
            area = np.s_[min(y0, q[1]) - 3 : max(y0, q[1]) + 4, min(x0, q[0]) - 3 : max(x0, q[0]) + 4]
            sy, sx = np.mgrid[area]
            along = ((sx - x0) * dx + (sy - y0) * dy) / length
            cross = ((sx - x0) * dy - (sy - y0) * dx) / length
            stitch = ramp(1.65, 0.45, abs(cross)) * ramp(0.8, 0.1, np.cos(0.62 * along))
            stitch *= (along > 0) & (along < length)
            mix(rgb[area], thread, stitch * 0.68)
            height[area] += stitch * 0.19
    # Screen-space +V runs downward. Positive tangent Y points up for OpenGL.
    dv, du = np.gradient(height)
    normal = normal / 127.5 - 1
    normal[..., 0] -= du
    normal[..., 1] += dv
    normal[..., 2] = np.maximum(normal[..., 2], 0.005)
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    normal = (normal + 1) * 127.5
    orm[..., 0] = 255 - 44 * valley
    orm[..., 1] = rough * 255
    # Only retain intentional metal on the watch.
    orm[..., 2] *= ramp(32, 151, orm[..., 2])
    out.mkdir(parents=True, exist_ok=True)
    for name, arr in [("diffuse", rgb), ("normal", normal), ("orm", orm)]:
        if not np.isfinite(arr).all():
            raise ValueError(f"Invalid channels in {name}")
        Image.fromarray(np.rint(np.clip(arr, 0, 255)).astype("uint8")[near]).save(out / (name + ".png"))


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    build(args.source, args.output)
