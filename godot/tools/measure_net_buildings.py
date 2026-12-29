"""Measures exact 2:1 (26.565 deg) corners & wall bounds for the brand-new uncompressed
PixelLab 160x160 Net buildings, cleans alpha noise ONLY (zero squash/stretch!),
restores untouched core_fountain_v2.png centered on 160x160, renders QA sheet,
and prints NetBuildingDefs.SPECS GDScript entries.
"""
import math
import os
import shutil
from PIL import Image, ImageDraw, ImageFont

STEPS_DIR = r"C:\Users\haika\.gemini\antigravity\brain\a5a2c911-c28d-45f6-a4bb-2e2553c98e10\.system_generated\steps"
SCRATCH_DIR = r"C:\Users\haika\.gemini\antigravity\brain\a5a2c911-c28d-45f6-a4bb-2e2553c98e10\scratch"
BACKUP_DIR = os.path.join(SCRATCH_DIR, "orig_buildings_backup")
NET_DIR = r"c:\Work\pulse\godot\assets\sprites\net"
QA_PATH = os.path.join(SCRATCH_DIR, "new_buildings_qa.png")
FONT_MONO = r"c:\Work\pulse\godot\assets\fonts\JetBrainsMono-Bold.ttf"

OUTLINE = (27, 30, 54, 255)
CANVAS = 160

WINNERS = [
    ("shop_kairo_mart.png", os.path.join(STEPS_DIR, "737", "media_0.png"), "Vector2(2.0, 3.0)", "footprint"),
    ("shop_mod_forge.png", os.path.join(STEPS_DIR, "738", "media_0.png"), "Vector2(2.0, 3.0)", "footprint"),
    ("shop_style_boutique.png", os.path.join(STEPS_DIR, "739", "media_0.png"), "Vector2(2.0, 3.0)", "footprint"),
    ("shop_chip_arcade.png", os.path.join(STEPS_DIR, "740", "media_0.png"), "Vector2(3.0, 2.0)", "footprint"),
    ("shop_data_cafe_v2.png", os.path.join(STEPS_DIR, "741", "media_0.png"), "Vector2(2.0, 2.0)", "footprint"),
    ("shop_task_hall.png", os.path.join(STEPS_DIR, "742", "media_0.png"), "Vector2(3.0, 2.0)", "footprint"),
    ("quarantine_gate.png", os.path.join(STEPS_DIR, "743", "media_1.png"), "Vector2(2.0, 1.0)", "footprint"),
]


def clean_alpha(im: Image.Image) -> Image.Image:
    out = im.convert("RGBA")
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = (0, 0, 0, 0)
            else:
                px[x, y] = (r, g, b, 255)
    return out


def measure_tip_and_walls(im: Image.Image) -> dict:
    """Finds the true bottom-most 2:1 corner tip & wall span WITHOUT warping the sprite."""
    px = im.load()
    w, h = im.size
    bb = im.getbbox()
    low = {}
    for x in range(bb[0], bb[2]):
        for y in range(h - 1, -1, -1):
            if px[x, y][3] >= 128:
                low[x] = y
                break
    max_y = max(low.values())
    bots = [x for x, y in low.items() if y >= max_y - 1]
    tip_x = (min(bots) + max(bots)) * 0.5
    tip_y = float(max_y)

    # Fit actual lower hull slopes (excluding outermost 10% where signs/awnings float)
    left_xs = [x for x in sorted(low.keys()) if x < min(bots) - 2 and low[x] > max_y - 46]
    right_xs = [x for x in sorted(low.keys()) if x > max(bots) + 2 and low[x] > max_y - 46]

    def slope_deg(xs, is_left):
        if len(xs) < 6:
            return 0.0
        sub = xs[int(len(xs) * 0.15):] if is_left else xs[:int(len(xs) * 0.85)]
        if len(sub) < 4:
            sub = xs
        mx = sum(sub) / len(sub)
        my = sum(low[x] for x in sub) / len(sub)
        num = sum((x - mx) * (low[x] - my) for x in sub)
        den = sum((x - mx) ** 2 for x in sub)
        return math.degrees(math.atan(abs(num / den))) if den > 1e-6 else 0.0

    lang = slope_deg(left_xs, True)
    rang = slope_deg(right_xs, False)

    # Measure wall base left_u & right_u right along the 2:1 line (excludes hanging signs higher up!)
    left_x = int(tip_x)
    right_x = int(tip_x)
    for x in range(int(tip_x), -1, -1):
        yl = int(round(tip_y - 0.5 * (tip_x - x)))
        if any(0 <= yl + dy < h and px[x, yl + dy][3] >= 128 for dy in range(-5, 3)):
            left_x = x
    for x in range(int(tip_x), w):
        yl = int(round(tip_y - 0.5 * (x - tip_x)))
        if any(0 <= yl + dy < h and px[x, yl + dy][3] >= 128 for dy in range(-5, 3)):
            right_x = x

    return {
        "tip_x": tip_x,
        "tip_y": tip_y,
        "tip_x_uv": tip_x / float(w),
        "tip_y_uv": tip_y / float(h),
        "left_u": left_x / float(w),
        "right_u": right_x / float(w),
        "flat_px": max(bots) - min(bots) + 1,
        "l_deg": lang,
        "r_deg": rang,
    }


