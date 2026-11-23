#!/usr/bin/env python3
"""Rebuild all 128x128 portrait layers (body, outfit, face, hair) cleanly from the raw
PixelLab renders in office/art/incoming/creator/ with:
  1. Zero skull-outline or forehead-band hair clipping.
  2. Zero bare-shoulder clipping outside outfits.
  3. Zero eyes/brows/lashes baked into hair layers.
  4. Mode-anchored 5-shade anime hair & outfit quantization (preventing flat-color mottling
     while preserving full 5-shade highlights and shadows) + 3-shade anime cell-shaded skin.
  5. Complete chin & mouth inside p_face_*.png, with 100% skin-ramp compatible resting
     mouths and calibrated multi-frame pMouths & pEyes.
"""
import os, json
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INC = os.path.join(ROOT, 'office', 'art', 'incoming', 'creator')
OUT = os.path.join(ROOT, 'art', 'creator')

OUTLINE = np.array([7, 6, 8], dtype=np.uint8)
SKIN_RAMP = np.array([[245, 197, 173], [216, 139, 124], [160, 78, 81]], dtype=np.uint8)
HAIR_RAMP = np.array([[94, 97, 115], [62, 66, 93], [48, 45, 73], [32, 28, 57], [22, 16, 35]], dtype=np.uint8)
STREAK_RAMP = np.array([[56, 170, 171], [49, 125, 137]], dtype=np.uint8)
EYES_RAMP = np.array([[50, 160, 121]], dtype=np.uint8)
OUTFIT_RAMP = np.array([[94, 97, 115], [62, 66, 93], [48, 45, 73], [32, 28, 57], [22, 16, 35]], dtype=np.uint8)
ACCENT_RAMP = np.array([[56, 170, 171], [49, 125, 137]], dtype=np.uint8)
WHITE = np.array([240, 244, 250], dtype=np.uint8)
WHITE_SHADOW = np.array([220, 226, 238], dtype=np.uint8)
LASH_COL = np.array([22, 16, 35], dtype=np.uint8)

EYE_BOXES = {
    'female_calm':   [(34, 41, 12, 10), (57, 40, 16, 11)],
    'female_bright': [(36, 32, 13, 12), (59, 38, 16, 12)],
    'female_sharp':  [(29, 41, 11, 7),  (49, 29, 16, 10)],
    'male_calm':     [(30, 40, 10, 8),  (50, 39, 13, 8)],
    'male_bright':   [(35, 34, 10, 10), (56, 40, 15, 9)],
    'male_sharp':    [(26, 40, 8, 7),   (48, 30, 12, 9)],
}

def load_rgba(path):
    return np.array(Image.open(path).convert('RGBA'))

def save_rgba(arr, path):
    Image.fromarray(arr, 'RGBA').save(path)

def get_face_excl_mask(g, ang, bare, him):
    """Mask of facial features & lower torso that must NEVER enter a hair layer."""
    excl = np.zeros((128, 128), dtype=bool)
    r_b, g_b, b_b, a_b = bare[:,:,0].astype(int), bare[:,:,1].astype(int), bare[:,:,2].astype(int), bare[:,:,3].astype(int)
    r_h, g_h, b_h, a_h = him[:,:,0].astype(int), him[:,:,1].astype(int), him[:,:,2].astype(int), him[:,:,3].astype(int)
    lum_b = 0.299*r_b + 0.587*g_b + 0.114*b_b
    diff_l1 = np.abs(r_h - r_b) + np.abs(g_h - g_b) + np.abs(b_h - b_b)

    if g == 'female' and ang == 'calm':
        excl[40:52, 31:47] = True
        excl[40:52, 56:73] = True
        excl[48:71, 38:65] = True
        brow = np.zeros((128, 128), dtype=bool)
        brow[34:40, 35:70] = True
        excl |= (brow & (a_b > 128) & (lum_b < 145))
        ear = np.zeros((128, 128), dtype=bool)
        ear[41:59, 72:83] = True
        excl |= (ear & (a_b > 128) & ((diff_l1 < 38) | (r_h > b_h + 10)))

    elif g == 'female' and ang == 'bright':
        excl[32:45, 36:50] = True
        excl[38:51, 58:75] = True
        excl[44:66, 36:67] = True
        brow = np.zeros((128, 128), dtype=bool)
        brow[27:34, 38:51] = True
        brow[33:40, 60:76] = True
        excl |= (brow & (a_b > 128) & (lum_b < 155))
        ear = np.zeros((128, 128), dtype=bool)
        ear[44:59, 71:84] = True
        excl |= (ear & (a_b > 128) & ((diff_l1 < 38) | (r_h > b_h + 10)))

    elif g == 'female' and ang == 'sharp':
        excl[41:49, 28:42] = True
        excl[29:40, 48:66] = True
        excl[40:67, 34:65] = True
        brow = np.zeros((128, 128), dtype=bool)
        brow[37:42, 29:40] = True
        brow[26:37, 43:57] = True
        excl |= (brow & (a_b > 128) & (lum_b < 155))
        ear = np.zeros((128, 128), dtype=bool)
        ear[33:53, 73:87] = True
        excl |= (ear & (a_b > 128) & ((diff_l1 < 38) | (r_h > b_h + 10)))

    elif g == 'male' and ang == 'calm':
        excl[40:49, 29:41] = True
        excl[38:48, 49:64] = True
        excl[46:73, 33:66] = True
        brow = np.zeros((128, 128), dtype=bool)
        brow[33:42, 28:64] = True
        excl |= (brow & (a_b > 128) & (lum_b < 145))
        ear = np.zeros((128, 128), dtype=bool)
        ear[35:57, 68:84] = True
        excl |= (ear & (a_b > 128) & ((diff_l1 < 38) | (r_h > b_h + 10)))

    elif g == 'male' and ang == 'bright':
        excl[34:45, 33:46] = True
        excl[40:50, 54:71] = True
        excl[45:70, 34:69] = True
        brow = np.zeros((128, 128), dtype=bool)
        brow[28:37, 35:47] = True
        brow[36:43, 52:73] = True
        excl |= (brow & (a_b > 128) & (lum_b < 145))
        ear = np.zeros((128, 128), dtype=bool)
        ear[44:61, 70:85] = True
        excl |= (ear & (a_b > 128) & ((diff_l1 < 38) | (r_h > b_h + 10)))

    elif g == 'male' and ang == 'sharp':
        excl[40:48, 25:36] = True
        excl[29:40, 47:61] = True
        excl[42:73, 28:68] = True
        brow = np.zeros((128, 128), dtype=bool)
        brow[37:42, 25:36] = True
        brow[26:39, 38:58] = True
        excl |= (brow & (a_b > 128) & (lum_b < 145))
        ear = np.zeros((128, 128), dtype=bool)
        ear[33:55, 71:85] = True
        excl |= (ear & (a_b > 128) & ((diff_l1 < 38) | (r_h > b_h + 10)))

    return excl

