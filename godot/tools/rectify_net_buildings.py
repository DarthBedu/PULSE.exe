"""Idempotent exact 2:1 (26.565 deg) isometric building rectifier, pedestal stripper,
QA overlay generator, and NetBuildingDefs GDScript spec printer.

Backs up original 9 building PNGs once into scratch/orig_buildings_backup/ so re-runs
always read cleanly from the untouched originals.
"""
import math
import os
import shutil
from PIL import Image, ImageDraw, ImageFont

NET_DIR = r"c:\Work\pulse\godot\assets\sprites\net"
SCRATCH_DIR = r"C:\Users\haika\.gemini\antigravity\brain\a5a2c911-c28d-45f6-a4bb-2e2553c98e10\scratch"
BACKUP_DIR = os.path.join(SCRATCH_DIR, "orig_buildings_backup")
CHECK_PATH = os.path.join(SCRATCH_DIR, "rectified_buildings_check.png")
FONT_MONO = r"c:\Work\pulse\godot\assets\fonts\JetBrainsMono-Bold.ttf"

OUTLINE = (27, 30, 54, 255)  # #1B1E36
CANVAS = 160


def ensure_backup(files: list[str]) -> None:
    os.makedirs(BACKUP_DIR, exist_ok=True)
    for fn in files:
        src = os.path.join(NET_DIR, fn)
        dst = os.path.join(BACKUP_DIR, fn)
        if not os.path.exists(dst) and os.path.exists(src):
            shutil.copy2(src, dst)


def load_orig(fn: str) -> Image.Image:
    bp = os.path.join(BACKUP_DIR, fn)
    return Image.open(bp if os.path.exists(bp) else os.path.join(NET_DIR, fn)).convert("RGBA")


def seal_bottom_outline(img: Image.Image, tip_x: float, tip_y: float) -> Image.Image:
    """Clips stray pixels below the exact 2:1 V-line (y > tip_y - 0.5 * |x - tip_x|)
    and paints a crisp 1px #1B1E36 ground-contact line along visible bottom edges."""
    out = img.copy()
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            if px[x, y][3] < 32:
                continue
            max_allowed = tip_y - 0.5 * abs(float(x) - tip_x)
            if float(y) > max_allowed + 0.6:
                px[x, y] = (0, 0, 0, 0)
    # Paint 1px #1B1E36 along bottom-most opaque pixel per column when touching the 2:1 seam
    for x in range(w):
        max_allowed = tip_y - 0.5 * abs(float(x) - tip_x)
        for y in range(h - 1, -1, -1):
            if px[x, y][3] >= 120:
                if abs(float(y) - max_allowed) <= 1.2:
                    px[x, y] = OUTLINE
                break
    return out


def affine_rectify(
    src: Image.Image,
    x_c: float,
    y_c: float,
    m_l: float,
    m_r: float,
    s_x: float,
    out_size: int = CANVAS,
    target_bot_y: float = 152.0,
    flip_out: bool = False,
) -> tuple[Image.Image, float, float]:
    """Exact orthographic oblique-to-2:1-isometric inverse-mapped nearest-neighbor warp.
    Preserves strictly vertical columns with zero blur."""
    k = -(m_l + m_r) / 2.0
    s_y = s_x / (m_l - m_r)

    sw, sh = src.size
    spx = src.load()

    # Estimate output bounding box of opaque pixels so we center horizontally & keep top headroom
    xs_out, ys_out = [], []
    for y in range(sh):
        for x in range(sw):
            if spx[x, y][3] > 64:
                dx = x - x_c
                dy = y - y_c
                ox = s_x * dx
                oy = s_y * (dy + k * dx)
                xs_out.append(ox)
                ys_out.append(oy)
    min_ox, max_ox = min(xs_out), max(xs_out)
    min_oy, max_oy = min(ys_out), max(ys_out)

    # Fit vertical headroom cleanly if tall warp exceeds canvas
    eff_scale = 1.0
    span_x = max_ox - min_ox
    span_y = max_oy - min_oy
    if span_y > out_size - 12:
        eff_scale = min(eff_scale, (out_size - 12) / span_y)
    if span_x > out_size - 8:
        eff_scale = min(eff_scale, (out_size - 8) / span_x)

    s_x *= eff_scale
    s_y *= eff_scale

    min_ox *= eff_scale
    max_ox *= eff_scale
    max_oy *= eff_scale

    x_c_out = out_size * 0.5 - (min_ox + max_ox) * 0.5
    # Ground tip corner safely within target_bot_y while ensuring bottom pixels fit
    y_c_out = target_bot_y - max(0.0, max_oy)

    out = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    opx = out.load()
    for oy in range(out_size):
        for ox in range(out_size):
            dx = (ox - x_c_out) / s_x
            sx = int(round(x_c + dx))
            sy = int(round(y_c + (oy - y_c_out) / s_y - k * dx))
            if 0 <= sx < sw and 0 <= sy < sh:
                p = spx[sx, sy]
                if p[3] >= 120:
                    opx[ox, oy] = (p[0], p[1], p[2], 255)

    # Keep outermost silhouette dark-outlined cleanly
    tip_x_out = x_c_out
    tip_y_out = y_c_out

    if flip_out:
        out = out.transpose(Image.FLIP_LEFT_RIGHT)
        tip_x_out = (out_size - 1) - tip_x_out

    return out, tip_x_out, tip_y_out


