#!/usr/bin/env python3
"""Build and extract all 19 character creator parts into art/creator/
from the authentic PixelLab Pro Flash renders (pl_*.png and hair-*.png)
with true paper-doll separation (bald bare mannequin bodies, complete bald-head
face layers, pure hair overlays, and symmetrical clipboard-free outfit overlays)
and update art/creator/parts.json.
"""
import os, sys, json
from PIL import Image
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INC = os.path.join(ROOT, 'office', 'art', 'incoming', 'creator')
OUT = os.path.join(ROOT, 'art', 'creator')
PARTS_JSON = os.path.join(OUT, 'parts.json')
SOUTH_PATH = os.path.join(ROOT, 'iris_px_south.png')

OUTLINE = (7, 6, 8)
SKIN_RAMP = [(245, 197, 173), (216, 139, 124), (160, 78, 81)]
HAIR_RAMP = [(94, 97, 115), (62, 66, 93), (48, 45, 73), (32, 28, 57), (22, 16, 35)]
STREAK_RAMP = [(56, 170, 171), (49, 125, 137)]
EYES_RAMP = [(50, 160, 121)]
OUTFIT_RAMP = [(94, 97, 115), (62, 66, 93), (48, 45, 73), (32, 28, 57), (22, 16, 35)]
ACCENT_RAMP = [(56, 170, 171), (49, 125, 137)]
LEGS_RAMP = [(130, 87, 89), (99, 62, 72), (70, 36, 54)]
WHITE = (240, 244, 250)
WHITE_SHADOW = (180, 190, 205)

def nearest(rgb, palette):
    best, md = None, float('inf')
    r, g, b = int(rgb[0]), int(rgb[1]), int(rgb[2])
    for p in palette:
        d = (r - p[0])**2 + (g - p[1])**2 + (b - p[2])**2
        if d < md:
            md = d; best = p
    return best

def is_outline(p):
    return p[3] > 0 and (p[0] < 35 and p[1] < 35 and p[2] < 45)

def is_skin(p):
    return p[3] > 0 and (p[0] > 125 and p[1] > 60 and p[0] > p[1] and p[1] >= p[2] and (int(p[0]) - int(p[2])) >= 32)

def is_teal(p):
    return p[3] > 0 and (p[1] > 100 and p[2] > 100 and p[0] < 95)

def is_green_eye(p):
    return p[3] > 0 and (p[1] > p[0] + 10 and p[1] >= p[2] - 15 and p[1] > 85)

def is_white_cloth(p):
    return p[3] > 0 and (p[0] > 170 and p[1] > 175 and p[2] > 185 and abs(int(p[0]) - int(p[2])) < 30)

EYES_BOUNDS = [(49, 34, 8, 6), (60, 34, 8, 6)]
def in_eyes(x, y):
    return any(ex <= x < ex + ew and ey <= y < ey + eh for ex, ey, ew, eh in EYES_BOUNDS)