def quantize_5shade_ramp(lum_vals, ramp):
    """Mode-anchored 5-shade anime cell-shading quantizer:
    Never splits flat color clusters (minimum deadband of +-4.5 lum units around median/mode),
    while mapping real anime highlights and shadows across all 5 shades of ramp.
    """
    if len(lum_vals) == 0:
        return np.zeros((0, 3), dtype=np.uint8)
    med = float(np.median(lum_vals))
    std = float(np.std(lum_vals))
    scale = max(1.0, std / 11.0)
    # Thresholds anchored around median with a minimum deadband so flat surfaces stay solid
    t_deep = min(med - 11.0 * scale, np.percentile(lum_vals, 14) - 1.5)
    t_shad = min(med - 4.5 * scale,  np.percentile(lum_vals, 34) - 1.5)
    t_lmid = max(med + 4.5 * scale,  np.percentile(lum_vals, 72) + 1.5)
    t_high = max(med + 10.5 * scale, np.percentile(lum_vals, 88) + 1.5)

    out = np.zeros((len(lum_vals), 3), dtype=np.uint8)
    out[lum_vals <= t_deep] = ramp[4]
    out[(lum_vals > t_deep) & (lum_vals <= t_shad)] = ramp[3]
    out[(lum_vals > t_shad) & (lum_vals < t_lmid)] = ramp[2]
    out[(lum_vals >= t_lmid) & (lum_vals < t_high)] = ramp[1]
    out[lum_vals >= t_high] = ramp[0]
    return out

