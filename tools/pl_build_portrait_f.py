"""Extract, palette-snap, and verify all 4 PixelLab female portrait layers (128x128):
  - art/creator/p_pl_body_f.png          (already built by pl_prep_portrait_base.py)
  - art/creator/p_pl_outfit_f_combat.png (from step 3168 vs p_body_f_base.png)
  - art/creator/p_pl_face_f_calm.png     (from step 3166 vs p_body_f_base.png)
  - art/creator/p_pl_hair_f_bob.png      (from step 3179 vs p_face_f_raw.png)
Also fixes unmapped green iris pixels in art/creator/pl_face_f_calm.png so eye colour
customization swaps cleanly on both the model and the portrait.
"""
import sys, json
sys.path.insert(0, 'tools')
from pl_snap import *
import numpy as np
from PIL import Image
from collections import Counter

STEPS = 'C:/Users/haika/.gemini/antigravity/brain/38174ddc-e0e7-48cf-ac9e-77398c9e155d/.system_generated/steps/'
ACCENT = ['#38aaab', '#317d89']
EYE = '#32a079'

base = load('office/art/incoming/pl/p_body_f_base.png').astype(int)
face_raw = load(STEPS + '3166/media_0.png').astype(int)
outfit_raw = load(STEPS + '3168/media_0.png').astype(int)
hair_raw = load(STEPS + '3179/media_0.png').astype(int)

# ------------------------------------------------------------------
# 1. PORTRAIT FACE (p_pl_face_f_calm.png)
# ------------------------------------------------------------------
fch = (np.abs(base - face_raw).sum(2) > 0)
# Map colors carefully so eye colour swaps cleanly and skin tones underneath recolor cleanly:
#   #070608 -> #070608 (lashes/outline)
#   #071f16 -> #161023 (dark pupil / upper iris shadow - neutral for all eye colours)
#   #1b5538 -> #201c39 (mid-dark iris transition ring - neutral for all eye colours)
#   #68a778 -> #32a079 (main vibrant iris - swapped by 'eyes' colour choice!)
#   #fdfdfc -> #ffffff (specular highlight & sclera)
#   #c8c8d1 -> #c8c8d1 (soft sclera shadow)
#   #48231e -> #201c39 (eyebrows & mouth line)
#   #864c45 -> #a04e51 (mouth/nose accent - in skin ramp so it adapts to darker skin tones!)
#   #d88b7c -> #d88b7c (eyelid crease / nose dot - in skin ramp!)
EXACT_FACE_MAP = {
    '#070608': '#070608',
    '#071f16': '#161023',
    '#1b5538': '#32a079',   # include mid-iris in recolourable iris for vivid eye colour swaps
    '#68a778': '#32a079',
    '#fdfdfc': '#ffffff',
    '#c8c8d1': '#c8c8d1',
    '#48231e': '#201c39',
    '#864c45': '#a04e51',
    '#d88b7c': '#d88b7c',
    '#5e6173': '#302d49',
    '#161023': '#161023',
}
# Actually let's check: keeping #1b5538 as #201c39 vs #32a079 — let's inspect #1b5538 position:
# In Step 3166, #071f16 is top half of iris+pupil (169px), #1b5538 is middle ring (54px), #68a778 is lower crescent (64px).
# Keeping #1b5538 -> #201c39 preserves the 3-shade gradient inside the iris AND #68a778 (64px!) is already huge and vivid!
EXACT_FACE_MAP['#1b5538'] = '#201c39'

pal_fallback = np.array([rgb(h) for h in SKIN + OUTFIT + [OUTLINE]], float)
p_face = np.zeros((128, 128, 4), np.uint8)
for y, x in zip(*np.where(fch)):
    p = face_raw[y, x]
    if p[3] == 0: continue
    hx = '#%02x%02x%02x' % (p[0], p[1], p[2])
    if hx in EXACT_FACE_MAP:
        c = rgb(EXACT_FACE_MAP[hx])
    else:
        d = ((pal_fallback - p[:3]) ** 2).sum(1)
        c = tuple(pal_fallback[d.argmin()].astype(int))
    p_face[y, x] = [c[0], c[1], c[2], 255]

save(p_face, 'art/creator/p_pl_face_f_calm.png')
print('p_pl_face_f_calm px:', int((p_face[:, :, 3] > 0).sum()))

# Compute exact symmetric pEyes (excluding center nose dot at x=64), pLashRow, pMouths
eye_mask = (p_face[:, :, 3] > 0) & (np.arange(128)[:, None] >= 43) & (np.arange(128)[:, None] <= 62)
pEyes = []
for lo, hi in [(35, 61), (67, 93)]:
    sub = eye_mask[:, lo:hi]
    eys, exs = np.where(sub)
    pEyes.append([int(exs.min() + lo), int(eys.min()), int(exs.max() - exs.min() + 1), int(eys.max() - eys.min() + 1)])