def measure_wall_lr(img: Image.Image, tip_x: float, tip_y: float) -> tuple[float, float]:
    """Finds actual left_u and right_u extents of the structural walls near the 2:1 ground line."""
    px = img.load()
    w, h = img.size
    left_x = int(tip_x)
    right_x = int(tip_x)
    for x in range(int(tip_x), -1, -1):
        y_line = int(round(tip_y - 0.5 * (tip_x - x)))
        has_wall = False
        for dy in range(-5, 3):
            yy = y_line + dy
            if 0 <= yy < h and px[x, yy][3] >= 120:
                has_wall = True
                break
        if has_wall:
            left_x = x
    for x in range(int(tip_x), w):
        y_line = int(round(tip_y - 0.5 * (x - tip_x)))
        has_wall = False
        for dy in range(-5, 3):
            yy = y_line + dy
            if 0 <= yy < h and px[x, yy][3] >= 120:
                has_wall = True
                break
        if has_wall:
            right_x = x
    return (left_x / float(w), right_x / float(w))


def strip_quarantine_gate(src: Image.Image) -> tuple[Image.Image, float, float]:
    """Removes the dark floating stone pedestal slab below the two exact 2:1 pillar ground lines."""
    im = src.copy()
    px = im.load()
    w, h = im.size
    # In original 128x128: left pillar base corner ~ (39, 86); right pillar base corner ~ (96, 102)
    # Wait: the portal sill & side pillars sit along the SW face line y = 86 + 0.5*(x-39) (rising toward front)
    # Actually let's check both pillar fronts: left edge x=26..39, bottom-most pillar corners sit near:
    # SW front edge of left/right pillar feet: left foot corner ~(26, 98), right foot corner ~(96, 102)?
    # Check measurements: at y=96 x=26..102; at y=84 x=39..96. Dark pedestal slab begins at y=94..98 (width jumps 73->103).
    # Clean 2:1 base line preserving threshold + two pillars:
    for y in range(h):
        for x in range(w):
            if px[x, y][3] < 32:
                continue
            # Erase pedestal skirt flaring left of x=26 or right of x=97 below y=90, and everything below exact V-lines
            if y >= 94 and (x < 25 or x > 97):
                px[x, y] = (0, 0, 0, 0)
                continue
            # Left pillar + threshold SW ground line from (26, 96) going SE at +0.5 -> hits x=68 at y=117
            # Right side SE ground line from (97, 102) going SW at -0.5 -> hits x=68 at y=116.5
            # Wait: let's anchor exact pillar-base V corner at (68, 117):
            lim_l = 96.0 + 0.5 * (x - 26.0)
            lim_r = 102.0 + 0.5 * (97.0 - x)
            if y > max(lim_l, lim_r) + 0.5 and y >= 92:
                px[x, y] = (0, 0, 0, 0)
            elif y >= 98 and (y > min(lim_l, lim_r) + 1.0):
                # Outside the narrower pillar-corner diamond
                if x < 26 or x > 97 or y > 118:
                    px[x, y] = (0, 0, 0, 0)
    # Better crisp pedestal mask: erase dark navy slab colors below the exact inner gate diamond (front tip at 68, 117)
    im2 = src.copy()
    p2 = im2.load()
    tip_x_s, tip_y_s = 68.0, 117.0
    for y in range(h):
        for x in range(w):
            r, g, b, a = p2[x, y]
            if a < 32:
                continue
            # Erase anything below the outer 2:1 diamond centered at (68, 117)
            y_cut = tip_y_s - 0.5 * abs(x - tip_x_s)
            if y > y_cut + 0.5:
                p2[x, y] = (0, 0, 0, 0)
            elif y >= 95 and (x < 26 or x > 98):
                # Trim overhanging left/right stone apron lips
                p2[x, y] = (0, 0, 0, 0)
            elif y >= 108 and x < 54 and r < 70 and g < 70 and b < 95:
                # Trim dark navy apron face on SW threshold front
                if y > tip_y_s - 0.5 * abs(x - tip_x_s) - 4.0:
                    p2[x, y] = (0, 0, 0, 0)

    # Center onto 160x160 cleanly
    bb = im2.getbbox()
    out = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    crop = im2.crop(bb)
    px0 = (CANVAS - crop.width) // 2
    py0 = 152 - crop.height
    out.paste(crop, (px0, py0))
    tx = px0 + (tip_x_s - bb[0])
    ty = py0 + (tip_y_s - bb[1])
    out = seal_bottom_outline(out, tx, ty)
    return out, tx, ty


