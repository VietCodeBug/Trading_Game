.369*"""
Brokejr Trader - Crisp 128x128 Android Phone App Icons Generator
Generates 6 modern, 4x supersampled (512x512 -> 128x128 LANCZOS) RGBA rounded-square
PNG icons with transparent corners into game/assets/ui/phone_icons/.
"""

from __future__ import annotations

import math
import os
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
ICONS_DIR = os.path.join(REPO_ROOT, "game", "assets", "ui", "phone_icons")

CANVAS = 512
FINAL_SIZE = 128
MARGIN = 16
CORNER_R = 116


# ---------------------------------------------------------------------------
# Base Squircle Card, Gradients, Glass Highlight & Soft Drop Shadow Helpers
# ---------------------------------------------------------------------------

def _lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def _lerp_color(c0: tuple[int, int, int], c1: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        int(round(_lerp(c0[0], c1[0], t))),
        int(round(_lerp(c0[1], c1[1], t))),
        int(round(_lerp(c0[2], c1[2], t))),
    )


def make_gradient_card(
    c_tl: tuple[int, int, int],
    c_mid: tuple[int, int, int],
    c_br: tuple[int, int, int],
    glow_color: tuple[int, int, int] | None = None,
    glow_pos: tuple[float, float] = (0.22, 0.18),
    glow_strength: float = 0.34,
    accent_glow: tuple[tuple[int, int, int], tuple[float, float], float] | None = None,
) -> tuple[Image.Image, Image.Image]:
    """Creates a vibrant 512x512 diagonal 3-stop gradient with radial bloom & rounded mask."""
    # Compute smooth gradient at 256x256 then upscale cleanly (fast in pure Pillow)
    gw = 256
    grad = Image.new("RGB", (gw, gw))
    px = grad.load()
    for y in range(gw):
        ny = y / (gw - 1)
        for x in range(gw):
            nx = x / (gw - 1)
            t = 0.55 * nx + 0.45 * ny
            if t < 0.5:
                r, g, b = _lerp_color(c_tl, c_mid, t * 2.0)
            else:
                r, g, b = _lerp_color(c_mid, c_br, (t - 0.5) * 2.0)

            if glow_color is not None:
                dx = nx - glow_pos[0]
                dy = ny - glow_pos[1]
                d = math.sqrt(dx * dx + dy * dy)
                w = max(0.0, 1.0 - d / 0.72) ** 2.2 * glow_strength
                r = int(min(255, r + glow_color[0] * w))
                g = int(min(255, g + glow_color[1] * w))
                b = int(min(255, b + glow_color[2] * w))

            if accent_glow is not None:
                ac, apos, astr = accent_glow
                dx = nx - apos[0]
                dy = ny - apos[1]
                d = math.sqrt(dx * dx + dy * dy)
                w = max(0.0, 1.0 - d / 0.78) ** 2.0 * astr
                r = int(round(_lerp(r, ac[0], w)))
                g = int(round(_lerp(g, ac[1], w)))
                b = int(round(_lerp(b, ac[2], w)))

            px[x, y] = (r, g, b)

    base = grad.resize((CANVAS, CANVAS), Image.Resampling.BICUBIC).convert("RGBA")

    # Rounded-square Android icon mask
    mask = Image.new("L", (CANVAS, CANVAS), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle(
        [MARGIN, MARGIN, CANVAS - MARGIN, CANVAS - MARGIN],
        radius=CORNER_R,
        fill=255,
    )

    # Subtle glossy top ambient sheen & crisp inner glass rim
    overlay = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    # Soft top arc specular gloss
    od.ellipse([-60, -240, CANVAS + 60, 210], fill=(255, 255, 255, 34))
    # Subtle bottom dark grounding vignette
    od.ellipse([-80, 340, CANVAS + 80, CANVAS + 230], fill=(0, 0, 0, 34))
    overlay = overlay.filter(ImageFilter.GaussianBlur(24))
    base = Image.alpha_composite(base, overlay)

    # Subtle crisp 4px inner highlight rim
    rim = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rim)
    rd.rounded_rectangle(
        [MARGIN + 3, MARGIN + 3, CANVAS - MARGIN - 3, CANVAS - MARGIN - 3],
        radius=CORNER_R - 3,
        outline=(255, 255, 255, 56),
        width=5,
    )
    base = Image.alpha_composite(base, rim)

    # Apply transparent rounded corners
    base.putalpha(mask)
    return base, mask