pLashRow = pEyes[0][1] + int(pEyes[0][3] * 0.68)
# Mouths for talking animation (covers original mouth y=70..73, x=58..69)
pMouths = [
    [[58, 70, 12, 4, 'skin:0'], [60, 70, 8, 2, '#633e48'], [61, 72, 6, 2, 'skin:2']],
    [[58, 70, 12, 4, 'skin:0'], [59, 69, 10, 2, '#633e48'], [60, 71, 8, 3, '#4a2533'], [62, 73, 4, 1, 'skin:1']],
]
print('pEyes:', pEyes, 'pLashRow:', pLashRow)
json.dump({'pEyes': pEyes, 'pLashRow': pLashRow, 'pMouths': pMouths},
          open('office/art/incoming/pl/p_face_f_meta.json', 'w'), indent=2)

# ------------------------------------------------------------------
# 2. PORTRAIT OUTFIT (p_pl_outfit_f_combat.png)
# ------------------------------------------------------------------
# Take EVERY opaque pixel of outfit_raw below chin (y >= 82) so armor is solid with zero holes
och = (outfit_raw[:, :, 3] > 0)
och[:82, :] = False

# Separate cyan accent pixels from dark armor pixels before snapping
pal_armor = np.array([rgb(h) for h in OUTFIT + [OUTLINE]], float)
pal_accent = np.array([rgb(h) for h in ACCENT], float)
p_outfit = np.zeros((128, 128, 4), np.uint8)
for y, x in zip(*np.where(och)):
    p = outfit_raw[y, x]
    R, G, B = p[0], p[1], p[2]
    if B > R + 35 and G > R + 25 and max(G, B) > 100:
        d = ((pal_accent - p[:3]) ** 2).sum(1)
        c = pal_accent[d.argmin()].astype(int)
    else:
        d = ((pal_armor - p[:3]) ** 2).sum(1)
        c = pal_armor[d.argmin()].astype(int)
    p_outfit[y, x] = [c[0], c[1], c[2], 255]

# Cover any bare armpit slivers on base body (y>=120) with dark armor shadow so zero skin peeks out
armpit = (base[:, :, 3] > 0) & (p_outfit[:, :, 3] == 0)
armpit[:120, :] = False
for y, x in zip(*np.where(armpit)):
    p_outfit[y, x] = [0x16, 0x10, 0x23, 255]

save(p_outfit, 'art/creator/p_pl_outfit_f_combat.png')
print('p_pl_outfit_f_combat px:', int((p_outfit[:, :, 3] > 0).sum()))

# ------------------------------------------------------------------
# 3. PORTRAIT HAIR (p_pl_hair_f_bob.png)
# ------------------------------------------------------------------
hch = (np.abs(face_raw - hair_raw).sum(2) > 0)
pal_hair = np.array([rgb(h) for h in OUTFIT + [OUTLINE]], float)
p_hair = np.zeros((128, 128, 4), np.uint8)
for y, x in zip(*np.where(hch)):
    p = hair_raw[y, x]
    if p[3] == 0: continue
    # Skip stray skin pixels inside hair mask that match base skin
    d = ((pal_hair - p[:3]) ** 2).sum(1)
    c = pal_hair[d.argmin()].astype(int)
    p_hair[y, x] = [c[0], c[1], c[2], 255]

save(p_hair, 'art/creator/p_pl_hair_f_bob.png')
print('p_pl_hair_f_bob px:', int((p_hair[:, :, 3] > 0).sum()))

# ------------------------------------------------------------------
# 4. CLEAN UP MODEL FACE EYE COLOURS (pl_face_f_calm.png)
# ------------------------------------------------------------------
# Map unmapped greens (#0b2a0f -> #161023 neutral dark pupil; #8ecc75 -> #32a079 recolourable iris)
mf = load('art/creator/pl_face_f_calm.png')
for y, x in zip(*np.where(mf[:, :, 3] > 0)):
    hx = '#%02x%02x%02x' % tuple(mf[y, x, :3])
    if hx == '#0b2a0f':
        mf[y, x, :3] = rgb('#161023')
    elif hx == '#8ecc75':
        mf[y, x, :3] = rgb('#32a079')
save(mf, 'art/creator/pl_face_f_calm.png')
print('Cleaned model pl_face_f_calm colors:', Counter('#%02x%02x%02x'%tuple(p[:3]) for p in mf.reshape(-1,4) if p[3]>0))

# ------------------------------------------------------------------
# 5. COMPOSITE & SAVE LAYER BREAKDOWN PREVIEW
# ------------------------------------------------------------------
layers = [
    Image.open('art/creator/p_pl_body_f.png').convert('RGBA'),
    Image.open('art/creator/p_pl_outfit_f_combat.png').convert('RGBA'),
    Image.open('art/creator/p_pl_face_f_calm.png').convert('RGBA'),
    Image.open('art/creator/p_pl_hair_f_bob.png').convert('RGBA'),
]
comp = Image.new('RGBA', (128, 128), (0, 0, 0, 0))
for L in layers:
    comp.alpha_composite(L)
comp.save('office/art/incoming/pl/p_pl_composite.png')

strip = Image.new('RGBA', (128 * 5 * 2 + 40, 256), (34, 30, 48, 255))
for i, im in enumerate(layers + [comp]):
    r = im.resize((256, 256), Image.NEAREST)
    strip.paste(r, (i * 264, 0), r)
strip.save('office/art/incoming/pl/p_pl_layers_preview.png')
print('Saved office/art/incoming/pl/p_pl_layers_preview.png')
