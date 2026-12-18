"""Construct the experimental mesh. Copy original bind data without a TRS round trip."""

from pathlib import Path

import numpy as np
from glb import GLB
from reduce import reduce
from skin import refine


def clean(positions, triangles):
    # Drop collapsed triangles and coincident back-to-back pairs at UV cuts.
    _, ids = np.unique(positions, axis=0, return_inverse=True)
    welded = np.sort(ids.ravel()[triangles], axis=1)
    _, face, count = np.unique(welded, axis=0, return_inverse=True, return_counts=True)
    keep = (np.diff(welded, axis=1) > 0).all(axis=1) & (count[face.ravel()] == 1)
    used, indices = np.unique(triangles[keep], return_inverse=True)
    return used, indices.reshape(-1, 3)


def relax_uv(uv, tri, area):
    # Keep the painted charts. Project locally folded faces back to the same
    # signed orientation as the source atlas. Work in double precision.
    tex = uv.astype("d")
    minimum = np.minimum(area * 0.035, 1e-6)
    for _ in range(100):
        a, b, c = tex[tri].transpose(1, 0, 2)
        det = (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0]) - (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1])
        bad = det < minimum
        if not bad.any():
            break
        a, b, c = a[bad], b[bad], c[bad]
        grad = np.stack((b - c, c - a, a - b), axis=1)[:, :, ::-1] * [-1, 1]
        step = (minimum[bad] * 1.2 - det[bad]) / (grad * grad).sum(axis=(1, 2))
        np.add.at(tex, tri[bad], 0.7 * step[:, None, None] * grad)
    return tex.astype("f")


def sculpt(pos):
    # Millimetre-scale corrections in the source A-pose, +Z forward.
    x, h, z = (pos * 1000).T
    u = abs(x)

    def spot(cx, cy, sx, sy):
        return np.exp(-(((u - cx) / sx) ** 2) - ((h - cy) / sy) ** 2)

    front = np.clip((z - 95) / 35, 0, 1)
    # Bridge, nose tip, upper and lower lip, socket and upper eyelid rim.
    relief = (
        4 * spot(0, 1624, 13, 32)
        + 7 * spot(0, 1598, 16, 11)
        - 2 * spot(0, 1585, 15, 6)
        + 2.1 * spot(0, 1559, 26, 5)
        + 2.8 * spot(0, 1549, 24, 6)
        - 1.5 * spot(0, 1555, 28, 3)
        - 2.4 * spot(55, 1650, 55, 34)
        + 3.2 * spot(55, 1665, 39, 7)
    )
    # Lift outer brows slightly, soften the sharp jaw and retain the sleepy gaze.
    q = pos.copy()
    q[:, 2] += front * relief * 0.001
    q[:, 1] += front * (2.8 * spot(85, 1706, 24, 16) - 1.1 * spot(19, 1715, 20, 13)) * 0.001
    q[:, 0] += np.sign(x) * spot(54, 1518, 26, 25) * front * 0.002
    # Tension folds on the sleeve and trouser, away from the wrist and hem.
    elbow = h - 1125 + 0.43 * (u - 275)
    knee = h - 574 + 0.18 * (u - 141)
    q[:, 2] += (
        0.0025
        * np.tanh(z / 35)
        * (np.sin(elbow / 7) * spot(274, 1123, 58, 50) + np.sin(knee / 9) * spot(142, 567, 63, 41))
    )
    return q


def smooth_normals(pos, tri):
    # Angle-weighted across UV boundaries. Use the same normal for every split.
    points, ids = np.unique(pos, axis=0, return_inverse=True)
    ids = ids.ravel()
    weld = ids[tri]
    edge = points[weld[:, 1]] - points[weld[:, 0]]
    f = np.cross(edge, points[weld[:, 2]] - points[weld[:, 0]])
    area = np.linalg.norm(f, axis=1)
    normal = np.zeros_like(points)
    for a, b, c in (np.roll(weld, k, axis=1).T for k in range(3)):
        dot = ((points[b] - points[a]) * (points[c] - points[a])).sum(axis=1)
        np.add.at(normal, a, f * (np.arctan2(area, dot) / area)[:, None])
    normal /= np.linalg.norm(normal, axis=1, keepdims=True)
    return normal[ids], area


