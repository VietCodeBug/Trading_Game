"""Independent second opinion on an output folder. Standard library only, no Blender.

Parses the GLB directly and compares it with quality_report.json.
Usage: python3 verify_output.py build/harbor_cafe
"""

import json
import os
import struct
import sys
from pathlib import Path

FILES = ["model.blend", "model.glb", "front.png", "back.png", "left.png", "right.png", "perspective.png",
         "wireframe.png", "eye_level.png", "quality_report.json"]


def read_glb(path):
    data = path.read_bytes()
    magic, version, length = struct.unpack_from("<4sII", data)
    assert (magic, version, length) == (b"glTF", 2, len(data)), "bad GLB header"
    size, kind = struct.unpack_from("<I4s", data, 12)
    assert kind == b"JSON", "first chunk is not JSON"
    return json.loads(data[20:20 + size]), data[28 + size:]


def main(out):
    checks = []

    def check(name, ok, detail=""):
        checks.append({"name": name, "passed": bool(ok), "detail": detail})

    absent = [f for f in FILES if not (out / f).is_file() or not (out / f).stat().st_size]
    check("all_files_present", not absent, absent)
    if absent:
        return checks, {}
    report = json.loads((out / "quality_report.json").read_text(encoding="utf-8"))
    doc, blob = read_glb(out / "model.glb")
    acc, views = doc["accessors"], doc["bufferViews"]
    tris, lo, hi, colored = 0, [1e9] * 3, [-1e9] * 3, 0
    no_uv = 0
    for node in doc["nodes"]:
        if "mesh" not in node:
            continue
        t = node.get("translation", [0, 0, 0])
        for prim in doc["meshes"][node["mesh"]]["primitives"]:
            tris += acc[prim["indices"]]["count"] // 3
            pos = acc[prim["attributes"]["POSITION"]]
            lo = [min(a, b + c) for a, b, c in zip(lo, pos["min"], t)]
            hi = [max(a, b + c) for a, b, c in zip(hi, pos["max"], t)]
            colored += "COLOR_0" in prim["attributes"]
            no_uv += "TEXCOORD_0" not in prim["attributes"] and "pbrMetallicRoughness" in doc["materials"][prim["material"]] \
                and "baseColorTexture" in doc["materials"][prim["material"]]["pbrMetallicRoughness"]
    images = []
    for img in doc.get("images", []):
        v = views[img["bufferView"]] if "bufferView" in img else None
        raw = blob[v.get("byteOffset", 0):][:v["byteLength"]] if v else b""
        images.append(struct.unpack(">II", raw[16:24]) if raw[:8] == b"\x89PNG\r\n\x1a\n" else None)
    box = report["bounding_box"]
    drift = max(abs(a - b) for a, b in zip(lo + hi, box["min"] + box["max"]))
    check("glb_triangles_match_scene", tris == report["triangle_count"], f"{tris} vs {report['triangle_count']}")
    check("glb_bounds_match_scene", drift < 0.005, round(drift, 5))
    check("glb_images_embedded", images and all(images), f"{len(images)} images")
    check("glb_vertex_tint_present", colored > 0, f"{colored} primitives")
    check("glb_textured_faces_have_uv", no_uv == 0, no_uv)
    check("glb_no_studio_objects", not {"Ground", "Sun", "perspective"} & {n.get("name") for n in doc["nodes"]})
    check("blender_checks_passed", report["status"] == "pass")
    report["glb"] = {"triangles": tris, "materials": len(doc["materials"]), "images": len(images),
                     "draw_calls": sum(len(m["primitives"]) for m in doc["meshes"]),
                     "extensions": doc.get("extensionsUsed", [])}
    report["independent_checks"] = checks
    report["status"] = "pass" if all(c["passed"] for c in checks) else "fail"
    (out / "quality_report.json").write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return checks, report


if __name__ == "__main__":
    checks, report = main(Path(sys.argv[1]))
    lines = [("PASS " if c["passed"] else "FAIL ") + f"{c['name']} {c['detail']}" for c in report.get("checks", []) + checks]
    print("\n".join(lines))
    ok = report.get("status") == "pass"
    if report:
        d = report["dimensions_m"]
        brief = (f"{report['asset']}: {report['status'].upper()} | {report['triangle_count']} tris, "
                 f"{report['mesh_count']} meshes, {report['material_count']} materials, {report['glb']['draw_calls']} surfaces | "
                 f"{d['width']} x {d['height']} x {d['depth']} m | GLB {report['export']['glb']['bytes'] / 1e6:.2f} MB")
        print(brief)
        if os.environ.get("GITHUB_ACTIONS"):
            print(f"::{'notice' if ok else 'error'} title=Asset quality::{brief}")
            with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
                f.write(f"## {brief}\n\n```\n" + "\n".join(lines) + "\n```\n")
    sys.exit(0 if ok else 1)