def composite_with_shadow(
    base: Image.Image,
    mask: Image.Image,
    fg: Image.Image,
    shadow_offset: tuple[int, int] = (0, 12),
    shadow_blur: int = 16,
    shadow_alpha: int = 88,
) -> Image.Image:
    """Composites foreground artwork onto base card with soft blurred drop shadow."""
    alpha = fg.getchannel("A")
    shadow_a = alpha.point(lambda v: int(v * (shadow_alpha / 255.0)))
    shadow_a = shadow_a.filter(ImageFilter.GaussianBlur(shadow_blur))

    shadow_layer = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    black_img = Image.new("RGBA", (CANVAS, CANVAS), (8, 16, 28, 255))
    black_img.putalpha(shadow_a)
    shadow_layer.alpha_composite(black_img, dest=shadow_offset)

    out = Image.alpha_composite(base, shadow_layer)
    out = Image.alpha_composite(out, fg)
    # Clip cleanly back to rounded-square alpha mask
    final_alpha = ImageChops.darker(out.getchannel("A"), mask)
    out.putalpha(final_alpha)
    return out


def draw_thick_polyline(draw: ImageDraw.ImageDraw, pts: list[tuple[float, float]], width: int, fill: tuple) -> None:
    """Draws a smooth polyline with rounded joints and rounded caps."""
    r = width / 2.0
    for i in range(len(pts) - 1):
        draw.line([pts[i], pts[i + 1]], fill=fill, width=width)
    for x, y in pts:
        draw.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def draw_curved_stroke(draw: ImageDraw.ImageDraw, pts: list[tuple[float, float]], width: int, fill: tuple) -> None:
    r = width / 2.0
    for i in range(len(pts) - 1):
        draw.line([pts[i], pts[i + 1]], fill=fill, width=width)
    for x, y in pts:
        draw.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def _bezier_points(p0, p1, p2, p3, steps: int = 24) -> list[tuple[float, float]]:
    pts = []
    for i in range(steps + 1):
        t = i / steps
        mt = 1.0 - t
        x = (mt**3) * p0[0] + 3 * (mt**2) * t * p1[0] + 3 * mt * (t**2) * p2[0] + (t**3) * p3[0]
        y = (mt**3) * p0[1] + 3 * (mt**2) * t * p1[1] + 3 * mt * (t**2) * p2[1] + (t**3) * p3[1]
        pts.append((x, y))
    return pts


# ---------------------------------------------------------------------------
# 6 Custom Flagship Android App Icons
# ---------------------------------------------------------------------------