def build_face_and_body(g, ang, bare, hair_raws, outfit_raws):
    """Build clean, non-clipping p_face_* and p_body_* for (g, ang)."""
    r, gr, b, a = bare[:,:,0].astype(int), bare[:,:,1].astype(int), bare[:,:,2].astype(int), bare[:,:,3].astype(int)
    lum = 0.299*r + 0.587*gr + 0.114*b
    op = (a > 128)

    # 1. Common inner cranium silhouette across all hairs for this (g, ang)
    hair_sils = [(hr[:,:,3] > 128) for hr in hair_raws.values()]
    s_common = np.logical_and.reduce(hair_sils)
    # Erode ONLY the upper skull dome (y < 34) by 2px so face never pokes above any hair crown,
    # while keeping the side temple outlines at y >= 34 intact!
    s_eroded = ndi.binary_erosion(s_common, iterations=2)
    head_safe = op.copy()
    head_safe[:34, :] &= s_eroded[:34, :]
    head_safe[34:39, :] &= ndi.binary_erosion(s_common, iterations=1)[34:39, :]

    # 2. Common inner torso silhouette across all outfits for this (g, ang)
    outfit_sils = [(oraw[:,:,3] > 128) for oraw in outfit_raws.values()]
    u_common = np.logical_and.reduce(outfit_sils)
    u_eroded = ndi.binary_erosion(u_common, iterations=1)

    # 3. Determine which pixels of bare are covered by ANY outfit clothing/collar
    covered_by_outfit = np.zeros((128, 128), dtype=bool)
    for oid, oraw in outfit_raws.items():
        or_r, or_g, or_b, or_a = oraw[:,:,0].astype(int), oraw[:,:,1].astype(int), oraw[:,:,2].astype(int), oraw[:,:,3].astype(int)
        diff = np.abs(or_r - r) + np.abs(or_g - gr) + np.abs(or_b - b)
        is_cloth = (or_a > 128) & (diff > 42) & ((or_b > or_r + 4) | (or_r < 70) | ((or_r > 185) & (or_b > 190) & (np.abs(or_r - or_b) < 22)))
        is_cloth[:66, :] = False
        covered_by_outfit |= is_cloth

    chin_max_y = {
        ('female', 'calm'): 76,
        ('female', 'bright'): 69,
        ('female', 'sharp'): 74,
        ('male', 'calm'): 76,
        ('male', 'bright'): 73,
        ('male', 'sharp'): 74,
    }[(g, ang)]

    is_head = np.zeros((128, 128), dtype=bool)
    for y in range(0, chin_max_y + 1):
        for x in range(128):
            if not head_safe[y, x] or covered_by_outfit[y, x]:
                continue
            if g == 'female' and ang == 'calm' and y >= 55 and x > 50 + int(1.4 * max(0, 75 - y)):
                continue
            if g == 'female' and ang == 'sharp' and y >= 51 and x > 48 + int(1.5 * max(0, 73 - y)):
                continue
            if g == 'male' and ang == 'calm' and y >= 53 and x > 45 + int(1.4 * max(0, 75 - y)):
                continue
            if g == 'male' and ang == 'sharp' and y >= 51 and x > 39 + int(1.5 * max(0, 73 - y)):
                continue
            if g == 'female' and ang == 'bright':
                if (y >= 45 and x < 35) or (y >= 53 and x < 36) or (y >= 56 and x < 37) or (y >= 58 and x < 39):
                    continue
                if (y >= 57 and x > 66) or (y >= 62 and (x < 40 or x > 58)):
                    continue
            if g == 'male' and ang == 'bright':
                if (y >= 46 and x < 32) or (y >= 55 and x < 34) or (y >= 58 and x < 36) or (y >= 61 and x < 38):
                    continue
                if (y >= 59 and x > 68) or (y >= 64 and (x < 39 or x > 58)):
                    continue
            is_head[y, x] = True

    q_full = np.zeros((128, 128, 4), dtype=np.uint8)
    is_tank = op & (b > r + 10) & (np.arange(128)[:,None] > 52)
    is_outl = op & (r < 45) & (gr < 45) & (b < 68)

    # Remove bare skull's top dark outline (y < 36) so it never bleeds through hair
    skull_top_outl = is_outl & (np.arange(128)[:,None] < 36)
    eb_keep = np.zeros((128, 128), dtype=bool)
    if g == 'female' and ang == 'calm': eb_keep[34:40, 35:70] = True
    elif g == 'female' and ang == 'bright': eb_keep[27:40, 38:75] = True
    elif g == 'female' and ang == 'sharp':
        eb_keep[37:42, 29:40] = True
        eb_keep[27:37, 46:57] = True
    elif g == 'male' and ang == 'calm': eb_keep[33:42, 28:64] = True
    elif g == 'male' and ang == 'bright': eb_keep[28:42, 35:72] = True
    elif g == 'male' and ang == 'sharp': eb_keep[26:41, 26:58] = True
    skull_top_outl &= (~eb_keep)
    is_outl &= (~skull_top_outl)

    s0 = op & (~is_tank) & (~is_outl) & (gr >= 192)
    s1 = op & (~is_tank) & (~is_outl) & (gr >= 135) & (gr < 192)
    s2 = op & (~is_tank) & (~is_outl) & (gr < 135)
    q_full[s0] = [*SKIN_RAMP[0], 255]
    q_full[s1] = [*SKIN_RAMP[1], 255]
    q_full[s2] = [*SKIN_RAMP[2], 255]
    q_full[skull_top_outl] = [*SKIN_RAMP[0], 255]
    q_full[is_outl] = [*OUTLINE, 255]

    if g == 'male' and ang == 'sharp':
        m_sq = op & (np.arange(128)[:,None] >= 18) & (np.arange(128)[:,None] <= 26) & (np.arange(128)[None,:] >= 38) & (np.arange(128)[None,:] <= 46)
        q_full[m_sq] = [*SKIN_RAMP[0], 255]
    if g == 'female' and ang == 'sharp':
        q_full[29:33, 44:47] = [*SKIN_RAMP[0], 255]
    if g == 'male' and ang == 'bright':
        q_full[45:47, 35:37] = [*SKIN_RAMP[0], 255]

    if is_tank.any():
        q_full[is_tank & (~is_outl), :3] = quantize_5shade_ramp(lum[is_tank & (~is_outl)], OUTFIT_RAMP)
        q_full[is_tank & (~is_outl), 3] = 255

    brow_px = op & eb_keep & ((b >= r - 5) | (gr < 145))
    q_full[brow_px & (lum < 45)] = [*OUTLINE, 255]
    q_full[brow_px & (lum >= 45)] = [*LASH_COL, 255]

    key = f'{g}_{ang}'
    for (ex, ey, ew, eh) in EYE_BOXES[key]:
        for yy in range(ey, ey + eh):
            for xx in range(ex, ex + ew):
                if not op[yy, xx]: continue
                pr, pg, pb = r[yy, xx], gr[yy, xx], b[yy, xx]
                plum = lum[yy, xx]
                if pr > 210 and pg > 205 and pb > 210 and abs(pr - pb) < 22 and not (pr >= 244 and pg >= 218 and pr > pb):
                    q_full[yy, xx] = [*WHITE, 255]
                elif pr > 165 and pg > 165 and pb > 175 and (pb >= pr - 10):
                    q_full[yy, xx] = [*WHITE_SHADOW, 255]
                elif pb > pr + 12 and plum >= 42:
                    q_full[yy, xx] = [*EYES_RAMP[0], 255]
                elif plum < 42 or (pb >= pr - 5 and plum < 95):
                    q_full[yy, xx] = [*(OUTLINE if plum < 32 else LASH_COL), 255]

    eye_touchups = {
        'female_calm': {
            (38, 45): WHITE, (38, 46): WHITE, (43, 47): WHITE_SHADOW,
            (39, 46): EYES_RAMP[0], (40, 46): EYES_RAMP[0], (40, 47): EYES_RAMP[0], (41, 47): EYES_RAMP[0], (42, 47): EYES_RAMP[0],
            (39, 50): LASH_COL, (40, 50): LASH_COL, (41, 50): LASH_COL, (42, 50): LASH_COL, (43, 50): LASH_COL,
            (59, 44): WHITE, (59, 45): WHITE, (60, 45): WHITE, (60, 46): WHITE, (61, 46): WHITE_SHADOW,
            (63, 45): EYES_RAMP[0], (64, 46): EYES_RAMP[0], (65, 46): EYES_RAMP[0], (63, 47): EYES_RAMP[0], (64, 47): EYES_RAMP[0], (65, 47): EYES_RAMP[0],
            (62, 50): LASH_COL, (63, 50): LASH_COL, (64, 50): LASH_COL, (65, 50): LASH_COL, (66, 50): LASH_COL,
        },
        'female_bright': {
            (40, 36): WHITE, (40, 37): WHITE, (46, 39): WHITE, (46, 40): WHITE_SHADOW,
            (42, 39): EYES_RAMP[0], (43, 39): EYES_RAMP[0], (44, 39): EYES_RAMP[0], (42, 40): EYES_RAMP[0], (43, 40): EYES_RAMP[0], (44, 40): EYES_RAMP[0],
            (62, 42): WHITE, (62, 43): WHITE, (63, 43): WHITE, (67, 45): WHITE, (68, 45): WHITE_SHADOW,
            (64, 45): EYES_RAMP[0], (65, 45): EYES_RAMP[0], (66, 45): EYES_RAMP[0], (64, 46): EYES_RAMP[0], (65, 46): EYES_RAMP[0], (66, 46): EYES_RAMP[0],
            (63, 48): LASH_COL, (64, 48): LASH_COL, (65, 48): LASH_COL, (66, 48): LASH_COL, (67, 48): LASH_COL,
        },
        'female_sharp': {
            (33, 45): WHITE, (34, 45): WHITE, (33, 46): WHITE, (34, 46): WHITE_SHADOW,
            (35, 45): EYES_RAMP[0], (36, 45): EYES_RAMP[0], (35, 46): EYES_RAMP[0], (36, 46): EYES_RAMP[0], (37, 46): EYES_RAMP[0],
            (32, 47): LASH_COL, (33, 47): LASH_COL, (34, 47): LASH_COL, (35, 47): OUTLINE, (36, 47): OUTLINE, (37, 47): OUTLINE,
            (54, 35): WHITE, (55, 35): WHITE, (55, 36): WHITE_SHADOW, (60, 33): WHITE,
            (56, 34): EYES_RAMP[0], (57, 34): EYES_RAMP[0], (57, 35): EYES_RAMP[0], (58, 35): EYES_RAMP[0], (59, 35): EYES_RAMP[0], (58, 36): EYES_RAMP[0], (59, 36): EYES_RAMP[0],
            (55, 37): LASH_COL, (56, 37): LASH_COL, (57, 37): LASH_COL, (58, 37): LASH_COL, (59, 37): LASH_COL, (60, 37): LASH_COL,
        },
        'male_calm': {
            (32, 44): WHITE, (32, 45): WHITE, (37, 45): WHITE_SHADOW,
            (33, 45): EYES_RAMP[0], (34, 45): EYES_RAMP[0], (35, 45): EYES_RAMP[0], (33, 46): EYES_RAMP[0], (34, 46): EYES_RAMP[0], (35, 46): EYES_RAMP[0],
            (32, 47): LASH_COL, (33, 47): LASH_COL, (34, 47): LASH_COL, (35, 47): LASH_COL, (36, 47): LASH_COL,
            (53, 42): WHITE, (53, 43): WHITE, (58, 43): WHITE, (58, 44): WHITE_SHADOW,
            (55, 43): EYES_RAMP[0], (56, 43): EYES_RAMP[0], (57, 43): EYES_RAMP[0], (55, 44): EYES_RAMP[0], (56, 44): EYES_RAMP[0], (57, 44): EYES_RAMP[0],
            (53, 45): LASH_COL, (54, 45): LASH_COL, (55, 45): OUTLINE, (56, 45): OUTLINE, (57, 45): OUTLINE, (58, 45): LASH_COL,
        },
        'male_bright': {
            (36, 40): WHITE, (36, 41): WHITE, (37, 41): WHITE_SHADOW,
            (38, 40): EYES_RAMP[0], (39, 40): EYES_RAMP[0], (38, 41): EYES_RAMP[0], (39, 41): EYES_RAMP[0], (40, 41): EYES_RAMP[0],
            (36, 42): LASH_COL, (37, 42): LASH_COL, (38, 42): LASH_COL, (39, 42): LASH_COL, (40, 42): LASH_COL, (41, 42): LASH_COL,
            (58, 44): WHITE, (59, 44): WHITE, (64, 45): WHITE, (65, 45): WHITE_SHADOW,
            (61, 45): EYES_RAMP[0], (62, 45): EYES_RAMP[0], (63, 45): EYES_RAMP[0], (61, 46): EYES_RAMP[0], (62, 46): EYES_RAMP[0], (63, 46): EYES_RAMP[0],
            (59, 47): LASH_COL, (60, 47): LASH_COL, (61, 47): OUTLINE, (62, 47): OUTLINE, (63, 47): OUTLINE, (64, 47): LASH_COL, (65, 47): LASH_COL,
        },
        'male_sharp': {
            (28, 44): WHITE, (29, 44): WHITE, (28, 45): WHITE_SHADOW,
            (30, 43): EYES_RAMP[0], (31, 43): EYES_RAMP[0], (30, 44): EYES_RAMP[0], (31, 44): EYES_RAMP[0], (32, 44): EYES_RAMP[0],
            (27, 46): LASH_COL, (28, 46): LASH_COL, (29, 46): LASH_COL, (30, 46): LASH_COL, (31, 46): LASH_COL,
            (51, 34): WHITE, (52, 34): WHITE, (56, 32): WHITE,
            (53, 33): EYES_RAMP[0], (54, 33): EYES_RAMP[0], (55, 33): EYES_RAMP[0], (53, 34): EYES_RAMP[0], (54, 34): EYES_RAMP[0], (55, 34): EYES_RAMP[0],
            (51, 35): LASH_COL, (52, 35): OUTLINE, (53, 35): OUTLINE, (54, 35): LASH_COL, (55, 35): LASH_COL,
        }
    }
    for (xx, yy), col in eye_touchups.get(key, {}).items():
        q_full[yy, xx] = [*col, 255]

    # Polish resting (mouth=0) mouths using strictly SKIN_RAMP shades
    if key == 'female_calm':
        for yy in range(61, 66):
            for xx in range(44, 58):
                q_full[yy, xx] = [*SKIN_RAMP[0], 255]
        for xx in (45, 55, 56): q_full[62, xx] = [*SKIN_RAMP[1], 255]
        for xx in range(46, 55): q_full[63, xx] = [*SKIN_RAMP[2], 255]
        for xx in range(48, 53): q_full[64, xx] = [*SKIN_RAMP[1], 255]

    elif key == 'female_bright':
        for yy in range(52, 62):
            for xx in range(42, 56):
                q_full[yy, xx] = [*SKIN_RAMP[0], 255]
        for xx in (44, 45): q_full[55, xx] = [*SKIN_RAMP[2], 255]
        for xx in range(46, 52): q_full[56, xx] = [*SKIN_RAMP[2], 255]
        for xx in (52, 53): q_full[55, xx] = [*SKIN_RAMP[2], 255]
        for xx in range(47, 51): q_full[57, xx] = [*SKIN_RAMP[1], 255]

    elif key == 'female_sharp':
        for yy in range(53, 61):
            for xx in range(42, 56):
                q_full[yy, xx] = [*SKIN_RAMP[0], 255]
        for xx in (44, 45): q_full[57, xx] = [*SKIN_RAMP[2], 255]
        for xx in (46, 47, 48): q_full[56, xx] = [*SKIN_RAMP[2], 255]
        for xx in (49, 50, 51): q_full[55, xx] = [*SKIN_RAMP[2], 255]
        for xx in (52, 53): q_full[54, xx] = [*SKIN_RAMP[2], 255]
        for xx in (47, 48, 49): q_full[58, xx] = [*SKIN_RAMP[1], 255]

    elif key == 'male_calm':
        for yy in range(62, 66):
            for xx in range(39, 52):
                q_full[yy, xx] = [*SKIN_RAMP[0], 255]
        for xx in range(40, 44): q_full[64, xx] = [*SKIN_RAMP[2], 255]
        for xx in range(44, 50): q_full[63, xx] = [*SKIN_RAMP[2], 255]
        q_full[62, 50] = [*SKIN_RAMP[1], 255]
        for xx in range(42, 46): q_full[65, xx] = [*SKIN_RAMP[1], 255]

    elif key == 'male_bright':
        for yy in range(56, 64):
            for xx in range(37, 55):
                q_full[yy, xx] = [*SKIN_RAMP[0], 255]
        for xx in (39, 40): q_full[58, xx] = [*SKIN_RAMP[2], 255]
        for xx in range(41, 45): q_full[59, xx] = [*SKIN_RAMP[2], 255]
        for xx in range(45, 50): q_full[60, xx] = [*SKIN_RAMP[2], 255]
        for xx in (50, 51): q_full[59, xx] = [*SKIN_RAMP[2], 255]
        for xx in range(43, 48): q_full[61, xx] = [*SKIN_RAMP[1], 255]

    elif key == 'male_sharp':
        for yy in range(56, 62):
            for xx in range(35, 47):
                q_full[yy, xx] = [*SKIN_RAMP[0], 255]
        for xx in (36, 37): q_full[58, xx] = [*SKIN_RAMP[2], 255]
        for xx in range(38, 44): q_full[57, xx] = [*SKIN_RAMP[2], 255]
        for xx in (44, 45): q_full[58, xx] = [*SKIN_RAMP[2], 255]
        for xx in range(38, 42): q_full[60, xx] = [*SKIN_RAMP[1], 255]

    face_arr = np.zeros((128, 128, 4), dtype=np.uint8)
    face_arr[is_head] = q_full[is_head]

    is_body = op & (~is_head | ndi.binary_dilation(~is_head & op, iterations=1))
    body_top_y = 55 if ang == 'bright' else 48
    is_body[:body_top_y, :] = False
    clamp_y = 46 if ang == 'bright' else 58
    is_body[clamp_y:, :] &= u_eroded[clamp_y:, :]
    body_arr = np.zeros((128, 128, 4), dtype=np.uint8)
    body_arr[is_body] = q_full[is_body]

    return body_arr, face_arr

