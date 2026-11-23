"""Prepare the PixelLab female portrait base (128x128), palette-snapped and centered,
plus masks for portrait face and portrait outfit inpainting."""
import sys
sys.path.insert(0, 'tools')
from pl_snap import *
import numpy as np
from PIL import Image

SRC = r'C:/Users/haika/.gemini/antigravity/brain/38174ddc-e0e7-48cf-ac9e-77398c9e155d/.system_generated/steps/3138/media_0.png'
raw = load(SRC)
# Center horizontally: raw bbox x=[21,101] -> center 61 -> shift +3 so center is 64 (x=[24,104])
DX = 3
shifted = np.zeros_like(raw)
shifted[:, DX:] = raw[:, :-DX]

# Snap cleanly to game palette: SKIN + OUTFIT + OUTLINE
snapped = snap(shifted, SKIN + OUTFIT + [OUTLINE])
save(snapped, 'art/creator/p_pl_body_f.png')
save(snapped, 'office/art/incoming/pl/p_body_f_base.png')

# Measure geometry by row
ys, xs = np.where(snapped[:, :, 3] > 0)
print(f'p_pl_body_f bbox: x=[{xs.min()},{xs.max()}], y=[{ys.min()},{ys.max()}]')
for y in (20, 30, 40, 50, 60, 70, 78, 84, 90, 100, 110, 120):
    row_xs = np.where(snapped[y, :, 3] > 0)[0]
    if len(row_xs):
        print(f'  y={y:3d}: x=[{row_xs.min():3d},{row_xs.max():3d}] w={row_xs.max()-row_xs.min()+1}')

# Find chin bottom (narrowest neck y)
widths = []
for y in range(65, 95):
    row_xs = np.where(snapped[y, :, 3] > 0)[0]
    widths.append((len(row_xs), y, row_xs.min() if len(row_xs) else 0, row_xs.max() if len(row_xs) else 0))
widths.sort()
print('Narrowest neck rows:', widths[:5])

# Build portrait face mask: inside the bald head dome (avoiding outer head outline)
# Head spans roughly y=16..80, center x=64, face interior roughly x=38..89, y=38..76
fmask = np.zeros((128, 128), np.uint8)
fmask[38:76, 40:88] = 255
# Clip face mask to interior skin pixels of the head so we never alter ears or head outline
lum = 0.3 * snapped[:, :, 0] + 0.59 * snapped[:, :, 1] + 0.11 * snapped[:, :, 2]
is_skin_int = (snapped[:, :, 3] > 0) & (lum > 100)
# Erode slightly by 2px so outline stays frozen
from scipy import ndimage as ndi
is_skin_int = ndi.binary_erosion(is_skin_int, iterations=2)
fmask = np.where(is_skin_int & (fmask > 0), 255, 0).astype(np.uint8)
Image.fromarray(np.stack([fmask]*3 + [np.full((128,128), 255, np.uint8)], 2)).save('office/art/incoming/pl/p_face_mask.png')

# Build portrait outfit mask: from neck base down to bottom (y=82..128, full width x=10..118)
omask = np.zeros((128, 128), np.uint8)
omask[82:128, 10:118] = 255
Image.fromarray(np.stack([omask]*3 + [np.full((128,128), 255, np.uint8)], 2)).save('office/art/incoming/pl/p_outfit_mask.png')

# Save visual diagnostic showing masks overlaid on snapped base
diag = Image.new('RGBA', (128*3, 128), (34, 30, 48, 255))
base_im = Image.fromarray(snapped)
diag.paste(base_im, (0, 0), base_im)
f_ov = snapped.copy()
f_ov[fmask > 0, 1] = np.minimum(255, f_ov[fmask > 0, 1].astype(int) + 60)
f_ov[fmask > 0, 3] = 255
diag.paste(Image.fromarray(f_ov), (128, 0), Image.fromarray(f_ov))
o_ov = snapped.copy()
o_ov[omask > 0, 2] = np.minimum(255, o_ov[omask > 0, 2].astype(int) + 80)
o_ov[omask > 0, 3] = 255
diag.paste(Image.fromarray(o_ov), (256, 0), Image.fromarray(o_ov))
diag.resize((128*6, 256), Image.NEAREST).save('office/art/incoming/pl/p_base_masks_diag.png')
print('Saved diagnostic p_base_masks_diag.png')