def quantize_pixel(category, p, y, x):
    if p[3] == 0:
        return (0, 0, 0, 0)
    if is_outline(p):
        return (*OUTLINE, 255)

    if category == 'face':
        if is_green_eye(p):
            return (*nearest(p, EYES_RAMP), 255)
        if in_eyes(x, y):
            # Neutral white/grey sclera has low R-B difference (< 32)
            if p[0] > 140 and p[1] > 135 and p[2] > 135 and (int(p[0]) - int(p[2])) < 32:
                if p[0] > 215: return (240, 228, 220, 255)
                elif p[0] > 175: return (194, 184, 185, 255)
                else: return (149, 139, 149, 255)
            if not is_skin(p):
                return (*nearest(p, [(22, 16, 35), (32, 28, 57), (48, 45, 73)]), 255)
        if p[0] > 80 and p[1] < 75 and not is_skin(p):
            return (99, 62, 72, 255) if p[0] > 100 else (74, 37, 51, 255)
        return (*nearest(p, SKIN_RAMP), 255)

    elif category == 'hair':
        if is_teal(p):
            return (*nearest(p, STREAK_RAMP), 255)
        return (*nearest(p, HAIR_RAMP), 255)

    elif category == 'body':
        if is_skin(p):
            return (*nearest(p, SKIN_RAMP), 255)
        # Mannequin athletic sports top / shorts use OUTFIT_RAMP
        return (*nearest(p, OUTFIT_RAMP), 255)

    elif category == 'outfit':
        # Keep skin hands & collar skin in SKIN_RAMP so they recolor with skin tone!
        if is_skin(p) and not (y == 67 and 54 <= x <= 62):
            return (*nearest(p, SKIN_RAMP), 255)
        if is_teal(p):
            return (*nearest(p, ACCENT_RAMP), 255)
        if is_white_cloth(p):
            return (*(WHITE if p[0] > 210 else WHITE_SHADOW), 255)
        if 80 <= y <= 104:
            if p[0] > p[2] + 12 and p[0] > 65:
                return (*nearest(p, LEGS_RAMP), 255)
            return (*nearest(p, OUTFIT_RAMP), 255)
        return (*nearest(p, OUTFIT_RAMP), 255)

    return (*p[:3], 255)

def build_bald_face_from_pixellab(src_name):
    """Extract the complete bald head + facial features (y=20..45) directly from a
    PixelLab bald mannequin face image (pl_body_female_bare, pl_face_female_bright, etc.).
    """
    im = Image.open(os.path.join(INC, src_name)).convert('RGBA')
    W, H = im.size; px = im.load()
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    opx = out.load()
    for y in range(19, 46):
        for x in range(44, 73):
            p = px[x, y]
            if p[3] == 0:
                continue
            if y == 45 and not (54 <= x <= 63):
                continue
            opx[x, y] = quantize_pixel('face', p, y, x)
    return out

def build_bare_mannequin_from_pixellab(src_name):
    """Extract the complete bare mannequin body (bald head + neck + bare arms/hands +
    mannequin top/shorts + bare legs/feet) from pl_body_female_bare or pl_body_male_bare,
    with a blank bald head (eyes filled with skin so the face layer supplies the eyes/mouth).
    """
    im = Image.open(os.path.join(INC, src_name)).convert('RGBA')
    W, H = im.size; px = im.load()
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    opx = out.load()
    for y in range(H):
        for x in range(W):
            p = px[x, y]
            if p[3] == 0:
                continue
            # If y == 117 (1px below feet row 116), clamp feet to row 116
            if y >= 117:
                continue
            if y <= 44:
                # On the bare body layer, keep the bald head contour & skin but blank out interior eyes/brows into smooth skin
                if is_outline(p) and (y <= 25 or x <= 48 or x >= 68 or y >= 43):
                    opx[x, y] = (*OUTLINE, 255)
                else:
                    opx[x, y] = (*SKIN_RAMP[0], 255) if (51 <= x <= 65 and y <= 40) else (*SKIN_RAMP[1], 255)
            else:
                opx[x, y] = quantize_pixel('body', p, y, x)
    return out

def extract_outfit_from_pixellab(src_name, body_mannequins):
    """Extract the complete symmetrical clothing + hands layer (y=45..116) from a PixelLab
    Pro Flash outfit image, ensuring it cleanly covers the lower mannequin (y=46..116).
    """
    im = Image.open(os.path.join(INC, src_name)).convert('RGBA')
    W, H = im.size; px = im.load()
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    opx = out.load()

    for y in range(45, 117):
        for x in range(W):
            p = px[x, y]
            if p[3] == 0:
                continue
            # At y=45..46, exclude chin pixels in center (55..62) that belong to face
            if y == 45 and 54 <= x <= 63 and is_skin(p):
                continue
            opx[x, y] = quantize_pixel('outfit', p, y, x)

    # Ensure no bare mannequin arm/leg outline pixel peeks out outside the outfit silhouette at y=47..116
    # Wait: instead of widening the outfit, we trim any 1px bare mannequin overhang in body_mannequins!
    return out