def build_icon_invest() -> Image.Image:
    """1. icon_invest.png — Emerald-teal gradient + rising candlestick chart & trend arrow."""
    base, mask = make_gradient_card(
        c_tl=(16, 214, 152),
        c_mid=(5, 148, 108),
        c_br=(6, 78, 66),
        glow_color=(120, 255, 220),
        glow_pos=(0.24, 0.20),
        glow_strength=0.28,
    )

    # Subtle trading chart grid lines on background
    bg_grid = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    gd = ImageDraw.Draw(bg_grid)
    for gy in (160, 256, 352):
        gd.line([(72, gy), (440, gy)], fill=(255, 255, 255, 28), width=4)
    base = Image.alpha_composite(base, bg_grid)

    fg = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    d = ImageDraw.Draw(fg)

    # 3 crisp candlesticks (x_center, wick_top, body_top, body_bot, wick_bot, body_fill)
    candles = [
        (134, 266, 296, 392, 418, (220, 255, 240, 245)),
        (232, 232, 264, 338, 372, (167, 243, 208, 225)),
        (332, 166, 198, 304, 336, (255, 255, 255, 255)),
    ]
    cw = 52
    for cx, wt, bt, bb, wb, col in candles:
        # Wick
        d.rounded_rectangle([cx - 6, wt, cx + 6, wb], radius=6, fill=(255, 255, 255, 230))
        # Candle body
        d.rounded_rectangle([cx - cw // 2, bt, cx + cw // 2, bb], radius=14, fill=col)

    # Crisp rising bullish trend arrow sweeping across top
    arrow_pts = [(104, 248), (218, 192), (274, 212), (398, 114)]
    draw_thick_polyline(d, arrow_pts, width=22, fill=(255, 255, 255, 255))

    # Sharp modern arrowhead at (398, 114) pointing up-right
    ax, ay = 408, 106
    head_pts = [
        (ax, ay),
        (ax - 74, ay + 10),
        (ax - 22, ay + 74),
    ]
    d.polygon(head_pts, fill=(255, 255, 255, 255))
    # Subtle glowing mint accent dot on peak
    d.ellipse([204, 178, 232, 206], fill=(110, 255, 196, 255))

    return composite_with_shadow(base, mask, fg, shadow_offset=(0, 12), shadow_blur=14, shadow_alpha=95)


def build_icon_music() -> Image.Image:
    """2. icon_music.png — Vibrant purple-magenta gradient + double music note & vinyl ring."""
    base, mask = make_gradient_card(
        c_tl=(139, 92, 246),
        c_mid=(192, 38, 211),
        c_br=(225, 29, 134),
        glow_color=(240, 180, 255),
        glow_pos=(0.24, 0.20),
        glow_strength=0.30,
    )

    # Translucent vinyl disc rings in background
    vinyl = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vinyl)
    cx, cy = 256, 256
    vd.ellipse([cx - 196, cy - 196, cx + 196, cy + 196], fill=(25, 8, 48, 62), outline=(255, 255, 255, 58), width=6)
    vd.ellipse([cx - 154, cy - 154, cx + 154, cy + 154], outline=(255, 255, 255, 42), width=5)
    vd.ellipse([cx - 114, cy - 114, cx + 114, cy + 114], outline=(255, 255, 255, 32), width=4)
    # Subtle glossy diagonal vinyl sheen arcs
    vd.arc([cx - 178, cy - 178, cx + 178, cy + 178], start=200, end=255, fill=(255, 255, 255, 72), width=10)
    vd.arc([cx - 178, cy - 178, cx + 178, cy + 178], start=20, end=75, fill=(255, 255, 255, 52), width=10)
    base = Image.alpha_composite(base, vinyl)

    # Crisp pure-white beamed double eighth-note
    fg = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    d = ImageDraw.Draw(fg)
    white = (255, 255, 255, 255)

    # Top slanted double beam (left x=196..364, rising nicely left->right)
    beam_poly = [(194, 150), (366, 114), (366, 162), (194, 198)]
    d.polygon(beam_poly, fill=white)
    # Second inner decorative bar under top beam (subtle magenta cutout gap via double beam)
    # Stems
    d.rounded_rectangle([194, 152, 224, 344], radius=12, fill=white)
    d.rounded_rectangle([336, 118, 366, 314], radius=12, fill=white)

    # Noteheads (smooth tilted ellipses drawn on temp rotated layers for authentic musical shape!)
    for nx, ny in [(176, 348), (318, 316)]:
        nh = Image.new("RGBA", (140, 140), (0, 0, 0, 0))
        nd = ImageDraw.Draw(nh)
        nd.ellipse([22, 34, 118, 106], fill=white)
        nh = nh.rotate(18, resample=Image.Resampling.BICUBIC)
        fg.alpha_composite(nh, dest=(nx - 70, ny - 70))

    # Subtle glowing inner sparkle dot near beam
    d.ellipse([378, 92, 404, 118], fill=(255, 225, 250, 235))

    return composite_with_shadow(base, mask, fg, shadow_offset=(0, 12), shadow_blur=15, shadow_alpha=95)


def build_icon_food() -> Image.Image:
    """3. icon_food.png — Warm orange-coral gradient + stylized steaming noodle bowl."""
    base, mask = make_gradient_card(
        c_tl=(251, 168, 52),
        c_mid=(249, 106, 26),
        c_br=(220, 44, 52),
        glow_color=(255, 235, 160),
        glow_pos=(0.24, 0.18),
        glow_strength=0.34,
    )

    fg = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    d = ImageDraw.Draw(fg)
    white = (255, 255, 255, 255)

    # 3 graceful wavy steam wisps rising above the noodle bowl
    steam_specs = [
        [(182, 224), (160, 188), (206, 154), (186, 114)],
        [(252, 214), (230, 174), (276, 140), (256, 96)],
        [(320, 224), (300, 190), (342, 158), (322, 122)],
    ]
    for p0, p1, p2, p3 in steam_specs:
        pts = _bezier_points(p0, p1, p2, p3, steps=26)
        draw_curved_stroke(d, pts, width=18, fill=(255, 255, 255, 225))

    # Two sleek chopsticks resting diagonally across top-right of bowl
    draw_thick_polyline(d, [(254, 246), (424, 154)], width=16, fill=(255, 244, 224, 255))
    draw_thick_polyline(d, [(276, 258), (434, 194)], width=16, fill=(255, 244, 224, 255))

    # Deep hemispherical white noodle bowl (bottom half of ellipse clipped cleanly at rim y=254)
    bowl_layer = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bowl_layer)
    # Full bowl circle centered at (256, 254), radius 158
    bd.chord([98, 96, 414, 412], start=0, end=180, fill=white)
    # Crisp rounded top rim bar
    bd.rounded_rectangle([88, 242, 424, 272], radius=15, fill=white)
    # Bowl pedestal foot at bottom
    bd.rounded_rectangle([182, 392, 330, 424], radius=14, fill=white)

    # Subtle decorative orange-coral band across upper bowl for unmistakable culinary style
    bd.rounded_rectangle([118, 286, 394, 306], radius=10, fill=(249, 115, 22, 185))
    # Subtle warm highlight dot on bowl belly
    fg.alpha_composite(bowl_layer)

    return composite_with_shadow(base, mask, fg, shadow_offset=(0, 12), shadow_blur=15, shadow_alpha=95)


