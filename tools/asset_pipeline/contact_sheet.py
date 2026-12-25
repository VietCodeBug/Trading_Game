"""Temporary review aid: pack the renders into one small WebP, as base64 chunks."""
import base64
import sys
from pathlib import Path

import bpy
import numpy as np

out, dest = map(Path, sys.argv[sys.argv.index("--") + 1:])
W, H = 560, 350


def load(name):
    img = bpy.data.images.load(str(out / f"{name}.png"))
    img.scale(W, H)
    px = np.empty(W * H * 4, np.float32)
    img.pixels.foreach_get(px)
    return px.reshape(H, W, 4)


rows = [("left", "back", "wireframe"), ("perspective", "eye_level", "front")]
sheet = np.concatenate([np.concatenate([load(n) for n in r], 1) for r in rows], 0)
img = bpy.data.images.new("sheet", W * 3, H * 2)
img.pixels.foreach_set(sheet.astype(np.float32).ravel())
scene = bpy.context.scene
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.file_format = "WEBP"
scene.render.image_settings.color_mode = "RGB"
for quality in range(80, 5, -8):
    scene.render.image_settings.quality = quality
    img.save_render(str(dest), scene=scene)
    if dest.stat().st_size <= 58000:
        break
data = base64.b64encode(dest.read_bytes()).decode()
print("SHEET", quality, dest.stat().st_size)
for i in range(0, len(data), 4000):
    (dest.parent / f"chunk_{i // 4000:02d}").write_text(data[i:i + 4000])