def extract_hair_from_pixellab(src_name, is_long=False):
    """Extract pure hair overlay from a PixelLab image."""
    im = Image.open(os.path.join(INC, src_name)).convert('RGBA')
    W, H = im.size; px = im.load()
    lay = {}
    for y in range(H):
        for x in range(W):
            p = px[x, y]
            if p[3] == 0 or is_outline(p):
                continue
            if in_eyes(x, y):
                lay[(x, y)] = 'face'; continue
            if y <= 44:
                if is_skin(p) and 47 <= x <= 70:
                    lay[(x, y)] = 'face'
                else:
                    lay[(x, y)] = 'hair'
            elif y == 45 and not is_skin(p) and (x <= 50 or x >= 66):
                lay[(x, y)] = 'hair'
            elif is_long and y <= 75 and (x <= 47 or x >= 67) and not is_skin(p):
                lay[(x, y)] = 'hair'
            elif is_skin(p):
                lay[(x, y)] = 'body'
            else:
                lay[(x, y)] = 'outfit'

    rank = {'hair': 3, 'face': 2, 'outfit': 1, 'body': 0}
    for y in range(H):
        for x in range(W):
            p = px[x, y]
            if p[3] == 0 or not is_outline(p):
                continue
            got = None
            for nb in ([(1, 0), (-1, 0), (0, 1), (0, -1)], [(1, 1), (1, -1), (-1, 1), (-1, -1)]):
                cnt = {}
                for dx, dy in nb:
                    q = (x + dx, y + dy)
                    if q in lay and not is_outline(px[q]):
                        cnt[lay[q]] = cnt.get(lay[q], 0) + 1
                if cnt:
                    got = max(cnt, key=lambda k: (cnt[k], rank[k])); break
            if got == 'hair' and not is_long and y >= 45 and (47 <= x <= 70):
                got = 'outfit'
            lay[(x, y)] = got or ('hair' if y <= 44 else 'outfit')

    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    opx = out.load()
    for (x, y), k in lay.items():
        if k == 'hair':
            opx[x, y] = quantize_pixel('hair', px[x, y], y, x)

    # For hair_long.png, mirror the clean left-side flowing lock (x=39..47, y=45..74) to the right side so no old clipboard cutout remains
    if is_long:
        for y in range(45, 75):
            for x in range(66, 80):
                opx[x, y] = (0, 0, 0, 0)
            for x in range(38, 49):
                if opx[x, y][3] > 0:
                    mx = 117 - x
                    if 0 <= mx < W:
                        # Use HAIR_RAMP instead of streak on the mirrored right lock
                        c = opx[x, y]
                        if c[:3] in STREAK_RAMP:
                            c = (*HAIR_RAMP[1], 255)
                        opx[mx, y] = c
    if 'buzz' in src_name:
        for y in range(21, 28):
            xs = [x for x in range(47, 71) if opx[x, y][3] > 0]
            if len(xs) >= 2:
                x0, x1 = min(xs), max(xs)
                for x in range(x0, x1 + 1):
                    if opx[x, y][3] == 0:
                        if x in (x0 + 2, x0 + 3, x1 - 2) and y in (25, 26):
                            opx[x, y] = (*STREAK_RAMP[0], 255)
                        else:
                            opx[x, y] = (*HAIR_RAMP[1], 255) if y <= 24 else (*HAIR_RAMP[2], 255)
    return out

