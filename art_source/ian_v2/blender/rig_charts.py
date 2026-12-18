"""Draw bind connections and weight atlases from IAN's actual GLB streams."""

import sys
from pathlib import Path

import numpy as np
from glb import GLB
from PIL import Image, ImageDraw, ImageFont

BG = "#f4f4ee"
INK = "#112738"
SLATE = "#476476"
TEAL = "#008582"
ORANGE = "#d75726"
PANEL = "#e3e8e7"
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans"
STOPS = np.array(
    [
        [35, 56, 96],
        [20, 99, 179],
        [8, 173, 183],
        [106, 209, 131],
        [236, 224, 87],
        [240, 147, 36],
        [221, 62, 44],
    ]
)


class Geometry:
    def __init__(self, path):
        model = GLB(path)
        d = model.doc
        skin = d["skins"][0]
        nodes = d["nodes"]
        self.names = [nodes[j]["name"] for j in skin["joints"]]
        self.edges = [
            (i, skin["joints"].index(child))
            for i, j in enumerate(skin["joints"])
            for child in nodes[j].get("children", [])
            if child in skin["joints"]
        ]
        ibm = model.read(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
        self.points = np.linalg.inv(ibm)[:, :3, 3]
        prim = d["meshes"][0]["primitives"][0]
        at = prim["attributes"]
        self.position = model.read(at["POSITION"])
        self.normals = model.read(at["NORMAL"])
        self.triangles = model.read(prim["indices"]).reshape(-1, 3)
        self.weights = {
            name: model.read(idx)
            for name, idx in at.items()
            if name.startswith(("JOINTS_", "WEIGHTS_"))
        }

    def weight(self, joint):
        w = self.weights
        idx = self.names.index(joint)
        return sum(
            ((w[key] == idx) * w[key.replace("JOINTS", "WEIGHTS")]).sum(axis=1)
            for key in w
            if key.startswith("JOINTS")
        )


def palette(values):
    return np.stack([np.interp(values, np.linspace(0, 1, len(STOPS)), col) for col in STOPS.T], axis=-1)


def draw_mesh(canvas, model, rect, target, height, angle, bone=None, rig=False):
    # Orthographic projection in meters, full-rate glTF geometry.
    left, top, width, depth = rect
    a = np.deg2rad(angle)
    c, s = np.cos(a), np.sin(a)
    basis = np.array([[c, 0, -s], [0, -1, 0], [s, 0, c]], dtype=np.float32)
    center = np.array(target, dtype=np.float32)

    def screen(v):
        pos = (v - center) @ basis.T * (depth / height)
        pos[:, :2] += [width / 2, depth / 2]
        return pos

    xyz = screen(model.position)
    norm = model.normals @ basis.T
    face = model.triangles
    valid = (abs(xyz[:, 0] - width / 2) < width / 2 + 40) & (
        abs(xyz[:, 1] - depth / 2) < depth / 2 + 40
    )
    if height < 0.5:
        valid &= model.position[:, 0] > 0.36
    face = face[valid[face].any(1)]
    z = np.full((depth, width), -np.inf, np.float32)
    bg = tuple(bytes.fromhex(PANEL[1:]))
    canvas_rgb = np.empty((depth, width, 3), dtype=np.uint8)
    canvas_rgb[:] = bg
    lighting = np.clip(norm @ [-0.48, -0.62, 0.62], 0.0, 1.0)
    if bone:
        color = palette(model.weight(bone))
        color *= 0.88 + 0.12 * lighting[:, None]
    else:
        color = np.array([74, 100, 114]) + lighting[:, None] * [82, 85, 79]
    # Rasterize short runs of triangles in a shared depth buffer.
    for start in range(0, len(face), 3000):
        f = face[start : start + 3000]
        xyz_tri = xyz[f]
        low = np.clip(np.ceil(xyz_tri[:, :, :2].min(1)), (0, 0), (width, depth)).astype(int)
        high = np.clip(np.floor(xyz_tri[:, :, :2].max(1)) + 1, (0, 0), (width, depth)).astype(int)
        size = high - low
        count = size.prod(1)
        ids = np.repeat(np.arange(len(f)), count)
        offset = np.arange(len(ids)) - (np.cumsum(count) - count)[ids]
        x = offset % size[ids, 0] + low[ids, 0]
        y = offset // size[ids, 0] + low[ids, 1]
        o, a, b = xyz_tri[ids].transpose(1, 0, 2)
        a, b = a - o, b - o
        dx, dy = x - o[:, 0], y - o[:, 1]
        det = a[:, 0] * b[:, 1] - b[:, 0] * a[:, 1]
        det[det == 0] = np.nan
        u = (dx * b[:, 1] - dy * b[:, 0]) / det
        v = (a[:, 0] * dy - a[:, 1] * dx) / det
        test = (u >= 0) & (v >= 0) & (u + v <= 1)
        zz = (o[:, 2] + u * a[:, 2] + v * b[:, 2]).astype(np.float32)
        np.maximum.at(z, (y[test], x[test]), zz[test])
        keep = test & (zz == z[y, x])
        rgb = color[f[ids[keep]]]
        rgb = np.einsum("nij,ni->nj", rgb, np.stack([1 - u - v, u, v], 1)[keep])
        canvas_rgb[y[keep], x[keep]] = rgb.clip(0, 255)
    pic = Image.fromarray(canvas_rgb)
    if rig:
        pen = ImageDraw.Draw(pic)
        points = screen(model.points)
        thick = 4 if height > 1 else 7

        def ink(i):
            return (
                "#fcad68"
                if "Hand" in model.names[i] and not model.names[i].endswith("Hand")
                else "#55eadc"
            )

        for i, j in model.edges:
            if height < 0.5 and not model.names[j].startswith("LeftHand"):
                continue
            verts = [tuple(points[k, :2]) for k in (i, j)]
            pen.line(verts, INK, width=thick + 4)
            pen.line(verts, ink(j), width=thick)
        for i, (x, y, _) in enumerate(points):
            if height < 0.5 and not model.names[i].startswith("LeftHand"):
                continue
            r = thick + 3
            pen.ellipse((x - r, y - r, x + r, y + r), ink(i), INK, width=2)
    canvas.paste(pic, (left, top))


def label(pic, x, y, text, size=22, color=INK, bold=False, anchor="la"):
    font = ImageFont.truetype(FONT + ("-Bold" if bold else "") + ".ttf", size)
    ImageDraw.Draw(pic).text((x, y), text, font=font, fill=color, anchor=anchor)


def sheet(title, section, legend):
    pic = Image.new("RGB", (1600, 1120), BG)
    label(pic, 54, 40, "IAN   /   CHARACTER V2     +     " + section, 19, TEAL, True)
    label(pic, 54, 78, title, 42, INK, True)
    label(pic, 1545, 100, legend, 21, SLATE, False, "rm")
    ImageDraw.Draw(pic).line((54, 148, 1545, 148), "#b5c6c8", 2)
    return pic


def bones(model, out):
    pic = sheet(
        "Bind skeleton", "01", f"{len(model.names)} joints   /   {len(model.edges)} parent connections"
    )
    for name, x, width, center, size, angle in [
        ("Front", 54, 492, (0, 0.95, 0), 2.04, 0),
        ("Left profile", 561, 372, (0, 0.95, 0), 2.04, 90),
        ("Left hand   /   15 finger joints", 948, 597, (0.443, 0.846, 0.005), 0.307, 68),
    ]:
        label(pic, x, 174, name, 22, INK, True)
        draw_mesh(pic, model, (x, 218, width, 780), center, size, angle, rig=True)
    label(
        pic,
        54,
        1045,
        "A-pose    /    Joint origins from inverse bind matrices. Lines connect parents and children.",
        21,
        SLATE,
    )
    pic.save(out / "skeleton.png")


def paint(orig, model, out):
    pic = sheet("Left hand weights", "02", "Skin influence per joint")
    target = (0.446, 0.855, 0.006)
    for index, (heading, data, bone) in enumerate(
        [
            ("Original    /    Thumb1", orig, "LeftHandThumb1"),
            ("Enhanced    /    Thumb1", model, "LeftHandThumb1"),
            ("Enhanced    /    Hand", model, "LeftHand"),
        ]
    ):
        x = 54 + index * 502
        label(pic, x, 174, heading, 22, INK, True)
        draw_mesh(pic, data, (x, 218, 487, 744), target, 0.310, 64, bone)
    label(pic, 54, 1005, "Lower weight", 19, SLATE, True)
    label(pic, 1545, 1018, "Higher weight", 19, SLATE, True, "rm")
    bar = palette(np.linspace(0, 1, 1074)).clip(0, 255).astype(np.uint8)
    pic.paste(Image.fromarray(np.repeat(bar[None, :, :], 23, axis=0)), (263, 1006))
    for k in range(5):
        label(pic, 263 + k * 268.5, 1055, f"{k / 4:.2f}", 19, SLATE, False, "mm")
    pic.save(out / "weight_paint.png")


if __name__ == "__main__":
    original, enhanced, dest = sys.argv[1:]
    out = Path(dest)
    out.mkdir(parents=True, exist_ok=True)
    model = Geometry(enhanced)
    bones(model, out)
    paint(Geometry(original), model, out)
