"""Weight corrections for IAN's bound A-pose in glTF meters."""

import numpy as np


def _ramp(x, lo, hi):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def _soften_joints(positions, triangles, weights):
    # Merge UV splits in weight space only. Smooth along the surface to avoid
    # transferring weights across adjacent fingertips or from a sleeve to a hip.
    x, y, _ = positions.T
    # Soften sharp weight gradients at the crotch seam and under the sleeves.
    wrist = (1 - _ramp(y, 0.935, 0.985)) * _ramp(abs(x), 0.36, 0.388)
    hips = (1 - _ramp(abs(x), 0.15, 0.22)) * _ramp(y, 0.625, 0.75) * (1 - _ramp(y, 0.91, 0.99))
    shoulder = _ramp(abs(x), 0.055, 0.12) * _ramp(y, 1.06, 1.13) * (1 - _ramp(y, 1.32, 1.405))
    blend = 0.55 * wrist + 0.70 * hips + 0.60 * shoulder
    rows = np.flatnonzero(blend > 0)
    if not len(rows):
        return
    points, indices, lookup = np.unique(positions[rows], axis=0, return_index=True, return_inverse=True)
    lookup = lookup.ravel()
    remap = np.full(len(positions), -1)
    remap[rows] = lookup
    faces = remap[triangles]
    faces = faces[(faces >= 0).all(axis=1)]
    edges = np.vstack([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]])
    u, v = np.unique(np.vstack([edges, edges[:, ::-1]]), axis=0).T
    dist = np.linalg.norm(points[u] - points[v], axis=1)
    # Smooth short edges more strongly, protecting the wider joint loops.
    conductance = 1 / (dist**2 + 0.002**2)
    totals = np.bincount(u, weights=conductance, minlength=len(points))
    factor = (conductance / totals[u]).astype(np.float32)[:, None]
    strength = blend[rows[indices]]
    strength[totals == 0] = 0
    m = weights[rows[indices]].copy()
    for _ in range(2):
        neighbors = np.zeros_like(m)
        np.add.at(neighbors, u, m[v] * factor)
        m += strength[:, None] * (neighbors - m)
    weights[rows] = m[lookup]


def refine(positions, joints, weights, names, triangles=None):
    """Return normalized JOINTS_0 and WEIGHTS_0 without changing bind order."""
    if not np.isfinite(weights).all() or np.any(weights < 0) or np.any(weights.sum(axis=1) == 0):
        raise ValueError("Invalid input skin weights")
    if np.any(joints < 0) or np.any(joints >= len(names)):
        raise ValueError("Skin joint index out of range")
    # Merge contributions to the same bone before limiting the influence count.
    m = np.zeros((len(positions), len(names)), dtype=np.float32)
    np.add.at(m, (np.arange(len(m))[:, None], joints), weights)
    if triangles is not None:
        _soften_joints(positions, triangles, m)
    for side in ("Left", "Right"):
        prefix = side + "Hand"
        wrist = names.index(prefix)
        digits = [
            names.index(prefix + finger + "1")
            for finger in ("Thumb", "Index", "Middle", "Ring", "Pinky")
        ]
        rows = np.flatnonzero(np.any(m[:, digits] > 0, axis=1))
        x, y, _ = positions[rows].T
        # The original thumb base pulls on the cuff and the back of the hand.
        # Taper its reach towards the wrist and across the palm.
        reach = (1 - _ramp(y, 0.886, 0.930)) * (1 - _ramp(abs(x), 0.429, 0.469))
        transfer = m[rows, digits[0]] * (1 - reach)
        m[rows, digits[0]] -= transfer
        m[rows, wrist] += transfer

        # Damp weaker neighboring digits below the webbing. Preserve the total
        # knuckle influence, the palm blend and the two remaining phalanges.
        idx = np.ix_(rows, digits)
        base = m[idx]
        total = base.sum(axis=1, keepdims=True)
        squares = base * base
        sharpened = squares * (total / np.maximum(squares.sum(axis=1, keepdims=True), 1e-20))
        m[idx] += (1 - _ramp(y, 0.814, 0.835))[:, None] * (sharpened - base)

    m[m < 1e-5] = 0
    order = np.argsort(-m, axis=1, kind="stable")[:, :4]
    w = np.take_along_axis(m, order, axis=1)
    sums = w.sum(axis=1, keepdims=True)
    if np.any(sums <= 0):
        raise ValueError("Unweighted vertex after skin transfer")
    order[w == 0] = 0
    return order.astype(joints.dtype), w / sums