def build_icon_shop() -> Image.Image:
    """4. icon_shop.png — Ocean blue-cyan gradient + shopping bag & parcel cube icon."""
    base, mask = make_gradient_card(
        c_tl=(56, 189, 248),
        c_mid=(2, 132, 199),
        c_br=(29, 78, 216),
        glow_color=(186, 238, 255),
        glow_pos=(0.24, 0.18),
        glow_strength=0.32,
    )

    fg = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    d = ImageDraw.Draw(fg)
    white = (255, 255, 255, 255)

    # Arched shopping bag handle (smooth thick rounded arc)
    d.arc([184, 96, 328, 240], start=180, end=360, fill=white, width=26)
    # Handle anchor stems down into bag
    d.rounded_rectangle([184, 162, 210, 212], radius=10, fill=white)
    d.rounded_rectangle([302, 162, 328, 212], radius=10, fill=white)

    # Tapered modern shopping tote bag body (rounded trapezoid)
    # Build cleanly with polygon + rounded corner circles
    bag_pts = [(126, 188), (386, 188), (406, 394), (106, 394)]
    d.polygon(bag_pts, fill=white)
    # Round corners smoothly
    d.rounded_rectangle([106, 356, 406, 418], radius=32, fill=white)
    d.rounded_rectangle([126, 180, 386, 228], radius=22, fill=white)

    # Handle attachment eyelets on top of bag
    d.ellipse([184, 206, 212, 234], fill=(14, 116, 198, 220))
    d.ellipse([300, 206, 328, 234], fill=(14, 116, 198, 220))

    # Crisp isometric parcel cube emblem centered on bag front
    cx, cy = 256, 316
    r = 66
    dx = int(r * 0.866)
    dy = int(r * 0.50)

    top_face = [(cx, cy - r), (cx + dx, cy - dy), (cx, cy), (cx - dx, cy - dy)]
    left_face = [(cx - dx, cy - dy), (cx, cy), (cx, cy + r), (cx - dx, cy + dy)]
    right_face = [(cx + dx, cy - dy), (cx, cy), (cx, cy + r), (cx + dx, cy + dy)]

    d.polygon(top_face, fill=(56, 189, 248, 235))
    d.polygon(left_face, fill=(2, 132, 199, 245))
    d.polygon(right_face, fill=(29, 78, 216, 245))

    # Crisp white parcel tape seam across top & center crease
    d.line([(cx - dx // 2, cy - int(r * 0.75)), (cx + dx // 2, cy - int(r * 0.25))], fill=white, width=10)
    d.line([(cx, cy), (cx, cy + r)], fill=white, width=6)
    d.line([(cx - dx, cy - dy), (cx, cy), (cx + dx, cy - dy)], fill=white, width=6)

    return composite_with_shadow(base, mask, fg, shadow_offset=(0, 12), shadow_blur=15, shadow_alpha=95)


def build_icon_chat() -> Image.Image:
    """5. icon_chat.png — Fresh lime-green gradient + crisp white speech bubble with 3 dots."""
    base, mask = make_gradient_card(
        c_tl=(150, 234, 52),
        c_mid=(34, 197, 94),
        c_br=(21, 128, 61),
        glow_color=(220, 255, 160),
        glow_pos=(0.24, 0.18),
        glow_strength=0.30,
    )

    # Subtle translucent secondary bubble behind top-right for modern depth
    back_bubble = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    bd = ImageDraw.Draw(back_bubble)
    bd.rounded_rectangle([206, 102, 424, 272], radius=72, fill=(255, 255, 255, 62))
    base = Image.alpha_composite(base, back_bubble)

    fg = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    d = ImageDraw.Draw(fg)
    white = (255, 255, 255, 255)

    # Main crisp rounded white speech bubble
    d.rounded_rectangle([94, 132, 408, 358], radius=92, fill=white)
    # Clean sleek lower-left speech bubble tail (smooth tapered corner, no nub)
    tail_poly = [(134, 316), (112, 406), (218, 352)]
    d.polygon(tail_poly, fill=white)

    # 3 crisp vibrant green typing dots centered in the bubble
    dot_r = 22
    dot_y = 246
    dot_colors = [
        (34, 197, 94, 255),
        (22, 163, 74, 255),
        (21, 128, 61, 255),
    ]
    for dx, col in zip((182, 251, 320), dot_colors):
        d.ellipse([dx - dot_r, dot_y - dot_r, dx + dot_r, dot_y + dot_r], fill=col)

    return composite_with_shadow(base, mask, fg, shadow_offset=(0, 12), shadow_blur=15, shadow_alpha=95)


def build_icon_news() -> Image.Image:
    """6. icon_news.png — Deep indigo-amber gradient + folded newspaper / headlines icon."""
    base, mask = make_gradient_card(
        c_tl=(67, 56, 202),
        c_mid=(49, 46, 129),
        c_br=(30, 27, 75),
        glow_color=(165, 180, 252),
        glow_pos=(0.22, 0.16),
        glow_strength=0.28,
        accent_glow=((245, 158, 11), (0.85, 0.85), 0.72),
    )

    fg = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    d = ImageDraw.Draw(fg)
    white = (255, 255, 255, 255)

    # Left rolled/folded back edge of newspaper (soft cool-grey sheet tucked behind)
    d.rounded_rectangle([94, 168, 170, 396], radius=28, fill=(214, 222, 245, 245))
    # Subtle fold crease shadow on left sheet
    d.rectangle([136, 168, 154, 396], fill=(165, 178, 216, 170))

    # Main crisp white front newspaper sheet
    d.rounded_rectangle([140, 114, 412, 396], radius=28, fill=white)

    # Vibrant amber-gold masthead / breaking news banner at top
    d.rounded_rectangle([168, 144, 384, 194], radius=12, fill=(245, 158, 11, 255))
    # Tiny crisp white headline bar inside masthead
    d.rounded_rectangle([194, 161, 358, 177], radius=8, fill=(255, 255, 255, 240))

    # Mini article image / globe block on left side
    d.rounded_rectangle([168, 216, 266, 306], radius=14, fill=(67, 56, 202, 235))
    # Subtle stylized globe arcs inside thumbnail
    d.ellipse([186, 230, 248, 292], outline=(255, 255, 255, 220), width=5)
    d.line([(186, 261), (248, 261)], fill=(255, 255, 255, 200), width=4)
    d.ellipse([204, 230, 230, 292], outline=(255, 255, 255, 200), width=4)

    # Right-column short headline text bars
    line_col = (79, 70, 229, 210)
    d.rounded_rectangle([286, 220, 384, 240], radius=8, fill=line_col)
    d.rounded_rectangle([286, 254, 384, 272], radius=8, fill=(100, 116, 168, 195))
    d.rounded_rectangle([286, 286, 362, 304], radius=8, fill=(100, 116, 168, 195))

    # Bottom full-width article lines
    d.rounded_rectangle([168, 326, 384, 344], radius=8, fill=(100, 116, 168, 195))
    d.rounded_rectangle([168, 356, 336, 374], radius=8, fill=(148, 163, 198, 185))

    return composite_with_shadow(base, mask, fg, shadow_offset=(0, 12), shadow_blur=15, shadow_alpha=95)


# ---------------------------------------------------------------------------
# Export & Optional Contact Sheet for Visual QA
# ---------------------------------------------------------------------------

ICON_BUILDERS = [
    ("icon_invest.png", "Đầu tư", build_icon_invest),
    ("icon_music.png", "Nghe nhạc", build_icon_music),
    ("icon_food.png", "Đặt đồ ăn", build_icon_food),
    ("icon_shop.png", "Mua đồ", build_icon_shop),
    ("icon_chat.png", "Nhắn tin", build_icon_chat),
    ("icon_news.png", "Đọc báo", build_icon_news),
]


def save_contact_sheet(icons: list[tuple[str, str, Image.Image]], sheet_path: str) -> None:
    os.makedirs(os.path.dirname(sheet_path), exist_ok=True)
    # 2 rows: top row on sleek dark Android wallpaper, bottom row on clean light background
    cols = len(icons)
    pad = 24
    cell = FINAL_SIZE + pad
    w = pad + cols * cell
    h = pad * 3 + FINAL_SIZE * 2 + 44
    sheet = Image.new("RGB", (w, h), (18, 22, 34))
    draw = ImageDraw.Draw(sheet)

    # Top strip: dark modern Android background
    draw.rectangle([0, 0, w, h // 2], fill=(16, 20, 34))
    # Bottom strip: light card background to inspect transparent corners
    draw.rectangle([0, h // 2, w, h], fill=(238, 242, 248))

    for i, (fname, _label, img) in enumerate(icons):
        x = pad + i * cell
        y_dark = pad + 12
        y_light = h // 2 + pad + 12
        sheet.paste(img, (x, y_dark), img)
        sheet.paste(img, (x, y_light), img)
        draw.text((x + 8, y_dark + FINAL_SIZE + 6), fname.replace(".png", ""), fill=(210, 220, 240))
        draw.text((x + 8, y_light + FINAL_SIZE + 6), fname.replace(".png", ""), fill=(35, 42, 60))

    sheet.save(sheet_path, "PNG")
    print(f"[QA] Saved icon contact sheet: {sheet_path}")


def main() -> None:
    os.makedirs(ICONS_DIR, exist_ok=True)
    sheet_path = None
    if "--sheet" in sys.argv:
        idx = sys.argv.index("--sheet")
        if idx + 1 < len(sys.argv):
            sheet_path = sys.argv[idx + 1]

    rendered: list[tuple[str, str, Image.Image]] = []
    for fname, label, builder in ICON_BUILDERS:
        hi = builder()
        final = hi.resize((FINAL_SIZE, FINAL_SIZE), Image.Resampling.LANCZOS)
        out_path = os.path.join(ICONS_DIR, fname)
        final.save(out_path, "PNG", optimize=True)
        rendered.append((fname, label, final))
        print(f"[OK] {fname:18s} | {final.size[0]}x{final.size[1]} {final.mode} | {os.path.getsize(out_path):6d} bytes")

    if sheet_path:
        save_contact_sheet(rendered, sheet_path)

    print(f"\nGenerated {len(rendered)} crisp 128x128 Android app icons in {ICONS_DIR}")


if __name__ == "__main__":
    main()