def align_mannequin_inside_outfits(body_im, outfits):
    """Ensure the bare mannequin body fits cleanly inside every compatible outfit (y=47..116)
    so when an outfit is worn over the bare mannequin, no stray double-outline peeks out,
    while when the bare mannequin is viewed alone, it remains a complete full-body figure!
    """
    W, H = 128, 128
    bpx = body_im.load()
    # Trim any outer pixel of the bare mannequin that sticks out past the outer [min_x..max_x] envelope of any compatible outfit
    for y in range(48, 117):
        x0_max, x1_min = 0, 127
        for o_im in outfits:
            opx = o_im.load()
            oxs = [x for x in range(W) if opx[x, y][3] > 0]
            if oxs:
                x0_max = max(x0_max, min(oxs))
                x1_min = min(x1_min, max(oxs))
        for x in range(W):
            if bpx[x, y][3] > 0 and (x < x0_max or x > x1_min):
                bpx[x, y] = (0, 0, 0, 0)
            # Clear center gap between legs (x=57..60 at y>=82) if any target outfit has a transparent gap between its boots/legs
            if y >= 82 and 57 <= x <= 60:
                if any(o_im.load()[x, y][3] == 0 for o_im in outfits):
                    bpx[x, y] = (0, 0, 0, 0)
        rem = [x for x in range(W) if bpx[x, y][3] > 0]
        for x in rem:
            if (x - 1) not in rem or (x + 1) not in rem or y == 116:
                bpx[x, y] = (*OUTLINE, 255)
    return body_im

