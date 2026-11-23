#!/usr/bin/env python3
"""Build and extract all 19 high-definition 128x128 portrait layers (art/creator/p_*.png)
from the PixelLab Pro Flash 128x128 bust portrait renders (office/art/incoming/creator/pl_port_*.png),
quantized to the exact canonical colour ramps so dynamic skin, hair, eye, and outfit recoloring
works 1-to-1, and update art/creator/parts.json with pSrc, pEyes, pLashRow, and pMouths.
"""
import os, sys, json
from PIL import Image
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INC = os.path.join(ROOT, 'office', 'art', 'incoming', 'creator')
OUT = os.path.join(ROOT, 'art', 'creator')
PARTS_JSON = os.path.join(OUT, 'parts.json')

OUTLINE = (7, 6, 8)
SKIN_RAMP = [(245, 197, 173), (216, 139, 124), (160, 78, 81)]
HAIR_RAMP = [(94, 97, 115), (62, 66, 93), (48, 45, 73), (32, 28, 57), (22, 16, 35)]
STREAK_RAMP = [(56, 170, 171), (49, 125, 137)]
EYES_RAMP = [(50, 160, 121)]
OUTFIT_RAMP = [(94, 97, 115), (62, 66, 93), (48, 45, 73), (32, 28, 57), (22, 16, 35)]
ACCENT_RAMP = [(56, 170, 171), (49, 125, 137)]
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
    return p[3] > 0 and (int(p[0]) < 35 and int(p[1]) < 35 and int(p[2]) < 45)

def is_skin(p):
    return p[3] > 0 and (int(p[0]) > 125 and int(p[1]) > 60 and int(p[0]) > int(p[1]) and int(p[1]) >= int(p[2]) and (int(p[0]) - int(p[2])) >= 30)

def is_teal(p):
    return p[3] > 0 and (int(p[1]) > 100 and int(p[2]) > 100 and int(p[0]) < 110 and (int(p[1]) > int(p[0]) + 15 or int(p[2]) > int(p[0]) + 15))

def is_green_eye(p):
    return p[3] > 0 and ((int(p[1]) > int(p[0]) + 10 and int(p[1]) >= int(p[2]) - 25 and int(p[1]) > 75) or (int(p[2]) > int(p[0]) + 20 and int(p[1]) > 90))

def is_white_cloth(p):
    return p[3] > 0 and (int(p[0]) > 165 and int(p[1]) > 165 and int(p[2]) > 170 and abs(int(p[0]) - int(p[2])) < 32)

P_EYES_BOUNDS = [(38, 67, 22, 19), (68, 67, 22, 19)]
def in_p_eyes(x, y):
    return any(ex <= x < ex + ew and ey <= y < ey + eh for ex, ey, ew, eh in P_EYES_BOUNDS)