def build_outfit(g, ang, oid, oraw, bare, is_head):
    """Extract and quantize outfit layer cleanly."""
    r, gr, b, a = oraw[:,:,0].astype(int), oraw[:,:,1].astype(int), oraw[:,:,2].astype(int), oraw[:,:,3].astype(int)
    br, bg, bb, ba = bare[:,:,0].astype(int), bare[:,:,1].astype(int), bare[:,:,2].astype(int), bare[:,:,3].astype(int)
    lum = 0.299*r + 0.587*gr + 0.114*b
    diff = np.abs(r - br) + np.abs(gr - bg) + np.abs(b - bb)
    op = (a > 128)

    # Identify white shirt collar vs skin pixels in oraw:
    # White shirt collar is cool/neutral white (r - gr <= 8 and r - b <= 8), whereas skin is warm (r - gr >= 12)
    is_white_shirt = (oid in ('base', 'male_suit')) & (r > 165) & (gr > 165) & (b > 170) & ((r - gr) <= 8) & ((r - b) <= 8)
    is_skin_o = op & (~is_white_shirt) & (
        ((r > b + 4) & (gr > 85) & (r > 120)) |
        ((r >= b - 8) & (r > 140) & (gr > 105) & (ba > 128) & (br > bb + 4)) |
        ((r > 235) & (gr > 220) & (b > 220) & (ba > 128) & (br > bb + 4))
    )

    m_out = op & (~is_head) & (~is_skin_o)
    # Remove any stray pixels above y=55 inside x<78 (jawline/ear/temple)
    m_out[:51, :] = False
    m_out[:56, :78] = False
    # In base and male_suit, clothing starts at the shirt collar (y >= 60 in calm/sharp, y >= 55 in bright)
    if oid in ('base', 'male_suit'):
        min_suit_y = 54 if ang == 'bright' else 59
        m_out[:min_suit_y, :] = False
    # Exclude bare neck/chin outline pixels unchanged from bare
    m_out[:66, :] &= ~((ba[:66, :] > 128) & (diff[:66, :] < 38))

    lbls, n_comp = ndi.label(m_out, structure=np.ones((3, 3)))
    for c_id in range(1, n_comp + 1):
        if (lbls == c_id).sum() < 15:
            m_out[lbls == c_id] = False

    out = np.zeros((128, 128, 4), dtype=np.uint8)
    if not m_out.any():
        return out

    is_white = m_out & is_white_shirt
    is_teal = m_out & (~is_white) & (((gr > r + 15) & (b > r + 15) & (gr > 85)) | ((b > r + 35) & (gr > r + 10) & (gr > 110)))
    inner = ndi.binary_erosion(m_out, iterations=1)
    boundary = m_out & (~inner)
    is_outl = m_out & (~is_white) & (~is_teal) & (((r < 28) & (gr < 30) & (b < 54)) | (boundary & (lum < 50)))
    is_body = m_out & (~is_white) & (~is_teal) & (~is_outl)

    out[is_outl] = [*OUTLINE, 255]
    out[is_white & (lum >= 210)] = [*WHITE, 255]
    out[is_white & (lum < 210)] = [*WHITE_SHADOW, 255]
    if is_teal.any():
        t_med = np.median(gr[is_teal])
        out[is_teal & (gr >= t_med)] = [*ACCENT_RAMP[0], 255]
        out[is_teal & (gr < t_med)] = [*ACCENT_RAMP[1], 255]
    if is_body.any():
        out[is_body, :3] = quantize_5shade_ramp(lum[is_body], OUTFIT_RAMP)
        out[is_body, 3] = 255

    return out

