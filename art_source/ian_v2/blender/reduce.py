"""UV-aware reduction of IAN with a higher sampling density around the eyes and fingers."""

from ctypes import c_float, c_uint
from ctypes import c_size_t as size_t
from ctypes import c_void_p as ptr

import meshoptimizer
import numpy as np

# PyPI 0.2.30a0 omits this signature. size_t is 64-bit on the build host.
fn = meshoptimizer.simplifier.lib.meshopt_simplifyWithAttributes
fn.restype = size_t
fn.argtypes = [
    ptr,
    ptr,
    size_t,
    ptr,
    size_t,
    size_t,
    ptr,
    size_t,
    ptr,
    size_t,
    ptr,
    size_t,
    c_float,
    c_uint,
    ptr,
]


def reduce(g, target):
    primitive = g.doc["meshes"][0]["primitives"][0]
    attr = primitive["attributes"]
    raw = g.read(attr["POSITION"])
    uv = g.read(attr["TEXCOORD_0"])
    # Discard exporter-only splits in normals, but preserve texture chart boundaries.
    _, unique, remap = np.unique(
        np.column_stack([raw, uv]), axis=0, return_index=True, return_inverse=True
    )
    indices = remap.ravel()[g.read(primitive["indices"]).ravel()].astype("uint32")
    pos = raw[unique]
    x, y, z = pos.T
    n = np.zeros_like(pos)
    np.add.at(n, remap.ravel(), g.read(attr["NORMAL"]))
    n /= np.maximum(1e-8, np.linalg.norm(n, axis=1, keepdims=True))
    fingers = (abs(x) > 0.36) & (y < 0.97)
    face = (y > 1.475) & (z > 0.07) & (abs(x) < 0.14) & (y < 1.74)
    detail = np.where(fingers, 4.0, np.where(face, 7.0, 1.0)).astype("f")
    # Smooth curvature, atlas coordinates and important silhouette extrema enter the metric.
    features = np.column_stack([n * detail[:, None], uv[unique]])
    keep = np.zeros(len(pos), np.uint8)
    keep[(y == y.min()) | (y == y.max())] = 1
    # Preserve small landmarks even on nearly planar texel-painted regions.
    for mask, pitch in [(face, 0.011), (fingers, 0.013), (y > 1.75, 0.025)]:
        cells = np.floor(pos[mask] / pitch)
        samples = np.unique(cells, axis=0, return_index=True)[1]
        keep[np.flatnonzero(mask)[samples]] = 1
    dest = np.empty_like(indices)
    size = meshoptimizer.simplify_with_attributes(
        dest,
        indices,
        pos,
        features,
        np.array([0.003] * 3 + [0.125, 0.125], dtype="f"),
        vertex_lock=keep,
        target_index_count=3 * target,
        target_error=c_float(0.1),
    )
    used, tri = np.unique(dest[:size], return_inverse=True)
    take = unique[used]

    def both(key):
        return np.column_stack([g.read(attr[key + "_" + str(i)])[take] for i in (0, 1)])

    print(
        "triangles",
        size // 3,
        "vertices",
        len(take),
        "hands",
        fingers[used].sum(),
        "face",
        face[used].sum(),
    )
    return {
        "positions": raw[take],
        "uv": uv[take],
        "triangles": tri.reshape(-1, 3),
        "joints": both("JOINTS"),
        "weights": both("WEIGHTS"),
    }