def quantize_p_pixel(category, p, y, x):
    if p[3] == 0:
        return (0, 0, 0, 0)
    if is_outline(p):
        return (*OUTLINE, 255)

    if category == 'face':
        if in_p_eyes(x, y):
            if is_green_eye(p):
                return (*nearest(p, EYES_RAMP), 255)
            # White/grey sclera or catchlight
            if int(p[0]) > 140 and int(p[1]) > 135 and int(p[2]) > 135 and (int(p[0]) - int(p[2])) < 32:
                if int(p[0]) > 215: return (240, 228, 220, 255)
                elif int(p[0]) > 175: return (194, 184, 185, 255)
                else: return (149, 139, 149, 255)
            if not is_skin(p):
                return (*nearest(p, [(22, 16, 35), (32, 28, 57), (48, 45, 73)]), 255)
        # Eyebrows (dark pixels above eyes y=58..73)
        if 56 <= y <= 74 and (36 <= x <= 88) and not is_skin(p) and int(p[0]) < 115:
            return (*nearest(p, [(22, 16, 35), (32, 28, 57), (48, 45, 73)]), 255)
        # Mouth / teeth / tongue (y=88..99, x=54..72)
        if 88 <= y <= 99 and 54 <= x <= 72:
            if int(p[0]) > 200 and int(p[1]) > 195 and int(p[2]) > 195 and (int(p[0]) - int(p[2])) < 30:
                return (240, 228, 220, 255)
            if not is_skin(p) or (int(p[0]) > 140 and int(p[1]) < 120 and int(p[0]) - int(p[1]) > 45):
                return (216, 106, 119, 255) if int(p[0]) > 140 else (99, 62, 72, 255)
        if int(p[0]) > 80 and int(p[1]) < 75 and not is_skin(p):
            return (99, 62, 72, 255) if int(p[0]) > 100 else (74, 37, 51, 255)
        return (*nearest(p, SKIN_RAMP), 255)

    elif category == 'hair':
        if is_teal(p):
            return (*nearest(p, STREAK_RAMP), 255)
        return (*nearest(p, HAIR_RAMP), 255)

    elif category == 'body':
        if is_skin(p):
            return (*nearest(p, SKIN_RAMP), 255)
        return (*nearest(p, OUTFIT_RAMP), 255)

    elif category == 'outfit':
        if is_skin(p):
            return (*nearest(p, SKIN_RAMP), 255)
        if is_teal(p):
            return (*nearest(p, ACCENT_RAMP), 255)
        if is_white_cloth(p):
            return (*(WHITE if int(p[0]) > 210 else WHITE_SHADOW), 255)
        return (*nearest(p, OUTFIT_RAMP), 255)

    return (*p[:3], 255)

def get_bald_head_mask(bare_im, chin_y=105):
    """Return a boolean mask (128x128) of the bald head & ears region (y <= chin_y) from a bare bust portrait."""
    W, H = bare_im.size
    px = bare_im.load()
    mask = np.zeros((H, W), dtype=bool)
    for y in range(0, chin_y + 1):
        for x in range(W):
            if px[x, y][3] > 0:
                mask[y, x] = True
    return mask

def build_p_face(src_name, chin_y=105, template_name=None):
    """Extract the 128x128 bald head + facial features (y <= chin_y) from a bald portrait render.
    If template_name is provided, uses the template's exact outer head/ear silhouette so all faces
    for that gender share the exact same outer head/ear boundary!
    """
    im = Image.open(os.path.join(INC, src_name)).convert('RGBA')
    W, H = im.size; px = im.load()
    tpx = Image.open(os.path.join(INC, template_name)).convert('RGBA').load() if template_name else px
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    opx = out.load()
    for y in range(20, 106):
        for x in range(18, 108):
            tp = tpx[x, y]
            if tp[3] == 0:
                continue
            if y >= 101:
                if y == 101 and not (53 <= x <= 73): continue
                if y == 102 and not (54 <= x <= 72): continue
                if y == 103 and not (56 <= x <= 70): continue
                if y == 104 and not (57 <= x <= 69): continue
                if y == 105 and not (58 <= x <= 68): continue
            # Inside the interior face (x=37..87, y=54..100), take the expression's own pixels (eyes, brows, mouth, blush);
            # on the outer head dome and ears, take the template's exact outline & shading!
            if 37 <= x <= 87 and 54 <= y <= 100 and px[x, y][3] > 0 and not is_outline(tp):
                opx[x, y] = quantize_p_pixel('face', px[x, y], y, x)
            else:
                opx[x, y] = quantize_p_pixel('face', tp, y, x)
    return out

def build_p_bare_body(src_name):
    """Build the 128x128 bare mannequin bust (smooth bald head + neck + bare shoulders/top)."""
    im = Image.open(os.path.join(INC, src_name)).convert('RGBA')
    W, H = im.size; px = im.load()
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    opx = out.load()
    # Keep only neck & bare shoulders (y >= 98) on the bare body layer;
    # the bald head dome & ears (y <= 104) come from the face layer so there is never a double head/ear outline!
    for y in range(98, H):
        for x in range(W):
            p = px[x, y]
            if p[3] == 0:
                continue
            opx[x, y] = quantize_p_pixel('body', p, y, x)
    return out

