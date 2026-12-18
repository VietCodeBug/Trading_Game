"""Blender joint sweep for IAN. Supply a bound GLB and destination CSV after --."""

import csv
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector


def angles(side):
    # Axes in Blender space. The rest mesh faces -Y.
    sign = 1 if side == "Left" else -1
    outward = (0, -sign, 0)
    inward = (0, sign, 0)
    yield "Shoulder", outward, (10, 20)
    yield "Arm", outward, (35, 65)
    yield "ForeArm", (-1, 0, 0), (45, 90)
    yield "Hand", inward, (20, 40)
    yield "UpLeg", (-1, 0, 0), (45, 85)
    yield "Leg", (1, 0, 0), (45, 90)
    for finger in ("Thumb", "Index", "Middle", "Ring", "Pinky"):
        for segment in (1, 2, 3):
            if finger == "Thumb":
                yield "HandThumb" + str(segment), (0.5, sign, 0), (15, 35)
            else:
                yield f"Hand{finger}{segment}", inward, (25, 55)


def vertices(obj):
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    points = np.empty((len(evaluated.data.vertices), 3), dtype=np.float32)
    evaluated.data.vertices.foreach_get("co", points.ravel())
    if not np.isfinite(points).all():
        raise ValueError("Nonfinite deformed positions")
    return points


def sweep(armature, mesh):
    for bone in armature.pose.bones:
        bone.matrix_basis.identity()
    bpy.context.view_layer.update()
    rest = vertices(mesh)
    edges = np.empty((len(mesh.data.edges), 2), dtype=np.int32)
    mesh.data.edges.foreach_get("vertices", edges.ravel())

    def lengths(points):
        return np.linalg.norm(points[edges[:, 0]] - points[edges[:, 1]], axis=1)

    # Exclude sub-0.1 mm edges from length ratios to avoid numerical noise.
    edges = edges[lengths(rest) > 1e-4]
    initial = lengths(rest)
    for side in ("Left", "Right"):
        for name, axis, samples in angles(side):
            bone = armature.pose.bones[side + name]
            basis = bone.bone.matrix_local.to_quaternion()
            local_axis = basis.inverted() @ Vector(axis).normalized()
            for degrees in samples:
                bone.matrix_basis = Matrix.Rotation(math.radians(degrees), 4, local_axis)
                bpy.context.view_layer.update()
                posed = vertices(mesh)
                travel = np.linalg.norm(posed - rest, axis=1)
                active = travel > 1e-4
                if not active.any():
                    raise ValueError(f"No skin response on {bone.name}")
                ratio = lengths(posed) / initial
                affected = ratio[active[edges].any(axis=1)]
                if not np.isfinite(affected).all() or affected.min() <= 0:
                    raise ValueError(f"Collapsed or invalid edge on {bone.name}")
                yield (
                    bone.name,
                    degrees,
                    active.sum(),
                    round(1000 * travel.max(), 2),
                    round(affected.min(), 4),
                    round(np.percentile(affected, 99), 4),
                    round(affected.max(), 4),
                )
            bone.matrix_basis.identity()


source, output = sys.argv[sys.argv.index("--") + 1 :]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(Path(source).resolve()), merge_vertices=True)
rig = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
obj = next(o for o in bpy.context.scene.objects if o.type == "MESH")
if len(rig.pose.bones) != 52:
    raise ValueError("Expected 52 bones")
rows = list(sweep(rig, obj))
with open(output, "w", newline="") as f:
    writer = csv.writer(f, lineterminator="\n")
    writer.writerow(
        (
            "joint",
            "degrees",
            "moved_vertices",
            "peak_mm",
            "min_length_ratio",
            "p99_length_ratio",
            "max_length_ratio",
        )
    )
    writer.writerows(rows)
print(f"Evaluated {len(rows)} poses across {len({r[0] for r in rows})} joints")
