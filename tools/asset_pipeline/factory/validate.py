"""Measured facts about the scene. Nothing here assumes success."""

import struct

import bmesh
import bpy
import numpy as np
from mathutils import Vector


def inspect(name, meta, objects):
    totals = {"vertices": 0, "triangles": 0}
    invalid = {"degenerate_faces": 0, "non_manifold_edges": 0, "loose_vertices": 0, "non_finite_vertices": 0,
               "faces_without_uv_area": 0}
    parts, lo, hi = [], Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for obj in objects:
        mesh = obj.data
        bm = bmesh.new()
        bm.from_mesh(mesh)
        uv = bm.loops.layers.uv.active
        invalid["degenerate_faces"] += sum(f.calc_area() < 1e-9 for f in bm.faces)
        invalid["non_manifold_edges"] += sum(not e.is_manifold for e in bm.edges)
        invalid["loose_vertices"] += sum(not v.link_faces for v in bm.verts)
        for f in bm.faces:
            a, b, c = (loop[uv].uv for loop in f.loops)
            invalid["faces_without_uv_area"] += abs((b - a).cross(c - a)) < 1e-12
        bm.free()
        for v in mesh.vertices:
            p = obj.matrix_world @ v.co
            if not all(np.isfinite(p)):
                invalid["non_finite_vertices"] += 1
            lo, hi = Vector(map(min, lo, p)), Vector(map(max, hi, p))
        totals["vertices"] += len(mesh.vertices)
        totals["triangles"] += len(mesh.polygons)
        parts.append({"name": obj.name, "vertices": len(mesh.vertices), "triangles": len(mesh.polygons),
                      "materials": [m.name for m in mesh.materials]})
    used = sorted({m for o in objects for m in o.data.materials}, key=lambda m: m.name)
    textures, missing = [], []
    for mat in used:
        for node in mat.node_tree.nodes:
            if node.type == "TEX_IMAGE":
                img = node.image
                if img is None or not img.has_data or not img.packed_file:
                    missing.append(f"{mat.name}/{node.name}")
                else:
                    textures.append({"name": img.name, "material": mat.name, "resolution": list(img.size),
                                     "color_space": img.colorspace_settings.name})
    size = hi - lo
    dims = [round(size.x, 3), round(size.z, 3), round(size.y, 3)]
    budget, expected = meta["budget"], meta["expected_size_m"]
    largest = max([max(t["resolution"]) for t in textures], default=0)
    report = {
        "schema": 1, "asset": name, "id": meta["id"], "title": meta["title"], "zone": meta["zone"],
        "category": meta["category"], "blender_version": bpy.app.version_string,
        "axes": "Godot: X right, Y up, +Z front; metres",
        "vertex_count": totals["vertices"], "triangle_count": totals["triangles"], "mesh_count": len(objects),
        "material_count": len(used), "materials": [m.name for m in used],
        "textures": textures, "missing_textures": missing,
        "bounding_box": {"min": [round(lo.x, 3), round(lo.z, 3), round(-hi.y, 3)],
                         "max": [round(hi.x, 3), round(hi.z, 3), round(-lo.y, 3)]},
        "dimensions_m": {"width": dims[0], "height": dims[1], "depth": dims[2]},
        "invalid_geometry": invalid, "budget": budget, "meshes": parts, "license": meta["license"], "checks": [],
    }

    def check(label, ok, detail):
        report["checks"].append({"name": label, "passed": bool(ok), "detail": detail})

    for key in invalid:
        check(key, invalid[key] == 0, invalid[key])
    check("missing_textures", not missing, len(missing))
    check("triangle_budget", totals["triangles"] <= budget["triangles"], f"{totals['triangles']} / {budget['triangles']}")
    check("material_budget", len(used) <= budget["materials"], f"{len(used)} / {budget['materials']}")
    check("mesh_budget", len(objects) <= budget["meshes"], f"{len(objects)} / {budget['meshes']}")
    check("texture_budget", largest <= budget["texture_px"], f"{largest} / {budget['texture_px']}")
    check("real_world_size", all(a <= d <= b for d, (a, b) in zip(dims, expected)), dims)
    check("rests_on_ground", abs(lo.z) < 0.02, round(lo.z, 4))
    return report


def inspect_image(path):
    img = bpy.data.images.load(str(path))
    px = np.empty(len(img.pixels), np.float32)
    img.pixels.foreach_get(px)
    info = {"resolution": list(img.size), "bytes": path.stat().st_size,
            "contrast": round(float(px.reshape(-1, 4)[:, :3].std()), 4)}
    bpy.data.images.remove(img)
    return info


def finish(report, out):
    glb, blend = out / "model.glb", out / "model.blend"
    magic = glb.read_bytes()[:12] if glb.exists() else b""
    glb_ok = len(magic) == 12 and struct.unpack("<4sII", magic)[::2] == (b"glTF", glb.stat().st_size)
    report["export"] = {
        "glb": {"status": "ok" if glb_ok else "failed", "bytes": glb.stat().st_size if glb.exists() else 0},
        "blend": {"status": "ok" if blend.exists() and blend.stat().st_size > 10000 else "failed",
                  "bytes": blend.stat().st_size if blend.exists() else 0}}
    for kind, info in report["export"].items():
        report["checks"].append({"name": f"export_{kind}", "passed": info["status"] == "ok", "detail": info["bytes"]})
    blank = [n for n, r in report["renders"].items() if r["contrast"] < 0.04]
    report["checks"].append({"name": "renders_not_blank", "passed": not blank, "detail": blank})
    report["status"] = "pass" if all(c["passed"] for c in report["checks"]) else "fail"
