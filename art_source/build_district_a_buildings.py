"""
District A ("Margin Bay") — High-Detail Commercial Indie Buildings Builder
Blender 5.2 headless script exporting:
  1. d:/Ark1/Project2/game/assets/district_a/apt_a_building.glb
     - Single root hierarchy `AptABuilding` (~10.4m x 9.2m x 12.8m+, 4 stories)
     - Walkable hollow Floor 1 Room 101 ("TRỌ CỦA BẠN") with wide open front doorway,
       inward-swung door, clear sunlit front window, bed + lamp, dual-monitor trading PC
       desk + ergonomic chair, mini-fridge & kitchenette, and private tiled WC stall!
  2. d:/Ark1/Project2/game/assets/district_a/shops_pack.glb
     - 8 standalone root objects (origin at X=0, Y=0, Z=0 ground, front facing Godot +Z):
       ShopMinaMart, ShopCoffee, ShopDiner, ShopTech247, ShopWarehouse,
       SkylineTowerA, SkylineTowerB, SkylineTowerC

Coordinate convention:
  All builder calls use GODOT coordinates (X=right, Y=up, Z=front).
  Converted to Blender right-handed Z-up via g2b(gx, gy, gz) = (gx, -gz, gy)
  (det = +1 proper rotation), exported with export_yup=True, export_apply=True
  so Godot +Z = Blender -Y (front facade) and Godot +Y = Blender +Z (ground Y=0).
"""

import math
import random
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "game" / "assets" / "district_a"


# ==============================================================================
# Coordinate Conversion (Godot Y-up, +Z front -> Blender Z-up, -Y front)
# ==============================================================================
def g2b(x: float, y: float, z: float) -> Vector:
    return Vector((x, -z, y))


def b2g(v: Vector) -> tuple[float, float, float]:
    return (v.x, v.z, -v.y)


