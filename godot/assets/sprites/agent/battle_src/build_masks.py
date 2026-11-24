"""Colour masks for the code-drawn outfits, so outfitColor can recolour them in game.
For each outfit strip, every pixel that the outfit script changed (compared with the bald body) becomes a mask pixel:
  alpha 255, R = position on the outfit ramp (0 light .. 255 dark), B = kind
  B 0 outfit ramp, B 100 accent bright, B 200 accent mid, B 255 accent dark. Black outline pixels are left out.
Outputs battle/mask_f_hoodie.png and battle/mask_f_coat.png (same 26 x 149 strip layout, no rim).
"""
import os
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(H, 'hairlayer')
OUT = os.path.join(H, '..', 'battle')
FW, FH, N = 149, 133, 26
CY_BRIGHT, CY_MID, CY_DARK = (95, 245, 255), (25, 190, 185), (12, 90, 110)
SETS = {
    'f_hoodie': (os.path.join(H, 'hoodie_code'), 'hoodie_%02d.png', [(78, 90, 128), (54, 62, 96), (38, 44, 72), (26, 30, 52), (16, 18, 34)]),
    'f_coat': (os.path.join(H, 'trench_code'), 'trench_%02d.png', [(128, 146, 156), (92, 110, 122), (64, 78, 92), (42, 52, 66), (26, 32, 44)]),
}

def lum(p):
    return (0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]) / 255.0

for outfit, (folder, pat, ramp) in SETS.items():
    lo, hi = lum(ramp[-1]), lum(ramp[0])
    mask = Image.new('RGBA', (FW * N, FH), (0, 0, 0, 0))
    mp = mask.load()
    count = 0
    for i in range(N):
        a = Image.open(os.path.join(B, 'bald_%02d.png' % i)).convert('RGBA').load()
        b = Image.open(os.path.join(folder, pat % i)).convert('RGBA').load()
        for y in range(FH):
            for x in range(FW):
                p, q = b[x, y], a[x, y]
                if p[3] == 0 or p == q:
                    continue
                c = p[:3]
                if c == (0, 0, 0):
                    continue
                if c == CY_BRIGHT: kind = 100
                elif c == CY_MID: kind = 200
                elif c == CY_DARK: kind = 255
                else: kind = 0
                t = 0
                if kind == 0:
                    pos = (lum(c) - lo) / (hi - lo) if hi > lo else 0.5
                    t = int(round((1.0 - max(0.0, min(1.0, pos))) * 255))
                mp[i * FW + x, y] = (t, 0, kind, 255)
                count += 1
    mask.save(os.path.join(OUT, 'mask_%s.png' % outfit))
    print('mask_%s.png' % outfit, count, 'pixels')
