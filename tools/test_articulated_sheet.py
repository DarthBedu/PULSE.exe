#!/usr/bin/env python3
"""Build and verify articulated pixel-art battle sprite sheet using the actual
high-detail Character Creator layers (art/creator/*.png) with 2D skeletal
articulation (3/4 turned head & torso, 2-bone piecewise row-warped legs & boots,
multi-shaded outlined 2-bone arms, and Tron/Cybernetic combat weapons & VFX).
"""
import os, json, math
import numpy as np
from PIL import Image

B_FW = 149
B_FH = 133
B_AX = 75
B_AY = 119
B_NF = 26

C_OUTLINE     = (14, 12, 24, 255)
C_CYAN_BRIGHT = (232, 255, 255, 255)
C_CYAN_NEON   = (95, 245, 255, 255)
C_CYAN_MID    = (25, 190, 185, 255)
C_CYAN_DARK   = (12, 65, 88, 255)
C_RED_GLITCH  = (255, 68, 105, 255)

def hex_to_rgba(h, alpha=255):
    h = h.lstrip('#')
    if len(h) == 3:
        h = ''.join([c*2 for c in h])
    v = int(h, 16)
    return ((v >> 16) & 255, (v >> 8) & 255, v & 255, alpha)

with open('art/creator/parts.json', 'r', encoding='utf-8') as f:
    MAN = json.load(f)

IMG_CACHE = {}
def get_img_data(src):
    if src not in IMG_CACHE:
        im = Image.open(src).convert('RGBA')
        IMG_CACHE[src] = np.array(im, dtype=np.uint8)
    return IMG_CACHE[src]

def pick(lst, item_id):
    for o in lst:
        if o['id'] == item_id:
            return o
    return lst[0] if lst else None

def get_targets(look):
    cols = MAN['colours']
    mapping = {'skin': 'skin', 'hairColor': 'hair', 'eyes': 'eyes', 'outfitColor': 'outfit'}
    t = {}
    for lk, ck in mapping.items():
        e = pick(cols.get(ck, []), look.get(lk))
        if e and 'ramps' in e:
            t.update(e['ramps'])
    return t

def recolor_layer(cat, part_id, T):
    part = pick(MAN['parts'][cat], part_id)
    arr = get_img_data(part['src']).copy()
    cmap = {}
    for role, src_hexes in (part.get('ramps') or {}).items():
        dst_hexes = T.get(role)
        if not dst_hexes:
            continue
        for i, sh in enumerate(src_hexes):
            dh = dst_hexes[min(i, len(dst_hexes) - 1)]
            cmap[hex_to_rgba(sh)[:3]] = hex_to_rgba(dh)[:3]
    mask = arr[..., 3] > 0
    ys, xs = np.nonzero(mask)
    for y, x in zip(ys, xs):
        rgb = (int(arr[y, x, 0]), int(arr[y, x, 1]), int(arr[y, x, 2]))
        if rgb in cmap:
            nr, ng, nb = cmap[rgb]
            arr[y, x, 0] = nr
            arr[y, x, 1] = ng
            arr[y, x, 2] = nb
    return arr, part

def compose_layers(look):
    T = get_targets(look)
    layers = {}
    parts = {}
    for cat in MAN['order']:
        arr, part = recolor_layer(cat, look.get(cat, 'base'), T)
        layers[cat] = arr
        parts[cat] = part
    return layers, parts, T

class FrameBuf:
    def __init__(self, w=B_FW, h=B_FH):
        self.w = w
        self.h = h
        self.data = np.zeros((h, w, 4), dtype=np.uint8)

    def put(self, x, y, col, alpha_blend=False):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            a = int(col[3])
            if a <= 0:
                return
            if not alpha_blend or a >= 250 or self.data[y, x, 3] == 0:
                self.data[y, x] = col
            else:
                da = int(self.data[y, x, 3])
                oa = a + ((da * (255 - a)) // 255)
                if oa > 0:
                    for c in range(3):
                        self.data[y, x, c] = (int(col[c]) * a + int(self.data[y, x, c]) * da * (255 - a) // 255) // oa
                    self.data[y, x, 3] = oa

    def rect(self, x, y, w, h, col, alpha_blend=False):
        x0, y0 = int(round(x)), int(round(y))
        for yy in range(y0, y0 + int(round(h))):
            for xx in range(x0, x0 + int(round(w))):
                self.put(xx, yy, col, alpha_blend)

    def line(self, x0, y0, x1, y1, col, alpha_blend=False):
        x0, y0, x1, y1 = int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1))
        dx = abs(x1 - x0)
        dy = -abs(y1 - y0)
        sx = 1 if x0 < x1 else -1
        sy = 1 if y0 < y1 else -1
        err = dx + dy
        while True:
            self.put(x0, y0, col, alpha_blend)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def capsule(self, x0, y0, x1, y1, r, col_top, col_mid, col_bot, outline_col=C_OUTLINE):
        """Draw a rich multi-shaded pixel-art limb segment with 1px dark outline."""
        x0, y0, x1, y1 = float(x0), float(y0), float(x1), float(y1)
        ro = r + 1.0
        ro2 = ro * ro
        r2 = (r - 0.1) ** 2
        xmin = int(min(x0, x1) - ro - 1)
        xmax = int(max(x0, x1) + ro + 1)
        ymin = int(min(y0, y1) - ro - 1)
        ymax = int(max(y0, y1) + ro + 1)
        dx = x1 - x0
        dy = y1 - y0
        l2 = dx * dx + dy * dy
        for yy in range(ymin, ymax + 1):
            for xx in range(xmin, xmax + 1):
                t = 0.0 if l2 == 0 else max(0.0, min(1.0, ((xx - x0) * dx + (yy - y0) * dy) / l2))
                px = x0 + t * dx
                py = y0 + t * dy
                d2 = (xx - px) ** 2 + (yy - py) ** 2
                if r2 < d2 <= ro2:
                    self.put(xx, yy, outline_col)
        for yy in range(ymin, ymax + 1):
            for xx in range(xmin, xmax + 1):
                t = 0.0 if l2 == 0 else max(0.0, min(1.0, ((xx - x0) * dx + (yy - y0) * dy) / l2))
                px = x0 + t * dx
                py = y0 + t * dy
                d2 = (xx - px) ** 2 + (yy - py) ** 2
                if d2 <= r2:
                    ny = (yy - py)
                    if ny < -0.55:
                        self.put(xx, yy, col_top)
                    elif ny > 0.65:
                        self.put(xx, yy, col_bot)
                    else:
                        self.put(xx, yy, col_mid)