def strip_newsboard_kiosk(src: Image.Image) -> tuple[Image.Image, float, float]:
    """Removes the wide dark square stone base slab under the kiosk stem while keeping the hanging cable intact."""
    im = src.copy()
    px = im.load()
    w, h = im.size
    # In original 128x128: stem runs x=48..76, cable hangs at x<48 for y<100.
    # Stone pedestal slab sits at y>=100 flaring out to x=31..96!
    tip_x_s, tip_y_s = 62.0, 120.0
    for y in range(100, h):
        for x in range(w):
            if px[x, y][3] < 32:
                continue
            lim_l = 113.0 + 0.5 * (x - 48.0)
            lim_r = 111.0 + 0.5 * (76.0 - x)
            if x < 47 or x > 77 or y > lim_l or y > lim_r:
                px[x, y] = (0, 0, 0, 0)
    # Also find true tip of the remaining stem bottom
    bb = im.getbbox()
    out = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    crop = im.crop(bb)
    px0 = (CANVAS - crop.width) // 2
    py0 = 152 - crop.height
    out.paste(crop, (px0, py0))
    tx = px0 + (62.0 - bb[0])
    ty = py0 + (min(119.5, float(bb[3] - 1)) - bb[1])
    # Seal bottom contact along exact 2:1 stem edge
    out = seal_bottom_outline(out, tx, ty)
    return out, tx, ty


def process_core_fountain(src: Image.Image) -> tuple[Image.Image, float, float, float, float]:
    """Rectifies Core Fountain octagon to exact 2:1 and computes its virtual circumscribing diamond corner."""
    img, _tx, _ty = affine_rectify(src, x_c=61.0, y_c=99.0, m_l=0.472, m_r=-0.428, s_x=0.96, target_bot_y=142.0)
    # Find left-most, right-most, and bottom-most opaque pixels of the rectified basin
    bb = img.getbbox()
    px = img.load()
    w, h = img.size
    # Outer left/right corners sit near middle of basin vertical face
    ly = max(y for y in range(h) if px[bb[0] + 1, y][3] >= 120)
    ry = max(y for y in range(h) if px[bb[2] - 2, y][3] >= 120)
    x_center = (bb[0] + bb[2] - 1) * 0.5
    # Virtual circumscribing 2:1 diamond front tip strictly below all 8 octagon edges
    v_tip_from_l = ly + 0.5 * (x_center - bb[0])
    v_tip_from_r = ry + 0.5 * ((bb[2] - 1) - x_center)
    v_tip_y = max(v_tip_from_l, v_tip_from_r, float(bb[3] - 1) + 4.0)
    v_tip_y = min(158.0, v_tip_y)
    # Also ensure left/right virtual corners match basin width exactly
    return img, x_center, v_tip_y, bb[0] / float(w), (bb[2] - 1) / float(w)