def restore_core_fountain() -> tuple[Image.Image, dict]:
    """Restores untouched original core_fountain_v2.png centered cleanly on 160x160 (zero squash)."""
    src_path = os.path.join(BACKUP_DIR, "core_fountain_v2.png")
    orig = clean_alpha(Image.open(src_path))
    bb = orig.getbbox()
    crop = orig.crop(bb)
    out = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    px0 = (CANVAS - crop.width) // 2
    py0 = 148 - crop.height
    out.paste(crop, (px0, py0))
    out.save(os.path.join(NET_DIR, "core_fountain_v2.png"))

    # Compute exact virtual circumscribing 2:1 diamond around the untouched octagon
    px = out.load()
    nbb = out.getbbox()
    ly = max(y for y in range(CANVAS) if px[nbb[0] + 1, y][3] >= 128)
    ry = max(y for y in range(CANVAS) if px[nbb[2] - 2, y][3] >= 128)
    xc = (nbb[0] + nbb[2] - 1) * 0.5
    v_tip_y = min(158.0, max(ly + 0.5 * (xc - nbb[0]), ry + 0.5 * ((nbb[2] - 1) - xc), float(nbb[3] - 1) + 4.0))
    m = measure_tip_and_walls(out)
    m.update({
        "tip_x": xc,
        "tip_y": v_tip_y,
        "tip_x_uv": xc / float(CANVAS),
        "tip_y_uv": v_tip_y / float(CANVAS),
        "left_u": nbb[0] / float(CANVAS),
        "right_u": (nbb[2] - 1) / float(CANVAS),
    })
    return out, m


def measure_existing(fn: str) -> tuple[Image.Image, dict]:
    im = Image.open(os.path.join(NET_DIR, fn)).convert("RGBA")
    return im, measure_tip_and_walls(im)


