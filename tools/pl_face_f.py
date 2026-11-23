import sys, json
sys.path.insert(0, 'tools')
from pl_snap import *
import numpy as np
from PIL import Image
from collections import Counter

EYE = '#32a079'
headIn = load('office/art/incoming/pl/body_f_head_crop.png').astype(int)
cand = load('office/art/incoming/pl/face_cand_0.png').astype(int)
H, W = headIn.shape[:2]
changed = (np.abs(headIn - cand).sum(2) > 0)
skin = np.array([rgb(h) for h in SKIN], float)
def skindist(p): return np.sqrt(((skin - p[:3]) ** 2).sum(1)).min()
def isgreen(p): return p[1] > p[0] + 15 and p[1] > p[2] + 5
face = np.zeros((H, W), bool)
for y, x in zip(*np.where(changed)):
    p = cand[y, x]
    if p[3] > 0 and (isgreen(p) or skindist(p) > 26): face[y, x] = True
print('face px', face.sum())
greens = Counter(tuple(cand[y, x, :3]) for y, x in zip(*np.where(face)) if isgreen(cand[y, x]))
main = min(greens, key=lambda c: abs((0.3*c[0]+0.59*c[1]+0.11*c[2])-80))
print('greens', greens.most_common(4))
pal = np.array([rgb(h) for h in SKIN + OUTFIT + [OUTLINE]], float)
def snapc(p):
    d = ((pal - p[:3]) ** 2).sum(1); c = pal[d.argmin()].astype(np.uint8); return [c[0], c[1], c[2], 255]
def fn(p):
    if isgreen(p):
        if tuple(p[:3]) == main:
            c = rgb(EYE); return [c[0], c[1], c[2], 255]
        return [p[0], p[1], p[2], 255]
    if min(p[0], p[1], p[2]) > 200: return [255, 255, 255, 255]          # eye highlight stays white
    if p[0] > p[2] + 20 and lum(p) < 150 and p[0] > 80 and lum(p) > 50:   # brown brow -> dark hair-ish tone
        c = rgb('#201c39'); return [c[0], c[1], c[2], 255]
    return snapc(p)
lum = lambda p: 0.3 * p[0] + 0.59 * p[1] + 0.11 * p[2]
a = np.zeros((128, 128, 4), np.uint8)
for y, x in zip(*np.where(face)): a[y + 4, x + 26] = fn(cand[y, x])
# mouth (PixelLab left it blank): 3px lip + 1px lower lip in the skin ramp so it recolours with skin tone
for (x, y, col) in [(63, 42, '#a04e51'), (64, 42, '#a04e51'), (65, 42, '#a04e51'), (64, 43, '#d88b7c')]:
    c = rgb(col); a[y, x] = [c[0], c[1], c[2], 255]
Image.fromarray(a).save('art/creator/pl_face_f_calm.png')

# head with face (64x64) as input for hair inpaint, and hair mask (white = draw hair)
Image.fromarray(cand.astype(np.uint8)).save('office/art/incoming/pl/body_f_face_crop.png')
mask = np.zeros((H, W), np.uint8)
mask[4:28, 6:58] = 255            # crown + bangs row above the eyes
mask[28:43, 6:23] = 255           # left side of head (not the face)
mask[28:43, 44:58] = 255          # right side
Image.fromarray(np.stack([mask] * 3 + [np.full((H, W), 255, np.uint8)], 2)).save('office/art/incoming/pl/hair_mask.png')

# eye boxes
gm = np.zeros((H, W), bool)
for y, x in zip(*np.where(face)):
    if isgreen(cand[y, x]): gm[y, x] = True
xs_all = np.where(gm.any(0))[0]; mid = (xs_all.min() + xs_all.max()) / 2
eyes = []
for sel in (xs_all <= mid, xs_all > mid):
    cols = xs_all[sel]; sub = gm[:, cols.min():cols.max() + 1]; ys = np.where(sub.any(1))[0]
    eyes.append([int(cols.min() + 26 - 1), int(ys.min() + 4 - 1), int(cols.max() - cols.min() + 3), int(ys.max() - ys.min() + 3)])
print('eyes', eyes)
json.dump({'eyes': eyes, 'lashRow': eyes[0][1] + 1}, open('office/art/incoming/pl/face_f_meta.json', 'w'))