def measure_prop_spec(fn: str, footprint_str: str) -> dict:
    im = Image.open(os.path.join(NET_DIR, fn)).convert("RGBA")
    w, h = im.size
    px = im.load()
    bb = im.getbbox()
    max_y = bb[3] - 1
    bots = [x for x in range(w) if px[x, max_y][3] >= 120]
    tx = (min(bots) + max(bots)) * 0.5
    lu, ru = measure_wall_lr(im, tx, float(max_y))
    return {
        "file": fn,
        "footprint": footprint_str,
        "tip_x_uv": tx / float(w),
        "tip_y_uv": float(max_y) / float(h),
        "left_u": lu,
        "right_u": ru,
    }


def render_qa_sheet(entries: list[dict]) -> None:
    cw, ch = 320, 320
    pad = 12
    W = pad + 3 * (cw + pad)
    H = 54 + 3 * (ch + pad) + pad
    canvas = Image.new("RGBA", (W, H), (20, 22, 34, 255))
    d = ImageDraw.Draw(canvas)
    f_title = ImageFont.truetype(FONT_MONO, 15)
    f_sm = ImageFont.truetype(FONT_MONO, 11)
    d.text((16, 16), "RECTIFIED 160x160 BUILDINGS  //  CYAN = EXACT 2:1 (26.565 deg) SEAM  |  MAGENTA = tip_x,tip_y", font=f_title, fill=(242, 240, 246, 255))

    for i, e in enumerate(entries):
        col = i % 3
        row = i // 3
        x0 = pad + col * (cw + pad)
        y0 = 54 + row * (ch + pad)
        d.rounded_rectangle([x0, y0, x0 + cw, y0 + ch], radius=8, fill=(30, 33, 49, 255), outline=(62, 68, 96, 255), width=1)
        d.text((x0 + 10, y0 + 8), e["file"], font=f_sm, fill=(255, 210, 120, 255))

        im = e["img"]
        bx, by = x0 + (cw - 240) // 2, y0 + 30
        d.rectangle([bx, by, bx + 240, by + 240], fill=(22, 24, 38, 255), outline=(50, 56, 80, 255), width=1)
        # Background 2:1 isometric lattice
        for k in range(-240, 480, 48):
            d.line([(bx, by + k), (bx + 240, by + k - 120)], fill=(38, 42, 62, 255), width=1)
            d.line([(bx, by + k), (bx + 240, by + k + 120)], fill=(38, 42, 62, 255), width=1)

        up = im.resize((240, 240), Image.NEAREST)
        canvas.alpha_composite(up, (bx, by))

        sc = 240.0 / float(CANVAS)
        tx = bx + e["tip_x"] * sc
        ty = by + e["tip_y"] * sc
        lu_x = bx + e["left_u"] * 240.0
        ru_x = bx + e["right_u"] * 240.0
        # Exact 2:1 cyan V-lines from (tx, ty)
        d.line([(tx, ty), (lu_x, ty - 0.5 * (tx - lu_x))], fill=(68, 229, 255, 255), width=2)
        d.line([(tx, ty), (ru_x, ty - 0.5 * (ru_x - tx))], fill=(68, 229, 255, 255), width=2)
        d.ellipse([tx - 4, ty - 4, tx + 4, ty + 4], fill=(240, 92, 255, 255), outline=(255, 255, 255, 255), width=1)

        # Measure flat span at bottom
        px = im.load()
        bb = im.getbbox()
        max_y = bb[3] - 1
        bots = [x for x in range(CANVAS) if px[x, max_y][3] >= 120]
        flat = max(bots) - min(bots) + 1
        d.text((x0 + 10, y0 + 278), f"tip=({e['tip_x_uv']:.3f},{e['tip_y_uv']:.3f})  flat={flat}px", font=f_sm, fill=(225, 232, 245, 255))
        d.text((x0 + 10, y0 + 296), f"u=[{e['left_u']:.3f}..{e['right_u']:.3f}]  fp={e['footprint']}", font=f_sm, fill=(140, 210, 200, 255))

    canvas.save(CHECK_PATH)
    print("Saved QA sheet:", CHECK_PATH)