def srgb_to_linear(hex_str: str) -> tuple[float, float, float, float]:
    h = hex_str.lstrip("#")
    vals = [int(h[i : i + 2], 16) / 255.0 for i in (0, 2, 4)]
    lin = [((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92 for c in vals]
    return (lin[0], lin[1], lin[2], 1.0)


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


# ==============================================================================
# Procedural PBR Texture Synthesis (numpy -> packed bpy.data.images)
# ==============================================================================
def _pack_rgba_image(name: str, arr_srgb: np.ndarray, is_data: bool = False) -> bpy.types.Image:
    """Create a packed Blender Image from an (H, W, 4) float32 array in [0, 1]."""
    h, w, _ = arr_srgb.shape
    img = bpy.data.images.new(name=name, width=w, height=h, alpha=True, float_buffer=False)
    # CRITICAL in Blender 5.2: set colorspace BEFORE writing pixels, otherwise changing
    # colorspace_settings.name resets the unsaved pixel buffer to zeros!
    img.colorspace_settings.name = "Non-Color" if is_data else "sRGB"
    flipped = np.ascontiguousarray(np.flipud(np.clip(arr_srgb, 0.0, 1.0)), dtype=np.float32)
    img.pixels.foreach_set(flipped.ravel())
    img.update()
    img.pack()
    return img


def _tile_noise(h: int, w: int, scale: int, seed: int) -> np.ndarray:
    """Smooth periodic 2D value noise in [0, 1]."""
    rng = np.random.default_rng(seed)
    grid = rng.random((scale, scale), dtype=np.float32)
    ys = np.linspace(0, scale, h, endpoint=False)
    xs = np.linspace(0, scale, w, endpoint=False)
    yi = np.floor(ys).astype(np.int32)
    xi = np.floor(xs).astype(np.int32)
    yf = ys - yi
    xf = xs - xi
    uy = yf * yf * (3.0 - 2.0 * yf)
    ux = xf * xf * (3.0 - 2.0 * xf)
    y0 = yi % scale
    y1 = (yi + 1) % scale
    x0 = xi % scale
    x1 = (xi + 1) % scale
    v00 = grid[np.ix_(y0, x0)]
    v10 = grid[np.ix_(y0, x1)]
    v01 = grid[np.ix_(y1, x0)]
    v11 = grid[np.ix_(y1, x1)]
    top = v00 * (1.0 - ux[None, :]) + v10 * ux[None, :]
    bot = v01 * (1.0 - ux[None, :]) + v11 * ux[None, :]
    return top * (1.0 - uy[:, None]) + bot * uy[:, None]


def _fbm_tile(h: int, w: int, base_scale: int, seed: int, octaves: int = 4) -> np.ndarray:
    acc = np.zeros((h, w), dtype=np.float32)
    amp = 0.5
    tot = 0.0
    sc = base_scale
    for i in range(octaves):
        acc += amp * _tile_noise(h, w, sc, seed + i * 37)
        tot += amp
        amp *= 0.5
        sc *= 2
    return acc / tot


def gen_brick_tex(
    name: str,
    base_rgb: tuple[float, float, float],
    var_rgb: tuple[float, float, float],
    mortar_rgb: tuple[float, float, float],
    rows: int = 16,
    cols: int = 8,
    seed: int = 11,
    size: int = 512,
) -> bpy.types.Image:
    rng = np.random.default_rng(seed)
    y = np.linspace(0, rows, size, endpoint=False)[:, None]
    x = np.linspace(0, cols, size, endpoint=False)[None, :]
    row_idx = np.floor(y).astype(np.int32)
    x_shift = x + (row_idx % 2) * 0.5
    col_idx = np.floor(x_shift).astype(np.int32) % cols
    fy = y - np.floor(y)
    fx = x_shift - np.floor(x_shift)

    mortar_y = 0.11
    mortar_x = 0.055
    is_mortar = (fy < mortar_y) | (fx < mortar_x)

    brick_rand = rng.uniform(-1.0, 1.0, size=(rows, cols))
    brick_tint = brick_rand[row_idx % rows, col_idx]
    grain = _fbm_tile(size, size, 12, seed + 5, 4)
    soot = _fbm_tile(size, size, 6, seed + 19, 3)

    img = np.ones((size, size, 4), dtype=np.float32)
    for c in range(3):
        b_col = (
            base_rgb[c]
            + brick_tint * var_rgb[c]
            + (grain - 0.5) * 0.08
            - (soot - 0.45) * 0.05
        )
        m_col = mortar_rgb[c] + (grain - 0.5) * 0.05
        img[:, :, c] = np.where(is_mortar, m_col, b_col)
    return _pack_rgba_image(name, img)


def gen_plaster_tex(
    name: str,
    base_rgb: tuple[float, float, float],
    variation: float = 0.055,
    seed: int = 23,
    size: int = 512,
) -> bpy.types.Image:
    n1 = _fbm_tile(size, size, 6, seed, 4)
    n2 = _fbm_tile(size, size, 24, seed + 17, 3)
    streak = _tile_noise(size, size, 16, seed + 41)
    # Subtle vertical urban weathering
    streak_v = streak * 0.35 + np.roll(streak, 8, axis=0) * 0.65
    img = np.ones((size, size, 4), dtype=np.float32)
    for c in range(3):
        val = (
            base_rgb[c]
            + (n1 - 0.5) * variation * 1.4
            + (n2 - 0.5) * variation * 0.65
            - (streak_v - 0.5) * variation * 0.35
        )
        img[:, :, c] = val
    return _pack_rgba_image(name, img)


def gen_wood_planks_tex(
    name: str,
    base_rgb: tuple[float, float, float],
    planks_y: int = 8,
    joints_x: int = 3,
    seed: int = 31,
    size: int = 512,
) -> bpy.types.Image:
    rng = np.random.default_rng(seed)
    y = np.linspace(0, planks_y, size, endpoint=False)[:, None]
    x = np.linspace(0, joints_x, size, endpoint=False)[None, :]
    row = np.floor(y).astype(np.int32)
    x_sh = x + (row * 0.37)
    col = np.floor(x_sh).astype(np.int32) % joints_x
    fy = y - np.floor(y)
    fx = x_sh - np.floor(x_sh)
    seam = (fy < 0.035) | (fx < 0.014)

    plank_var = rng.uniform(-0.07, 0.07, size=(planks_y, joints_x))
    pv = plank_var[row % planks_y, col]
    # Stretched wood grain along X
    n_low = _fbm_tile(size, size, 8, seed + 3, 4)
    grain_wave = np.sin((y * 16.0 + n_low * 9.0) * math.pi) * 0.5 + 0.5
    fine = _tile_noise(size, size, 32, seed + 11)

    img = np.ones((size, size, 4), dtype=np.float32)
    for c in range(3):
        wood = base_rgb[c] + pv + (grain_wave - 0.5) * 0.065 + (fine - 0.5) * 0.03
        img[:, :, c] = np.where(seam, base_rgb[c] * 0.42, wood)
    return _pack_rgba_image(name, img)


def gen_tile_grid_tex(
    name: str,
    tile_rgb: tuple[float, float, float],
    grout_rgb: tuple[float, float, float],
    nx: int = 8,
    ny: int = 8,
    grout_w: float = 0.045,
    seed: int = 47,
    size: int = 512,
) -> bpy.types.Image:
    rng = np.random.default_rng(seed)
    y = np.linspace(0, ny, size, endpoint=False)[:, None]
    x = np.linspace(0, nx, size, endpoint=False)[None, :]
    ri = np.floor(y).astype(np.int32) % ny
    ci = np.floor(x).astype(np.int32) % nx
    fy = y - np.floor(y)
    fx = x - np.floor(x)
    is_grout = (fy < grout_w) | (fx < grout_w)
    t_var = rng.uniform(-0.025, 0.025, size=(ny, nx))[ri, ci]
    subtle = (_fbm_tile(size, size, 10, seed + 9, 3) - 0.5) * 0.03
    img = np.ones((size, size, 4), dtype=np.float32)
    for c in range(3):
        img[:, :, c] = np.where(is_grout, grout_rgb[c], tile_rgb[c] + t_var + subtle)
    return _pack_rgba_image(name, img)


def gen_corrugated_steel_tex(
    name: str,
    base_rgb: tuple[float, float, float] = (0.50, 0.53, 0.56),
    ribs: int = 24,
    seed: int = 61,
    size: int = 512,
) -> bpy.types.Image:
    xs = np.linspace(0, ribs * 2.0 * math.pi, size, endpoint=False)[None, :]
    rib_shade = 0.5 + 0.5 * np.sin(xs)
    weather = _fbm_tile(size, size, 8, seed, 4)
    # Subtle horizontal panel seam
    ys = np.linspace(0, 1.0, size, endpoint=False)[:, None]
    seam = (np.abs(ys - 0.5) < 0.006) | (ys < 0.006)
    img = np.ones((size, size, 4), dtype=np.float32)
    for c in range(3):
        val = base_rgb[c] * (0.78 + 0.32 * rib_shade) + (weather - 0.5) * 0.08
        img[:, :, c] = np.where(seam, val * 0.55, val)
    return _pack_rgba_image(name, img)


def gen_stripe_tex(
    name: str,
    col_a: tuple[float, float, float],
    col_b: tuple[float, float, float],
    stripes: int = 10,
    size: int = 256,
) -> bpy.types.Image:
    xs = np.linspace(0, stripes, size, endpoint=False)[None, :]
    mask = (np.floor(xs).astype(np.int32) % 2) == 0
    weave = (_tile_noise(size, size, 32, 83) - 0.5) * 0.035
    img = np.ones((size, size, 4), dtype=np.float32)
    for c in range(3):
        img[:, :, c] = np.where(mask, col_a[c], col_b[c]) + weave
    return _pack_rgba_image(name, img)


def gen_chevron_tex(name: str, size: int = 256) -> bpy.types.Image:
    y = np.linspace(0, 1, size, endpoint=False)[:, None]
    x = np.linspace(0, 1, size, endpoint=False)[None, :]
    stripe = (np.floor((x + y) * 8.0).astype(np.int32) % 2) == 0
    img = np.ones((size, size, 4), dtype=np.float32)
    yel = (0.95, 0.76, 0.08)
    blk = (0.09, 0.09, 0.10)
    for c in range(3):
        img[:, :, c] = np.where(stripe, yel[c], blk[c])
    return _pack_rgba_image(name, img)


def gen_candlestick_tex(name: str, variant: int = 0) -> bpy.types.Image:
    """Crisp 512x256 dark-theme crypto/stock candlestick trading terminal display."""
    h, w = 256, 512
    img = np.zeros((h, w, 4), dtype=np.float32)
    img[:, :, 3] = 1.0
    # Dark terminal navy background
    img[:, :, 0] = 0.045
    img[:, :, 1] = 0.068
    img[:, :, 2] = 0.105

    # Top header bar
    img[0:22, :, 0:3] = (0.08, 0.12, 0.19)
    img[22:24, :, 0:3] = (0.16, 0.25, 0.36)
    # Ticker pills in header
    img[6:16, 12:85, 0:3] = (0.14, 0.82, 0.50) if variant == 0 else (0.20, 0.72, 0.96)
    img[6:16, 98:165, 0:3] = (0.94, 0.68, 0.20)
    img[6:16, 180:235, 0:3] = (0.92, 0.30, 0.34)

    # Subtle grid lines
    for gy in range(44, h - 30, 32):
        img[gy : gy + 1, 10 : w - 95, 0:3] = (0.10, 0.15, 0.22)
    for gx in range(36, w - 95, 48):
        img[26 : h - 14, gx : gx + 1, 0:3] = (0.09, 0.13, 0.20)

    # Right-side orderbook / watchlist sidebar
    img[24:h, w - 92 : w, 0:3] = (0.06, 0.09, 0.14)
    img[24:h, w - 92 : w - 90, 0:3] = (0.16, 0.25, 0.36)
    rng = np.random.default_rng(101 + variant * 53)
    for row in range(14):
        ry = 34 + row * 15
        bar_len = int(rng.integers(24, 78))
        is_buy = (row >= 7) if variant == 0 else (rng.random() > 0.45)
        col = (0.12, 0.80, 0.46) if is_buy else (0.92, 0.26, 0.32)
        img[ry : ry + 8, w - 84 : w - 84 + bar_len, 0:3] = col

    if variant == 0:
        # Main candlestick chart + volume + moving average
        price = 0.52
        n_candles = 34
        ma_pts = []
        for i in range(n_candles):
            cx = 22 + i * 11
            delta = float(rng.uniform(-0.11, 0.125))
            o_p = price
            c_p = float(np.clip(price + delta, 0.14, 0.88))
            hi_p = float(np.clip(max(o_p, c_p) + rng.uniform(0.02, 0.08), 0.10, 0.94))
            lo_p = float(np.clip(min(o_p, c_p) - rng.uniform(0.02, 0.08), 0.08, 0.92))
            price = c_p
            ma_pts.append((cx, c_p))

            def p2y(pv: float) -> int:
                return int(np.clip(200 - pv * 165, 28, 210))

            y_hi, y_lo = p2y(hi_p), p2y(lo_p)
            y_top, y_bot = min(p2y(o_p), p2y(c_p)), max(p2y(o_p), p2y(c_p))
            if y_bot - y_top < 3:
                y_bot = min(y_top + 3, 212)
            bull = c_p >= o_p
            col = (0.10, 0.88, 0.52) if bull else (0.96, 0.26, 0.34)
            # Wick
            img[y_hi:y_lo, cx : cx + 2, 0:3] = col
            # Body
            img[y_top:y_bot, cx - 3 : cx + 5, 0:3] = col
            # Bottom volume bar
            vh = int(rng.integers(8, 34))
            vcol = (0.08, 0.45, 0.32) if bull else (0.50, 0.16, 0.22)
            img[h - 6 - vh : h - 6, cx - 3 : cx + 5, 0:3] = vcol

        # Moving average golden line
        for i in range(1, len(ma_pts)):
            x0, p0 = ma_pts[i - 1]
            x1, p1 = ma_pts[i]
            for s in range(12):
                t = s / 11.0
                xx = int(x0 + (x1 - x0) * t)
                pv = p0 * (1 - t) + p1 * t
                yy = int(np.clip(200 - pv * 165, 28, 210))
                img[yy - 1 : yy + 2, xx : xx + 2, 0:3] = (0.98, 0.78, 0.22)
    else:
        # Secondary monitor: dual mini sparkline charts + news/position cards
        for panel in range(2):
            px0 = 18 + panel * 196
            img[34:140, px0 : px0 + 184, 0:3] = (0.06, 0.10, 0.15)
            p = 0.5
            col = (0.18, 0.84, 0.96) if panel == 0 else (0.24, 0.92, 0.54)
            for k in range(44):
                p = float(np.clip(p + rng.uniform(-0.08, 0.095), 0.15, 0.88))
                xx = px0 + 6 + k * 4
                yy = int(132 - p * 88)
                img[yy - 2 : yy + 2, xx : xx + 4, 0:3] = col
                img[yy + 2 : 136, xx : xx + 3, 0:3] = (col[0] * 0.22, col[1] * 0.22, col[2] * 0.22)
        # Position / PnL cards at bottom
        for row in range(4):
            ry = 152 + row * 23
            img[ry : ry + 16, 18:398, 0:3] = (0.08, 0.12, 0.18)
            img[ry + 4 : ry + 12, 26:120, 0:3] = (0.72, 0.80, 0.90)
            ok = row != 2
            img[ry + 4 : ry + 12, 310:388, 0:3] = (0.12, 0.88, 0.50) if ok else (0.96, 0.28, 0.34)

    return _pack_rgba_image(name, img)


# ==============================================================================
# Material Factory (Principled BSDF for Blender 5.2 + glTF 2.0)
# ==============================================================================
class MaterialLib:
    def __init__(self) -> None:
        self.mats: dict[str, bpy.types.Material] = {}

    def _new_bsdf(self, name: str):
        mat = bpy.data.materials.new(name=name)
        if mat.node_tree is None:
            mat.use_nodes = True
        nt = mat.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        return mat, nt, bsdf

    def solid(
        self,
        name: str,
        hex_col: str,
        rough: float = 0.65,
        metal: float = 0.0,
        emit_hex: str | None = None,
        emit_strength: float = 0.0,
        alpha: float = 1.0,
    ) -> bpy.types.Material:
        if name in self.mats:
            return self.mats[name]
        mat, nt, bsdf = self._new_bsdf(name)
        col = srgb_to_linear(hex_col)
        bsdf.inputs["Base Color"].default_value = col
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        bsdf.inputs["Alpha"].default_value = alpha
        if emit_hex and emit_strength > 0.0:
            bsdf.inputs["Emission Color"].default_value = srgb_to_linear(emit_hex)
            bsdf.inputs["Emission Strength"].default_value = emit_strength
        if alpha < 0.99:
            mat.blend_method = "BLEND"
            if hasattr(mat, "surface_render_method"):
                mat.surface_render_method = "BLENDED"
        self.mats[name] = mat
        return mat

    def textured(
        self,
        name: str,
        image: bpy.types.Image,
        rough: float = 0.72,
        metal: float = 0.0,
        emit_strength: float = 0.0,
    ) -> bpy.types.Material:
        if name in self.mats:
            return self.mats[name]
        mat, nt, bsdf = self._new_bsdf(name)
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = image
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        if emit_strength > 0.0:
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = emit_strength
        self.mats[name] = mat
        return mat


# ==============================================================================
# High-Speed BMesh Architectural Geometry Builder (Operates in Godot Coords!)
# ==============================================================================
class MeshBuilder:
    def __init__(self, name: str) -> None:
        self.name = name
        self.bm = bmesh.new()
        self.uv_layer = self.bm.loops.layers.uv.new("UVMap")
        self.materials: list[bpy.types.Material] = []
        self.mat_idx: dict[str, int] = {}
        self.keep_normal_faces: set = set()

    def _get_mat_index(self, mat: bpy.types.Material) -> int:
        if mat.name not in self.mat_idx:
            self.mat_idx[mat.name] = len(self.materials)
            self.materials.append(mat)
        return self.mat_idx[mat.name]

    def _apply_box_uv(self, faces, scale: float = 0.45) -> None:
        uv_l = self.uv_layer
        for f in faces:
            n = f.normal
            ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
            for loop in f.loops:
                v = loop.vert.co
                if az >= ax and az >= ay:
                    loop[uv_l].uv = (v.x * scale, v.y * scale)
                elif ay >= ax:
                    loop[uv_l].uv = (v.x * scale, v.z * scale)
                else:
                    loop[uv_l].uv = (v.y * scale, v.z * scale)

    def box(
        self,
        center: tuple[float, float, float],
        size: tuple[float, float, float],
        mat: bpy.types.Material,
        bevel: float = 0.0,
        bevel_segs: int = 1,
        rot_y_deg: float = 0.0,
        rot_x_deg: float = 0.0,
        rot_z_deg: float = 0.0,
        uv_scale: float = 0.45,
        smooth: bool = False,
    ) -> None:
        """Add an oriented, optionally beveled box in Godot (X, Y, Z) coordinates."""
        sx, sy, sz = size
        if sx <= 1e-5 or sy <= 1e-5 or sz <= 1e-5:
            return
        mid = self._get_mat_index(mat)
        # Construct in local Blender space (sx, sz, sy) -> then rotate & translate
        mat_scale = Matrix.Diagonal((sx, sz, sy, 1.0))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mat_scale)
        verts = res["verts"]
        vert_set = set(verts)
        edges = [e for e in self.bm.edges if e.verts[0] in vert_set and e.verts[1] in vert_set]
        faces = [f for f in self.bm.faces if all(v in vert_set for v in f.verts)]

        if bevel > 0.0:
            bw = min(bevel, min(sx, sy, sz) * 0.42)
            bev = bmesh.ops.bevel(
                self.bm,
                geom=edges,
                offset=bw,
                offset_type="OFFSET",
                segments=bevel_segs,
                profile=0.5,
                affect="EDGES",
                clamp_overlap=True,
            )
            verts = [v for v in vert_set.union(bev["verts"]) if v.is_valid]
            vert_set = set(verts)
            faces = list({f for v in verts for f in v.link_faces})

        # Rotation in Godot space converted to Blender:
        # Godot Y-up yaw (rot_y_deg) = Blender Z rotation!
        # Godot X pitch (rot_x_deg) = Blender X rotation!
        # Godot Z roll (rot_z_deg) = Blender -Y rotation!
        rot_mat = (
            Matrix.Rotation(math.radians(rot_y_deg), 4, "Z")
            @ Matrix.Rotation(math.radians(rot_x_deg), 4, "X")
            @ Matrix.Rotation(math.radians(-rot_z_deg), 4, "Y")
        )
        trans_mat = Matrix.Translation(g2b(*center)) @ rot_mat
        bmesh.ops.transform(self.bm, matrix=trans_mat, verts=verts)

        for f in faces:
            f.material_index = mid
            f.smooth = smooth
        self.bm.normal_update()
        self._apply_box_uv(faces, uv_scale)

    def box_bounds(
        self,
        x0: float,
        x1: float,
        y0: float,
        y1: float,
        z0: float,
        z1: float,
        mat: bpy.types.Material,
        bevel: float = 0.0,
        bevel_segs: int = 1,
        uv_scale: float = 0.45,
        smooth: bool = False,
    ) -> None:
        self.box(
            ((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5),
            (abs(x1 - x0), abs(y1 - y0), abs(z1 - z0)),
            mat,
            bevel=bevel,
            bevel_segs=bevel_segs,
            uv_scale=uv_scale,
            smooth=smooth,
        )

    def quad_uv(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        p2: tuple[float, float, float],
        p3: tuple[float, float, float],
        mat: bpy.types.Material,
    ) -> None:
        """Exact [0..1] UV-mapped quad (CCW facing viewer): p0=BL, p1=BR, p2=TR, p3=TL."""
        mid = self._get_mat_index(mat)
        vs = [self.bm.verts.new(g2b(*p)) for p in (p0, p1, p2, p3)]
        f = self.bm.faces.new(vs)
        f.material_index = mid
        f.smooth = False
        self.keep_normal_faces.add(f)
        uvs = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
        for loop, uv in zip(f.loops, uvs):
            loop[self.uv_layer].uv = uv

    def cylinder(
        self,
        p_a: tuple[float, float, float],
        p_b: tuple[float, float, float],
        r1: float,
        r2: float | None,
        mat: bpy.types.Material,
        segs: int = 20,
        cap_ends: bool = True,
        uv_scale: float = 0.6,
    ) -> None:
        va = g2b(*p_a)
        vb = g2b(*p_b)
        delta = vb - va
        length = delta.length
        if length < 1e-5:
            return
        mid = self._get_mat_index(mat)
        res = bmesh.ops.create_cone(
            self.bm,
            cap_ends=cap_ends,
            cap_tris=False,
            segments=segs,
            radius1=r1,
            radius2=r1 if r2 is None else r2,
            depth=length,
        )
        verts = res["verts"]
        vert_set = set(verts)
        faces = [f for f in self.bm.faces if all(v in vert_set for v in f.verts)]
        q = delta.normalized().to_track_quat("Z", "Y")
        m = Matrix.Translation((va + vb) * 0.5) @ q.to_matrix().to_4x4()
        bmesh.ops.transform(self.bm, matrix=m, verts=verts)
        for f in faces:
            f.material_index = mid
            # Smooth only side quads, keep circular caps sharp!
            f.smooth = len(f.verts) == 4
        self.bm.normal_update()
        self._apply_box_uv(faces, uv_scale)

    def lathe(
        self,
        center: tuple[float, float, float],
        profile: list[tuple[float, float]],
        mat: bpy.types.Material,
        segs: int = 24,
        rot_y_deg: float = 0.0,
        scale_xz: tuple[float, float] = (1.0, 1.0),
    ) -> None:
        """Revolve a list of (radius, y_offset) points around Godot Y axis."""
        mid = self._get_mat_index(mat)
        rings = []
        sx, sz = scale_xz
        yaw = math.radians(rot_y_deg)
        cy, sy = math.cos(yaw), math.sin(yaw)
        cx, c_y, cz = center

        for r, dy in profile:
            if r <= 1e-5:
                v = self.bm.verts.new(g2b(cx, c_y + dy, cz))
                rings.append([v])
            else:
                ring = []
                for k in range(segs):
                    ang = (k / segs) * 2.0 * math.pi
                    lx = math.cos(ang) * r * sx
                    lz = math.sin(ang) * r * sz
                    wx = cx + lx * cy + lz * sy
                    wz = cz - lx * sy + lz * cy
                    ring.append(self.bm.verts.new(g2b(wx, c_y + dy, wz)))
                rings.append(ring)

        created_faces = []
        for j in range(len(rings) - 1):
            r0, r1 = rings[j], rings[j + 1]
            if len(r0) == 1 and len(r1) == segs:
                for k in range(segs):
                    kn = (k + 1) % segs
                    f = self.bm.faces.new((r0[0], r1[kn], r1[k]))
                    created_faces.append(f)
            elif len(r0) == segs and len(r1) == 1:
                for k in range(segs):
                    kn = (k + 1) % segs
                    f = self.bm.faces.new((r0[k], r0[kn], r1[0]))
                    created_faces.append(f)
            elif len(r0) == segs and len(r1) == segs:
                for k in range(segs):
                    kn = (k + 1) % segs
                    f = self.bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
                    created_faces.append(f)

        for f in created_faces:
            f.material_index = mid
            f.smooth = True
        self.bm.normal_update()
        self._apply_box_uv(created_faces, 0.6)

    def cloth_grid(
        self,
        cx: float,
        cz: float,
        width: float,
        depth: float,
        base_y: float,
        mat: bpy.types.Material,
        nx: int = 24,
        nz: int = 28,
        thickness: float = 0.028,
        drape: float = 0.14,
        wave_amp: float = 0.022,
    ) -> None:
        """Create a soft rumpled duvet / cloth sheet with rounded thickness."""
        mid = self._get_mat_index(mat)
        top_grid = []
        bot_grid = []
        for j in range(nz):
            t = j / (nz - 1)
            row_t = []
            row_b = []
            for i in range(nx):
                u = 2.0 * i / (nx - 1) - 1.0
                x = cx + u * width * 0.5
                z = cz + (t - 0.5) * depth + 0.018 * math.sin(u * 3.5 + t * 2.0)
                side_drop = max(0.0, (abs(u) - 0.91) / 0.09) ** 1.45
                foot_drop = max(0.0, (t - 0.93) / 0.07) ** 1.45
                ripple = (
                    wave_amp * math.sin(t * 9.0 + u * 4.5)
                    + wave_amp * 0.5 * math.cos(t * 15.0 - u * 7.0)
                )
                y_top = base_y - drape * max(side_drop, foot_drop) + ripple
                row_t.append(self.bm.verts.new(g2b(x, y_top, z)))
                row_b.append(self.bm.verts.new(g2b(x, y_top - thickness, z)))
            top_grid.append(row_t)
            bot_grid.append(row_b)

        faces = []
        for j in range(nz - 1):
            for i in range(nx - 1):
                f_top = self.bm.faces.new(
                    (top_grid[j][i], top_grid[j + 1][i], top_grid[j + 1][i + 1], top_grid[j][i + 1])
                )
                f_bot = self.bm.faces.new(
                    (bot_grid[j][i], bot_grid[j][i + 1], bot_grid[j + 1][i + 1], bot_grid[j + 1][i])
                )
                faces.extend((f_top, f_bot))
        # Stitch perimeter rim
        for i in range(nx - 1):
            faces.append(self.bm.faces.new((top_grid[0][i], top_grid[0][i + 1], bot_grid[0][i + 1], bot_grid[0][i])))
            faces.append(self.bm.faces.new((top_grid[-1][i + 1], top_grid[-1][i], bot_grid[-1][i], bot_grid[-1][i + 1])))
        for j in range(nz - 1):
            faces.append(self.bm.faces.new((top_grid[j + 1][0], top_grid[j][0], bot_grid[j][0], bot_grid[j + 1][0])))
            faces.append(self.bm.faces.new((top_grid[j][-1], top_grid[j + 1][-1], bot_grid[j + 1][-1], bot_grid[j][-1])))

        for f in faces:
            f.material_index = mid
            f.smooth = True
        self.bm.normal_update()
        self._apply_box_uv(faces, 0.7)

    def arch_window_frame(
        self,
        cx: float,
        y_bot: float,
        y_spring: float,
        z_face: float,
        width: float,
        depth: float,
        frame_t: float,
        mat_frame: bpy.types.Material,
        mat_glass: bpy.types.Material,
        segs: int = 16,
    ) -> None:
        """Architectural arched café window frame + glass pane facing +Z."""
        hw = width * 0.5
        # Vertical side jambs & bottom sill
        self.box_bounds(cx - hw, cx - hw + frame_t, y_bot, y_spring, z_face - depth, z_face, mat_frame, bevel=0.008)
        self.box_bounds(cx + hw - frame_t, cx + hw, y_bot, y_spring, z_face - depth, z_face, mat_frame, bevel=0.008)
        self.box_bounds(cx - hw - 0.04, cx + hw + 0.04, y_bot - 0.06, y_bot + 0.02, z_face - depth, z_face + 0.07, mat_frame, bevel=0.012)
        # Center mullion & horizontal transom at spring line
        self.box_bounds(cx - 0.025, cx + 0.025, y_bot, y_spring + hw - frame_t, z_face - depth * 0.7, z_face - 0.02, mat_frame)
        self.box_bounds(cx - hw + frame_t, cx + hw - frame_t, y_spring - 0.025, y_spring + 0.025, z_face - depth * 0.7, z_face - 0.02, mat_frame)

        # Curved semicircular arch ring
        r_out = hw
        r_in = hw - frame_t
        mid_f = self._get_mat_index(mat_frame)
        mid_g = self._get_mat_index(mat_glass)
        zf = z_face
        zb = z_face - depth
        zg = z_face - depth * 0.55

        ring_of, ring_ob, ring_if, ring_ib, ring_g = [], [], [], [], []
        for k in range(segs + 1):
            ang = math.pi * (k / segs)
            ca, sa = math.cos(ang), math.sin(ang)
            ring_of.append(self.bm.verts.new(g2b(cx + r_out * ca, y_spring + r_out * sa, zf)))
            ring_ob.append(self.bm.verts.new(g2b(cx + r_out * ca, y_spring + r_out * sa, zb)))
            ring_if.append(self.bm.verts.new(g2b(cx + r_in * ca, y_spring + r_in * sa, zf)))
            ring_ib.append(self.bm.verts.new(g2b(cx + r_in * ca, y_spring + r_in * sa, zb)))
            ring_g.append(self.bm.verts.new(g2b(cx + (r_in + 0.01) * ca, y_spring + (r_in + 0.01) * sa, zg)))

        arch_faces = []
        for k in range(segs):
            arch_faces.append(self.bm.faces.new((ring_of[k], ring_of[k + 1], ring_if[k + 1], ring_if[k])))
            arch_faces.append(self.bm.faces.new((ring_ob[k + 1], ring_ob[k], ring_ib[k], ring_ib[k + 1])))
            arch_faces.append(self.bm.faces.new((ring_of[k + 1], ring_of[k], ring_ob[k], ring_ob[k + 1])))
            arch_faces.append(self.bm.faces.new((ring_if[k], ring_if[k + 1], ring_ib[k + 1], ring_ib[k])))
        for f in arch_faces:
            f.material_index = mid_f
            f.smooth = False

        # Arched glass fan + rectangular lower glass
        g_center = self.bm.verts.new(g2b(cx, y_spring, zg))
        for k in range(segs):
            fg = self.bm.faces.new((g_center, ring_g[k], ring_g[k + 1]))
            fg.material_index = mid_g
            fg.smooth = False
            self.keep_normal_faces.add(fg)
        self.box_bounds(cx - r_in, cx + r_in, y_bot + 0.02, y_spring, zg - 0.01, zg + 0.01, mat_glass)

    def build_object(self, parent: bpy.types.Object | None = None) -> bpy.types.Object:
        recalc_list = [f for f in self.bm.faces if f not in self.keep_normal_faces]
        if recalc_list:
            bmesh.ops.recalc_face_normals(self.bm, faces=recalc_list)
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        mesh.update()
        for m in self.materials:
            mesh.materials.append(m)
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        if parent is not None:
            obj.parent = parent
        return obj


# ==============================================================================
# Reusable Architectural Detail Helpers (AC Units, Recessed Windows, Lanterns)
# ==============================================================================
def add_ac_condenser(
    mb: MeshBuilder,
    center: tuple[float, float, float],
    facing_axis: str,
    m_body: bpy.types.Material,
    m_dark: bpy.types.Material,
    m_metal: bpy.types.Material,
) -> None:
    """Detailed split-AC outdoor condenser box with recessed fan circle & brackets."""
    cx, cy, cz = center
    rot = {"+Z": 0.0, "-Z": 180.0, "+X": 90.0, "-X": -90.0}[facing_axis]
    # Main body 0.82w x 0.56h x 0.30d
    mb.box((cx, cy, cz), (0.82, 0.56, 0.30), m_body, bevel=0.016, rot_y_deg=rot)
    # Recessed dark fan opening + louver grille bars on front
    rad = math.radians(rot)
    fx, fz = math.sin(rad), math.cos(rad)
    rx, rz = math.cos(rad), -math.sin(rad)
    fan_x = cx - rx * 0.14 + fx * 0.155
    fan_z = cz - rz * 0.14 + fz * 0.155
    mb.cylinder((fan_x - fx * 0.02, cy, fan_z - fz * 0.02), (fan_x + fx * 0.012, cy, fan_z + fz * 0.012), 0.21, 0.21, m_dark, segs=18)
    for dy in (-0.14, -0.07, 0.0, 0.07, 0.14):
        mb.box((fan_x + fx * 0.014, cy + dy, fan_z + fz * 0.014), (0.42, 0.016, 0.012), m_metal, rot_y_deg=rot)
    # Wall mounting L-brackets underneath
    for sx in (-0.28, 0.28):
        bx = cx + rx * sx
        bz = cz + rz * sx
        mb.box((bx, cy - 0.30, bz), (0.045, 0.045, 0.34), m_metal, rot_y_deg=rot)


def add_recessed_window(
    mb: MeshBuilder,
    cx: float,
    cy: float,
    cz: float,
    w: float,
    h: float,
    facing: str,
    m_frame: bpy.types.Material,
    m_sill: bpy.types.Material,
    m_pane: bpy.types.Material,
    mullions: int = 2,
    depth: float = 0.16,
    add_header: bool = True,
) -> None:
    """Surface-mounted protruding frame + deeply recessed sash/glass/interior backing."""
    rot = {"+Z": 0.0, "-Z": 180.0, "+X": 90.0, "-X": -90.0}[facing]
    rad = math.radians(rot)
    nx, nz = math.sin(rad), math.cos(rad)
    rx, rz = math.cos(rad), -math.sin(rad)

    def pt(u: float, v: float, d: float) -> tuple[float, float, float]:
        return (cx + rx * u + nx * d, cy + v, cz + rz * u + nz * d)

    hw, hh = w * 0.5, h * 0.5
    ft = 0.065
    # Backing glass / lit interior pane slightly inside wall surface
    mb.box(pt(0.0, 0.0, 0.018), (w - ft * 1.4, h - ft * 1.4, 0.025), m_pane, rot_y_deg=rot)
    # Outer frame surround protruding outward cleanly so window reads with rich depth
    mb.box(pt(-hw + ft * 0.5, 0.0, depth * 0.45), (ft, h, depth), m_frame, bevel=0.008, rot_y_deg=rot)
    mb.box(pt(hw - ft * 0.5, 0.0, depth * 0.45), (ft, h, depth), m_frame, bevel=0.008, rot_y_deg=rot)
    mb.box(pt(0.0, hh - ft * 0.5, depth * 0.45), (w, ft, depth), m_frame, bevel=0.008, rot_y_deg=rot)
    mb.box(pt(0.0, -hh + ft * 0.5, depth * 0.45), (w, ft, depth), m_frame, bevel=0.008, rot_y_deg=rot)
    # Vertical mullions & horizontal sash bar
    for k in range(1, mullions):
        u = -hw + (w * k / mullions)
        mb.box(pt(u, 0.0, depth * 0.38), (0.036, h - ft * 1.5, depth * 0.65), m_frame, rot_y_deg=rot)
    mb.box(pt(0.0, hh * 0.25, depth * 0.36), (w - ft * 1.5, 0.034, depth * 0.60), m_frame, rot_y_deg=rot)
    # Projecting stone sill + optional stone lintel cap
    mb.box(pt(0.0, -hh - 0.045, depth * 0.65), (w + 0.16, 0.085, depth + 0.10), m_sill, bevel=0.014, rot_y_deg=rot)
    if add_header:
        mb.box(pt(0.0, hh + 0.05, depth * 0.52), (w + 0.14, 0.095, depth + 0.05), m_sill, bevel=0.012, rot_y_deg=rot)


# ==============================================================================
# DELIVERABLE 2A: APT A BUILDING (Walkable Floor 1 Room 101 + 4-Story Exterior)
# ==============================================================================
def build_apt_a_building() -> dict:
    reset_scene()
    mlib = MaterialLib()

    # Procedural PBR textures packed into apt_a_building.glb
    img_brick = gen_brick_tex(
        "tex_terracotta_brick",
        base_rgb=(0.56, 0.28, 0.20),
        var_rgb=(0.09, 0.05, 0.04),
        mortar_rgb=(0.68, 0.65, 0.60),
        rows=16,
        cols=8,
        seed=11,
    )
    img_plaster = gen_plaster_tex("tex_cream_plaster", (0.87, 0.82, 0.72), variation=0.055, seed=21)
    img_wood_floor = gen_wood_planks_tex("tex_wood_planks", (0.54, 0.38, 0.24), planks_y=10, joints_x=3, seed=31)
    img_wc_tile = gen_tile_grid_tex(
        "tex_bathroom_tile",
        tile_rgb=(0.86, 0.90, 0.88),
        grout_rgb=(0.58, 0.62, 0.60),
        nx=8,
        ny=8,
        grout_w=0.045,
        seed=41,
    )
    img_chart1 = gen_candlestick_tex("tex_candlestick_chart_1", variant=0)
    img_chart2 = gen_candlestick_tex("tex_candlestick_chart_2", variant=1)

    # Materials
    m_brick = mlib.textured("Mat_TerracottaBrick", img_brick, rough=0.82)
    m_plaster = mlib.textured("Mat_CreamPlaster", img_plaster, rough=0.78)
    m_stone = mlib.solid("Mat_TrimStone", "#cfc4b2", rough=0.72)
    m_concrete = mlib.solid("Mat_ConcretePlinth", "#7b7872", rough=0.86)
    m_roof_tar = mlib.solid("Mat_RoofGravel", "#46494e", rough=0.92)
    m_iron = mlib.solid("Mat_DarkIron", "#262a30", rough=0.45, metal=0.78)
    m_steel = mlib.solid("Mat_GalvSteel", "#9ca4ad", rough=0.35, metal=0.85)
    m_brass = mlib.solid("Mat_Brass", "#d4a64a", rough=0.28, metal=0.92)
    m_chrome = mlib.solid("Mat_Chrome", "#d8dfe6", rough=0.14, metal=0.96)
    m_ac_body = mlib.solid("Mat_ACBody", "#dcdad2", rough=0.52, metal=0.15)
    m_dark_frame = mlib.solid("Mat_WindowFrame", "#2d333a", rough=0.42, metal=0.45)
    m_sign_bg = mlib.solid("Mat_SignboardDark", "#151b26", rough=0.45, metal=0.25)

    # Interior Room 101 materials
    m_floor_wood = mlib.textured("Mat_Room101Floor", img_wood_floor, rough=0.52)
    m_int_wall = mlib.solid("Mat_Room101Wall", "#efe7d8", rough=0.80)
    m_int_dado = mlib.solid("Mat_Room101Dado", "#738882", rough=0.72)
    m_int_ceil = mlib.solid("Mat_Room101Ceiling", "#f4f1ea", rough=0.85)
    m_oak = mlib.solid("Mat_WarmOak", "#8a603e", rough=0.52)
    m_walnut = mlib.solid("Mat_DarkWalnut", "#4a3222", rough=0.46)
    m_door_wood = mlib.solid("Mat_DoorMahogany", "#683c26", rough=0.44)
    m_wc_tile = mlib.textured("Mat_WCTile", img_wc_tile, rough=0.26)
    m_wc_floor = mlib.solid("Mat_WCFloorTile", "#b8c7c4", rough=0.32)
    m_ceramic = mlib.solid("Mat_CeramicWhite", "#f4f6f7", rough=0.15)
    m_water = mlib.solid("Mat_ToiletWater", "#6bb6cc", rough=0.06, alpha=0.72)
    m_mirror = mlib.solid("Mat_BathroomMirror", "#c8dce6", rough=0.05, metal=0.94)
    m_towel = mlib.solid("Mat_BlueTowel", "#3a7ca5", rough=0.88)

    # Bed & furniture materials
    m_mattress = mlib.solid("Mat_Mattress", "#ece4d4", rough=0.84)
    m_duvet = mlib.solid("Mat_DuvetTeal", "#34596b", rough=0.82)
    m_duvet_fold = mlib.solid("Mat_DuvetCream", "#e5dac4", rough=0.84)
    m_pillow = mlib.solid("Mat_Pillow", "#f2ece1", rough=0.86)
    m_rug = mlib.solid("Mat_AreaRug", "#8e4a3b", rough=0.92)
    m_rug_trim = mlib.solid("Mat_AreaRugTrim", "#d6b888", rough=0.88)
    m_chair_mesh = mlib.solid("Mat_ChairMesh", "#242830", rough=0.72)
    m_desk_mat = mlib.solid("Mat_DeskMat", "#1c2026", rough=0.78)
    m_fridge_silver = mlib.solid("Mat_FridgeSilver", "#c6cdd4", rough=0.28, metal=0.82)
    m_counter_top = mlib.solid("Mat_CounterStone", "#dcd6cc", rough=0.34)
    m_noodle_red = mlib.solid("Mat_NoodleRed", "#cc3328", rough=0.48)
    m_noodle_gold = mlib.solid("Mat_NoodleGold", "#e0a224", rough=0.48)
    m_noodle_orange = mlib.solid("Mat_NoodleOrange", "#df6820", rough=0.48)

    # Glass & Emissive lights
    m_clear_glass = mlib.solid("Mat_ClearGlass", "#b8dce8", rough=0.06, metal=0.08, alpha=0.22)
    m_frosted_glass = mlib.solid("Mat_FrostedGlass", "#d8e6ea", rough=0.35, alpha=0.58)
    m_win_warm = mlib.solid("Mat_WindowLitWarm", "#ffd99a", rough=0.14, emit_hex="#ffba66", emit_strength=1.55)
    m_win_cool = mlib.solid("Mat_WindowCoolGlass", "#4d677a", rough=0.10, metal=0.35)
    m_lamp_glow = mlib.solid("Mat_WarmLampGlow", "#fff2d4", rough=0.20, emit_hex="#ffd28a", emit_strength=6.5)
    m_canopy_led = mlib.solid("Mat_CanopyLED", "#fff4dc", rough=0.15, emit_hex="#ffdfa8", emit_strength=5.5)
    m_rgb_cyan = mlib.solid("Mat_PCRGBCyan", "#28e5ff", rough=0.20, emit_hex="#28e5ff", emit_strength=4.5)
    m_rgb_green = mlib.solid("Mat_PCRGBGreen", "#25e880", rough=0.20, emit_hex="#25e880", emit_strength=3.8)
    m_screen1 = mlib.textured("Mat_TradingScreen1", img_chart1, rough=0.14, emit_strength=2.4)
    m_screen2 = mlib.textured("Mat_TradingScreen2", img_chart2, rough=0.14, emit_strength=2.2)
    m_poster_art = mlib.solid("Mat_PosterArt", "#29435c", rough=0.65)
    m_poster_sun = mlib.solid("Mat_PosterSun", "#e68a4c", rough=0.65)

    # Root Empty `AptABuilding` at (0, 0, 0)
    root_empty = bpy.data.objects.new("AptABuilding", None)
    root_empty.empty_display_type = "PLAIN_AXES"
    bpy.context.collection.objects.link(root_empty)

    # ------------------------------------------------------------------
    # 1. EXTERIOR SHELL (Floors 1-4 walls, trim belts, balconies, canopy)
    # ------------------------------------------------------------------
    ext = MeshBuilder("AptA_Exterior")

    # Ground floor outer brick walls (outer thickness 0.14m; inner plaster leaf is 0.08m -> total 0.22m!)
    # Outer bounds: X in [-5.20, +5.20], Z in [-4.60, +4.60], Y in [0.0, 3.20]
    # Concrete plinth trim along base (not crossing doorway X in [-0.85, +0.85]!)
    ext.box_bounds(-5.24, -0.85, 0.0, 0.26, 4.46, 4.64, m_concrete, bevel=0.014)
    ext.box_bounds(0.85, 5.24, 0.0, 0.26, 4.46, 4.64, m_concrete, bevel=0.014)
    ext.box_bounds(-5.24, 5.24, 0.0, 0.26, -4.64, -4.46, m_concrete, bevel=0.014)
    ext.box_bounds(-5.24, -5.06, 0.0, 0.26, -4.64, 4.64, m_concrete, bevel=0.014)
    ext.box_bounds(5.06, 5.24, 0.0, 0.26, -4.64, 4.64, m_concrete, bevel=0.014)

    # Front +Z Floor-1 outer brick wall (Z in [4.46, 4.60]) with exact Doorway & Window openings:
    # Doorway opening: X in [-0.85, +0.85], Y in [0.04, 2.38]
    # Window opening:  X in [+1.50, +3.60], Y in [0.95, 2.35]
    ext.box_bounds(-5.20, -0.85, 0.0, 3.20, 4.46, 4.60, m_brick, uv_scale=0.55)
    ext.box_bounds(-0.85, 0.85, 2.38, 3.20, 4.46, 4.60, m_brick, uv_scale=0.55)
    ext.box_bounds(0.85, 1.50, 0.0, 3.20, 4.46, 4.60, m_brick, uv_scale=0.55)
    ext.box_bounds(1.50, 3.60, 0.0, 0.95, 4.46, 4.60, m_brick, uv_scale=0.55)
    ext.box_bounds(1.50, 3.60, 2.35, 3.20, 4.46, 4.60, m_brick, uv_scale=0.55)
    ext.box_bounds(3.60, 5.20, 0.0, 3.20, 4.46, 4.60, m_brick, uv_scale=0.55)

    # West (-X), East (+X), Back (-Z) Floor-1 outer brick walls
    ext.box_bounds(-5.20, -5.06, 0.0, 3.20, -4.60, 4.60, m_brick, uv_scale=0.55)
    ext.box_bounds(5.06, 5.20, 0.0, 3.20, -4.60, 4.60, m_brick, uv_scale=0.55)
    # Back wall with rear window aperture X in [-1.15, +0.85], Y in [1.25, 2.38]
    ext.box_bounds(-5.20, -1.15, 0.0, 3.20, -4.60, -4.46, m_brick, uv_scale=0.55)
    ext.box_bounds(0.85, 5.20, 0.0, 3.20, -4.60, -4.46, m_brick, uv_scale=0.55)
    ext.box_bounds(-1.15, 0.85, 0.0, 1.25, -4.60, -4.46, m_brick, uv_scale=0.55)
    ext.box_bounds(-1.15, 0.85, 2.38, 3.20, -4.60, -4.46, m_brick, uv_scale=0.55)

    # Doorway stone threshold step (4cm low smooth threshold)
    ext.box_bounds(-0.98, 0.98, 0.0, 0.04, 4.38, 4.82, m_stone, bevel=0.012)
    # Exterior decorative front entrance frame pilasters
    ext.box_bounds(-1.02, -0.85, 0.04, 2.50, 4.36, 4.66, m_walnut, bevel=0.012)
    ext.box_bounds(0.85, 1.02, 0.04, 2.50, 4.36, 4.66, m_walnut, bevel=0.012)
    ext.box_bounds(-1.05, 1.05, 2.38, 2.54, 4.36, 4.68, m_walnut, bevel=0.014)

    # Room 101 Front Window outer frame, mullions & protruding stone sill (X in [+1.50, +3.60], Y in [0.95, 2.35])
    ext.box_bounds(1.42, 3.68, 0.87, 0.96, 4.32, 4.74, m_stone, bevel=0.016)
    ext.box_bounds(1.44, 3.66, 2.35, 2.46, 4.42, 4.68, m_stone, bevel=0.014)
    ext.box_bounds(1.50, 1.57, 0.95, 2.35, 4.38, 4.61, m_dark_frame, bevel=0.008)
    ext.box_bounds(3.53, 3.60, 0.95, 2.35, 4.38, 4.61, m_dark_frame, bevel=0.008)
    ext.box_bounds(1.50, 3.60, 2.28, 2.35, 4.38, 4.61, m_dark_frame, bevel=0.008)
    ext.box_bounds(1.50, 3.60, 0.95, 1.01, 4.38, 4.61, m_dark_frame, bevel=0.008)
    ext.box_bounds(2.52, 2.58, 0.95, 2.35, 4.43, 4.56, m_dark_frame)
    ext.box_bounds(1.50, 3.60, 1.92, 1.97, 4.43, 4.56, m_dark_frame)

    # Rear Room 101 Window frame & sill
    ext.box_bounds(-1.22, 0.92, 1.18, 1.26, -4.72, -4.34, m_stone, bevel=0.014)
    ext.box_bounds(-1.15, -1.09, 1.25, 2.38, -4.60, -4.38, m_dark_frame)
    ext.box_bounds(0.79, 0.85, 1.25, 2.38, -4.60, -4.38, m_dark_frame)
    ext.box_bounds(-1.15, 0.85, 2.32, 2.38, -4.60, -4.38, m_dark_frame)
    ext.box_bounds(-0.18, -0.12, 1.25, 2.38, -4.55, -4.43, m_dark_frame)

    # Overhanging Entrance Canopy over Room 101 doorway + warm downlight
    ext.box_bounds(-1.38, 1.38, 2.50, 2.64, 4.58, 5.68, m_iron, bevel=0.018)
    ext.box_bounds(-1.28, 1.28, 2.47, 2.51, 4.72, 5.56, m_concrete)
    # Recessed glowing LED downlight strip under canopy
    ext.box_bounds(-0.92, 0.92, 2.45, 2.48, 4.90, 5.14, m_canopy_led)
    # Angled steel corbel brackets under canopy (cleanly clear of signboard face!)
    for sx in (-1.16, 1.16):
        ext.cylinder((sx, 2.04, 4.62), (sx, 2.52, 5.42), 0.026, 0.026, m_iron, segs=10)
        ext.box((sx, 2.04, 4.63), (0.10, 0.14, 0.04), m_iron, bevel=0.008)

    # Prominent Dark Signboard Frame above awning (for world-builder "NHÀ TRỌ KHU A — PHÒNG 101")
    # Cleanly below Floor-2 cornice & between Floor-2 balconies: X in [-2.28, +2.28], Y in [2.68, 3.30], Z in [4.62, 4.84]
    ext.box_bounds(-2.28, 2.28, 2.68, 3.30, 4.62, 4.78, m_sign_bg, bevel=0.016)
    # Raised perimeter border molding
    ext.box_bounds(-2.30, 2.30, 3.24, 3.33, 4.62, 4.86, m_iron, bevel=0.012)
    ext.box_bounds(-2.30, 2.30, 2.65, 2.74, 4.62, 4.86, m_iron, bevel=0.012)
    ext.box_bounds(-2.30, -2.21, 2.65, 3.33, 4.62, 4.86, m_iron, bevel=0.012)
    ext.box_bounds(2.21, 2.30, 2.65, 3.33, 4.62, 4.86, m_iron, bevel=0.012)
    # 3 gooseneck accent floodlights along top of signboard (cleanly between Floor-2 balconies!)
    for lx in (-1.50, 0.0, 1.50):
        ext.cylinder((lx, 3.33, 4.76), (lx, 3.45, 5.06), 0.018, 0.018, m_iron, segs=10)
        ext.cylinder((lx, 3.45, 5.06), (lx, 3.32, 5.10), 0.038, 0.090, m_iron, segs=14)
        ext.cylinder((lx, 3.32, 5.10), (lx, 3.30, 5.10), 0.070, 0.070, m_canopy_led, segs=12)

    # Exterior brass mailbox bank & room plaque beside doorway
    ext.box_bounds(-1.72, -1.16, 1.18, 1.72, 4.60, 4.78, m_iron, bevel=0.014)
    for r in range(2):
        for c in range(2):
            mx = -1.58 + c * 0.27
            my = 1.32 + r * 0.25
            ext.box((mx, my, 4.79), (0.22, 0.19, 0.016), m_steel, bevel=0.004)
            ext.box((mx, my + 0.055, 4.805), (0.14, 0.018, 0.01), m_iron)
    # Brass "101" plaque by door
    ext.box((-1.15, 1.98, 4.63), (0.26, 0.14, 0.024), m_brass, bevel=0.006)

    # Floor-1 outer brick collar up to Y = 3.40 (matching Floor 2 start cleanly)
    ext.box_bounds(-5.20, 5.20, 3.20, 3.40, -4.60, 4.60, m_brick, uv_scale=0.55)

    # Upper Floors 2, 3, 4 core massing (Y in [3.40, 12.55], warm cream plaster)
    ext.box_bounds(-5.20, 5.20, 3.40, 12.55, -4.60, 4.60, m_plaster, uv_scale=0.35)

    # Terracotta brick vertical corner pilasters wrapping all 4 corners on Upper Floors 2-4 ONLY (never intruding inside Room 101!)
    for sx in (-1, 1):
        for sz in (-1, 1):
            px0 = -5.26 if sx < 0 else 4.74
            px1 = -4.74 if sx < 0 else 5.26
            pz0 = -4.66 if sz < 0 else 4.14
            pz1 = -4.14 if sz < 0 else 4.66
            ext.box_bounds(px0, px1, 3.40, 12.55, pz0, pz1, m_brick, bevel=0.016, uv_scale=0.55)

    # Stepped architectural stone floor trim belts at Y = 3.40, 6.45, 9.50, 12.55
    for belt_y, thick, proj in [(3.40, 0.22, 0.14), (6.45, 0.16, 0.10), (9.50, 0.16, 0.10), (12.55, 0.26, 0.22)]:
        ext.box_bounds(
            -5.20 - proj,
            5.20 + proj,
            belt_y - thick * 0.5,
            belt_y + thick * 0.5,
            -4.60 - proj,
            4.60 + proj,
            m_stone,
            bevel=0.022,
        )

    # Front +Z Upper Floors 2-4: Projecting Balconies (Left & Right) + Center Recessed Windows
    rng = random.Random(101)
    for fl_idx, y_base in enumerate([3.40, 6.45, 9.50]):
        # Center double window
        pane_c = m_win_warm if fl_idx in (0, 2) else m_win_cool
        add_recessed_window(ext, 0.0, y_base + 1.62, 4.60, 2.00, 1.52, "+Z", m_dark_frame, m_stone, pane_c, mullions=2)

        # Left (-3.50) and Right (+3.50) Projecting Balconies (cleanly clear of center signboard!)
        for side_idx, bx in enumerate((-3.50, 3.50)):
            bw = 2.26
            bd = 0.88
            # Balcony floor slab + edge drip molding
            ext.box_bounds(bx - bw * 0.5, bx + bw * 0.5, y_base - 0.02, y_base + 0.16, 4.56, 4.60 + bd, m_stone, bevel=0.018)
            # Corner metal railing posts
            rail_h = 1.02
            y_r0 = y_base + 0.16
            y_r1 = y_r0 + rail_h
            for rx in (bx - bw * 0.5 + 0.05, bx + bw * 0.5 - 0.05):
                ext.box((rx, (y_r0 + y_r1) * 0.5, 4.60 + bd - 0.05), (0.055, rail_h, 0.055), m_iron, bevel=0.008)
                ext.box((rx, (y_r0 + y_r1) * 0.5, 4.66), (0.045, rail_h, 0.045), m_iron)
                # Side top & bottom rails
                ext.box((rx, y_r1, 4.60 + bd * 0.5), (0.048, 0.048, bd - 0.06), m_iron, bevel=0.006)
                ext.box((rx, y_r0 + 0.10, 4.60 + bd * 0.5), (0.032, 0.032, bd - 0.06), m_iron)
                # Side pickets
                for pk in range(1, 5):
                    pz = 4.66 + pk * (bd - 0.12) / 5.0
                    ext.box((rx, (y_r0 + y_r1) * 0.5, pz), (0.018, rail_h - 0.10, 0.018), m_iron)
            # Front top handrail (warm wood cap + iron rail) & bottom rail
            ext.box((bx, y_r1 + 0.015, 4.60 + bd - 0.05), (bw - 0.04, 0.055, 0.072), m_walnut, bevel=0.010)
            ext.box((bx, y_r0 + 0.10, 4.60 + bd - 0.05), (bw - 0.08, 0.032, 0.032), m_iron)
            # Front vertical pickets
            n_pickets = 13
            for pk in range(1, n_pickets):
                px = (bx - bw * 0.5 + 0.08) + pk * (bw - 0.16) / n_pickets
                ext.box((px, (y_r0 + y_r1) * 0.5, 4.60 + bd - 0.05), (0.018, rail_h - 0.10, 0.018), m_iron)
            # Recessed balcony sliding door + warm/cool lit glass
            pane_b = m_win_warm if ((fl_idx + side_idx) % 2 == 0) else m_win_cool
            add_recessed_window(
                ext,
                bx,
                y_base + 1.24,
                4.60,
                1.86,
                2.12,
                "+Z",
                m_dark_frame,
                m_stone,
                pane_b,
                mullions=2,
                depth=0.14,
                add_header=True,
            )
            # Realistic exterior AC condenser sitting on balcony or mounted beside it
            if (fl_idx + side_idx) % 2 == 1:
                ac_x = bx + (0.68 if side_idx == 1 else -0.68)
                add_ac_condenser(ext, (ac_x, y_base + 0.48, 4.82), "+Z", m_ac_body, m_iron, m_steel)

        # Side walls (-X and +X): 3 recessed windows per upper floor
        for side_face, x_wall in [("-X", -5.20), ("+X", 5.20)]:
            for wz in (-2.65, 0.0, 2.65):
                pane_s = m_win_warm if rng.random() < 0.45 else m_win_cool
                add_recessed_window(ext, x_wall, y_base + 1.60, wz, 1.48, 1.44, side_face, m_dark_frame, m_stone, pane_s, mullions=2)
            # Wall-mounted exterior AC unit on side wall
            if fl_idx in (0, 2):
                ac_out = x_wall + (0.18 if side_face == "+X" else -0.18)
                add_ac_condenser(ext, (ac_out, y_base + 0.85, 1.35), side_face, m_ac_body, m_iron, m_steel)

        # Back wall (-Z): 3 recessed windows per upper floor
        for wx in (-3.15, 0.0, 3.15):
            pane_bk = m_win_warm if rng.random() < 0.4 else m_win_cool
            add_recessed_window(ext, wx, y_base + 1.60, -4.60, 1.65, 1.44, "-Z", m_dark_frame, m_stone, pane_bk, mullions=2)

    # Vertical exterior rainwater downspouts on front-left & back-right corners
    for dx, dz in [(-4.88, 4.66), (4.88, -4.66)]:
        ext.cylinder((dx, 0.25, dz), (dx, 12.60, dz), 0.055, 0.055, m_iron, segs=12)
        for cy in (2.2, 5.4, 8.4, 11.4):
            ext.box((dx, cy, dz - (0.04 if dz > 0 else -0.04)), (0.14, 0.05, 0.10), m_iron)

    # Roof Parapet & Rooftop Equipment (Y in [12.55, 15.15])
    # Tar gravel roof deck
    ext.box_bounds(-4.92, 4.92, 12.48, 12.64, -4.32, 4.32, m_roof_tar)
    # 4 perimeter parapet walls + beveled stone coping
    p_h = 13.26
    ext.box_bounds(-5.20, 5.20, 12.55, p_h, 4.30, 4.60, m_plaster)
    ext.box_bounds(-5.20, 5.20, 12.55, p_h, -4.60, -4.30, m_plaster)
    ext.box_bounds(-5.20, -4.90, 12.55, p_h, -4.30, 4.30, m_plaster)
    ext.box_bounds(4.90, 5.20, 12.55, p_h, -4.30, 4.30, m_plaster)
    # Parapet coping caps
    ext.box_bounds(-5.26, 5.26, p_h, p_h + 0.10, 4.24, 4.66, m_stone, bevel=0.016)
    ext.box_bounds(-5.26, 5.26, p_h, p_h + 0.10, -4.66, -4.24, m_stone, bevel=0.016)
    ext.box_bounds(-5.26, -4.84, p_h, p_h + 0.10, -4.24, 4.24, m_stone, bevel=0.016)
    ext.box_bounds(4.84, 5.26, p_h, p_h + 0.10, -4.24, 4.24, m_stone, bevel=0.016)

    # Rooftop Staircase Penthouse Access Hut
    ext.box_bounds(-4.15, -1.75, 12.64, 14.68, -3.55, -1.25, m_plaster, bevel=0.02)
    ext.box_bounds(-4.30, -1.60, 14.68, 14.84, -3.70, -1.10, m_concrete, bevel=0.02)
    ext.box_bounds(-3.38, -2.42, 12.66, 14.42, -1.25, -1.19, m_iron, bevel=0.01)

    # Elevated Cylindrical Stainless-Steel Water Tank on Steel Frame
    wt_x, wt_z = 2.45, -2.05
    for lx in (-0.65, 0.65):
        for lz in (-0.65, 0.65):
            ext.box((wt_x + lx, 13.15, wt_z + lz), (0.08, 1.04, 0.08), m_iron)
    ext.box((wt_x, 13.68, wt_z), (1.46, 0.10, 1.46), m_iron, bevel=0.01)
    ext.cylinder((wt_x, 13.73, wt_z), (wt_x, 14.98, wt_z), 0.72, 0.72, m_steel, segs=24)
    ext.cylinder((wt_x, 14.98, wt_z), (wt_x, 15.16, wt_z), 0.72, 0.22, m_steel, segs=24)
    ext.cylinder((wt_x + 0.42, 12.64, wt_z + 0.42), (wt_x + 0.42, 13.76, wt_z + 0.42), 0.045, 0.045, m_iron, segs=10)

    # Rooftop Industrial HVAC Box + Duct Elbow + TV Antenna Mast
    ext.box_bounds(1.25, 3.25, 12.64, 13.75, 0.95, 2.35, m_ac_body, bevel=0.025)
    ext.box_bounds(1.45, 3.05, 13.75, 13.92, 1.15, 2.15, m_iron, bevel=0.014)
    ext.box_bounds(0.55, 1.25, 12.95, 13.45, 1.38, 1.88, m_steel, bevel=0.015)
    ext.box_bounds(0.55, 0.98, 12.64, 12.95, 1.38, 1.88, m_steel, bevel=0.015)
    # Antenna mast
    ext.cylinder((-3.6, 14.84, -3.1), (-3.6, 16.75, -3.1), 0.028, 0.014, m_steel, segs=8)
    ext.cylinder((-4.2, 16.30, -3.1), (-3.0, 16.30, -3.1), 0.012, 0.012, m_steel, segs=6)
    ext.cylinder((-4.0, 16.58, -3.1), (-3.2, 16.58, -3.1), 0.012, 0.012, m_steel, segs=6)

    ext.build_object(parent=root_empty)

    # ------------------------------------------------------------------
    # 2. TRANSPARENT WINDOWS GLASS (Separate mesh so sunlight enters Room 101!)
    # ------------------------------------------------------------------
    glass = MeshBuilder("AptA_Room101_Glass")
    # Front large Room 101 window clear glass pane
    glass.box_bounds(1.56, 3.54, 1.00, 2.29, 4.485, 4.505, m_clear_glass)
    # Rear Room 101 window clear glass pane
    glass.box_bounds(-1.10, 0.80, 1.28, 2.33, -4.505, -4.485, m_clear_glass)
    # Frosted upper transom strip above WC partition walls (Y in [2.72, 3.04])
    glass.box_bounds(-4.96, -2.22, 2.72, 3.04, 0.83, 0.87, m_frosted_glass)
    glass.box_bounds(-2.29, -2.25, 2.72, 3.04, 0.85, 4.36, m_frosted_glass)
    glass.build_object(parent=root_empty)

    # ------------------------------------------------------------------
    # 3. WALKABLE FLOOR 1 — ROOM 101 INTERIOR SHELL & SWUNG-OPEN DOOR
    # ------------------------------------------------------------------
    shell = MeshBuilder("AptA_Room101_Shell")
    # Wood plank floor at Y = 0.04 (slab 0.00..0.04)
    shell.box_bounds(-5.06, 5.06, 0.00, 0.04, -4.46, 4.46, m_floor_wood, uv_scale=0.52)
    # Plaster ceiling at Y = 3.05 (slab 3.05..3.22)
    shell.box_bounds(-5.06, 5.06, 3.05, 3.22, -4.46, 4.46, m_int_ceil)

    # Interior plaster wall finish leaves (0.08m thick -> interior clear bounds: X in [-4.98, +4.98], Z in [-4.38, +4.38])
    # Front +Z interior leaf (Z in [4.38, 4.46]) matching doorway & front window cutouts
    shell.box_bounds(-4.98, -0.85, 0.04, 3.05, 4.38, 4.46, m_int_wall)
    shell.box_bounds(-0.85, 0.85, 2.38, 3.05, 4.38, 4.46, m_int_wall)
    shell.box_bounds(0.85, 1.50, 0.04, 3.05, 4.38, 4.46, m_int_wall)
    shell.box_bounds(1.50, 3.60, 0.04, 0.95, 4.38, 4.46, m_int_wall)
    shell.box_bounds(1.50, 3.60, 2.35, 3.05, 4.38, 4.46, m_int_wall)
    shell.box_bounds(3.60, 4.98, 0.04, 3.05, 4.38, 4.46, m_int_wall)
    # West, East, Back interior wall leaves
    shell.box_bounds(-5.06, -4.98, 0.04, 3.05, -4.38, 4.38, m_int_wall)
    shell.box_bounds(4.98, 5.06, 0.04, 3.05, -4.38, 4.38, m_int_wall)
    shell.box_bounds(-4.98, -1.15, 0.04, 3.05, -4.46, -4.38, m_int_wall)
    shell.box_bounds(0.85, 4.98, 0.04, 3.05, -4.46, -4.38, m_int_wall)
    shell.box_bounds(-1.15, 0.85, 0.04, 1.25, -4.46, -4.38, m_int_wall)
    shell.box_bounds(-1.15, 0.85, 2.38, 3.05, -4.46, -4.38, m_int_wall)

    # Cozy sage-grey dado wainscoting lower band + oak baseboards + crown molding inside main room
    # East wall
    shell.box_bounds(4.955, 4.98, 0.14, 1.04, -4.36, 4.36, m_int_dado)
    shell.box_bounds(4.94, 4.98, 1.02, 1.07, -4.36, 4.36, m_oak, bevel=0.006)
    shell.box_bounds(4.94, 4.98, 0.04, 0.15, -4.36, 4.36, m_walnut, bevel=0.006)
    shell.box_bounds(4.93, 4.98, 2.97, 3.05, -4.36, 4.36, m_int_ceil, bevel=0.008)
    # Back wall
    shell.box_bounds(-4.96, 4.96, 0.14, 1.04, -4.38, -4.355, m_int_dado)
    shell.box_bounds(-4.96, 4.96, 1.02, 1.07, -4.38, -4.34, m_oak, bevel=0.006)
    shell.box_bounds(-4.96, 4.96, 0.04, 0.15, -4.38, -4.34, m_walnut, bevel=0.006)
    shell.box_bounds(-4.96, 4.96, 2.97, 3.05, -4.38, -4.33, m_int_ceil, bevel=0.008)
    # West wall (outside WC: Z in [-4.36, +0.78])
    shell.box_bounds(-4.98, -4.955, 0.14, 1.04, -4.36, 0.78, m_int_dado)
    shell.box_bounds(-4.98, -4.94, 1.02, 1.07, -4.36, 0.78, m_oak, bevel=0.006)
    shell.box_bounds(-4.98, -4.94, 0.04, 0.15, -4.36, 0.78, m_walnut, bevel=0.006)
    shell.box_bounds(-4.98, -4.93, 2.97, 3.05, -4.36, 4.36, m_int_ceil, bevel=0.008)
    # Front wall baseboards & dado (clear of doorway [-0.85, +0.85] and WC [-4.98, -2.20])
    shell.box_bounds(-2.20, -0.96, 0.04, 0.15, 4.34, 4.38, m_walnut, bevel=0.006)
    shell.box_bounds(0.96, 4.96, 0.04, 0.15, 4.34, 4.38, m_walnut, bevel=0.006)
    shell.box_bounds(0.96, 4.96, 0.14, 0.90, 4.355, 4.38, m_int_dado)
    shell.box_bounds(-4.96, 4.96, 2.97, 3.05, 4.33, 4.38, m_int_ceil, bevel=0.008)

    # Interior wood windowsill on Room 101 front window
    shell.box_bounds(1.44, 3.66, 0.90, 0.96, 4.24, 4.44, m_oak, bevel=0.012)

    # Recessed Wooden Entry Door — SWUNG OPEN INWARD (hinged at left interior jamb (-0.85, 0.04, 4.36))
    # Swung 154 deg inward toward left interior front wall so doorway [-0.85, +0.85] & center are 100% open!
    door_w = 0.88
    door_h = 2.31
    door_t = 0.055
    hinge_x, hinge_z = -0.86, 4.34
    ang_deg = 152.0  # Points from (-0.86, 4.34) toward (-1.64, 3.93)
    ang = math.radians(ang_deg)
    # Center of door leaf along direction (cos(ang), -sin(ang))? Let's compute directly in Godot XZ:
    # At 0 deg door goes +X from hinge; rotating +152 deg CCW in Godot XZ puts it toward (-X, -Z) (inward-left!)
    dir_x = math.cos(ang)       # -0.883
    dir_z = -math.sin(ang)      # -0.469
    d_cx = hinge_x + dir_x * (door_w * 0.5)
    d_cz = hinge_z + dir_z * (door_w * 0.5)
    shell.box((d_cx, 0.04 + door_h * 0.5, d_cz), (door_w, door_h, door_t), m_door_wood, bevel=0.010, rot_y_deg=ang_deg)
    # Raised decorative door panels (both sides) + brass lever handle
    norm_x, norm_z = -dir_z, dir_x
    for side in (-1.0, 1.0):
        for py, ph in [(0.62, 0.72), (1.62, 0.86)]:
            shell.box(
                (d_cx + norm_x * side * 0.028, 0.04 + py, d_cz + norm_z * side * 0.028),
                (door_w * 0.68, ph, 0.014),
                m_walnut,
                bevel=0.005,
                rot_y_deg=ang_deg,
            )
        # Brass door lever near free edge
        hx = hinge_x + dir_x * (door_w - 0.11) + norm_x * side * 0.055
        hz = hinge_z + dir_z * (door_w - 0.11) + norm_z * side * 0.055
        shell.box((hx, 1.04, hz), (0.12, 0.026, 0.024), m_brass, bevel=0.006, rot_y_deg=ang_deg)
    # Metal hinges
    for hy in (0.35, 1.20, 2.05):
        shell.cylinder((hinge_x, hy - 0.045, hinge_z), (hinge_x, hy + 0.045, hinge_z), 0.014, 0.014, m_iron, segs=10)

    # Cozy Ceiling Pendant Lamp in center of Room 101 at (0.0, 2.66..3.05, 0.35)
    shell.cylinder((0.0, 3.02, 0.35), (0.0, 3.05, 0.35), 0.09, 0.09, m_iron, segs=16)
    shell.cylinder((0.0, 2.74, 0.35), (0.0, 3.02, 0.35), 0.012, 0.012, m_iron, segs=10)
    shell.cylinder((0.0, 2.62, 0.35), (0.0, 2.76, 0.35), 0.28, 0.09, m_iron, segs=24)
    shell.cylinder((0.0, 2.61, 0.35), (0.0, 2.65, 0.35), 0.24, 0.24, m_lamp_glow, segs=20)
    # Second subtle warm lamp over desk zone
    shell.cylinder((2.25, 2.98, -2.80), (2.25, 3.05, -2.80), 0.14, 0.14, m_iron, segs=16)
    shell.cylinder((2.25, 2.96, -2.80), (2.25, 2.985, -2.80), 0.11, 0.11, m_lamp_glow, segs=16)

    # Woven Area Rug in center of Room 101 (flat 1cm thick, totally walkable)
    shell.box_bounds(-1.35, 1.35, 0.04, 0.052, -0.75, 1.25, m_rug, bevel=0.004)
    shell.box_bounds(-1.26, 1.26, 0.052, 0.055, -0.66, -0.60, m_rug_trim)
    shell.box_bounds(-1.26, 1.26, 0.052, 0.055, 1.10, 1.16, m_rug_trim)

    # Wall art poster framed on Back wall left of desk
    shell.box((-2.25, 1.72, -4.36), (0.86, 1.12, 0.04), m_walnut, bevel=0.008)
    shell.box((-2.25, 1.72, -4.342), (0.76, 1.00, 0.012), m_poster_art)
    shell.cylinder((-2.25, 1.82, -4.335), (-2.25, 1.82, -4.326), 0.18, 0.18, m_poster_sun, segs=20)

    shell.build_object(parent=root_empty)

    # ------------------------------------------------------------------
    # 4. ROOM 101 FURNITURE — BED & NIGHTSTAND at (-3.2, 0.04, -2.1)
    # ------------------------------------------------------------------
    bed = MeshBuilder("AptA_Room101_Bed")
    bx, bz = -3.20, -2.10
    # Wooden frame + 4 tapered legs + slatted headboard
    bed.box((bx, 0.30, bz), (1.56, 0.14, 2.20), m_oak, bevel=0.018)
    for lx in (bx - 0.70, bx + 0.70):
        for lz in (bz - 1.02, bz + 1.02):
            bed.cylinder((lx, 0.04, lz), (lx, 0.26, lz), 0.032, 0.048, m_walnut, segs=12)
    # Headboard against back side (Z = -3.22)
    bed.box((bx, 0.68, bz - 1.12), (1.62, 0.96, 0.08), m_oak, bevel=0.02)
    for hy in (0.56, 0.78, 0.98):
        bed.box((bx, hy, bz - 1.075), (1.46, 0.08, 0.025), m_walnut, bevel=0.006)
    # Plush beveled mattress (Y in [0.36, 0.58])
    bed.box((bx, 0.47, bz + 0.02), (1.48, 0.22, 2.08), m_mattress, bevel=0.065, bevel_segs=3, smooth=True)
    # Rumpled woven duvet blanket draped naturally over lower 72% of bed (cleanly above mattress top 0.58!)
    bed.cloth_grid(bx, bz + 0.34, width=1.66, depth=1.58, base_y=0.648, mat=m_duvet, nx=20, nz=24, thickness=0.030, drape=0.08, wave_amp=0.014)
    # Turned-down top fold of duvet
    bed.cloth_grid(bx, bz - 0.36, width=1.60, depth=0.34, base_y=0.666, mat=m_duvet_fold, nx=18, nz=10, thickness=0.024, drape=0.04, wave_amp=0.009)
    # 2 plump beveled pillows propped slightly at headboard
    bed.box((bx - 0.36, 0.65, bz - 0.76), (0.64, 0.16, 0.44), m_pillow, bevel=0.065, bevel_segs=3, rot_y_deg=-6.0, rot_x_deg=12.0, smooth=True)
    bed.box((bx + 0.36, 0.65, bz - 0.74), (0.64, 0.16, 0.44), m_pillow, bevel=0.065, bevel_segs=3, rot_y_deg=8.0, rot_x_deg=14.0, smooth=True)

    # Nightstand beside bed at (-4.48, 0.04, -2.82) + glowing warm bedside lamp
    nx, nz = -4.48, -2.82
    bed.box((nx, 0.32, nz), (0.56, 0.52, 0.50), m_oak, bevel=0.016)
    bed.box((nx, 0.59, nz), (0.60, 0.04, 0.54), m_walnut, bevel=0.010)
    # 2 drawer fronts + brass pulls
    for dy in (0.20, 0.42):
        bed.box((nx, dy, nz + 0.255), (0.48, 0.17, 0.02), m_walnut, bevel=0.006)
        bed.cylinder((nx - 0.05, dy, nz + 0.28), (nx + 0.05, dy, nz + 0.28), 0.012, 0.012, m_brass, segs=10)
    # Bedside table lamp (turned ceramic base + glowing warm fabric shade)
    bed.lathe(
        (nx + 0.04, 0.61, nz - 0.04),
        [(0.08, 0.0), (0.09, 0.04), (0.065, 0.14), (0.045, 0.21), (0.025, 0.24)],
        m_ceramic,
        segs=18,
    )
    bed.cylinder((nx + 0.04, 0.82, nz - 0.04), (nx + 0.04, 1.05, nz - 0.04), 0.155, 0.115, m_lamp_glow, segs=22)

    bed.build_object(parent=root_empty)

    # ------------------------------------------------------------------
    # 5. ROOM 101 FURNITURE — TRADING PC DESK SETUP at (+2.2, 0.04, -2.7)
    # ------------------------------------------------------------------
    desk = MeshBuilder("AptA_Room101_TradingDesk")
    # Main wide desk along rear wall: X in [+1.15, +3.75], Z in [-3.72, -2.84]
    # Plus right L-return wing: X in [+3.05, +3.75], Z in [-2.84, -1.96]
    desk.box_bounds(1.15, 3.75, 0.74, 0.79, -3.72, -2.84, m_walnut, bevel=0.014)
    desk.box_bounds(3.05, 3.75, 0.74, 0.79, -2.84, -1.96, m_walnut, bevel=0.014)
    # Steel legs & crossbars
    for lx in (1.22, 3.68):
        desk.box((lx, 0.39, -3.65), (0.055, 0.70, 0.055), m_iron, bevel=0.008)
        desk.box((lx, 0.39, -2.92), (0.055, 0.70, 0.055), m_iron, bevel=0.008)
        desk.box((lx, 0.14, -3.28), (0.04, 0.04, 0.74), m_iron)
    desk.box((3.68, 0.39, -2.04), (0.055, 0.70, 0.055), m_iron, bevel=0.008)
    desk.box((3.12, 0.39, -2.04), (0.055, 0.70, 0.055), m_iron, bevel=0.008)
    # Under-desk drawer cabinet under L-corner
    desk.box_bounds(3.12, 3.66, 0.08, 0.73, -2.78, -2.14, m_iron, bevel=0.014)
    for dy in (0.22, 0.42, 0.60):
        desk.box((3.105, dy, -2.46), (0.02, 0.15, 0.56), m_dark_frame, bevel=0.004)
        desk.box((3.085, dy, -2.46), (0.018, 0.02, 0.16), m_steel)

    # Large dark stitched desk mat
    desk.box_bounds(1.42, 2.98, 0.79, 0.798, -3.52, -2.90, m_desk_mat, bevel=0.003)

    # Dual Widescreen Trading Monitors (27" angled cleanly toward trader at +Z!)
    def add_monitor(mcx: float, mcz: float, yaw_deg: float, screen_mat: bpy.types.Material) -> None:
        mw, mh = 0.68, 0.39
        my = 1.12
        # Stand base + riser neck
        desk.box((mcx, 0.802, mcz - 0.05), (0.24, 0.022, 0.18), m_iron, bevel=0.006, rot_y_deg=yaw_deg)
        desk.box((mcx, 0.96, mcz - 0.08), (0.06, 0.32, 0.04), m_iron, bevel=0.006, rot_y_deg=yaw_deg)
        # Monitor bezel chassis
        desk.box((mcx, my, mcz), (mw, mh, 0.036), m_iron, bevel=0.008, rot_y_deg=yaw_deg)
        # Exact [0..1] UV-mapped glowing candlestick display quad slightly in front of bezel!
        rad = math.radians(yaw_deg)
        rx, rz = math.cos(rad), -math.sin(rad)
        nx, nz = math.sin(rad), math.cos(rad)
        sw, sh = mw * 0.47, mh * 0.45
        d_off = 0.021
        p0 = (mcx - rx * sw + nx * d_off, my - sh, mcz - rz * sw + nz * d_off)
        p1 = (mcx + rx * sw + nx * d_off, my - sh, mcz + rz * sw + nz * d_off)
        p2 = (mcx + rx * sw + nx * d_off, my + sh, mcz + rz * sw + nz * d_off)
        p3 = (mcx - rx * sw + nx * d_off, my + sh, mcz - rz * sw + nz * d_off)
        desk.quad_uv(p0, p1, p2, p3, screen_mat)

    add_monitor(1.88, -3.48, yaw_deg=12.0, screen_mat=m_screen1)
    add_monitor(2.60, -3.44, yaw_deg=-15.0, screen_mat=m_screen2)

    # Mechanical Keyboard (angled wedge + rows of crisp dark keycaps + cyan underglow)
    desk.box((2.16, 0.812, -3.04), (0.44, 0.024, 0.145), m_iron, bevel=0.006, rot_y_deg=3.0)
    desk.box((2.16, 0.802, -3.04), (0.45, 0.006, 0.152), m_rgb_cyan, rot_y_deg=3.0)
    for r in range(4):
        for c in range(13):
            kx = 1.98 + c * 0.030
            kz = -3.09 + r * 0.031
            desk.box((kx, 0.828, kz), (0.023, 0.012, 0.023), m_dark_frame, bevel=0.002)
    # Ergonomic mouse
    desk.box((2.58, 0.816, -3.03), (0.068, 0.034, 0.115), m_iron, bevel=0.015, bevel_segs=2, rot_y_deg=-8.0, smooth=True)
    desk.box((2.58, 0.834, -3.06), (0.010, 0.008, 0.024), m_rgb_cyan, rot_y_deg=-8.0)

    # PC Tower on right end of desk with subtle cyan/emerald RGB fan rings
    px, pz = 3.44, -3.26
    desk.box((px, 1.03, pz), (0.24, 0.48, 0.46), m_iron, bevel=0.014)
    # Glowing RGB front intake strip & side case fans facing left (-X)
    desk.box((px, 1.03, pz + 0.232), (0.18, 0.40, 0.012), m_dark_frame)
    for fy in (0.90, 1.03, 1.16):
        desk.cylinder((px, fy, pz + 0.235), (px, fy, pz + 0.244), 0.055, 0.055, m_rgb_cyan, segs=16)
        desk.cylinder((px, fy, pz + 0.238), (px, fy, pz + 0.246), 0.036, 0.036, m_iron, segs=14)
    # Side glowing GPU accent bar facing -X
    desk.box((px - 0.123, 1.02, pz), (0.010, 0.032, 0.26), m_rgb_green)
    # Ceramic coffee mug on desk
    desk.cylinder((1.48, 0.79, -3.06), (1.48, 0.89, -3.06), 0.044, 0.046, m_ceramic, segs=16)

    # Ergonomic Office Chair tucked slightly aside at (+1.92, 0.04, -2.30), rotated 24 deg
    chx, chz = 1.92, -2.30
    ch_yaw = 24.0
    # 5-star caster wheel base
    desk.cylinder((chx, 0.10, chz), (chx, 0.44, chz), 0.034, 0.030, m_chrome, segs=14)
    for k in range(5):
        a = math.radians(k * 72.0 + ch_yaw)
        ex = chx + math.cos(a) * 0.30
        ez = chz + math.sin(a) * 0.30
        desk.cylinder((chx, 0.11, chz), (ex, 0.08, ez), 0.022, 0.018, m_iron, segs=8)
        desk.cylinder((ex, 0.04, ez), (ex, 0.085, ez), 0.028, 0.028, m_dark_frame, segs=10)
    # Contoured cushion seat
    desk.box((chx, 0.47, chz), (0.50, 0.085, 0.48), m_chair_mesh, bevel=0.028, bevel_segs=2, rot_y_deg=ch_yaw, smooth=True)
    # Curved lumbar spine + tall ergonomic mesh backrest
    rad_c = math.radians(ch_yaw)
    bx_d, bz_d = math.sin(rad_c), math.cos(rad_c)  # Chair back sits toward +Z (away from desk)
    rx_c, rz_c = math.cos(rad_c), -math.sin(rad_c)
    desk.box((chx + bx_d * 0.23, 0.84, chz + bz_d * 0.23), (0.46, 0.62, 0.065), m_chair_mesh, bevel=0.025, bevel_segs=2, rot_y_deg=ch_yaw, rot_x_deg=-8.0, smooth=True)
    desk.box((chx + bx_d * 0.25, 1.20, chz + bz_d * 0.25), (0.28, 0.14, 0.055), m_chair_mesh, bevel=0.022, rot_y_deg=ch_yaw, smooth=True)
    # Twin armrests
    for side in (-1.0, 1.0):
        ax = chx + rx_c * side * 0.27
        az = chz + rz_c * side * 0.27
        desk.box((ax, 0.57, az), (0.036, 0.20, 0.04), m_iron, rot_y_deg=ch_yaw)
        desk.box((ax, 0.67, az), (0.065, 0.035, 0.30), m_chair_mesh, bevel=0.012, rot_y_deg=ch_yaw)

    desk.build_object(parent=root_empty)

    # ------------------------------------------------------------------
    # 6. ROOM 101 FURNITURE — MINI-FRIDGE & KITCHENETTE at (+3.4..+4.95, 0.04, +1.0)
    # ------------------------------------------------------------------
    kit = MeshBuilder("AptA_Room101_Kitchenette")
    # Snug against East wall (X in [+4.14, +4.96], Z in [-0.15, +2.10]) facing -X toward (+3.4, 0.04, +1.0)
    # Silver Mini-Fridge (Z in [+1.36, +2.06], X in [+4.18, +4.92], Y in [0.04, 1.28])
    kit.box_bounds(4.18, 4.92, 0.04, 1.28, 1.36, 2.06, m_fridge_silver, bevel=0.035, bevel_segs=2)
    # Freezer & main doors facing -X
    kit.box_bounds(4.14, 4.19, 0.88, 1.25, 1.38, 2.04, m_fridge_silver, bevel=0.016)
    kit.box_bounds(4.14, 4.19, 0.08, 0.85, 1.38, 2.04, m_fridge_silver, bevel=0.016)
    # Chrome handles on front -X
    kit.cylinder((4.115, 0.94, 1.46), (4.115, 1.18, 1.46), 0.014, 0.014, m_chrome, segs=10)
    kit.cylinder((4.115, 0.56, 1.46), (4.115, 0.80, 1.46), 0.014, 0.014, m_chrome, segs=10)
    # Cute note + magnet on fridge
    kit.box((4.132, 1.06, 1.76), (0.008, 0.16, 0.13), m_pillow)
    kit.cylinder((4.122, 1.12, 1.76), (4.132, 1.12, 1.76), 0.016, 0.016, m_noodle_red, segs=10)

    # Kitchenette Counter Cabinet (Z in [-0.10, +1.30], X in [+4.16, +4.96], Y in [0.04, 0.90])
    kit.box_bounds(4.18, 4.96, 0.04, 0.86, -0.10, 1.30, m_walnut, bevel=0.014)
    kit.box_bounds(4.14, 4.96, 0.86, 0.91, -0.13, 1.33, m_counter_top, bevel=0.014)
    # Recessed cabinet doors facing -X
    for cz_d in (0.25, 0.95):
        kit.box((4.165, 0.46, cz_d), (0.024, 0.68, 0.60), m_oak, bevel=0.008)
        kit.cylinder((4.14, 0.66, cz_d - 0.18), (4.14, 0.78, cz_d - 0.18), 0.010, 0.010, m_chrome, segs=8)
    # Compact stainless sink + curved faucet at Z = +0.28
    kit.box_bounds(4.32, 4.78, 0.905, 0.922, 0.04, 0.52, m_steel, bevel=0.008)
    kit.box_bounds(4.38, 4.72, 0.910, 0.926, 0.10, 0.46, m_iron)
    kit.cylinder((4.82, 0.91, 0.28), (4.82, 1.16, 0.28), 0.016, 0.016, m_chrome, segs=10)
    kit.cylinder((4.82, 1.16, 0.28), (4.62, 1.14, 0.28), 0.014, 0.014, m_chrome, segs=10)

    # Electric Kettle on counter at (+4.52, 0.91, +0.92)
    kit.cylinder((4.52, 0.91, 0.92), (4.52, 0.94, 0.92), 0.095, 0.095, m_iron, segs=18)
    kit.cylinder((4.52, 0.94, 0.92), (4.52, 1.16, 0.92), 0.088, 0.072, m_steel, segs=20)
    kit.cylinder((4.52, 1.16, 0.92), (4.52, 1.19, 0.92), 0.074, 0.068, m_iron, segs=18)
    kit.box((4.52, 1.06, 1.02), (0.025, 0.14, 0.045), m_iron, bevel=0.008)
    kit.box((4.43, 0.96, 0.92), (0.012, 0.018, 0.018), m_rgb_cyan)

    # Stack of Instant Noodle Cups (5 colorful tapered cups in a tidy pyramid on counter & fridge!)
    noodle_pos = [
        (4.48, 0.91, 0.66, m_noodle_red),
        (4.62, 0.91, 0.66, m_noodle_gold),
        (4.55, 0.91, 0.78, m_noodle_orange),
        (4.55, 1.02, 0.70, m_noodle_red),
        (4.48, 1.28, 1.68, m_noodle_gold),
    ]
    for ncx, ncy, ncz, nmat in noodle_pos:
        kit.cylinder((ncx, ncy, ncz), (ncx, ncy + 0.11, ncz), 0.036, 0.048, nmat, segs=16)
        kit.cylinder((ncx, ncy + 0.11, ncz), (ncx, ncy + 0.118, ncz), 0.050, 0.050, m_ceramic, segs=16)

    # Small wall-mounted floating shelf above counter (Y = 1.56) with bowls & water bottles
    kit.box_bounds(4.62, 4.96, 1.54, 1.59, 0.02, 1.24, m_oak, bevel=0.010)
    for bz_b in (0.18, 1.08):
        kit.box((4.80, 1.48, bz_b), (0.28, 0.11, 0.026), m_iron)
    # Ceramic stacked bowls & water bottles on shelf
    for sh_z in (0.24, 0.44):
        kit.cylinder((4.78, 1.59, sh_z), (4.78, 1.66, sh_z), 0.055, 0.075, m_ceramic, segs=16)
    for bt_z in (0.76, 0.88, 1.00):
        kit.cylinder((4.76, 1.59, bt_z), (4.76, 1.77, bt_z), 0.036, 0.036, m_clear_glass, segs=14)
        kit.cylinder((4.76, 1.77, bt_z), (4.76, 1.81, bt_z), 0.034, 0.015, m_clear_glass, segs=14)
        kit.cylinder((4.76, 1.81, bt_z), (4.76, 1.83, bt_z), 0.017, 0.017, m_towel, segs=12)

    kit.build_object(parent=root_empty)

    # ------------------------------------------------------------------
    # 7. ROOM 101 — PRIVATE WC / TOILET STALL (Front-Left Corner: X in [-4.98, -2.20], Z in [+0.78, +4.38])
    # ------------------------------------------------------------------
    wc = MeshBuilder("AptA_Room101_WC")
    # Raised tiled bathroom floor (Y = 0.055) + beveled marble entry threshold
    wc.box_bounds(-4.98, -2.22, 0.04, 0.058, 0.82, 4.38, m_wc_floor, uv_scale=0.8)
    wc.box_bounds(-2.36, -2.18, 0.04, 0.062, 1.52, 2.68, m_counter_top, bevel=0.008)

    # Ceramic tiled inner wall linings on West & Front corners inside WC
    wc.box_bounds(-4.98, -4.94, 0.058, 2.74, 0.86, 4.36, m_wc_tile, uv_scale=0.65)
    wc.box_bounds(-4.96, -2.28, 0.058, 2.74, 4.34, 4.38, m_wc_tile, uv_scale=0.65)

    # Partition South Wall (separating WC from Bed area: Z in [0.78, 0.92], X in [-4.98, -2.20], Y in [0.04, 2.74])
    wc.box_bounds(-4.98, -2.20, 0.04, 2.74, 0.78, 0.92, m_wc_tile, bevel=0.010, uv_scale=0.65)
    wc.box_bounds(-4.98, -2.18, 2.71, 2.77, 0.77, 0.93, m_oak, bevel=0.008)

    # Partition East Wall (X in [-2.34, -2.20], Z in [0.78, 4.38]) with WIDE OPEN DOORWAY facing +X!
    # Doorway opening: Z in [+1.55, +2.65] (1.10m clear width!), Y in [0.058, 2.26]
    wc.box_bounds(-2.34, -2.20, 0.04, 2.74, 0.78, 1.55, m_wc_tile, bevel=0.008, uv_scale=0.65)
    wc.box_bounds(-2.34, -2.20, 0.04, 2.74, 2.65, 4.38, m_wc_tile, bevel=0.008, uv_scale=0.65)
    wc.box_bounds(-2.34, -2.20, 2.26, 2.74, 1.55, 2.65, m_wc_tile, bevel=0.008, uv_scale=0.65)
    wc.box_bounds(-2.35, -2.19, 2.71, 2.77, 0.78, 4.38, m_oak, bevel=0.008)
    # Crisp wood trim around WC doorway
    wc.box_bounds(-2.36, -2.18, 0.058, 2.30, 1.49, 1.56, m_walnut, bevel=0.006)
    wc.box_bounds(-2.36, -2.18, 0.058, 2.30, 2.64, 2.71, m_walnut, bevel=0.006)
    wc.box_bounds(-2.36, -2.18, 2.24, 2.32, 1.49, 2.71, m_walnut, bevel=0.006)
    # Glowing "WC" mini indicator plaque above WC doorway facing +X
    wc.box((-2.175, 2.46, 2.10), (0.025, 0.14, 0.34), m_sign_bg, bevel=0.006)
    wc.box((-2.162, 2.46, 2.10), (0.008, 0.09, 0.26), m_lamp_glow)

    # Detailed White Ceramic TOILET at (-4.42, 0.058, +1.72) facing +X (straight ahead from WC doorway!)
    tx, ty, tz = -4.42, 0.058, 1.72
    # Sculpted pedestal base + bowl (lathe stretched along X for classic oval toilet bowl)
    wc.lathe(
        (tx + 0.08, ty, tz),
        [
            (0.14, 0.0),
            (0.14, 0.05),
            (0.11, 0.12),
            (0.16, 0.24),
            (0.21, 0.35),
            (0.215, 0.39),
            (0.18, 0.40),
            (0.15, 0.34),
            (0.11, 0.22),
            (0.0, 0.20),
        ],
        m_ceramic,
        segs=24,
        scale_xz=(1.22, 0.96),
    )
    # Water inside toilet bowl
    wc.cylinder((tx + 0.08, ty + 0.23, tz), (tx + 0.08, ty + 0.25, tz), 0.11, 0.11, m_water, segs=18)
    # Contoured white toilet seat rim
    wc.lathe(
        (tx + 0.09, ty + 0.40, tz),
        [(0.155, 0.0), (0.215, 0.01), (0.215, 0.032), (0.16, 0.032), (0.155, 0.0)],
        m_ceramic,
        segs=24,
        scale_xz=(1.20, 0.95),
    )
    # Raised toilet lid leaning back against tank
    wc.box((tx - 0.14, ty + 0.62, tz), (0.032, 0.40, 0.35), m_ceramic, bevel=0.014, bevel_segs=2, rot_z_deg=-8.0, smooth=True)
    # Ceramic cistern water tank behind bowl (at X = -4.74)
    wc.box((tx - 0.30, ty + 0.56, tz), (0.22, 0.46, 0.44), m_ceramic, bevel=0.025, bevel_segs=2)
    wc.box((tx - 0.30, ty + 0.80, tz), (0.25, 0.045, 0.47), m_ceramic, bevel=0.015, bevel_segs=2)
    # Chrome dual-flush button on top + side flush lever
    wc.cylinder((tx - 0.30, ty + 0.822, tz), (tx - 0.30, ty + 0.838, tz), 0.032, 0.032, m_chrome, segs=14)
    wc.cylinder((tx - 0.26, ty + 0.72, tz + 0.23), (tx - 0.26, ty + 0.72, tz + 0.28), 0.012, 0.012, m_chrome, segs=10)
    wc.box((tx - 0.22, ty + 0.72, tz + 0.28), (0.09, 0.018, 0.018), m_chrome, bevel=0.004)
    # Toilet paper dispenser on South WC wall beside toilet
    wc.box((-4.22, ty + 0.66, 0.95), (0.16, 0.04, 0.06), m_chrome)
    wc.cylinder((-4.28, ty + 0.62, 0.99), (-4.16, ty + 0.62, 0.99), 0.055, 0.055, m_pillow, segs=16)

    # Wall-Mounted Ceramic Sink, Vanity, Faucet, Mirror & Towel Rail at (-4.62, 0.058, +3.26) facing +X
    sx, sz = -4.64, 3.26
    # Sleek floating vanity shelf/cabinet
    wc.box((sx, ty + 0.64, sz), (0.48, 0.34, 0.76), m_oak, bevel=0.016)
    wc.box((sx + 0.02, ty + 0.82, sz), (0.52, 0.04, 0.80), m_ceramic, bevel=0.014)
    # Sculpted curved ceramic washbasin bowl
    wc.lathe(
        (sx + 0.05, ty + 0.83, sz),
        [(0.12, 0.0), (0.20, 0.05), (0.22, 0.13), (0.19, 0.135), (0.16, 0.04), (0.0, 0.025)],
        m_ceramic,
        segs=22,
        scale_xz=(0.86, 1.25),
    )
    # Chrome drain & mixer faucet
    wc.cylinder((sx - 0.14, ty + 0.84, sz), (sx - 0.14, ty + 1.02, sz), 0.018, 0.015, m_chrome, segs=12)
    wc.cylinder((sx - 0.14, ty + 1.00, sz), (sx - 0.01, ty + 0.97, sz), 0.013, 0.013, m_chrome, segs=10)
    # Backlit Bathroom Mirror + warm vanity light bar above
    wc.box((-4.91, ty + 1.56, sz), (0.04, 0.76, 0.64), m_iron, bevel=0.008)
    wc.box((-4.888, ty + 1.56, sz), (0.012, 0.70, 0.58), m_mirror)
    wc.box((-4.88, ty + 2.04, sz), (0.08, 0.055, 0.52), m_iron, bevel=0.008)
    wc.box((-4.86, ty + 2.01, sz), (0.05, 0.025, 0.46), m_lamp_glow)
    # Chrome towel rail + folded blue towel beside sink
    wc.cylinder((-4.85, ty + 0.92, 3.82), (-4.85, ty + 0.92, 4.18), 0.012, 0.012, m_chrome, segs=10)
    wc.box((-4.83, ty + 0.76, 4.00), (0.055, 0.34, 0.24), m_towel, bevel=0.018, bevel_segs=2)

    wc.build_object(parent=root_empty)

    # Export apt_a_building.glb
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    apt_path = OUT_DIR / "apt_a_building.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(apt_path),
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )

    # Compute exact Godot-space bounding box of AptABuilding
    bounds = compute_godot_bounds(root_empty)
    return {
        "file": str(apt_path),
        "size_bytes": apt_path.stat().st_size,
        "root": "AptABuilding",
        "bounds_godot": bounds,
    }


def compute_godot_bounds(root_obj: bpy.types.Object) -> dict:
    """Compute exact Godot-space AABB for an object and all its descendants."""
    objs = [root_obj] + list(root_obj.children_recursive)
    xs, ys, zs = [], [], []
    tri_count = 0
    for o in objs:
        if o.type != "MESH":
            continue
        tri_count += sum(len(p.vertices) - 2 for p in o.data.polygons)
        mw = o.matrix_world
        for v in o.data.vertices:
            gx, gy, gz = b2g(mw @ v.co)
            xs.append(gx)
            ys.append(gy)
            zs.append(gz)
    return {
        "min": (round(min(xs), 3), round(min(ys), 3), round(min(zs), 3)),
        "max": (round(max(xs), 3), round(max(ys), 3), round(max(zs), 3)),
        "size": (
            round(max(xs) - min(xs), 3),
            round(max(ys) - min(ys), 3),
            round(max(zs) - min(zs), 3),
        ),
        "tris": tri_count,
    }


# ==============================================================================
# DELIVERABLE 2B: SHOPS PACK & URBAN SKYLINE TOWERS (`shops_pack.glb`)
# ==============================================================================
def build_shops_pack() -> dict:
    reset_scene()
    mlib = MaterialLib()

    # Procedural PBR textures packed into shops_pack.glb
    img_shop_tile = gen_tile_grid_tex(
        "tex_shop_tile_cream",
        tile_rgb=(0.90, 0.88, 0.82),
        grout_rgb=(0.64, 0.62, 0.58),
        nx=8,
        ny=8,
        grout_w=0.04,
        seed=51,
    )
    img_charcoal_brick = gen_brick_tex(
        "tex_charcoal_brick",
        base_rgb=(0.24, 0.25, 0.28),
        var_rgb=(0.04, 0.04, 0.045),
        mortar_rgb=(0.42, 0.42, 0.44),
        rows=16,
        cols=8,
        seed=52,
    )
    img_warm_brick = gen_brick_tex(
        "tex_diner_brick",
        base_rgb=(0.62, 0.34, 0.22),
        var_rgb=(0.08, 0.05, 0.04),
        mortar_rgb=(0.72, 0.68, 0.62),
        rows=16,
        cols=8,
        seed=53,
    )
    img_walnut_slats = gen_wood_planks_tex(
        "tex_walnut_slats",
        base_rgb=(0.36, 0.23, 0.14),
        planks_y=12,
        joints_x=2,
        seed=54,
    )
    img_corrugated = gen_corrugated_steel_tex("tex_corrugated_steel", (0.50, 0.53, 0.57), ribs=26, seed=55)
    img_awning_em = gen_stripe_tex("tex_awning_emerald", (0.09, 0.48, 0.32), (0.94, 0.94, 0.90), stripes=12)
    img_awning_tc = gen_stripe_tex("tex_awning_terracotta", (0.72, 0.30, 0.19), (0.94, 0.88, 0.78), stripes=10)
    img_chevron = gen_chevron_tex("tex_chevron_hazard")
    img_office_stone = gen_tile_grid_tex(
        "tex_office_cladding",
        tile_rgb=(0.78, 0.76, 0.72),
        grout_rgb=(0.50, 0.50, 0.52),
        nx=4,
        ny=6,
        grout_w=0.032,
        seed=58,
    )
    img_tower_plaster = gen_plaster_tex("tex_tower_plaster", (0.84, 0.80, 0.73), variation=0.05, seed=59)

    # Shared Architectural Materials
    m_shop_tile = mlib.textured("Mat_ShopTileCream", img_shop_tile, rough=0.42)
    m_char_brick = mlib.textured("Mat_CharcoalBrick", img_charcoal_brick, rough=0.82)
    m_warm_brick = mlib.textured("Mat_WarmBrick", img_warm_brick, rough=0.82)
    m_walnut_wood = mlib.textured("Mat_WalnutSlats", img_walnut_slats, rough=0.48)
    m_corrugated = mlib.textured("Mat_CorrugatedSteel", img_corrugated, rough=0.44, metal=0.72)
    m_awning_em = mlib.textured("Mat_AwningEmerald", img_awning_em, rough=0.85)
    m_awning_tc = mlib.textured("Mat_AwningTerracotta", img_awning_tc, rough=0.86)
    m_chevron = mlib.textured("Mat_HazardChevron", img_chevron, rough=0.58)
    m_office_stone = mlib.textured("Mat_OfficeStone", img_office_stone, rough=0.66)
    m_tower_plaster = mlib.textured("Mat_TowerPlaster", img_tower_plaster, rough=0.76)

    m_emerald = mlib.solid("Mat_MinaEmerald", "#147a52", rough=0.42)
    m_emerald_dark = mlib.solid("Mat_MinaEmeraldDark", "#0d4f36", rough=0.48)
    m_cream = mlib.solid("Mat_CreamTrim", "#ece5d5", rough=0.58)
    m_stone = mlib.solid("Mat_ConcreteStone", "#c2bcb0", rough=0.74)
    m_plinth = mlib.solid("Mat_ConcretePlinth", "#6f7276", rough=0.86)
    m_roof = mlib.solid("Mat_RoofTar", "#41454b", rough=0.92)
    m_iron = mlib.solid("Mat_DarkIron", "#24282e", rough=0.44, metal=0.80)
    m_steel = mlib.solid("Mat_GalvSteel", "#9aa3ac", rough=0.34, metal=0.86)
    m_chrome = mlib.solid("Mat_Chrome", "#dce3ea", rough=0.14, metal=0.96)
    m_bronze = mlib.solid("Mat_BronzeFrame", "#4a3c30", rough=0.38, metal=0.72)
    m_brass = mlib.solid("Mat_Brass", "#d4a44a", rough=0.28, metal=0.90)
    m_oak = mlib.solid("Mat_WarmWood", "#8d623e", rough=0.52)
    m_sign_dark = mlib.solid("Mat_SignDark", "#141a24", rough=0.42, metal=0.25)
    m_ac_body = mlib.solid("Mat_ACBody", "#dcdad2", rough=0.52, metal=0.15)
    m_slate = mlib.solid("Mat_ChalkSlate", "#1c2224", rough=0.88)

    # Diner / Tech / Warehouse accent colors
    m_diner_tile = mlib.solid("Mat_DinerRoofTile", "#8e3426", rough=0.58)
    m_diner_gold = mlib.solid("Mat_DinerGold", "#d99e2c", rough=0.40, metal=0.45)
    m_cobalt = mlib.solid("Mat_TechCobalt", "#18478a", rough=0.38, metal=0.25)
    m_white_panel = mlib.solid("Mat_TechWhitePanel", "#edf1f5", rough=0.32, metal=0.15)
    m_shutter_steel = mlib.solid("Mat_ShutterSteel", "#767d85", rough=0.46, metal=0.74)
    m_safety_yellow = mlib.solid("Mat_SafetyYellow", "#eab308", rough=0.45)
    m_tower_terracotta = mlib.solid("Mat_TowerTerracotta", "#b07b60", rough=0.72)
    m_tower_concrete = mlib.solid("Mat_TowerConcrete", "#8d9299", rough=0.76)

    # Glass & Emissives
    m_glass_clear = mlib.solid("Mat_ShopGlassClear", "#bce0ec", rough=0.06, metal=0.10, alpha=0.24)
    m_glass_dark = mlib.solid("Mat_TowerGlass", "#3d596e", rough=0.08, metal=0.48)
    m_glass_blue = mlib.solid("Mat_TowerGlassBlue", "#2c4c6b", rough=0.06, metal=0.55)
    m_lit_warm = mlib.solid("Mat_LitWarm", "#ffe0a6", rough=0.18, emit_hex="#ffc26e", emit_strength=1.9)
    m_lit_cool = mlib.solid("Mat_LitCool", "#d6f2ff", rough=0.18, emit_hex="#a6e2ff", emit_strength=1.7)
    m_lit_store = mlib.solid("Mat_StoreLED", "#fffdf4", rough=0.15, emit_hex="#fff7e2", emit_strength=5.2)
    m_lit_fascia_cream = mlib.solid("Mat_FasciaGlowCream", "#f8f4e8", rough=0.22, emit_hex="#fff4d6", emit_strength=1.8)
    m_lit_cyan = mlib.solid("Mat_NeonCyan", "#22e6ff", rough=0.16, emit_hex="#1ce0ff", emit_strength=4.8)
    m_lit_lantern_red = mlib.solid("Mat_LanternRed", "#ff4b32", rough=0.28, emit_hex="#ff3c1f", emit_strength=4.2)
    m_lit_lantern_gold = mlib.solid("Mat_LanternGold", "#ffd25a", rough=0.28, emit_hex="#ffb732", emit_strength=4.0)
    m_lit_beacon_red = mlib.solid("Mat_AviationRed", "#ff2a2a", rough=0.20, emit_hex="#ff1e1e", emit_strength=7.5)

    # Colorful retail product & interior materials
    m_int_bright = mlib.solid("Mat_IntBrightWall", "#f0ede4", rough=0.80)
    m_int_warm = mlib.solid("Mat_IntWarmWall", "#e4c9a2", rough=0.80)
    m_prod_red = mlib.solid("Mat_ProdRed", "#d9362b", rough=0.45)
    m_prod_yel = mlib.solid("Mat_ProdYellow", "#f0be24", rough=0.45)
    m_prod_blu = mlib.solid("Mat_ProdBlue", "#2874c7", rough=0.45)
    m_prod_grn = mlib.solid("Mat_ProdGreen", "#2da652", rough=0.45)
    m_prod_org = mlib.solid("Mat_ProdOrange", "#eb7124", rough=0.45)
    prod_mats = [m_prod_red, m_prod_yel, m_prod_blu, m_prod_grn, m_prod_org]

    report = {}

    # ==========================================================================
    # 1. ShopMinaMart (~11.6m wide, 8.6m deep, 6.2m tall)
    # ==========================================================================
    def make_shop_mina_mart() -> bpy.types.Object:
        mb = MeshBuilder("ShopMinaMart")
        W, D, H = 11.6, 8.6, 6.2
        hw, hd = W * 0.5, D * 0.5  # 5.8, 4.3
        rng = random.Random(201)

        # Back & upper core building envelope (leaving recessed storefront bay Z in [2.1, 4.3], Y in [0.0, 3.25]!)
        mb.box_bounds(-hw, hw, 0.0, H - 0.45, -hd, 2.10, m_shop_tile, uv_scale=0.55)
        mb.box_bounds(-hw, hw, 3.25, H - 0.45, 2.10, hd, m_shop_tile, uv_scale=0.55)
        # Side & front-corner storefront piers (X in [-5.8, -5.25], [-1.55, -1.25], [+1.25, +1.55], [+5.25, +5.8])
        for x0, x1 in [(-hw, -5.22), (-1.62, -1.24), (1.24, 1.62), (5.22, hw)]:
            mb.box_bounds(x0, x1, 0.0, 3.25, 2.10, hd, m_shop_tile, uv_scale=0.55)
        # Emerald lower spandrel beneath the two big display windows
        mb.box_bounds(-5.22, -1.62, 0.0, 0.68, 3.92, hd + 0.02, m_emerald, bevel=0.015)
        mb.box_bounds(1.62, 5.22, 0.0, 0.68, 3.92, hd + 0.02, m_emerald, bevel=0.015)
        # Base concrete plinth wrap on sides & back
        mb.box_bounds(-hw - 0.04, hw + 0.04, 0.0, 0.28, -hd - 0.04, -hd + 0.16, m_plinth, bevel=0.012)
        mb.box_bounds(-hw - 0.04, -hw + 0.16, 0.0, 0.28, -hd - 0.04, hd + 0.04, m_plinth, bevel=0.012)
        mb.box_bounds(hw - 0.16, hw + 0.04, 0.0, 0.28, -hd - 0.04, hd + 0.04, m_plinth, bevel=0.012)

        # Visible 3D Lit Supermarket Interior Diorama behind glass (Z in [2.10, 4.05])
        mb.box_bounds(-5.30, 5.30, 0.0, 0.06, 2.10, 4.18, m_cream)
        mb.box_bounds(-5.30, 5.30, 2.10, 3.22, 2.10, 2.20, m_int_bright)
        mb.box_bounds(-5.30, 5.30, 0.06, 3.22, 2.10, 2.18, m_int_bright)
        # Glowing overhead supermarket fluorescent light tubes
        for lx in (-3.4, 0.0, 3.4):
            mb.box((lx, 3.12, 3.15), (2.4, 0.06, 0.22), m_lit_store)
        # 4 3D supermarket display gondola shelves packed with colorful groceries!
        for gx in (-4.45, -2.55, 2.55, 4.45):
            mb.box((gx, 1.05, 3.05), (0.58, 2.02, 1.55), m_white_panel, bevel=0.010)
            mb.box((gx, 2.09, 3.05), (0.62, 0.08, 1.58), m_emerald)
            for sy in (0.48, 0.96, 1.44, 1.88):
                mb.box((gx, sy, 3.05), (0.64, 0.04, 1.52), m_steel)
                # Colorful snack boxes & drink bottles lined along shelf front
                for pz_i in range(6):
                    pz = 2.42 + pz_i * 0.24
                    pm = prod_mats[(pz_i + int(abs(gx) * 3)) % len(prod_mats)]
                    ph = rng.uniform(0.18, 0.30)
                    mb.box((gx, sy + 0.02 + ph * 0.5, pz), (0.42, ph, 0.17), pm, bevel=0.008)

        # Recessed Glass Display Window Frames + Clear Glass Panes
        for wx0, wx1 in [(-5.22, -1.62), (1.62, 5.22)]:
            mb.box_bounds(wx0, wx0 + 0.07, 0.68, 3.15, 4.08, hd + 0.03, m_iron)
            mb.box_bounds(wx1 - 0.07, wx1, 0.68, 3.15, 4.08, hd + 0.03, m_iron)
            mb.box_bounds(wx0, wx1, 3.08, 3.16, 4.08, hd + 0.03, m_iron)
            mb.box_bounds(wx0, wx1, 0.66, 0.74, 4.06, hd + 0.07, m_stone, bevel=0.012)
            mid_x = (wx0 + wx1) * 0.5
            mb.box_bounds(mid_x - 0.03, mid_x + 0.03, 0.68, 3.15, 4.14, 4.26, m_iron)
            mb.box_bounds(wx0 + 0.06, wx1 - 0.06, 0.72, 3.10, 4.18, 4.21, m_glass_clear)

        # Center Sliding Glass Double Door (X in [-1.24, +1.24], Y in [0.0, 2.78])
        mb.box_bounds(-1.24, 1.24, 2.74, 3.18, 4.04, hd + 0.04, m_emerald_dark, bevel=0.012)
        mb.box_bounds(-0.24, 0.24, 2.86, 2.98, hd + 0.03, hd + 0.09, m_iron)
        mb.box_bounds(-1.24, -1.16, 0.0, 2.78, 4.06, hd + 0.02, m_steel)
        mb.box_bounds(1.16, 1.24, 0.0, 2.78, 4.06, hd + 0.02, m_steel)
        mb.box_bounds(-0.04, 0.04, 0.0, 2.74, 4.14, 4.24, m_steel)
        mb.box_bounds(-1.18, 1.18, 0.06, 2.72, 4.18, 4.21, m_glass_clear)
        # Push handles & entry mat
        mb.cylinder((-0.14, 0.92, 4.24), (-0.14, 1.38, 4.24), 0.018, 0.018, m_chrome, segs=10)
        mb.cylinder((0.14, 0.92, 4.24), (0.14, 1.38, 4.24), 0.018, 0.018, m_chrome, segs=10)
        mb.box_bounds(-1.18, 1.18, 0.0, 0.022, 4.24, 4.88, m_iron, bevel=0.005)

        # Striped Emerald & White Fabric Awning sloping across front (Z in [4.30, 5.45])
        mb.box((0.0, 3.46, 4.86), (11.1, 0.10, 1.32), m_awning_em, bevel=0.012, rot_x_deg=21.0, uv_scale=0.62)
        mb.box_bounds(-5.55, 5.55, 3.04, 3.24, 5.44, 5.50, m_awning_em, uv_scale=0.62)
        for ax in (-5.0, -2.5, 0.0, 2.5, 5.0):
            mb.cylinder((ax, 3.16, 5.42), (ax, 3.16, 4.30), 0.022, 0.022, m_iron, segs=8)

        # Bold Illuminated Supermarket Signboard Fascia (Y in [3.95, 5.42], Z in [4.30, 4.66])
        mb.box_bounds(-5.72, 5.72, 3.92, 5.48, 4.30, 4.58, m_emerald, bevel=0.022)
        mb.box_bounds(-5.42, 5.42, 4.08, 5.32, 4.55, 4.65, m_lit_fascia_cream, bevel=0.012)
        # Bold emerald & gold horizontal stripe accents on fascia sides
        mb.box_bounds(-5.86, 5.86, 3.84, 3.98, 4.28, 4.68, m_emerald_dark, bevel=0.012)
        mb.box_bounds(-5.86, 5.86, 5.46, 5.60, 4.28, 4.68, m_emerald_dark, bevel=0.012)

        # Cornice trim + Roof parapet (Y up to 6.20)
        mb.box_bounds(-hw - 0.16, hw + 0.16, 5.66, 5.88, -hd - 0.16, hd + 0.24, m_stone, bevel=0.024)
        mb.box_bounds(-hw, hw, 5.75, H, hd - 0.28, hd, m_shop_tile)
        mb.box_bounds(-hw, hw, 5.75, H, -hd, -hd + 0.28, m_shop_tile)
        mb.box_bounds(-hw, -hw + 0.28, 5.75, H, -hd, hd, m_shop_tile)
        mb.box_bounds(hw - 0.28, hw, 5.75, H, -hd, hd, m_shop_tile)
        mb.box_bounds(-hw + 0.28, hw - 0.28, 5.68, 5.82, -hd + 0.28, hd - 0.28, m_roof)

        # Side architectural upper clerestory windows + rear service door
        for side_f, sx in [("-X", -hw), ("+X", hw)]:
            for wz in (-2.4, 0.2):
                add_recessed_window(mb, sx, 4.55, wz, 1.65, 0.95, side_f, m_iron, m_stone, m_glass_dark, mullions=2, add_header=False)
        mb.box_bounds(-0.65, 0.65, 0.0, 2.25, -hd - 0.04, -hd + 0.05, m_steel, bevel=0.01)

        # Rooftop dual AC chillers & vent cowls
        for ax in (-3.2, 2.8):
            mb.box((ax, 6.26, -1.2), (1.85, 0.92, 1.25), m_ac_body, bevel=0.025)
            mb.cylinder((ax - 0.42, 6.72, -1.2), (ax - 0.42, 6.80, -1.2), 0.34, 0.34, m_iron, segs=18)
            mb.cylinder((ax + 0.42, 6.72, -1.2), (ax + 0.42, 6.80, -1.2), 0.34, 0.34, m_iron, segs=18)

        return mb.build_object()

    # ==========================================================================
    # 2. ShopCoffee (~8.2m wide, 7.6m deep, 5.6m tall) — "Margin Brew"
    # ==========================================================================
    def make_shop_coffee() -> bpy.types.Object:
        mb = MeshBuilder("ShopCoffee")
        W, D, H = 8.2, 7.6, 5.6
        hw, hd = W * 0.5, D * 0.5  # 4.1, 3.8

        # Upper charcoal brick body & back massing
        mb.box_bounds(-hw, hw, 0.0, H - 0.42, -hd, 2.00, m_char_brick, uv_scale=0.55)
        mb.box_bounds(-hw, hw, 3.15, H - 0.42, 2.00, hd, m_char_brick, uv_scale=0.55)
        # Storefront walnut slatted piers flanking doorway & arched windows
        for x0, x1 in [(-hw, -3.55), (-1.15, -0.78), (0.78, 1.15), (3.55, hw)]:
            mb.box_bounds(x0, x1, 0.0, 3.15, 2.00, hd, m_walnut_wood, uv_scale=0.55)
        # Warm walnut wainscoted spandrels below the arched café windows
        mb.box_bounds(-3.55, -1.15, 0.0, 0.78, 3.45, hd + 0.02, m_walnut_wood, bevel=0.012, uv_scale=0.55)
        mb.box_bounds(1.15, 3.55, 0.0, 0.78, 3.45, hd + 0.02, m_walnut_wood, bevel=0.012, uv_scale=0.55)
        # Dark brick arches spandrel fill above semicircular window curves
        mb.box_bounds(-3.55, -1.15, 2.75, 3.16, 3.55, hd, m_char_brick, uv_scale=0.55)
        mb.box_bounds(1.15, 3.55, 2.75, 3.16, 3.55, hd, m_char_brick, uv_scale=0.55)

        # Warm Golden-Lit Café Interior visible through arched windows (Z in [2.0, 3.55])
        mb.box_bounds(-3.60, 3.60, 0.0, 0.06, 2.00, 3.68, m_oak)
        mb.box_bounds(-3.60, 3.60, 0.06, 3.12, 2.00, 2.08, m_int_warm)
        # Espresso Bar Counter inside left-center + Shiny Chrome Espresso Machine + Pastry Case!
        mb.box_bounds(-3.25, -1.35, 0.06, 1.02, 2.25, 2.95, m_walnut_wood, bevel=0.015)
        mb.box_bounds(-3.30, -1.30, 1.02, 1.08, 2.20, 3.00, m_cream, bevel=0.012)
        mb.box((-2.55, 1.32, 2.58), (0.78, 0.48, 0.46), m_chrome, bevel=0.022)
        mb.box((-1.78, 1.24, 2.65), (0.58, 0.34, 0.42), m_glass_clear)
        # Warm glowing Edison pendant globes hanging inside café windows
        for px in (-2.65, -2.05, 2.05, 2.65):
            mb.cylinder((px, 2.38, 3.05), (px, 3.10, 3.05), 0.010, 0.010, m_iron, segs=8)
            mb.cylinder((px, 2.24, 3.05), (px, 2.39, 3.05), 0.095, 0.065, m_lit_warm, segs=16)
        # Cozy interior wall booth & menu board on right window side
        mb.box((2.40, 0.78, 2.75), (1.35, 0.06, 0.65), m_oak, bevel=0.010)
        mb.box((2.40, 1.95, 2.12), (1.45, 0.85, 0.04), m_slate, bevel=0.008)

        # Tall Arched Café Windows (Left cx=-2.35, Right cx=+2.35, spring=1.92, width=2.26)
        mb.arch_window_frame(-2.35, 0.78, 1.92, hd + 0.02, 2.24, 0.24, 0.08, m_bronze, m_glass_clear, segs=16)
        mb.arch_window_frame(2.35, 0.78, 1.92, hd + 0.02, 2.24, 0.24, 0.08, m_bronze, m_glass_clear, segs=16)

        # Recessed Timber & Glass Café Entry Door (X in [-0.78, +0.78], Y in [0.0, 2.55])
        mb.box_bounds(-0.82, 0.82, 2.52, 3.15, 3.45, hd + 0.04, m_bronze, bevel=0.010)
        mb.box_bounds(-0.78, -0.68, 0.0, 2.54, 3.55, hd + 0.02, m_bronze)
        mb.box_bounds(0.68, 0.78, 0.0, 2.54, 3.55, hd + 0.02, m_bronze)
        mb.box_bounds(-0.72, 0.72, 0.02, 0.92, 3.60, 3.68, m_walnut_wood, bevel=0.008)
        mb.box_bounds(-0.68, 0.68, 0.92, 2.48, 3.62, 3.66, m_glass_clear)
        mb.cylinder((0.46, 0.95, 3.70), (0.46, 1.32, 3.70), 0.016, 0.016, m_brass, segs=10)

        # Terracotta Striped Canvas Awning (Z in [3.80, 4.92])
        mb.box((0.0, 3.22, 4.34), (7.65, 0.09, 1.24), m_awning_tc, bevel=0.012, rot_x_deg=22.0, uv_scale=0.65)
        mb.box_bounds(-3.82, 3.82, 2.82, 3.02, 4.88, 4.94, m_awning_tc, uv_scale=0.65)

        # Framed Signboard with Brass Gooseneck Wall Sconces (Y in [3.75, 4.72])
        mb.box_bounds(-3.45, 3.45, 3.75, 4.72, hd, hd + 0.14, m_sign_dark, bevel=0.014)
        mb.box_bounds(-3.52, 3.52, 4.68, 4.78, hd, hd + 0.22, m_bronze, bevel=0.010)
        mb.box_bounds(-3.52, 3.52, 3.70, 3.80, hd, hd + 0.22, m_bronze, bevel=0.010)
        for lx in (-2.2, 0.0, 2.2):
            mb.cylinder((lx, 4.76, hd + 0.10), (lx, 4.92, hd + 0.44), 0.016, 0.016, m_brass, segs=10)
            mb.cylinder((lx, 4.92, hd + 0.44), (lx, 4.78, hd + 0.48), 0.04, 0.095, m_brass, segs=14)
            mb.cylinder((lx, 4.78, hd + 0.48), (lx, 4.75, hd + 0.48), 0.075, 0.075, m_lit_warm, segs=12)

        # Chalk A-Frame Menu Board standing beside door at (+1.32, 0.0, +4.32)
        ax, az = 1.32, hd + 0.56
        mb.box((ax, 0.50, az + 0.12), (0.64, 0.98, 0.045), m_oak, bevel=0.008, rot_x_deg=-12.0, rot_y_deg=-14.0)
        mb.box((ax, 0.50, az - 0.12), (0.64, 0.98, 0.045), m_oak, bevel=0.008, rot_x_deg=12.0, rot_y_deg=-14.0)
        mb.box((ax, 0.54, az + 0.148), (0.54, 0.78, 0.012), m_slate, rot_x_deg=-12.0, rot_y_deg=-14.0)
        mb.box((ax, 0.54, az - 0.148), (0.54, 0.78, 0.012), m_slate, rot_x_deg=12.0, rot_y_deg=-14.0)

        # Stepped Cornice, Brick Parapet, Side Windows & Rooftop Exhaust Flue + AC
        mb.box_bounds(-hw - 0.16, hw + 0.16, 5.10, 5.32, -hd - 0.16, hd + 0.22, m_stone, bevel=0.022)
        mb.box_bounds(-hw, hw, 5.18, H, hd - 0.26, hd, m_char_brick)
        mb.box_bounds(-hw, hw, 5.18, H, -hd, -hd + 0.26, m_char_brick)
        mb.box_bounds(-hw, -hw + 0.26, 5.18, H, -hd, hd, m_char_brick)
        mb.box_bounds(hw - 0.26, hw, 5.18, H, -hd, hd, m_char_brick)
        mb.box_bounds(-hw + 0.26, hw - 0.26, 5.12, 5.24, -hd + 0.26, hd - 0.26, m_roof)
        for side_f, sx in [("-X", -hw), ("+X", hw)]:
            add_recessed_window(mb, sx, 2.25, -1.2, 1.50, 1.45, side_f, m_bronze, m_stone, m_lit_warm, mullions=2)
        # Coffee roaster chimney flue + AC unit on roof
        mb.cylinder((-2.2, 5.24, -1.6), (-2.2, 6.75, -1.6), 0.20, 0.18, m_steel, segs=16)
        mb.cylinder((-2.2, 6.75, -1.6), (-2.2, 6.92, -1.6), 0.30, 0.08, m_iron, segs=16)
        add_ac_condenser(mb, (2.0, 5.60, -1.5), "+Z", m_ac_body, m_iron, m_steel)

        return mb.build_object()

    # ==========================================================================
    # 3. ShopDiner (~10.4m wide, 8.2m deep, 5.8m tall) — "Quán Phở & Cơm"
    # ==========================================================================
    def make_shop_diner() -> bpy.types.Object:
        mb = MeshBuilder("ShopDiner")
        W, D, H = 10.4, 8.2, 5.8
        hw, hd = W * 0.5, D * 0.5  # 5.2, 4.1

        # Main tiled cream + terracotta warm brick base building
        mb.box_bounds(-hw, hw, 0.0, H - 0.45, -hd, 2.00, m_shop_tile, uv_scale=0.55)
        mb.box_bounds(-hw, hw, 2.95, H - 0.45, 2.00, hd, m_shop_tile, uv_scale=0.55)
        # Terracotta brick base wainscot around sides & front piers
        mb.box_bounds(-hw - 0.02, hw + 0.02, 0.0, 1.05, -hd - 0.02, 2.05, m_warm_brick, uv_scale=0.55)
        for x0, x1 in [(-hw, -3.75), (-0.72, 0.55), (4.55, hw)]:
            mb.box_bounds(x0, x1, 0.0, 1.05, 2.00, hd + 0.02, m_warm_brick, uv_scale=0.55)
            mb.box_bounds(x0, x1, 1.05, 2.95, 2.00, hd, m_shop_tile, uv_scale=0.55)
        # Serving window lower tiled counter wall (X in [+0.55, +4.55], Y in [0.0, 1.02])
        mb.box_bounds(0.55, 4.55, 0.0, 1.02, 3.62, hd + 0.02, m_warm_brick, uv_scale=0.55)
        mb.box_bounds(0.48, 4.62, 0.98, 1.08, 3.55, hd + 0.34, m_steel, bevel=0.014)

        # Warm Lit Kitchen & Dining Interior Backdrop (Z in [2.00, 3.75])
        mb.box_bounds(-4.65, 4.65, 0.0, 0.06, 2.00, 3.95, m_stone)
        mb.box_bounds(-4.65, 4.65, 0.06, 2.90, 2.00, 2.08, m_int_warm)
        # Stainless kitchen range hood, boiling pho stock pot, hanging wood menu slats!
        mb.box_bounds(1.05, 4.15, 2.05, 2.86, 2.10, 2.95, m_steel, bevel=0.015)
        mb.box_bounds(1.15, 4.05, 2.02, 2.06, 2.25, 2.75, m_lit_warm)
        mb.box_bounds(1.05, 4.15, 0.06, 0.94, 2.15, 2.88, m_steel)
        mb.cylinder((2.20, 0.94, 2.52), (2.20, 1.38, 2.52), 0.28, 0.28, m_chrome, segs=20)
        mb.cylinder((3.10, 0.94, 2.52), (3.10, 1.32, 2.52), 0.24, 0.24, m_chrome, segs=20)
        # Stacked noodle bowls & condiment bottles on stainless serving ledge
        for bx_i, bx_p in enumerate([1.25, 1.55, 1.85, 3.65, 3.95]):
            mb.cylinder((bx_p, 1.08, hd + 0.14), (bx_p, 1.19, hd + 0.14), 0.075, 0.105, m_cream, segs=14)
        mb.cylinder((2.85, 1.08, hd + 0.15), (2.85, 1.26, hd + 0.15), 0.032, 0.025, m_prod_red, segs=12)
        mb.cylinder((2.98, 1.08, hd + 0.15), (2.98, 1.24, hd + 0.15), 0.030, 0.024, m_prod_yel, segs=12)
        # Hanging wooden menu slats across serving window top
        for mx_i in range(6):
            mx = 1.05 + mx_i * 0.58
            mb.box((mx, 2.58, 3.65), (0.28, 0.44, 0.025), m_oak, bevel=0.005)
        # Warm dining interior light on left glass door side
        mb.box((-2.25, 2.78, 3.05), (1.85, 0.06, 0.25), m_lit_warm)
        mb.box((-2.25, 0.78, 2.75), (1.40, 0.06, 0.75), m_oak, bevel=0.010)

        # Wide Sliding Glass & Timber Diner Entrance Door (X in [-3.75, -0.72], Y in [0.0, 2.68])
        mb.box_bounds(-3.75, -0.72, 2.62, 2.95, 3.72, hd + 0.04, m_oak, bevel=0.010)
        for dx in (-3.72, -2.74, -1.74, -0.75):
            mb.box_bounds(dx - 0.04, dx + 0.04, 0.0, 2.66, 3.80, hd + 0.02, m_oak)
        mb.box_bounds(-3.70, -0.76, 0.0, 0.42, 3.82, 3.92, m_oak)
        mb.box_bounds(-3.70, -0.76, 0.42, 2.62, 3.86, 3.89, m_glass_clear)

        # Open Serving Window Timber Frame (X in [+0.55, +4.55], Y in [1.08, 2.66])
        mb.box_bounds(0.55, 0.65, 1.08, 2.68, 3.72, hd + 0.04, m_oak)
        mb.box_bounds(4.45, 4.55, 1.08, 2.68, 3.72, hd + 0.04, m_oak)
        mb.box_bounds(0.55, 4.55, 2.62, 2.74, 3.72, hd + 0.04, m_oak)

        # Sloped Ribbed Terracotta Tiled Overhang Eave Roof (Z in [4.10, 5.42]) + Corbel Brackets
        mb.box((0.0, 3.38, 4.74), (10.75, 0.14, 1.48), m_diner_tile, bevel=0.015, rot_x_deg=21.0)
        # Individual sculpted barrel tile ribs along overhang roof!
        for k in range(21):
            rx = -5.0 + k * 0.50
            mb.box((rx, 3.46, 4.76), (0.11, 0.09, 1.48), m_diner_tile, bevel=0.02, rot_x_deg=21.0)
        # Wooden fascia beam & diagonal support corbels
        mb.box_bounds(-5.38, 5.38, 2.98, 3.14, 5.34, 5.46, m_oak, bevel=0.012)
        for cx_b in (-4.6, -2.3, 0.0, 2.3, 4.6):
            mb.cylinder((cx_b, 2.62, hd + 0.04), (cx_b, 3.04, 5.26), 0.045, 0.045, m_oak, segs=8)

        # 6 Glowing Red & Gold Hanging Lanterns under the Tiled Eave!
        for li, lx in enumerate([-4.15, -2.50, -0.85, 0.85, 2.50, 4.15]):
            lmat = m_lit_lantern_red if (li % 2 == 0) else m_lit_lantern_gold
            lz = 5.08
            mb.cylinder((lx, 2.98, lz), (lx, 3.16, lz), 0.010, 0.010, m_iron, segs=8)
            mb.cylinder((lx, 2.92, lz), (lx, 2.99, lz), 0.075, 0.075, m_iron, segs=14)
            # Lathe-sculpted glowing ribbed lantern globe
            mb.lathe(
                (lx, 2.50, lz),
                [(0.06, 0.0), (0.15, 0.08), (0.19, 0.21), (0.15, 0.34), (0.06, 0.42)],
                lmat,
                segs=18,
            )
            mb.cylinder((lx, 2.44, lz), (lx, 2.50, lz), 0.070, 0.070, m_iron, segs=14)
            # Hanging gold tassel underneath
            mb.cylinder((lx, 2.30, lz), (lx, 2.44, lz), 0.020, 0.008, m_diner_gold, segs=8)

        # Bold Framed Signboard above eave (Y in [4.05, 5.15], Z in [4.10, 4.38])
        mb.box_bounds(-4.65, 4.65, 4.02, 5.14, hd, hd + 0.16, m_diner_tile, bevel=0.016)
        mb.box_bounds(-4.72, 4.72, 5.08, 5.20, hd, hd + 0.26, m_diner_gold, bevel=0.012)
        mb.box_bounds(-4.72, 4.72, 3.96, 4.08, hd, hd + 0.26, m_diner_gold, bevel=0.012)
        mb.box_bounds(-4.72, -4.60, 3.96, 5.20, hd, hd + 0.26, m_diner_gold, bevel=0.012)
        mb.box_bounds(4.60, 4.72, 3.96, 5.20, hd, hd + 0.26, m_diner_gold, bevel=0.012)

        # Cornice, Parapet, Rooftop Stainless Exhaust Duct + Mushroom Extractor Fan + AC
        mb.box_bounds(-hw - 0.16, hw + 0.16, 5.32, 5.54, -hd - 0.16, hd + 0.22, m_stone, bevel=0.022)
        mb.box_bounds(-hw, hw, 5.38, H, hd - 0.26, hd, m_shop_tile)
        mb.box_bounds(-hw, hw, 5.38, H, -hd, -hd + 0.26, m_shop_tile)
        mb.box_bounds(-hw, -hw + 0.26, 5.38, H, -hd, hd, m_shop_tile)
        mb.box_bounds(hw - 0.26, hw, 5.38, H, -hd, hd, m_shop_tile)
        mb.box_bounds(-hw + 0.26, hw - 0.26, 5.32, 5.44, -hd + 0.26, hd - 0.26, m_roof)
        # Stainless rooftop kitchen exhaust stack & mushroom dome
        mb.box((2.4, 5.95, 0.8), (0.68, 1.10, 0.68), m_steel, bevel=0.016)
        mb.cylinder((2.4, 6.50, 0.8), (2.4, 6.86, 0.8), 0.56, 0.18, m_steel, segs=18)
        add_ac_condenser(mb, (-2.6, 5.76, -1.4), "+Z", m_ac_body, m_iron, m_steel)
        add_ac_condenser(mb, (-1.4, 5.76, -1.4), "+Z", m_ac_body, m_iron, m_steel)

        return mb.build_object()

    # ==========================================================================
    # 4. ShopTech247 (~8.6m wide, 7.6m deep, 5.6m tall) — 24/7 Convenience & PC Repair
    # ==========================================================================
    def make_shop_tech247() -> bpy.types.Object:
        mb = MeshBuilder("ShopTech247")
        W, D, H = 8.6, 7.6, 5.6
        hw, hd = W * 0.5, D * 0.5  # 4.3, 3.8

        # Crisp modern white cladding & cobalt-blue architectural corner columns
        mb.box_bounds(-hw, hw, 0.0, H - 0.42, -hd, 2.00, m_white_panel, uv_scale=0.45)
        mb.box_bounds(-hw, hw, 3.12, H - 0.42, 2.00, hd, m_white_panel, uv_scale=0.45)
        # Bold cobalt vertical accent columns with glowing cyan LED vertical light strips!
        for x0, x1 in [(-hw - 0.06, -3.72), (3.72, hw + 0.06)]:
            mb.box_bounds(x0, x1, 0.0, H - 0.18, 2.00, hd + 0.08, m_cobalt, bevel=0.018)
        mb.box_bounds(-3.76, -3.68, 0.35, 5.10, hd + 0.07, hd + 0.12, m_lit_cyan)
        mb.box_bounds(3.68, 3.76, 0.35, 5.10, hd + 0.07, hd + 0.12, m_lit_cyan)
        # Mid storefront piers & lower cobalt spandrels
        mb.box_bounds(-1.18, -0.92, 0.0, 3.12, 2.00, hd, m_white_panel)
        mb.box_bounds(0.92, 1.18, 0.0, 3.12, 2.00, hd, m_white_panel)
        mb.box_bounds(-3.72, -1.18, 0.0, 0.72, 3.45, hd + 0.02, m_cobalt, bevel=0.012)
        mb.box_bounds(1.18, 3.72, 0.0, 0.72, 3.45, hd + 0.02, m_cobalt, bevel=0.012)

        # Bright Cool-Lit Tech Store Interior Diorama visible through display windows!
        mb.box_bounds(-3.75, 3.75, 0.0, 0.06, 2.00, 3.68, m_white_panel)
        mb.box_bounds(-3.75, 3.75, 0.06, 3.08, 2.00, 2.08, m_int_bright)
        for lx in (-2.4, 0.0, 2.4):
            mb.box((lx, 3.02, 2.95), (1.75, 0.05, 0.18), m_lit_cool)
        # Left window: Display table with 3 glowing PC Monitors & RGB Gaming Towers!
        mb.box((-2.45, 0.76, 2.88), (2.05, 0.08, 0.78), m_white_panel, bevel=0.010)
        mb.box((-2.45, 0.40, 2.88), (1.92, 0.68, 0.66), m_cobalt)
        for mx in (-3.05, -2.42, -1.78):
            mb.box((mx, 1.06, 2.88), (0.48, 0.32, 0.03), m_iron, bevel=0.006)
            mb.box((mx, 1.06, 2.90), (0.44, 0.27, 0.01), m_lit_cyan)
            mb.box((mx, 0.85, 2.85), (0.12, 0.12, 0.08), m_iron)
        # Right window: Multi-tier hardware shelves with PC cases & bright product boxes
        mb.box((2.45, 1.15, 2.65), (2.15, 2.20, 0.56), m_iron, bevel=0.010)
        for sy in (0.65, 1.25, 1.85):
            mb.box((2.45, sy, 2.65), (2.10, 0.04, 0.58), m_steel)
            for bx_i, bx_p in enumerate([1.75, 2.22, 2.68, 3.15]):
                mb.box((bx_p, sy + 0.24, 2.68), (0.28, 0.40, 0.38), m_iron if bx_i % 2 == 0 else m_cobalt, bevel=0.008)
                mb.box((bx_p, sy + 0.24, 2.875), (0.18, 0.28, 0.01), m_lit_cyan if bx_i % 2 == 0 else m_prod_red)

        # Recessed Storefront Display Windows + Clear Glass
        for wx0, wx1 in [(-3.72, -1.18), (1.18, 3.72)]:
            mb.box_bounds(wx0, wx0 + 0.06, 0.72, 2.98, 3.55, hd + 0.02, m_iron)
            mb.box_bounds(wx1 - 0.06, wx1, 0.72, 2.98, 3.55, hd + 0.02, m_iron)
            mb.box_bounds(wx0, wx1, 2.92, 2.98, 3.55, hd + 0.02, m_iron)
            mb.box_bounds(wx0 + 0.05, wx1 - 0.05, 0.74, 2.94, 3.65, 3.68, m_glass_clear)

        # Recessed Automatic Glass Door (X in [-0.92, +0.92])
        mb.box_bounds(-0.92, -0.85, 0.0, 2.74, 3.55, hd + 0.02, m_steel)
        mb.box_bounds(0.85, 0.92, 0.0, 2.74, 3.55, hd + 0.02, m_steel)
        mb.box_bounds(-0.92, 0.92, 2.70, 2.98, 3.55, hd + 0.04, m_cobalt)
        mb.box_bounds(-0.86, 0.86, 0.04, 2.70, 3.64, 3.67, m_glass_clear)
        mb.box_bounds(-0.025, 0.025, 0.04, 2.70, 3.62, 3.69, m_steel)

        # Illuminated Modern Cantilever Awning Fascia with Glowing Cyan Accent Bar!
        mb.box_bounds(-4.42, 4.42, 3.12, 4.38, hd, hd + 0.92, m_cobalt, bevel=0.024)
        mb.box_bounds(-4.18, 4.18, 3.30, 4.20, hd + 0.88, hd + 0.96, m_sign_dark, bevel=0.010)
        # Bright neon cyan accent strips along top & bottom edges of cantilevered fascia!
        mb.box_bounds(-4.46, 4.46, 3.14, 3.22, hd + 0.86, hd + 0.97, m_lit_cyan)
        mb.box_bounds(-4.46, 4.46, 4.28, 4.36, hd + 0.86, hd + 0.97, m_lit_cyan)
        # Downlights beneath cantilever overhang
        for lx in (-2.5, 0.0, 2.5):
            mb.box((lx, 3.105, hd + 0.45), (0.85, 0.02, 0.14), m_lit_cool)

        # Rooftop parapet, HVAC chiller, satellite dish & dual AC boxes
        mb.box_bounds(-hw - 0.12, hw + 0.12, 5.14, 5.34, -hd - 0.12, hd + 0.16, m_steel, bevel=0.018)
        mb.box_bounds(-hw, hw, 5.20, H, hd - 0.25, hd, m_white_panel)
        mb.box_bounds(-hw, hw, 5.20, H, -hd, -hd + 0.25, m_white_panel)
        mb.box_bounds(-hw, -hw + 0.25, 5.20, H, -hd, hd, m_white_panel)
        mb.box_bounds(hw - 0.25, hw, 5.20, H, -hd, hd, m_white_panel)
        mb.box_bounds(-hw + 0.25, hw - 0.25, 5.14, 5.24, -hd + 0.25, hd - 0.25, m_roof)
        add_ac_condenser(mb, (-2.0, 5.62, -1.2), "+Z", m_ac_body, m_iron, m_steel)
        add_ac_condenser(mb, (2.0, 5.62, -1.2), "+Z", m_ac_body, m_iron, m_steel)
        # Satellite dish on roof corner
        mb.cylinder((2.8, 5.24, 1.4), (2.8, 6.05, 1.4), 0.04, 0.04, m_iron, segs=10)
        mb.cylinder((2.8, 6.12, 1.4), (2.55, 6.32, 1.65), 0.42, 0.06, m_white_panel, segs=18)

        return mb.build_object()

    # ==========================================================================
    # 5. ShopWarehouse (~11.8m wide, 8.6m deep, 6.6m tall) — Logistics Warehouse
    # ==========================================================================
    def make_shop_warehouse() -> bpy.types.Object:
        mb = MeshBuilder("ShopWarehouse")
        W, D, H = 11.8, 8.6, 6.6
        hw, hd = W * 0.5, D * 0.5  # 5.9, 4.3

        # Main corrugated steel building volume (recessed behind roll-up bays by 0.35m on front)
        mb.box_bounds(-hw, hw, 0.92, H - 0.45, -hd, hd - 0.32, m_corrugated, uv_scale=0.52)
        mb.box_bounds(-hw, hw, 3.72, H - 0.45, hd - 0.32, hd, m_corrugated, uv_scale=0.52)
        # Heavy concrete plinth base on sides, back, and front bay piers
        mb.box_bounds(-hw - 0.04, hw + 0.04, 0.0, 0.94, -hd - 0.04, hd - 0.30, m_plinth, bevel=0.016)
        for x0, x1 in [(-hw, -4.62), (-0.98, 0.98), (4.62, hw)]:
            mb.box_bounds(x0, x1, 0.0, 0.94, hd - 0.34, hd + 0.04, m_plinth, bevel=0.014)
            mb.box_bounds(x0, x1, 0.94, 3.72, hd - 0.34, hd, m_corrugated, uv_scale=0.52)

        # Exposed Structural Steel I-Beam Pilasters along front & sides
        for px in (-hw - 0.04, -4.68, -0.92, 0.92, 4.68, hw + 0.04):
            mb.box((px, (H - 0.25) * 0.5, hd + 0.02), (0.20, H - 0.25, 0.22), m_iron, bevel=0.012)
        for pz in (-hd, -1.5, 1.5, hd):
            mb.box((-hw - 0.04, (H - 0.25) * 0.5, pz), (0.22, H - 0.25, 0.20), m_iron, bevel=0.012)
            mb.box((hw + 0.04, (H - 0.25) * 0.5, pz), (0.22, H - 0.25, 0.20), m_iron, bevel=0.012)

        # 2 Detailed Recessed Ribbed Roll-Up Loading Bay Doors (X in [-4.58, -1.02] & [+1.02, +4.58], Y in [0.0, 3.65])
        for bx0, bx1 in [(-4.58, -1.02), (1.02, 4.58)]:
            bcx = (bx0 + bx1) * 0.5
            bw = bx1 - bx0
            # Recessed backing shutter plane
            mb.box_bounds(bx0, bx1, 0.06, 3.64, hd - 0.34, hd - 0.22, m_shutter_steel)
            # 16 real 3D horizontal slatted shutter corrugation ribs!
            for s in range(16):
                sy = 0.16 + s * 0.22
                mb.box((bcx, sy, hd - 0.20), (bw - 0.04, 0.12, 0.045), m_shutter_steel, bevel=0.008)
            # Heavy rubber bottom seal + steel lift handle + lock plate
            mb.box_bounds(bx0, bx1, 0.0, 0.08, hd - 0.25, hd - 0.16, m_iron)
            mb.box((bcx, 0.42, hd - 0.16), (0.34, 0.08, 0.04), m_iron, bevel=0.008)
            # Top roller shutter drum housing inside recess
            mb.box_bounds(bx0 - 0.04, bx1 + 0.04, 3.55, 3.78, hd - 0.32, hd + 0.06, m_iron, bevel=0.012)
            # Safety Yellow/Black Diagonal Chevron Bumpers flanking both bay doors!
            for gx in (bx0 - 0.14, bx1 + 0.14):
                mb.box((gx, 0.62, hd + 0.06), (0.22, 1.24, 0.14), m_chevron, bevel=0.012, uv_scale=1.1)
                # Protective steel safety bollard in front of bay jamb
                mb.cylinder((gx, 0.0, hd + 0.46), (gx, 0.92, hd + 0.46), 0.075, 0.075, m_safety_yellow, segs=14)
                mb.cylinder((gx, 0.72, hd + 0.46), (gx, 0.84, hd + 0.46), 0.078, 0.078, m_iron, segs=14)

        # Heavy Industrial Overhang Steel Canopy (Y in [4.02, 4.44], Z in [4.30, 5.88])
        mb.box((0.0, 4.24, 5.06), (11.35, 0.14, 1.62), m_iron, bevel=0.018, rot_x_deg=8.0)
        mb.box_bounds(-5.70, 5.70, 4.02, 4.24, 5.80, 5.92, m_safety_yellow, bevel=0.012)
        for tx in (-5.1, -1.7, 1.7, 5.1):
            mb.cylinder((tx, 4.18, 5.72), (tx, 4.92, hd + 0.04), 0.042, 0.042, m_iron, segs=8)

        # 4 Industrial Wall Floodlights (metal hoods + glowing warm-white lenses)
        for fx in (-4.1, -1.5, 1.5, 4.1):
            mb.box((fx, 4.58, hd + 0.24), (0.06, 0.06, 0.46), m_iron)
            mb.box((fx, 4.52, hd + 0.48), (0.34, 0.18, 0.22), m_iron, bevel=0.012, rot_x_deg=32.0)
            mb.box((fx, 4.45, hd + 0.52), (0.28, 0.04, 0.16), m_lit_store, rot_x_deg=32.0)

        # Upper Clerestory Industrial Ribbon Windows (front & sides)
        for wx in (-3.2, 0.0, 3.2):
            add_recessed_window(mb, wx, 5.42, hd, 2.35, 0.82, "+Z", m_iron, m_steel, m_lit_warm, mullions=4, add_header=False)
        for side_f, sx in [("-X", -hw), ("+X", hw)]:
            for wz in (-2.2, 1.2):
                add_recessed_window(mb, sx, 5.35, wz, 2.40, 0.80, side_f, m_iron, m_steel, m_glass_dark, mullions=4, add_header=False)

        # Side personnel steel door on +X wall
        mb.box((hw + 0.02, 1.12, -2.55), (0.08, 2.24, 1.05), m_iron, bevel=0.010)
        mb.box((hw + 0.35, 2.36, -2.55), (0.72, 0.10, 1.35), m_iron, bevel=0.010)

        # Roof parapet + 3 Sculpted Whirlybird Turbine Vents + Skylight Monitor Ridge!
        mb.box_bounds(-hw - 0.14, hw + 0.14, 6.08, 6.26, -hd - 0.14, hd + 0.14, m_iron, bevel=0.018)
        mb.box_bounds(-hw, hw, 6.18, H, hd - 0.24, hd, m_corrugated)
        mb.box_bounds(-hw, hw, 6.18, H, -hd, -hd + 0.24, m_corrugated)
        mb.box_bounds(-hw, -hw + 0.24, 6.18, H, -hd, hd, m_corrugated)
        mb.box_bounds(hw - 0.24, hw, 6.18, H, -hd, hd, m_corrugated)
        mb.box_bounds(-hw + 0.24, hw - 0.24, 6.10, 6.22, -hd + 0.24, hd - 0.24, m_roof)
        # Raised monitor skylight ridge
        mb.box_bounds(-3.6, 3.6, 6.22, 6.95, -0.9, 0.9, m_steel, bevel=0.02)
        mb.box_bounds(-3.4, 3.4, 6.36, 6.82, 0.88, 0.94, m_glass_dark)
        mb.box_bounds(-3.4, 3.4, 6.36, 6.82, -0.94, -0.88, m_glass_dark)
        # 3 sculpted turbine vents
        for vx in (-3.8, 0.0, 3.8):
            mb.cylinder((vx, 6.22, -2.45), (vx, 6.68, -2.45), 0.26, 0.24, m_steel, segs=16)
            mb.lathe((vx, 6.66, -2.45), [(0.24, 0.0), (0.38, 0.18), (0.34, 0.36), (0.16, 0.44), (0.0, 0.46)], m_chrome, segs=16)

        return mb.build_object()

    # ==========================================================================
    # 6. SkylineTowerA (~11.0m x 10.0m, 17.5m tall — 5-Story Stepped Mid-Rise)
    # ==========================================================================
    def make_skyline_tower_a() -> bpy.types.Object:
        mb = MeshBuilder("SkylineTowerA")
        rng = random.Random(301)

        # 2-story granite/brick podium (11.0m x 10.0m, Y in [0, 6.4])
        mb.box_bounds(-5.5, 5.5, 0.0, 6.40, -5.0, 5.0, m_warm_brick, uv_scale=0.45)
        mb.box_bounds(-5.70, 5.70, 6.30, 6.62, -5.20, 5.20, m_stone, bevel=0.028)
        # Podium lobby entrance recess + arched glass storefront bays on +Z
        mb.box_bounds(-1.75, 1.75, 0.0, 3.35, 4.72, 5.14, m_iron, bevel=0.016)
        mb.box_bounds(-1.55, 1.55, 0.08, 3.15, 5.06, 5.12, m_lit_warm)
        mb.box_bounds(-2.20, 2.20, 3.30, 3.56, 4.95, 5.88, m_iron, bevel=0.016)
        for wx in (-3.65, 3.65):
            add_recessed_window(mb, wx, 1.85, 5.0, 2.10, 2.15, "+Z", m_iron, m_stone, m_lit_warm, mullions=3)
            add_recessed_window(mb, wx, 4.75, 5.0, 2.10, 1.55, "+Z", m_iron, m_stone, m_glass_dark, mullions=2)
        add_recessed_window(mb, 0.0, 4.75, 5.0, 2.20, 1.55, "+Z", m_iron, m_stone, m_lit_warm, mullions=2)

        # Recessed 3-story cream-plaster tower shaft (9.6m x 8.8m, Y in [6.4, 15.8])
        mb.box_bounds(-4.8, 4.8, 6.4, 15.8, -4.4, 4.4, m_tower_plaster, uv_scale=0.32)
        for fy in (9.5, 12.6, 15.8):
            mb.box_bounds(-4.98, 4.98, fy - 0.14, fy + 0.14, -4.58, 4.58, m_stone, bevel=0.022)
        # 4-sided grid of framed recessed windows (mix of warm lit & cool reflective!)
        for fl_y in (6.4, 9.5, 12.6):
            for face, coord in [("+Z", 4.4), ("-Z", -4.4), ("+X", 4.8), ("-X", -4.8)]:
                positions = (-3.0, -1.0, 1.0, 3.0) if face in ("+Z", "-Z") else (-2.6, 0.0, 2.6)
                for p in positions:
                    pane = m_lit_warm if rng.random() < 0.44 else (m_lit_cool if rng.random() < 0.22 else m_glass_dark)
                    wx = p if face in ("+Z", "-Z") else coord
                    wz = coord if face in ("+Z", "-Z") else p
                    add_recessed_window(mb, wx, fl_y + 1.58, wz, 1.42, 1.48, face, m_iron, m_stone, pane, mullions=2, depth=0.14)
            # Projecting balconies on front corners
            for bx in (-3.25, 3.25):
                mb.box_bounds(bx - 1.15, bx + 1.15, fl_y + 0.02, fl_y + 0.18, 4.40, 5.15, m_stone, bevel=0.016)
                mb.box_bounds(bx - 1.12, bx + 1.12, fl_y + 0.18, fl_y + 1.08, 5.06, 5.14, m_iron, bevel=0.008)

        # Rooftop parapet + mechanical penthouse + twin HVAC & steel water tank
        mb.box_bounds(-4.8, 4.8, 15.8, 16.55, 4.10, 4.40, m_tower_plaster)
        mb.box_bounds(-4.8, 4.8, 15.8, 16.55, -4.40, -4.10, m_tower_plaster)
        mb.box_bounds(-4.8, -4.50, 15.8, 16.55, -4.10, 4.10, m_tower_plaster)
        mb.box_bounds(4.50, 4.8, 15.8, 16.55, -4.10, 4.10, m_tower_plaster)
        mb.box_bounds(-4.5, 4.5, 15.72, 15.88, -4.1, 4.1, m_roof)
        mb.box_bounds(-3.2, 0.4, 15.88, 17.75, -2.8, 0.6, m_office_stone, bevel=0.022)
        mb.box_bounds(1.4, 3.5, 15.88, 17.05, -2.4, -0.4, m_ac_body, bevel=0.02)
        mb.cylinder((2.2, 15.88, 2.0), (2.2, 17.85, 2.0), 0.72, 0.72, m_steel, segs=18)
        mb.cylinder((-2.4, 17.75, -2.0), (-2.4, 20.1, -2.0), 0.04, 0.015, m_steel, segs=8)

        return mb.build_object()

    # ==========================================================================
    # 7. SkylineTowerB (~12.4m x 11.4m, 21.5m + spire 25.5m — Glass Office Tower)
    # ==========================================================================
    def make_skyline_tower_b() -> bpy.types.Object:
        mb = MeshBuilder("SkylineTowerB")
        rng = random.Random(302)

        # Double-height granite colonnade lobby podium (12.4m x 11.4m, Y in [0, 5.2])
        mb.box_bounds(-5.4, 5.4, 0.0, 5.2, -4.9, 4.9, m_glass_blue)
        mb.box_bounds(-5.2, 5.2, 0.1, 4.6, -4.7, 4.94, m_lit_warm)
        mb.box_bounds(-6.2, 6.2, 4.85, 5.42, -5.7, 5.7, m_office_stone, bevel=0.028)
        # Perimeter colonnade columns
        for cx in (-5.9, -2.95, 0.0, 2.95, 5.9):
            mb.box((cx, 2.45, 5.42), (0.62, 4.90, 0.62), m_office_stone, bevel=0.018)
            mb.box((cx, 2.45, -5.42), (0.62, 4.90, 0.62), m_office_stone, bevel=0.018)
        for cz in (-2.7, 0.0, 2.7):
            mb.box((-5.9, 2.45, cz), (0.62, 4.90, 0.62), m_office_stone, bevel=0.018)
            mb.box((5.9, 2.45, cz), (0.62, 4.90, 0.62), m_office_stone, bevel=0.018)

        # Mid & Upper Curtain-Wall Tower with Architectural Setback at Y = 14.8!
        tiers = [
            (5.4, 14.8, 5.8, 5.3, 3),  # 3 office floors
            (14.8, 21.2, 4.8, 4.4, 2),  # 2 setback executive floors
        ]
        for y0, y1, tx, tz, n_fl in tiers:
            # Core dark glass curtain box
            mb.box_bounds(-tx, tx, y0, y1, -tz, tz, m_glass_blue)
            fl_h = (y1 - y0) / n_fl
            # Spandrel concrete floor bands + crisp vertical architectural concrete fins
            for f in range(n_fl + 1):
                fy = y0 + f * fl_h
                mb.box_bounds(-tx - 0.14, tx + 0.14, fy - 0.24, fy + 0.24, -tz - 0.14, tz + 0.14, m_office_stone, bevel=0.018)
            for f in range(n_fl):
                fy_mid = y0 + (f + 0.5) * fl_h
                # Lit office interior panels scattered across curtain wall
                for sx in range(-2, 3):
                    for face_z in (-1, 1):
                        if rng.random() < 0.48:
                            lm = m_lit_warm if rng.random() < 0.62 else m_lit_cool
                            mb.box((sx * (tx * 0.36), fy_mid, face_z * (tz + 0.025)), (tx * 0.30, fl_h * 0.60, 0.03), lm)
                for sz in range(-2, 3):
                    for face_x in (-1, 1):
                        if rng.random() < 0.45:
                            lm = m_lit_warm if rng.random() < 0.55 else m_lit_cool
                            mb.box((face_x * (tx + 0.025), fy_mid, sz * (tz * 0.36)), (0.03, fl_h * 0.60, tz * 0.30), lm)
            # Vertical mullion fins wrapping all 4 faces
            for k in range(7):
                u = -tx + (2.0 * tx * k / 6.0)
                mb.box((u, (y0 + y1) * 0.5, tz + 0.08), (0.20, y1 - y0, 0.24), m_office_stone, bevel=0.012)
                mb.box((u, (y0 + y1) * 0.5, -tz - 0.08), (0.20, y1 - y0, 0.24), m_office_stone, bevel=0.012)
            for k in range(6):
                v = -tz + (2.0 * tz * k / 5.0)
                mb.box((tx + 0.08, (y0 + y1) * 0.5, v), (0.24, y1 - y0, 0.20), m_office_stone, bevel=0.012)
                mb.box((-tx - 0.08, (y0 + y1) * 0.5, v), (0.24, y1 - y0, 0.20), m_office_stone, bevel=0.012)

        # Illuminated Crown Accent Trim + Rooftop Cooling Towers + Tall Communications Spire (25.8m)
        mb.box_bounds(-4.98, 4.98, 21.15, 22.05, -4.58, 4.58, m_iron, bevel=0.024)
        mb.box_bounds(-5.04, 5.04, 21.62, 21.78, -4.64, 4.64, m_lit_cyan)
        mb.box_bounds(-4.4, 4.4, 21.1, 21.25, -4.0, 4.0, m_roof)
        mb.box_bounds(-3.2, -0.6, 21.25, 22.65, -2.4, 0.4, m_ac_body, bevel=0.02)
        mb.box_bounds(0.8, 3.2, 21.25, 22.35, -2.0, 0.6, m_steel, bevel=0.02)
        # Communications spire + red aviation beacon
        mb.box((0.0, 22.1, 0.0), (1.4, 1.6, 1.4), m_iron, bevel=0.02)
        mb.cylinder((0.0, 22.8, 0.0), (0.0, 25.85, 0.0), 0.18, 0.04, m_steel, segs=14)
        mb.cylinder((0.0, 25.85, 0.0), (0.0, 26.05, 0.0), 0.09, 0.09, m_lit_beacon_red, segs=12)

        return mb.build_object()

    # ==========================================================================
    # 8. SkylineTowerC (~13.0m x 11.6m, 25.5m tall — Tiered Landmark w/ Helipad)
    # ==========================================================================
    def make_skyline_tower_c() -> bpy.types.Object:
        mb = MeshBuilder("SkylineTowerC")
        rng = random.Random(303)

        # 3 dramatic tiered setbacks in warm terracotta-stone & golden-reflective dark glass!
        tiers = [
            (0.0, 9.6, 6.5, 5.8, 3, m_tower_terracotta),
            (9.6, 18.6, 5.6, 5.0, 3, m_office_stone),
            (18.6, 24.8, 4.6, 4.2, 2, m_tower_terracotta),
        ]
        for y0, y1, tx, tz, n_fl, wall_mat in tiers:
            mb.box_bounds(-tx, tx, y0, y1, -tz, tz, wall_mat, uv_scale=0.35)
            # Heavy corner bevel buttresses
            for sx in (-1, 1):
                for sz in (-1, 1):
                    mb.box((sx * (tx - 0.42), (y0 + y1) * 0.5, sz * (tz - 0.42)), (1.05, y1 - y0, 1.05), m_tower_concrete, bevel=0.03)
            fl_h = (y1 - y0) / n_fl
            # Crown ledge per tier
            mb.box_bounds(-tx - 0.20, tx + 0.20, y1 - 0.22, y1 + 0.22, -tz - 0.20, tz + 0.20, m_stone, bevel=0.025)
            # Framed windows across all 4 faces
            for f in range(n_fl):
                fy = y0 + (f + 0.52) * fl_h
                for face, dist, span in [("+Z", tz, tx - 1.4), ("-Z", -tz, tx - 1.4), ("+X", tx, tz - 1.3), ("-X", -tx, tz - 1.3)]:
                    n_win = 4 if span > 3.6 else 3
                    for k in range(n_win):
                        u = -span + (2.0 * span * k / max(n_win - 1, 1))
                        pane = m_lit_warm if rng.random() < 0.46 else (m_lit_cool if rng.random() < 0.16 else m_glass_dark)
                        wx = u if face in ("+Z", "-Z") else dist
                        wz = dist if face in ("+Z", "-Z") else u
                        add_recessed_window(mb, wx, fy, wz, 1.45, 1.72, face, m_iron, m_stone, pane, mullions=2, depth=0.14)

        # Ground entrance canopy facing +Z
        mb.box_bounds(-2.6, 2.6, 0.0, 3.6, 5.55, 5.95, m_iron, bevel=0.016)
        mb.box_bounds(-2.2, 2.2, 0.06, 3.3, 5.88, 5.96, m_lit_warm)
        mb.box_bounds(-3.0, 3.0, 3.55, 3.85, 5.80, 6.95, m_iron, bevel=0.02)

        # Rooftop Parapet + Raised Octagonal HELIPAD Deck + Red Aviation Corner Beacons!
        mb.box_bounds(-4.6, 4.6, 24.8, 25.45, 4.0, 4.2, m_tower_concrete)
        mb.box_bounds(-4.6, 4.6, 24.8, 25.45, -4.2, -4.0, m_tower_concrete)
        mb.box_bounds(-4.6, -4.4, 24.8, 25.45, -4.0, 4.0, m_tower_concrete)
        mb.box_bounds(4.4, 4.6, 24.8, 25.45, -4.0, 4.0, m_tower_concrete)
        mb.box_bounds(-4.4, 4.4, 24.72, 24.88, -4.0, 4.0, m_roof)

        # Helipad platform (elevated octagonal pad at Y = 25.55)
        mb.cylinder((0.0, 24.88, 0.0), (0.0, 25.55, 0.0), 3.35, 3.35, m_plinth, segs=8)
        mb.cylinder((0.0, 25.55, 0.0), (0.0, 25.60, 0.0), 2.85, 2.85, m_safety_yellow, segs=24)
        mb.cylinder((0.0, 25.56, 0.0), (0.0, 25.61, 0.0), 2.58, 2.58, m_roof, segs=24)
        # Crisp painted yellow "H" on helipad
        mb.box((-0.78, 25.62, 0.0), (0.34, 0.03, 2.35), m_safety_yellow)
        mb.box((0.78, 25.62, 0.0), (0.34, 0.03, 2.35), m_safety_yellow)
        mb.box((0.0, 25.62, 0.0), (1.56, 0.03, 0.34), m_safety_yellow)
        # 4 glowing red aviation obstacle beacons on tower crown corners
        for sx in (-4.4, 4.4):
            for sz in (-4.0, 4.0):
                mb.cylinder((sx, 25.45, sz), (sx, 26.05, sz), 0.05, 0.04, m_iron, segs=8)
                mb.cylinder((sx, 26.05, sz), (sx, 26.24, sz), 0.11, 0.11, m_lit_beacon_red, segs=12)

        return mb.build_object()

    # Build all 8 standalone root objects at (0, 0, 0) facing Godot +Z
    builders = [
        make_shop_mina_mart,
        make_shop_coffee,
        make_shop_diner,
        make_shop_tech247,
        make_shop_warehouse,
        make_skyline_tower_a,
        make_skyline_tower_b,
        make_skyline_tower_c,
    ]
    for fn in builders:
        obj = fn()
        report[obj.name] = compute_godot_bounds(obj)

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    shops_path = OUT_DIR / "shops_pack.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(shops_path),
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )

    return {
        "file": str(shops_path),
        "size_bytes": shops_path.stat().st_size,
        "objects": report,
    }


def main() -> None:
    import json

    print("=== Building District A Architectural Assets (Blender 5.2) ===")
    apt_res = build_apt_a_building()
    print(f"[OK] Exported {apt_res['file']} ({apt_res['size_bytes'] / 1024:.1f} KB)")
    print("     AptABuilding bounds (Godot):", apt_res["bounds_godot"])

    shops_res = build_shops_pack()
    print(f"[OK] Exported {shops_res['file']} ({shops_res['size_bytes'] / 1024:.1f} KB)")
    for name, b in shops_res["objects"].items():
        print(f"     {name:16s} size={b['size']} min={b['min']} max={b['max']} tris={b['tris']}")

    summary = {"apt_a_building": apt_res, "shops_pack": shops_res}
    print("JSON_SUMMARY:" + json.dumps(summary))


if __name__ == "__main__":
    main()