def extract_anatomy_layers(layers, parts, T):
    """Build combined 128x128 sub-layers from comp.layers for articulated animation."""
    N = 128
    body = layers['body']
    outfit = layers['outfit']
    face = layers['face']
    hair = layers['hair']
    face_part = parts.get('face') or {}
    skin = [hex_to_rgba(x) for x in T.get('skin', ['#f5c5ad', '#d88b7c', '#a04e51'])]
    lash_col = hex_to_rgba(face_part.get('lash', '#161023'))

    # 1. Combined lower body + torso (body + outfit)
    bo = body.copy()
    m = outfit[..., 3] > 0
    bo[m] = outfit[m]

    def build_head(eye_mode='normal'):
        # Base head dome from body (y = 18..46, x = 44..72)
        hc = np.zeros((N, N, 4), dtype=np.uint8)
        for y in range(18, 47):
            for x in range(44, 73):
                if body[y, x, 3] > 0:
                    hc[y, x] = body[y, x]

        # Prepare face copy with eye_mode (blink or visor) BEFORE hair overlay
        fc = face.copy()
        if eye_mode == 'blink':
            for ex, ey, ew, eh in (face_part.get('eyes') or [[51, 34, 5, 4], [62, 34, 5, 4]]):
                for yy in range(ey, ey + eh):
                    for xx in range(ex, ex + ew):
                        if 0 <= yy < N and 0 <= xx < N:
                            fc[yy, xx] = skin[0]
                l_row = face_part.get('lashRow', ey + eh - 1)
                for xx in range(ex, ex + ew):
                    if 0 <= l_row < N and 0 <= xx < N:
                        fc[l_row, xx] = lash_col

        # Shift face +2px East inside the head dome so character looks 3/4 East!
        for y in range(18, 46):
            for x in range(44, 72):
                if fc[y, x, 3] > 0:
                    tx = x + 2
                    if tx < N and hc[y, tx, 3] > 0:
                        hc[y, tx] = fc[y, x]

        if eye_mode == 'visor':
            # Subtle cyan tactical eye glint on the pupils (under hair bangs!)
            for ex, ey, ew, eh in (face_part.get('eyes') or [[51, 34, 5, 4], [62, 34, 5, 4]]):
                px = min(N - 1, ex + 2 + ew // 2)
                py = min(N - 1, ey + eh // 2)
                hc[py, px] = C_CYAN_BRIGHT

        # Overlay hair (y = 12..47) shifted +1px East on crown/fringe
        for y in range(12, 47):
            for x in range(36, 82):
                if hair[y, x, 3] > 0:
                    tx = x + (1 if x >= 55 else 0)
                    if 0 <= tx < N:
                        hc[y, tx] = hair[y, x]
        return hc

    heads = {
        'normal': build_head('normal'),
        'blink':  build_head('blink'),
        'visor':  build_head('visor')
    }

    # Back/flowing hair below y = 46 (for long hair & ponytail)
    back_hair = np.zeros((N, N, 4), dtype=np.uint8)
    for y in range(45, 82):
        for x in range(34, 82):
            if hair[y, x, 3] > 0:
                back_hair[y, x] = hair[y, x]

    return bo, heads, back_hair

def draw_floor_hex(buf, cx, cy, phase=0, intense=False):
    rx = 26 + (2 if intense else 0)
    ry = 6 + (1 if intense else 0)
    pts = [
        (cx - rx, cy),
        (cx - (rx // 2), cy - ry),
        (cx + (rx // 2), cy - ry),
        (cx + rx, cy),
        (cx + (rx // 2), cy + ry),
        (cx - (rx // 2), cy + ry),
    ]
    outer_col = C_CYAN_BRIGHT if intense else C_CYAN_MID
    inner_col = C_CYAN_NEON if intense else C_CYAN_DARK
    for i in range(6):
        p0 = pts[i]
        p1 = pts[(i + 1) % 6]
        buf.line(p0[0], p0[1], p1[0], p1[1], outer_col if ((i + phase) & 1) == 0 else inner_col)
        buf.rect(p0[0] - 1, p0[1] - 1, 3, 3, C_CYAN_BRIGHT if i == (phase % 6) else C_CYAN_NEON)
    for dx in (-14, 0, 14):
        buf.put(cx + dx, cy, C_CYAN_BRIGHT)

def draw_articulated_leg(buf, bo, is_front, hip_x, hip_y, knee_x, knee_y, foot_x, foot_y):
    """Articulate a leg from bo (y=83..116) using 2-bone piecewise row-mapping."""
    x_min = 59 if is_front else 48
    x_max = 69 if is_front else 58
    src_cx = 64 if is_front else 53

    # 1. Thigh: (hip_x, hip_y) -> (knee_x, knee_y), src_y = 83..98
    y0, y1 = int(round(hip_y)), int(round(knee_y))
    dy = max(1, y1 - y0)
    for dst_y in range(y0, y1 + 1):
        t = (dst_y - y0) / dy
        src_y = int(round(83 + t * (98 - 83)))
        cur_cx = int(round(hip_x + t * (knee_x - hip_x)))
        for src_x in range(x_min, x_max + 1):
            col = bo[src_y, src_x]
            if col[3] > 0:
                buf.put(cur_cx + (src_x - src_cx), dst_y, col)

    # 2. Shin: (knee_x, knee_y) -> (foot_x, foot_y - 6), src_y = 98..110
    sy0, sy1 = int(round(knee_y)), int(round(foot_y - 6))
    sdy = max(1, sy1 - sy0)
    for dst_y in range(sy0, sy1 + 1):
        t = (dst_y - sy0) / sdy
        src_y = int(round(98 + t * (110 - 98)))
        cur_cx = int(round(knee_x + t * (foot_x - knee_x)))
        for src_x in range(x_min, x_max + 1):
            col = bo[src_y, src_x]
            if col[3] > 0:
                buf.put(cur_cx + (src_x - src_cx), dst_y, col)

    # 3. Boot: src_y = 110..116 (7 rows), anchored at (foot_x, foot_y - 6 .. foot_y)
    boot_cx = 64 if is_front else 52
    bx_min = 59 if is_front else 47
    bx_max = 70 if is_front else 58
    for by in range(7):
        src_y = 110 + by
        dst_y = int(round(foot_y - 6 + by))
        toe_shift = 1 if (by >= 3 and is_front) else 0
        for src_x in range(bx_min, bx_max + 1):
            col = bo[src_y, src_x]
            if col[3] > 0:
                buf.put(int(round(foot_x)) + (src_x - boot_cx) + toe_shift, dst_y, col)
                if toe_shift and src_x == bx_max - 1:
                    buf.put(int(round(foot_x)) + (src_x - boot_cx) + 2, dst_y, col)

def draw_articulated_agent(buf, bo, heads, back_hair, look, T, frame_idx, p):
    """Render the full articulated character in pose p."""
    skin = [hex_to_rgba(x) for x in T.get('skin', ['#f5c5ad', '#d88b7c', '#a04e51'])]
    outfit = [hex_to_rgba(x) for x in T.get('outfit', ['#5e6173', '#3e425d', '#302d49', '#201c39', '#161023'])]
    accent = [hex_to_rgba(x) for x in T.get('accent', ['#38aaab', '#317d89'])]

    hip_dx = p.get('hip_dx', 0)
    hip_dy = p.get('hip_dy', 0)
    torso_lean = p.get('torso_lean', 2)
    torso_squash = p.get('torso_squash', 0)
    head_dx = p.get('head_dx', 0)
    head_dy = p.get('head_dy', 0)
    coat_sway = p.get('coat_sway', 0)
    hair_sway = p.get('hair_sway', 0)

    hip_x = B_AX + hip_dx
    hip_y = B_AY - 34 + hip_dy
    sh_x = hip_x + torso_lean
    sh_y = hip_y - 36 + torso_squash

    r_foot_x = B_AX + p.get('r_foot_dx', -11)
    r_foot_y = B_AY + p.get('r_foot_dy', -2)
    r_knee_x = B_AX + p.get('r_knee_dx', -8)
    r_knee_y = B_AY - 17 + p.get('r_knee_dy', hip_dy // 2)

    f_foot_x = B_AX + p.get('f_foot_dx', 10)
    f_foot_y = B_AY + p.get('f_foot_dy', 0)
    f_knee_x = B_AX + p.get('f_knee_dx', 12)
    f_knee_y = B_AY - 16 + p.get('f_knee_dy', hip_dy // 2)

    # 1. REAR ARM (behind torso)
    r_sh_x, r_sh_y = sh_x - 6, sh_y + 6
    r_el_x = r_sh_x + p.get('r_el_dx', -5)
    r_el_y = r_sh_y + p.get('r_el_dy', 9)
    r_ha_x = r_el_x + p.get('r_ha_dx', 7)
    r_ha_y = r_el_y + p.get('r_ha_dy', -2)

    buf.capsule(r_sh_x, r_sh_y, r_el_x, r_el_y, 2.7, outfit[1], outfit[2], outfit[3])
    buf.capsule(r_el_x, r_el_y, r_ha_x, r_ha_y, 2.4, outfit[1], outfit[2], outfit[3])
    buf.rect(r_ha_x - 2, r_ha_y - 2, 5, 5, C_OUTLINE)
    buf.rect(r_ha_x - 1, r_ha_y - 1, 3, 3, skin[1])

    # 2. FLOWING BACK HAIR & COAT TAILS
    head_base_x = sh_x + 1 + head_dx
    head_base_y = sh_y + 1 + head_dy
    for src_y in range(46, 80):
        t = (src_y - 46) / 34.0
        sway = int(round(hair_sway * t))
        dst_y = head_base_y + (src_y - 46)
        for src_x in range(36, 78):
            col = back_hair[src_y, src_x]
            if col[3] > 0:
                buf.put(head_base_x + (src_x - 58) + sway, dst_y, col)

    if look.get('outfit') == 'coat':
        for src_y in range(82, 106):
            t = (src_y - 82) / 24.0
            sway = int(round(coat_sway * t))
            dst_y = int(round(hip_y)) + (src_y - 84)
            for src_x in list(range(41, 48)) + list(range(68, 76)):
                col = bo[src_y, src_x]
                if col[3] > 0:
                    buf.put(int(round(hip_x)) + (src_x - 58) + sway, dst_y, col)

    # 3. REAR LEG
    draw_articulated_leg(buf, bo, False, hip_x - 5, hip_y, r_knee_x, r_knee_y, r_foot_x, r_foot_y)

    # 4. FRONT LEG
    draw_articulated_leg(buf, bo, True, hip_x + 5, hip_y, f_knee_x, f_knee_y, f_foot_x, f_foot_y)

    # 5. CORE TORSO & PELVIS (cleanly isolated from static hanging arms!)
    ty0, ty1 = int(round(sh_y)), int(round(hip_y + 1))
    tdy = max(1, ty1 - ty0)
    for dst_y in range(ty0, ty1 + 1):
        t = (dst_y - ty0) / tdy
        src_y = int(round(46 + t * (85 - 46)))
        cur_cx = int(round(sh_x + t * (hip_x - sh_x)))
        # Clean anatomical torso bounds (excludes hanging arms at x <= 48 and x >= 68)
        tx_min = 49 if src_y >= 75 else 50
        tx_max = 67 if src_y >= 75 else 66
        for src_x in range(tx_min, tx_max + 1):
            col = bo[src_y, src_x]
            if col[3] > 0:
                east_shift = 1 if (53 <= src_x <= 64 and src_y < 76) else 0
                out_col = C_OUTLINE if (src_x == tx_min or src_x == tx_max) else col
                buf.put(cur_cx + (src_x - 58) + east_shift, dst_y, out_col)

    # Glowing Cybernetic Chest Reactor Conduit
    core_x = int(round((sh_x + hip_x) / 2)) + 3
    core_y = int(round(sh_y + 12))
    buf.rect(core_x - 1, core_y - 1, 4, 4, C_OUTLINE)
    buf.rect(core_x, core_y, 2, 2, C_CYAN_BRIGHT if (frame_idx % 2 == 0) else C_CYAN_NEON)

    # 6. HEAD, FACE & HAIR (src_y = 12..46)
    eye_state = p.get('eye_state', 'normal')
    head_canvas = heads.get(eye_state, heads['normal'])
    for src_y in range(12, 47):
        dst_y = int(round(head_base_y - (46 - src_y)))
        for src_x in range(36, 82):
            col = head_canvas[src_y, src_x]
            if col[3] > 0:
                buf.put(int(round(head_base_x)) + (src_x - 58), dst_y, col)

    # 7. FRONT ARM (drawn in front of torso)
    f_sh_x, f_sh_y = sh_x + 6, sh_y + 6
    f_el_x = f_sh_x + p.get('f_el_dx', 4)
    f_el_y = f_sh_y + p.get('f_el_dy', 9)
    f_ha_x = f_el_x + p.get('f_ha_dx', 9)
    f_ha_y = f_el_y + p.get('f_ha_dy', -3)

    buf.capsule(f_sh_x, f_sh_y, f_el_x, f_el_y, 2.8, outfit[0], outfit[1], outfit[2])
    buf.line(f_sh_x - 1, f_sh_y - 2, f_sh_x + 2, f_sh_y - 1, accent[0])
    buf.capsule(f_el_x, f_el_y, f_ha_x, f_ha_y, 2.5, outfit[0], outfit[1], outfit[2])
    buf.line(f_el_x + 2, f_el_y, f_ha_x - 1, f_ha_y, accent[0])
    buf.rect(f_ha_x - 2, f_ha_y - 2, 5, 5, C_OUTLINE)
    buf.rect(f_ha_x - 1, f_ha_y - 1, 3, 3, skin[0])
    buf.put(f_ha_x, f_ha_y, accent[0])

    return {
        'sh_x': sh_x, 'sh_y': sh_y,
        'hip_x': hip_x, 'hip_y': hip_y,
        'head_x': head_base_x, 'head_y': head_base_y - 14,
        'f_ha_x': f_ha_x, 'f_ha_y': f_ha_y,
        'r_ha_x': r_ha_x, 'r_ha_y': r_ha_y
    }

def draw_buster_cannon(buf, cx, cy, outfit, accent, firing=False):
    """Draw a detailed multi-shaded Arm-Mounted Cyber Buster Cannon around forearm/hand (cx, cy)."""
    x0, y0 = int(round(cx - 6)), int(round(cy - 5))
    # Main armored barrel (20 x 10)
    buf.rect(x0, y0, 20, 10, C_OUTLINE)
    buf.rect(x0 + 1, y0 + 1, 18, 2, outfit[0])
    buf.rect(x0 + 1, y0 + 3, 18, 4, outfit[1])
    buf.rect(x0 + 1, y0 + 7, 18, 2, outfit[3])
    # Top sight fin & rear cuff
    buf.rect(x0 + 2, y0 - 2, 7, 3, C_OUTLINE)
    buf.rect(x0 + 3, y0 - 1, 5, 1, accent[0])
    buf.rect(x0 - 2, y0 + 1, 3, 8, C_OUTLINE)
    buf.rect(x0 - 1, y0 + 2, 2, 6, outfit[2])
    # Glowing plasma vents along core
    for vx in (x0 + 4, x0 + 8, x0 + 12):
        buf.rect(vx, y0 + 3, 2, 4, C_CYAN_BRIGHT if firing else C_CYAN_NEON)
    # Heavy muzzle collar
    buf.rect(x0 + 16, y0 - 1, 5, 12, C_OUTLINE)
    buf.rect(x0 + 17, y0, 3, 10, accent[0])
    buf.rect(x0 + 18, y0 + 2, 2, 6, C_CYAN_BRIGHT if firing else C_CYAN_NEON)

def build_battle_sheet(look):
    layers, parts, T = compose_layers(look)
    bo, heads, back_hair = extract_anatomy_layers(layers, parts, T)
    outfit = [hex_to_rgba(x) for x in T.get('outfit', ['#5e6173', '#3e425d', '#302d49', '#201c39', '#161023'])]
    accent = [hex_to_rgba(x) for x in T.get('accent', ['#38aaab', '#317d89'])]

    frames = []

    # -------------------------------------------------------------------------
    # 1. IDLE (Frames 0..7): Dynamic 3/4 Combat Guard + Holographic Command HUD
    # -------------------------------------------------------------------------
    idle_hip_dy   = [0, 1, 2, 2, 1, 0, -1, 0]
    idle_lean     = [2, 2, 3, 3, 2, 1,  1, 2]
    idle_head_dy  = [0, 0, 1, 2, 2, 1,  0, 0]
    idle_coat     = [-1, 0, 2, 3, 2, 0, -2, -1]
    idle_hair     = [0, 1, 2, 2, 1, 0, -1, 0]
    idle_arm_dy   = [-4, -3, -2, -3, -4, -5, -5, -4]
    for i in range(8):
        buf = FrameBuf()
        draw_floor_hex(buf, B_AX, B_AY, phase=i, intense=False)
        info = draw_articulated_agent(buf, bo, heads, back_hair, look, T, i, {
            'hip_dy': idle_hip_dy[i],
            'torso_lean': idle_lean[i],
            'head_dy': idle_head_dy[i],
            'coat_sway': idle_coat[i],
            'hair_sway': idle_hair[i],
            'r_foot_dx': -11, 'r_foot_dy': -2, 'r_knee_dx': -8,
            'f_foot_dx': 10,  'f_foot_dy': 0,  'f_knee_dx': 12 + (1 if idle_hip_dy[i] > 0 else 0),
            'r_el_dx': -5, 'r_el_dy': 8, 'r_ha_dx': 7,  'r_ha_dy': -2,
            'f_el_dx': 4,  'f_el_dy': 9, 'f_ha_dx': 10, 'f_ha_dy': idle_arm_dy[i],
            'eye_state': 'blink' if i == 6 else 'normal'
        })
        # Floating 3D isometric holographic tactical shield/telemetry HUD
        hx, hy = int(round(info['f_ha_x'] + 7)), int(round(info['f_ha_y'] - 2))
        # Subtle projection beam from gauntlet to hologram
        buf.line(info['f_ha_x'] + 2, info['f_ha_y'], hx, hy - 4, C_CYAN_DARK)
        buf.line(info['f_ha_x'] + 2, info['f_ha_y'], hx, hy + 2, C_CYAN_DARK)
        # Isometric holo-panel
        buf.line(hx, hy - 8, hx + 8, hy - 11, C_CYAN_NEON)
        buf.line(hx, hy + 6, hx + 8, hy + 3, C_CYAN_NEON)
        buf.line(hx, hy - 8, hx, hy + 6, C_CYAN_NEON)
        buf.line(hx + 8, hy - 11, hx + 8, hy + 3, C_CYAN_BRIGHT)
        for r_off in (-4, 0, 4):
            buf.line(hx + 2, hy + r_off - 1, hx + 6, hy + r_off - 3, C_CYAN_BRIGHT if r_off == 0 else C_CYAN_MID)
        # Orbiting cyber telemetry nodes
        for n in range(3):
            ang = (i * math.pi / 4.0) + (n * 2.0 * math.pi / 3.0)
            nx = int(round(hx + 4 + math.cos(ang) * 9))
            ny = int(round(hy - 2 + math.sin(ang) * 8))
            buf.rect(nx - 1, ny - 1, 3, 3, C_OUTLINE)
            buf.put(nx, ny, C_CYAN_BRIGHT if n == (i % 3) else C_CYAN_NEON)
        frames.append(buf)

    # -------------------------------------------------------------------------
    # 2. MOVE (Frames 8..10): Cyber-Dash / Tron Phase Warp
    # -------------------------------------------------------------------------
    # Frame 8: Deep Pre-Dash Coil + Holographic Phase Echo
    f8 = FrameBuf()
    draw_floor_hex(f8, B_AX, B_AY, phase=1, intense=True)
    ghost8 = FrameBuf()
    draw_articulated_agent(ghost8, bo, heads, back_hair, look, T, 8, {
        'hip_dx': -10, 'hip_dy': 5, 'torso_lean': 5, 'torso_squash': 2,
        'r_foot_dx': -22, 'f_foot_dx': 0
    })
    for y in range(B_FH):
        for x in range(B_FW):
            if ghost8.data[y, x, 3] > 0 and ((x + y) % 2 == 0):
                f8.put(x, y, C_CYAN_DARK if (y % 2 == 0) else C_CYAN_MID)
    draw_articulated_agent(f8, bo, heads, back_hair, look, T, 8, {
        'hip_dx': -2, 'hip_dy': 5, 'torso_lean': 5, 'torso_squash': 2,
        'head_dx': 2, 'head_dy': 1, 'coat_sway': -4, 'hair_sway': -3,
        'r_foot_dx': -15, 'r_foot_dy': -2, 'r_knee_dx': -10, 'r_knee_dy': 3,
        'f_foot_dx': 8,   'f_foot_dy': 0,  'f_knee_dx': 14,  'f_knee_dy': 3,
        'r_el_dx': -7, 'r_el_dy': 6, 'r_ha_dx': -5, 'r_ha_dy': 5,
        'f_el_dx': -5, 'f_el_dy': 7, 'f_ha_dx': 8,  'f_ha_dy': 2,
        'eye_state': 'visor'
    })
    frames.append(f8)

    # Frame 9: High-Velocity Airborne Cyber-Dash Lunge + Vector Ribbons
    f9 = FrameBuf()
    draw_floor_hex(f9, B_AX, B_AY, phase=3, intense=True)
    pose9 = {
        'hip_dx': 8, 'hip_dy': -3, 'torso_lean': 8, 'torso_squash': 1,
        'head_dx': 3, 'head_dy': 1, 'coat_sway': -8, 'hair_sway': -7,
        'r_foot_dx': -20, 'r_foot_dy': -5, 'r_knee_dx': -9, 'r_knee_dy': -2,
        'f_foot_dx': 12,  'f_foot_dy': -7, 'f_knee_dx': 19, 'f_knee_dy': -5,
        'r_el_dx': -8, 'r_el_dy': 4, 'r_ha_dx': -7, 'r_ha_dy': 4,
        'f_el_dx': 7,  'f_el_dy': 4, 'f_ha_dx': 10, 'f_ha_dy': -2,
        'eye_state': 'visor'
    }
    g9 = FrameBuf()
    draw_articulated_agent(g9, bo, heads, back_hair, look, T, 9, pose9)
    for shift_x, col in ((-16, C_CYAN_DARK), (-8, C_CYAN_MID)):
        for y in range(B_FH):
            if (y % 2) == 0:
                for x in range(B_FW):
                    if g9.data[y, x, 3] > 0 and 0 <= x + shift_x < B_FW:
                        f9.put(x + shift_x, y, col)
    draw_articulated_agent(f9, bo, heads, back_hair, look, T, 9, pose9)
    for ry, x_start, x_end, col in (
        (B_AY - 78, B_AX - 36, B_AX - 8, C_CYAN_NEON),
        (B_AY - 64, B_AX - 42, B_AX - 10, C_CYAN_BRIGHT),
        (B_AY - 50, B_AX - 38, B_AX - 6, C_CYAN_NEON),
        (B_AY - 34, B_AX - 44, B_AX - 12, C_CYAN_MID),
        (B_AY - 18, B_AX - 34, B_AX - 8, C_CYAN_NEON),
    ):
        f9.line(x_start, ry, x_end, ry, col)
        f9.rect(x_start - 2, ry, 2, 2, C_CYAN_BRIGHT)
    frames.append(f9)

    # Frame 10: Slide-Brake Arrival & Vertical Grid Lock Pillars
    f10 = FrameBuf()
    draw_floor_hex(f10, B_AX, B_AY, phase=5, intense=True)
    draw_articulated_agent(f10, bo, heads, back_hair, look, T, 10, {
        'hip_dx': 3, 'hip_dy': 3, 'torso_lean': 4, 'torso_squash': 1,
        'head_dx': 1, 'head_dy': 1, 'coat_sway': -4, 'hair_sway': -3,
        'r_foot_dx': -14, 'r_foot_dy': -2, 'r_knee_dx': -8, 'r_knee_dy': 2,
        'f_foot_dx': 14,  'f_foot_dy': 0,  'f_knee_dx': 16, 'f_knee_dy': 2,
        'r_el_dx': -6, 'r_el_dy': 8, 'r_ha_dx': 5,  'r_ha_dy': -1,
        'f_el_dx': 6,  'f_el_dy': 7, 'f_ha_dx': 10, 'f_ha_dy': -3,
        'eye_state': 'normal'
    })
    for px, col in ((B_AX - 18, C_CYAN_MID), (B_AX + 22, C_CYAN_MID), (B_AX + 3, C_CYAN_BRIGHT)):
        f10.line(px, 14, px, B_AY + 2, col)
    frames.append(f10)

    # -------------------------------------------------------------------------
    # 3. SHOOT (Frames 11..13): Arm-Mounted Cyber Buster Cannon
    # -------------------------------------------------------------------------
    # Frame 11: Snap Aim & Hexagonal Target Lock
    f11 = FrameBuf()
    draw_floor_hex(f11, B_AX, B_AY, phase=0, intense=True)
    info11 = draw_articulated_agent(f11, bo, heads, back_hair, look, T, 11, {
        'hip_dx': 1, 'hip_dy': 2, 'torso_lean': 3,
        'head_dx': 1, 'coat_sway': -2, 'hair_sway': -1,
        'r_foot_dx': -13, 'r_foot_dy': -2, 'r_knee_dx': -8,
        'f_foot_dx': 11,  'f_foot_dy': 0,  'f_knee_dx': 13,
        'r_el_dx': 5, 'r_el_dy': 4, 'r_ha_dx': 9, 'r_ha_dy': -3,
        'f_el_dx': 8, 'f_el_dy': 1, 'f_ha_dx': 10, 'f_ha_dy': 0,
        'eye_state': 'visor'
    })
    bx11, by11 = int(round(info11['f_ha_x'])), int(round(info11['f_ha_y']))
    draw_buster_cannon(f11, bx11, by11, outfit, accent, firing=False)
    mx11 = bx11 + 20
    for a_deg in range(0, 360, 60):
        r1 = math.radians(a_deg)
        r2 = math.radians(a_deg + 60)
        f11.line(mx11 + math.cos(r1)*7, by11 + math.sin(r1)*7,
                 mx11 + math.cos(r2)*7, by11 + math.sin(r2)*7, C_CYAN_NEON)
    f11.rect(mx11 - 1, by11 - 1, 3, 3, C_CYAN_BRIGHT)
    frames.append(f11)

    # Frame 12: Heavy Kinetic Recoil + Diamond Shockwave & Plasma Laser Beam
    f12 = FrameBuf()
    draw_floor_hex(f12, B_AX, B_AY, phase=2, intense=True)
    info12 = draw_articulated_agent(f12, bo, heads, back_hair, look, T, 12, {
        'hip_dx': -2, 'hip_dy': 2, 'torso_lean': -2,
        'head_dx': -2, 'coat_sway': 4, 'hair_sway': 3,
        'r_foot_dx': -14, 'r_foot_dy': -2, 'r_knee_dx': -9,
        'f_foot_dx': 10,  'f_foot_dy': 0,  'f_knee_dx': 11,
        'r_el_dx': 4, 'r_el_dy': 4, 'r_ha_dx': 8, 'r_ha_dy': -3,
        'f_el_dx': 6, 'f_el_dy': 0, 'f_ha_dx': 9, 'f_ha_dy': 0,
        'eye_state': 'visor'
    })
    bx12, by12 = int(round(info12['f_ha_x'])), int(round(info12['f_ha_y']))
    draw_buster_cannon(f12, bx12, by12, outfit, accent, firing=True)
    mx12 = bx12 + 17
    for r, col in ((11, C_CYAN_MID), (8, C_CYAN_NEON), (5, C_CYAN_BRIGHT)):
        f12.line(mx12 - r, by12, mx12, by12 - r, col)
        f12.line(mx12, by12 - r, mx12 + r, by12, col)
        f12.line(mx12 + r, by12, mx12, by12 + r, col)
        f12.line(mx12, by12 + r, mx12 - r, by12, col)
    f12.rect(mx12, by12 - 4, B_FW - mx12, 9, C_CYAN_DARK)
    f12.rect(mx12, by12 - 3, B_FW - mx12, 7, C_CYAN_NEON)
    f12.rect(mx12, by12 - 1, B_FW - mx12, 3, C_CYAN_BRIGHT)
    for gx in range(mx12 + 4, B_FW - 2, 7):
        f12.line(gx, by12 - 5, gx, by12 + 5, C_CYAN_BRIGHT)
    frames.append(f12)

    # Frame 13: Barrel Heat Vent & Recovery
    f13 = FrameBuf()
    draw_floor_hex(f13, B_AX, B_AY, phase=4, intense=False)
    info13 = draw_articulated_agent(f13, bo, heads, back_hair, look, T, 13, {
        'hip_dx': 0, 'hip_dy': 1, 'torso_lean': 1,
        'coat_sway': 1, 'hair_sway': 1,
        'r_foot_dx': -12, 'r_foot_dy': -2, 'r_knee_dx': -8,
        'f_foot_dx': 10,  'f_foot_dy': 0,  'f_knee_dx': 12,
        'r_el_dx': 3, 'r_el_dy': 5, 'r_ha_dx': 8, 'r_ha_dy': -2,
        'f_el_dx': 7, 'f_el_dy': 2, 'f_ha_dx': 9, 'f_ha_dy': 0,
        'eye_state': 'normal'
    })
    bx13, by13 = int(round(info13['f_ha_x'])), int(round(info13['f_ha_y']))
    draw_buster_cannon(f13, bx13, by13, outfit, accent, firing=False)
    for sx, sy, col in ((bx13 + 18, by13 - 6, C_CYAN_BRIGHT), (bx13 + 22, by13 - 9, C_CYAN_NEON), (bx13 + 15, by13 - 10, C_CYAN_MID)):
        f13.rect(sx, sy, 2, 2, col)
    frames.append(f13)

    # -------------------------------------------------------------------------
    # 4. CHARGE (Frames 14..19): AI Core Overclock & Gyroscopic Tensor Sphere
    # -------------------------------------------------------------------------
    c_hip_dy = [3, 4, 4, 3, 2, 3]
    c_sway   = [-2, -4, -6, -7, -5, -3]
    for c_idx in range(6):
        f_idx = 14 + c_idx
        buf = FrameBuf()
        draw_floor_hex(buf, B_AX, B_AY, phase=c_idx, intense=True)
        # Expanding outer ground circuit ring
        gr_rx = 30 + c_idx * 2
        gr_ry = 8 + (c_idx // 2)
        for deg in range(0, 360, 15):
            rad = math.radians(deg + c_idx * 15)
            buf.put(B_AX + math.cos(rad) * gr_rx, B_AY + math.sin(rad) * gr_ry,
                    C_CYAN_BRIGHT if (deg % 45 == 0) else C_CYAN_MID)

        # Ascending matrix binary glyph columns in background
        cols_x = (-24, -16, 16, 24) if c_idx >= 2 else (-18, 18)
        for gx_off in cols_x:
            gx = B_AX + gx_off
            for gy in range(20, B_AY - 4, 6):
                if ((gy + c_idx * 3 + gx_off) % 12) < 6:
                    buf.rect(gx, gy - (c_idx % 3), 2, 3, C_CYAN_NEON if ((gy // 6) % 2 == 0) else C_CYAN_MID)

        info_c = draw_articulated_agent(buf, bo, heads, back_hair, look, T, f_idx, {
            'hip_dy': c_hip_dy[c_idx],
            'torso_lean': 2,
            'head_dy': 1,
            'coat_sway': c_sway[c_idx],
            'hair_sway': c_sway[c_idx],
            'r_foot_dx': -13, 'r_foot_dy': -2, 'r_knee_dx': -9,
            'f_foot_dx': 11,  'f_foot_dy': 0,  'f_knee_dx': 14,
            'r_el_dx': 4, 'r_el_dy': 5, 'r_ha_dx': 11, 'r_ha_dy': -4 + (c_idx % 2),
            'f_el_dx': 5, 'f_el_dy': 8, 'f_ha_dx': 10, 'f_ha_dy': -3 - (c_idx % 2),
            'eye_state': 'visor'
        })

        # Dual counter-rotating 3D cyber aura rings around body
        acx, acy = B_AX + 1, B_AY - 50
        for deg in range(0, 360, 12):
            r1 = math.radians(deg + c_idx * 30)
            ax1 = acx + math.cos(r1) * (20 + (c_idx % 2) * 2)
            ay1 = acy + math.sin(r1) * 34
            if math.sin(r1) > -0.2: # Front half of ring
                buf.put(ax1, ay1, C_CYAN_BRIGHT if (deg % 36 == 0) else C_CYAN_NEON)

        # Expanding Gyroscopic Tensor Core Sphere between hands
        ox = int(round(info_c['f_ha_x'] + 7))
        oy = int(round(info_c['f_ha_y'] - 2))
        orb_r = 6 + c_idx
        for deg in range(0, 360, 12):
            rad = math.radians(deg + c_idx * 25)
            px = ox + math.cos(rad) * orb_r
            py = oy + math.sin(rad) * orb_r
            buf.put(px, py, C_CYAN_BRIGHT if (deg % 48 == 0) else C_CYAN_NEON)
            px2 = ox + math.cos(rad) * (orb_r * 0.65)
            py2 = oy + math.sin(rad * 2) * (orb_r * 0.45)
            buf.put(px2, py2, C_CYAN_MID)
        core_r = 2 + (c_idx // 2)
        buf.rect(ox - core_r, oy - core_r, core_r * 2 + 1, core_r * 2 + 1, C_CYAN_NEON)
        buf.rect(ox - core_r + 1, oy - core_r + 1, core_r * 2 - 1, core_r * 2 - 1, C_CYAN_BRIGHT)
        frames.append(buf)

    # -------------------------------------------------------------------------
    # 5. SWORD (Frames 20..23): Hard-Light Tron Cyber-Katana Cleave
    # -------------------------------------------------------------------------
    # Frame 20: Overhead Coil & Tapered Hard-Light Katana Ignition
    f20 = FrameBuf()
    draw_floor_hex(f20, B_AX, B_AY, phase=1, intense=True)
    info20 = draw_articulated_agent(f20, bo, heads, back_hair, look, T, 20, {
        'hip_dx': -3, 'hip_dy': 3, 'torso_lean': -2,
        'head_dx': 1, 'coat_sway': 3, 'hair_sway': 2,
        'r_foot_dx': -13, 'r_foot_dy': -2, 'r_knee_dx': -9,
        'f_foot_dx': 8,   'f_foot_dy': 0,  'f_knee_dx': 10,
        'r_el_dx': -5, 'r_el_dy': 7, 'r_ha_dx': 6, 'r_ha_dy': 2,
        'f_el_dx': -1, 'f_el_dy': -7, 'f_ha_dx': 3, 'f_ha_dy': -10,
        'eye_state': 'visor'
    })
    hx20, hy20 = int(round(info20['f_ha_x'])), int(round(info20['f_ha_y']))
    # Katana hilt & crossguard
    f20.rect(hx20 - 3, hy20 - 3, 7, 4, C_OUTLINE)
    f20.line(hx20 - 3, hy20 - 2, hx20 + 3, hy20 - 2, accent[0])
    # Blazing overhead hard-light blade with glowing data ribs
    f20.line(hx20 - 2, hy20 - 3, hx20 - 11, 7, C_CYAN_DARK)
    f20.line(hx20 - 1, hy20 - 3, hx20 - 10, 6, C_CYAN_MID)
    f20.line(hx20 + 1, hy20 - 3, hx20 - 8,  6, C_CYAN_NEON)
    f20.line(hx20,     hy20 - 3, hx20 - 9,  5, C_CYAN_BRIGHT)
    for k in range(1, 6):
        rx = int(round(hx20 - k * 1.5))
        ry = int(round(hy20 - 3 - k * 6))
        f20.line(rx - 2, ry, rx + 2, ry, C_CYAN_BRIGHT)
    frames.append(f20)

    # Frame 21: Deep Forward Lunge & Razor-Tapered Crescent Hard-Light Slash Wave
    f21 = FrameBuf()
    draw_floor_hex(f21, B_AX + 4, B_AY, phase=3, intense=True)
    info21 = draw_articulated_agent(f21, bo, heads, back_hair, look, T, 21, {
        'hip_dx': 8, 'hip_dy': 5, 'torso_lean': 7, 'torso_squash': 2,
        'head_dx': 2, 'head_dy': 1, 'coat_sway': -8, 'hair_sway': -7,
        'r_foot_dx': -15, 'r_foot_dy': -2, 'r_knee_dx': -5, 'r_knee_dy': 2,
        'f_foot_dx': 17,  'f_foot_dy': 0,  'f_knee_dx': 21, 'f_knee_dy': 2,
        'r_el_dx': -7, 'r_el_dy': 5, 'r_ha_dx': -6, 'r_ha_dy': 4,
        'f_el_dx': 10, 'f_el_dy': 2, 'f_ha_dx': 11, 'f_ha_dy': 3,
        'eye_state': 'visor'
    })
    scx, scy = int(round(info21['sh_x'] + 8)), int(round(info21['sh_y'] + 14))
    # Tapered Crescent Slash Wave (thick in center, razor-sharp tips at top & bottom!)
    for deg in range(-78, 79, 1):
        rad = math.radians(deg)
        c_ang, s_ang = math.cos(rad), math.sin(rad)
        # Bell-curve thickness profile: 22px thick at center (deg=5), tapering to 2px at +-78 deg
        norm = abs(deg - 4) / 82.0
        thick = max(2, int(round(22 * (1.0 - norm * norm))))
        r_outer = 48
        r_inner = r_outer - thick
        for r in range(r_inner, r_outer + 1):
            px = scx + c_ang * r
            py = scy + s_ang * (r * 1.1)
            if r >= r_outer - 2:
                f21.put(px, py, C_CYAN_BRIGHT)
            elif r >= r_outer - max(3, thick // 2):
                f21.put(px, py, C_CYAN_NEON)
            elif r >= r_inner + 3:
                if ((deg + r) % 2) == 0:
                    f21.put(px, py, C_CYAN_MID)
            else:
                f21.put(px, py, C_CYAN_DARK)
        if (deg % 18) == 0 and thick > 6:
            f21.line(scx + c_ang * r_inner, scy + s_ang * (r_inner * 1.1),
                     scx + c_ang * r_outer, scy + s_ang * (r_outer * 1.1), C_CYAN_BRIGHT)
    # Katana blade at bottom of follow-through
    hx21, hy21 = int(round(info21['f_ha_x'])), int(round(info21['f_ha_y']))
    f21.line(hx21, hy21 + 1, hx21 + 30, hy21 + 16, C_CYAN_MID)
    f21.line(hx21, hy21,     hx21 + 31, hy21 + 15, C_CYAN_NEON)
    f21.line(hx21, hy21 - 1, hx21 + 32, hy21 + 14, C_CYAN_BRIGHT)
    frames.append(f21)

    # Frame 22: Horizontal Cleave Follow-Through & Dissolving Crescent Ring
    f22 = FrameBuf()
    draw_floor_hex(f22, B_AX + 3, B_AY, phase=4, intense=True)
    info22 = draw_articulated_agent(f22, bo, heads, back_hair, look, T, 22, {
        'hip_dx': 6, 'hip_dy': 4, 'torso_lean': 5, 'torso_squash': 1,
        'head_dx': 1, 'coat_sway': -5, 'hair_sway': -4,
        'r_foot_dx': -14, 'r_foot_dy': -2, 'r_knee_dx': -6,
        'f_foot_dx': 15,  'f_foot_dy': 0,  'f_knee_dx': 18,
        'r_el_dx': -6, 'r_el_dy': 6, 'r_ha_dx': -4, 'r_ha_dy': 4,
        'f_el_dx': 9,  'f_el_dy': 3, 'f_ha_dx': 11, 'f_ha_dy': 0,
        'eye_state': 'visor'
    })
    hx22, hy22 = int(round(info22['f_ha_x'])), int(round(info22['f_ha_y']))
    # Tapered horizontal Hard-Light Katana blade
    f22.rect(hx22 - 1, hy22 - 3, 3, 7, C_OUTLINE)
    f22.rect(hx22, hy22 - 2, 2, 5, accent[0])
    f22.rect(hx22 + 2, hy22 - 2, 32, 5, C_CYAN_MID)
    f22.rect(hx22 + 2, hy22 - 1, 35, 3, C_CYAN_NEON)
    f22.line(hx22 + 2, hy22, hx22 + 39, hy22, C_CYAN_BRIGHT)
    # Dissolving outer crescent trail
    scx22, scy22 = int(round(info22['sh_x'] + 8)), int(round(info22['sh_y'] + 14))
    for deg in range(-68, 72, 6):
        rad = math.radians(deg)
        px = scx22 + math.cos(rad) * 47
        py = scy22 + math.sin(rad) * 51
        if (deg % 12) == 0:
            f22.rect(px - 1, py - 1, 2, 2, C_CYAN_BRIGHT)
        else:
            f22.put(px, py, C_CYAN_NEON)
    frames.append(f22)

    # Frame 23: Blade Dematerialization & Guard Recovery
    f23 = FrameBuf()
    draw_floor_hex(f23, B_AX, B_AY, phase=5, intense=False)
    info23 = draw_articulated_agent(f23, bo, heads, back_hair, look, T, 23, {
        'hip_dx': 2, 'hip_dy': 1, 'torso_lean': 2,
        'coat_sway': -2, 'hair_sway': -1,
        'r_foot_dx': -11, 'r_foot_dy': -2, 'r_knee_dx': -8,
        'f_foot_dx': 11,  'f_foot_dy': 0,  'f_knee_dx': 13,
        'r_el_dx': -5, 'r_el_dy': 8, 'r_ha_dx': 6, 'r_ha_dy': -1,
        'f_el_dx': 6,  'f_el_dy': 7, 'f_ha_dx': 9, 'f_ha_dy': -3,
        'eye_state': 'normal'
    })
    hx23, hy23 = int(round(info23['f_ha_x'])), int(round(info23['f_ha_y']))
    for dx, dy, col in ((6, -3, C_CYAN_BRIGHT), (11, -5, C_CYAN_NEON), (16, -2, C_CYAN_MID), (9, 2, C_CYAN_DARK)):
        f23.rect(hx23 + dx, hy23 + dy, 2, 2, col)
    frames.append(f23)

    # -------------------------------------------------------------------------
    # 6. HURT (Frames 24..25): Kinetic Knockback & Clean Chromatic Glitch
    # -------------------------------------------------------------------------
    # Frame 24: Knockback Recoil + Targeted Scanline Chromatic Aberration
    f24_raw = FrameBuf()
    draw_articulated_agent(f24_raw, bo, heads, back_hair, look, T, 24, {
        'hip_dx': -5, 'hip_dy': 2, 'torso_lean': -5,
        'head_dx': -3, 'head_dy': -1, 'coat_sway': 6, 'hair_sway': 5,
        'r_foot_dx': -14, 'r_foot_dy': -2, 'r_knee_dx': -10,
        'f_foot_dx': 6,   'f_foot_dy': -5, 'f_knee_dx': 5, 'f_knee_dy': -4,
        'r_el_dx': -7, 'r_el_dy': 2,  'r_ha_dx': -4, 'r_ha_dy': -5,
        'f_el_dx': 4,  'f_el_dy': -2, 'f_ha_dx': 7,  'f_ha_dy': -6,
        'eye_state': 'blink'
    })
    f24 = FrameBuf()
    draw_floor_hex(f24, B_AX, B_AY, phase=0, intense=False)
    for y in range(B_FH):
        # Only displace 3 narrow horizontal glitch bands so the character face/body remains super readable
        shift = 0
        if 48 <= y <= 51 or 76 <= y <= 79:
            shift = -2
        elif 62 <= y <= 65 or 92 <= y <= 94:
            shift = 2
        for x in range(B_FW):
            col = f24_raw.data[y, x]
            if col[3] > 0:
                nx = x + shift
                if 0 <= nx < B_FW:
                    f24.put(nx, y, col)
                if shift < 0 and 0 <= nx - 2 < B_FW and f24.data[y, nx - 2, 3] == 0:
                    f24.put(nx - 2, y, C_RED_GLITCH)
                elif shift > 0 and 0 <= nx + 2 < B_FW and f24.data[y, nx + 2, 3] == 0:
                    f24.put(nx + 2, y, C_CYAN_NEON)
    for fx, fy in ((B_AX + 12, B_AY - 68), (B_AX + 16, B_AY - 48), (B_AX - 18, B_AY - 58)):
        f24.rect(fx, fy, 5, 2, C_RED_GLITCH)
        f24.rect(fx + 2, fy + 2, 4, 1, C_CYAN_BRIGHT)
    frames.append(f24)

    # Frame 25: Stagger Recovery Crouch
    f25 = FrameBuf()
    draw_floor_hex(f25, B_AX, B_AY, phase=2, intense=False)
    draw_articulated_agent(f25, bo, heads, back_hair, look, T, 25, {
        'hip_dx': -2, 'hip_dy': 4, 'torso_lean': 3, 'torso_squash': 1,
        'head_dx': 1, 'head_dy': 1, 'coat_sway': 2, 'hair_sway': 1,
        'r_foot_dx': -13, 'r_foot_dy': -2, 'r_knee_dx': -9,
        'f_foot_dx': 10,  'f_foot_dy': 0,  'f_knee_dx': 13,
        'r_el_dx': -5, 'r_el_dy': 8, 'r_ha_dx': 5, 'r_ha_dy': 0,
        'f_el_dx': 5,  'f_el_dy': 7, 'f_ha_dx': 8, 'f_ha_dy': -2,
        'eye_state': 'normal'
    })
    for fx, fy in ((B_AX - 12, B_AY - 66), (B_AX + 14, B_AY - 46)):
        f25.rect(fx, fy, 3, 1, C_CYAN_NEON)
    frames.append(f25)

    return frames

if __name__ == '__main__':
    fem_look = {
        'body': 'base', 'face': 'sharp', 'hair': 'ponytail', 'outfit': 'coat',
        'skin': 'light', 'hairColor': 'midnight', 'eyes': 'teal', 'outfitColor': 'slate'
    }
    male_look = {
        'body': 'male', 'face': 'male_sharp', 'hair': 'spiky', 'outfit': 'combat',
        'skin': 'tan', 'hairColor': 'blonde', 'eyes': 'green', 'outfitColor': 'crimson'
    }
    f_frames = build_battle_sheet(fem_look)
    m_frames = build_battle_sheet(male_look)

    rows = [
        (0, 8),   # Idle
        (8, 11),  # Move
        (11, 14), # Shoot
        (14, 20), # Charge
        (20, 24), # Sword
        (24, 26), # Hurt
    ]
    montage = Image.new('RGBA', (8 * B_FW, 12 * B_FH), (10, 14, 26, 255))
    for r_i, (s, e) in enumerate(rows):
        for c_i, f_idx in enumerate(range(s, e)):
            im_f = Image.fromarray(f_frames[f_idx].data, 'RGBA')
            montage.paste(im_f, (c_i * B_FW, r_i * B_FH), im_f)
            im_m = Image.fromarray(m_frames[f_idx].data, 'RGBA')
            montage.paste(im_m, (c_i * B_FW, (r_i + 6) * B_FH), im_m)
    os.makedirs('office/art/incoming', exist_ok=True)
    montage.save('office/art/incoming/articulated_combat_montage.png')

    # Also save default iris_battle.png (26 frames x 149 x 133 = 3874 x 133)
    iris_look = {
        'body': 'base', 'face': 'base', 'hair': 'base', 'outfit': 'base',
        'skin': 'light', 'hairColor': 'midnight', 'eyes': 'teal', 'outfitColor': 'slate'
    }
    iris_frames = build_battle_sheet(iris_look)
    iris_sheet = Image.new('RGBA', (B_NF * B_FW, B_FH), (0, 0, 0, 0))
    for idx, fb in enumerate(iris_frames):
        im = Image.fromarray(fb.data, 'RGBA')
        iris_sheet.paste(im, (idx * B_FW, 0), im)
    iris_sheet.save('iris_battle.png')
    print('Saved office/art/incoming/articulated_combat_montage.png and iris_battle.png')
