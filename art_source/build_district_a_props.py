r"""
District A Urban Props, Foliage, Vehicles & Tileable PBR Textures Builder
for Broke Trader (d:\Ark1\Project2) — Blender 5.2 LTS headless script.

Outputs:
  Textures (512x512 seamless PNG):
    game/assets/district_a/textures/asphalt_albedo.png
    game/assets/district_a/textures/sidewalk_albedo.png
    game/assets/district_a/textures/brick_albedo.png
    game/assets/district_a/textures/plaster_albedo.png
    game/assets/district_a/textures/wood_albedo.png
  GLBs (export_yup=True, export_apply=True, origin at ground Z=0):
    game/assets/district_a/trees_foliage.glb
    game/assets/district_a/vehicles.glb
    game/assets/district_a/street_props.glb

Optional CLI args after `--`:
  --only textures|trees|vehicles|props|all  (default: all)
  --preview-dir <path>                      (optional preview renders for inspection)
"""

import bpy
import bmesh
import math
import os
import random
import sys
from pathlib import Path
from mathutils import Vector, Matrix, Euler
import numpy as np


ROOT = Path(r"d:\Ark1\Project2")
OUT_DIR = ROOT / "game" / "assets" / "district_a"
TEX_DIR = OUT_DIR / "textures"


# =============================================================================
# 1. PERIODIC / SEAMLESS PROCEDURAL TEXTURE SYNTHESIS (NUMPY -> BLENDER PNG)
# =============================================================================

def _fade(t):
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


def periodic_value_noise(h, w, period_y, period_x, seed=0):
    """Exact seamless periodic 2D value noise on [0, 1] grid."""
    rng = np.random.default_rng(seed)
    grid = rng.random((period_y, period_x), dtype=np.float32)
    ys = np.linspace(0, period_y, h, endpoint=False, dtype=np.float32)
    xs = np.linspace(0, period_x, w, endpoint=False, dtype=np.float32)
    yi = np.floor(ys).astype(np.int32)
    xi = np.floor(xs).astype(np.int32)
    yf = _fade(ys - yi)[:, None]
    xf = _fade(xs - xi)[None, :]
    y0 = yi % period_y
    y1 = (yi + 1) % period_y
    x0 = xi % period_x
    x1 = (xi + 1) % period_x
    v00 = grid[np.ix_(y0, x0)]
    v10 = grid[np.ix_(y0, x1)]
    v01 = grid[np.ix_(y1, x0)]
    v11 = grid[np.ix_(y1, x1)]
    top = v00 * (1.0 - xf) + v10 * xf
    bot = v01 * (1.0 - xf) + v11 * xf
    return top * (1.0 - yf) + bot * yf


def periodic_fbm(h, w, base_y=4, base_x=4, octaves=5, persistence=0.52, seed=100):
    """Multi-octave seamless FBM noise normalized to [0, 1]."""
    acc = np.zeros((h, w), dtype=np.float32)
    amp = 1.0
    norm = 0.0
    py, px = base_y, base_x
    for i in range(octaves):
        acc += amp * periodic_value_noise(h, w, max(1, py), max(1, px), seed=seed + i * 37)
        norm += amp
        amp *= persistence
        py *= 2
        px *= 2
    return acc / max(norm, 1e-6)


def save_rgba_png(arr_rgb, filepath, srgb=True):
    """Save HxWx3 float32 [0..1] array as PNG via Blender image API."""
    h, w, c = arr_rgb.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[:, :, :3] = np.clip(arr_rgb, 0.0, 1.0)
    if c == 4:
        rgba[:, :, 3] = np.clip(arr_rgb[:, :, 3], 0.0, 1.0)
    rgba_flip = np.flipud(rgba)
    img_name = Path(filepath).name
    if img_name in bpy.data.images:
        bpy.data.images.remove(bpy.data.images[img_name])
    img = bpy.data.images.new(img_name, width=w, height=h, alpha=(c == 4), float_buffer=False)
    img.colorspace_settings.name = 'sRGB' if srgb else 'Non-Color'
    img.pixels.foreach_set(rgba_flip.ravel())
    img.filepath_raw = str(filepath)
    img.file_format = 'PNG'
    img.save()
    bpy.data.images.remove(img)


def make_packed_image(name, arr_rgb, srgb=True):
    """Create and pack an in-memory Blender image for GLB embedding."""
    h, w = arr_rgb.shape[:2]
    c = arr_rgb.shape[2]
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[:, :, :min(c, 4)] = np.clip(arr_rgb[:, :, :min(c, 4)], 0.0, 1.0)
    rgba_flip = np.flipud(rgba)
    if name in bpy.data.images:
        bpy.data.images.remove(bpy.data.images[name])
    img = bpy.data.images.new(name, width=w, height=h, alpha=(c == 4), float_buffer=False)
    img.colorspace_settings.name = 'sRGB' if srgb else 'Non-Color'
    img.pixels.foreach_set(rgba_flip.ravel())
    img.pack()
    return img


def height_to_normal(height_map, strength=2.2):
    """Convert seamless heightmap [0..1] to tangent-space normal map RGB [0..1]."""
    dx = (np.roll(height_map, -1, axis=1) - np.roll(height_map, 1, axis=1)) * 0.5 * strength
    dy = (np.roll(height_map, -1, axis=0) - np.roll(height_map, 1, axis=0)) * 0.5 * strength
    nx = -dx
    ny = dy
    nz = np.ones_like(height_map)
    length = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    nrgb = np.stack([(nx / length) * 0.5 + 0.5,
                     (ny / length) * 0.5 + 0.5,
                     (nz / length) * 0.5 + 0.5], axis=-1)
    return np.clip(nrgb, 0.0, 1.0).astype(np.float32)


def generate_asphalt_texture(size=512):
    """Dark realistic urban asphalt with crisp mineral stone aggregate & subtle tire wear."""
    rng = np.random.default_rng(101)
    macro = periodic_fbm(size, size, 4, 4, octaves=4, persistence=0.55, seed=11)
    med = periodic_fbm(size, size, 16, 16, octaves=4, persistence=0.55, seed=29)
    fine = periodic_fbm(size, size, 64, 64, octaves=3, persistence=0.60, seed=47)
    pebble = periodic_fbm(size, size, 128, 128, octaves=2, persistence=0.62, seed=71)
    # Subtle longitudinal road wear polish (no artificial closed loops)
    wear = periodic_fbm(size, size, 2, 6, octaves=3, persistence=0.45, seed=61)
    # Crisp mineral gravel aggregate flecks (bright quartz + medium granite + dark bitumen pores)
    grit = rng.random((size, size), dtype=np.float32)
    bright_fleck = (grit > 0.94).astype(np.float32) * rng.uniform(0.08, 0.22, (size, size)).astype(np.float32)
    med_fleck = ((grit > 0.78) & (grit <= 0.94)).astype(np.float32) * rng.uniform(0.02, 0.07, (size, size)).astype(np.float32)
    dark_pore = (grit < 0.12).astype(np.float32) * rng.uniform(0.04, 0.09, (size, size)).astype(np.float32)

    base = 0.215 + (macro - 0.5) * 0.065 + (med - 0.5) * 0.055 + (fine - 0.5) * 0.06 + (pebble - 0.5) * 0.045
    base = base + (wear - 0.5) * 0.032 + bright_fleck + med_fleck - dark_pore

    r = base * 0.97 + bright_fleck * 0.16 + (macro - 0.5) * 0.010
    g = base * 0.99 + bright_fleck * 0.14
    b = base * 1.04 + bright_fleck * 0.11
    return np.clip(np.stack([r, g, b], axis=-1), 0.06, 0.76).astype(np.float32)


def generate_sidewalk_texture(size=512):
    """Clean light-grey concrete sidewalk paving tiles (4x4 grid) with grout joints & weathering."""
    rng = np.random.default_rng(202)
    tiles = 4
    step = size // tiles
    yy, xx = np.mgrid[0:size, 0:size]
    ty = yy // step
    tx = xx // step
    ly = yy % step
    lx = xx % step

    dy = np.minimum(ly, step - 1 - ly)
    dx = np.minimum(lx, step - 1 - lx)
    d_edge = np.minimum(dx, dy).astype(np.float32)

    wob = (periodic_fbm(size, size, 16, 16, octaves=3, seed=211) - 0.5) * 1.2
    d_wob = d_edge + wob
    grout = np.clip(1.0 - d_wob / 3.0, 0.0, 1.0)
    bevel_hl = np.clip(1.0 - np.abs(d_wob - 4.2) / 2.2, 0.0, 1.0) * 0.045

    tile_val = rng.uniform(-0.032, 0.032, (tiles, tiles)).astype(np.float32)
    tile_warm = rng.uniform(-0.012, 0.012, (tiles, tiles)).astype(np.float32)
    per_tile = tile_val[ty, tx]
    per_warm = tile_warm[ty, tx]

    macro = periodic_fbm(size, size, 4, 4, octaves=4, seed=223)
    fine = periodic_fbm(size, size, 48, 48, octaves=3, seed=241)
    speck = (rng.random((size, size)).astype(np.float32) - 0.5) * 0.045
    edge_grime = np.exp(-np.maximum(d_edge, 0.0) / 14.0) * (0.045 * macro)

    val = 0.67 + per_tile + (macro - 0.5) * 0.075 + (fine - 0.5) * 0.05 + speck + bevel_hl - edge_grime
    val = val * (1.0 - 0.44 * grout)

    r = val * (1.01 + per_warm) - grout * 0.02
    g = val * 1.00 - grout * 0.02
    b = val * (0.98 - per_warm) - grout * 0.01
    return np.clip(np.stack([r, g, b], axis=-1), 0.12, 0.92).astype(np.float32)