def render_qa(items: list[dict]) -> None:
    cw, ch, pad = 320, 326, 12
    W = pad + 3 * (cw + pad)
    H = 54 + 3 * (ch + pad) + pad
    canvas = Image.new("RGBA", (W, H), (20, 22, 34, 255))
    d = ImageDraw.Draw(canvas)
    f_t = ImageFont.truetype(FONT_MONO, 15)
    f_s = ImageFont.truetype(FONT_MONO, 11)
    d.text((16, 16), "NEW PIXELLAB 160x160 BUILDINGS (UNCOMPRESSED)  //  CYAN = EXACT 2:1 (26.6 deg)", font=f_t, fill=(242, 240, 246, 255))

    for i, e in enumerate(items):
        col, row = i % 3, i // 3
        x0 = pad + col * (cw + pad)
        y0 = 54 + row * (ch + pad)
        d.rounded_rectangle([x0, y0, x0 + cw, y0 + ch], radius=8, fill=(30, 33, 49, 255), outline=(62, 68, 96, 255), width=1)
        d.text((x0 + 10, y0 + 8), e["file"], font=f_s, fill=(255, 210, 120, 255))
        bx, by = x0 + (cw - 240) // 2, y0 + 30
        d.rectangle([bx, by, bx + 240, by + 240], fill=(22, 24, 38, 255), outline=(50, 56, 80, 255), width=1)
        for k in range(-240, 480, 48):
            d.line([(bx, by + k), (bx + 240, by + k - 120)], fill=(38, 42, 62, 255), width=1)
            d.line([(bx, by + k), (bx + 240, by + k + 120)], fill=(38, 42, 62, 255), width=1)
        up = e["img"].resize((240, 240), Image.NEAREST)
        canvas.alpha_composite(up, (bx, by))
        m = e["m"]
        sc = 240.0 / float(CANVAS)
        tx, ty = bx + m["tip_x"] * sc, by + m["tip_y"] * sc
        lu_x, ru_x = bx + m["left_u"] * 240.0, bx + m["right_u"] * 240.0
        d.line([(tx, ty), (lu_x, ty - 0.5 * (tx - lu_x))], fill=(68, 229, 255, 255), width=2)
        d.line([(tx, ty), (ru_x, ty - 0.5 * (ru_x - tx))], fill=(68, 229, 255, 255), width=2)
        d.ellipse([tx - 4, ty - 4, tx + 4, ty + 4], fill=(240, 92, 255, 255), outline=(255, 255, 255, 255), width=1)
        d.text((x0 + 10, y0 + 278), f"L:{m['l_deg']:4.1f}° R:{m['r_deg']:4.1f}°  flat={m['flat_px']}px", font=f_s, fill=(225, 232, 245, 255))
        d.text((x0 + 10, y0 + 298), f"u=[{m['left_u']:.3f}..{m['right_u']:.3f}] {e['fp']} [{e['mode']}]", font=f_s, fill=(140, 210, 200, 255))

    canvas.save(QA_PATH)
    print("Saved QA sheet:", QA_PATH)


def main() -> None:
    items = []
    for out_name, src_path, fp, mode in WINNERS:
        im = clean_alpha(Image.open(src_path))
        if out_name == "quarantine_gate.png":
            # Flip horizontally so the wide golden portal arch faces SW (+Z) down the North avenue
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        im.save(os.path.join(NET_DIR, out_name))
        m = measure_tip_and_walls(im)
        items.append({"file": out_name, "img": im, "m": m, "fp": fp, "mode": mode})

    cf_im, cf_m = restore_core_fountain()
    items.append({"file": "core_fountain_v2.png", "img": cf_im, "m": cf_m, "fp": "Vector2(2.0, 2.0)", "mode": "footprint"})

    nb_im, nb_m = measure_existing("newsboard_kiosk.png")
    items.append({"file": "newsboard_kiosk.png", "img": nb_im, "m": nb_m, "fp": "Vector2(1.0, 1.0)", "mode": "height"})

    render_qa(items)

    # Also emit existing reference props unchanged
    props = []
    for fn, fp in [
        ("server_pillar.png", "Vector2(1.0, 1.0)"),
        ("cyber_planter.png", "Vector2(1.0, 1.0)"),
        ("plaza_bench.png", "Vector2(1.2, 0.7)"),
    ]:
        _, pm = measure_existing(fn)
        props.append({"file": fn, "m": pm, "fp": fp, "mode": "height"})

    print("\n--- GDScript NetBuildingDefs.SPECS ---")
    for e in items + props:
        m = e["m"]
        print(
            f'\t"{e["file"]}": {{"footprint": {e["fp"]}, "scale_mode": "{e["mode"]}", '
            f'"tip_x_uv": {m["tip_x_uv"]:.4f}, "tip_y_uv": {m["tip_y_uv"]:.4f}, '
            f'"left_u": {m["left_u"]:.4f}, "right_u": {m["right_u"]:.4f}}},'
        )


if __name__ == "__main__":
    main()