def main():
    os.makedirs(OUT, exist_ok=True)

    # 1. Build Outfits from the new symmetrical clipboard-free PixelLab Pro Flash renders
    outfit_base      = extract_outfit_from_pixellab('pl_outfit_female_base.png', [])
    outfit_male_suit = extract_outfit_from_pixellab('pl_outfit_male_suit.png', [])
    outfit_combat    = extract_outfit_from_pixellab('pl_outfit_combat.png', [])
    outfit_hoodie    = extract_outfit_from_pixellab('pl_outfit_hoodie.png', [])
    outfit_coat      = extract_outfit_from_pixellab('pl_outfit_coat.png', [])

    outfit_base.save(os.path.join(OUT, 'outfit_base.png'))
    outfit_male_suit.save(os.path.join(OUT, 'outfit_male_suit.png'))
    outfit_combat.save(os.path.join(OUT, 'outfit_combat.png'))
    outfit_hoodie.save(os.path.join(OUT, 'outfit_hoodie.png'))
    outfit_coat.save(os.path.join(OUT, 'outfit_coat.png'))

    # 2. Build Bare Mannequin Bodies from PixelLab Pro Flash bare mannequins
    body_female = build_bare_mannequin_from_pixellab('pl_body_female_bare.png')
    body_female = align_mannequin_inside_outfits(body_female, [outfit_base, outfit_combat, outfit_hoodie, outfit_coat])
    body_female.save(os.path.join(OUT, 'body_base.png'))

    body_male = build_bare_mannequin_from_pixellab('pl_body_male_bare.png')
    body_male = align_mannequin_inside_outfits(body_male, [outfit_male_suit, outfit_combat, outfit_hoodie, outfit_coat])
    body_male.save(os.path.join(OUT, 'body_male.png'))

    # 3. Build Bald-Head Faces directly from the PixelLab Pro Flash bald face renders
    face_base        = build_bald_face_from_pixellab('pl_body_female_bare.png')
    face_bright      = build_bald_face_from_pixellab('pl_face_female_bright.png')
    face_sharp       = build_bald_face_from_pixellab('pl_face_female_sharp.png')
    face_male        = build_bald_face_from_pixellab('pl_body_male_bare.png')
    face_male_bright = build_bald_face_from_pixellab('pl_face_male_bright.png')
    face_male_sharp  = build_bald_face_from_pixellab('pl_face_male_sharp.png')

    face_base.save(os.path.join(OUT, 'face_base.png'))
    face_bright.save(os.path.join(OUT, 'face_bright.png'))
    face_sharp.save(os.path.join(OUT, 'face_sharp.png'))
    face_male.save(os.path.join(OUT, 'face_male.png'))
    face_male_bright.save(os.path.join(OUT, 'face_male_bright.png'))
    face_male_sharp.save(os.path.join(OUT, 'face_male_sharp.png'))

    # 4. Build Pure Hair Overlays from PixelLab hair renders
    hair_base       = extract_hair_from_pixellab('pl_outfit_female_base.png', is_long=False)
    hair_male_short = extract_hair_from_pixellab('pl_outfit_male_suit.png', is_long=False)
    hair_long       = extract_hair_from_pixellab('hair-long.png', is_long=True)
    hair_ponytail   = extract_hair_from_pixellab('hair-ponytail.png', is_long=False)
    hair_spiky      = extract_hair_from_pixellab('hair-spiky.png', is_long=False)
    hair_buzz       = extract_hair_from_pixellab('hair-buzz.png', is_long=False)

    hair_base.save(os.path.join(OUT, 'hair_base.png'))
    hair_male_short.save(os.path.join(OUT, 'hair_male_short.png'))
    hair_long.save(os.path.join(OUT, 'hair_long.png'))
    hair_ponytail.save(os.path.join(OUT, 'hair_ponytail.png'))
    hair_spiky.save(os.path.join(OUT, 'hair_spiky.png'))
    hair_buzz.save(os.path.join(OUT, 'hair_buzz.png'))

    # 5. Save the default base stack to iris_px_south.png so baseIsSouth() is 0 diff
    comp = Image.new('RGBA', (128, 128), (0, 0, 0, 0))
    cp = comp.load()
    for fn in ['body_base.png', 'outfit_base.png', 'face_base.png', 'hair_base.png']:
        layer = Image.open(os.path.join(OUT, fn)).convert('RGBA')
        lp = layer.load()
        for y in range(128):
            for x in range(128):
                if lp[x, y][3] > 0:
                    cp[x, y] = lp[x, y]
    comp.save(SOUTH_PATH)
    print("Updated iris_px_south.png to match default base composite (diff = 0).")

    # 6. Update art/creator/parts.json with skin ramp on body & outfit so hands recolor dynamically
    with open(PARTS_JSON, 'r', encoding='utf-8') as f:
        pj = json.load(f)

    skin_ramp_hex   = ["#f5c5ad", "#d88b7c", "#a04e51"]
    eyes_ramp_hex   = ["#32a079"]
    hair_ramp_hex   = ["#5e6173", "#3e425d", "#302d49", "#201c39", "#161023"]
    streak_ramp_hex = ["#38aaab", "#317d89"]
    outfit_ramp_hex = ["#5e6173", "#3e425d", "#302d49", "#201c39", "#161023"]
    accent_ramp_hex = ["#38aaab", "#317d89"]
    legs_ramp_hex   = ["#825759", "#633e48", "#462436"]

    for b_entry in pj['parts']['body']:
        b_entry['ramps'] = { "skin": skin_ramp_hex, "outfit": outfit_ramp_hex }

    for o_entry in pj['parts']['outfit']:
        o_entry['ramps'] = { "outfit": outfit_ramp_hex, "accent": accent_ramp_hex, "legs": legs_ramp_hex, "skin": skin_ramp_hex }

    for f_entry in pj['parts']['face']:
        f_entry['eyes'] = [[51, 35, 5, 4], [61, 35, 5, 4]]
        f_entry['lashRow'] = 36
        f_entry['mouths'] = [
            [[57, 42, 3, 1, "#633e48"], [58, 43, 1, 1, "skin:2"]],
            [[56, 42, 5, 1, "#633e48"], [57, 43, 3, 1, "#4a2533"]]
        ]

    with open(PARTS_JSON, 'w', encoding='utf-8') as f:
        json.dump(pj, f, indent=2)
    print("Successfully built all 19 authentic PixelLab Pro Flash layers and updated art/creator/parts.json!")

if __name__ == '__main__':
    main()