def generate_brick_texture(size=512):
    """Warm urban terracotta/brown running-bond architectural brick wall with mortar joints."""
    rng = np.random.default_rng(303)
    rows = 8
    cols = 4
    rh = size // rows
    cw = size // cols
    yy, xx = np.mgrid[0:size, 0:size]
    row_id = yy // rh
    x_shift = (xx + (row_id % 2) * (cw // 2)) % size
    col_id = x_shift // cw
    ly = yy % rh
    lx = x_shift % cw

    wob_x = (periodic_fbm(size, size, 16, 16, octaves=3, seed=311) - 0.5) * 2.0
    wob_y = (periodic_fbm(size, size, 16, 16, octaves=3, seed=317) - 0.5) * 1.6
    dy = np.minimum(ly, rh - 1 - ly).astype(np.float32) + wob_y
    dx = np.minimum(lx, cw - 1 - lx).astype(np.float32) + wob_x

    mortar_y = np.clip((4.2 - dy) / 2.2, 0.0, 1.0)
    mortar_x = np.clip((4.4 - dx) / 2.2, 0.0, 1.0)
    mortar = np.maximum(mortar_y, mortar_x)
    top_hl = np.clip(1.0 - np.abs(ly.astype(np.float32) - 5.5) / 2.6, 0.0, 1.0) * 0.055 * (1.0 - mortar)
    bot_sh = np.clip(1.0 - np.abs((rh - 1 - ly).astype(np.float32) - 5.5) / 2.8, 0.0, 1.0) * 0.065 * (1.0 - mortar)

    palette = np.array([
        [0.58, 0.29, 0.21],
        [0.52, 0.25, 0.19],
        [0.64, 0.35, 0.24],
        [0.46, 0.23, 0.18],
        [0.56, 0.32, 0.23],
        [0.50, 0.28, 0.21],
    ], dtype=np.float32)
    brick_idx = rng.integers(0, len(palette), size=(rows, cols))
    brick_col = palette[brick_idx[row_id, col_id]]
    brick_jitter = rng.uniform(-0.035, 0.035, (rows, cols, 3)).astype(np.float32)[row_id, col_id]
    brick_col = brick_col + brick_jitter

    clay_med = periodic_fbm(size, size, 16, 16, octaves=4, seed=331)
    clay_fine = periodic_fbm(size, size, 64, 64, octaves=3, seed=347)
    # Soft continuous porous kiln weathering (no hard blob islands)
    pore_n = periodic_fbm(size, size, 40, 40, octaves=3, seed=353)
    pores = np.clip((0.36 - pore_n) / 0.22, 0.0, 1.0) ** 1.6 * 0.07
    grit = (rng.random((size, size)).astype(np.float32) - 0.5) * 0.035
    macro = periodic_fbm(size, size, 4, 4, octaves=3, seed=367)

    brick_rgb = brick_col * (0.88 + 0.20 * clay_med[:, :, None] + 0.14 * (clay_fine[:, :, None] - 0.5))
    brick_rgb = (brick_rgb * (0.94 + 0.12 * macro[:, :, None])
                 + top_hl[:, :, None] - bot_sh[:, :, None] - pores[:, :, None] + grit[:, :, None])

    mortar_noise = 0.69 + (clay_fine - 0.5) * 0.14 + (macro - 0.5) * 0.07 + grit * 0.8
    mortar_rgb = np.stack([mortar_noise * 1.03, mortar_noise * 0.99, mortar_noise * 0.93], axis=-1)

    rgb = brick_rgb * (1.0 - mortar[:, :, None]) + mortar_rgb * mortar[:, :, None]
    return np.clip(rgb, 0.06, 0.90).astype(np.float32)


def generate_plaster_texture(size=512):
    """Warm cream/sand urban stucco plaster with organic trowel texture & crisp sand grit."""
    rng = np.random.default_rng(409)
    macro = periodic_fbm(size, size, 3, 3, octaves=4, persistence=0.55, seed=401)
    trowel_a = periodic_fbm(size, size, 6, 12, octaves=4, persistence=0.5, seed=419)
    trowel_b = periodic_fbm(size, size, 12, 6, octaves=4, persistence=0.5, seed=433)
    stucco_fine = periodic_fbm(size, size, 64, 64, octaves=3, persistence=0.60, seed=449)
    sand_grit = (rng.random((size, size)).astype(np.float32) - 0.5) * 0.032

    trowel = 0.5 * trowel_a + 0.5 * trowel_b
    shade = (macro - 0.5) * 0.085 + (trowel - 0.5) * 0.065 + (stucco_fine - 0.5) * 0.06 + sand_grit

    r = 0.858 + shade * 0.95
    g = 0.802 + shade * 0.92
    b = 0.706 + shade * 0.88 - (macro - 0.5) * 0.015
    return np.clip(np.stack([r, g, b], axis=-1), 0.35, 0.96).astype(np.float32)


def generate_wood_texture(size=512):
    """Warm slatted timber planks (4 horizontal boards) with crisp longitudinal wood grain."""
    rng = np.random.default_rng(505)
    planks = 4
    pw = size // planks
    yy, xx = np.mgrid[0:size, 0:size]
    plank_id = yy // pw
    ly = yy % pw

    d_seam = np.minimum(ly, pw - 1 - ly).astype(np.float32)
    seam = np.clip(1.0 - d_seam / 2.6, 0.0, 1.0)
    seam_hl = np.clip(1.0 - np.abs(ly.astype(np.float32) - 3.6) / 1.8, 0.0, 1.0) * 0.042

    # Elongated realistic lumber warp (gentle along plank length X, crisp fibers along Y)
    warp = periodic_fbm(size, size, 6, 2, octaves=4, persistence=0.48, seed=521)
    fine_fiber = periodic_fbm(size, size, 64, 6, octaves=3, persistence=0.58, seed=541)
    micro_pore = periodic_fbm(size, size, 128, 12, octaves=2, persistence=0.55, seed=557)
    ring_phase = (yy.astype(np.float32) / size) * 28.0 + warp * 2.4 + plank_id * 1.9
    rings = 0.5 + 0.5 * np.sin(ring_phase * 2.0 * math.pi)
    rings = np.power(rings, 0.72)

    plank_tint = rng.uniform(-0.055, 0.055, (planks, 1)).astype(np.float32)
    pt = plank_tint[plank_id, 0]

    grain = 0.46 * rings + 0.38 * fine_fiber + 0.16 * micro_pore
    r = 0.52 + 0.21 * grain + pt + seam_hl
    g = 0.35 + 0.16 * grain + pt * 0.8 + seam_hl * 0.7
    b = 0.21 + 0.09 * grain + pt * 0.5 + seam_hl * 0.4

    rgb = np.stack([r, g, b], axis=-1) * (1.0 - 0.58 * seam[:, :, None])
    return np.clip(rgb, 0.08, 0.88).astype(np.float32)


# --- Extra packed textures embedded inside GLBs (256x256 compact & sharp) ---

def gen_bark_textures(size=256):
    furrow = periodic_fbm(size, size, 4, 24, octaves=4, persistence=0.56, seed=601)
    ridge = np.abs(periodic_fbm(size, size, 3, 14, octaves=4, persistence=0.5, seed=613) - 0.5) * 2.0
    fine = periodic_fbm(size, size, 16, 48, octaves=3, seed=631)
    h = np.clip(0.55 * ridge + 0.30 * furrow + 0.15 * fine, 0.0, 1.0)
    moss = np.clip((0.36 - h) * 3.5, 0.0, 1.0) * periodic_fbm(size, size, 6, 6, octaves=3, seed=647)
    r = 0.20 + 0.22 * h - 0.04 * moss
    g = 0.16 + 0.18 * h + 0.08 * moss
    b = 0.12 + 0.14 * h - 0.03 * moss
    albedo = np.clip(np.stack([r, g, b], axis=-1), 0.05, 0.65).astype(np.float32)
    normal = height_to_normal(h, strength=3.6)
    return albedo, normal


def gen_foliage_texture(palette_mode="green", size=256):
    rng = np.random.default_rng(701 if palette_mode == "green" else 709)
    yy, xx = np.mgrid[0:size, 0:size]
    base_n = periodic_fbm(size, size, 8, 8, octaves=4, seed=719 if palette_mode == "green" else 727)
    fine_n = periodic_fbm(size, size, 32, 32, octaves=3, seed=733)
    canvas = np.zeros((size, size, 3), dtype=np.float32)
    weight = np.full((size, size), 0.15, dtype=np.float32)
    height = base_n * 0.4 + fine_n * 0.2
    if palette_mode == "green":
        cols = np.array([
            [0.16, 0.36, 0.13],
            [0.23, 0.47, 0.16],
            [0.31, 0.56, 0.19],
            [0.40, 0.64, 0.23],
            [0.12, 0.28, 0.11],
        ], dtype=np.float32)
        bg = np.array([0.14, 0.32, 0.12], dtype=np.float32)
    elif palette_mode == "dark_green":
        cols = np.array([
            [0.11, 0.27, 0.10],
            [0.16, 0.35, 0.13],
            [0.21, 0.42, 0.16],
            [0.09, 0.21, 0.09],
        ], dtype=np.float32)
        bg = np.array([0.10, 0.23, 0.09], dtype=np.float32)
    elif palette_mode == "autumn_gold":
        cols = np.array([
            [0.86, 0.62, 0.14],
            [0.92, 0.72, 0.18],
            [0.78, 0.46, 0.12],
            [0.64, 0.58, 0.18],
            [0.74, 0.36, 0.11],
        ], dtype=np.float32)
        bg = np.array([0.62, 0.44, 0.13], dtype=np.float32)
    else:  # autumn_amber
        cols = np.array([
            [0.76, 0.34, 0.11],
            [0.85, 0.48, 0.13],
            [0.62, 0.24, 0.10],
            [0.72, 0.44, 0.14],
            [0.54, 0.48, 0.16],
        ], dtype=np.float32)
        bg = np.array([0.55, 0.28, 0.10], dtype=np.float32)
    canvas += bg * 0.15

    for _ in range(280):
        cx = rng.uniform(0, size)
        cy = rng.uniform(0, size)
        ang = rng.uniform(0, math.pi)
        rx = rng.uniform(7.0, 16.0)
        ry = rx * rng.uniform(0.45, 0.72)
        dx = ((xx - cx + size * 0.5) % size) - size * 0.5
        dy = ((yy - cy + size * 0.5) % size) - size * 0.5
        ca, sa = math.cos(ang), math.sin(ang)
        u = (dx * ca + dy * sa) / rx
        v = (-dx * sa + dy * ca) / ry
        d2 = u * u + v * v
        mask = np.clip(1.0 - d2, 0.0, 1.0) ** 0.55
        vein = np.exp(-np.abs(v) * 6.0) * mask * 0.12
        col = cols[rng.integers(0, len(cols))] * rng.uniform(0.88, 1.12)
        canvas += (col[None, None, :] + vein[:, :, None]) * mask[:, :, None]
        weight += mask
        height = np.maximum(height, mask * rng.uniform(0.65, 1.0))

    albedo = (canvas / weight[:, :, None]) * (0.86 + 0.24 * base_n[:, :, None])
    normal = height_to_normal(height, strength=2.4)
    return np.clip(albedo, 0.04, 0.95).astype(np.float32), normal


def gen_cardboard_texture(size=256):
    flute = np.sin(np.linspace(0, 28 * 2 * math.pi, size, dtype=np.float32))[:, None] * 0.025
    fib = periodic_fbm(size, size, 12, 32, octaves=4, seed=801)
    speck = periodic_fbm(size, size, 64, 64, octaves=2, seed=811)
    r = 0.64 + (fib - 0.5) * 0.12 + (speck - 0.5) * 0.06 + flute
    g = 0.49 + (fib - 0.5) * 0.10 + (speck - 0.5) * 0.05 + flute * 0.8
    b = 0.32 + (fib - 0.5) * 0.08 + (speck - 0.5) * 0.04 + flute * 0.6
    return np.clip(np.stack([r, g, b], axis=-1), 0.15, 0.88).astype(np.float32)


def gen_shipping_label_texture(size=256):
    img = np.full((size, size, 3), 0.95, dtype=np.float32)
    img[:6, :] = 0.15; img[-6:, :] = 0.15; img[:, :6] = 0.15; img[:, -6:] = 0.15
    img[10:48, 10:-10] = [0.85, 0.22, 0.14]
    img[20:38, 22:92] = 0.96
    img[20:38, 170:234] = [0.98, 0.84, 0.20]
    img[58:62, 12:-12] = 0.2
    for row, x2 in [(76, 178), (94, 212), (112, 148), (132, 195)]:
        img[row:row+8, 20:x2] = 0.18
    img[156:160, 12:-12] = 0.2
    rng = np.random.default_rng(888)
    x = 24
    while x < size - 26:
        bw = int(rng.integers(2, 7))
        if rng.random() > 0.38:
            img[170:234, x:min(x + bw, size - 24)] = 0.08
        x += bw + int(rng.integers(2, 5))
    return img


def gen_locker_screen_texture(size=256):
    img = np.zeros((size, size, 3), dtype=np.float32)
    yy = np.linspace(0, 1, size, dtype=np.float32)[:, None]
    img[:, :, 0] = 0.04 + 0.05 * yy
    img[:, :, 1] = 0.20 + 0.22 * (1.0 - yy)
    img[:, :, 2] = 0.30 + 0.32 * (1.0 - yy)
    img[14:46, 16:-16] = [0.10, 0.85, 0.98]
    img[66:136, 22:120] = [0.14, 0.76, 0.92]
    img[72:130, 28:114] = [0.06, 0.36, 0.50]
    img[92:110, 42:100] = [0.78, 0.99, 1.0]
    img[66:136, 136:234] = [0.96, 0.68, 0.14]
    img[72:130, 142:228] = [0.36, 0.24, 0.06]
    img[92:110, 156:214] = [1.0, 0.93, 0.68]
    img[156:228, 28:100] = 0.94
    rng = np.random.default_rng(912)
    for gy in range(162, 222, 6):
        for gx in range(34, 94, 6):
            if rng.random() > 0.45:
                img[gy:gy+5, gx:gx+5] = 0.08
    for row, w in [(166, 98), (186, 82), (206, 106)]:
        img[row:row+8, 118:118+w] = [0.45, 0.94, 1.0]
    return img


def gen_awning_stripe_texture(size=256):
    xx = np.arange(size)
    stripe = ((xx // (size // 8)) % 2).astype(np.float32)[None, :]
    weave = (periodic_fbm(size, size, 48, 48, octaves=2, seed=941) - 0.5) * 0.055
    c1 = np.array([0.74, 0.23, 0.16], dtype=np.float32)
    c2 = np.array([0.94, 0.89, 0.78], dtype=np.float32)
    rgb = c1[None, None, :] * stripe[:, :, None] + c2[None, None, :] * (1.0 - stripe[:, :, None])
    rgb = rgb + weave[:, :, None]
    return np.clip(rgb, 0.08, 0.97).astype(np.float32)


def gen_vending_header_texture(size=256):
    img = np.zeros((size, size, 3), dtype=np.float32)
    xx = np.linspace(0, 1, size, dtype=np.float32)[None, :]
    yy = np.linspace(0, 1, size, dtype=np.float32)[:, None]
    img[:, :, 0] = 0.08 + 0.14 * xx
    img[:, :, 1] = 0.44 + 0.40 * xx
    img[:, :, 2] = 0.86 + 0.12 * (1.0 - xx)
    wave = np.abs(yy - (0.55 + 0.14 * np.sin(xx * 2.0 * math.pi))) < 0.07
    img[wave] = [0.96, 0.98, 1.0]
    dist = np.sqrt((xx - 0.22) ** 2 + (yy - 0.48) ** 2)
    img[dist < 0.16] = [0.98, 0.36, 0.18]
    img[dist < 0.10] = [1.0, 0.94, 0.72]
    img[95:118, 108:232] = [0.98, 0.99, 1.0]
    img[132:150, 108:206] = [0.98, 0.86, 0.22]
    return np.clip(img, 0.0, 1.0).astype(np.float32)


def gen_tire_tread_texture(size=256):
    yy, xx = np.mgrid[0:size, 0:size]
    u = xx.astype(np.float32) / size
    v = yy.astype(np.float32) / size
    groove_long = ((np.abs(u - 0.33) < 0.04) | (np.abs(u - 0.67) < 0.04)).astype(np.float32)
    sipe = (np.sin((v * 14.0 + np.abs(u - 0.5) * 4.0) * 2.0 * math.pi) > 0.72).astype(np.float32)
    tread_h = 1.0 - np.clip(groove_long + sipe * 0.7, 0.0, 1.0)
    fine = periodic_fbm(size, size, 32, 32, octaves=2, seed=977)
    val = 0.08 + 0.055 * tread_h + (fine - 0.5) * 0.02
    albedo = np.stack([val, val, val * 1.03], axis=-1).astype(np.float32)
    normal = height_to_normal(tread_h * 0.8 + fine * 0.2, strength=3.0)
    return albedo, normal


def gen_soil_texture(size=256):
    macro = periodic_fbm(size, size, 6, 6, octaves=4, seed=661)
    clump = periodic_fbm(size, size, 24, 24, octaves=3, seed=673)
    fine = periodic_fbm(size, size, 64, 64, octaves=2, seed=683)
    h = 0.45 * macro + 0.35 * clump + 0.20 * fine
    r = 0.14 + 0.13 * h
    g = 0.10 + 0.095 * h
    b = 0.07 + 0.065 * h
    return np.clip(np.stack([r, g, b], axis=-1), 0.04, 0.45).astype(np.float32), height_to_normal(h, 2.8)


def gen_cast_stone_texture(size=256, warm=False):
    """Smooth architectural precast concrete/limestone texture (NO grid tile lines!)."""
    rng = np.random.default_rng(691 if not warm else 697)
    macro = periodic_fbm(size, size, 3, 3, octaves=4, seed=691)
    med = periodic_fbm(size, size, 12, 12, octaves=3, seed=693)
    fine = periodic_fbm(size, size, 48, 48, octaves=3, seed=695)
    speck = (rng.random((size, size)).astype(np.float32) - 0.5) * 0.035
    v = 0.72 + (macro - 0.5) * 0.08 + (med - 0.5) * 0.055 + (fine - 0.5) * 0.045 + speck
    if warm:
        rgb = np.stack([v * 1.04, v * 0.99, v * 0.90], axis=-1)
    else:
        rgb = np.stack([v * 0.99, v * 0.99, v * 0.98], axis=-1)
    return np.clip(rgb, 0.25, 0.94).astype(np.float32)


def gen_license_plate_texture(text_style="blue", size=128):
    """Clean miniature urban license plate graphic."""
    img = np.full((size // 2, size, 3), 0.95, dtype=np.float32)
    # Dark outer rim
    img[:4, :] = 0.12; img[-4:, :] = 0.12; img[:, :4] = 0.12; img[:, -4:] = 0.12
    # Accent left band
    band_col = [0.12, 0.34, 0.78] if text_style == "blue" else ([0.88, 0.65, 0.10] if text_style == "van" else [0.16, 0.54, 0.30])
    img[4:-4, 4:20] = band_col
    # Crisp dark character bar shapes
    for idx, x0 in enumerate([26, 40, 56, 74, 88, 102]):
        img[16:48, x0:x0+9] = 0.10
        if idx % 2 == 0:
            img[24:40, x0+3:x0+6] = 0.95
    img[28:34, 66:72] = 0.10
    return img


def build_all_textures():
    """Generate and save all 5 required 512x512 seamless PNG textures."""
    TEX_DIR.mkdir(parents=True, exist_ok=True)
    specs = [
        ("asphalt_albedo.png", generate_asphalt_texture),
        ("sidewalk_albedo.png", generate_sidewalk_texture),
        ("brick_albedo.png", generate_brick_texture),
        ("plaster_albedo.png", generate_plaster_texture),
        ("wood_albedo.png", generate_wood_texture),
    ]
    for fname, fn in specs:
        arr = fn(512)
        out_path = TEX_DIR / fname
        save_rgba_png(arr, out_path, srgb=True)
        print(f"[TEX] Generated {out_path} ({out_path.stat().st_size // 1024} KB)")


# =============================================================================
# 2. BLENDER 5.2 SCENE / MATERIAL / GEOMETRY UTILITIES
# =============================================================================

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def srgb_to_linear(c):
    return ((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92


def hex_rgba(hex_str, alpha=1.0):
    h = hex_str.lstrip("#")
    r, g, b = (int(h[i:i+2], 16) / 255.0 for i in (0, 2, 4))
    return (srgb_to_linear(r), srgb_to_linear(g), srgb_to_linear(b), alpha)


def make_pbr_mat(name, color="#cccccc", metallic=0.0, roughness=0.55,
                 coat=0.0, coat_rough=0.12, alpha=1.0,
                 emission=None, emission_strength=0.0,
                 albedo_img=None, normal_img=None, normal_strength=0.85,
                 emission_img=None, uv_scale=(1.0, 1.0)):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is None:
        mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    rgba = hex_rgba(color, alpha) if isinstance(color, str) else (
        srgb_to_linear(color[0]), srgb_to_linear(color[1]), srgb_to_linear(color[2]), alpha
    )
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Coat Weight"].default_value = coat
    bsdf.inputs["Coat Roughness"].default_value = coat_rough
    if alpha < 0.999:
        bsdf.inputs["Alpha"].default_value = alpha
        if hasattr(mat, "blend_method"):
            mat.blend_method = 'BLEND'
    if emission is not None and emission_strength > 0.0:
        ec = hex_rgba(emission, 1.0) if isinstance(emission, str) else (
            srgb_to_linear(emission[0]), srgb_to_linear(emission[1]), srgb_to_linear(emission[2]), 1.0
        )
        bsdf.inputs["Emission Color"].default_value = ec
        bsdf.inputs["Emission Strength"].default_value = emission_strength

    mapping_node = None
    if uv_scale != (1.0, 1.0) and (albedo_img or normal_img or emission_img):
        tc = nt.nodes.new("ShaderNodeTexCoord")
        mapping_node = nt.nodes.new("ShaderNodeMapping")
        mapping_node.inputs["Scale"].default_value = (uv_scale[0], uv_scale[1], 1.0)
        nt.links.new(tc.outputs["UV"], mapping_node.inputs["Vector"])

    if albedo_img is not None:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = albedo_img
        if mapping_node:
            nt.links.new(mapping_node.outputs["Vector"], tex.inputs["Vector"])
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    if emission_img is not None:
        etex = nt.nodes.new("ShaderNodeTexImage")
        etex.image = emission_img
        if mapping_node:
            nt.links.new(mapping_node.outputs["Vector"], etex.inputs["Vector"])
        nt.links.new(etex.outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = emission_strength if emission_strength > 0 else 1.4

    if normal_img is not None:
        ntex = nt.nodes.new("ShaderNodeTexImage")
        ntex.image = normal_img
        if mapping_node:
            nt.links.new(mapping_node.outputs["Vector"], ntex.inputs["Vector"])
        nmap = nt.nodes.new("ShaderNodeNormalMap")
        nmap.inputs["Strength"].default_value = normal_strength
        nt.links.new(ntex.outputs["Color"], nmap.inputs["Color"])
        nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

    return mat


def ensure_box_uvs(mesh, scale=1.0):
    """Assign clean cubic/triplanar UVs to any mesh lacking explicit UVs."""
    bm = bmesh.new()
    bm.from_mesh(mesh)
    uv_layer = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * scale, co.y * scale
            elif ax >= ay:
                u, v = co.y * scale, co.z * scale
            else:
                u, v = co.x * scale, co.z * scale
            loop[uv_layer].uv = (u, v)
    bm.to_mesh(mesh)
    bm.free()


def link_mesh_obj(name, mesh, mat, loc=(0, 0, 0), rot=(0, 0, 0), smooth=True):
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    if mat is not None:
        if len(obj.data.materials) == 0:
            obj.data.materials.append(mat)
        else:
            obj.data.materials[0] = mat
    if smooth:
        for p in mesh.polygons:
            p.use_smooth = True
    return obj


def make_bevel_box(name, center, size, mat, bevel=0.015, segments=2, rot=(0, 0, 0), uv_scale=1.0):
    """Create a beveled smooth-shaded box with clean normals & cubic UVs."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if bevel > 0.0:
        b = min(bevel, min(size) * 0.42)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=b, offset_type='OFFSET',
                        segments=segments, profile=0.5, affect='EDGES', clamp_overlap=True)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    ensure_box_uvs(mesh, scale=uv_scale)
    obj = link_mesh_obj(name, mesh, mat, loc=center, rot=rot, smooth=True)
    if bevel <= 0.0:
        for p in mesh.polygons:
            p.use_smooth = False
    return obj


def make_cylinder(name, p0, p1, r1, mat, r2=None, segs=24, bevel_caps=0.0, uv_scale=1.0):
    """Create a smooth cylinder/cone between p0 and p1 with optional chamfered caps."""
    v0, v1 = Vector(p0), Vector(p1)
    delta = v1 - v0
    length = delta.length
    if length < 1e-6:
        length = 1e-4
    r_top = r1 if r2 is None else r2
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs,
                          radius1=r1, radius2=r_top, depth=length)
    if bevel_caps > 0.0:
        cap_edges = [e for e in bm.edges if len(e.link_faces) == 2 and
                     abs(e.link_faces[0].normal.dot(e.link_faces[1].normal)) < 0.4]
        if cap_edges:
            b = min(bevel_caps, min(r1, r_top, length * 0.45) * 0.45)
            bmesh.ops.bevel(bm, geom=cap_edges, offset=b, offset_type='OFFSET',
                            segments=2, profile=0.5, affect='EDGES', clamp_overlap=True)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    ensure_box_uvs(mesh, scale=uv_scale)
    mid = (v0 + v1) * 0.5
    rot = delta.to_track_quat('Z', 'Y').to_euler()
    obj = link_mesh_obj(name, mesh, mat, loc=mid, rot=rot, smooth=True)
    if bevel_caps <= 0.0:
        # Split sharp cap edges so flat caps stay crisp while curved sides stay silky smooth
        mod = obj.modifiers.new("EdgeSplit", 'EDGE_SPLIT')
        mod.split_angle = math.radians(48.0)
    return obj


def make_lathe(name, profile_rz, mat, segs=28, center=(0, 0, 0), rot=(0, 0, 0),
               cap_bottom=True, cap_top=True, split_angle_deg=50.0, uv_scale=1.0):
    """Revolve a 2D (radius, z) profile around local Z to create crisp curved props/wheels/hydrants."""
    bm = bmesh.new()
    rings = []
    for r, z in profile_rz:
        ring = []
        for i in range(segs):
            th = (i / segs) * 2.0 * math.pi
            ring.append(bm.verts.new((r * math.cos(th), r * math.sin(th), z)))
        rings.append(ring)
    for k in range(len(rings) - 1):
        r0, r1 = rings[k], rings[k + 1]
        for i in range(segs):
            ni = (i + 1) % segs
            bm.faces.new((r0[i], r0[ni], r1[ni], r1[i]))
    if cap_bottom and profile_rz[0][0] > 1e-4:
        bm.faces.new(list(reversed(rings[0])))
    if cap_top and profile_rz[-1][0] > 1e-4:
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_layer = bm.loops.layers.uv.verify()
    # Cylindrical UVs
    total_z = max(abs(profile_rz[-1][1] - profile_rz[0][1]), 0.05)
    z0 = profile_rz[0][1]
    for f in bm.faces:
        for loop in f.loops:
            co = loop.vert.co
            u = (math.atan2(co.y, co.x) / (2.0 * math.pi) + 0.5) * uv_scale
            v = ((co.z - z0) / total_z) * uv_scale
            loop[uv_layer].uv = (u, v)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = link_mesh_obj(name, mesh, mat, loc=center, rot=rot, smooth=True)
    if split_angle_deg is not None:
        mod = obj.modifiers.new("EdgeSplit", 'EDGE_SPLIT')
        mod.split_angle = math.radians(split_angle_deg)
    return obj


def make_tube_along_points(name, pts_radii, mat, segs=14, cap_ends=True,
                           flute_amp=0.0, flute_freq=5, uv_v_scale=1.0, uv_u_scale=1.0):
    """Sweep a smooth tapered circular/fluted tube along a list of (Vector, radius) samples."""
    bm = bmesh.new()
    rings = []
    arc_len = 0.0
    v_coords = []
    prev_up = None

    for idx, (pt, rad) in enumerate(pts_radii):
        p = Vector(pt)
        if idx > 0:
            arc_len += (p - Vector(pts_radii[idx - 1][0])).length
        v_coords.append(arc_len)
        if idx == 0:
            tang = (Vector(pts_radii[1][0]) - p).normalized()
        elif idx == len(pts_radii) - 1:
            tang = (p - Vector(pts_radii[idx - 1][0])).normalized()
        else:
            tang = (Vector(pts_radii[idx + 1][0]) - Vector(pts_radii[idx - 1][0])).normalized()
        if tang.length < 1e-6:
            tang = Vector((0, 0, 1))
        if prev_up is None:
            ref = Vector((1, 0, 0)) if abs(tang.x) < 0.85 else Vector((0, 1, 0))
            side = tang.cross(ref).normalized()
            up = side.cross(tang).normalized()
        else:
            # Parallel transport frame to prevent twisting
            side = tang.cross(prev_up)
            if side.length < 1e-5:
                side = tang.cross(Vector((1, 0, 0))).normalized()
            else:
                side.normalize()
            up = side.cross(tang).normalized()
        prev_up = up

        ring = []
        for s in range(segs):
            th = (s / segs) * 2.0 * math.pi
            r_mod = rad
            if flute_amp > 0.0:
                r_mod *= 1.0 + flute_amp * math.sin(th * flute_freq + arc_len * 2.2)
            vpos = p + (side * math.cos(th) + up * math.sin(th)) * r_mod
            ring.append(bm.verts.new(vpos))
        rings.append(ring)

    uv_layer = bm.loops.layers.uv.verify()
    for k in range(len(rings) - 1):
        r0, r1 = rings[k], rings[k + 1]
        v0, v1 = v_coords[k] * uv_v_scale, v_coords[k + 1] * uv_v_scale
        for s in range(segs):
            ns = (s + 1) % segs
            u0 = (s / segs) * uv_u_scale
            u1 = ((s + 1) / segs) * uv_u_scale
            f = bm.faces.new((r0[s], r0[ns], r1[ns], r1[s]))
            uvs = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
            for loop, uv in zip(f.loops, uvs):
                loop[uv_layer].uv = uv

    if cap_ends:
        f0 = bm.faces.new(list(reversed(rings[0])))
        f1 = bm.faces.new(rings[-1])
        for f in (f0, f1):
            for loop in f.loops:
                loop[uv_layer].uv = (0.5, 0.5)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    return link_mesh_obj(name, mesh, mat, smooth=True)


def eval_cubic_bezier(p0, p1, p2, p3, steps=10):
    pts = []
    for i in range(steps + 1):
        t = i / steps
        mt = 1.0 - t
        p = (mt**3) * p0 + 3 * (mt**2) * t * p1 + 3 * mt * (t**2) * p2 + (t**3) * p3
        pts.append((t, p))
    return pts


def finalize_root_asset(name, parts, snap_z_zero=False):
    """Apply modifiers on all sub-parts, join into one named root mesh with origin at (0,0,0)."""
    bpy.ops.object.select_all(action='DESELECT')
    valid_parts = []
    for obj in parts:
        if obj is None or obj.name not in bpy.data.objects:
            continue
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        # Apply modifiers cleanly
        for mod in list(obj.modifiers):
            try:
                bpy.ops.object.modifier_apply(modifier=mod.name)
            except Exception as exc:
                print(f"[WARN] modifier apply {mod.name} on {obj.name}: {exc}")
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        obj.select_set(False)
        valid_parts.append(obj)

    bpy.ops.object.select_all(action='DESELECT')
    for obj in valid_parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = valid_parts[0]
    if len(valid_parts) > 1:
        bpy.ops.object.join()
    root_obj = bpy.context.active_object
    root_obj.name = name
    root_obj.data.name = f"{name}_Mesh"

    # Optionally snap lowest vertex to Z = 0.0
    if snap_z_zero:
        min_z = min(v.co.z for v in root_obj.data.vertices)
        if abs(min_z) > 1e-5:
            for v in root_obj.data.vertices:
                v.co.z -= min_z
            root_obj.data.update()

    root_obj.location = (0.0, 0.0, 0.0)
    root_obj.rotation_euler = (0.0, 0.0, 0.0)
    root_obj.scale = (1.0, 1.0, 1.0)
    bpy.ops.object.select_all(action='DESELECT')
    return root_obj


def report_asset_bounds(obj, facing_note=""):
    xs = [v.co.x for v in obj.data.vertices]
    ys = [v.co.y for v in obj.data.vertices]
    zs = [v.co.z for v in obj.data.vertices]
    bx = (min(xs), max(xs))
    by = (min(ys), max(ys))
    bz = (min(zs), max(zs))
    # Godot (gx, gy, gz) = (bx, bz, -by)
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    print(
        f"[ASSET] {obj.name:20s} | tris={tris:6d} | "
        f"Godot size (W={bx[1]-bx[0]:.2f}m, H={bz[1]-bz[0]:.2f}m, D={by[1]-by[0]:.2f}m) | "
        f"Godot X[{bx[0]:+.2f},{bx[1]:+.2f}] Y[{bz[0]:+.2f},{bz[1]:+.2f}] Z[{-by[1]:+.2f},{-by[0]:+.2f}]"
        + (f" | {facing_note}" if facing_note else "")
    )


def export_glb(filepath, objs):
    filepath.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(
        filepath=str(filepath),
        export_format='GLB',
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials='EXPORT',
        export_image_format='AUTO',
        export_image_quality=85,
    )
    mb = filepath.stat().st_size / (1024 * 1024)
    print(f"[EXPORT] {filepath} ({mb:.2f} MB)")


def render_preview_sheet(objs, out_png, cam_dist_mult=2.2, elev_deg=20.0):
    """Render a quick crisp lit EEVEE preview of only the specified assets spread cleanly in a row."""
    out_png.parent.mkdir(parents=True, exist_ok=True)
    # Temporarily hide unrelated scene objects so they don't overlap at origin
    show_set = set(objs)
    hidden_others = []
    for o in bpy.context.scene.objects:
        if o not in show_set and not o.hide_render:
            o.hide_render = True
            hidden_others.append(o)

    saved_locs = [o.location.copy() for o in objs]
    widths = [max(o.dimensions.x, o.dimensions.y, 1.0) for o in objs]
    gap = 1.4
    total_w = sum(widths) + gap * max(0, len(objs) - 1)
    cursor_x = -total_w * 0.5
    max_h = max((o.dimensions.z for o in objs), default=2.0)
    for o, w in zip(objs, widths):
        o.location.x = cursor_x + w * 0.5
        cursor_x += w + gap

    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in [
        e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items
    ] else 'BLENDER_EEVEE_NEXT'
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.film_transparent = False
    world = bpy.data.worlds.new("PrevWorld")
    scene.world = world
    if world.node_tree:
        bg = world.node_tree.nodes.get("Background")
        if bg:
            bg.inputs[0].default_value = (0.38, 0.54, 0.78, 1.0)
            bg.inputs[1].default_value = 0.85

    gp = make_bevel_box("_prev_ground", (0, 0, -0.05), (total_w + 24, 34, 0.1),
                        make_pbr_mat("_prev_gmat", "#70757c", roughness=0.88), bevel=0)

    sun_d = bpy.data.lights.new("PrevSun", type='SUN')
    sun_d.energy = 3.2
    sun_o = bpy.data.objects.new("PrevSun", sun_d)
    bpy.context.collection.objects.link(sun_o)
    sun_o.rotation_euler = (math.radians(52), math.radians(15), math.radians(-32))

    cam_d = bpy.data.cameras.new("PrevCam")
    cam_d.lens = 42.0
    cam_o = bpy.data.objects.new("PrevCam", cam_d)
    bpy.context.collection.objects.link(cam_o)
    scene.camera = cam_o

    span = max(total_w, max_h * 1.5, 3.0)
    dist = span * 1.05 * cam_dist_mult / 2.2
    elev = math.radians(elev_deg)
    az = math.radians(-20.0)
    target = Vector((0.0, 0.0, max_h * 0.44))
    cam_o.location = target + Vector((
        dist * math.cos(elev) * math.sin(az),
        -dist * math.cos(elev) * math.cos(az),
        dist * math.sin(elev),
    ))
    direction = target - cam_o.location
    cam_o.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()

    scene.render.filepath = str(out_png)
    bpy.ops.render.render(write_still=True)
    print(f"[PREVIEW] Rendered {out_png}")

    for tmp in (gp, sun_o, cam_o):
        bpy.data.objects.remove(tmp, do_unlink=True)
    for o, loc in zip(objs, saved_locs):
        o.location = loc
    for o in hidden_others:
        o.hide_render = False


# =============================================================================
# 3. TREES & FOLIAGE GLB (TreeUrbanOak, TreeUrbanAutumn, StreetPlanterBush)
# =============================================================================

def make_sculpted_foliage_cluster(name, center, rx, ry, rz, mat, seed=1, lobes=4, add_tufts=True):
    """Build a lush multi-lobe organically ruffled sculpted leaf cluster with feathering leaf tufts."""
    rng = random.Random(seed)
    bm = bmesh.new()
    for lb in range(lobes):
        bm_sub = bmesh.new()
        bmesh.ops.create_icosphere(bm_sub, subdivisions=2, radius=1.0)
        if lb == 0:
            off = Vector((0.0, 0.0, 0.0))
            sc = Vector((rx * 0.94, ry * 0.94, rz * 0.96))
        else:
            ang = (lb / max(lobes - 1, 1)) * 2.0 * math.pi + rng.uniform(-0.55, 0.55)
            dist_xy = rng.uniform(0.36, 0.62)
            off = Vector((math.cos(ang) * rx * dist_xy,
                          math.sin(ang) * ry * dist_xy,
                          rng.uniform(-0.26, 0.30) * rz))
            f = rng.uniform(0.56, 0.80)
            sc = Vector((rx * f, ry * f, rz * f * rng.uniform(0.80, 1.08)))
        p1 = rng.uniform(0, 6.28)
        p2 = rng.uniform(0, 6.28)
        p3 = rng.uniform(0, 6.28)
        for v in bm_sub.verts:
            d = v.co.normalized()
            n1 = math.sin(d.x * 4.7 + p1) * math.cos(d.y * 5.1 + p2) * math.sin(d.z * 4.2 + p3)
            n2 = math.sin(d.x * 10.5 + d.y * 8.4 + p2) * math.cos(d.z * 9.6 + p1)
            ruffle = 1.0 + 0.21 * n1 + 0.12 * n2
            z_mod = 0.76 if d.z < 0.0 else 1.08
            v.co = Vector((
                d.x * sc.x * ruffle + off.x,
                d.y * sc.y * ruffle + off.y,
                d.z * sc.z * ruffle * z_mod + off.z,
            ))
        vmap = {v.index: bm.verts.new(v.co + Vector(center)) for v in bm_sub.verts}
        for f in bm_sub.faces:
            bm.faces.new([vmap[v.index] for v in f.verts])
        bm_sub.free()

    # Add small crisp protruding outer leaf-sprig diamond/teardrop tufts to break up silhouette
    if add_tufts:
        n_tufts = 7 if rx > 0.45 else 4
        for ti in range(n_tufts):
            ang = (ti / n_tufts) * 2.0 * math.pi + rng.uniform(-0.35, 0.35)
            el = rng.uniform(-0.25, 0.65)
            dvec = Vector((math.cos(ang) * math.cos(el), math.sin(ang) * math.cos(el), math.sin(el)))
            tpos = Vector(center) + Vector((dvec.x * rx * 0.92, dvec.y * ry * 0.92, dvec.z * rz * 0.85))
            tsize = max(0.11, min(rx, ry) * rng.uniform(0.24, 0.36))
            bm_t = bmesh.new()
            bmesh.ops.create_icosphere(bm_t, subdivisions=1, radius=1.0)
            rot_m = dvec.to_track_quat('X', 'Z').to_matrix()
            for v in bm_t.verts:
                # Flatten into crisp angled leaf-sprig cluster
                p_loc = Vector((v.co.x * tsize * 1.15, v.co.y * tsize * 0.82, v.co.z * tsize * 0.44))
                v.co = rot_m @ p_loc + tpos
            vmap = {v.index: bm.verts.new(v.co) for v in bm_t.verts}
            for f in bm_t.faces:
                bm.faces.new([vmap[v.index] for v in f.verts])
            bm_t.free()

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    ensure_box_uvs(mesh, scale=1.20)
    return link_mesh_obj(name, mesh, mat, smooth=True)


def make_street_planter(prefix, w, d, h, brick_mat, stone_mat, soil_mat, iron_mat,
                        octagonal=False, add_grate=True):
    """Detailed raised urban tree planter with chamfered stone coping, corner pilasters & soil."""
    parts = []
    # Main body
    if octagonal:
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=8,
                              radius1=w * 0.54, radius2=w * 0.56, depth=h - 0.08)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.015, segments=2,
                        affect='EDGES', clamp_overlap=True)
        m = bpy.data.meshes.new(f"{prefix}_PlanterBody")
        bm.to_mesh(m); bm.free(); ensure_box_uvs(m, 0.9)
        parts.append(link_mesh_obj(f"{prefix}_PlanterBody", m, stone_mat,
                                   loc=(0, 0, (h - 0.08) * 0.5), rot=(0, 0, math.pi / 8)))
        # Top coping ring (8 segments)
        r_mid = w * 0.53
        for i in range(8):
            a0 = (i + 0.5) * math.pi / 4.0
            cx = math.cos(a0) * r_mid
            cy = math.sin(a0) * r_mid
            seg_len = 2.0 * r_mid * math.tan(math.pi / 8.0) + 0.06
            parts.append(make_bevel_box(
                f"{prefix}_Coping_{i}", (cx, cy, h - 0.045), (0.14, seg_len, 0.095),
                stone_mat, bevel=0.016, rot=(0, 0, a0), uv_scale=1.0
            ))
    else:
        # Base concrete plinth
        parts.append(make_bevel_box(f"{prefix}_Plinth", (0, 0, 0.055),
                                    (w + 0.06, d + 0.06, 0.11), stone_mat, bevel=0.012, uv_scale=0.8))
        # Brick planter walls (4 walls around recessed interior soil)
        wall_t = 0.14
        wall_h = h - 0.14
        zc = 0.10 + wall_h * 0.5
        parts.append(make_bevel_box(f"{prefix}_WallN", (0, (d - wall_t) * 0.5, zc),
                                    (w, wall_t, wall_h), brick_mat, bevel=0.008, uv_scale=1.1))
        parts.append(make_bevel_box(f"{prefix}_WallS", (0, -(d - wall_t) * 0.5, zc),
                                    (w, wall_t, wall_h), brick_mat, bevel=0.008, uv_scale=1.1))
        parts.append(make_bevel_box(f"{prefix}_WallE", ((w - wall_t) * 0.5, 0, zc),
                                    (wall_t, d - wall_t * 1.8, wall_h), brick_mat, bevel=0.008, uv_scale=1.1))
        parts.append(make_bevel_box(f"{prefix}_WallW", (-(w - wall_t) * 0.5, 0, zc),
                                    (wall_t, d - wall_t * 1.8, wall_h), brick_mat, bevel=0.008, uv_scale=1.1))
        # 4 Stone corner pilasters
        for sx in (-1, 1):
            for sy in (-1, 1):
                parts.append(make_bevel_box(
                    f"{prefix}_Pil_{sx}_{sy}", (sx * (w * 0.5 - 0.04), sy * (d * 0.5 - 0.04), h * 0.48),
                    (0.14, 0.14, h * 0.88), stone_mat, bevel=0.014, uv_scale=0.9
                ))
        # Stepped overhanging stone coping rim (4 sides)
        cw = 0.18
        cz = h - 0.045
        parts.append(make_bevel_box(f"{prefix}_CapN", (0, (d - cw) * 0.5 + 0.03, cz),
                                    (w + 0.08, cw, 0.09), stone_mat, bevel=0.018, uv_scale=0.8))
        parts.append(make_bevel_box(f"{prefix}_CapS", (0, -(d - cw) * 0.5 - 0.03, cz),
                                    (w + 0.08, cw, 0.09), stone_mat, bevel=0.018, uv_scale=0.8))
        parts.append(make_bevel_box(f"{prefix}_CapE", ((w - cw) * 0.5 + 0.03, 0, cz),
                                    (cw, d - cw + 0.04, 0.09), stone_mat, bevel=0.018, uv_scale=0.8))
        parts.append(make_bevel_box(f"{prefix}_CapW", (-(w - cw) * 0.5 - 0.03, 0, cz),
                                    (cw, d - cw + 0.04, 0.09), stone_mat, bevel=0.018, uv_scale=0.8))

    # Sculpted dark soil bed inside planter
    bm_soil = bmesh.new()
    bmesh.ops.create_icosphere(bm_soil, subdivisions=3, radius=1.0)
    inner_rx = (w - 0.24) * 0.52
    inner_ry = (d - 0.24) * 0.52
    for v in bm_soil.verts:
        # Flatten into soil mound
        nx, ny, nz = v.co.x, v.co.y, v.co.z
        bump = 0.025 * math.sin(nx * 9.0) * math.cos(ny * 8.0)
        z_soil = (h - 0.11) + (0.075 * max(0.0, nz) + bump) if nz >= 0 else (h - 0.15)
        v.co = Vector((nx * inner_rx, ny * inner_ry, z_soil))
    m_soil = bpy.data.meshes.new(f"{prefix}_Soil")
    bm_soil.to_mesh(m_soil); bm_soil.free(); ensure_box_uvs(m_soil, 1.5)
    parts.append(link_mesh_obj(f"{prefix}_Soil", m_soil, soil_mat, smooth=True))

    # Decorative cast-iron tree guard ring / grate bars around trunk
    if add_grate:
        ring_r = min(w, d) * 0.34
        for i in range(12):
            ang = (i / 12.0) * 2.0 * math.pi
            p0 = (math.cos(ang) * 0.26, math.sin(ang) * 0.26, h - 0.055)
            p1 = (math.cos(ang) * ring_r, math.sin(ang) * ring_r, h - 0.055)
            parts.append(make_cylinder(f"{prefix}_GrateSpoke_{i}", p0, p1, 0.012, iron_mat, segs=8))
        # Outer iron ring
        ring_pts = [(Vector((math.cos(i/20*2*math.pi)*ring_r, math.sin(i/20*2*math.pi)*ring_r, h - 0.055)), 0.015)
                    for i in range(21)]
        parts.append(make_tube_along_points(f"{prefix}_GrateRing", ring_pts, iron_mat, segs=8, cap_ends=False))
    return parts


def build_trees_foliage_glb(preview_dir=None):
    clear_scene()
    random.seed(42)

    # Create packed textures for trees
    bark_alb, bark_nrm = gen_bark_textures(256)
    img_bark_a = make_packed_image("tex_bark_albedo", bark_alb, srgb=True)
    img_bark_n = make_packed_image("tex_bark_normal", bark_nrm, srgb=False)

    soil_alb, soil_nrm = gen_soil_texture(256)
    img_soil_a = make_packed_image("tex_soil_albedo", soil_alb, srgb=True)
    img_soil_n = make_packed_image("tex_soil_normal", soil_nrm, srgb=False)

    leaf_g_a, leaf_g_n = gen_foliage_texture("green", 256)
    leaf_dg_a, leaf_dg_n = gen_foliage_texture("dark_green", 256)
    leaf_ag_a, leaf_ag_n = gen_foliage_texture("autumn_gold", 256)
    leaf_aa_a, leaf_aa_n = gen_foliage_texture("autumn_amber", 256)

    img_lg_a = make_packed_image("tex_leaf_green_a", leaf_g_a, True)
    img_lg_n = make_packed_image("tex_leaf_green_n", leaf_g_n, False)
    img_ldg_a = make_packed_image("tex_leaf_dgreen_a", leaf_dg_a, True)
    img_ldg_n = make_packed_image("tex_leaf_dgreen_n", leaf_dg_n, False)
    img_lag_a = make_packed_image("tex_leaf_agold_a", leaf_ag_a, True)
    img_lag_n = make_packed_image("tex_leaf_agold_n", leaf_ag_n, False)
    img_laa_a = make_packed_image("tex_leaf_aamber_a", leaf_aa_a, True)
    img_laa_n = make_packed_image("tex_leaf_aamber_n", leaf_aa_n, False)

    brick_img = make_packed_image("tex_planter_brick", generate_brick_texture(256), True)
    stone_img = make_packed_image("tex_planter_stone", gen_cast_stone_texture(256, warm=False), True)
    stone_warm_img = make_packed_image("tex_planter_stone_warm", gen_cast_stone_texture(256, warm=True), True)

    # Materials
    m_bark = make_pbr_mat("Mat_TreeBark", "#5a4635", roughness=0.90,
                          albedo_img=img_bark_a, normal_img=img_bark_n, normal_strength=1.1)
    m_soil = make_pbr_mat("Mat_PlanterSoil", "#3b2c20", roughness=0.95,
                          albedo_img=img_soil_a, normal_img=img_soil_n, normal_strength=0.9)
    m_brick = make_pbr_mat("Mat_PlanterBrick", "#9b503b", roughness=0.84, albedo_img=brick_img)
    m_stone = make_pbr_mat("Mat_PlanterStone", "#b4afa6", roughness=0.80, albedo_img=stone_img)
    m_stone_warm = make_pbr_mat("Mat_LimestonePlanter", "#cfc5b4", roughness=0.78, albedo_img=stone_warm_img)
    m_iron = make_pbr_mat("Mat_CastIronDark", "#282c30", metallic=0.82, roughness=0.42)

    # Oak foliage variations (sunlit crown, lush mid, shaded lower)
    m_oak_sun = make_pbr_mat("Mat_OakLeafSun", "#5b9a34", roughness=0.68,
                             albedo_img=img_lg_a, normal_img=img_lg_n, normal_strength=0.75)
    m_oak_mid = make_pbr_mat("Mat_OakLeafMid", "#3f7a26", roughness=0.72,
                             albedo_img=img_lg_a, normal_img=img_lg_n, normal_strength=0.8)
    m_oak_deep = make_pbr_mat("Mat_OakLeafDeep", "#29581b", roughness=0.78,
                              albedo_img=img_ldg_a, normal_img=img_ldg_n, normal_strength=0.8)

    # Autumn foliage variations (golden sunlit, warm amber, olive-bronze)
    m_aut_gold = make_pbr_mat("Mat_AutumnGold", "#e0a229", roughness=0.66,
                              albedo_img=img_lag_a, normal_img=img_lag_n, normal_strength=0.75)
    m_aut_amber = make_pbr_mat("Mat_AutumnAmber", "#c66323", roughness=0.70,
                               albedo_img=img_laa_a, normal_img=img_laa_n, normal_strength=0.8)
    m_aut_olive = make_pbr_mat("Mat_AutumnOlive", "#8c892c", roughness=0.74,
                               albedo_img=img_lag_a, normal_img=img_lag_n, normal_strength=0.7)

    # Bush & flower materials
    m_bush_bright = make_pbr_mat("Mat_BushBright", "#4c8e2e", roughness=0.70,
                                 albedo_img=img_lg_a, normal_img=img_lg_n, normal_strength=0.85)
    m_bush_dark = make_pbr_mat("Mat_BushDark", "#2d6020", roughness=0.76,
                               albedo_img=img_ldg_a, normal_img=img_ldg_n, normal_strength=0.85)
    m_flower_gold = make_pbr_mat("Mat_FlowerMarigold", "#f4b427", roughness=0.52)
    m_flower_coral = make_pbr_mat("Mat_FlowerCoral", "#e85c48", roughness=0.52)
    m_flower_cream = make_pbr_mat("Mat_FlowerCream", "#f6ebd4", roughness=0.55)

    # -------------------------------------------------------------------------
    # A. TreeUrbanOak (~5.8m tall, organic curved trunk, 5 main limbs + 10 twigs,
    #    22 overlapping sculpted leaf clusters, brick/stone street planter)
    # -------------------------------------------------------------------------
    oak_parts = []
    oak_parts.extend(make_street_planter("Oak", 1.54, 1.54, 0.44, m_brick, m_stone, m_soil, m_iron,
                                         octagonal=False, add_grate=True))

    # Tapered gently curving trunk with flared buttress root collar
    trunk_curve = eval_cubic_bezier(
        Vector((0.0, 0.0, 0.26)),
        Vector((0.08, -0.05, 1.05)),
        Vector((-0.09, 0.07, 1.85)),
        Vector((0.02, 0.02, 2.55)),
        steps=11,
    )
    trunk_pts = []
    for t, p in trunk_curve:
        # Root flare near soil
        flare = 0.09 * max(0.0, 1.0 - t * 4.5) ** 2
        rad = 0.21 * (1.0 - 0.34 * t) + flare
        trunk_pts.append((p, rad))
    oak_parts.append(make_tube_along_points("Oak_Trunk", trunk_pts, m_bark, segs=16,
                                            flute_amp=0.07, flute_freq=5, uv_v_scale=0.8, uv_u_scale=2.0))

    # 5 primary organic branches splitting smoothly from crown fork + 10 secondary sub-branches
    crown_fork = Vector((0.02, 0.02, 2.38))
    oak_branch_specs = [
        # (azimuth_deg, reach_r, end_z, mid_lift, r0, r1)
        (15,  1.52, 4.35, 0.55, 0.135, 0.042),
        (88,  1.65, 4.55, 0.62, 0.140, 0.045),
        (160, 1.48, 4.25, 0.52, 0.130, 0.040),
        (232, 1.62, 4.48, 0.58, 0.138, 0.044),
        (308, 1.44, 4.30, 0.50, 0.128, 0.038),
    ]
    # Plus central leader branch rising into the top dome
    leader_curve = eval_cubic_bezier(
        Vector((0.02, 0.02, 2.42)),
        Vector((-0.08, 0.10, 3.30)),
        Vector((0.10, -0.08, 4.15)),
        Vector((0.02, 0.04, 4.92)),
        steps=8,
    )
    oak_parts.append(make_tube_along_points(
        "Oak_Leader", [(p, 0.13 * (1.0 - 0.72 * t)) for t, p in leader_curve],
        m_bark, segs=12, flute_amp=0.04, uv_v_scale=0.9, uv_u_scale=1.5
    ))

    cluster_centers = []
    for bi, (az_deg, reach, end_z, lift, r0, r1) in enumerate(oak_branch_specs):
        az = math.radians(az_deg)
        dir_xy = Vector((math.cos(az), math.sin(az), 0.0))
        perp_xy = Vector((-math.sin(az), math.cos(az), 0.0))
        p0 = crown_fork + Vector((0, 0, -0.08 + 0.06 * (bi % 3)))
        p1 = p0 + dir_xy * (reach * 0.34) + Vector((0, 0, lift + 0.35)) + perp_xy * 0.12
        p2 = p0 + dir_xy * (reach * 0.76) + Vector((0, 0, (end_z - p0.z) * 0.78)) - perp_xy * 0.10
        p3 = Vector((dir_xy.x * reach, dir_xy.y * reach, end_z))
        b_pts = [(p, r0 * (1.0 - t) + r1 * t) for t, p in eval_cubic_bezier(p0, p1, p2, p3, steps=8)]
        oak_parts.append(make_tube_along_points(f"Oak_Branch_{bi}", b_pts, m_bark, segs=10,
                                                flute_amp=0.03, uv_v_scale=1.0))
        # Record primary cluster anchor at tip + mid-outer
        cluster_centers.append((p3 + Vector((0, 0, 0.12)), 0.86, 0.82, 0.62, m_oak_mid))
        cluster_centers.append((p2 + dir_xy * 0.18 + Vector((0, 0, -0.05)), 0.74, 0.70, 0.54, m_oak_deep))

        # 2 secondary sub-branches forking left/right from each primary branch
        for side_s in (-1, 1):
            sub_start = b_pts[4][0]
            sub_az = az + side_s * math.radians(36.0)
            sub_dir = Vector((math.cos(sub_az), math.sin(sub_az), 0.0))
            sub_end = sub_start + sub_dir * 0.88 + Vector((0, 0, 0.55 + 0.18 * (side_s > 0)))
            sub_mid = (sub_start + sub_end) * 0.5 + Vector((0, 0, 0.22))
            s_pts = [(p, 0.062 * (1.0 - 0.65 * t))
                     for t, p in eval_cubic_bezier(sub_start, sub_mid, sub_mid + sub_dir * 0.18, sub_end, steps=5)]
            oak_parts.append(make_tube_along_points(f"Oak_Twig_{bi}_{side_s}", s_pts, m_bark, segs=7))
            mat_pick = m_oak_sun if sub_end.z > 4.45 else m_oak_mid
            cluster_centers.append((sub_end + Vector((0, 0, 0.10)), 0.68, 0.64, 0.50, mat_pick))

    # Upper crown dome clusters (sunlit crest reaching ~5.80m!)
    oak_crown_extra = [
        (Vector((0.02, 0.04, 5.18)),  0.96, 0.92, 0.66, m_oak_sun),
        (Vector((0.58, 0.42, 4.92)),  0.76, 0.72, 0.54, m_oak_sun),
        (Vector((-0.62, 0.36, 4.96)), 0.78, 0.74, 0.56, m_oak_sun),
        (Vector((0.32, -0.64, 4.88)), 0.74, 0.70, 0.54, m_oak_sun),
        (Vector((-0.44, -0.58, 4.84)), 0.76, 0.72, 0.54, m_oak_mid),
        (Vector((0.0, 0.0, 4.18)),    0.88, 0.88, 0.62, m_oak_deep),
    ]
    cluster_centers.extend(oak_crown_extra)  # 26 rich overlapping sculpted clusters!

    for ci, (cpos, rx, ry, rz, cmat) in enumerate(cluster_centers):
        oak_parts.append(make_sculpted_foliage_cluster(
            f"Oak_LeafCluster_{ci}", cpos, rx, ry, rz, cmat, seed=1000 + ci * 19, lobes=3
        ))

    tree_oak = finalize_root_asset("TreeUrbanOak", oak_parts, snap_z_zero=True)
    report_asset_bounds(tree_oak, "radial urban oak + square brick/stone planter")

    # -------------------------------------------------------------------------
    # B. TreeUrbanAutumn (~5.2m tall, graceful S-curved maple/ginkgo, warm
    #    golden-amber & olive sculpted clusters, chamfered stone planter)
    # -------------------------------------------------------------------------
    aut_parts = []
    aut_parts.extend(make_street_planter("Aut", 1.40, 1.40, 0.40, m_stone_warm, m_stone_warm, m_soil, m_iron,
                                         octagonal=True, add_grate=False))
    # Scattered fallen autumn leaves on planter soil
    rng_a = random.Random(2025)
    for li in range(20):
        ang = rng_a.uniform(0, 6.28)
        rr = rng_a.uniform(0.18, 0.54)
        lmat = m_aut_gold if li % 2 == 0 else m_aut_amber
        aut_parts.append(make_bevel_box(
            f"Aut_FallenLeaf_{li}",
            (math.cos(ang) * rr, math.sin(ang) * rr, 0.345 + rng_a.uniform(0, 0.015)),
            (0.07, 0.045, 0.008), lmat, bevel=0.003,
            rot=(rng_a.uniform(-0.15, 0.15), rng_a.uniform(-0.15, 0.15), rng_a.uniform(0, 6.28))
        ))

    # Graceful S-curve maple trunk
    aut_trunk_curve = eval_cubic_bezier(
        Vector((0.0, 0.0, 0.25)),
        Vector((-0.11, 0.08, 0.92)),
        Vector((0.12, -0.07, 1.65)),
        Vector((0.0, 0.02, 2.25)),
        steps=10,
    )
    aut_trunk_pts = [(p, 0.165 * (1.0 - 0.32 * t) + 0.06 * max(0, 1.0 - t * 4.5)**2)
                     for t, p in aut_trunk_curve]
    aut_parts.append(make_tube_along_points("Aut_Trunk", aut_trunk_pts, m_bark, segs=14,
                                            flute_amp=0.05, flute_freq=4, uv_v_scale=0.85, uv_u_scale=1.8))

    aut_fork = Vector((0.0, 0.02, 2.12))
    aut_branches = [
        (28,  1.32, 3.85, 0.45, 0.105, 0.032),
        (102, 1.44, 4.05, 0.52, 0.112, 0.034),
        (178, 1.28, 3.78, 0.44, 0.102, 0.030),
        (248, 1.40, 3.98, 0.48, 0.110, 0.033),
        (322, 1.26, 3.82, 0.46, 0.100, 0.030),
    ]
    aut_leader = eval_cubic_bezier(
        Vector((0.0, 0.02, 2.18)),
        Vector((0.09, -0.08, 3.05)),
        Vector((-0.07, 0.06, 3.85)),
        Vector((0.0, 0.0, 4.48)),
        steps=7,
    )
    aut_parts.append(make_tube_along_points(
        "Aut_Leader", [(p, 0.105 * (1.0 - 0.72 * t)) for t, p in aut_leader],
        m_bark, segs=10, flute_amp=0.03
    ))

    aut_clusters = []
    for bi, (az_deg, reach, end_z, lift, r0, r1) in enumerate(aut_branches):
        az = math.radians(az_deg)
        dir_xy = Vector((math.cos(az), math.sin(az), 0.0))
        perp_xy = Vector((-math.sin(az), math.cos(az), 0.0))
        p0 = aut_fork + Vector((0, 0, -0.06 + 0.05 * (bi % 3)))
        p1 = p0 + dir_xy * (reach * 0.36) + Vector((0, 0, lift + 0.30)) + perp_xy * 0.10
        p2 = p0 + dir_xy * (reach * 0.78) + Vector((0, 0, (end_z - p0.z) * 0.80)) - perp_xy * 0.08
        p3 = Vector((dir_xy.x * reach, dir_xy.y * reach, end_z))
        b_pts = [(p, r0 * (1.0 - t) + r1 * t) for t, p in eval_cubic_bezier(p0, p1, p2, p3, steps=7)]
        aut_parts.append(make_tube_along_points(f"Aut_Branch_{bi}", b_pts, m_bark, segs=9))
        m_tip = m_aut_gold if bi % 2 == 0 else m_aut_amber
        aut_clusters.append((p3 + Vector((0, 0, 0.10)), 0.78, 0.74, 0.54, m_tip))
        aut_clusters.append((p2 + Vector((0, 0, -0.04)), 0.66, 0.62, 0.46, m_aut_olive))

        for side_s in (-1, 1):
            sub_start = b_pts[4][0]
            sub_az = az + side_s * math.radians(38.0)
            sub_dir = Vector((math.cos(sub_az), math.sin(sub_az), 0.0))
            sub_end = sub_start + sub_dir * 0.72 + Vector((0, 0, 0.48))
            sub_mid = (sub_start + sub_end) * 0.5 + Vector((0, 0, 0.18))
            s_pts = [(p, 0.048 * (1.0 - 0.65 * t))
                     for t, p in eval_cubic_bezier(sub_start, sub_mid, sub_mid + sub_dir * 0.14, sub_end, steps=5)]
            aut_parts.append(make_tube_along_points(f"Aut_Twig_{bi}_{side_s}", s_pts, m_bark, segs=7))
            aut_clusters.append((sub_end + Vector((0, 0, 0.08)), 0.62, 0.58, 0.44,
                                 m_aut_gold if side_s > 0 else m_aut_amber))

    aut_clusters.extend([
        (Vector((0.0, 0.0, 4.68)),    0.88, 0.84, 0.56, m_aut_gold),
        (Vector((0.50, 0.36, 4.44)),  0.68, 0.64, 0.48, m_aut_gold),
        (Vector((-0.52, 0.32, 4.48)), 0.70, 0.66, 0.48, m_aut_amber),
        (Vector((0.28, -0.52, 4.40)), 0.66, 0.64, 0.46, m_aut_amber),
        (Vector((-0.38, -0.48, 4.38)), 0.66, 0.62, 0.46, m_aut_olive),
    ])

    for ci, (cpos, rx, ry, rz, cmat) in enumerate(aut_clusters):
        aut_parts.append(make_sculpted_foliage_cluster(
            f"Aut_LeafCluster_{ci}", cpos, rx, ry, rz, cmat, seed=2000 + ci * 23, lobes=3
        ))

    tree_aut = finalize_root_asset("TreeUrbanAutumn", aut_parts, snap_z_zero=True)
    report_asset_bounds(tree_aut, "radial urban autumn maple + octagonal limestone planter")

    # -------------------------------------------------------------------------
    # C. StreetPlanterBush (~1.24m wide x 0.66m deep x 0.96m tall)
    #    Chamfered architectural concrete planter box + layered sculpted shrubs + flowers
    # -------------------------------------------------------------------------
    bush_parts = []
    # Concrete base plinth + recessed reveal shadow groove + main concrete body + coping rim
    bush_parts.append(make_bevel_box("Bush_Foot", (0, 0, 0.04), (1.16, 0.56, 0.08), m_stone, bevel=0.012))
    bush_parts.append(make_bevel_box("Bush_Box", (0, 0, 0.25), (1.20, 0.60, 0.36), m_stone_warm, bevel=0.020))
    # Decorative recessed side shadow trim bands
    for sy in (-1, 1):
        bush_parts.append(make_bevel_box(f"Bush_Panel_{sy}", (0, sy * 0.295, 0.25),
                                         (0.96, 0.025, 0.18), m_stone, bevel=0.006))
    # Top coping rim (4 sides around recessed soil)
    bush_parts.append(make_bevel_box("Bush_RimN", (0, 0.275, 0.455), (1.24, 0.09, 0.07), m_stone, bevel=0.015))
    bush_parts.append(make_bevel_box("Bush_RimS", (0, -0.275, 0.455), (1.24, 0.09, 0.07), m_stone, bevel=0.015))
    bush_parts.append(make_bevel_box("Bush_RimE", (0.575, 0, 0.455), (0.09, 0.48, 0.07), m_stone, bevel=0.015))
    bush_parts.append(make_bevel_box("Bush_RimW", (-0.575, 0, 0.455), (0.09, 0.48, 0.07), m_stone, bevel=0.015))
    # Soil bed
    bush_parts.append(make_bevel_box("Bush_Soil", (0, 0, 0.415), (1.06, 0.46, 0.06), m_soil, bevel=0.015))

    # 9 overlapping sculpted boxwood shrub mounds
    shrub_specs = [
        ((-0.36, 0.02, 0.64), 0.28, 0.25, 0.24, m_bush_dark),
        ((0.00, -0.02, 0.69), 0.33, 0.28, 0.27, m_bush_bright),
        ((0.36, 0.01, 0.65),  0.29, 0.25, 0.24, m_bush_dark),
        ((-0.18, 0.10, 0.72), 0.24, 0.22, 0.22, m_bush_bright),
        ((0.20, 0.09, 0.71),  0.24, 0.21, 0.22, m_bush_bright),
        ((-0.44, -0.06, 0.59), 0.20, 0.19, 0.18, m_bush_bright),
        ((0.44, -0.05, 0.60),  0.21, 0.19, 0.18, m_bush_bright),
        ((-0.14, -0.11, 0.66), 0.22, 0.20, 0.20, m_bush_dark),
        ((0.16, -0.10, 0.67),  0.22, 0.20, 0.20, m_bush_dark),
    ]
    for si, (pos, rx, ry, rz, smat) in enumerate(shrub_specs):
        bush_parts.append(make_sculpted_foliage_cluster(
            f"Bush_Shrub_{si}", pos, rx, ry, rz, smat, seed=3000 + si * 31, lobes=3
        ))

    # 26 small sculpted warm blossoms tucked across upper foliage
    rng_f = random.Random(3333)
    flower_mats = [m_flower_gold, m_flower_coral, m_flower_cream]
    for fi in range(26):
        fx = rng_f.uniform(-0.48, 0.48)
        fy = rng_f.uniform(-0.22, 0.22)
        # Crown height follows arch of shrubs
        arch = 1.0 - (fx / 0.62) ** 2 * 0.25 - (fy / 0.32) ** 2 * 0.25
        fz = 0.72 + 0.21 * arch + rng_f.uniform(-0.04, 0.04)
        fmat = flower_mats[fi % 3]
        bm_fl = bmesh.new()
        bmesh.ops.create_icosphere(bm_fl, subdivisions=1, radius=0.032)
        for v in bm_fl.verts:
            v.co.z *= 0.65
        mf = bpy.data.meshes.new(f"Bush_Flower_{fi}")
        bm_fl.to_mesh(mf); bm_fl.free()
        bush_parts.append(link_mesh_obj(f"Bush_Flower_{fi}", mf, fmat, loc=(fx, fy, fz), smooth=True))

    bush = finalize_root_asset("StreetPlanterBush", bush_parts, snap_z_zero=True)
    report_asset_bounds(bush, "long axis along X (width ~1.24m), front/back symmetric along Y/Godot Z")

    objs = [tree_oak, tree_aut, bush]
    export_glb(OUT_DIR / "trees_foliage.glb", objs)
    if preview_dir:
        render_preview_sheet(objs, preview_dir / "preview_trees.png", cam_dist_mult=2.2, elev_deg=18.0)


# =============================================================================
# 4. VEHICLES GLB (CarSedanBlue, CarSedanRed, VanDelivery, ScooterDelivery)
#    All vehicles centered at X=0, Y=0, tire contact Z=0, facing +Y (Godot -Z)
# =============================================================================

def build_detailed_wheel(prefix, center_xyz, radius, width, tire_mat, rim_mat,
                         hub_mat, rotor_mat, caliper_mat, spokes=5, twin_spoke=False, side_sign=1):
    """Build a detailed automotive wheel: profiled rubber tire, 5-spoke alloy rim, brake disc & caliper."""
    cx, cy, cz = center_xyz
    parts = []
    hw = width * 0.5
    r_in = radius * 0.57
    r_sh = radius * 0.94
    # Lathe rubber tire profile along local Z (then rotated 90 deg around Y so axle is X!)
    tire_prof = [
        (r_in * 1.02, -hw * 0.86),
        (r_in * 1.15, -hw * 0.98),
        (r_sh * 0.94, -hw * 1.02),
        (radius,      -hw * 0.82),
        (radius,       hw * 0.82),
        (r_sh * 0.94,  hw * 1.02),
        (r_in * 1.15,  hw * 0.98),
        (r_in * 1.02,  hw * 0.86),
        (r_in * 0.98,  hw * 0.78),
        (r_in * 0.98, -hw * 0.78),
        (r_in * 1.02, -hw * 0.86),
    ]
    rot_axle = (0.0, math.pi * 0.5 * side_sign, 0.0)
    parts.append(make_lathe(f"{prefix}_Tire", tire_prof, tire_mat, segs=28,
                            center=(cx, cy, cz), rot=rot_axle, cap_bottom=False, cap_top=False,
                            split_angle_deg=55.0, uv_scale=2.0))

    # Deep-dish alloy rim barrel + outer lip (local +Z faces outward!)
    rim_prof = [
        (r_in * 0.25, -hw * 0.70),
        (r_in * 0.98, -hw * 0.72),
        (r_in * 1.04,  hw * 0.72),
        (r_in * 1.07,  hw * 0.86),
        (r_in * 0.96,  hw * 0.88),
        (r_in * 0.92,  hw * 0.65),
        (r_in * 0.88, -hw * 0.45),
        (r_in * 0.28, -hw * 0.45),
    ]
    parts.append(make_lathe(f"{prefix}_RimBarrel", rim_prof, rim_mat, segs=24,
                            center=(cx, cy, cz), rot=rot_axle, cap_bottom=True, cap_top=False,
                            split_angle_deg=42.0))

    # Center hub cap + 5 chrome lug nuts
    out_x = cx + side_sign * (hw * 0.62)
    parts.append(make_cylinder(f"{prefix}_HubBoss",
                               (cx - side_sign * hw * 0.2, cy, cz),
                               (out_x + side_sign * 0.015, cy, cz),
                               r_in * 0.29, rim_mat, r2=r_in * 0.24, segs=16, bevel_caps=0.008))
    parts.append(make_cylinder(f"{prefix}_HubCap",
                               (out_x + side_sign * 0.010, cy, cz),
                               (out_x + side_sign * 0.028, cy, cz),
                               r_in * 0.14, hub_mat, r2=r_in * 0.12, segs=14))

    # Sculpted alloy spokes + lug nuts
    spoke_len = r_in * 0.76
    for i in range(spokes):
        th = (i / spokes) * 2.0 * math.pi + 0.18
        # Lug nut
        lr = r_in * 0.20
        parts.append(make_cylinder(
            f"{prefix}_Lug_{i}",
            (out_x, cy + math.cos(th) * lr, cz + math.sin(th) * lr),
            (out_x + side_sign * 0.022, cy + math.cos(th) * lr, cz + math.sin(th) * lr),
            0.011, hub_mat, segs=6
        ))
        sub_angles = [th - 0.11, th + 0.11] if twin_spoke else [th]
        for si, sa in enumerate(sub_angles):
            dy = math.cos(sa)
            dz = math.sin(sa)
            p0 = (out_x - side_sign * 0.006, cy + dy * (r_in * 0.22), cz + dz * (r_in * 0.22))
            p1 = (out_x + side_sign * 0.022, cy + dy * (r_in * 0.96), cz + dz * (r_in * 0.96))
            sw = 0.020 if twin_spoke else 0.032
            parts.append(make_bevel_box(
                f"{prefix}_Spoke_{i}_{si}",
                ((p0[0] + p1[0]) * 0.5, (p0[1] + p1[1]) * 0.5, (p0[2] + p1[2]) * 0.5),
                (0.026, spoke_len, sw), rim_mat, bevel=0.005,
                rot=(-sa, 0.0, 0.0)
            ))

    # Ventilated steel brake disc rotor + painted brake caliper behind spokes
    rotor_x = cx + side_sign * (hw * 0.16)
    parts.append(make_cylinder(f"{prefix}_Rotor",
                               (rotor_x - 0.012, cy, cz), (rotor_x + 0.012, cy, cz),
                               r_in * 0.72, rotor_mat, segs=22))
    cal_y = cy - side_sign * r_in * 0.48
    parts.append(make_bevel_box(f"{prefix}_Caliper", (rotor_x + side_sign * 0.010, cal_y, cz + r_in * 0.22),
                                (0.048, 0.085, 0.11), caliper_mat, bevel=0.012,
                                rot=(0.35 * side_sign, 0.0, 0.0)))
    return parts


def build_sculpted_car_body(name, stations, mat, subsurf_lvl=2, glass_mat=None, window_station_range=None):
    """
    Build a smooth lofted automotive body mesh from longitudinal Y stations.
    Each station: (y, half_w, z_bot, z_sill, z_mid, z_belt, z_roof, roof_hw, belt_hw_ratio)
    If glass_mat and window_station_range=(i_rear_glass, i_front_glass) are provided,
    assigns dark glossy glass cleanly directly to the curved windshield, rear window & side window strips!
    """
    bm = bmesh.new()
    rings = []
    for (y, hw, z_bot, z_sill, z_mid, z_belt, z_roof, roof_hw, belt_r) in stations:
        pts = [
            Vector((0.0, y, z_bot)),               # 0 bottom center
            Vector((hw * 0.78, y, z_bot + 0.01)),  # 1 +X under
            Vector((hw * 0.96, y, z_sill)),        # 2 +X sill
            Vector((hw * 1.00, y, z_mid)),         # 3 +X mid door
            Vector((hw * belt_r, y, z_belt)),      # 4 +X beltline
            Vector((roof_hw, y, z_roof - 0.025)),  # 5 +X roof rail
            Vector((0.0, y, z_roof + 0.032)),      # 6 roof crown center
            Vector((-roof_hw, y, z_roof - 0.025)), # 7 -X roof rail
            Vector((-hw * belt_r, y, z_belt)),     # 8 -X beltline
            Vector((-hw * 1.00, y, z_mid)),        # 9 -X mid door
            Vector((-hw * 0.96, y, z_sill)),       # 10 -X sill
            Vector((-hw * 0.78, y, z_bot + 0.01)), # 11 -X under
        ]
        rings.append([bm.verts.new(p) for p in pts])

    n_ring = len(rings[0])
    # Assign material slot 1 (glass_mat) on windshield, rear window, and side windows!
    win_start, win_end, rear_slope_k, front_slope_k = (-1, -1, -1, -1)
    if glass_mat is not None and window_station_range is not None:
        win_start, win_end, rear_slope_k, front_slope_k = window_station_range

    for k in range(len(rings) - 1):
        r0, r1 = rings[k], rings[k + 1]
        for i in range(n_ring):
            ni = (i + 1) % n_ring
            f = bm.faces.new((r0[i], r0[ni], r1[ni], r1[i]))
            if glass_mat is not None:
                # Side windows: ring edges 4->5 (+X) and 7->8 (-X) between win_start..win_end
                if win_start <= k < win_end and i in (4, 7):
                    f.material_index = 1
                # Sloped front windshield & rear window: top panels 5->6 and 6->7 AND 4->5, 7->8 on slope strip
                if k in (rear_slope_k, front_slope_k) and i in (4, 5, 6, 7):
                    f.material_index = 1

    for end_ring, flip in [(rings[0], True), (rings[-1], False)]:
        pairs = [(0, 1, 11), (1, 2, 10, 11), (2, 3, 9, 10), (3, 4, 8, 9), (4, 5, 7, 8), (5, 6, 7)]
        for idxs in pairs:
            vs = [end_ring[i] for i in (list(reversed(idxs)) if flip else idxs)]
            bm.faces.new(vs)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    ensure_box_uvs(mesh, scale=0.6)
    obj = link_mesh_obj(name, mesh, mat, smooth=True)
    if glass_mat is not None:
        obj.data.materials.append(glass_mat)
    if subsurf_lvl > 0:
        mod = obj.modifiers.new("Subsurf", 'SUBSURF')
        mod.levels = subsurf_lvl
        mod.render_levels = subsurf_lvl
    return obj


def build_sedan_or_hatch(prefix, body_mat, trim_mat, chrome_mat, glass_mat, tire_mat, rim_mat,
                         hub_mat, rotor_mat, caliper_mat, head_mat, tail_mat, amber_mat,
                         plate_mat, interior_mat, hatchback=False):
    """Build sleek modern sedan (CarSedanBlue) or sporty fastback hatchback (CarSedanRed)."""
    parts = []
    w_r = 0.325
    w_w = 0.225
    wx = 0.77
    fy = 1.32 if not hatchback else 1.28
    ry = -1.30 if not hatchback else -1.24

    # Parametric station generator with sculpted wheel arches along Y
    def arch_lift(y, wy, r_arch=0.39):
        dy = abs(y - wy)
        if dy < r_arch:
            return math.sqrt(max(0.0, r_arch * r_arch - dy * dy))
        return 0.0

    # Define longitudinal profile stations: (y, hw, z_belt, z_roof, roof_hw, belt_r)
    if not hatchback:
        # Sleek 3-box modern sedan (~4.36m long x 1.84m wide x 1.44m tall)
        raw_st = [
            (-2.16, 0.76, 0.78, 0.80, 0.62, 0.90),  # rear bumper tip
            (-2.06, 0.87, 0.92, 0.94, 0.72, 0.93),  # rear bumper shoulder
            (-1.74, 0.90, 0.96, 0.99, 0.76, 0.94),  # trunk deck rear
            (-1.54, 0.91, 0.96, 1.00, 0.77, 0.94),  # rear arch back
            (-1.30, 0.93, 0.96, 1.02, 0.77, 0.94),  # rear arch apex
            (-1.06, 0.91, 0.96, 1.08, 0.74, 0.93),  # trunk base / rear window foot
            (-0.68, 0.90, 0.95, 1.36, 0.67, 0.92),  # C-pillar top
            (-0.10, 0.91, 0.94, 1.42, 0.66, 0.92),  # roof center / B-pillar
            (0.44,  0.90, 0.93, 1.37, 0.65, 0.92),  # A-pillar top
            (0.92,  0.91, 0.91, 0.97, 0.76, 0.93),  # windshield cowl base
            (1.08,  0.91, 0.90, 0.95, 0.77, 0.94),  # front arch back
            (1.32,  0.93, 0.88, 0.93, 0.76, 0.94),  # front arch apex
            (1.56,  0.90, 0.84, 0.88, 0.74, 0.93),  # front arch front
            (1.94,  0.86, 0.76, 0.79, 0.69, 0.91),  # hood nose
            (2.14,  0.76, 0.62, 0.64, 0.58, 0.88),  # front bumper tip
        ]
    else:
        # Sleek sporty fastback hatchback (~4.24m long x 1.82m wide x 1.44m tall)
        raw_st = [
            (-2.08, 0.75, 0.80, 0.83, 0.62, 0.90),  # rear bumper tip
            (-1.98, 0.86, 0.96, 1.00, 0.72, 0.93),  # rear hatch base
            (-1.62, 0.89, 0.98, 1.24, 0.67, 0.93),  # sloped fastback hatch mid
            (-1.46, 0.91, 0.98, 1.34, 0.66, 0.93),  # rear arch back / hatch top
            (-1.24, 0.93, 0.97, 1.39, 0.66, 0.93),  # rear arch apex
            (-0.98, 0.90, 0.96, 1.42, 0.65, 0.92),  # rear roof
            (-0.18, 0.90, 0.94, 1.43, 0.65, 0.92),  # center roof
            (0.42,  0.89, 0.93, 1.37, 0.64, 0.92),  # A-pillar top
            (0.90,  0.90, 0.90, 0.96, 0.75, 0.93),  # cowl
            (1.04,  0.90, 0.89, 0.94, 0.76, 0.94),  # front arch back
            (1.28,  0.93, 0.86, 0.91, 0.75, 0.94),  # front arch apex
            (1.52,  0.89, 0.82, 0.86, 0.72, 0.93),  # front arch front
            (1.90,  0.85, 0.72, 0.75, 0.66, 0.91),  # sporty sloped nose
            (2.10,  0.74, 0.56, 0.58, 0.54, 0.88),  # front lip bumper
        ]

    stations = []
    for (y, hw, z_belt, z_roof, roof_hw, belt_r) in raw_st:
        lift = max(arch_lift(y, fy, 0.37), arch_lift(y, ry, 0.37))
        z_bot = 0.22 + (0.04 if abs(y) > 1.85 else 0.0)
        z_sill = max(0.28, 0.31 + lift * 0.96)
        z_mid = max(z_sill + 0.14, 0.60 + (0.05 if lift > 0.1 else 0.0))
        # Clamp mid below belt
        z_mid = min(z_mid, z_belt - 0.10)
        stations.append((y, hw, z_bot, z_sill, z_mid, z_belt, z_roof, roof_hw, belt_r))

    # Station indices:
    # Sedan:      k=5 is rear window (-1.06 -> -0.68), k=6,7 are cabin side windows, k=8 is windshield (0.44 -> 0.92)
    # Hatchback:  k=1,2 are sloped rear hatch (-1.98 -> -1.46), k=3..6 are cabin, k=7 is windshield (0.42 -> 0.90)
    win_range = (5, 9, 5, 8) if not hatchback else (2, 8, 2, 7)
    parts.append(build_sculpted_car_body(f"{prefix}_Body", stations, body_mat, subsurf_lvl=2,
                                         glass_mat=glass_mat, window_station_range=win_range))

    # Recessed dark undercarriage chassis tray + 4 inner wheel-well liners
    parts.append(make_bevel_box(f"{prefix}_Chassis", (0.0, 0.0, 0.26), (1.36, 3.82, 0.14), trim_mat, bevel=0.02))
    for wy_name, wy in [("F", fy), ("R", ry)]:
        for sx in (-1, 1):
            parts.append(make_cylinder(f"{prefix}_Well_{wy_name}_{sx}",
                                       (sx * 0.55, wy, w_r), (sx * 0.84, wy, w_r),
                                       w_r + 0.045, trim_mat, segs=18))
            arch_pts = []
            for k in range(11):
                ang = math.radians(-10 + k * 20)
                ay = wy + math.cos(ang) * (w_r + 0.055)
                az = w_r + math.sin(ang) * (w_r + 0.055)
                if az >= 0.24:
                    arch_pts.append((Vector((sx * 0.895, ay, az)), 0.024))
            if len(arch_pts) >= 2:
                parts.append(make_tube_along_points(f"{prefix}_ArchTrim_{wy_name}_{sx}",
                                                    arch_pts, trim_mat, segs=8))

    # Crisp flush A-pillars, B-pillars, C-pillars, windshield wipers & window belt trim
    for sx in (-1, 1):
        # A-pillar (tucked cleanly flush along subdivided windshield edge)
        parts.append(make_cylinder(f"{prefix}_APillar_{sx}",
                                   (sx * 0.72, 0.84, 0.92), (sx * 0.54, 0.42, 1.28), 0.026, body_mat, segs=10))
        # B-pillar (gloss black trim tucked flush inside side glass)
        parts.append(make_bevel_box(f"{prefix}_BPillar_{sx}",
                                    (sx * 0.67, -0.08, 1.11), (0.042, 0.095, 0.34), trim_mat, bevel=0.008,
                                    rot=(0.0, sx * 0.44, 0.0)))
        # C-pillar (tucked cleanly flush along rear window edge)
        cy_top = -0.66 if not hatchback else -1.24
        cy_bot = -0.98 if not hatchback else -1.62
        parts.append(make_cylinder(f"{prefix}_CPillar_{sx}",
                                   (sx * 0.71, cy_bot, 0.95), (sx * 0.55, cy_top, 1.28), 0.032, body_mat, segs=10))
        # Lower window belt chrome/black trim strip
        parts.append(make_bevel_box(f"{prefix}_BeltTrim_{sx}",
                                    (sx * 0.82, -0.10 if not hatchback else -0.35, 0.93),
                                    (0.024, 1.56 if not hatchback else 2.00, 0.024),
                                    chrome_mat if not hatchback else trim_mat, bevel=0.006))
        # Windshield wipers resting neatly at cowl base
        parts.append(make_bevel_box(f"{prefix}_Wiper_{sx}",
                                    (sx * 0.28 - 0.06, 0.86, 0.94), (0.42, 0.018, 0.018), trim_mat, bevel=0.004,
                                    rot=(0.0, 0.0, 0.14)))
        # Door handles & subtle panel seam reveals
        for hy in (0.14, -0.58):
            parts.append(make_bevel_box(f"{prefix}_Handle_{sx}_{hy:.1f}",
                                        (sx * 0.885, hy, 0.82), (0.040, 0.15, 0.034),
                                        chrome_mat if not hatchback else body_mat, bevel=0.010))
        for sy_seam in (0.64, -0.06, -0.84):
            parts.append(make_bevel_box(f"{prefix}_DoorSeam_{sx}_{sy_seam:.1f}",
                                        (sx * 0.892, sy_seam, 0.61), (0.012, 0.012, 0.54), trim_mat, bevel=0.003))
        # Lower rocker skirt molding
        parts.append(make_bevel_box(f"{prefix}_Rocker_{sx}",
                                    (sx * 0.84, 0.0, 0.27), (0.07, 1.84, 0.085), trim_mat, bevel=0.014))
        # Aerodynamic side wing mirror on stalk
        parts.append(make_cylinder(f"{prefix}_MirStalk_{sx}",
                                   (sx * 0.78, 0.56, 0.92), (sx * 0.91, 0.54, 0.97), 0.016, trim_mat, segs=10))
        parts.append(make_bevel_box(f"{prefix}_MirCap_{sx}",
                                    (sx * 0.95, 0.53, 0.98), (0.12, 0.08, 0.088), body_mat, bevel=0.026))
        parts.append(make_bevel_box(f"{prefix}_MirGlass_{sx}",
                                    (sx * 0.95, 0.49, 0.98), (0.10, 0.012, 0.070), chrome_mat, bevel=0.004))

    # Roof details: flush tinted sunroof + shark-fin antenna (+ sporty rear lip spoiler on hatchback!)
    parts.append(make_bevel_box(f"{prefix}_Sunroof", (0.0, 0.00, 1.362), (0.76, 0.56, 0.022), glass_mat, bevel=0.008))
    parts.append(make_bevel_box(f"{prefix}_Antenna", (0.0, -0.52 if not hatchback else -1.00, 1.385),
                                (0.032, 0.13, 0.058), body_mat, bevel=0.012, rot=(0.24, 0.0, 0.0)))
    if hatchback:
        parts.append(make_bevel_box(f"{prefix}_Spoiler", (0.0, -1.44, 1.33), (1.02, 0.18, 0.036),
                                    trim_mat, bevel=0.012, rot=(-0.18, 0.0, 0.0)))

    # Front grille, chrome bumper accent, lower intake, sleek flush headlights, license plate
    fy_face = 2.08 if not hatchback else 2.03
    parts.append(make_bevel_box(f"{prefix}_GrilleFrame", (0.0, fy_face, 0.51), (0.86, 0.08, 0.19),
                                chrome_mat if not hatchback else trim_mat, bevel=0.016))
    parts.append(make_bevel_box(f"{prefix}_GrilleBack", (0.0, fy_face + 0.014, 0.51), (0.78, 0.07, 0.145),
                                trim_mat, bevel=0.008))
    for gi in range(3):
        parts.append(make_bevel_box(f"{prefix}_GrilleBar_{gi}", (0.0, fy_face + 0.048, 0.46 + gi * 0.050),
                                    (0.76, 0.020, 0.015), chrome_mat if not hatchback else trim_mat, bevel=0.004))
    parts.append(make_cylinder(f"{prefix}_BadgeF", (0.0, fy_face + 0.044, 0.51), (0.0, fy_face + 0.066, 0.51),
                               0.040, chrome_mat, segs=18))
    parts.append(make_bevel_box(f"{prefix}_LowerIntake", (0.0, fy_face + 0.01, 0.31), (1.14, 0.09, 0.095),
                                trim_mat, bevel=0.016))
    parts.append(make_bevel_box(f"{prefix}_FrontChrome", (0.0, fy_face + 0.046, 0.36), (1.18, 0.026, 0.022),
                                chrome_mat if not hatchback else trim_mat, bevel=0.006))
    parts.append(make_bevel_box(f"{prefix}_PlateF", (0.0, fy_face + 0.054, 0.38), (0.36, 0.016, 0.10),
                                plate_mat, bevel=0.004))

    # Sleek tucked glowing Headlights + fog lights sitting cleanly ON the curved nose corners!
    for sx in (-1, 1):
        parts.append(make_bevel_box(f"{prefix}_HeadBezel_{sx}", (sx * 0.55, fy_face - 0.03, 0.56),
                                    (0.28, 0.14, 0.10), trim_mat, bevel=0.020, rot=(0.0, 0.0, -sx * 0.36)))
        parts.append(make_bevel_box(f"{prefix}_HeadLED_{sx}", (sx * 0.55, fy_face + 0.005, 0.56),
                                    (0.24, 0.09, 0.074), head_mat, bevel=0.016, rot=(0.0, 0.0, -sx * 0.36)))
        parts.append(make_bevel_box(f"{prefix}_FogLight_{sx}", (sx * 0.56, fy_face + 0.00, 0.33),
                                    (0.12, 0.05, 0.05), head_mat, bevel=0.012, rot=(0.0, 0.0, -sx * 0.30)))

    # Rear bumper, diffuser, twin chrome exhaust pipes, ruby taillights, rear plate
    ry_face = -2.10 if not hatchback else -2.02
    parts.append(make_bevel_box(f"{prefix}_RearDiffuser", (0.0, ry_face, 0.31), (1.22, 0.10, 0.13),
                                trim_mat, bevel=0.020))
    parts.append(make_bevel_box(f"{prefix}_RearChrome", (0.0, ry_face - 0.030, 0.72), (1.00, 0.026, 0.024),
                                chrome_mat, bevel=0.006))
    parts.append(make_bevel_box(f"{prefix}_PlateR", (0.0, ry_face - 0.048, 0.54), (0.36, 0.016, 0.10),
                                plate_mat, bevel=0.004))
    for sx in (-1, 1):
        parts.append(make_bevel_box(f"{prefix}_TailBezel_{sx}", (sx * 0.56, ry_face + 0.03, 0.75),
                                    (0.32, 0.14, 0.11), trim_mat, bevel=0.018, rot=(0.0, 0.0, sx * 0.28)))
        parts.append(make_bevel_box(f"{prefix}_TailRed_{sx}", (sx * 0.56, ry_face - 0.005, 0.76),
                                    (0.28, 0.10, 0.076), tail_mat, bevel=0.014, rot=(0.0, 0.0, sx * 0.28)))
        parts.append(make_bevel_box(f"{prefix}_TailAmb_{sx}", (sx * 0.62, ry_face + 0.005, 0.71),
                                    (0.14, 0.08, 0.028), amber_mat, bevel=0.006, rot=(0.0, 0.0, sx * 0.28)))
        parts.append(make_cylinder(f"{prefix}_Exhaust_{sx}",
                                   (sx * 0.44, ry_face + 0.18, 0.28), (sx * 0.44, ry_face - 0.05, 0.28),
                                   0.040, chrome_mat, segs=14, bevel_caps=0.006))

    # 4 Detailed Wheels resting cleanly on Z = 0
    for wn, wy in [("FL", fy), ("RL", ry)]:
        parts.extend(build_detailed_wheel(f"{prefix}_{wn}", (-wx, wy, w_r), w_r, w_w,
                                          tire_mat, rim_mat, hub_mat, rotor_mat, caliper_mat,
                                          spokes=5, twin_spoke=hatchback, side_sign=-1))
    for wn, wy in [("FR", fy), ("RR", ry)]:
        parts.extend(build_detailed_wheel(f"{prefix}_{wn}", (wx, wy, w_r), w_r, w_w,
                                          tire_mat, rim_mat, hub_mat, rotor_mat, caliper_mat,
                                          spokes=5, twin_spoke=hatchback, side_sign=1))

    return finalize_root_asset(prefix, parts, snap_z_zero=True)


def build_van_delivery(tire_mat, rim_mat, hub_mat, rotor_mat, caliper_mat,
                       white_mat, green_mat, amber_stripe_mat, trim_mat, chrome_mat,
                       glass_mat, head_mat, tail_mat, amber_glow_mat, plate_mat, steel_mat):
    """Build VanDelivery (~5.02m long x 2.04m wide x 2.52m tall, facing +Y = Godot -Z)."""
    parts = []
    w_r = 0.375
    w_w = 0.255
    wx = 0.83
    fy = 1.62
    ry = -1.28

    # 1. Steel chassis frame rails + underbody fuel tank + spare wheel
    for sx in (-1, 1):
        parts.append(make_bevel_box(f"Van_Rail_{sx}", (sx * 0.44, -0.25, 0.56), (0.11, 4.35, 0.16), steel_mat, bevel=0.012))
    parts.append(make_bevel_box("Van_FuelTank", (-0.68, 0.12, 0.52), (0.36, 0.82, 0.30), steel_mat, bevel=0.030))
    parts.append(make_bevel_box("Van_BatteryBox", (0.66, 0.25, 0.54), (0.30, 0.54, 0.26), trim_mat, bevel=0.016))
    parts.append(make_cylinder("Van_RearAxle", (-0.82, ry, w_r), (0.82, ry, w_r), 0.068, steel_mat, segs=12))
    parts.append(make_cylinder("Van_Exhaust", (0.48, 0.8, 0.44), (0.48, -2.35, 0.44), 0.036, steel_mat, segs=10))

    # 2. Sculpted Rounded Forward-Control Cab (Y in [+0.95, +2.48], Z in [0.46, 2.08])
    cab_st = [
        (0.95, 0.94, 0.48, 0.56, 1.10, 1.38, 2.06, 0.84, 0.97),  # cab back wall
        (1.22, 0.95, 0.48, 0.62, 1.12, 1.38, 2.08, 0.84, 0.97),  # rear of front arch
        (1.62, 0.96, 0.48, 0.78, 1.15, 1.38, 2.07, 0.83, 0.97),  # front arch apex
        (1.96, 0.95, 0.48, 0.64, 1.12, 1.35, 2.02, 0.81, 0.96),  # A-pillar upper
        (2.24, 0.93, 0.48, 0.54, 1.05, 1.32, 1.56, 0.84, 0.96),  # windshield foot
        (2.44, 0.90, 0.48, 0.52, 0.98, 1.24, 1.28, 0.82, 0.95),  # front cab face
        (2.50, 0.82, 0.50, 0.54, 0.92, 1.16, 1.18, 0.74, 0.92),  # rounded nose tip
    ]
    parts.append(build_sculpted_car_body("Van_Cab", cab_st, white_mat, subsurf_lvl=2))

    # Cab emerald accent band + cab windshield + wipers + grille + front bumper + lights
    parts.append(make_bevel_box("Van_CabStripe", (0.0, 2.47, 1.14), (1.72, 0.06, 0.14), green_mat, bevel=0.014))
    # Large panoramic curved windshield
    parts.append(make_bevel_box("Van_Windshield", (0.0, 2.24, 1.66), (1.68, 0.12, 0.64),
                                glass_mat, bevel=0.025, rot=(0.34, 0.0, 0.0)))
    # Dual articulated black windshield wipers
    for sx in (-1, 1):
        parts.append(make_cylinder(f"Van_WiperArm_{sx}",
                                   (sx * 0.36 - 0.12, 2.38, 1.34), (sx * 0.36 + 0.16, 2.26, 1.56),
                                   0.010, trim_mat, segs=8))
        parts.append(make_bevel_box(f"Van_WiperBlade_{sx}",
                                    (sx * 0.36 + 0.16, 2.27, 1.55), (0.42, 0.016, 0.022), trim_mat, bevel=0.004,
                                    rot=(0.34, 0.0, 0.12)))
        # Cab side windows + door seams + door handles + step wells
        parts.append(make_bevel_box(f"Van_SideWin_{sx}", (sx * 0.935, 1.62, 1.64),
                                    (0.05, 0.82, 0.56), glass_mat, bevel=0.016))
        parts.append(make_bevel_box(f"Van_CabHandle_{sx}", (sx * 0.965, 1.24, 1.20),
                                    (0.045, 0.045, 0.15), trim_mat, bevel=0.010))
        parts.append(make_bevel_box(f"Van_StepWell_{sx}", (sx * 0.92, 1.60, 0.52),
                                    (0.10, 0.42, 0.07), trim_mat, bevel=0.010))
        # Tall commercial twin-arm steel side mirrors
        parts.append(make_cylinder(f"Van_MirTopArm_{sx}",
                                   (sx * 0.88, 2.08, 1.88), (sx * 1.12, 2.20, 1.86), 0.013, trim_mat, segs=8))
        parts.append(make_cylinder(f"Van_MirBotArm_{sx}",
                                   (sx * 0.92, 2.12, 1.38), (sx * 1.12, 2.20, 1.44), 0.013, trim_mat, segs=8))
        parts.append(make_bevel_box(f"Van_MirHousing_{sx}", (sx * 1.13, 2.20, 1.64),
                                    (0.075, 0.14, 0.34), trim_mat, bevel=0.018))
        parts.append(make_bevel_box(f"Van_MirGlass_{sx}", (sx * 1.13, 2.13, 1.64),
                                    (0.06, 0.012, 0.30), chrome_mat, bevel=0.004))

    # Commercial slatted front grille + heavy dark front bumper + headlights + fogs + plate
    parts.append(make_bevel_box("Van_Grille", (0.0, 2.47, 0.92), (1.32, 0.08, 0.28), trim_mat, bevel=0.016))
    for gi in range(3):
        parts.append(make_bevel_box(f"Van_GrilleSlat_{gi}", (0.0, 2.50, 0.84 + gi * 0.08),
                                    (1.24, 0.025, 0.022), chrome_mat, bevel=0.005))
    parts.append(make_bevel_box("Van_FrontBumper", (0.0, 2.44, 0.52), (1.92, 0.24, 0.26), trim_mat, bevel=0.032))
    parts.append(make_bevel_box("Van_PlateF", (0.0, 2.565, 0.51), (0.42, 0.018, 0.12), plate_mat, bevel=0.004))
    for sx in (-1, 1):
        parts.append(make_bevel_box(f"Van_Headlight_{sx}", (sx * 0.72, 2.47, 0.88),
                                    (0.24, 0.10, 0.22), head_mat, bevel=0.020))
        parts.append(make_bevel_box(f"Van_TurnF_{sx}", (sx * 0.86, 2.43, 0.88),
                                    (0.08, 0.14, 0.18), amber_glow_mat, bevel=0.014))
        parts.append(make_bevel_box(f"Van_Fog_{sx}", (sx * 0.70, 2.55, 0.50),
                                    (0.16, 0.04, 0.09), head_mat, bevel=0.010))

    # 3. Insulated Ribbed Aluminum Cargo Box (Y in [-2.48, +0.88], Z in [0.74, 2.48], W = 2.02m)
    box_cy = -0.80
    box_len = 3.36
    box_w = 2.02
    box_h = 1.74
    box_cz = 0.74 + box_h * 0.5
    parts.append(make_bevel_box("Van_CargoBox", (0.0, box_cy, box_cz), (box_w, box_len, box_h),
                                white_mat, bevel=0.032))
    # Aluminum corner extrusions (top, bottom, front, rear rails)
    for sx in (-1, 1):
        parts.append(make_bevel_box(f"Van_TopRail_{sx}", (sx * (box_w * 0.5 - 0.02), box_cy, 2.46),
                                    (0.07, box_len + 0.03, 0.08), chrome_mat, bevel=0.012))
        parts.append(make_bevel_box(f"Van_BotRail_{sx}", (sx * (box_w * 0.5 - 0.02), box_cy, 0.76),
                                    (0.07, box_len + 0.03, 0.09), chrome_mat, bevel=0.012))
        # Emerald-green & warm-amber courier livery stripes along cargo sides
        parts.append(make_bevel_box(f"Van_LiveryGreen_{sx}", (sx * (box_w * 0.5 + 0.006), box_cy, 1.38),
                                    (0.018, box_len - 0.14, 0.34), green_mat, bevel=0.005))
        parts.append(make_bevel_box(f"Van_LiveryAmber_{sx}", (sx * (box_w * 0.5 + 0.008), box_cy, 1.15),
                                    (0.018, box_len - 0.14, 0.09), amber_stripe_mat, bevel=0.004))
        # 9 vertical structural panel ribs per side
        for ri in range(9):
            ry_rib = -2.26 + ri * 0.365
            parts.append(make_bevel_box(f"Van_SideRib_{sx}_{ri}", (sx * (box_w * 0.5 + 0.012), ry_rib, box_cz),
                                        (0.026, 0.038, box_h - 0.14), white_mat, bevel=0.006))
        # Side safety underrun bar between front & rear wheels
        parts.append(make_bevel_box(f"Van_SideGuard_{sx}", (sx * 0.93, 0.12, 0.44),
                                    (0.05, 1.48, 0.11), chrome_mat, bevel=0.010))
        # Rubber mudflaps behind rear wheels!
        parts.append(make_bevel_box(f"Van_Mudflap_{sx}", (sx * wx, ry - 0.44, 0.30),
                                    (0.32, 0.026, 0.42), trim_mat, bevel=0.006))

    # Aerodynamic front cab roof wind deflector + 3 glowing amber roof clearance marker lights
    parts.append(make_bevel_box("Van_AirDeflector", (0.0, 1.42, 2.26), (1.76, 0.88, 0.36),
                                white_mat, bevel=0.050, rot=(-0.32, 0.0, 0.0)))
    for mx in (-0.72, 0.0, 0.72):
        parts.append(make_bevel_box(f"Van_MarkerLight_{mx:.2f}", (mx, 0.90, 2.51),
                                    (0.11, 0.09, 0.055), amber_glow_mat, bevel=0.014))

    # Rear roll-up shutter door with articulated slats, stainless lock bar, step bumper, taillights
    parts.append(make_bevel_box("Van_RearFrame", (0.0, -2.47, box_cz), (1.88, 0.08, 1.56), trim_mat, bevel=0.014))
    for si in range(9):
        sz = 0.90 + si * 0.165
        parts.append(make_bevel_box(f"Van_RollSlat_{si}", (0.0, -2.49, sz), (1.78, 0.032, 0.148),
                                    white_mat, bevel=0.007))
    # Rear roll door handle + lock latch + pull strap
    parts.append(make_bevel_box("Van_RollHandle", (0.0, -2.525, 0.96), (0.28, 0.045, 0.055), chrome_mat, bevel=0.010))
    parts.append(make_bevel_box("Van_RollLatch", (0.42, -2.515, 0.86), (0.07, 0.04, 0.14), chrome_mat, bevel=0.008))
    # Heavy rear step bumper + recessed taillights + license plate
    parts.append(make_bevel_box("Van_RearBumper", (0.0, -2.48, 0.56), (1.96, 0.22, 0.16), steel_mat, bevel=0.018))
    parts.append(make_bevel_box("Van_PlateR", (0.0, -2.595, 0.56), (0.42, 0.018, 0.12), plate_mat, bevel=0.004))
    for sx in (-1, 1):
        parts.append(make_bevel_box(f"Van_TailR_{sx}", (sx * 0.74, -2.58, 0.56), (0.24, 0.04, 0.095), tail_mat, bevel=0.012))
        parts.append(make_bevel_box(f"Van_TailAmbR_{sx}", (sx * 0.90, -2.58, 0.56), (0.09, 0.04, 0.095), amber_glow_mat, bevel=0.010))

    # 4 Commercial Wheels
    for wn, wy in [("FL", fy), ("RL", ry)]:
        parts.extend(build_detailed_wheel(f"Van_{wn}", (-wx, wy, w_r), w_r, w_w,
                                          tire_mat, rim_mat, hub_mat, rotor_mat, caliper_mat,
                                          spokes=6, twin_spoke=False, side_sign=-1))
    for wn, wy in [("FR", fy), ("RR", ry)]:
        parts.extend(build_detailed_wheel(f"Van_{wn}", (wx, wy, w_r), w_r, w_w,
                                          tire_mat, rim_mat, hub_mat, rotor_mat, caliper_mat,
                                          spokes=6, twin_spoke=False, side_sign=1))

    return finalize_root_asset("VanDelivery", parts, snap_z_zero=True)


def build_scooter_delivery(tire_mat, rim_mat, hub_mat, rotor_mat, caliper_mat,
                           body_mat, white_mat, seat_mat, trim_mat, chrome_mat,
                           box_orange_mat, yellow_refl_mat, head_mat, tail_mat,
                           amber_glow_mat, dash_mat, plate_mat):
    """Build ScooterDelivery (~1.92m long x 0.74m wide x 1.32m tall, facing +Y = Godot -Z)."""
    parts = []
    wr = 0.245
    ww = 0.115
    fy = 0.64
    ry = -0.58

    # 2 Detailed Scooter Wheels (front & rear)
    parts.extend(build_detailed_wheel("Scoot_WF", (0.0, fy, wr), wr, ww,
                                      tire_mat, rim_mat, hub_mat, rotor_mat, caliper_mat,
                                      spokes=6, twin_spoke=False, side_sign=1))
    parts.extend(build_detailed_wheel("Scoot_WR", (0.0, ry, wr), wr, ww * 1.15,
                                      tire_mat, rim_mat, hub_mat, rotor_mat, caliper_mat,
                                      spokes=6, twin_spoke=False, side_sign=1))

    # Front telescopic forks + steering stem + curved front mudguard/fender
    for sx in (-1, 1):
        parts.append(make_cylinder(f"Scoot_ForkLow_{sx}",
                                   (sx * 0.088, fy, wr), (sx * 0.088, fy - 0.11, wr + 0.30),
                                   0.022, trim_mat, segs=12))
        parts.append(make_cylinder(f"Scoot_ForkUp_{sx}",
                                   (sx * 0.088, fy - 0.11, wr + 0.30), (sx * 0.088, fy - 0.24, 0.92),
                                   0.017, chrome_mat, segs=12))
    # Curved front fender arching over front wheel
    fender_pts = []
    for k in range(9):
        ang = math.radians(35 + k * 14)
        fender_pts.append((Vector((0.0, fy + math.cos(ang) * (wr + 0.045), wr + math.sin(ang) * (wr + 0.045))), 0.068))
    parts.append(make_tube_along_points("Scoot_FrontFender", fender_pts, body_mat, segs=10))

    # Curved aerodynamic front leg-shield fairing (lofted smooth shell!)
    shield_st = [
        (0.26, 0.22, 0.24, 0.32, 0.56, 0.80, 0.88, 0.17, 0.94),
        (0.46, 0.24, 0.24, 0.34, 0.58, 0.82, 0.92, 0.19, 0.95),
        (0.62, 0.22, 0.34, 0.44, 0.62, 0.80, 0.88, 0.16, 0.93),
        (0.74, 0.14, 0.48, 0.54, 0.64, 0.74, 0.78, 0.10, 0.90),
    ]
    parts.append(build_sculpted_car_body("Scoot_FrontShield", shield_st, body_mat, subsurf_lvl=2))
    # White nose trim accent + glowing headlight + amber blinkers
    parts.append(make_bevel_box("Scoot_NoseTrim", (0.0, 0.70, 0.64), (0.14, 0.08, 0.28),
                                white_mat, bevel=0.022, rot=(-0.26, 0.0, 0.0)))
    parts.append(make_bevel_box("Scoot_Headlight", (0.0, 0.69, 0.82), (0.19, 0.08, 0.12),
                                head_mat, bevel=0.025, rot=(-0.22, 0.0, 0.0)))
    for sx in (-1, 1):
        parts.append(make_bevel_box(f"Scoot_TurnF_{sx}", (sx * 0.15, 0.68, 0.68),
                                    (0.055, 0.055, 0.09), amber_glow_mat, bevel=0.015, rot=(-0.22, 0.0, -sx * 0.35)))

    # Step-through rubber floorboard + under-frame keel + center kickstand resting at Z=0
    parts.append(make_bevel_box("Scoot_Floorboard", (0.0, 0.12, 0.24), (0.42, 0.52, 0.09), trim_mat, bevel=0.020))
    parts.append(make_bevel_box("Scoot_UnderPan", (0.0, 0.08, 0.18), (0.34, 0.76, 0.08), white_mat, bevel=0.022))
    # Center kickstand legs touching Z = 0.01
    for sx in (-1, 1):
        parts.append(make_cylinder(f"Scoot_Stand_{sx}",
                                   (sx * 0.12, -0.14, 0.20), (sx * 0.16, -0.22, 0.015), 0.012, trim_mat, segs=8))
    parts.append(make_cylinder("Scoot_StandBar", (-0.16, -0.22, 0.015), (0.16, -0.22, 0.015), 0.012, trim_mat, segs=8))

    # Rear sculpted side body fairings (lofted smooth shell!)
    rear_st = [
        (-0.84, 0.16, 0.48, 0.52, 0.62, 0.68, 0.72, 0.12, 0.92),
        (-0.62, 0.23, 0.42, 0.48, 0.60, 0.68, 0.72, 0.19, 0.94),
        (-0.28, 0.24, 0.30, 0.38, 0.54, 0.66, 0.70, 0.20, 0.95),
        (-0.04, 0.21, 0.24, 0.30, 0.48, 0.60, 0.66, 0.17, 0.93),
    ]
    parts.append(build_sculpted_car_body("Scoot_RearBody", rear_st, body_mat, subsurf_lvl=2))
    # White lower side trim panels
    for sx in (-1, 1):
        parts.append(make_bevel_box(f"Scoot_SideStripe_{sx}", (sx * 0.22, -0.38, 0.56),
                                    (0.04, 0.56, 0.08), white_mat, bevel=0.015, rot=(0.14, 0.0, 0.0)))

    # Contoured stitched dark leather scooter seat
    parts.append(make_bevel_box("Scoot_Seat", (0.0, -0.34, 0.75), (0.31, 0.68, 0.13),
                                seat_mat, bevel=0.048, rot=(0.05, 0.0, 0.0)))

    # Engine CVT cover (left), red rear coil shock, and curved exhaust muffler w/ chrome heat shield (right!)
    parts.append(make_bevel_box("Scoot_CVT", (-0.14, -0.44, 0.29), (0.10, 0.44, 0.16), rim_mat, bevel=0.032))
    parts.append(make_cylinder("Scoot_Shock", (-0.12, -0.54, 0.32), (-0.12, -0.48, 0.56), 0.026, caliper_mat, segs=12))
    # Exhaust pipe + muffler canister + chrome shield on +X side
    exh_pts = [
        (Vector((0.12, -0.22, 0.24)), 0.020),
        (Vector((0.18, -0.36, 0.24)), 0.022),
        (Vector((0.20, -0.52, 0.28)), 0.048),
        (Vector((0.20, -0.78, 0.34)), 0.054),
        (Vector((0.20, -0.84, 0.36)), 0.024),
    ]
    parts.append(make_tube_along_points("Scoot_Exhaust", exh_pts, trim_mat, segs=12))
    parts.append(make_bevel_box("Scoot_ExhShield", (0.245, -0.64, 0.31), (0.024, 0.30, 0.085),
                                chrome_mat, bevel=0.008, rot=(-0.18, 0.0, 0.0)))

    # Rear mudguard + ruby taillight + license plate
    parts.append(make_bevel_box("Scoot_RearFender", (0.0, -0.84, 0.44), (0.16, 0.06, 0.26),
                                trim_mat, bevel=0.015, rot=(0.35, 0.0, 0.0)))
    parts.append(make_bevel_box("Scoot_PlateR", (0.0, -0.88, 0.43), (0.16, 0.015, 0.11),
                                plate_mat, bevel=0.004, rot=(0.35, 0.0, 0.0)))
    parts.append(make_bevel_box("Scoot_TailLight", (0.0, -0.84, 0.65), (0.18, 0.06, 0.085),
                                tail_mat, bevel=0.018))

    # Handlebars + Cockpit Cowl + glowing digital speedometer + grips + levers + twin stalk mirrors
    parts.append(make_bevel_box("Scoot_HandleCowl", (0.0, 0.42, 0.96), (0.28, 0.20, 0.13), body_mat, bevel=0.036))
    parts.append(make_bevel_box("Scoot_Speedo", (0.0, 0.37, 1.02), (0.14, 0.08, 0.022),
                                dash_mat, bevel=0.006, rot=(-0.45, 0.0, 0.0)))
    for sx in (-1, 1):
        parts.append(make_cylinder(f"Scoot_Bar_{sx}",
                                   (sx * 0.12, 0.40, 0.96), (sx * 0.35, 0.34, 0.97), 0.016, trim_mat, segs=10))
        parts.append(make_cylinder(f"Scoot_Grip_{sx}",
                                   (sx * 0.22, 0.37, 0.965), (sx * 0.36, 0.335, 0.972), 0.021, seat_mat, segs=12, bevel_caps=0.006))
        parts.append(make_cylinder(f"Scoot_BrakeLev_{sx}",
                                   (sx * 0.22, 0.42, 0.96), (sx * 0.33, 0.40, 0.955), 0.007, chrome_mat, segs=8))
        # Twin rearview mirrors on chrome stalks
        parts.append(make_cylinder(f"Scoot_MirStalk_{sx}",
                                   (sx * 0.14, 0.42, 1.02), (sx * 0.27, 0.42, 1.18), 0.007, chrome_mat, segs=8))
        parts.append(make_bevel_box(f"Scoot_MirHead_{sx}", (sx * 0.30, 0.41, 1.20),
                                    (0.11, 0.036, 0.075), trim_mat, bevel=0.016))
        parts.append(make_bevel_box(f"Scoot_MirGlass_{sx}", (sx * 0.30, 0.39, 1.20),
                                    (0.095, 0.010, 0.062), chrome_mat, bevel=0.004))

    # Rear tubular steel luggage rack + INSULATED ORANGE/YELLOW DELIVERY THERMAL CARGO BOX!
    for sx in (-1, 1):
        parts.append(make_cylinder(f"Scoot_RackRail_{sx}",
                                   (sx * 0.14, -0.58, 0.72), (sx * 0.18, -0.96, 0.78), 0.013, trim_mat, segs=8))
        parts.append(make_cylinder(f"Scoot_RackBrace_{sx}",
                                   (sx * 0.14, -0.74, 0.62), (sx * 0.18, -0.94, 0.78), 0.011, trim_mat, segs=8))
    parts.append(make_bevel_box("Scoot_RackPlate", (0.0, -0.78, 0.79), (0.38, 0.42, 0.03), trim_mat, bevel=0.008))

    # Thermal cargo box (vibrant courier orange + reflective yellow safety bands + hinged lid + latches!)
    bx_y = -0.78
    bx_z = 1.03
    parts.append(make_bevel_box("Scoot_ThermalBox", (0.0, bx_y, bx_z), (0.46, 0.45, 0.44),
                                box_orange_mat, bevel=0.036))
    parts.append(make_bevel_box("Scoot_ThermalLid", (0.0, bx_y, bx_z + 0.21), (0.48, 0.47, 0.07),
                                box_orange_mat, bevel=0.024))
    # Yellow reflective safety stripe wrapping sides & rear
    parts.append(make_bevel_box("Scoot_ReflBand", (0.0, bx_y - 0.005, bx_z - 0.08), (0.472, 0.462, 0.055),
                                yellow_refl_mat, bevel=0.006))
    # White delivery graphic card on rear & sides + black buckle latches + top grab handle
    parts.append(make_bevel_box("Scoot_LogoBack", (0.0, bx_y - 0.228, bx_z + 0.05), (0.28, 0.012, 0.14),
                                white_mat, bevel=0.004))
    for sx in (-1, 1):
        parts.append(make_bevel_box(f"Scoot_Latch_{sx}", (sx * 0.14, bx_y - 0.232, bx_z + 0.16),
                                    (0.045, 0.024, 0.075), trim_mat, bevel=0.006))
        parts.append(make_bevel_box(f"Scoot_CornerGuard_{sx}", (sx * 0.225, bx_y - 0.22, bx_z),
                                    (0.036, 0.036, 0.40), trim_mat, bevel=0.008))

    return finalize_root_asset("ScooterDelivery", parts, snap_z_zero=True)


def build_vehicles_glb(preview_dir=None):
    clear_scene()
    random.seed(104)

    tire_alb, tire_nrm = gen_tire_tread_texture(256)
    img_tire_a = make_packed_image("tex_tire_albedo", tire_alb, True)
    img_tire_n = make_packed_image("tex_tire_normal", tire_nrm, False)
    img_plate_b = make_packed_image("tex_plate_blue", gen_license_plate_texture("blue"), True)
    img_plate_r = make_packed_image("tex_plate_red", gen_license_plate_texture("red"), True)
    img_plate_v = make_packed_image("tex_plate_van", gen_license_plate_texture("van"), True)

    # Shared automotive PBR materials
    m_tire = make_pbr_mat("Mat_TireRubber", "#1c1e22", roughness=0.78,
                          albedo_img=img_tire_a, normal_img=img_tire_n, normal_strength=0.9)
    m_rim_silver = make_pbr_mat("Mat_AlloySilver", "#cdd3db", metallic=0.90, roughness=0.22)
    m_rim_gunmetal = make_pbr_mat("Mat_AlloyGunmetal", "#4b515b", metallic=0.88, roughness=0.25)
    m_chrome = make_pbr_mat("Mat_Chrome", "#e6ebf0", metallic=0.96, roughness=0.10)
    m_rotor = make_pbr_mat("Mat_BrakeRotor", "#8c929a", metallic=0.86, roughness=0.38)
    m_cal_silver = make_pbr_mat("Mat_CaliperSilver", "#959ca6", metallic=0.75, roughness=0.35)
    m_cal_red = make_pbr_mat("Mat_CaliperRed", "#d62222", metallic=0.35, roughness=0.28, coat=0.6)
    m_trim = make_pbr_mat("Mat_AutoTrimDark", "#1d2026", metallic=0.10, roughness=0.52)
    m_steel = make_pbr_mat("Mat_ChassisSteel", "#32373e", metallic=0.78, roughness=0.46)
    m_glass = make_pbr_mat("Mat_AutoGlass", "#101b28", metallic=0.18, roughness=0.06, coat=1.0, coat_rough=0.04)
    m_seat = make_pbr_mat("Mat_ScooterLeather", "#242224", roughness=0.62)

    # Clearcoat Metallic Car Paints!
    m_paint_blue = make_pbr_mat("Mat_CarPaintBlue", "#1c5496", metallic=0.60, roughness=0.22, coat=0.95, coat_rough=0.06)
    m_paint_red = make_pbr_mat("Mat_CarPaintCrimson", "#a41822", metallic=0.58, roughness=0.20, coat=0.98, coat_rough=0.05)
    m_van_white = make_pbr_mat("Mat_VanWhite", "#eceff2", metallic=0.18, roughness=0.28, coat=0.75, coat_rough=0.10)
    m_van_green = make_pbr_mat("Mat_VanCourierGreen", "#1b7c4e", metallic=0.25, roughness=0.32, coat=0.65)
    m_van_amber = make_pbr_mat("Mat_VanStripeAmber", "#eb9c1e", metallic=0.15, roughness=0.34, coat=0.5)
    m_scoot_teal = make_pbr_mat("Mat_ScooterTeal", "#1d748a", metallic=0.45, roughness=0.24, coat=0.85)
    m_scoot_orange = make_pbr_mat("Mat_DeliveryBoxOrange", "#ea6814", roughness=0.40, coat=0.35)
    m_yellow_refl = make_pbr_mat("Mat_ReflectiveYellow", "#f7d426", roughness=0.26,
                                 emission="#f7d426", emission_strength=0.35)

    # Emissive lights & plates
    m_head = make_pbr_mat("Mat_HeadlightLED", "#fff8e8", roughness=0.10, emission="#fff4d8", emission_strength=2.6)
    m_tail = make_pbr_mat("Mat_TaillightRed", "#d91616", roughness=0.14, emission="#ff2020", emission_strength=2.2)
    m_amber_glow = make_pbr_mat("Mat_AmberMarker", "#f59e0b", roughness=0.18, emission="#ff9f14", emission_strength=1.8)
    m_dash = make_pbr_mat("Mat_ScooterDash", "#123244", roughness=0.16, emission="#22c8ee", emission_strength=1.4)
    m_plate_b = make_pbr_mat("Mat_PlateBlue", "#ffffff", roughness=0.42, albedo_img=img_plate_b)
    m_plate_r = make_pbr_mat("Mat_PlateRed", "#ffffff", roughness=0.42, albedo_img=img_plate_r)
    m_plate_v = make_pbr_mat("Mat_PlateVan", "#ffffff", roughness=0.42, albedo_img=img_plate_v)

    car_blue = build_sedan_or_hatch(
        "CarSedanBlue", m_paint_blue, m_trim, m_chrome, m_glass, m_tire,
        m_rim_silver, m_chrome, m_rotor, m_cal_silver, m_head, m_tail, m_amber_glow,
        m_plate_b, m_trim, hatchback=False
    )
    report_asset_bounds(car_blue, "front faces +Y in Blender = -Z in Godot")

    car_red = build_sedan_or_hatch(
        "CarSedanRed", m_paint_red, m_trim, m_chrome, m_glass, m_tire,
        m_rim_gunmetal, m_chrome, m_rotor, m_cal_red, m_head, m_tail, m_amber_glow,
        m_plate_r, m_trim, hatchback=True
    )
    report_asset_bounds(car_red, "front faces +Y in Blender = -Z in Godot")

    van = build_van_delivery(
        m_tire, m_rim_silver, m_chrome, m_rotor, m_cal_silver,
        m_van_white, m_van_green, m_van_amber, m_trim, m_chrome,
        m_glass, m_head, m_tail, m_amber_glow, m_plate_v, m_steel
    )
    report_asset_bounds(van, "front faces +Y in Blender = -Z in Godot")

    scooter = build_scooter_delivery(
        m_tire, m_rim_gunmetal, m_chrome, m_rotor, m_cal_red,
        m_scoot_teal, m_van_white, m_seat, m_trim, m_chrome,
        m_scoot_orange, m_yellow_refl, m_head, m_tail, m_amber_glow, m_dash, m_plate_b
    )
    report_asset_bounds(scooter, "front faces +Y in Blender = -Z in Godot")

    objs = [car_blue, car_red, van, scooter]
    export_glb(OUT_DIR / "vehicles.glb", objs)
    if preview_dir:
        # Rotate vehicles 135 deg temporarily for hero 3/4 front view in preview
        saved_rot = [o.rotation_euler.copy() for o in objs]
        for o in objs:
            o.rotation_euler.z = math.radians(145.0)
        render_preview_sheet(objs, preview_dir / "preview_vehicles.png", cam_dist_mult=2.55, elev_deg=17.0)
        for o, r in zip(objs, saved_rot):
            o.rotation_euler = r


# =============================================================================
# 5. STREET PROPS GLB (10 high-detail urban props, origin at X=0, Y=0, Z=0)
#    All front-facing props face -Y in Blender = +Z in Godot!
# =============================================================================

def make_uv_quad_box(name, center, size_xyz, mat, face_axis="-Y", rot=(0, 0, 0)):
    """Thin beveled decal/screen box whose primary face has exact [0..1] UVs (no tiling!)."""
    w, d, h = size_xyz
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector((w, d, h)), verts=bm.verts)
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        for loop in f.loops:
            co = loop.vert.co
            if face_axis == "-Y":
                u = (co.x / max(w, 1e-4)) + 0.5
                v = (co.z / max(h, 1e-4)) + 0.5
            elif face_axis == "+Z":
                u = (co.x / max(w, 1e-4)) + 0.5
                v = (co.y / max(d, 1e-4)) + 0.5
            else:
                u = (co.y / max(d, 1e-4)) + 0.5
                v = (co.z / max(h, 1e-4)) + 0.5
            loop[uv_layer].uv = (u, v)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    return link_mesh_obj(name, mesh, mat, loc=center, rot=rot, smooth=False)


def make_corrugated_sheet(name, width, depth, z_front, z_back, mat, ridges=18, amp=0.022, thick=0.018):
    """Build a genuine sinusoidal corrugated metal awning roof sheet."""
    nx = ridges * 4 + 1
    ny = 4
    bm = bmesh.new()
    grid = []
    for j in range(ny):
        ty = j / (ny - 1)
        y = (ty - 0.5) * depth
        z_base = z_front * (1.0 - ty) + z_back * ty
        row = []
        for i in range(nx):
            tx = i / (nx - 1)
            x = (tx - 0.5) * width
            z = z_base + amp * math.sin(tx * ridges * 2.0 * math.pi)
            row.append(bm.verts.new((x, y, z)))
        grid.append(row)
    for j in range(ny - 1):
        for i in range(nx - 1):
            bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh); bm.free(); ensure_box_uvs(mesh, 1.0)
    obj = link_mesh_obj(name, mesh, mat, smooth=True)
    sol = obj.modifiers.new("Solid", 'SOLIDIFY')
    sol.thickness = thick
    return obj


def make_sculpted_trash_bag(name, center, radius, height, bag_mat, tie_mat, seed=1):
    """Organic bulging cinched black polyethylene trash bag with pleated folds & tie ribbon."""
    rng = random.Random(seed)
    bm = bmesh.new()
    segs = 22
    rings_n = 14
    rings = []
    p0 = rng.uniform(0, 6.28)
    for k in range(rings_n):
        t = k / (rings_n - 1)  # 0=bottom flat, 0.78=cinched neck, 1.0=flared ruffled top
        if t < 0.76:
            # Bulging pear body sitting flat on ground
            u = t / 0.76
            r_base = radius * (0.62 + 0.50 * math.sin(u * math.pi * 0.88)) * (1.0 - 0.72 * (u ** 3))
            z = t * height
        elif t < 0.84:
            # Tight cinched neck
            r_base = radius * 0.16
            z = t * height
        else:
            # Flared ruffled plastic ears above tie
            u = (t - 0.84) / 0.16
            r_base = radius * (0.16 + 0.30 * u)
            z = t * height
        ring = []
        for s in range(segs):
            th = (s / segs) * 2.0 * math.pi
            pleat = 1.0 + (0.08 + 0.18 * (t ** 1.4)) * math.sin(th * 6 + p0 + t * 2.0)
            crinkle = 1.0 + 0.05 * math.cos(th * 11 - p0) * math.sin(t * 9.0)
            rr = r_base * pleat * crinkle
            # Slight natural slump to one side
            slump_x = 0.03 * math.sin(t * math.pi) * math.cos(p0)
            slump_y = 0.03 * math.sin(t * math.pi) * math.sin(p0)
            ring.append(bm.verts.new((center[0] + math.cos(th) * rr + slump_x,
                                      center[1] + math.sin(th) * rr + slump_y,
                                      center[2] + z)))
        rings.append(ring)
    for k in range(len(rings) - 1):
        for s in range(segs):
            ns = (s + 1) % segs
            bm.faces.new((rings[k][s], rings[k][ns], rings[k + 1][ns], rings[k + 1][s]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh); bm.free(); ensure_box_uvs(mesh, 2.0)
    bag_obj = link_mesh_obj(name, mesh, bag_mat, smooth=True)
    # Red tie collar around cinched neck
    neck_z = center[2] + height * 0.80
    tie_obj = make_cylinder(f"{name}_Tie",
                            (center[0], center[1], neck_z - 0.014),
                            (center[0], center[1], neck_z + 0.014),
                            radius * 0.21, tie_mat, segs=14)
    return [bag_obj, tie_obj]


def build_shipping_station(m_conc, m_steel_dark, m_steel_navy, m_corrug, m_locker_body,
                           m_locker_door, m_locker_accent, m_screen, m_chrome, m_cyan_glow,
                           m_red_glow, m_wood, m_cardboard, m_tape, m_label, m_dolly_red,
                           m_rubber, m_yellow, m_black):
    """ShippingStation (~3.80m W x 2.20m D x 2.72m H), front faces -Y (Godot +Z)."""
    parts = []
    # Concrete base pad with safety yellow front edge strip
    parts.append(make_bevel_box("Ship_Pad", (0.0, 0.0, 0.04), (3.80, 2.20, 0.08), m_conc, bevel=0.016))
    parts.append(make_bevel_box("Ship_PadEdge", (0.0, -1.08, 0.068), (3.76, 0.055, 0.028), m_yellow, bevel=0.005))

    # 4 Structural steel canopy columns with bolted base plates + upper beams
    col_coords = [(-1.76, -0.94, 2.42), (1.76, -0.94, 2.42), (-1.76, 0.94, 2.62), (1.76, 0.94, 2.62)]
    for ci, (cx, cy, ch) in enumerate(col_coords):
        parts.append(make_bevel_box(f"Ship_BasePl_{ci}", (cx, cy, 0.095), (0.20, 0.20, 0.035), m_steel_dark, bevel=0.006))
        parts.append(make_bevel_box(f"Ship_Col_{ci}", (cx, cy, 0.08 + ch * 0.5), (0.10, 0.10, ch), m_steel_dark, bevel=0.012))

    # Upper fascia header box (front & back & sides) + glowing cyan under-canopy LED strip!
    parts.append(make_bevel_box("Ship_FasciaF", (0.0, -0.96, 2.48), (3.72, 0.14, 0.24), m_steel_navy, bevel=0.016))
    parts.append(make_bevel_box("Ship_FasciaB", (0.0, 0.96, 2.62), (3.72, 0.14, 0.20), m_steel_navy, bevel=0.014))
    for sx in (-1, 1):
        parts.append(make_bevel_box(f"Ship_SideBeam_{sx}", (sx * 1.76, 0.0, 2.55), (0.12, 2.02, 0.18),
                                    m_steel_navy, bevel=0.014, rot=(0.075, 0.0, 0.0)))
    parts.append(make_bevel_box("Ship_CanopyLED", (0.0, -0.88, 2.35), (3.30, 0.045, 0.025), m_cyan_glow, bevel=0.005))
    parts.append(make_bevel_box("Ship_FasciaAccent", (0.0, -1.032, 2.44), (3.46, 0.018, 0.045), m_locker_accent, bevel=0.004))

    # Genuine sinusoidal corrugated metal awning roof!
    parts.append(make_corrugated_sheet("Ship_CorrugRoof", 3.92, 2.24, 2.56, 2.74, m_corrug, ridges=22, amp=0.022, thick=0.020))

    # Smart Parcel Locker Bank (left/center-left: X in [-1.58, +0.46], Y around +0.46)
    lk_x = -0.56
    lk_y = 0.46
    parts.append(make_bevel_box("Ship_LockerCabinet", (lk_x, lk_y, 1.09), (2.06, 0.56, 2.02), m_locker_body, bevel=0.020))
    parts.append(make_bevel_box("Ship_LockerTopCap", (lk_x, lk_y - 0.02, 2.12), (2.10, 0.62, 0.07), m_steel_navy, bevel=0.014))
    parts.append(make_bevel_box("Ship_LockerKick", (lk_x, lk_y - 0.01, 0.12), (2.02, 0.52, 0.08), m_steel_dark, bevel=0.008))

    # 12 recessed beveled locker doors (left bay 2x4 = 8 doors, right bay 1x4 = 4 doors; center kiosk column!)
    door_cols = [
        (-1.32, 0.44, [0.36, 0.36, 0.44, 0.52]),  # Col 0 (4 doors)
        (-0.82, 0.44, [0.36, 0.36, 0.44, 0.52]),  # Col 1 (4 doors)
        (0.20,  0.44, [0.36, 0.36, 0.44, 0.52]),  # Col 3 (4 doors)
    ]
    door_idx = 0
    for dx, dw, heights in door_cols:
        z_cur = 0.22
        for dh in heights:
            zc = z_cur + dh * 0.5
            mat_d = m_locker_accent if door_idx in (1, 5, 10) else m_locker_door
            parts.append(make_bevel_box(f"Ship_Door_{door_idx}", (dx, lk_y - 0.285, zc),
                                        (dw - 0.028, 0.032, dh - 0.026), mat_d, bevel=0.008))
            # Recessed latch handle + small metallic number badge plate
            parts.append(make_bevel_box(f"Ship_DoorHandle_{door_idx}", (dx + dw * 0.34, lk_y - 0.305, zc),
                                        (0.024, 0.018, 0.085), m_chrome, bevel=0.004))
            parts.append(make_bevel_box(f"Ship_DoorNum_{door_idx}", (dx - dw * 0.28, lk_y - 0.302, zc + dh * 0.30),
                                        (0.075, 0.010, 0.036), m_steel_dark, bevel=0.002))
            z_cur += dh + 0.018
            door_idx += 1

    # Central Control Kiosk Column (X = -0.31) with glowing cyan touchscreen + barcode scanner + shelf!
    kx = -0.31
    parts.append(make_bevel_box("Ship_KioskBezel", (kx, lk_y - 0.285, 1.48), (0.44, 0.04, 0.50), m_steel_dark, bevel=0.010))
    parts.append(make_uv_quad_box("Ship_TouchScreen", (kx, lk_y - 0.308, 1.49), (0.36, 0.012, 0.40), m_screen, face_axis="-Y"))
    # Barcode scanner recess + red laser glow + payment keypad + stainless pickup shelf
    parts.append(make_bevel_box("Ship_ScannerRec", (kx, lk_y - 0.288, 1.08), (0.28, 0.04, 0.16), m_steel_dark, bevel=0.008))
    parts.append(make_bevel_box("Ship_ScannerLaser", (kx, lk_y - 0.308, 1.08), (0.14, 0.012, 0.022), m_red_glow, bevel=0.003))
    parts.append(make_bevel_box("Ship_Shelf", (kx, lk_y - 0.39, 0.88), (0.44, 0.22, 0.032), m_chrome, bevel=0.006))
    parts.append(make_bevel_box("Ship_KioskLowDoor", (kx, lk_y - 0.285, 0.50), (0.42, 0.032, 0.56), m_locker_door, bevel=0.008))

    # Wooden Euro-Pallet (right side: X = +1.10, Y = +0.26) stacked with 6 cardboard shipping boxes!
    px, py = 1.10, 0.24
    # Pallet runners (3 timber blocks) + 6 slatted top deck boards
    for rx_off in (-0.44, 0.0, 0.44):
        parts.append(make_bevel_box(f"Ship_PalRun_{rx_off:.2f}", (px + rx_off, py, 0.125),
                                    (0.11, 0.84, 0.09), m_wood, bevel=0.006))
    for bi in range(6):
        by_off = -0.35 + bi * 0.14
        parts.append(make_bevel_box(f"Ship_PalSlat_{bi}", (px, py + by_off, 0.185),
                                    (1.04, 0.11, 0.026), m_wood, bevel=0.004))

    # 6 Stacked beveled cardboard shipping boxes w/ tan tape strips & crisp white barcode labels!
    box_specs = [
        # (x, y, z_bot, w, d, h, yaw_deg)
        (px - 0.22, py + 0.12, 0.198, 0.50, 0.44, 0.38,  4.0),
        (px + 0.26, py + 0.08, 0.198, 0.44, 0.48, 0.34, -5.0),
        (px - 0.18, py - 0.24, 0.198, 0.42, 0.34, 0.30,  7.0),
        (px + 0.24, py - 0.26, 0.198, 0.38, 0.30, 0.28, -3.0),
        (px - 0.18, py + 0.08, 0.578, 0.44, 0.38, 0.32, -8.0),
        (px + 0.22, py + 0.06, 0.538, 0.36, 0.34, 0.26, 10.0),
    ]
    for bi, (bx, by, zb, bw, bd, bh, yaw_d) in enumerate(box_specs):
        rot_b = (0.0, 0.0, math.radians(yaw_d))
        zc = zb + bh * 0.5
        parts.append(make_bevel_box(f"Ship_Box_{bi}", (bx, by, zc), (bw, bd, bh), m_cardboard, bevel=0.012, rot=rot_b))
        # Packing tape strip across top & down front
        parts.append(make_bevel_box(f"Ship_TapeTop_{bi}", (bx, by, zb + bh + 0.002),
                                    (0.065, bd * 0.98, 0.006), m_tape, bevel=0.001, rot=rot_b))
        # Crisp white shipping label decal on front & top!
        cy_f = -bd * 0.5 - 0.004
        ca, sa = math.cos(rot_b[2]), math.sin(rot_b[2])
        lx = bx - sa * cy_f
        ly = by + ca * cy_f
        parts.append(make_uv_quad_box(f"Ship_LabelF_{bi}", (lx, ly, zc + 0.02),
                                      (min(0.18, bw * 0.44), 0.008, min(0.14, bh * 0.44)),
                                      m_label, face_axis="-Y", rot=rot_b))

    # Leaning Red Steel Hand-Truck / Dolly beside pallet (X = +1.56, Y = -0.35, angled naturally!)
    dx0, dy0 = 1.48, -0.44
    tilt = math.radians(-16.0)
    # 2 side tubular rails
    for sx in (-0.18, 0.18):
        p0 = Vector((dx0 + sx, dy0 - 0.04, 0.14))
        p1 = Vector((dx0 + sx, dy0 + 0.30, 1.24))
        parts.append(make_cylinder(f"Ship_DollyRail_{sx:.2f}", p0, p1, 0.017, m_dolly_red, segs=10))
        # Curved handle grips at top
        parts.append(make_cylinder(f"Ship_DollyGrip_{sx:.2f}", p1, p1 + Vector((0, 0.14, -0.04)), 0.021, m_black, segs=10))
    # 4 horizontal cross-ribs
    for ci, t_h in enumerate([0.18, 0.44, 0.70, 0.96]):
        p_l = Vector((dx0 - 0.18, dy0 - 0.04 + 0.34 * t_h, 0.14 + 1.10 * t_h))
        p_r = Vector((dx0 + 0.18, dy0 - 0.04 + 0.34 * t_h, 0.14 + 1.10 * t_h))
        parts.append(make_cylinder(f"Ship_DollyCross_{ci}", p_l, p_r, 0.013, m_dolly_red, segs=8))
    # Beveled steel toe-plate resting near pad
    parts.append(make_bevel_box("Ship_DollyToe", (dx0, dy0 - 0.16, 0.115), (0.44, 0.28, 0.018),
                                m_dolly_red, bevel=0.005, rot=(tilt, 0.0, 0.0)))
    # Axle + 2 chunky rubber wheels
    parts.append(make_cylinder("Ship_DollyAxle", (dx0 - 0.25, dy0 + 0.06, 0.18), (dx0 + 0.25, dy0 + 0.06, 0.18),
                               0.012, m_chrome, segs=10))
    for sx in (-0.23, 0.23):
        parts.append(make_cylinder(f"Ship_DollyWheel_{sx:.2f}",
                                   (dx0 + sx - 0.028, dy0 + 0.06, 0.18), (dx0 + sx + 0.028, dy0 + 0.06, 0.18),
                                   0.10, m_rubber, segs=16, bevel_caps=0.012))
        parts.append(make_cylinder(f"Ship_DollyHub_{sx:.2f}",
                                   (dx0 + sx - 0.032, dy0 + 0.06, 0.18), (dx0 + sx + 0.032, dy0 + 0.06, 0.18),
                                   0.045, m_dolly_red, segs=12))

    # 2 Yellow/Black Safety Steel Bollard Posts guarding front corners
    for sx in (-1.74, 1.74):
        bx_p, by_p = sx, -1.04
        parts.append(make_cylinder(f"Ship_BolBase_{sx:.1f}", (bx_p, by_p, 0.08), (bx_p, by_p, 0.11), 0.10, m_steel_dark, segs=14))
        parts.append(make_cylinder(f"Ship_BolPost_{sx:.1f}", (bx_p, by_p, 0.11), (bx_p, by_p, 0.90), 0.068, m_yellow, segs=16, bevel_caps=0.022))
        parts.append(make_cylinder(f"Ship_BolBand1_{sx:.1f}", (bx_p, by_p, 0.66), (bx_p, by_p, 0.74), 0.071, m_black, segs=16))
        parts.append(make_cylinder(f"Ship_BolBand2_{sx:.1f}", (bx_p, by_p, 0.44), (bx_p, by_p, 0.52), 0.071, m_black, segs=16))

    return finalize_root_asset("ShippingStation", parts, snap_z_zero=True)


def build_trash_zone(m_dump_green, m_lid_black, m_steel_dark, m_stainless, m_recycle_blue,
                     m_white, m_bag_black, m_tie_red, m_cardboard, m_tape, m_rubber):
    """TrashZone (~3.20m W x 1.50m D x 1.45m H), front faces -Y (Godot +Z)."""
    parts = []
    # 1. City Green Wheeled Steel Dumpster (centered X = -0.62, Y = +0.06, W=1.48, D=0.96, H=1.38)
    dx, dy = -0.62, 0.06
    parts.append(make_bevel_box("Trash_DumpBody", (dx, dy, 0.74), (1.46, 0.94, 1.12), m_dump_green, bevel=0.022))
    # Upper rim lip collar
    parts.append(make_bevel_box("Trash_DumpRim", (dx, dy, 1.30), (1.52, 1.00, 0.065), m_dump_green, bevel=0.014))
    # Horizontal & vertical structural steel ribs on front, back & sides!
    for rz in (0.42, 0.74, 1.06):
        parts.append(make_bevel_box(f"Trash_DumpHRib_{rz:.2f}", (dx, dy, rz), (1.49, 0.97, 0.045), m_dump_green, bevel=0.008))
    for rx in (-0.46, 0.0, 0.46):
        parts.append(make_bevel_box(f"Trash_DumpVRib_{rx:.2f}", (dx + rx, dy, 0.74), (0.048, 0.98, 1.04), m_dump_green, bevel=0.008))
    # Side forklift sleeves & front lift bar
    for sx in (-1, 1):
        parts.append(make_bevel_box(f"Trash_ForkPocket_{sx}", (dx + sx * 0.77, dy, 0.56), (0.12, 0.44, 0.16), m_steel_dark, bevel=0.012))
    parts.append(make_cylinder("Trash_FrontBar", (dx - 0.62, dy - 0.51, 0.98), (dx + 0.62, dy - 0.51, 0.98), 0.018, m_steel_dark, segs=10))
    # Twin hinged ribbed black HDPE lids (right lid slightly propped 6 deg for lived-in urban feel!)
    for li, (lx_off, tilt_d) in enumerate([(-0.37, 0.0), (0.37, 6.5)]):
        lrot = (math.radians(tilt_d), 0.0, 0.0)
        lz = 1.36 + (0.035 if tilt_d > 0 else 0.0)
        parts.append(make_bevel_box(f"Trash_Lid_{li}", (dx + lx_off, dy, lz), (0.71, 0.98, 0.065),
                                    m_lid_black, bevel=0.016, rot=lrot))
        for rx_l in (-0.20, 0.0, 0.20):
            parts.append(make_bevel_box(f"Trash_LidRib_{li}_{rx_l:.1f}", (dx + lx_off + rx_l, dy, lz + 0.035),
                                        (0.06, 0.88, 0.022), m_lid_black, bevel=0.006, rot=lrot))
        # Hinge knuckles at back
        parts.append(make_cylinder(f"Trash_Hinge_{li}", (dx + lx_off - 0.26, dy + 0.49, 1.32),
                                   (dx + lx_off + 0.26, dy + 0.49, 1.32), 0.022, m_steel_dark, segs=10))
    # 4 heavy swivel caster brackets + rubber wheels resting cleanly at Z=0
    for sx in (-0.58, 0.58):
        for sy in (-0.34, 0.34):
            parts.append(make_bevel_box(f"Trash_CastBrk_{sx:.1f}_{sy:.1f}", (dx + sx, dy + sy, 0.14),
                                        (0.08, 0.09, 0.10), m_steel_dark, bevel=0.008))
            parts.append(make_cylinder(f"Trash_Wheel_{sx:.1f}_{sy:.1f}",
                                       (dx + sx - 0.028, dy + sy, 0.085), (dx + sx + 0.028, dy + sy, 0.085),
                                       0.085, m_rubber, segs=16, bevel_caps=0.010))

    # 2. Brushed Stainless-Steel Urban Trash Bin with Arched Hood (X = +0.52, Y = +0.02)
    tx, ty = 0.52, 0.02
    parts.append(make_cylinder("Trash_SSBase", (tx, ty, 0.0), (tx, ty, 0.06), 0.24, m_steel_dark, segs=22, bevel_caps=0.008))
    parts.append(make_cylinder("Trash_SSBody", (tx, ty, 0.06), (tx, ty, 0.78), 0.225, m_stainless, segs=24, bevel_caps=0.010))
    # Recessed dark chute opening neck + twin support posts + arched domed rain hood
    parts.append(make_cylinder("Trash_SSNeck", (tx, ty, 0.78), (tx, ty, 0.96), 0.185, m_steel_dark, segs=20))
    for sx in (-1, 1):
        parts.append(make_bevel_box(f"Trash_SSPost_{sx}", (tx + sx * 0.20, ty, 0.87), (0.04, 0.09, 0.20), m_stainless, bevel=0.008))
    # Arched hood roof
    hood_prof = [(0.245, 0.0), (0.245, 0.04), (0.21, 0.11), (0.14, 0.16), (0.05, 0.185), (0.0, 0.19)]
    parts.append(make_lathe("Trash_SSHood", hood_prof, m_stainless, segs=24, center=(tx, ty, 0.96), cap_top=False))
    parts.append(make_cylinder("Trash_SSTopBand", (tx, ty, 0.75), (tx, ty, 0.79), 0.232, m_steel_dark, segs=24))

    # 3. Blue Wheeled Recycling Bin (X = +1.14, Y = +0.06)
    rx0, ry0 = 1.14, 0.06
    parts.append(make_bevel_box("Trash_RecBody", (rx0, ry0, 0.49), (0.48, 0.52, 0.88), m_recycle_blue, bevel=0.024))
    parts.append(make_bevel_box("Trash_RecRim", (rx0, ry0, 0.94), (0.52, 0.56, 0.055), m_recycle_blue, bevel=0.014))
    parts.append(make_bevel_box("Trash_RecLid", (rx0, ry0, 0.99), (0.53, 0.57, 0.065), m_recycle_blue, bevel=0.020,
                                rot=(0.06, 0.0, 0.0)))
    parts.append(make_cylinder("Trash_RecHandle", (rx0 - 0.22, ry0 + 0.30, 0.95), (rx0 + 0.22, ry0 + 0.30, 0.95),
                               0.016, m_steel_dark, segs=10))
    # White recycling badge panel on front
    parts.append(make_bevel_box("Trash_RecBadge", (rx0, ry0 - 0.265, 0.62), (0.22, 0.012, 0.22), m_white, bevel=0.004))
    for sx in (-0.23, 0.23):
        parts.append(make_cylinder(f"Trash_RecWheel_{sx:.2f}",
                                   (rx0 + sx - 0.025, ry0 + 0.22, 0.10), (rx0 + sx + 0.025, ry0 + 0.22, 0.10),
                                   0.10, m_rubber, segs=16, bevel_caps=0.010))

    # 4. 3 Sculpted Cinched Black Trash Bags neatly grouped beside dumpster!
    parts.extend(make_sculpted_trash_bag("Trash_Bag_1", (-0.12, -0.50, 0.0), 0.24, 0.58, m_bag_black, m_tie_red, seed=41))
    parts.extend(make_sculpted_trash_bag("Trash_Bag_2", (0.24, -0.44, 0.0), 0.21, 0.50, m_bag_black, m_tie_red, seed=53))
    parts.extend(make_sculpted_trash_bag("Trash_Bag_3", (-1.42, -0.34, 0.0), 0.23, 0.54, m_bag_black, m_tie_red, seed=67))

    # 5. Neatly Folded Flattened Cardboard Boxes leaning beside the blue recycling bin!
    for fi in range(4):
        fx = 1.44 + fi * 0.026
        parts.append(make_bevel_box(f"Trash_FlatCard_{fi}", (fx, 0.04, 0.34), (0.020, 0.58, 0.66),
                                    m_cardboard, bevel=0.004, rot=(0.0, math.radians(-11.0), math.radians(fi * 2 - 3))))
    # Twine strap around cardboard bundle
    parts.append(make_bevel_box("Trash_CardStrap", (1.48, 0.04, 0.34), (0.12, 0.60, 0.024),
                                m_tape, bevel=0.004, rot=(0.0, math.radians(-11.0), 0.0)))

    return finalize_root_asset("TrashZone", parts, snap_z_zero=True)


def build_street_lamp_modern(m_iron, m_iron_acc, m_glass_clear, m_bulb_warm):
    """StreetLampModern (~5.20m H), gooseneck arm reaches toward -Y (Godot +Z)."""
    parts = []
    # Stepped ornamental cast-iron base plinth (Z in [0, 0.84])
    plinth_prof = [
        (0.24, 0.00), (0.24, 0.07), (0.21, 0.11), (0.20, 0.14),
        (0.18, 0.58), (0.20, 0.62), (0.17, 0.68), (0.13, 0.78), (0.10, 0.86)
    ]
    parts.append(make_lathe("Lamp_Plinth", plinth_prof, m_iron, segs=8, cap_bottom=True, cap_top=True, split_angle_deg=35.0))

    # Tapered 16-fluted cast-iron pole (Z in [0.84, 4.35])
    pole_pts = [(Vector((0.0, 0.0, 0.84 + (t / 12.0) * 3.55)), 0.095 * (1.0 - 0.38 * (t / 12.0))) for t in range(13)]
    parts.append(make_tube_along_points("Lamp_FlutedShaft", pole_pts, m_iron, segs=32, flute_amp=0.045, flute_freq=16))

    # Decorative collar rings + finial cap on top of pole
    for rz, rr in [(0.86, 0.118), (2.45, 0.098), (4.30, 0.088)]:
        parts.append(make_cylinder(f"Lamp_Collar_{rz:.2f}", (0, 0, rz - 0.03), (0, 0, rz + 0.03),
                                   rr, m_iron_acc, segs=18, bevel_caps=0.012))
    # Gracefully sweeping gooseneck curved arm extending toward -Y (Godot +Z)
    arm_curve = eval_cubic_bezier(
        Vector((0.0, 0.0, 4.32)),
        Vector((0.0, -0.05, 5.18)),
        Vector((0.0, -0.92, 5.32)),
        Vector((0.0, -1.24, 4.86)),
        steps=14,
    )
    arm_pts = [(p, 0.056 * (1.0 - 0.42 * t)) for t, p in arm_curve]
    parts.append(make_tube_along_points("Lamp_Gooseneck", arm_pts, m_iron, segs=14))

    # Ornamental curved scroll support brace under gooseneck
    brace_curve = eval_cubic_bezier(
        Vector((0.0, -0.04, 3.85)),
        Vector((0.0, -0.25, 4.48)),
        Vector((0.0, -0.58, 4.78)),
        Vector((0.0, -0.82, 4.98)),
        steps=10,
    )
    parts.append(make_tube_along_points("Lamp_Brace", [(p, 0.016) for _, p in brace_curve], m_iron_acc, segs=8))
    # Decorative scroll ring inside brace
    sc_pts = [(Vector((0.0, -0.26 + math.cos(i/16*6.28)*0.11, 4.48 + math.sin(i/16*6.28)*0.11)), 0.012) for i in range(17)]
    parts.append(make_tube_along_points("Lamp_Scroll", sc_pts, m_iron_acc, segs=8, cap_ends=False))

    # Detailed Luminaire Head at (0.0, -1.24, 4.86): stepped hood + clear glass diffuser + glowing warm LED bulb!
    hx, hy, hz = 0.0, -1.24, 4.86
    hood_prof = [
        (0.055, 0.06), (0.08, 0.02), (0.24, -0.05), (0.28, -0.10),
        (0.26, -0.12), (0.19, -0.12)
    ]
    parts.append(make_lathe("Lamp_Hood", hood_prof, m_iron, segs=22, center=(hx, hy, hz), split_angle_deg=42.0))
    # Glass diffuser dome
    glass_prof = [(0.19, -0.12), (0.17, -0.24), (0.12, -0.34), (0.04, -0.38), (0.0, -0.39)]
    parts.append(make_lathe("Lamp_Glass", glass_prof, m_glass_clear, segs=20, center=(hx, hy, hz), cap_top=False))
    # Glowing warm-amber LED element inside glass!
    bm_b = bmesh.new()
    bmesh.ops.create_icosphere(bm_b, subdivisions=2, radius=0.088)
    for v in bm_b.verts:
        v.co.z *= 1.35
    mb = bpy.data.meshes.new("Lamp_Bulb")
    bm_b.to_mesh(mb); bm_b.free()
    parts.append(link_mesh_obj("Lamp_Bulb", mb, m_bulb_warm, loc=(hx, hy, hz - 0.22), smooth=True))
    # 4 thin ornamental cage ribs around glass lens
    for ri in range(4):
        ang = ri * math.pi * 0.5 + math.pi * 0.25
        ca, sa = math.cos(ang), math.sin(ang)
        r_pts = [
            (Vector((hx + ca * 0.21, hy + sa * 0.21, hz - 0.11)), 0.008),
            (Vector((hx + ca * 0.18, hy + sa * 0.18, hz - 0.25)), 0.008),
            (Vector((hx + ca * 0.08, hy + sa * 0.08, hz - 0.37)), 0.008),
            (Vector((hx, hy, hz - 0.40)), 0.010),
        ]
        parts.append(make_tube_along_points(f"Lamp_CageRib_{ri}", r_pts, m_iron, segs=6))

    return finalize_root_asset("StreetLampModern", parts, snap_z_zero=True)


def build_park_bench(m_wood, m_iron, m_brass):
    """ParkBench (~1.82m W x 0.66m D x 0.84m H), front faces -Y (Godot +Z)."""
    parts = []
    # 2 Sculpted Curved Cast-Iron End Frames (X = +-0.76) + center under-seat support (X = 0.0)
    for sx in (-0.76, 0.76):
        # Swept front leg + scrolled armrest + curving backrest upright
        front_leg = eval_cubic_bezier(
            Vector((sx, -0.26, 0.02)), Vector((sx, -0.24, 0.22)),
            Vector((sx, -0.22, 0.44)), Vector((sx, -0.24, 0.62)), steps=8
        )
        parts.append(make_tube_along_points(f"Bench_FLeg_{sx:.2f}", [(p, 0.022) for _, p in front_leg], m_iron, segs=10))
        # Armrest curve connecting front upright to backrest
        arm_curve = eval_cubic_bezier(
            Vector((sx, -0.26, 0.62)), Vector((sx, -0.10, 0.65)),
            Vector((sx, 0.12, 0.64)), Vector((sx, 0.22, 0.60)), steps=8
        )
        parts.append(make_tube_along_points(f"Bench_Arm_{sx:.2f}", [(p, 0.022) for _, p in arm_curve], m_iron, segs=10))
        # Swept rear leg continuing smoothly up into angled ergonomic backrest spine
        rear_leg = eval_cubic_bezier(
            Vector((sx, 0.28, 0.02)), Vector((sx, 0.20, 0.24)),
            Vector((sx, 0.18, 0.46)), Vector((sx, 0.31, 0.83)), steps=10
        )
        parts.append(make_tube_along_points(f"Bench_RLeg_{sx:.2f}", [(p, 0.023) for _, p in rear_leg], m_iron, segs=10))
        # Curved seat cradle bar + ornamental side scroll bar + bolted foot pads
        seat_bar = eval_cubic_bezier(
            Vector((sx, -0.24, 0.43)), Vector((sx, -0.06, 0.41)),
            Vector((sx, 0.10, 0.40)), Vector((sx, 0.20, 0.43)), steps=6
        )
        parts.append(make_tube_along_points(f"Bench_SeatBar_{sx:.2f}", [(p, 0.020) for _, p in seat_bar], m_iron, segs=10))
        parts.append(make_cylinder(f"Bench_SideBrace_{sx:.2f}", (sx, -0.24, 0.20), (sx, 0.23, 0.20), 0.015, m_iron, segs=8))
        for fy in (-0.26, 0.28):
            parts.append(make_bevel_box(f"Bench_Foot_{sx:.2f}_{fy:.2f}", (sx, fy, 0.015), (0.08, 0.11, 0.03), m_iron, bevel=0.006))

    # Center cast-iron under-support rib & diagonal tie rods
    center_cradle = [
        (Vector((0.0, -0.22, 0.42)), 0.016), (Vector((0.0, 0.0, 0.40)), 0.016),
        (Vector((0.0, 0.19, 0.43)), 0.016), (Vector((0.0, 0.30, 0.80)), 0.016)
    ]
    parts.append(make_tube_along_points("Bench_CenterRib", center_cradle, m_iron, segs=8))
    parts.append(make_cylinder("Bench_TieBar", (-0.76, 0.0, 0.24), (0.76, 0.0, 0.24), 0.013, m_iron, segs=8))

    # 6 Beveled Warm Wooden Slats (3 contoured seat slats + 3 angled backrest slats) + brass bolts!
    slat_specs = [
        # (y, z, pitch_deg)
        (-0.20, 0.455, -8.0),   # Seat front
        (-0.05, 0.435,  0.0),   # Seat mid
        (0.10,  0.432,  5.0),   # Seat back
        (0.21,  0.545, 72.0),   # Backrest low
        (0.255, 0.675, 72.0),   # Backrest mid
        (0.30,  0.805, 72.0),   # Backrest top
    ]
    for si, (sy, sz, pitch) in enumerate(slat_specs):
        rot_s = (math.radians(pitch), 0.0, 0.0)
        parts.append(make_bevel_box(f"Bench_Slat_{si}", (0.0, sy, sz), (1.82, 0.125, 0.034),
                                    m_wood, bevel=0.010, rot=rot_s, uv_scale=0.65))
        # Carriage bolts over iron frames
        for sx in (-0.76, 0.0, 0.76):
            by_off = -0.018 if pitch > 45 else 0.0
            bz_off = 0.0 if pitch > 45 else 0.018
            parts.append(make_bevel_box(f"Bench_Bolt_{si}_{sx:.2f}", (sx, sy + by_off, sz + bz_off),
                                        (0.022, 0.018, 0.014), m_brass, bevel=0.005, rot=rot_s))

    return finalize_root_asset("ParkBench", parts, snap_z_zero=True)


def build_vending_machine(m_body_white, m_accent_blue, m_dark, m_chrome, m_glass,
                          m_header, m_lit_back, m_led_red, m_led_blue, m_led_cyan, can_mats):
    """VendingMachine (~1.16m W x 0.78m D x 2.06m H), front faces -Y (Godot +Z)."""
    parts = []
    # 4 adjustable leveling feet touching Z=0
    for sx in (-0.48, 0.48):
        for sy in (-0.30, 0.30):
            parts.append(make_cylinder(f"Vend_Foot_{sx:.2f}_{sy:.2f}", (sx, sy, 0.0), (sx, sy, 0.06),
                                       0.042, m_dark, segs=12, bevel_caps=0.006))

    # Main beveled enameled cabinet shell (split around recessed display & pickup bay!)
    parts.append(make_bevel_box("Vend_BackMain", (0.0, 0.06, 1.05), (1.16, 0.64, 1.98), m_body_white, bevel=0.024))
    # Side cobalt-blue accent trim frames
    for sx in (-1, 1):
        parts.append(make_bevel_box(f"Vend_SideBezel_{sx}", (sx * 0.545, -0.31, 1.05), (0.075, 0.14, 1.96),
                                    m_accent_blue, bevel=0.016))
    # Top glowing illuminated curved header light-box banner!
    parts.append(make_bevel_box("Vend_TopCap", (0.0, -0.28, 1.92), (1.14, 0.22, 0.28), m_accent_blue, bevel=0.022))
    parts.append(make_uv_quad_box("Vend_HeaderBanner", (0.0, -0.395, 1.92), (0.98, 0.016, 0.21), m_header, face_axis="-Y"))

    # Recessed illuminated drink showcase bay (Z in [1.02, 1.76], Y in [-0.36, -0.18])
    parts.append(make_bevel_box("Vend_DisplayBack", (0.0, -0.17, 1.40), (0.96, 0.04, 0.76), m_lit_back, bevel=0.004))
    # 3 shelves with 6 colorful 3D drink cans & PET bottles per row = 18 drinks!
    shelf_zs = [1.54, 1.32, 1.10]
    for ri, sz in enumerate(shelf_zs):
        parts.append(make_bevel_box(f"Vend_Shelf_{ri}", (0.0, -0.26, sz - 0.015), (0.94, 0.18, 0.022), m_chrome, bevel=0.004))
        # Glowing COLD/HOT indicator bar + 6 selection buttons along front shelf rail
        bar_mat = m_led_blue if ri < 2 else m_led_red
        parts.append(make_bevel_box(f"Vend_TempBar_{ri}", (0.0, -0.352, sz - 0.025), (0.90, 0.012, 0.014), bar_mat, bevel=0.002))
        for ci in range(6):
            cx = -0.38 + ci * 0.152
            cmat = can_mats[(ri * 6 + ci) % len(can_mats)]
            if ri == 1 and ci % 2 == 0:
                # PET Bottle shape
                parts.append(make_cylinder(f"Vend_Bot_{ri}_{ci}", (cx, -0.26, sz), (cx, -0.26, sz + 0.13), 0.030, cmat, segs=12))
                parts.append(make_cylinder(f"Vend_BotNeck_{ri}_{ci}", (cx, -0.26, sz + 0.13), (cx, -0.26, sz + 0.17), 0.028, cmat, r2=0.012, segs=12))
                parts.append(make_cylinder(f"Vend_BotCap_{ri}_{ci}", (cx, -0.26, sz + 0.17), (cx, -0.26, sz + 0.185), 0.014, m_body_white, segs=10))
            else:
                # Aluminum Beverage Can
                parts.append(make_cylinder(f"Vend_Can_{ri}_{ci}", (cx, -0.26, sz), (cx, -0.26, sz + 0.135), 0.031, cmat, segs=14, bevel_caps=0.005))
                parts.append(make_cylinder(f"Vend_CanTop_{ri}_{ci}", (cx, -0.26, sz + 0.134), (cx, -0.26, sz + 0.142), 0.027, m_chrome, segs=12))
            # Illuminated round selection push button
            parts.append(make_bevel_box(f"Vend_Btn_{ri}_{ci}", (cx, -0.356, sz - 0.048), (0.055, 0.016, 0.026), m_body_white, bevel=0.004))

    # Clear glossy front showcase glass pane (set slightly translucent & glossy so cans pop clearly inside!)
    parts.append(make_bevel_box("Vend_GlassPane", (0.0, -0.368, 1.40), (0.98, 0.012, 0.76), m_glass, bevel=0.004))

    # Middle Control Strip (Z in [0.64, 1.00]): Coin slot, bill acceptor, glowing LED price display, return lever!
    parts.append(make_bevel_box("Vend_MidPanel", (0.0, -0.32, 0.82), (1.02, 0.14, 0.36), m_body_white, bevel=0.014))
    # Right side payment module (black bezel)
    parts.append(make_bevel_box("Vend_PayBox", (0.28, -0.39, 0.84), (0.34, 0.04, 0.28), m_dark, bevel=0.008))
    parts.append(make_bevel_box("Vend_PriceLED", (0.28, -0.412, 0.92), (0.14, 0.010, 0.042), m_led_red, bevel=0.002))
    parts.append(make_bevel_box("Vend_BillSlot", (0.21, -0.412, 0.83), (0.10, 0.014, 0.036), m_chrome, bevel=0.003))
    parts.append(make_cylinder("Vend_CoinSlot", (0.36, -0.408, 0.85), (0.36, -0.422, 0.85), 0.026, m_chrome, segs=12))
    parts.append(make_bevel_box("Vend_CoinReturn", (0.28, -0.405, 0.74), (0.11, 0.028, 0.065), m_dark, bevel=0.006))
    # Left glowing graphic plate
    parts.append(make_bevel_box("Vend_LogoBadge", (-0.22, -0.392, 0.84), (0.44, 0.018, 0.18), m_accent_blue, bevel=0.006))
    parts.append(make_bevel_box("Vend_GlowStrip", (-0.22, -0.402, 0.84), (0.36, 0.010, 0.036), m_led_cyan, bevel=0.002))

    # Lower Recessed Pickup Flap Bay (Z in [0.16, 0.62])
    parts.append(make_bevel_box("Vend_LowFrontL", (-0.43, -0.32, 0.35), (0.16, 0.14, 0.58), m_body_white, bevel=0.010))
    parts.append(make_bevel_box("Vend_LowFrontR", (0.43, -0.32, 0.35), (0.16, 0.14, 0.58), m_body_white, bevel=0.010))
    parts.append(make_bevel_box("Vend_LowKick", (0.0, -0.32, 0.14), (1.02, 0.14, 0.16), m_dark, bevel=0.010))
    parts.append(make_bevel_box("Vend_PickupBin", (0.0, -0.24, 0.40), (0.72, 0.16, 0.36), m_dark, bevel=0.008))
    # Pivoted brushed-steel push flap door angled slightly inward
    parts.append(make_bevel_box("Vend_PickupFlap", (0.0, -0.355, 0.43), (0.68, 0.024, 0.24),
                                m_chrome, bevel=0.008, rot=(0.14, 0.0, 0.0)))

    return finalize_root_asset("VendingMachine", parts, snap_z_zero=True)


def build_bistro_table_set(m_wood, m_iron, m_brass, m_umbrella, m_alu, m_ceramic, m_coffee):
    """BistroTableSet (~1.92m diameter canopy x 2.45m H): round wood café table, 2 sculpted chairs, striped umbrella."""
    parts = []
    # 1. Round Wood-Top Café Table (dia 0.84m, H=0.75m) + brass rim band + cast-iron fluted pedestal & 4 scrolled feet
    parts.append(make_cylinder("Bistro_TableTop", (0, 0, 0.712), (0, 0, 0.752), 0.42, m_wood, segs=28, bevel_caps=0.012, uv_scale=1.2))
    parts.append(make_cylinder("Bistro_BrassRim", (0, 0, 0.716), (0, 0, 0.748), 0.425, m_brass, segs=28))
    parts.append(make_cylinder("Bistro_Pedestal", (0, 0, 0.12), (0, 0, 0.715), 0.042, m_iron, r2=0.036, segs=16))
    parts.append(make_cylinder("Bistro_PedHub", (0, 0, 0.06), (0, 0, 0.18), 0.075, m_iron, r2=0.055, segs=16, bevel_caps=0.010))
    # 4 gracefully arched scrolled iron tripod/quad feet resting at Z=0
    for fi in range(4):
        ang = fi * math.pi * 0.5 + math.pi * 0.25
        ca, sa = math.cos(ang), math.sin(ang)
        f_curve = eval_cubic_bezier(
            Vector((ca * 0.05, sa * 0.05, 0.15)),
            Vector((ca * 0.16, sa * 0.16, 0.14)),
            Vector((ca * 0.26, sa * 0.26, 0.04)),
            Vector((ca * 0.32, sa * 0.32, 0.018)),
            steps=7,
        )
        parts.append(make_tube_along_points(f"Bistro_Foot_{fi}", [(p, 0.018) for _, p in f_curve], m_iron, segs=8))

    # 2 cute ceramic espresso/coffee cups & saucers resting on tabletop!
    for ci, (cx, cy) in enumerate([(-0.18, -0.10), (0.19, 0.09)]):
        parts.append(make_cylinder(f"Bistro_Saucer_{ci}", (cx, cy, 0.752), (cx, cy, 0.764), 0.068, m_ceramic, r2=0.076, segs=16))
        parts.append(make_cylinder(f"Bistro_Cup_{ci}", (cx, cy, 0.762), (cx, cy, 0.832), 0.034, m_ceramic, r2=0.042, segs=16, bevel_caps=0.005))
        parts.append(make_cylinder(f"Bistro_Coffee_{ci}", (cx, cy, 0.822), (cx, cy, 0.828), 0.036, m_coffee, segs=14))

    # 2. 2 Sculpted Bistro Café Chairs opposite each other (slightly naturally angled!)
    chair_configs = [(-0.66, -0.06, math.radians(-10.0)), (0.66, 0.08, math.radians(172.0))]
    for ci, (chx, chy, ch_yaw) in enumerate(chair_configs):
        ca, sa = math.cos(ch_yaw), math.sin(ch_yaw)

        def loc_to_w(lx, ly, lz):
            return Vector((chx + lx * ca - ly * sa, chy + lx * sa + ly * ca, lz))

        # Round beveled bentwood seat (dia 0.40m at Z=0.46)
        parts.append(make_cylinder(f"Bistro_ChSeat_{ci}", loc_to_w(0, 0, 0.44), loc_to_w(0, 0, 0.475),
                                   0.205, m_wood, segs=22, bevel_caps=0.008))
        # Circular under-seat iron ring + 4 gracefully splayed tubular legs
        ring_p = [(loc_to_w(math.cos(k/16*6.28)*0.17, math.sin(k/16*6.28)*0.17, 0.42), 0.011) for k in range(17)]
        parts.append(make_tube_along_points(f"Bistro_ChRing_{ci}", ring_p, m_iron, segs=8, cap_ends=False))
        for li, (lx0, ly0, lx1, ly1) in enumerate([
            (0.14, 0.12, 0.19, 0.16), (0.14, -0.12, 0.19, -0.16),
            (-0.14, 0.12, -0.20, 0.16), (-0.14, -0.12, -0.20, -0.16),
        ]):
            parts.append(make_cylinder(f"Bistro_ChLeg_{ci}_{li}", loc_to_w(lx1, ly1, 0.005), loc_to_w(lx0, ly0, 0.44),
                                       0.013, m_iron, segs=8))
        # Graceful arched Parisian bistro backrest hoop + 3 curved vertical spindles!
        hoop_pts = []
        for k in range(13):
            th = (k / 12.0) * math.pi  # 0 to pi
            ly = math.cos(th) * 0.18
            lz = 0.45 + math.sin(th) * 0.42 + (0.04 if 0.2 < k / 12.0 < 0.8 else 0.0)
            lx = -0.17 - (lz - 0.45) * 0.14
            hoop_pts.append((loc_to_w(lx, ly, lz), 0.013))
        parts.append(make_tube_along_points(f"Bistro_ChBack_{ci}", hoop_pts, m_iron, segs=8))
        for sp_y in (-0.085, 0.0, 0.085):
            parts.append(make_cylinder(f"Bistro_ChSpindle_{ci}_{sp_y:.2f}",
                                       loc_to_w(-0.17, sp_y, 0.45), loc_to_w(-0.22, sp_y, 0.84),
                                       0.008, m_iron, segs=6))

    # 3. Angled Striped Canvas Patio Umbrella (tilted gently 6 deg, 8 gored scalloped panels + ribs!)
    tilt_rad = math.radians(6.0)
    # Pole from ground up through table center to Z = 2.42m
    parts.append(make_cylinder("Bistro_UmbPoleLow", (0, 0, 0.10), (0, 0, 1.85), 0.022, m_alu, segs=14))
    pole_top = Vector((0.0, -math.sin(tilt_rad) * 0.62, 1.85 + math.cos(tilt_rad) * 0.62))
    parts.append(make_cylinder("Bistro_UmbPoleTop", (0, 0, 1.85), pole_top, 0.020, m_alu, segs=14))
    parts.append(make_cylinder("Bistro_UmbFinial", pole_top, pole_top + Vector((0, -0.01, 0.07)), 0.032, m_brass, r2=0.010, segs=12))

    # Build 8-gore scalloped umbrella dome in local space, then tilt & move to pole_top!
    bm_u = bmesh.new()
    gores = 8
    sub_per_gore = 4
    n_ang = gores * sub_per_gore
    rad_rings = [0.02, 0.36, 0.72, 0.96, 0.97]
    z_rings = [0.00, -0.10, -0.26, -0.44, -0.56]  # last ring is hanging scalloped valance!
    rings_u = []
    for rk, (rr, zz) in enumerate(zip(rad_rings, z_rings)):
        ring = []
        for ai in range(n_ang):
            th = (ai / n_ang) * 2.0 * math.pi
            # Slight concave sag between umbrella ribs + wavy scalloped valance hem!
            in_gore = (ai % sub_per_gore) / sub_per_gore
            rib_sag = math.sin(in_gore * math.pi)
            r_eff = rr * (1.0 - 0.035 * rib_sag) if rk >= 2 else rr
            z_eff = zz - (0.022 * rib_sag if rk == 3 else (0.048 * rib_sag if rk == 4 else 0.0))
            ring.append(bm_u.verts.new((math.cos(th) * r_eff, math.sin(th) * r_eff, z_eff)))
        rings_u.append(ring)

    uv_u = bm_u.loops.layers.uv.verify()
    for rk in range(len(rings_u) - 1):
        for ai in range(n_ang):
            nai = (ai + 1) % n_ang
            f = bm_u.faces.new((rings_u[rk][ai], rings_u[rk][nai], rings_u[rk + 1][nai], rings_u[rk + 1][ai]))
            # Map u cleanly across 8 gores so 8-stripe awning texture alternates terracotta/cream per gore!
            u0 = ai / n_ang
            u1 = (ai + 1) / n_ang
            v0 = rk / (len(rings_u) - 1)
            v1 = (rk + 1) / (len(rings_u) - 1)
            for loop, uv in zip(f.loops, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]):
                loop[uv_u].uv = uv
    bmesh.ops.recalc_face_normals(bm_u, faces=bm_u.faces)
    mu = bpy.data.meshes.new("Bistro_UmbrellaCanopy")
    bm_u.to_mesh(mu); bm_u.free()
    umb_obj = link_mesh_obj("Bistro_UmbrellaCanopy", mu, m_umbrella, loc=pole_top, rot=(tilt_rad, 0.0, 0.0), smooth=True)
    sol_u = umb_obj.modifiers.new("Thick", 'SOLIDIFY')
    sol_u.thickness = 0.014
    parts.append(umb_obj)

    # 8 Visible underside umbrella ribs + slider hub!
    rot_m = Euler((tilt_rad, 0.0, 0.0), 'XYZ').to_matrix()
    hub_pos = pole_top + rot_m @ Vector((0, 0, -0.34))
    parts.append(make_cylinder("Bistro_UmbHub", hub_pos - Vector((0, 0, 0.04)), hub_pos + Vector((0, 0, 0.04)),
                               0.042, m_iron, segs=12))
    for gi in range(gores):
        th = (gi / gores) * 2.0 * math.pi
        tip = pole_top + rot_m @ Vector((math.cos(th) * 0.94, math.sin(th) * 0.94, -0.45))
        mid = pole_top + rot_m @ Vector((math.cos(th) * 0.48, math.sin(th) * 0.48, -0.18))
        parts.append(make_cylinder(f"Bistro_Rib_{gi}", pole_top + Vector((0, 0, -0.02)), tip, 0.008, m_alu, segs=6))
        parts.append(make_cylinder(f"Bistro_Strut_{gi}", hub_pos, mid, 0.007, m_alu, segs=6))

    return finalize_root_asset("BistroTableSet", parts, snap_z_zero=True)


def build_traffic_light_pole(m_galv, m_housing, m_yellow, m_red_glow, m_amb_glow, m_grn_glow, m_dark):
    """TrafficLightPole (~5.60m H, pole at (0,0,0), cantilever arm along +X to 3.1m, signals face -Y = Godot +Z)."""
    parts = []
    # Heavy bolted base flange + 4 anchor bolts + tapered octagonal galvanized steel pole (Z in [0, 5.56])
    parts.append(make_bevel_box("Traf_BasePl", (0.0, 0.0, 0.03), (0.48, 0.48, 0.06), m_galv, bevel=0.008))
    for sx in (-0.18, 0.18):
        for sy in (-0.18, 0.18):
            parts.append(make_cylinder(f"Traf_Bolt_{sx:.2f}_{sy:.2f}", (sx, sy, 0.05), (sx, sy, 0.11), 0.022, m_dark, segs=6))
    parts.append(make_cylinder("Traf_Pole", (0, 0, 0.06), (0, 0, 5.56), 0.135, m_galv, r2=0.088, segs=8, bevel_caps=0.015))
    parts.append(make_bevel_box("Traf_AccessHatch", (0.0, -0.125, 0.65), (0.12, 0.025, 0.30), m_dark, bevel=0.006))

    # Swept cantilever arm extending +X to X = 3.10m at Z ~ 5.15m
    arm_pts = [
        (Vector((0.06, 0.0, 5.02)), 0.088),
        (Vector((0.85, 0.0, 5.14)), 0.076),
        (Vector((1.95, 0.0, 5.22)), 0.064),
        (Vector((3.10, 0.0, 5.26)), 0.052),
    ]
    parts.append(make_tube_along_points("Traf_Cantilever", arm_pts, m_galv, segs=12))
    parts.append(make_bevel_box("Traf_ArmCollar", (0.12, 0.0, 5.02), (0.14, 0.24, 0.28), m_dark, bevel=0.012))

    def add_signal_head(prefix, cx, cy, cz, horizontal=False):
        # 3-Aspect Signal Box with black backplate, 3 glowing lenses & curved top sun visors!
        if horizontal:
            parts.append(make_bevel_box(f"{prefix}_BackPl", (cx, cy + 0.05, cz), (1.16, 0.03, 0.44), m_dark, bevel=0.008))
            parts.append(make_bevel_box(f"{prefix}_Box", (cx, cy, cz), (1.02, 0.28, 0.34), m_housing, bevel=0.016))
            offsets = [(-0.31, 0.0, m_red_glow), (0.0, 0.0, m_amb_glow), (0.31, 0.0, m_grn_glow)]
        else:
            parts.append(make_bevel_box(f"{prefix}_BackPl", (cx, cy + 0.05, cz), (0.44, 0.03, 1.14), m_dark, bevel=0.008))
            parts.append(make_bevel_box(f"{prefix}_Box", (cx, cy, cz), (0.34, 0.28, 1.00), m_housing, bevel=0.016))
            offsets = [(0.0, 0.30, m_red_glow), (0.0, 0.0, m_amb_glow), (0.0, -0.30, m_grn_glow)]
        for li, (ox, oz, lmat) in enumerate(offsets):
            lx, lz = cx + ox, cz + oz
            # Glowing circular lens facing -Y (Godot +Z)
            parts.append(make_cylinder(f"{prefix}_Lens_{li}", (lx, cy - 0.12, lz), (lx, cy - 0.155, lz), 0.105, lmat, segs=18))
            # Curved sun visor hood over top half of lens
            parts.append(make_bevel_box(f"{prefix}_VisorTop_{li}", (lx, cy - 0.22, lz + 0.10), (0.22, 0.18, 0.022), m_dark, bevel=0.005))
            for sv in (-1, 1):
                parts.append(make_bevel_box(f"{prefix}_VisorSide_{li}_{sv}", (lx + sv * 0.105, cy - 0.20, lz + 0.04),
                                            (0.020, 0.15, 0.13), m_dark, bevel=0.004))

    # Main Overhead Horizontal Signal on Cantilever Arm (X = 2.40, Z = 5.16) + Pole Vertical Signal (X = 0.38, Z = 4.15)
    add_signal_head("Traf_Overhead", 2.40, -0.18, 5.18, horizontal=True)
    parts.append(make_cylinder("Traf_VertBrk", (0.06, 0.0, 4.15), (0.38, -0.06, 4.15), 0.028, m_galv, segs=8))
    add_signal_head("Traf_PoleHead", 0.38, -0.14, 4.15, horizontal=False)

    # Pedestrian Crosswalk Signal Box (Z = 2.55) + Yellow Push-Button Box (Z = 1.15)
    parts.append(make_cylinder("Traf_PedBrk", (0.06, 0.0, 2.55), (0.28, -0.06, 2.55), 0.022, m_galv, segs=8))
    parts.append(make_bevel_box("Traf_PedBox", (0.28, -0.12, 2.55), (0.32, 0.24, 0.36), m_dark, bevel=0.014))
    parts.append(make_bevel_box("Traf_PedLens", (0.28, -0.245, 2.55), (0.22, 0.018, 0.24), m_grn_glow, bevel=0.005))
    parts.append(make_bevel_box("Traf_PedVisor", (0.28, -0.31, 2.68), (0.28, 0.14, 0.022), m_dark, bevel=0.004))
    # Yellow pedestrian push-button box
    parts.append(make_bevel_box("Traf_PushBox", (0.0, -0.16, 1.15), (0.13, 0.08, 0.22), m_yellow, bevel=0.010))
    parts.append(make_cylinder("Traf_PushBtn", (0.0, -0.195, 1.12), (0.0, -0.215, 1.12), 0.026, m_galv, segs=12))

    return finalize_root_asset("TrafficLightPole", parts, snap_z_zero=True)


def build_district_sign_arch(m_conc, m_galv, m_steel_dark, m_hw_green, m_white, m_yellow, m_lamp_glow):
    """
    DistrictSignArch (~10.50m W x 1.20m D x 5.85m H), sign front faces -Y (Godot +Z).
    Leaves 3 crisp flat highway-green sign panels at Blender Y = -0.44m (Godot Z = +0.44m), Z = 5.05m
    so world-builder can mount crisp Vietnamese Label3D text!
    """
    parts = []
    half_span = 4.95
    # Twin beveled concrete pier pedestals + yellow safety stripes
    for sx in (-1, 1):
        px = sx * half_span
        parts.append(make_bevel_box(f"Arch_Pier_{sx}", (px, 0.0, 0.38), (0.72, 1.06, 0.76), m_conc, bevel=0.024))
        parts.append(make_bevel_box(f"Arch_PierCap_{sx}", (px, 0.0, 0.78), (0.78, 1.12, 0.08), m_conc, bevel=0.016))
        parts.append(make_bevel_box(f"Arch_PierStripe_{sx}", (px, -0.535, 0.42), (0.64, 0.015, 0.14), m_yellow, bevel=0.003))

        # Vertical open-lattice steel truss tower (2 vertical main columns + cross struts + X-braces!)
        for sy in (-0.30, 0.30):
            parts.append(make_cylinder(f"Arch_VCol_{sx}_{sy:.1f}", (px, sy, 0.80), (px, sy, 5.62), 0.085, m_galv, segs=12))
            parts.append(make_cylinder(f"Arch_VBase_{sx}_{sy:.1f}", (px, sy, 0.80), (px, sy, 0.88), 0.14, m_steel_dark, segs=12))
        for ti in range(5):
            z0 = 1.05 + ti * 0.88
            z1 = z0 + 0.88
            parts.append(make_cylinder(f"Arch_VHBar_{sx}_{ti}", (px, -0.30, z0), (px, 0.30, z0), 0.032, m_galv, segs=8))
            parts.append(make_cylinder(f"Arch_VDiagA_{sx}_{ti}", (px, -0.30, z0), (px, 0.30, z1), 0.026, m_galv, segs=8))
            parts.append(make_cylinder(f"Arch_VDiagB_{sx}_{ti}", (px, 0.30, z0), (px, -0.30, z1), 0.026, m_galv, segs=8))

    # Full-span overhead open-lattice horizontal truss bridge (X in [-5.10, +5.10], Z in [4.62, 5.48])
    for sy in (-0.30, 0.30):
        for sz in (4.62, 5.48):
            parts.append(make_cylinder(f"Arch_HChord_{sy:.1f}_{sz:.2f}", (-5.12, sy, sz), (5.12, sy, sz), 0.070, m_galv, segs=12))
    bays = 10
    for bi in range(bays + 1):
        bx = -half_span + (bi / bays) * (2.0 * half_span)
        for sy in (-0.30, 0.30):
            parts.append(make_cylinder(f"Arch_HPost_{bi}_{sy:.1f}", (bx, sy, 4.62), (bx, sy, 5.48), 0.032, m_galv, segs=8))
        parts.append(make_cylinder(f"Arch_HTopCross_{bi}", (bx, -0.30, 5.48), (bx, 0.30, 5.48), 0.030, m_galv, segs=8))
        parts.append(make_cylinder(f"Arch_HBotCross_{bi}", (bx, -0.30, 4.62), (bx, 0.30, 4.62), 0.030, m_galv, segs=8))
        if bi < bays:
            bx_n = -half_span + ((bi + 1) / bays) * (2.0 * half_span)
            for sy in (-0.30, 0.30):
                z_a, z_b = (4.62, 5.48) if bi % 2 == 0 else (5.48, 4.62)
                parts.append(make_cylinder(f"Arch_HDiag_{bi}_{sy:.1f}", (bx, sy, z_a), (bx_n, sy, z_b), 0.026, m_galv, segs=8))

    # 3 Crisp Highway-Green Reflective Sign Panels with White Highway Border Frames!
    # Front surface sits cleanly at Y = -0.435 (Godot Z = +0.435), centered at Z = 5.05m!
    panel_specs = [
        ("Center", 0.0,   3.76, 1.18),
        ("Left",  -3.32,  2.36, 1.06),
        ("Right",  3.32,  2.36, 1.06),
    ]
    for pname, px, pw, ph in panel_specs:
        # Back steel mounting frame
        parts.append(make_bevel_box(f"Arch_SignBack_{pname}", (px, -0.38, 5.05), (pw + 0.08, 0.08, ph + 0.08),
                                    m_steel_dark, bevel=0.012))
        # White outer highway border backing
        parts.append(make_bevel_box(f"Arch_SignWhite_{pname}", (px, -0.415, 5.05), (pw, 0.028, ph),
                                    m_white, bevel=0.006))
        # Clean flat highway-green inner face (leaves crisp 0.05m white highway border around edge!)
        parts.append(make_bevel_box(f"Arch_SignGreen_{pname}", (px, -0.428, 5.05), (pw - 0.10, 0.020, ph - 0.10),
                                    m_hw_green, bevel=0.004))

    # 4 Overhanging Gooseneck Sign-Illumination Lamps along top of gantry!
    for li, lx in enumerate([-3.32, -1.05, 1.05, 3.32]):
        lamp_c = eval_cubic_bezier(
            Vector((lx, -0.30, 5.52)), Vector((lx, -0.34, 5.84)),
            Vector((lx, -0.78, 5.84)), Vector((lx, -0.92, 5.66)), steps=7
        )
        parts.append(make_tube_along_points(f"Arch_LampArm_{li}", [(p, 0.018) for _, p in lamp_c], m_steel_dark, segs=8))
        parts.append(make_bevel_box(f"Arch_LampHead_{li}", (lx, -0.92, 5.64), (0.26, 0.16, 0.07),
                                    m_steel_dark, bevel=0.012, rot=(0.45, 0.0, 0.0)))
        parts.append(make_bevel_box(f"Arch_LampLED_{li}", (lx, -0.90, 5.61), (0.20, 0.11, 0.024),
                                    m_lamp_glow, bevel=0.004, rot=(0.45, 0.0, 0.0)))

    return finalize_root_asset("DistrictSignArch", parts, snap_z_zero=True)


def build_fire_hydrant(m_red, m_brass, m_iron):
    """FireHydrant (~0.38m W x 0.38m D x 0.76m H), front steamer nozzle faces -Y (Godot +Z)."""
    parts = []
    # Profiled lathe main cast-iron body: base flange -> fluted barrel -> mid flange -> domed bonnet
    hyd_prof = [
        (0.165, 0.00), (0.165, 0.048), (0.145, 0.055), (0.112, 0.085),
        (0.102, 0.12), (0.098, 0.48), (0.128, 0.51), (0.128, 0.55),
        (0.104, 0.565), (0.102, 0.62), (0.082, 0.68), (0.042, 0.71), (0.0, 0.715)
    ]
    parts.append(make_lathe("Hyd_Body", hyd_prof, m_red, segs=24, cap_top=False, split_angle_deg=42.0))
    # 8 Hex bolts on base flange + 8 bolts on upper bonnet collar
    for bi in range(8):
        th = (bi / 8.0) * 2.0 * math.pi
        ca, sa = math.cos(th), math.sin(th)
        parts.append(make_cylinder(f"Hyd_BaseBolt_{bi}", (ca * 0.142, sa * 0.142, 0.045),
                                   (ca * 0.142, sa * 0.142, 0.072), 0.013, m_iron, segs=6))
        parts.append(make_cylinder(f"Hyd_TopBolt_{bi}", (ca * 0.114, sa * 0.114, 0.545),
                                   (ca * 0.114, sa * 0.114, 0.572), 0.011, m_iron, segs=6))

    # Top pentagonal operating nut in weathered brass
    parts.append(make_cylinder("Hyd_TopNutBase", (0, 0, 0.705), (0, 0, 0.735), 0.036, m_brass, segs=12))
    parts.append(make_cylinder("Hyd_TopNut", (0, 0, 0.735), (0, 0, 0.770), 0.026, m_brass, segs=5, bevel_caps=0.004))

    # Front large steamer hose nozzle (-Y = Godot +Z) + 2 side hose nozzles (+-X) with brass caps & lug nuts
    # Front nozzle
    parts.append(make_cylinder("Hyd_FrontNoz", (0, -0.07, 0.36), (0, -0.175, 0.36), 0.068, m_red, segs=18, bevel_caps=0.008))
    parts.append(make_cylinder("Hyd_FrontCap", (0, -0.170, 0.36), (0, -0.198, 0.36), 0.072, m_brass, segs=18, bevel_caps=0.008))
    parts.append(make_cylinder("Hyd_FrontNut", (0, -0.195, 0.36), (0, -0.222, 0.36), 0.028, m_brass, segs=5))
    # 2 Side nozzles
    for sx in (-1, 1):
        parts.append(make_cylinder(f"Hyd_SideNoz_{sx}", (sx * 0.08, 0, 0.42), (sx * 0.165, 0, 0.42), 0.050, m_red, segs=16, bevel_caps=0.007))
        parts.append(make_cylinder(f"Hyd_SideCap_{sx}", (sx * 0.160, 0, 0.42), (sx * 0.185, 0, 0.42), 0.054, m_brass, segs=16, bevel_caps=0.006))
        parts.append(make_cylinder(f"Hyd_SideNut_{sx}", (sx * 0.182, 0, 0.42), (sx * 0.205, 0, 0.42), 0.022, m_brass, segs=5))
        # Subtle curved retention chain under each side cap
        ch_pts = [
            (Vector((sx * 0.17, 0.0, 0.37)), 0.006),
            (Vector((sx * 0.14, -0.04, 0.29)), 0.006),
            (Vector((sx * 0.10, -0.02, 0.33)), 0.006),
        ]
        parts.append(make_tube_along_points(f"Hyd_Chain_{sx}", ch_pts, m_iron, segs=6))

    return finalize_root_asset("FireHydrant", parts, snap_z_zero=True)


def build_ac_unit_wall(m_enamel, m_dark, m_galv, m_fan_blade, m_wire, m_copper, m_rubber, m_blue_badge):
    """ACUnitWall (~0.90m W x 0.38m D x 0.62m H), front fan grille faces -Y (Godot +Z), back at Y=+0.18."""
    parts = []
    # Twin L-shaped steel wall-mounting brackets + rubber vibration damper pads resting at Z=0
    for sx in (-0.30, 0.30):
        parts.append(make_bevel_box(f"AC_BrkVert_{sx:.2f}", (sx, 0.165, 0.22), (0.042, 0.026, 0.44), m_galv, bevel=0.004))
        parts.append(make_bevel_box(f"AC_BrkHorz_{sx:.2f}", (sx, 0.01, 0.045), (0.046, 0.34, 0.032), m_galv, bevel=0.004))
        parts.append(make_cylinder(f"AC_BrkBrace_{sx:.2f}", (sx, 0.15, 0.04), (sx, -0.08, 0.045), 0.012, m_galv, segs=6))
        for sy in (-0.11, 0.11):
            parts.append(make_bevel_box(f"AC_Damper_{sx:.2f}_{sy:.2f}", (sx, sy, 0.072), (0.055, 0.055, 0.026), m_rubber, bevel=0.005))

    # Main beveled outdoor condenser cabinet (Z in [0.085, 0.625], W=0.84, D=0.32)
    parts.append(make_bevel_box("AC_Body", (-0.02, 0.0, 0.355), (0.84, 0.31, 0.52), m_enamel, bevel=0.016))
    parts.append(make_bevel_box("AC_TopLid", (-0.02, 0.0, 0.618), (0.86, 0.33, 0.032), m_enamel, bevel=0.010))

    # Recessed dark circular fan shroud cavity on front-left (X = -0.17, Y = -0.155, Z = 0.355)
    fx, fz = -0.17, 0.355
    parts.append(make_cylinder("AC_FanCavity", (fx, -0.08, fz), (fx, -0.156, fz), 0.195, m_dark, segs=24))
    parts.append(make_cylinder("AC_FanHub", (fx, -0.09, fz), (fx, -0.142, fz), 0.048, m_fan_blade, segs=16, bevel_caps=0.006))
    # 3 Curved angled 3D dark fan blades inside cavity!
    for bi in range(3):
        ang = bi * (2.0 * math.pi / 3.0) + 0.35
        bx = fx + math.cos(ang) * 0.105
        bz = fz + math.sin(ang) * 0.105
        parts.append(make_bevel_box(f"AC_Blade_{bi}", (bx, -0.118, bz), (0.14, 0.016, 0.082),
                                    m_fan_blade, bevel=0.006, rot=(0.42, ang, 0.0)))

    # Crisp concentric-ring + radial protective wire fan grille flush in front of shroud!
    for ri, gr in enumerate([0.055, 0.10, 0.145, 0.192]):
        g_pts = [(Vector((fx + math.cos(k/24*6.28)*gr, -0.165, fz + math.sin(k/24*6.28)*gr)), 0.0055) for k in range(25)]
        parts.append(make_tube_along_points(f"AC_GrilleRing_{ri}", g_pts, m_wire, segs=6, cap_ends=False))
    for si in range(6):
        ang = (si / 6.0) * math.pi
        p0 = (fx - math.cos(ang) * 0.195, -0.165, fz - math.sin(ang) * 0.195)
        p1 = (fx + math.cos(ang) * 0.195, -0.165, fz + math.sin(ang) * 0.195)
        parts.append(make_cylinder(f"AC_GrilleSpoke_{si}", p0, p1, 0.005, m_wire, segs=6))

    # Right front panel: brand badge + recessed louvered heat-exchanger slits + vertical seam
    parts.append(make_bevel_box("AC_BrandBadge", (0.21, -0.160, 0.50), (0.14, 0.010, 0.038), m_blue_badge, bevel=0.003))
    parts.append(make_bevel_box("AC_FrontSeam", (0.08, -0.156, 0.355), (0.008, 0.008, 0.48), m_dark, bevel=0.002))
    for li in range(7):
        parts.append(make_bevel_box(f"AC_Louver_{li}", (0.21, -0.158, 0.18 + li * 0.036),
                                    (0.18, 0.012, 0.014), m_dark, bevel=0.002, rot=(0.25, 0.0, 0.0)))

    # Right-side refrigerant service valve block, brass fittings & black insulated copper pipe stubs!
    parts.append(make_bevel_box("AC_ValveCover", (0.42, 0.02, 0.22), (0.06, 0.14, 0.18), m_enamel, bevel=0.010))
    for vi, vz in enumerate([0.19, 0.25]):
        parts.append(make_cylinder(f"AC_BrassValve_{vi}", (0.40, -0.02, vz), (0.455, -0.02, vz), 0.016, m_copper, segs=10))
        pipe_c = [
            (Vector((0.45, -0.02, vz)), 0.014),
            (Vector((0.47, 0.04, vz - 0.02)), 0.014),
            (Vector((0.45, 0.15, vz - 0.04)), 0.014),
        ]
        parts.append(make_tube_along_points(f"AC_InsPipe_{vi}", pipe_c, m_rubber, segs=8))

    return finalize_root_asset("ACUnitWall", parts, snap_z_zero=True)


def build_street_props_glb(preview_dir=None):
    clear_scene()
    random.seed(777)

    # Embedded crisp procedural textures for street props
    img_wood = make_packed_image("tex_prop_wood", generate_wood_texture(256), True)
    img_conc = make_packed_image("tex_prop_conc", gen_cast_stone_texture(256, warm=False), True)
    img_card = make_packed_image("tex_prop_cardboard", gen_cardboard_texture(256), True)
    img_label = make_packed_image("tex_prop_shiplabel", gen_shipping_label_texture(256), True)
    img_screen = make_packed_image("tex_prop_lockerscreen", gen_locker_screen_texture(256), True)
    img_awning = make_packed_image("tex_prop_awning", gen_awning_stripe_texture(256), True)
    img_vend = make_packed_image("tex_prop_vendhdr", gen_vending_header_texture(256), True)

    # Rich PBR Material Palette
    m_conc = make_pbr_mat("Mat_PropConcrete", "#b8b6b0", roughness=0.84, albedo_img=img_conc)
    m_wood = make_pbr_mat("Mat_PropWood", "#98683e", roughness=0.66, albedo_img=img_wood)
    m_cardboard = make_pbr_mat("Mat_Cardboard", "#b48a5c", roughness=0.86, albedo_img=img_card)
    m_tape = make_pbr_mat("Mat_PackingTape", "#d4b57e", roughness=0.52)
    m_label = make_pbr_mat("Mat_ShippingLabel", "#ffffff", roughness=0.48, albedo_img=img_label)
    m_screen = make_pbr_mat("Mat_LockerScreen", "#18aacc", roughness=0.14, albedo_img=img_screen,
                            emission_img=img_screen, emission_strength=1.4)
    m_awning = make_pbr_mat("Mat_BistroUmbrella", "#c84030", roughness=0.78, albedo_img=img_awning)
    m_vend_hdr = make_pbr_mat("Mat_VendingHeader", "#2080d0", roughness=0.22, albedo_img=img_vend,
                              emission_img=img_vend, emission_strength=1.35)

    m_steel_dark = make_pbr_mat("Mat_SteelCharcoal", "#2c3138", metallic=0.82, roughness=0.40)
    m_steel_navy = make_pbr_mat("Mat_SteelNavy", "#1f324a", metallic=0.55, roughness=0.34, coat=0.4)
    m_corrug = make_pbr_mat("Mat_CorrugatedSteel", "#6e7782", metallic=0.84, roughness=0.38)
    m_galv = make_pbr_mat("Mat_GalvSteel", "#868e96", metallic=0.85, roughness=0.36)
    m_stainless = make_pbr_mat("Mat_StainlessBrush", "#cfd5dc", metallic=0.92, roughness=0.24)
    m_chrome = make_pbr_mat("Mat_PropChrome", "#e2e8ee", metallic=0.95, roughness=0.14)
    m_iron = make_pbr_mat("Mat_CastIron", "#22262b", metallic=0.80, roughness=0.44)
    m_iron_acc = make_pbr_mat("Mat_CastIronAccent", "#333940", metallic=0.82, roughness=0.38)
    m_brass = make_pbr_mat("Mat_AgedBrass", "#c49b46", metallic=0.88, roughness=0.30)
    m_copper = make_pbr_mat("Mat_CopperFitting", "#b87344", metallic=0.90, roughness=0.28)
    m_rubber = make_pbr_mat("Mat_PropRubber", "#1c1e22", roughness=0.82)
    m_black = make_pbr_mat("Mat_MatteBlack", "#16181c", roughness=0.60)
    m_white = make_pbr_mat("Mat_EnamelWhite", "#eceef0", roughness=0.28, coat=0.5)
    m_ac_enamel = make_pbr_mat("Mat_ACEnamel", "#dbd9d0", roughness=0.38, coat=0.3)

    # Distinct Accent Paints
    m_locker_body = make_pbr_mat("Mat_LockerSlate", "#3c4654", metallic=0.45, roughness=0.36)
    m_locker_door = make_pbr_mat("Mat_LockerDoorGrey", "#d4dae2", metallic=0.25, roughness=0.32)
    m_locker_accent = make_pbr_mat("Mat_LockerAccentOrange", "#e87e1e", metallic=0.18, roughness=0.34, coat=0.4)
    m_dolly_red = make_pbr_mat("Mat_DollyRed", "#c92622", metallic=0.40, roughness=0.34, coat=0.5)
    m_hyd_red = make_pbr_mat("Mat_HydrantRed", "#c8221e", metallic=0.35, roughness=0.36, coat=0.65)
    m_yellow = make_pbr_mat("Mat_SafetyYellow", "#eab308", roughness=0.34, coat=0.35)
    m_dump_green = make_pbr_mat("Mat_DumpsterGreen", "#215a3b", metallic=0.38, roughness=0.46)
    m_recycle_blue = make_pbr_mat("Mat_RecycleBlue", "#1f62b5", roughness=0.38, coat=0.3)
    m_bag_black = make_pbr_mat("Mat_TrashBagPoly", "#141619", roughness=0.26, coat=0.45)
    m_tie_red = make_pbr_mat("Mat_TrashTieRed", "#d63028", roughness=0.52)
    m_vend_blue = make_pbr_mat("Mat_VendingBlue", "#1a68b8", metallic=0.22, roughness=0.26, coat=0.7)
    m_hw_green = make_pbr_mat("Mat_HighwayGreen", "#146b44", roughness=0.34, coat=0.3)
    m_traf_housing = make_pbr_mat("Mat_TrafficYellow", "#d89c14", metallic=0.25, roughness=0.38)
    m_ceramic = make_pbr_mat("Mat_CeramicWhite", "#f5f2ea", roughness=0.16, coat=0.8)
    m_coffee = make_pbr_mat("Mat_Espresso", "#2a160c", roughness=0.14)
    m_fan_blade = make_pbr_mat("Mat_FanPlastic", "#2a2e34", roughness=0.44)

    # Glass & Emissive Lighting
    m_glass_clear = make_pbr_mat("Mat_ClearGlass", "#d8ecff", metallic=0.05, roughness=0.08, coat=1.0, alpha=0.35)
    m_vend_glass = make_pbr_mat("Mat_VendGlass", "#ffffff", metallic=0.06, roughness=0.04, coat=1.0, alpha=0.14)
    m_lit_back = make_pbr_mat("Mat_VendLitBack", "#d4dee8", roughness=0.45, emission="#cce4f8", emission_strength=0.45)
    m_cyan_glow = make_pbr_mat("Mat_GlowCyan", "#28d8f5", roughness=0.14, emission="#28e4ff", emission_strength=2.4)
    m_warm_bulb = make_pbr_mat("Mat_LampBulbWarm", "#fff0c4", roughness=0.12, emission="#ffcf78", emission_strength=3.6)
    m_red_glow = make_pbr_mat("Mat_SignalRed", "#ef2323", roughness=0.16, emission="#ff2a2a", emission_strength=2.2)
    m_amb_glow = make_pbr_mat("Mat_SignalAmber", "#f59e0b", roughness=0.16, emission="#ffaa14", emission_strength=1.4)
    m_grn_glow = make_pbr_mat("Mat_SignalGreen", "#18e068", roughness=0.14, emission="#20ff78", emission_strength=3.2)
    m_blue_glow = make_pbr_mat("Mat_LedBlue", "#2890ff", roughness=0.18, emission="#389eff", emission_strength=1.8)

    # Colorful beverage cans/bottles for VendingMachine
    can_mats = [
        make_pbr_mat("Mat_CanColaRed", "#d92222", metallic=0.65, roughness=0.24),
        make_pbr_mat("Mat_CanTeaGreen", "#2e9638", metallic=0.35, roughness=0.28),
        make_pbr_mat("Mat_CanCoffeeGold", "#a46a2c", metallic=0.60, roughness=0.26),
        make_pbr_mat("Mat_CanSportBlue", "#1c7ce0", metallic=0.45, roughness=0.24),
        make_pbr_mat("Mat_CanLemonYel", "#e8c820", metallic=0.55, roughness=0.26),
        make_pbr_mat("Mat_CanPeachPink", "#eb6a88", metallic=0.40, roughness=0.26),
    ]

    # Build all 10 street props!
    p_ship = build_shipping_station(
        m_conc, m_steel_dark, m_steel_navy, m_corrug, m_locker_body,
        m_locker_door, m_locker_accent, m_screen, m_chrome, m_cyan_glow,
        m_red_glow, m_wood, m_cardboard, m_tape, m_label, m_dolly_red,
        m_rubber, m_yellow, m_black
    )
    report_asset_bounds(p_ship, "front faces -Y in Blender = +Z in Godot")

    p_trash = build_trash_zone(
        m_dump_green, m_black, m_steel_dark, m_stainless, m_recycle_blue,
        m_white, m_bag_black, m_tie_red, m_cardboard, m_tape, m_rubber
    )
    report_asset_bounds(p_trash, "front faces -Y in Blender = +Z in Godot")

    p_lamp = build_street_lamp_modern(m_iron, m_iron_acc, m_glass_clear, m_warm_bulb)
    report_asset_bounds(p_lamp, "gooseneck arm reaches toward -Y in Blender = +Z in Godot")

    p_bench = build_park_bench(m_wood, m_iron, m_brass)
    report_asset_bounds(p_bench, "seating front faces -Y in Blender = +Z in Godot")

    p_vend = build_vending_machine(
        m_white, m_vend_blue, m_steel_dark, m_stainless, m_vend_glass,
        m_vend_hdr, m_lit_back, m_red_glow, m_blue_glow, m_cyan_glow, can_mats
    )
    report_asset_bounds(p_vend, "front showcase faces -Y in Blender = +Z in Godot")

    p_bistro = build_bistro_table_set(m_wood, m_iron, m_brass, m_awning, m_stainless, m_ceramic, m_coffee)
    report_asset_bounds(p_bistro, "chairs along +-X, umbrella tilts gently toward -Y (+Z Godot)")

    p_traffic = build_traffic_light_pole(m_galv, m_traf_housing, m_yellow, m_red_glow, m_amb_glow, m_grn_glow, m_black)
    report_asset_bounds(p_traffic, "pole at (0,0,0), cantilever extends +X, signals face -Y (+Z Godot)")

    p_arch = build_district_sign_arch(m_conc, m_galv, m_steel_dark, m_hw_green, m_white, m_yellow, m_warm_bulb)
    report_asset_bounds(p_arch, "spans X[-5.3,+5.3], 3 flat green panels at Godot Z=+0.44m Y=5.05m facing +Z")

    p_hydrant = build_fire_hydrant(m_hyd_red, m_brass, m_iron)
    report_asset_bounds(p_hydrant, "front steamer nozzle faces -Y in Blender = +Z in Godot")

    p_ac = build_ac_unit_wall(m_ac_enamel, m_black, m_galv, m_fan_blade, m_chrome, m_copper, m_rubber, m_vend_blue)
    report_asset_bounds(p_ac, "front fan grille faces -Y (+Z Godot), wall-mount back plane at Godot Z=-0.18m")

    objs = [p_ship, p_trash, p_lamp, p_bench, p_vend, p_bistro, p_traffic, p_arch, p_hydrant, p_ac]
    export_glb(OUT_DIR / "street_props.glb", objs)

    if preview_dir:
        render_preview_sheet([p_ship, p_trash, p_bistro, p_vend, p_bench],
                             preview_dir / "preview_props_a.png", cam_dist_mult=2.3, elev_deg=16.0)
        render_preview_sheet([p_arch, p_traffic, p_lamp, p_hydrant, p_ac],
                             preview_dir / "preview_props_b.png", cam_dist_mult=2.2, elev_deg=14.0)


def parse_args():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = "all"
    preview_dir = None
    i = 0
    while i < len(args):
        if args[i] == "--only" and i + 1 < len(args):
            only = args[i + 1]
            i += 2
        elif args[i] == "--preview-dir" and i + 1 < len(args):
            preview_dir = Path(args[i + 1])
            i += 2
        else:
            i += 1
    return only, preview_dir


if __name__ == "__main__":
    only, preview_dir = parse_args()
    if only in ("all", "textures"):
        clear_scene()
        build_all_textures()
    if only in ("all", "trees"):
        build_trees_foliage_glb(preview_dir=preview_dir)
    if only in ("all", "vehicles"):
        build_vehicles_glb(preview_dir=preview_dir)
    if only in ("all", "props"):
        build_street_props_glb(preview_dir=preview_dir)
