"""Deterministic 64x64 pixel-art overworld character sprite builder.
Matches PULSE's texel density (64px per ~1.08u character) alongside 48x48 floor tiles
and enforces:
- ALL walk sheets face RIGHT (fixes Sera, Rook, Citizen A/B moonwalking)
- Sera frame-3 floating cross & stray overhead chess particles removed
- Hex orange collar bleed fully remapped to cobalt-blue
- Barista glowing cyan tablet replaced with warm cedar tray + steaming cream mug
- IRIS gets a true 4-frame alternating leg-stride walk cycle
- Crisp 1px #1B1E36 silhouette outlines and grounded y=62 baseline
"""
import colorsys
import os
from collections import deque
from PIL import Image, ImageDraw

ASSETS = r"c:\Work\pulse\godot\assets\sprites"
NET_DIR = os.path.join(ASSETS, "net")
OUT_DIR = os.path.join(NET_DIR, "ow_chars")
os.makedirs(OUT_DIR, exist_ok=True)

OUTLINE = (27, 30, 54, 255)  # #1B1E36


def remove_small_disconnected(img: Image.Image, min_pixels: int = 240, max_top_y: int = 44) -> Image.Image:
    """Removes small floating sparkle/chess artifacts above a character's silhouette."""
    src = img.convert("RGBA")
    w, h = src.size
    px = src.load()
    visited = [[False] * w for _ in range(h)]
    comps = []
    for y in range(h):
        for x in range(w):
            if not visited[y][x] and px[x, y][3] > 24:
                q = deque([(x, y)])
                visited[y][x] = True
                cells = []
                min_y = y
                max_y = y
                while q:
                    cx, cy = q.popleft()
                    cells.append((cx, cy))
                    if cy < min_y:
                        min_y = cy
                    if cy > max_y:
                        max_y = cy
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx] and px[nx, ny][3] > 24:
                            visited[ny][nx] = True
                            q.append((nx, ny))
                comps.append((cells, min_y, max_y))
    if not comps:
        return src
    # Keep the main largest body component and any large attached part (like legs/book); erase tiny floaters above waist
    largest = max(len(c[0]) for c in comps)
    for cells, _min_y, max_y in comps:
        if len(cells) < max(min_pixels, int(largest * 0.08)) and max_y < max_top_y:
            for cx, cy in cells:
                px[cx, cy] = (0, 0, 0, 0)
        elif len(cells) < 55:
            # Remove stray tiny detached sparkles everywhere around Sera
            for cx, cy in cells:
                px[cx, cy] = (0, 0, 0, 0)
    return src


def downsample_128_to_64(img: Image.Image, target_bottom_y: int = 62) -> Image.Image:
    """Clean crisp 2x2 pixel-art reduction from 128x128 -> 64x64 with #1B1E36 outline sharpening."""
    src = img.convert("RGBA")
    if src.size != (128, 128):
        src = src.resize((128, 128), Image.NEAREST)
    spx = src.load()
    raw = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    rpx = raw.load()

    for y in range(64):
        for x in range(64):
            samples = [
                spx[x * 2, y * 2],
                spx[x * 2 + 1, y * 2],
                spx[x * 2, y * 2 + 1],
                spx[x * 2 + 1, y * 2 + 1],
            ]
            opaque = [p for p in samples if p[3] >= 120]
            if len(opaque) < 2:
                continue
            # Prefer dark outline color only when at least 2 outline pixels agree, otherwise preserve vibrant fill
            darks = [p for p in opaque if (p[0] + p[1] + p[2]) < 130]
            if len(darks) >= 2:
                chosen = darks[0]
            else:
                non_dark = [p for p in opaque if (p[0] + p[1] + p[2]) >= 130]
                chosen = non_dark[0] if non_dark else opaque[0]
            # Snap near-black colors to universal #1B1E36 outline
            if chosen[0] < 38 and chosen[1] < 38 and chosen[2] < 54:
                chosen = OUTLINE
            else:
                chosen = (chosen[0], chosen[1], chosen[2], 255)
            rpx[x, y] = chosen

    # Gently pull outermost opaque contour toward #1B1E36 for crisp 1px pixel-art legibility
    edge_px = []
    for y in range(64):
        for x in range(64):
            if rpx[x, y][3] < 200:
                continue
            touches_empty = False
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if nx < 0 or nx >= 64 or ny < 0 or ny >= 64 or rpx[nx, ny][3] < 200:
                    touches_empty = True
                    break
            if touches_empty:
                edge_px.append((x, y))
    for x, y in edge_px:
        r, g, b, a = rpx[x, y]
        # Keep light faces/hands untouched if very bright skin; otherwise snap darkish contour tightly
        if (r + g + b) < 300:
            rpx[x, y] = OUTLINE
        else:
            rpx[x, y] = (int(r * 0.62 + 27 * 0.38), int(g * 0.62 + 30 * 0.38), int(b * 0.62 + 54 * 0.38), 255)

    # Ground-align bottom opaque pixel to target_bottom_y (leaves 1px transparent padding)
    bb = raw.getbbox()
    if bb is None:
        return raw
    cx_shift = 32 - (bb[0] + bb[2]) // 2
    cy_shift = (target_bottom_y + 1) - bb[3]
    out = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    out.paste(raw, (cx_shift, cy_shift))
    return out