def relax_slivers(pos, faces):
    """Redistribute small folds at collapsed seams without opening their edges."""
    points, ids = np.unique(pos, axis=0, return_inverse=True)
    ids = ids.ravel()
    t = ids[faces]
    for _ in range(28):
        normals, area = smooth_normals(points, t)
        a, b, c = points[t].transpose(1, 0, 2)
        axis = normals[t].mean(axis=1)
        dot = (axis * np.cross(b - a, c - a)).sum(axis=1)
        bad = dot < 0.025 * area
        if not bad.any():
            break
        a, b, c = a[bad], b[bad], c[bad]
        grad = np.cross(np.stack([b - c, c - a, a - b], axis=1), axis[bad, None])
        step = (0.08 * area[bad] - dot[bad]) / np.maximum((grad * grad).sum(axis=(1, 2)), 1e-15)
        np.add.at(points, t[bad], step[:, None, None] * grad)
    q = points[ids]
    print("Max seam correction (m)", np.linalg.norm(q - pos, axis=1).max())
    return q


def build(g, data, maps, dest):
    d = g.doc
    skin = d["skins"][0]
    names = [d["nodes"][node]["name"] for node in skin["joints"]]
    use, faces = clean(data["positions"], data["triangles"])
    rest = data["positions"][use]
    joints, weights = refine(rest, data["joints"][use], data["weights"][use], names, faces)
    p = relax_slivers(sculpt(rest), faces)
    n, area = smooth_normals(p, faces)
    uv = relax_uv(data["uv"][use], faces, area)
    binds = g.read(skin["inverseBindMatrices"]).copy()
    d["accessors"], d["bufferViews"], g.bin = [], [], b""
    primitive = d["meshes"][0]["primitives"][0]
    primitive["attributes"] = {
        "POSITION": g.append(p, "VEC3", bounds=True),
        "NORMAL": g.append(n, "VEC3"),
        "TEXCOORD_0": g.append(uv, "VEC2"),
        "JOINTS_0": g.append(joints, "VEC4", 5121),
        "WEIGHTS_0": g.append(weights, "VEC4"),
    }
    primitive["indices"] = g.append(faces, "SCALAR", 5123, bounds=True)
    skin["inverseBindMatrices"] = g.append(binds, "MAT4")
    for image, name in zip(d["images"], ("normal", "diffuse", "orm"), strict=True):
        image["name"] = "ian_" + name
        image["bufferView"] = g.append_view((maps / (name + ".png")).read_bytes())
    mat = d["materials"][0]
    mat["occlusionTexture"] = {"index": 2, "strength": 0.55}
    mat["name"] = "IAN_V2"
    d["asset"]["generator"] = "Broke Trader IAN Version A"
    g.save(dest)


if __name__ == "__main__":
    import argparse
    import tempfile
    from hashlib import sha256

    import enhance
    from audit import inspect

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="New GLB path, outside game assets for review")
    args = parser.parse_args()
    if args.output.exists() or args.output.suffix != ".glb":
        parser.error("Choose a new .glb file")
    source = Path(__file__).resolve().parents[3] / "3D/base_basic_pbr.glb"
    if (
        sha256(source.read_bytes()).hexdigest()
        != "f53f19348f1d4bf9ed59c2e5a07449d040c92b9781c3c96e1451c1cedaea861f"
    ):
        raise ValueError("Recalibrate reduction and paint masks for the new source first")
    with tempfile.TemporaryDirectory() as tmp:
        maps = Path(tmp)
        enhance.build(source, maps)
        candidate = maps / "ian_v2.glb"
        original = GLB(source)
        build(original, reduce(original, 34998), maps, candidate)
        print(inspect(GLB(candidate), GLB(source)))
        with args.output.open("xb") as output:
            output.write(candidate.read_bytes())