def build_hair(g, ang, hid, hraw, bare):
    """Extract and quantize hair layer cleanly with zero eye/brow bake-in and full 5-shade anime depth."""
    r, gr, b, a = hraw[:,:,0].astype(int), hraw[:,:,1].astype(int), hraw[:,:,2].astype(int), hraw[:,:,3].astype(int)
    br, bg, bb, ba = bare[:,:,0].astype(int), bare[:,:,1].astype(int), bare[:,:,2].astype(int), bare[:,:,3].astype(int)
    lum = 0.25*r + 0.45*gr + 0.30*b
    blum = 0.25*br + 0.45*bg + 0.30*bb
    diff = np.abs(r - br) + np.abs(gr - bg) + np.abs(b - bb)
    op = (a > 128)
    b_op = (ba > 128)

    excl = get_face_excl_mask(g, ang, bare, hraw)
    is_tank_bare = b_op & (bb > br + 10) & (np.arange(128)[:,None] > 52)

    if g == 'female' and ang == 'calm' and hid == 'ponytail':
        is_skin_h = op & (r >= 238) & (gr >= 205) & (b >= 208) & ((r - gr) < 42)
        same_as_bare = b_op & (np.arange(128)[:,None] >= 28) & (diff < 24)
        m_hair = op & (~excl) & (~is_skin_h) & (~same_as_bare)
        m_hair[62:, :62] = False
        m_hair[68:, 62:76] &= (~b_op[68:, 62:76] | (diff[68:, 62:76] > 35))

        lbls, n_comp = ndi.label(m_hair, structure=np.ones((3, 3)))
        for c_id in range(1, n_comp + 1):
            if (lbls == c_id).sum() < 10:
                m_hair[lbls == c_id] = False

        out = np.zeros((128, 128, 4), dtype=np.uint8)
        inner = ndi.binary_erosion(m_hair, iterations=1)
        boundary = m_hair & (~inner)
        is_streak = m_hair & (b > r + 5) & (gr > r + 5)
        is_outl = m_hair & (~is_streak) & ((lum < 75) | (boundary & (lum < 145)))
        is_body = m_hair & (~is_streak) & (~is_outl)

        out[is_outl] = [*OUTLINE, 255]
        if is_streak.any():
            t_med = np.median(gr[is_streak])
            out[is_streak & (gr >= t_med)] = [*STREAK_RAMP[0], 255]
            out[is_streak & (gr < t_med)] = [*STREAK_RAMP[1], 255]
        if is_body.any():
            out[is_body, :3] = quantize_5shade_ramp(lum[is_body], HAIR_RAMP)
            out[is_body, 3] = 255
        return out

    elif g == 'male' and ang == 'bright' and hid == 'male_short':
        cand = op & (~excl) & (np.arange(128)[:,None] <= 52)
        is_bare_skin_same = b_op & (np.arange(128)[:,None] > 26) & (diff < 22) & (r > b + 4) & (gr > 140)
        is_forehead_skin = (np.arange(128)[:,None] >= 26) & (r >= 242) & (gr >= 200) & (gr <= 230) & (b >= 205) & (r > gr + 18) & (diff < 28)
        m_hair = cand & (~is_bare_skin_same) & (~is_forehead_skin)
        m_hair[42:, :36] = False

        lbls, n_comp = ndi.label(m_hair, structure=np.ones((3, 3)))
        for c_id in range(1, n_comp + 1):
            if (lbls == c_id).sum() < 10:
                m_hair[lbls == c_id] = False

        out = np.zeros((128, 128, 4), dtype=np.uint8)
        inner = ndi.binary_erosion(m_hair, iterations=1)
        boundary = m_hair & (~inner)
        is_outl = m_hair & ((lum < 65) | (boundary & (lum < 140)))
        is_body = m_hair & (~is_outl)

        out[is_outl] = [*OUTLINE, 255]
        if is_body.any():
            out[is_body, :3] = quantize_5shade_ramp(lum[is_body], HAIR_RAMP)
            out[is_body, 3] = 255
        for yy in range(22, 34):
            for xx in range(41, 52):
                if is_body[yy, xx] and tuple(out[yy, xx, :3]) == tuple(HAIR_RAMP[0]) and (xx + yy) % 5 in (0, 1):
                    out[yy, xx, :3] = STREAK_RAMP[0] if yy < 28 else STREAK_RAMP[1]
        return out

    else:
        is_skin_h = op & (r > b + 6) & (gr > 110) & (r > 140)
        is_skin_h |= (op & (r > 235) & (gr > 220) & (b > 220) & (r >= b))
        if hid == 'buzz':
            is_buzz_fade = op & (np.arange(128)[:,None] < 46) & (~excl) & (diff > 22) & ((b >= r - 14) | (lum < 175))
            is_skin_h &= (~is_buzz_fade)

        m_hair = op & (~excl) & (~is_skin_h)

        if hid == 'buzz':
            max_y = 48 if ang != 'sharp' else 46
            m_hair[max_y:, :] = False
            m_hair[28:, :] &= ~(b_op[28:, :] & (diff[28:, :] < 20) & (blum[28:, :] < 55))
        elif hid == 'male_short':
            max_y = 53
            m_hair[max_y:, :] = False
            m_hair[30:, :] &= ~(b_op[30:, :] & (diff[30:, :] < 20) & (blum[30:, :] < 55))
        elif hid == 'spiky':
            max_y = 60 if ang != 'bright' else 56
            m_hair[max_y:, :] = False
            m_hair[34:, :] &= ~(b_op[34:, :] & (diff[34:, :] < 20) & (blum[34:, :] < 55))
        elif hid == 'base':
            max_y = {'calm': 68, 'bright': 62, 'sharp': 66}[ang]
            m_hair[max_y:, :] = False
            m_hair[51:, :] &= ~(b_op[51:, :] & (diff[51:, :] < 26))
        elif hid == 'ponytail':
            l_max_y = 55 if ang == 'bright' else 61
            m_hair[l_max_y:, :64] = False
            m_hair[56:, :] &= ~(is_tank_bare[56:, :] & (diff[56:, :] < 26))
            m_hair[56:, :] &= ~(b_op[56:, :] & (diff[56:, :] < 22) & (blum[56:, :] < 55))
        elif hid == 'long':
            m_hair[56:, :] &= ~(is_tank_bare[56:, :] & (diff[56:, :] < 20))
            if ang == 'calm':
                m_hair[68:, 44:63] = False
            elif ang == 'bright':
                m_hair[62:, 37:57] = False
            elif ang == 'sharp':
                m_hair[68:, 41:65] = False

        lbls, n_comp = ndi.label(m_hair, structure=np.ones((3, 3)))
        for c_id in range(1, n_comp + 1):
            comp = (lbls == c_id)
            if comp.sum() < 12 or not comp[:48, :].any():
                m_hair[comp] = False

        out = np.zeros((128, 128, 4), dtype=np.uint8)
        if not m_hair.any():
            return out

        inner = ndi.binary_erosion(m_hair, iterations=1)
        boundary = m_hair & (~inner)
        is_streak = m_hair & (((gr > r + 18) & (b > r + 18) & (gr > 85)) | ((b > r + 35) & (gr > r + 12) & (gr > 110)))
        is_outl = m_hair & (~is_streak) & (((r < 24) & (gr < 28) & (b < 52)) | (boundary & (lum < 48)))
        is_body = m_hair & (~is_streak) & (~is_outl)

        out[is_outl] = [*OUTLINE, 255]
        if is_streak.any():
            t_med = np.median(gr[is_streak])
            out[is_streak & (gr >= t_med)] = [*STREAK_RAMP[0], 255]
            out[is_streak & (gr < t_med)] = [*STREAK_RAMP[1], 255]
        if is_body.any():
            out[is_body, :3] = quantize_5shade_ramp(lum[is_body], HAIR_RAMP)
            out[is_body, 3] = 255
        return out

