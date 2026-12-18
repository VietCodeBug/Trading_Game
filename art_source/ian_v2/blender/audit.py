"""Assert IAN's bind, skin, texture and topology invariants outside Godot."""

import json
from io import BytesIO
from pathlib import Path

import numpy as np
from glb import GLB
from PIL import Image


def require(valid, reason):
    if not valid:
        raise ValueError(reason)


def inspect(mesh, original):
    d = mesh.doc
    skin = d["skins"][0]
    old = original.doc["skins"][0]
    require(
        d["nodes"] == original.doc["nodes"] and skin["joints"] == old["joints"],
        "Rest transforms, hierarchy or joint order changed",
    )
    require(
        np.array_equal(
            mesh.read(skin["inverseBindMatrices"]), original.read(old["inverseBindMatrices"])
        ),
        "Changed inverse binds",
    )
    require(len(d["materials"]) == 1 and len(d["images"]) == 3, "Incomplete PBR atlas")
    for im in d["images"]:
        with Image.open(BytesIO(mesh.view(im["bufferView"]))) as image:
            require(image.size == (2048, 2048), "Unexpected atlas size")
            image.verify()

    primitive = d["meshes"][0]["primitives"][0]
    attrs = {k: mesh.read(v) for k, v in primitive["attributes"].items()}
    require(all(np.isfinite(x).all() for x in attrs.values()), "Non-finite attribute")
    weights, joints = attrs["WEIGHTS_0"], attrs["JOINTS_0"]
    require(
        "WEIGHTS_1" not in attrs and (weights >= 0).all() and abs(weights.sum(axis=1) - 1).max() < 1e-5,
        "Weight normalization",
    )
    require(joints.max() < 52 and len(np.unique(joints[weights > 0])) == 52, "Missing joint")
    pos, uv = attrs["POSITION"], attrs["TEXCOORD_0"]
    points, ids = np.unique(pos, axis=0, return_inverse=True)
    tri = mesh.read(primitive["indices"]).reshape(-1, 3)
    require(len(tri) <= 35000 and len(np.unique(tri)) == len(pos), "LOD budget or orphaned vertices")
    welded = ids.ravel()[tri]
    edges = np.concatenate([welded[:, [i, (i + 1) % 3]] for i in range(3)])
    directed = edges[:, 0] * len(points) + edges[:, 1]
    reverse = edges[:, 1] * len(points) + edges[:, 0]
    require(
        len(np.unique(directed)) == len(edges) and np.array_equal(np.sort(directed), np.sort(reverse)),
        "Open edge, non-manifold edge or inconsistent winding",
    )
    a, b, c = pos[tri].transpose(1, 0, 2)
    cross = np.cross(b - a, c - a)
    area = np.linalg.norm(cross, axis=1)
    require(
        area.min() > 1e-10 and ((cross * attrs["NORMAL"][tri].mean(axis=1)).sum(axis=1) > 0).all(),
        "Degenerate triangle or inverted normal",
    )
    a, b, c = uv[tri].transpose(1, 0, 2)
    det = (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0]) - (c[:, 1] - a[:, 1]) * (b[:, 0] - a[:, 0])
    require((det > 0).all() and uv.min() >= 0 and uv.max() <= 1, "Folded or invalid UV")
    return {
        "triangles": len(tri),
        "vertices": len(pos),
        "unique_positions": len(points),
        "edges": len(edges) // 2,
        "minimum": pos.min(axis=0).tolist(),
        "maximum": pos.max(axis=0).tolist(),
        "pixels_per_meter_p05_p50_p95": np.percentile(2048 * np.sqrt(det / area), [5, 50, 95]).tolist(),
    }


if __name__ == "__main__":
    root = Path(__file__).resolve().parents[3]
    original = GLB(root / "3D/base_basic_pbr.glb")
    candidate = GLB(root / "game/characters/ian_v2/ian_v2.glb")
    result = inspect(candidate, original)
    d = original.doc
    skin = d["skins"][0]
    binds = original.read(skin["inverseBindMatrices"])
    nodes = d["nodes"]
    result["bones"] = [
        {
            "node": k,
            "parent": next((j for j, n in enumerate(nodes) if k in n.get("children", [])), None),
            "local_rest": nodes[k],
            "inverse_bind_column_major": binds[i].tolist(),
        }
        for i, k in enumerate(skin["joints"])
    ]
    print(json.dumps(result, indent=2))