def extract_p_outfit(src_name, high_collar=False):
    """Extract the 128x128 clothing bust overlay (collar, lapels, tie, armor pauldrons, hoodie, trench coat)."""
    im = Image.open(os.path.join(INC, src_name)).convert('RGBA')
    W, H = im.size; px = im.load()
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    opx = out.load()

    y_start = 88 if high_collar else 98
    for y in range(y_start, H):
        for x in range(W):
            p = px[x, y]
            if p[3] == 0:
                continue
            # Exclude hair on the far left/right of female_base or male_base at y < 107
            if src_name == 'pl_port_female_base.png' and y <= 107 and (x <= 39 or x >= 88):
                continue
            if src_name in ('pl_port_male_base.png', 'pl_port_outfit_male_suit.png') and y <= 98:
                continue
            # Exclude face skin above the collar
            if y <= 105 and is_skin(p) and 44 <= x <= 84:
                continue
            # Exclude chin outline in the center (x=57..69 at y=102..105) unless it's high-collar hoodie/coat zipper covering chin
            if not high_collar and 100 <= y <= 105 and 56 <= x <= 70 and is_outline(p):
                continue
            # Above y=105 on high_collar outfits (hoodie/coat/combat), only keep non-skin collar pixels outside the inner face oval
            if high_collar and y <= 103:
                # Inner face oval at y=88..103:
                half_w = max(8, 22 - (y - 88))
                if (63 - half_w) <= x <= (63 + half_w):
                    continue
                # Also exclude ear pixels at y=88..92
                if y <= 92 and is_skin(p):
                    continue
            opx[x, y] = quantize_p_pixel('outfit', p, y, x)

    # Clean up any stray 1-2px disconnected islands near the top of the outfit (y < 106)
    for y in range(y_start, 106):
        for x in range(1, W - 1):
            if opx[x, y][3] > 0:
                nbs = sum(1 for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (dx or dy) and 0 <= y+dy < H and opx[x+dx, y+dy][3] > 0)
                if nbs <= 1:
                    opx[x, y] = (0, 0, 0, 0)
    return out