def main() -> None:
    files = [
        "shop_kairo_mart.png",
        "shop_mod_forge.png",
        "shop_style_boutique.png",
        "shop_chip_arcade.png",
        "shop_data_cafe_v2.png",
        "shop_task_hall.png",
        "core_fountain_v2.png",
        "quarantine_gate.png",
        "newsboard_kiosk.png",
    ]
    ensure_backup(files)
    entries = []

    # 1. Kairo Mart (SE-facing, 2x3)
    im, tx, ty = affine_rectify(load_orig("shop_kairo_mart.png"), x_c=38.0, y_c=115.0, m_l=0.46, m_r=-0.203, s_x=0.80)
    im = seal_bottom_outline(im, tx, ty)
    lu, ru = measure_wall_lr(im, tx, ty)
    im.save(os.path.join(NET_DIR, "shop_kairo_mart.png"))
    entries.append({"file": "shop_kairo_mart.png", "img": im, "tip_x": tx, "tip_y": ty, "tip_x_uv": tx/CANVAS, "tip_y_uv": ty/CANVAS, "left_u": lu, "right_u": ru, "footprint": "Vector2(2.0, 3.0)"})

    # 2. Mod Forge (SE-facing, 2x3)
    im, tx, ty = affine_rectify(load_orig("shop_mod_forge.png"), x_c=41.5, y_c=120.0, m_l=0.471, m_r=-0.218, s_x=0.80)
    im = seal_bottom_outline(im, tx, ty)
    lu, ru = measure_wall_lr(im, tx, ty)
    im.save(os.path.join(NET_DIR, "shop_mod_forge.png"))
    entries.append({"file": "shop_mod_forge.png", "img": im, "tip_x": tx, "tip_y": ty, "tip_x_uv": tx/CANVAS, "tip_y_uv": ty/CANVAS, "left_u": lu, "right_u": ru, "footprint": "Vector2(2.0, 3.0)"})

    # 3. Prisma Boutique (rectify SW original then FLIP_LEFT_RIGHT -> natively SE-facing, 2x3!)
    im, tx, ty = affine_rectify(load_orig("shop_style_boutique.png"), x_c=81.0, y_c=114.0, m_l=0.371, m_r=-0.458, s_x=0.88, flip_out=True)
    im = seal_bottom_outline(im, tx, ty)
    lu, ru = measure_wall_lr(im, tx, ty)
    im.save(os.path.join(NET_DIR, "shop_style_boutique.png"))
    entries.append({"file": "shop_style_boutique.png", "img": im, "tip_x": tx, "tip_y": ty, "tip_x_uv": tx/CANVAS, "tip_y_uv": ty/CANVAS, "left_u": lu, "right_u": ru, "footprint": "Vector2(2.0, 3.0)"})

    # 4. PixelPop Arcade (SW-facing, 3x2) — trim protruding front step below exact 2:1 corner
    im, tx, ty = affine_rectify(load_orig("shop_chip_arcade.png"), x_c=86.0, y_c=117.0, m_l=0.38, m_r=-0.50, s_x=0.90)
    im = seal_bottom_outline(im, tx, ty)
    lu, ru = measure_wall_lr(im, tx, ty)
    im.save(os.path.join(NET_DIR, "shop_chip_arcade.png"))
    entries.append({"file": "shop_chip_arcade.png", "img": im, "tip_x": tx, "tip_y": ty, "tip_x_uv": tx/CANVAS, "tip_y_uv": ty/CANVAS, "left_u": lu, "right_u": ru, "footprint": "Vector2(3.0, 2.0)"})

    # 5. Byte & Brew Cafe (SW-facing, 2x2)
    im, tx, ty = affine_rectify(load_orig("shop_data_cafe_v2.png"), x_c=72.0, y_c=119.0, m_l=0.425, m_r=-0.444, s_x=0.90)
    im = seal_bottom_outline(im, tx, ty)
    lu, ru = measure_wall_lr(im, tx, ty)
    im.save(os.path.join(NET_DIR, "shop_data_cafe_v2.png"))
    entries.append({"file": "shop_data_cafe_v2.png", "img": im, "tip_x": tx, "tip_y": ty, "tip_x_uv": tx/CANVAS, "tip_y_uv": ty/CANVAS, "left_u": lu, "right_u": ru, "footprint": "Vector2(2.0, 2.0)"})

    # 6. Task Hall (SW-facing, 3x2)
    im, tx, ty = affine_rectify(load_orig("shop_task_hall.png"), x_c=73.5, y_c=115.0, m_l=0.500, m_r=-0.545, s_x=1.00)
    im = seal_bottom_outline(im, tx, ty)
    lu, ru = measure_wall_lr(im, tx, ty)
    im.save(os.path.join(NET_DIR, "shop_task_hall.png"))
    entries.append({"file": "shop_task_hall.png", "img": im, "tip_x": tx, "tip_y": ty, "tip_x_uv": tx/CANVAS, "tip_y_uv": ty/CANVAS, "left_u": lu, "right_u": ru, "footprint": "Vector2(3.0, 2.0)"})

    # 7. Core Fountain (virtual circumscribing 2:1 diamond, 2x2)
    im, tx, ty, lu, ru = process_core_fountain(load_orig("core_fountain_v2.png"))
    im.save(os.path.join(NET_DIR, "core_fountain_v2.png"))
    entries.append({"file": "core_fountain_v2.png", "img": im, "tip_x": tx, "tip_y": ty, "tip_x_uv": tx/CANVAS, "tip_y_uv": ty/CANVAS, "left_u": lu, "right_u": ru, "footprint": "Vector2(2.0, 2.0)"})

    # 8. Quarantine Gate (pedestal stripped, SW-facing, 2x1)
    im, tx, ty = strip_quarantine_gate(load_orig("quarantine_gate.png"))
    lu, ru = measure_wall_lr(im, tx, ty)
    im.save(os.path.join(NET_DIR, "quarantine_gate.png"))
    entries.append({"file": "quarantine_gate.png", "img": im, "tip_x": tx, "tip_y": ty, "tip_x_uv": tx/CANVAS, "tip_y_uv": ty/CANVAS, "left_u": lu, "right_u": ru, "footprint": "Vector2(2.0, 1.0)"})

    # 9. Newsboard Kiosk (pedestal stripped, 1x1)
    im, tx, ty = strip_newsboard_kiosk(load_orig("newsboard_kiosk.png"))
    lu, ru = measure_wall_lr(im, tx, ty)
    im.save(os.path.join(NET_DIR, "newsboard_kiosk.png"))
    entries.append({"file": "newsboard_kiosk.png", "img": im, "tip_x": tx, "tip_y": ty, "tip_x_uv": tx/CANVAS, "tip_y_uv": ty/CANVAS, "left_u": lu, "right_u": ru, "footprint": "Vector2(1.0, 1.0)"})

    render_qa_sheet(entries)

    # Also measure unchanged reference props
    props = [
        measure_prop_spec("server_pillar.png", "Vector2(1.0, 1.0)"),
        measure_prop_spec("cyber_planter.png", "Vector2(1.0, 1.0)"),
        measure_prop_spec("plaza_bench.png", "Vector2(1.2, 0.7)"),
    ]

    print("\n--- GDScript NetBuildingDefs.SPECS ---")
    for e in entries + props:
        print(
            f'\t"{e["file"]}": {{"footprint": {e["footprint"]}, '
            f'"tip_x_uv": {e["tip_x_uv"]:.4f}, "tip_y_uv": {e["tip_y_uv"]:.4f}, '
            f'"left_u": {e["left_u"]:.4f}, "right_u": {e["right_u"]:.4f}}},'
        )


if __name__ == "__main__":
    main()
