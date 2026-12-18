import json
import sys
from pathlib import Path

import numpy as np
from glb import GLB
from scipy.spatial import cKDTree

pal = json.loads(Path(sys.argv[1]).read_text())
names = list(next(iter(pal.values())))
labels = list(pal)
assert len(pal) == 221
transforms = np.array([[f[n] for n in names] for f in pal.values()], dtype=np.float32)


class Shape:
    def __init__(self, path):
        g = GLB(path)
        mesh = g.doc["meshes"][0]
        assert len(mesh["primitives"]) == 1
        attrs = mesh["primitives"][0]["attributes"]
        self.pos = g.read(attrs["POSITION"])
        order = np.array([names.index(g.doc["nodes"][i]["name"]) for i in g.doc["skins"][0]["joints"]])
        self.ids = order[
            np.column_stack([g.read(attrs[a]) for a in sorted(attrs) if a.startswith("JOINTS_")])
        ]
        self.weights = np.column_stack(
            [g.read(attrs[a]) for a in sorted(attrs) if a.startswith("WEIGHTS_")]
        )
        self.dominant = np.array(names)[
            self.ids[np.arange(len(self.pos)), np.argmax(self.weights, axis=1)]
        ]
        self.n = len(self.pos)
        print(path.name, self.n, self.weights.shape)

    def pose(self, inds, tr):
        pos = np.column_stack([self.pos[inds], np.ones(len(inds), np.float32)])
        return np.einsum("nkij,nj,nk->ni", tr[self.ids[inds]], pos, self.weights[inds])

    def soles(self, side):
        feet = np.where(np.isin(self.dominant, [side + "Foot", side + "ToeBase"]))[0]
        p = np.unique(
            np.column_stack([self.pos[feet], self.ids[feet], self.weights[feet]]),
            axis=0,
            return_index=True,
        )[1]
        feet = feet[p]
        print(side, "sole vertices", len(feet))
        return np.array(
            [
                np.min(self.pose(feet, tr)[:, 1])
                for label, tr in zip(labels, transforms)
                if label.split("/")[0] in ["Walk", "Sprint", "Crouch_Fwd"]
            ]
        )


a = Shape(Path("3D/base_basic_pbr.glb"))
b = Shape(Path("game/characters/ian_v2/ian_v2.glb"))
dist, match = cKDTree(a.pos).query(b.pos)
for part in ["LeftHand", "RightHand", "LeftFoot", "RightFoot"]:
    mask = np.char.startswith(b.dominant, part)
    if part.endswith("Foot"):
        mask |= np.char.startswith(b.dominant, part[:-4] + "ToeBase")
    ids = np.where(mask & (dist < 0.0001))[0]
    print(
        part,
        "match",
        len(ids),
        "of",
        np.sum(mask),
        "coverage",
        dict(zip(*np.unique(b.dominant[mask], return_counts=True))),
    )
    delta = np.array(
        [np.linalg.norm(a.pose(match[ids], tr) - b.pose(ids, tr), axis=1) for tr in transforms]
    )
    print(
        "P95,max,mm",
        np.percentile(delta, [95, 100]) * 1000,
        "worst",
        labels[np.argmax(delta) // len(ids)],
    )
    if part.endswith("Hand"):
        print("grips P95,max,mm", np.percentile(delta[-4:], [95, 100]) * 1000)
        i = ids[np.argmax(delta) % len(ids)]
        print("max ids", i, b.pos[i], names[b.ids[i, 0]])
        print("original", np.array(names)[a.ids[match[i]]], a.weights[match[i]])
        print("new", np.array(names)[b.ids[i]], b.weights[i])
        for j, pose in enumerate(labels[-4:]):
            print(pose, np.percentile(delta[-4 + j], [95, 100]) * 1000)
for side in ["Left", "Right"]:
    va = a.soles(side)
    vb = b.soles(side)
    print(side, "sole Y difference (mm), P95, max", np.percentile(abs(va - vb), [95, 100]) * 1000)