def extract_p_hair(src_name, is_long=False):
    """Extract pure 128x128 hair overlay from a PixelLab portrait render."""
    im = Image.open(os.path.join(INC, src_name)).convert('RGBA')
    W, H = im.size; px = im.load()
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    opx = out.load()

    for y in range(H):
        for x in range(W):
            p = px[x, y]
            if p[3] == 0:
                continue
            # Never include eye box pixels in hair
            if in_p_eyes(x, y):
                continue
            # Never include lower face/nose/mouth skin (y >= 74, x=38..88)
            if 74 <= y <= 105 and 38 <= x <= 88 and is_skin(p):
                continue
            # Never include nose/mouth/chin dark lines inside the lower face center (y=80..105, x=46..80)
            if 80 <= y <= 105 and 46 <= x <= 80:
                continue
            # Never include forehead/brow skin between the bangs (y=48..74, x=36..90)
            if 48 <= y <= 74 and 36 <= x <= 90 and is_skin(p):
                continue
            # For female_base (medium bob), remove stray floating tag at top-right (x >= 95, y <= 38)
            if 'female_base' in src_name and y <= 38 and x >= 95:
                continue
            if 'buzz' in src_name:
                if y >= 66:
                    continue
                if y >= 46 and is_skin(p):
                    continue
            # For male_short and spiky, exclude ear pixels at y >= 68
            if src_name == 'pl_port_male_base.png' and y >= 68 and (x <= 36 or x >= 88):
                continue
            if 'spiky' in src_name and 68 <= y <= 94 and ((21 <= x <= 35) or (90 <= x <= 103)) and is_skin(p):
                continue
            # Ear skin on left (x <= 37) and right (x >= 87) at y=66..95
            if 66 <= y <= 95 and (x <= 37 or x >= 87) and is_skin(p):
                continue
            # Below y=95:
            if y > 95:
                if not is_long and 'ponytail' not in src_name and 'female_base' not in src_name:
                    continue
                # Exclude neck & outfit collar in center:
                # For female_base (medium bob), side hair hangs at x <= 42 and x >= 85 down to y=108
                if 'female_base' in src_name:
                    if y > 109 or (39 <= x <= 87):
                        continue
                elif 'ponytail' in src_name:
                    # Ponytail has side locks (x <= 39 at y <= 106, x >= 85 at y <= 108) and the long ponytail on the right (x >= 87 down to y=110)
                    if y > 110:
                        continue
                    if 38 <= x <= 85:
                        continue
                elif is_long:
                    # Long hair cascades on left (x <= 42) and right (x >= 85) all the way to y=127
                    # Exclude central shirt collar and neck (x=40..86 at y >= 96)
                    if 41 <= x <= 85:
                        continue
                    if is_white_cloth(p) or is_skin(p):
                        continue

            # Exclude eyebrow pixels that aren't connected to hair above
            opx[x, y] = quantize_p_pixel('hair', p, y, x)

    # Remove disconnected eyebrow islands or stray 1-3px dots inside the forehead/eye area (y=58..78, x=38..88)
    # Any hair pixel must be connected (via 4-connectivity upwards) to the main hair crown (y <= 54)
    visited = np.zeros((H, W), dtype=bool)
    stack = []
    for y in range(0, 56):
        for x in range(W):
            if opx[x, y][3] > 0:
                visited[y, x] = True
                stack.append((x, y))
    while stack:
        cx, cy = stack.pop()
        for dx, dy in ((1,0), (-1,0), (0,1), (0,-1), (1,1), (-1,1), (1,-1), (-1,-1)):
            nx, ny = cx + dx, cy + dy
            if 0 <= nx < W and 0 <= ny < H and not visited[ny, nx] and opx[nx, ny][3] > 0:
                visited[ny, nx] = True
                stack.append((nx, ny))
    for y in range(56, H):
        for x in range(W):
            if opx[x, y][3] > 0 and not visited[y, x]:
                opx[x, y] = (0, 0, 0, 0)

    return out

def ensure_hair_covers_bald_dome(hair_im, bald_faces):
    """Ensure the hair crown (y=26..56) completely covers the top outline of the bald head dome
    so no bald scalp outline peeks out above or beside the hair!
    """
    W, H = 128, 128
    hpx = hair_im.load()
    for f_im in bald_faces:
        fpx = f_im.load()
        for y in range(25, 62):
            for x in range(25, 102):
                if fpx[x, y][3] > 0 and hpx[x, y][3] == 0:
                    # If this pixel is near the top or outer edge of the bald dome (y <= 48 or x <= 38 or x >= 88),
                    # fill it with hair so the bald dome never sticks out outside the hair
                    if y <= 46 or x <= 36 or x >= 90:
                        if is_outline(fpx[x, y]):
                            hpx[x, y] = (*OUTLINE, 255)
                        else:
                            hpx[x, y] = (*HAIR_RAMP[2], 255)
    return hair_im

def align_p_body_inside_outfits(body_im, outfits):
    """Trim the bare portrait shoulders/torso (y >= 106) so that when any compatible outfit is worn,
    no bare shoulder outline peeks out outside the outfit silhouette, while when viewed bare it remains
    a clean head-and-shoulders bust.
    """
    W, H = 128, 128
    bpx = body_im.load()
    for y in range(106, H):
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
        rem = [x for x in range(W) if bpx[x, y][3] > 0]
        if rem:
            bpx[rem[0], y] = (*OUTLINE, 255)
            bpx[rem[-1], y] = (*OUTLINE, 255)
    return body_im