def update_parts_json():
    parts_json_path = os.path.join(OUT, 'parts.json')
    with open(parts_json_path, 'r', encoding='utf-8') as f:
        pj = json.load(f)

    # 1. Body pSrc
    for b in pj['parts']['body']:
        bid = b['id']
        if bid == 'pl_f':
            b['pSrc'] = {
                'calm': 'art/creator/p_pl_body_f.png',
                'bright': 'art/creator/p_pl_body_f.png',
                'sharp': 'art/creator/p_pl_body_f.png'
            }
        else:
            b['pSrc'] = {
                'calm': f'art/creator/p_body_{bid}_calm.png',
                'bright': f'art/creator/p_body_{bid}_bright.png',
                'sharp': f'art/creator/p_body_{bid}_sharp.png'
            }

    # 2. Outfit pSrc (fix all 404 paths!)
    outfit_psrc_map = {
        'base': {
            'calm': 'art/creator/p_outfit_base_calm.png',
            'bright': 'art/creator/p_outfit_base_bright.png',
            'sharp': 'art/creator/p_outfit_base_sharp.png'
        },
        'f_combat': {
            'calm': 'art/creator/p_outfit_combat_female_calm.png',
            'bright': 'art/creator/p_outfit_combat_female_bright.png',
            'sharp': 'art/creator/p_outfit_combat_female_sharp.png'
        },
        'f_hoodie': {
            'calm': 'art/creator/p_outfit_hoodie_female_calm.png',
            'bright': 'art/creator/p_outfit_hoodie_female_bright.png',
            'sharp': 'art/creator/p_outfit_hoodie_female_sharp.png'
        },
        'f_coat': {
            'calm': 'art/creator/p_outfit_coat_female_calm.png',
            'bright': 'art/creator/p_outfit_coat_female_bright.png',
            'sharp': 'art/creator/p_outfit_coat_female_sharp.png'
        },
        'male_suit': {
            'calm': 'art/creator/p_outfit_male_suit_calm.png',
            'bright': 'art/creator/p_outfit_male_suit_bright.png',
            'sharp': 'art/creator/p_outfit_male_suit_sharp.png'
        },
        'm_combat': {
            'calm': 'art/creator/p_outfit_combat_male_calm.png',
            'bright': 'art/creator/p_outfit_combat_male_bright.png',
            'sharp': 'art/creator/p_outfit_combat_male_sharp.png'
        },
        'm_hoodie': {
            'calm': 'art/creator/p_outfit_hoodie_male_calm.png',
            'bright': 'art/creator/p_outfit_hoodie_male_bright.png',
            'sharp': 'art/creator/p_outfit_hoodie_male_sharp.png'
        },
        'm_coat': {
            'calm': 'art/creator/p_outfit_coat_male_calm.png',
            'bright': 'art/creator/p_outfit_coat_male_bright.png',
            'sharp': 'art/creator/p_outfit_coat_male_sharp.png'
        },
        'pl_f_combat': {
            'calm': 'art/creator/p_pl_outfit_f_combat.png',
            'bright': 'art/creator/p_pl_outfit_f_combat.png',
            'sharp': 'art/creator/p_pl_outfit_f_combat.png'
        }
    }
    for o in pj['parts']['outfit']:
        oid = o['id']
        if oid in outfit_psrc_map:
            o['pSrc'] = outfit_psrc_map[oid]

    # 3. Hair pSrc
    for h in pj['parts']['hair']:
        hid = h['id']
        if hid == 'pl_bob':
            h['pSrc'] = {
                'calm': 'art/creator/p_pl_hair_f_bob.png',
                'bright': 'art/creator/p_pl_hair_f_bob.png',
                'sharp': 'art/creator/p_pl_hair_f_bob.png'
            }
        elif h.get('gender') == 'unisex':
            h['pSrc'] = {
                'female': {
                    'calm': f'art/creator/p_hair_{hid}_female_calm.png',
                    'bright': f'art/creator/p_hair_{hid}_female_bright.png',
                    'sharp': f'art/creator/p_hair_{hid}_female_sharp.png'
                },
                'male': {
                    'calm': f'art/creator/p_hair_{hid}_male_calm.png',
                    'bright': f'art/creator/p_hair_{hid}_male_bright.png',
                    'sharp': f'art/creator/p_hair_{hid}_male_sharp.png'
                }
            }
        else:
            h['pSrc'] = {
                'calm': f'art/creator/p_hair_{hid}_calm.png',
                'bright': f'art/creator/p_hair_{hid}_bright.png',
                'sharp': f'art/creator/p_hair_{hid}_sharp.png'
            }

    # 4. Calibrated Face pEyes and pMouths
    face_configs = {
        'base': {
            'pSrc': 'art/creator/p_face_base.png',
            'pEyes': [
                [31, 44, 3, 4, 46], [34, 42, 3, 6, 46], [37, 42, 6, 10, 47], [43, 44, 3, 7, 47],
                [57, 43, 2, 6, 47], [59, 41, 8, 10, 46], [67, 41, 3, 9, 46], [70, 44, 4, 3, 45]
            ],
            'pLashRow': 46,
            'pMouths': [
                [
                    [45, 62, 12, 3, 'skin:0'],
                    [46, 62, 9, 1, 'skin:2'],
                    [47, 63, 7, 2, '#4a2533'],
                    [48, 64, 5, 1, 'skin:1'],
                    [48, 65, 5, 1, 'skin:2']
                ],
                [
                    [45, 61, 12, 4, 'skin:0'],
                    [46, 61, 9, 1, 'skin:2'],
                    [46, 62, 9, 3, '#4a2533'],
                    [48, 62, 5, 1, '#f0f4fa'],
                    [48, 64, 5, 1, 'skin:1'],
                    [47, 65, 7, 1, 'skin:2']
                ]
            ]
        },
        'bright': {
            'pSrc': 'art/creator/p_face_bright.png',
            'pEyes': [
                [36, 34, 4, 9, 39], [40, 31, 6, 11, 38], [46, 34, 3, 8, 39],
                [59, 39, 3, 9, 44], [62, 38, 9, 12, 44], [71, 41, 4, 9, 45]
            ],
            'pLashRow': 41,
            'pMouths': [
                [
                    [44, 54, 10, 4, 'skin:0'],
                    [45, 54, 8, 1, 'skin:2'],
                    [45, 55, 8, 3, '#4a2533'],
                    [46, 57, 6, 1, 'skin:1'],
                    [46, 58, 6, 1, 'skin:2']
                ],
                [
                    [43, 53, 12, 6, 'skin:0'],
                    [44, 54, 10, 1, 'skin:2'],
                    [44, 55, 10, 4, '#4a2533'],
                    [46, 55, 6, 1, '#f0f4fa'],
                    [46, 57, 6, 2, 'skin:1'],
                    [46, 59, 6, 1, 'skin:2']
                ]
            ]
        },
        'sharp': {
            'pSrc': 'art/creator/p_face_sharp.png',
            'pEyes': [
                [31, 43, 3, 6, 46], [34, 42, 4, 6, 45], [38, 42, 3, 4, 44],
                [48, 34, 4, 5, 37], [52, 32, 4, 7, 36], [56, 30, 5, 8, 35], [61, 31, 4, 6, 34]
            ],
            'pLashRow': 38,
            'pMouths': [
                [
                    [43, 53, 12, 6, 'skin:0'],
                    [45, 56, 4, 1, 'skin:2'],
                    [49, 55, 4, 1, 'skin:2'],
                    [45, 57, 4, 2, '#4a2533'],
                    [49, 56, 4, 2, '#4a2533'],
                    [46, 58, 3, 1, 'skin:1'],
                    [49, 57, 3, 1, 'skin:1'],
                    [46, 59, 5, 1, 'skin:2']
                ],
                [
                    [43, 53, 12, 6, 'skin:0'],
                    [44, 56, 5, 1, 'skin:2'],
                    [49, 55, 5, 1, 'skin:2'],
                    [45, 57, 4, 3, '#4a2533'],
                    [49, 56, 4, 3, '#4a2533'],
                    [46, 59, 3, 1, 'skin:1'],
                    [49, 58, 3, 1, 'skin:1'],
                    [46, 60, 6, 1, 'skin:2']
                ]
            ]
        },
        'male': {
            'pSrc': 'art/creator/p_face_male.png',
            'pEyes': [
                [31, 41, 3, 7, 45], [34, 41, 5, 7, 45],
                [50, 39, 4, 7, 43], [54, 38, 5, 8, 43], [59, 38, 3, 6, 42]
            ],
            'pLashRow': 44,
            'pMouths': [
                [
                    [40, 62, 11, 4, 'skin:0'],
                    [41, 63, 8, 1, 'skin:2'],
                    [42, 64, 6, 2, '#4a2533'],
                    [43, 65, 4, 1, 'skin:1'],
                    [43, 66, 4, 1, 'skin:2']
                ],
                [
                    [40, 62, 11, 4, 'skin:0'],
                    [41, 62, 8, 1, 'skin:2'],
                    [41, 63, 8, 3, '#4a2533'],
                    [43, 65, 5, 1, 'skin:1'],
                    [42, 66, 6, 1, 'skin:2']
                ]
            ]
        },
        'male_bright': {
            'pSrc': 'art/creator/p_face_male_bright.png',
            'pEyes': [
                [36, 35, 4, 8, 40], [40, 36, 4, 8, 40],
                [56, 42, 3, 6, 45], [59, 41, 6, 8, 45], [65, 43, 6, 6, 46]
            ],
            'pLashRow': 43,
            'pMouths': [
                [
                    [39, 58, 13, 4, 'skin:0'],
                    [40, 58, 10, 1, 'skin:2'],
                    [41, 59, 8, 2, '#4a2533'],
                    [42, 60, 6, 1, 'skin:1'],
                    [42, 61, 6, 1, 'skin:2']
                ],
                [
                    [39, 57, 13, 5, 'skin:0'],
                    [40, 58, 10, 1, 'skin:2'],
                    [40, 59, 10, 3, '#4a2533'],
                    [42, 59, 6, 1, '#f0f4fa'],
                    [42, 61, 6, 1, 'skin:1'],
                    [42, 62, 6, 1, 'skin:2']
                ]
            ]
        },
        'male_sharp': {
            'pSrc': 'art/creator/p_face_male_sharp.png',
            'pEyes': [
                [27, 42, 3, 5, 45], [30, 40, 4, 7, 44],
                [46, 34, 4, 4, 36], [50, 31, 4, 6, 35], [54, 29, 6, 7, 33]
            ],
            'pLashRow': 39,
            'pMouths': [
                [
                    [36, 57, 10, 4, 'skin:0'],
                    [37, 57, 8, 1, 'skin:2'],
                    [37, 58, 7, 2, '#4a2533'],
                    [38, 59, 5, 1, 'skin:1'],
                    [38, 60, 5, 1, 'skin:2']
                ],
                [
                    [36, 56, 10, 5, 'skin:0'],
                    [37, 56, 8, 1, 'skin:2'],
                    [37, 57, 8, 3, '#4a2533'],
                    [38, 59, 6, 1, 'skin:1'],
                    [38, 60, 6, 1, 'skin:2']
                ]
            ]
        },
        'pl_calm': {
            'pSrc': 'art/creator/p_pl_face_f_calm.png',
            'pEyes': [[46, 54, 9, 8, 56], [74, 54, 9, 8, 56]],
            'pLashRow': 56,
            'pMouths': [
                [[61, 71, 6, 3, 'skin:0'], [62, 72, 4, 1, 'skin:2'], [62, 73, 4, 1, '#4a2533'], [63, 74, 2, 1, 'skin:1']],
                [[61, 71, 6, 3, 'skin:0'], [61, 72, 6, 2, '#4a2533'], [62, 73, 4, 1, 'skin:1'], [62, 74, 4, 1, 'skin:2']]
            ]
        }
    }

    for f_entry in pj['parts']['face']:
        fid = f_entry['id']
        if fid in face_configs:
            cfg = face_configs[fid]
            f_entry['pSrc'] = cfg['pSrc']
            f_entry['pEyes'] = cfg['pEyes']
            f_entry['pLashRow'] = cfg['pLashRow']
            f_entry['pMouths'] = cfg['pMouths']

    with open(parts_json_path, 'w', encoding='utf-8') as f:
        json.dump(pj, f, indent=2)
    print('Updated art/creator/parts.json with valid pSrc and calibrated pEyes/pMouths!')

