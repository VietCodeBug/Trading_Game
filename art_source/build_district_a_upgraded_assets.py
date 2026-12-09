r"""
District A Upgraded Assets Builder (Rental Motorbike + Room 101 Furniture Pack)
for Broke Trader (d:\Ark1\Project2) — Blender 5.2 LTS headless script.

Outputs (export_yup=True, export_apply=True, origin at ground Y=0 in Godot):
  1. d:\Ark1\Project2\game\assets\district_a\rental_motorbike.glb
     - RentalMotorbike (facing -Z in Godot = +Y in Blender, ~2.05m long)
  2. d:\Ark1\Project2\game\assets\district_a\furniture_pack.glb
     - FurnBed, FurnDeskPC, FurnFridge, FurnSofa, FurnTVStand,
       FurnBookshelf, FurnPlantPot, FurnRug
     (each facing +Z in Godot = -Y in Blender, grounded at Godot Y=0)
"""

import bpy
import bmesh
import math
import random
from pathlib import Path
from mathutils import Vector, Matrix, Euler
import numpy as np

ROOT = Path(r"d:\Ark1\Project2")
OUT_DIR = ROOT / "game" / "assets" / "district_a"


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
                 albedo_img=None, emission_img=None):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is None:
        mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    rgba = hex_rgba(color, alpha)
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
        bsdf.inputs["Emission Color"].default_value = hex_rgba(emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength

    if albedo_img is not None:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = albedo_img
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if emission_img is not None:
        etex = nt.nodes.new("ShaderNodeTexImage")
        etex.image = emission_img
        nt.links.new(etex.outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = emission_strength if emission_strength > 0 else 1.5
    return mat


def make_packed_image(name, arr_rgb):
    h, w = arr_rgb.shape[:2]
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[:, :, :3] = np.clip(arr_rgb[:, :, :3], 0.0, 1.0)
    rgba_flip = np.flipud(rgba)
    if name in bpy.data.images:
        bpy.data.images.remove(bpy.data.images[name])
    img = bpy.data.images.new(name, width=w, height=h, alpha=False, float_buffer=False)
    img.colorspace_settings.name = 'sRGB'
    img.pixels.foreach_set(rgba_flip.ravel())
    img.pack()
    return img


def gen_trading_chart_image(name="Tex_TradingChart", w=256, h=160):
    arr = np.zeros((h, w, 3), dtype=np.float32)
    arr[:, :] = [0.04, 0.07, 0.11]
    # Grid lines
    for y in range(20, h, 28):
        arr[y:y+1, :] = [0.09, 0.14, 0.20]
    for x in range(16, w, 32):
        arr[:, x:x+1] = [0.09, 0.14, 0.20]
    # Candlesticks
    rng = np.random.default_rng(77)
    price = 80.0
    for i in range(28):
        cx = 12 + i * 8
        if cx + 4 >= w:
            break
        delta = rng.uniform(-14.0, 15.0)
        p2 = np.clip(price + delta, 24.0, h - 24.0)
        lo = int(min(price, p2))
        hi = int(max(price, p2)) + 2
        wick_lo = max(10, lo - int(rng.uniform(4, 12)))
        wick_hi = min(h - 10, hi + int(rng.uniform(4, 12)))
        col = [0.12, 0.88, 0.52] if delta >= 0 else [0.95, 0.25, 0.30]
        arr[wick_lo:wick_hi, cx+1:cx+2] = col
        arr[lo:hi, cx:cx+4] = col
        price = p2
    return make_packed_image(name, arr)


def gen_speedo_image(name="Tex_BikeDash", w=128, h=64):
    arr = np.zeros((h, w, 3), dtype=np.float32)
    arr[:, :] = [0.02, 0.08, 0.12]
    # Cyan/teal bezel glow
    arr[0:3, :] = [0.08, 0.72, 0.82]
    arr[-3:, :] = [0.08, 0.72, 0.82]
    arr[:, 0:3] = [0.08, 0.72, 0.82]
    arr[:, -3:] = [0.08, 0.72, 0.82]
    # Speed bars
    for i in range(10):
        x0 = 14 + i * 10
        bar_h = 12 + i * 2
        col = [0.15, 0.92, 0.75] if i < 7 else [0.98, 0.45, 0.18]
        arr[h - 12 - bar_h:h - 12, x0:x0+6] = col
    return make_packed_image(name, arr)


def gen_rug_image(name="Tex_RugWeave", w=256, h=256):
    arr = np.zeros((h, w, 3), dtype=np.float32)
    yy, xx = np.mgrid[0:h, 0:w]
    weave = ((xx // 4 + yy // 4) % 2) * 0.04
    arr[:, :, 0] = 0.76 + weave
    arr[:, :, 1] = 0.71 + weave
    arr[:, :, 2] = 0.63 + weave
    # Geometric border
    m = 18
    border = ((xx < m) | (xx >= w - m) | (yy < m) | (yy >= h - m)) & (
        (xx >= 6) & (xx < w - 6) & (yy >= 6) & (yy < h - 6)
    )
    arr[border] = [0.16, 0.42, 0.40]
    return make_packed_image(name, arr)


def ensure_box_uvs(mesh, scale=1.0):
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


def finalize_mesh(name, bm, mat_slots=None, smooth=True, bevel_width=0.0):
    if bevel_width > 0.0:
        bmesh.ops.bevel(
            bm,
            geom=list(bm.edges),
            offset=bevel_width,
            segments=2,
            affect='EDGES',
            clamp_overlap=True,
        )
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    ensure_box_uvs(mesh, 1.0)
    if smooth:
        for p in mesh.polygons:
            p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if mat_slots:
        for m in mat_slots:
            obj.data.materials.append(m)
    return obj


def bm_add_box(bm, size, center=(0, 0, 0), rot_euler=(0, 0, 0), mat_idx=0):
    sx, sy, sz = size
    mat = Matrix.Translation(center) @ Euler(rot_euler, 'XYZ').to_matrix().to_4x4()
    res = bmesh.ops.create_cube(bm, size=1.0)
    verts = res["verts"]
    for v in verts:
        v.co.x *= sx
        v.co.y *= sy
        v.co.z *= sz
        v.co = mat @ v.co
    vset = set(verts)
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx
    return verts


def bm_add_cyl(bm, radius, depth, segs=18, center=(0, 0, 0), rot_euler=(0, 0, 0), mat_idx=0, cap_ends=True):
    mat = Matrix.Translation(center) @ Euler(rot_euler, 'XYZ').to_matrix().to_4x4()
    res = bmesh.ops.create_cone(
        bm,
        cap_ends=cap_ends,
        cap_tris=False,
        segments=segs,
        radius1=radius,
        radius2=radius,
        depth=depth,
    )
    verts = res["verts"]
    for v in verts:
        v.co = mat @ v.co
    vset = set(verts)
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx
    return verts


def bm_add_cone(bm, r1, r2, depth, segs=18, center=(0, 0, 0), rot_euler=(0, 0, 0), mat_idx=0):
    mat = Matrix.Translation(center) @ Euler(rot_euler, 'XYZ').to_matrix().to_4x4()
    res = bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segs,
        radius1=r1,
        radius2=r2,
        depth=depth,
    )
    verts = res["verts"]
    for v in verts:
        v.co = mat @ v.co
    vset = set(verts)
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx
    return verts


def bm_add_sphere(bm, radius, segs=16, rings=10, scale=(1, 1, 1), center=(0, 0, 0), mat_idx=0):
    res = bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius)
    verts = res["verts"]
    cx, cy, cz = center
    sx, sy, sz = scale
    for v in verts:
        v.co = Vector((v.co.x * sx + cx, v.co.y * sy + cy, v.co.z * sz + cz))
    vset = set(verts)
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx
    return verts


def bm_add_torus(bm, major_r, minor_r, maj_segs=28, min_segs=12, center=(0, 0, 0), rot_euler=(0, 0, 0), mat_idx=0):
    mat = Matrix.Translation(center) @ Euler(rot_euler, 'XYZ').to_matrix().to_4x4()
    rings = []
    for i in range(maj_segs):
        a = 2.0 * math.pi * i / maj_segs
        ca, sa = math.cos(a), math.sin(a)
        ring = []
        for j in range(min_segs):
            b = 2.0 * math.pi * j / min_segs
            r = major_r + minor_r * math.cos(b)
            p = Vector((r * ca, r * sa, minor_r * math.sin(b)))
            ring.append(bm.verts.new(mat @ p))
        rings.append(ring)
    for i in range(maj_segs):
        r0 = rings[i]
        r1 = rings[(i + 1) % maj_segs]
        for j in range(min_segs):
            jn = (j + 1) % min_segs
            f = bm.faces.new((r0[j], r1[j], r1[jn], r0[jn]))
            f.material_index = mat_idx


def join_objects(name, objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    joined = bpy.context.active_object
    joined.name = name
    return joined


def report_asset_bounds(obj, note=""):
    xs = [v.co.x for v in obj.data.vertices]
    ys = [v.co.y for v in obj.data.vertices]
    zs = [v.co.z for v in obj.data.vertices]
    tris = sum(max(0, len(p.vertices) - 2) for p in obj.data.polygons)
    print(
        f"[ASSET] {obj.name:18s} | tris={tris:5d} | "
        f"Godot W={max(xs)-min(xs):.2f}m H={max(zs)-min(zs):.2f}m D={max(ys)-min(ys):.2f}m | "
        f"X[{min(xs):+.2f},{max(xs):+.2f}] Y[{min(zs):+.2f},{max(zs):+.2f}] Z[{-max(ys):+.2f},{-min(ys):+.2f}]"
        + (f" | {note}" if note else "")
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


# =============================================================================
# 1. RENTAL MOTORBIKE (facing -Z in Godot = +Y in Blender, ground Z=0)
# =============================================================================

def build_rental_motorbike():
    m_teal = make_pbr_mat("Moto_TealFairing", "#0d9488", metallic=0.38, roughness=0.22, coat=0.75)
    m_dark = make_pbr_mat("Moto_MatteBlack", "#1c2026", metallic=0.15, roughness=0.52)
    m_rubber = make_pbr_mat("Moto_TireRubber", "#141618", roughness=0.82)
    m_alloy = make_pbr_mat("Moto_AlloyRim", "#aeb8c4", metallic=0.82, roughness=0.26)
    m_chrome = make_pbr_mat("Moto_Chrome", "#e2e8f0", metallic=0.95, roughness=0.12)
    m_caliper = make_pbr_mat("Moto_RedCaliper", "#dc2626", metallic=0.45, roughness=0.32)
    m_seat = make_pbr_mat("Moto_LeatherSeat", "#242226", roughness=0.58)
    m_head = make_pbr_mat("Moto_HeadlightLED", "#f8fafc", roughness=0.10, emission="#fff7e0", emission_strength=4.0)
    m_tail = make_pbr_mat("Moto_TaillightLED", "#ef4444", roughness=0.16, emission="#ff2424", emission_strength=3.2)
    m_amber = make_pbr_mat("Moto_TurnAmber", "#f59e0b", roughness=0.18, emission="#ff9f0a", emission_strength=1.8)
    m_dash = make_pbr_mat("Moto_SpeedoDash", "#0b2430", roughness=0.14, emission_img=gen_speedo_image(), emission_strength=2.2)
    m_glass = make_pbr_mat("Moto_Windscreen", "#bae6fd", metallic=0.05, roughness=0.08, coat=1.0, alpha=0.38)

    mats = [m_teal, m_dark, m_rubber, m_alloy, m_chrome, m_caliper, m_seat, m_head, m_tail, m_amber, m_dash, m_glass]
    parts = []

    # Wheels (front at Y=+0.68, rear at Y=-0.66, radius=0.30m -> center Z=0.30m)
    def make_wheel(name, wy):
        bm = bmesh.new()
        # Rubber tire torus (axis along X => rotate Y 90deg)
        bm_add_torus(bm, 0.225, 0.075, maj_segs=32, min_segs=14, center=(0, wy, 0.30), rot_euler=(0, math.pi / 2, 0), mat_idx=2)
        # Alloy rim barrel
        bm_add_cyl(bm, 0.165, 0.09, segs=24, center=(0, wy, 0.30), rot_euler=(0, math.pi / 2, 0), mat_idx=3)
        # Hub
        bm_add_cyl(bm, 0.055, 0.14, segs=16, center=(0, wy, 0.30), rot_euler=(0, math.pi / 2, 0), mat_idx=1)
        # 5 spokes
        for s in range(5):
            ang = 2.0 * math.pi * s / 5.0
            dy = math.cos(ang) * 0.09
            dz = math.sin(ang) * 0.09
            bm_add_box(bm, (0.04, 0.14, 0.022), center=(0, wy + dy, 0.30 + dz), rot_euler=(ang, 0, 0), mat_idx=3)
        # Brake disc + caliper
        bm_add_cyl(bm, 0.12, 0.012, segs=20, center=(-0.068, wy, 0.30), rot_euler=(0, math.pi / 2, 0), mat_idx=4)
        bm_add_box(bm, (0.036, 0.065, 0.048), center=(-0.068, wy - 0.09, 0.36), rot_euler=(0.4, 0, 0), mat_idx=5)
        return finalize_mesh(name, bm, mats, smooth=True)

    parts.append(make_wheel("Moto_FrontWheel", 0.68))
    parts.append(make_wheel("Moto_RearWheel", -0.66))

    # Chassis, Fairings, Seat, Exhaust (with clean bevels)
    bm_body = bmesh.new()
    # Lower frame & floorboard
    bm_add_box(bm_body, (0.34, 0.72, 0.10), center=(0, -0.02, 0.24), mat_idx=1)
    bm_add_box(bm_body, (0.36, 0.46, 0.04), center=(0, 0.10, 0.30), mat_idx=1)
    # Rear body fairing (sculpted tapered tail)
    bm_add_box(bm_body, (0.34, 0.68, 0.26), center=(0, -0.44, 0.56), rot_euler=(0.14, 0, 0), mat_idx=0)
    bm_add_box(bm_body, (0.28, 0.32, 0.18), center=(0, -0.78, 0.64), rot_euler=(0.24, 0, 0), mat_idx=0)
    # Front leg shield / fairing nose (+Y)
    bm_add_box(bm_body, (0.34, 0.26, 0.54), center=(0, 0.44, 0.66), rot_euler=(-0.30, 0, 0), mat_idx=0)
    bm_add_box(bm_body, (0.28, 0.22, 0.28), center=(0, 0.58, 0.64), rot_euler=(-0.42, 0, 0), mat_idx=0)
    bm_add_box(bm_body, (0.30, 0.16, 0.22), center=(0, 0.40, 0.86), rot_euler=(-0.22, 0, 0), mat_idx=1)
    # Front & rear fenders
    bm_add_box(bm_body, (0.16, 0.26, 0.05), center=(0, 0.66, 0.58), rot_euler=(-0.28, 0, 0), mat_idx=0)
    bm_add_box(bm_body, (0.17, 0.28, 0.05), center=(0, -0.82, 0.50), rot_euler=(0.45, 0, 0), mat_idx=1)
    # Cushioned 2-up leather seat
    bm_add_box(bm_body, (0.30, 0.66, 0.11), center=(0, -0.26, 0.72), rot_euler=(0.08, 0, 0), mat_idx=6)
    bm_add_box(bm_body, (0.26, 0.24, 0.06), center=(0, -0.48, 0.76), rot_euler=(0.12, 0, 0), mat_idx=6)
    # Rear passenger grab rail
    bm_add_box(bm_body, (0.28, 0.08, 0.03), center=(0, -0.76, 0.78), mat_idx=4)
    # Rear license plate bracket
    bm_add_box(bm_body, (0.18, 0.02, 0.12), center=(0, -0.94, 0.46), rot_euler=(0.25, 0, 0), mat_idx=1)
    parts.append(finalize_mesh("Moto_Body", bm_body, mats, smooth=True, bevel_width=0.018))

    # Forks, Exhaust, Handlebars, Mirrors, Lights, Dash
    bm_det = bmesh.new()
    # Front telescopic forks
    for sx in (-0.095, 0.095):
        bm_add_cyl(bm_det, 0.024, 0.64, segs=12, center=(sx, 0.56, 0.58), rot_euler=(0.32, 0, 0), mat_idx=4)
    # Rear twin shock springs
    for sx in (-0.13, 0.13):
        bm_add_cyl(bm_det, 0.024, 0.34, segs=10, center=(sx, -0.58, 0.42), rot_euler=(-0.35, 0, 0), mat_idx=4)
    # Chrome exhaust pipe & muffler on right (+X)
    bm_add_cyl(bm_det, 0.022, 0.55, segs=12, center=(0.15, -0.25, 0.26), rot_euler=(math.pi / 2, 0, 0), mat_idx=4)
    bm_add_cyl(bm_det, 0.052, 0.44, segs=16, center=(0.18, -0.62, 0.34), rot_euler=(math.pi / 2 - 0.18, 0, 0), mat_idx=4)
    bm_add_box(bm_det, (0.03, 0.32, 0.06), center=(0.22, -0.62, 0.35), rot_euler=(0.18, 0, 0), mat_idx=1)

    # Steering head + Handlebars + Grips + Mirrors + Speedometer (visible in 1st-person!)
    bm_add_cyl(bm_det, 0.028, 0.26, segs=12, center=(0, 0.40, 0.94), rot_euler=(0.28, 0, 0), mat_idx=1)
    # Handlebar tube
    bm_add_cyl(bm_det, 0.016, 0.68, segs=12, center=(0, 0.38, 1.04), rot_euler=(0, math.pi / 2, 0), mat_idx=4)
    # Rubber handgrips + brake levers
    for sx in (-0.28, 0.28):
        bm_add_cyl(bm_det, 0.024, 0.14, segs=12, center=(sx, 0.38, 1.04), rot_euler=(0, math.pi / 2, 0), mat_idx=1)
        bm_add_box(bm_det, (0.11, 0.018, 0.014), center=(sx * 0.85, 0.42, 1.03), mat_idx=4)
    # Twin side mirrors
    for sx in (-0.24, 0.24):
        bm_add_cyl(bm_det, 0.008, 0.18, segs=8, center=(sx * 1.1, 0.38, 1.12), rot_euler=(0, -0.25 * (1 if sx > 0 else -1), 0), mat_idx=1)
        bm_add_box(bm_det, (0.11, 0.03, 0.065), center=(sx * 1.24, 0.38, 1.20), rot_euler=(0, 0, -0.15 * (1 if sx > 0 else -1)), mat_idx=1)
        bm_add_box(bm_det, (0.095, 0.01, 0.052), center=(sx * 1.24, 0.365, 1.20), mat_idx=4)
    # Digital Speedometer dash housing + glowing screen facing rider (-Y)
    bm_add_box(bm_det, (0.18, 0.07, 0.09), center=(0, 0.43, 1.06), rot_euler=(-0.55, 0, 0), mat_idx=1)
    bm_add_box(bm_det, (0.15, 0.015, 0.068), center=(0, 0.40, 1.075), rot_euler=(-0.55, 0, 0), mat_idx=10)
    # Small tinted sport windscreen
    bm_add_box(bm_det, (0.24, 0.015, 0.20), center=(0, 0.49, 1.15), rot_euler=(-0.48, 0, 0), mat_idx=11)

    # Headlight LED bar (+Y front) & Taillight (-Y rear) & Turn signals
    bm_add_box(bm_det, (0.22, 0.04, 0.09), center=(0, 0.64, 0.72), rot_euler=(-0.35, 0, 0), mat_idx=7)
    bm_add_box(bm_det, (0.18, 0.04, 0.06), center=(0, -0.92, 0.67), rot_euler=(0.25, 0, 0), mat_idx=8)
    for sx in (-0.12, 0.12):
        bm_add_box(bm_det, (0.04, 0.03, 0.03), center=(sx, 0.60, 0.74), mat_idx=9)
        bm_add_box(bm_det, (0.04, 0.03, 0.03), center=(sx, -0.91, 0.65), mat_idx=9)

    # Kickstand
    bm_add_cyl(bm_det, 0.012, 0.28, segs=8, center=(-0.16, -0.10, 0.11), rot_euler=(0.45, -0.3, 0), mat_idx=1)

    parts.append(finalize_mesh("Moto_Details", bm_det, mats, smooth=True))

    bike = join_objects("RentalMotorbike", parts)
    report_asset_bounds(bike, "faces -Z in Godot (+Y Blender)")
    return bike


# =============================================================================
# 2. ROOM 101 FURNITURE PACK (each faces +Z in Godot = -Y in Blender, Z=0)
# =============================================================================

def build_furniture_pack():
    m_oak = make_pbr_mat("Furn_OakWood", "#9e6b43", roughness=0.48)
    m_walnut = make_pbr_mat("Furn_Walnut", "#4a3022", roughness=0.42)
    m_steel = make_pbr_mat("Furn_DarkSteel", "#22272e", metallic=0.65, roughness=0.35)
    m_silver = make_pbr_mat("Furn_BrushedSilver", "#cbd5e1", metallic=0.80, roughness=0.26)
    m_chrome = make_pbr_mat("Furn_Chrome", "#e2e8f0", metallic=0.95, roughness=0.14)
    m_mattress = make_pbr_mat("Furn_MattressCream", "#f1ede4", roughness=0.78)
    m_duvet = make_pbr_mat("Furn_TealDuvet", "#0f766e", roughness=0.82)
    m_pillow = make_pbr_mat("Furn_PillowWhite", "#f8fafc", roughness=0.75)
    m_sofa = make_pbr_mat("Furn_SofaTerracotta", "#b4533c", roughness=0.84)
    m_cushion = make_pbr_mat("Furn_CushionOchre", "#d97706", roughness=0.80)
    m_chart = make_pbr_mat("Furn_ChartScreen", "#0c141d", roughness=0.16, emission_img=gen_trading_chart_image(), emission_strength=1.8)
    m_tv_screen = make_pbr_mat("Furn_TVScreen", "#111827", roughness=0.12, emission="#1e3a5f", emission_strength=0.65)
    m_ceramic = make_pbr_mat("Furn_CeramicPot", "#efe9df", roughness=0.25, coat=0.5)
    m_soil = make_pbr_mat("Furn_DarkSoil", "#2d2219", roughness=0.92)
    m_leaf_a = make_pbr_mat("Furn_LeafGreen", "#236e38", roughness=0.42)
    m_leaf_b = make_pbr_mat("Furn_LeafLight", "#328a46", roughness=0.40)
    m_rug = make_pbr_mat("Furn_RugWeave", "#c2b8a3", roughness=0.90, albedo_img=gen_rug_image())
    m_cyan = make_pbr_mat("Furn_LedCyan", "#22d3ee", roughness=0.15, emission="#22d3ee", emission_strength=2.2)

    book_mats = [
        make_pbr_mat("Furn_BookRed", "#b91c1c", roughness=0.55),
        make_pbr_mat("Furn_BookBlue", "#1d4ed8", roughness=0.55),
        make_pbr_mat("Furn_BookGreen", "#15803d", roughness=0.55),
        make_pbr_mat("Furn_BookAmber", "#d97706", roughness=0.55),
        make_pbr_mat("Furn_BookCream", "#e5e0d5", roughness=0.60),
    ]

    all_mats = [
        m_oak, m_walnut, m_steel, m_silver, m_chrome, m_mattress, m_duvet, m_pillow,
        m_sofa, m_cushion, m_chart, m_tv_screen, m_ceramic, m_soil, m_leaf_a, m_leaf_b,
        m_rug, m_cyan
    ] + book_mats

    # 1. FurnBed (headboard at +Y = -Z Godot, foot at -Y = +Z Godot)
    bm = bmesh.new()
    for sx in (-0.64, 0.64):
        for sy in (-0.98, 0.98):
            bm_add_box(bm, (0.07, 0.07, 0.34), center=(sx, sy, 0.17), mat_idx=0)
    bm_add_box(bm, (1.34, 2.02, 0.12), center=(0, 0, 0.28), mat_idx=0)
    bm_add_box(bm, (1.34, 0.07, 0.72), center=(0, 0.98, 0.58), mat_idx=0)
    bm_add_box(bm, (1.24, 1.90, 0.22), center=(0, -0.02, 0.44), mat_idx=5)
    bm_add_box(bm, (1.26, 1.24, 0.08), center=(0, -0.34, 0.56), mat_idx=6)
    for sx in (-0.30, 0.30):
        bm_add_box(bm, (0.48, 0.32, 0.11), center=(sx, 0.72, 0.60), rot_euler=(-0.18, 0, 0), mat_idx=7)
    o_bed = finalize_mesh("FurnBed", bm, all_mats, smooth=True, bevel_width=0.015)
    report_asset_bounds(o_bed, "faces +Z Godot")

    # 2. FurnDeskPC (user sits at -Y = +Z Godot facing +Y monitors)
    bm = bmesh.new()
    # Desk legs & tabletop
    for sx in (-0.68, 0.68):
        for sy in (-0.32, 0.32):
            bm_add_box(bm, (0.05, 0.05, 0.74), center=(sx, sy, 0.37), mat_idx=2)
    bm_add_box(bm, (1.46, 0.76, 0.045), center=(0, 0, 0.75), mat_idx=1)
    # Dual monitors
    for sx, yaw_m in ((-0.32, 0.16), (0.32, -0.16)):
        bm_add_box(bm, (0.14, 0.12, 0.015), center=(sx, 0.22, 0.78), mat_idx=2)
        bm_add_box(bm, (0.04, 0.04, 0.22), center=(sx, 0.24, 0.89), mat_idx=2)
        bm_add_box(bm, (0.56, 0.03, 0.34), center=(sx, 0.20, 1.06), rot_euler=(0, 0, yaw_m), mat_idx=2)
        bm_add_box(bm, (0.52, 0.01, 0.30), center=(sx, 0.185, 1.06), rot_euler=(0, 0, yaw_m), mat_idx=10)
    # Keyboard & Mouse
    bm_add_box(bm, (0.40, 0.14, 0.02), center=(-0.06, -0.14, 0.785), mat_idx=2)
    bm_add_box(bm, (0.07, 0.11, 0.025), center=(0.28, -0.14, 0.785), mat_idx=2)
    # PC Tower with cyan LED
    bm_add_box(bm, (0.20, 0.42, 0.44), center=(0.56, 0.08, 0.99), mat_idx=2)
    bm_add_box(bm, (0.015, 0.02, 0.34), center=(0.46, -0.12, 0.99), mat_idx=17)
    # Office chair tucked in front (-Y)
    bm_add_cyl(bm, 0.025, 0.36, segs=10, center=(0, -0.56, 0.24), mat_idx=4)
    bm_add_box(bm, (0.46, 0.44, 0.07), center=(0, -0.56, 0.45), mat_idx=2)
    bm_add_box(bm, (0.44, 0.06, 0.52), center=(0, -0.76, 0.74), rot_euler=(-0.10, 0, 0), mat_idx=2)
    o_desk = finalize_mesh("FurnDeskPC", bm, all_mats, smooth=True, bevel_width=0.008)
    report_asset_bounds(o_desk, "faces +Z Godot")

    # 3. FurnFridge (doors face -Y = +Z Godot)
    bm = bmesh.new()
    bm_add_box(bm, (0.66, 0.62, 1.48), center=(0, 0.02, 0.76), mat_idx=3)
    bm_add_box(bm, (0.64, 0.04, 0.46), center=(0, -0.30, 1.25), mat_idx=3)
    bm_add_box(bm, (0.64, 0.04, 0.94), center=(0, -0.30, 0.52), mat_idx=3)
    # Chrome handles
    bm_add_cyl(bm, 0.012, 0.30, segs=10, center=(-0.24, -0.34, 1.24), mat_idx=4)
    bm_add_cyl(bm, 0.012, 0.52, segs=10, center=(-0.24, -0.34, 0.66), mat_idx=4)
    # Rubber feet
    for sx in (-0.26, 0.26):
        for sy in (-0.24, 0.24):
            bm_add_cyl(bm, 0.025, 0.04, segs=8, center=(sx, sy, 0.02), mat_idx=2)
    o_fridge = finalize_mesh("FurnFridge", bm, all_mats, smooth=True, bevel_width=0.014)
    report_asset_bounds(o_fridge, "faces +Z Godot")

    # 4. FurnSofa (faces -Y = +Z Godot)
    bm = bmesh.new()
    for sx in (-0.76, 0.76):
        for sy in (-0.34, 0.34):
            bm_add_cyl(bm, 0.025, 0.12, segs=10, center=(sx, sy, 0.06), mat_idx=0)
    bm_add_box(bm, (1.72, 0.80, 0.20), center=(0, 0, 0.20), mat_idx=8)
    for sx in (-0.38, 0.38):
        bm_add_box(bm, (0.72, 0.68, 0.14), center=(sx, -0.04, 0.36), mat_idx=8)
        bm_add_box(bm, (0.70, 0.20, 0.42), center=(sx, 0.24, 0.60), rot_euler=(-0.14, 0, 0), mat_idx=8)
    for sx in (-0.78, 0.78):
        bm_add_box(bm, (0.16, 0.78, 0.38), center=(sx, 0, 0.44), mat_idx=8)
    for sx, rz in ((-0.58, 0.25), (0.58, -0.25)):
        bm_add_box(bm, (0.28, 0.14, 0.26), center=(sx, 0.08, 0.54), rot_euler=(-0.2, 0, rz), mat_idx=9)
    o_sofa = finalize_mesh("FurnSofa", bm, all_mats, smooth=True, bevel_width=0.022)
    report_asset_bounds(o_sofa, "faces +Z Godot")

    # 5. FurnTVStand (faces -Y = +Z Godot)
    bm = bmesh.new()
    for sx in (-0.70, 0.70):
        for sy in (-0.18, 0.18):
            bm_add_cyl(bm, 0.02, 0.12, segs=8, center=(sx, sy, 0.06), mat_idx=2)
    bm_add_box(bm, (1.56, 0.44, 0.42), center=(0, 0, 0.33), mat_idx=1)
    bm_add_box(bm, (0.48, 0.03, 0.36), center=(-0.50, -0.22, 0.33), mat_idx=0)
    bm_add_box(bm, (0.48, 0.03, 0.36), center=(0.50, -0.22, 0.33), mat_idx=0)
    # 55" Flatscreen TV
    for sx in (-0.34, 0.34):
        bm_add_box(bm, (0.04, 0.20, 0.02), center=(sx, 0, 0.55), mat_idx=2)
        bm_add_box(bm, (0.03, 0.03, 0.12), center=(sx, 0.02, 0.60), mat_idx=2)
    bm_add_box(bm, (1.28, 0.04, 0.72), center=(0, 0.02, 0.96), mat_idx=2)
    bm_add_box(bm, (1.22, 0.015, 0.66), center=(0, -0.005, 0.96), mat_idx=11)
    o_tv = finalize_mesh("FurnTVStand", bm, all_mats, smooth=True, bevel_width=0.008)
    report_asset_bounds(o_tv, "faces +Z Godot")

    # 6. FurnBookshelf (faces -Y = +Z Godot)
    bm = bmesh.new()
    for sx in (-0.49, 0.49):
        bm_add_box(bm, (0.04, 0.34, 1.82), center=(sx, 0, 0.91), mat_idx=0)
    bm_add_box(bm, (0.98, 0.02, 1.80), center=(0, 0.16, 0.91), mat_idx=1)
    for sz in (0.06, 0.48, 0.92, 1.36, 1.80):
        bm_add_box(bm, (0.96, 0.32, 0.035), center=(0, -0.01, sz), mat_idx=0)
    rng = random.Random(42)
    for sz in (0.08, 0.50, 0.94, 1.38):
        x_cur = -0.40
        for _ in range(9):
            bw = rng.uniform(0.035, 0.055)
            bh = rng.uniform(0.22, 0.32)
            bm_add_box(bm, (bw, 0.22, bh), center=(x_cur, -0.02, sz + bh * 0.5), mat_idx=18 + rng.randint(0, 4))
            x_cur += bw + rng.uniform(0.005, 0.03)
            if x_cur > 0.36:
                break
    o_shelf = finalize_mesh("FurnBookshelf", bm, all_mats, smooth=True, bevel_width=0.005)
    report_asset_bounds(o_shelf, "faces +Z Godot")

    # 7. FurnPlantPot
    bm = bmesh.new()
    bm_add_cone(bm, 0.16, 0.21, 0.40, segs=20, center=(0, 0, 0.20), mat_idx=12)
    bm_add_cyl(bm, 0.19, 0.04, segs=20, center=(0, 0, 0.38), mat_idx=13)
    for i in range(11):
        ang = i * 2.399
        tilt = 0.35 + (i % 3) * 0.24
        h_stem = 0.46 + (i % 4) * 0.14
        dx = math.cos(ang) * 0.14 * tilt
        dy = math.sin(ang) * 0.14 * tilt
        bm_add_cyl(bm, 0.010, h_stem, segs=6, center=(dx * 0.5, dy * 0.5, 0.38 + h_stem * 0.45),
                   rot_euler=(-math.sin(ang) * tilt * 0.5, math.cos(ang) * tilt * 0.5, 0), mat_idx=14)
        bm_add_sphere(bm, 0.12, segs=10, rings=6, scale=(1.35, 0.85, 0.18),
                      center=(dx * 1.4, dy * 1.4, 0.42 + h_stem * 0.85), mat_idx=14 if i % 2 == 0 else 15)
    o_plant = finalize_mesh("FurnPlantPot", bm, all_mats, smooth=True)
    report_asset_bounds(o_plant, "radial plant")

    # 8. FurnRug
    bm = bmesh.new()
    bm_add_box(bm, (2.20, 1.60, 0.022), center=(0, 0, 0.011), mat_idx=16)
    o_rug = finalize_mesh("FurnRug", bm, all_mats, smooth=False, bevel_width=0.005)
    report_asset_bounds(o_rug, "flat area rug")

    return [o_bed, o_desk, o_fridge, o_sofa, o_tv, o_shelf, o_plant, o_rug]


if __name__ == "__main__":
    clear_scene()
    bike = build_rental_motorbike()
    export_glb(OUT_DIR / "rental_motorbike.glb", [bike])

    clear_scene()
    furn_objs = build_furniture_pack()
    export_glb(OUT_DIR / "furniture_pack.glb", furn_objs)