def main():
    os.makedirs(OUT, exist_ok=True)

    # 1. Build 128x128 Portrait Outfits
    p_outfit_base      = extract_p_outfit('pl_port_female_base.png', high_collar=False)
    p_outfit_male_suit = extract_p_outfit('pl_port_outfit_male_suit.png', high_collar=False)
    p_outfit_combat    = extract_p_outfit('pl_port_outfit_combat.png', high_collar=True)
    p_outfit_hoodie    = extract_p_outfit('pl_port_outfit_hoodie.png', high_collar=True)
    p_outfit_coat      = extract_p_outfit('pl_port_outfit_coat.png', high_collar=True)

    p_outfit_base.save(os.path.join(OUT, 'p_outfit_base.png'))
    p_outfit_male_suit.save(os.path.join(OUT, 'p_outfit_male_suit.png'))
    p_outfit_combat.save(os.path.join(OUT, 'p_outfit_combat.png'))
    p_outfit_hoodie.save(os.path.join(OUT, 'p_outfit_hoodie.png'))
    p_outfit_coat.save(os.path.join(OUT, 'p_outfit_coat.png'))

    # 2. Build 128x128 Portrait Bare Bodies
    p_body_base = build_p_bare_body('pl_port_body_female_bare.png')
    p_body_base = align_p_body_inside_outfits(p_body_base, [p_outfit_base, p_outfit_combat, p_outfit_hoodie, p_outfit_coat])
    p_body_base.save(os.path.join(OUT, 'p_body_base.png'))

    p_body_male = build_p_bare_body('pl_port_body_male_bare.png')
    p_body_male = align_p_body_inside_outfits(p_body_male, [p_outfit_male_suit, p_outfit_combat, p_outfit_hoodie, p_outfit_coat])
    p_body_male.save(os.path.join(OUT, 'p_body_male.png'))

    # 3. Build 128x128 Portrait Faces (bald head dome + high-res facial features)
    p_face_base        = build_p_face('pl_port_body_female_bare.png', chin_y=105, template_name='pl_port_body_female_bare.png')
    p_face_bright      = build_p_face('pl_port_face_female_bright.png', chin_y=105, template_name='pl_port_body_female_bare.png')
    p_face_sharp       = build_p_face('pl_port_face_female_sharp.png', chin_y=105, template_name='pl_port_body_female_bare.png')
    p_face_male        = build_p_face('pl_port_body_male_bare.png', chin_y=105, template_name='pl_port_body_male_bare.png')
    p_face_male_bright = build_p_face('pl_port_face_male_bright.png', chin_y=105, template_name='pl_port_body_male_bare.png')
    p_face_male_sharp  = build_p_face('pl_port_face_male_sharp.png', chin_y=105, template_name='pl_port_body_male_bare.png')

    p_face_base.save(os.path.join(OUT, 'p_face_base.png'))
    p_face_bright.save(os.path.join(OUT, 'p_face_bright.png'))
    p_face_sharp.save(os.path.join(OUT, 'p_face_sharp.png'))
    p_face_male.save(os.path.join(OUT, 'p_face_male.png'))
    p_face_male_bright.save(os.path.join(OUT, 'p_face_male_bright.png'))
    p_face_male_sharp.save(os.path.join(OUT, 'p_face_male_sharp.png'))

    # 4. Build 128x128 Portrait Hair Overlays
    f_faces = [p_face_base, p_face_bright, p_face_sharp]
    m_faces = [p_face_male, p_face_male_bright, p_face_male_sharp]

    p_hair_base       = ensure_hair_covers_bald_dome(extract_p_hair('pl_port_female_base.png', is_long=False), f_faces)
    p_hair_long       = ensure_hair_covers_bald_dome(extract_p_hair('pl_port_hair_long.png', is_long=True), f_faces)
    p_hair_ponytail   = ensure_hair_covers_bald_dome(extract_p_hair('pl_port_hair_ponytail.png', is_long=False), f_faces)
    p_hair_male_short = ensure_hair_covers_bald_dome(extract_p_hair('pl_port_male_base.png', is_long=False), m_faces)
    p_hair_spiky      = ensure_hair_covers_bald_dome(extract_p_hair('pl_port_hair_spiky.png', is_long=False), m_faces)
    p_hair_buzz       = ensure_hair_covers_bald_dome(extract_p_hair('pl_port_hair_buzz.png', is_long=False), f_faces + m_faces)

    p_hair_base.save(os.path.join(OUT, 'p_hair_base.png'))
    p_hair_long.save(os.path.join(OUT, 'p_hair_long.png'))
    p_hair_ponytail.save(os.path.join(OUT, 'p_hair_ponytail.png'))
    p_hair_male_short.save(os.path.join(OUT, 'p_hair_male_short.png'))
    p_hair_spiky.save(os.path.join(OUT, 'p_hair_spiky.png'))
    p_hair_buzz.save(os.path.join(OUT, 'p_hair_buzz.png'))

    # 5. Update art/creator/parts.json with portrait.crop and pSrc / pEyes / pLashRow / pMouths / pWaist
    with open(PARTS_JSON, 'r', encoding='utf-8') as f:
        pj = json.load(f)

    # Full 120x120 high-res portrait crop from the 128x128 portrait canvas!
    pj['portrait'] = {
        'crop': [4, 8, 120, 120],
        'waist': 106
    }

    p_face_meta = {
        'base': {
            'pEyes': [[44, 74, 13, 10], [72, 74, 12, 10]],
            'pLashRow': 79,
            'pMouths': [
                [[58, 93, 9, 4, '#633e48'], [60, 94, 5, 2, '#d88b7c']],
                [[59, 92, 7, 5, '#633e48'], [61, 93, 3, 3, '#d88b7c']]
            ]
        },
        'bright': {
            'pEyes': [[43, 71, 13, 12], [70, 71, 13, 12]],
            'pLashRow': 78,
            'pMouths': [
                [[58, 91, 10, 6, '#633e48'], [60, 92, 6, 4, '#d88b7c']],
                [[59, 90, 8, 7, '#633e48'], [61, 92, 4, 4, '#d88b7c']]
            ]
        },
        'sharp': {
            'pEyes': [[43, 77, 15, 7], [69, 77, 15, 7]],
            'pLashRow': 80,
            'pMouths': [
                [[58, 94, 10, 4, '#633e48'], [60, 95, 6, 2, '#d88b7c']],
                [[59, 93, 8, 5, '#633e48'], [61, 94, 4, 3, '#d88b7c']]
            ]
        },
        'male': {
            'pEyes': [[41, 71, 13, 8], [68, 71, 13, 8]],
            'pLashRow': 75,
            'pMouths': [
                [[58, 93, 9, 4, '#633e48'], [60, 94, 5, 2, '#d88b7c']],
                [[59, 92, 7, 5, '#633e48'], [61, 93, 3, 3, '#d88b7c']]
            ]
        },
        'male_bright': {
            'pEyes': [[40, 71, 14, 9], [68, 71, 15, 9]],
            'pLashRow': 76,
            'pMouths': [
                [[57, 92, 11, 5, '#633e48'], [59, 93, 7, 3, '#d88b7c']],
                [[58, 91, 9, 6, '#633e48'], [60, 92, 5, 4, '#d88b7c']]
            ]
        },
        'male_sharp': {
            'pEyes': [[42, 73, 13, 6], [70, 73, 13, 6]],
            'pLashRow': 76,
            'pMouths': [
                [[58, 93, 9, 4, '#633e48'], [60, 94, 5, 2, '#d88b7c']],
                [[59, 92, 7, 5, '#633e48'], [61, 93, 3, 3, '#d88b7c']]
            ]
        }
    }

    for cat in ('body', 'outfit', 'face', 'hair'):
        for item in pj['parts'].get(cat, []):
            pid = item['id']
            item['pSrc'] = f'art/creator/p_{cat}_{pid}.png'
            if cat == 'body':
                item['pWaist'] = 106
            elif cat == 'face' and pid in p_face_meta:
                item.update(p_face_meta[pid])

    with open(PARTS_JSON, 'w', encoding='utf-8') as f:
        json.dump(pj, f, indent=2)

    print("Successfully built all 19 128x128 high-res portrait layers (p_*.png) and updated parts.json!")

if __name__ == '__main__':
    main()