def main():
    angles = ['calm', 'bright', 'sharp']
    f_hairs = ['base', 'long', 'ponytail', 'spiky', 'buzz']
    m_hairs = ['male_short', 'spiky', 'buzz']
    f_outfits = ['base', 'combat', 'hoodie', 'coat']
    m_outfits = ['male_suit', 'combat', 'hoodie', 'coat']

    for g, hairs, outfits in [('female', f_hairs, f_outfits), ('male', m_hairs, m_outfits)]:
        for ang in angles:
            bare = load_rgba(os.path.join(INC, f'angle_{g}_{ang}_bare.png'))
            hair_raws = {h: load_rgba(os.path.join(INC, f'{ang}_{g}_hair_{h}.png')) for h in hairs}
            outfit_raws = {o: load_rgba(os.path.join(INC, f'{ang}_{g}_outfit_{o}.png')) for o in outfits}

            body_arr, face_arr = build_face_and_body(g, ang, bare, hair_raws, outfit_raws)
            is_head = (face_arr[:,:,3] > 0)

            body_id = 'base' if g == 'female' else 'male'
            save_rgba(body_arr, os.path.join(OUT, f'p_body_{body_id}_{ang}.png'))
            if ang == 'calm':
                save_rgba(body_arr, os.path.join(OUT, f'p_body_{body_id}.png'))

            face_id = ('base' if ang == 'calm' else ang) if g == 'female' else ('male' if ang == 'calm' else f'male_{ang}')
            save_rgba(face_arr, os.path.join(OUT, f'p_face_{face_id}.png'))
            print(f'Saved body & face for {g} {ang}')

            for o, oraw in outfit_raws.items():
                o_arr = build_outfit(g, ang, o, oraw, bare, is_head)
                if o in ('base', 'male_suit'):
                    out_fn = f'p_outfit_{o}_{ang}.png'
                else:
                    out_fn = f'p_outfit_{o}_{g}_{ang}.png'
                save_rgba(o_arr, os.path.join(OUT, out_fn))
                if ang == 'calm' and (g == 'female' or o == 'male_suit'):
                    save_rgba(o_arr, os.path.join(OUT, f'p_outfit_{o}.png'))

            for h, hraw in hair_raws.items():
                h_arr = build_hair(g, ang, h, hraw, bare)
                if h in ('spiky', 'buzz'):
                    out_fn = f'p_hair_{h}_{g}_{ang}.png'
                else:
                    out_fn = f'p_hair_{h}_{ang}.png'
                save_rgba(h_arr, os.path.join(OUT, out_fn))
                if ang == 'calm' and (g == 'female' or h == 'male_short'):
                    save_rgba(h_arr, os.path.join(OUT, f'p_hair_{h}.png'))

    update_parts_json()
    print('All portrait PNGs and parts.json rebuilt cleanly!')

if __name__ == '__main__':
    main()
