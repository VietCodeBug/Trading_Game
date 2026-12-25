"""Build, export, render and validate one asset. Run inside Blender:

blender -b --factory-startup --python-exit-code 1 -P build_asset.py -- --asset harbor_cafe --out build/harbor_cafe
"""

import argparse
import importlib
import json
import re
import sys
import time
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from factory import scene, studio, validate  # noqa: E402
from factory.kit import Kit  # noqa: E402


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--asset", required=True)
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--samples", type=int, default=48)
    parser.add_argument("--width", type=int, default=1440)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    if not re.fullmatch(r"[a-z][a-z0-9_]{0,40}", args.asset):
        raise SystemExit("Invalid asset name")
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)

    module = importlib.import_module(f"assets.{args.asset}")
    kit = Kit()
    module.build(kit)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objects = scene.realise(kit)
    report = validate.inspect(args.asset, module.META, objects)

    cameras = studio.setup(objects, args.width, args.samples)
    bpy.context.scene.camera = cameras["perspective"]
    scene.export_glb(objects, out / "model.glb", module.META)
    bpy.ops.wm.save_as_mainfile(filepath=str(out / "model.blend"), compress=True)

    report["renders"] = {}
    for view, camera in cameras.items():
        start = time.time()
        path = out / f"{view}.png"
        studio.render(view, camera, path)
        report["renders"][path.name] = {**validate.inspect_image(path), "seconds": round(time.time() - start, 1)}
        print(f"RENDERED {view} in {time.time() - start:.1f}s", flush=True)

    validate.finish(report, out)
    (out / "quality_report.json").write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    failed = [c["name"] for c in report["checks"] if not c["passed"]]
    print("BUILD CHECKS", "FAILED: " + ", ".join(failed) if failed else "OK", flush=True)
    if failed:
        raise SystemExit(1)


main()