def crop_strip(path: str, cols: int, row: int = 0) -> list[Image.Image]:
    im = Image.open(path).convert("RGBA")
    cw = im.width // cols
    ch = cw
    frames = []
    for i in range(cols):
        frames.append(im.crop((i * cw, row * ch, (i + 1) * cw, (row + 1) * ch)))
    return frames


def pack_strip(frames: list[Image.Image]) -> Image.Image:
    strip = Image.new("RGBA", (64 * len(frames), 64), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        strip.paste(f, (i * 64, 0))
    return strip


def fix_hex_from_kairo() -> Image.Image:
    """Recolor npc_kairo.png into Hex with wider hue sweep (0.015..0.19) to eliminate orange collar bleed."""
    img = Image.open(os.path.join(NET_DIR, "npc_kairo.png")).convert("RGBA")
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 16:
                continue
            if r < 34 and g < 34 and b < 46:
                continue
            rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
            hh, ss, vv = colorsys.rgb_to_hsv(rf, gf, bf)
            # Only protect true face/ear skin inside the head box (y 18..36, x 48..76)
            is_skin = (18 <= y <= 36) and (48 <= x <= 76) and (0.0 <= hh <= 0.10 or hh >= 0.96) and (0.14 <= ss <= 0.48) and (vv >= 0.65)
            if not is_skin and (0.0 <= hh <= 0.10 or hh >= 0.96) and (0.14 <= ss <= 0.48) and (vv >= 0.65) and (54 <= y <= 66) and (40 <= x <= 50):
                # Hand skin
                is_skin = True
            if is_skin:
                continue
            in_accent = (0.01 <= hh <= 0.19) and ss >= 0.28
            if in_accent:
                nr, ng, nb = colorsys.hsv_to_rgb(0.57, min(0.88, ss * 1.05), min(0.95, vv * 1.04))
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
            elif y < int(h * 0.30) and vv < 0.55:
                nr = min(1.0, rf * 0.75 + 0.045)
                ng = min(1.0, gf * 1.05 + 0.05)
                nb = min(1.0, bf * 1.35 + 0.08)
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
            elif y >= int(h * 0.28):
                nr = min(1.0, rf * 0.86)
                ng = min(1.0, gf * 0.95)
                nb = min(1.0, bf * 1.24)
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
    return downsample_128_to_64(img)


def fix_barista_tray() -> Image.Image:
    """Recolor the cyan tablet in-place into a warm walnut-cedar café menu board with cream lines."""
    img = Image.open(os.path.join(NET_DIR, "npc_barista.png")).convert("RGBA")
    px = img.load()
    tablet_coords = []
    for y in range(34, 58):
        for x in range(32, 64):
            r, g, b, a = px[x, y]
            if a < 16:
                continue
            rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
            hh, ss, vv = colorsys.rgb_to_hsv(rf, gf, bf)
            if 0.36 <= hh <= 0.62 and ss >= 0.14 and vv >= 0.35:
                tablet_coords.append((x, y, vv))
            elif vv >= 0.86 and ss <= 0.15 and 35 <= x <= 55 and 37 <= y <= 46:
                tablet_coords.append((x, y, vv))
    if tablet_coords:
        v_min = min(t[2] for t in tablet_coords)
        v_max = max(t[2] for t in tablet_coords)
        v_span = max(0.01, v_max - v_min)
        xs = [t[0] for t in tablet_coords]
        ys = [t[1] for t in tablet_coords]
        x0, x1 = min(xs), max(xs)
        y0, y1 = min(ys), max(ys)
        tset = {(t[0], t[1]) for t in tablet_coords}
        for x, y, vv in tablet_coords:
            # Keep crisp board edge slightly darker walnut shade
            on_edge = any((x + dx, y + dy) not in tset for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            rel_v = (vv - v_min) / v_span
            if on_edge:
                px[x, y] = (74, 50, 41, 255)  # #4A3229
            elif rel_v >= 0.68:
                px[x, y] = (140, 99, 74, 255)  # #8C634A
            else:
                px[x, y] = (110, 73, 53, 255)  # #6E4935
        # Add two subtle cream horizontal menu lines tilted along the board interior
        for frac in (0.36, 0.60):
            ly = int(round(y0 + (y1 - y0) * frac))
            for lx in range(x0 + 4, x1 - 4):
                ty = ly + int(round((lx - x0) * 0.18))
                if (lx, ty) in tset and (lx - 1, ty) in tset and (lx + 1, ty) in tset:
                    px[lx, ty] = (238, 226, 206, 255)  # #EEE2CE
    return downsample_128_to_64(img)


def _remove_tiny_stray_components(img: Image.Image, min_pixels: int = 12) -> Image.Image:
    """Removes tiny detached stray pixels/lines left over after limb separation."""
    src = img.convert("RGBA")
    w, h = src.size
    px = src.load()
    visited = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            if not visited[y][x] and px[x, y][3] > 24:
                q = deque([(x, y)])
                visited[y][x] = True
                cells = []
                while q:
                    cx, cy = q.popleft()
                    cells.append((cx, cy))
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx] and px[nx, ny][3] > 24:
                            visited[ny][nx] = True
                            q.append((nx, ny))
                if len(cells) < min_pixels:
                    for cx, cy in cells:
                        px[cx, cy] = (0, 0, 0, 0)
    return src


def synthesize_iris_walk(idle_f0_64: Image.Image) -> Image.Image:
    """Builds a real 4-frame alternating leg-stride walk cycle from IRIS frame-0 base
    using a continuous leg-valley split + stray-component cleanup (zero horizontal gaps)."""
    base = idle_f0_64.convert("RGBA")
    hip_y = 33

    top_body = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    leg_l = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    leg_r = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    bpx = base.load()
    tpx = top_body.load()
    lpx = leg_l.load()
    rpx = leg_r.load()

    for y in range(64):
        split_x = 31 if y <= 41 else 29
        for x in range(64):
            c = bpx[x, y]
            if c[3] < 16:
                continue
            if y <= hip_y + 1:
                tpx[x, y] = c
            if y >= hip_y:
                if x < split_x:
                    lpx[x, y] = c
                else:
                    rpx[x, y] = c

    # (left_dx, left_dy, right_dx, right_dy, body_dy) — keep vertical offsets <= 1px so knees/hips never detach
    poses = [
        (2, 0, -2, 0, 0),
        (0, 0, 0, -1, 0),
        (-2, 0, 2, 0, 0),
        (0, -1, 0, 0, 0),
    ]
    frames = []
    for ldx, ldy, rdx, rdy, bdy in poses:
        fr = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        # Shift pixels explicitly via canvas helper so negative offsets never clip/misalign
        for layer, dx, dy in ((leg_l, ldx, ldy), (leg_r, rdx, rdy), (top_body, 0, bdy)):
            tmp = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
            sp = layer.load()
            tp = tmp.load()
            for yy in range(64):
                ny = yy + dy
                if 0 <= ny < 64:
                    for xx in range(64):
                        nx = xx + dx
                        if 0 <= nx < 64 and sp[xx, yy][3] > 0:
                            tp[nx, ny] = sp[xx, yy]
            fr.alpha_composite(tmp)
        frames.append(_remove_tiny_stray_components(fr, min_pixels=12))
    return pack_strip(frames)


def main() -> None:
    # 1. Playable Agents — guarded so regenerating NPCs never clobbers PixelLab 2-angle casual sprites
    if os.environ.get("OVERWRITE_AGENTS") == "1":
        # Irene (already facing RIGHT)
        irene_idle = downsample_128_to_64(Image.open(os.path.join(ASSETS, "characters", "irene", "model.png")))
        irene_idle.save(os.path.join(OUT_DIR, "ow_irene.png"))
        irene_walk = [downsample_128_to_64(f) for f in crop_strip(os.path.join(ASSETS, "characters", "irene", "walk.png"), 4)]
        pack_strip(irene_walk).save(os.path.join(OUT_DIR, "ow_irene_walk.png"))

        # Sera (flip RIGHT + remove floating chess cross & stray sparkles on all 4 frames)
        sera_raw_idle = remove_small_disconnected(Image.open(os.path.join(ASSETS, "characters", "sera", "model.png")))
        sera_idle = downsample_128_to_64(sera_raw_idle.transpose(Image.FLIP_LEFT_RIGHT))
        sera_idle.save(os.path.join(OUT_DIR, "ow_sera.png"))
        sera_walk = []
        for f in crop_strip(os.path.join(ASSETS, "characters", "sera", "walk.png"), 4):
            cleaned = remove_small_disconnected(f, min_pixels=260, max_top_y=48)
            sera_walk.append(downsample_128_to_64(cleaned.transpose(Image.FLIP_LEFT_RIGHT)))
        pack_strip(sera_walk).save(os.path.join(OUT_DIR, "ow_sera_walk.png"))

        # Rook (flip RIGHT)
        rook_idle = downsample_128_to_64(Image.open(os.path.join(ASSETS, "characters", "rook", "model.png")).transpose(Image.FLIP_LEFT_RIGHT))
        rook_idle.save(os.path.join(OUT_DIR, "ow_rook.png"))
        rook_walk = [downsample_128_to_64(f.transpose(Image.FLIP_LEFT_RIGHT)) for f in crop_strip(os.path.join(ASSETS, "characters", "rook", "walk.png"), 4)]
        pack_strip(rook_walk).save(os.path.join(OUT_DIR, "ow_rook_walk.png"))

    # 2. IRIS — 8-frame idle + genuine synthesized 4-frame leg-stride walk cycle
    iris_frames = [downsample_128_to_64(f) for f in crop_strip(os.path.join(ASSETS, "characters", "iris", "model.png"), 8)]
    pack_strip(iris_frames).save(os.path.join(OUT_DIR, "ow_iris.png"))
    synthesize_iris_walk(iris_frames[0]).save(os.path.join(OUT_DIR, "ow_iris_walk.png"))

    # 3. Named NPCs — guarded so regenerating citizens/IRIS never clobbers PixelLab de-cloned NPCs
    if os.environ.get("OVERWRITE_NPCS") == "1":
        for out_name, src_name in [
            ("ow_kairo.png", "npc_kairo.png"),
            ("ow_prisma.png", "npc_prisma.png"),
            ("ow_pop.png", "npc_pop.png"),
            ("ow_handler.png", "npc_handler.png"),
            ("ow_sentinel.png", "npc_sentinel.png"),
            ("ow_archivist.png", "npc_archivist.png"),
        ]:
            src = Image.open(os.path.join(NET_DIR, src_name))
            downsample_128_to_64(src).save(os.path.join(OUT_DIR, out_name))

        fix_hex_from_kairo().save(os.path.join(OUT_DIR, "ow_hex.png"))
        fix_barista_tray().save(os.path.join(OUT_DIR, "ow_barista.png"))

    # 4. Citizens A & B — single-row 4-frame RIGHT-facing walk sheets + matched idles
    downsample_128_to_64(Image.open(os.path.join(NET_DIR, "npc_citizen_a.png")).transpose(Image.FLIP_LEFT_RIGHT)).save(os.path.join(OUT_DIR, "ow_citizen_a.png"))
    cit_a_walk = [downsample_128_to_64(f.transpose(Image.FLIP_LEFT_RIGHT)) for f in crop_strip(os.path.join(NET_DIR, "npc_citizen_a_walk.png"), 4, row=1)]
    pack_strip(cit_a_walk).save(os.path.join(OUT_DIR, "ow_citizen_a_walk.png"))

    downsample_128_to_64(Image.open(os.path.join(NET_DIR, "npc_citizen_b.png")).transpose(Image.FLIP_LEFT_RIGHT)).save(os.path.join(OUT_DIR, "ow_citizen_b.png"))
    cit_b_walk = [downsample_128_to_64(f.transpose(Image.FLIP_LEFT_RIGHT)) for f in crop_strip(os.path.join(NET_DIR, "npc_citizen_b_walk.png"), 4, row=1)]
    pack_strip(cit_b_walk).save(os.path.join(OUT_DIR, "ow_citizen_b_walk.png"))

    print(f"Generated matched 64x64 right-facing overworld sprites in {OUT_DIR}")


if __name__ == "__main__":
    main()
