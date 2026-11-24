"""Code-drawn Cyber Hoodie on the bald body frames (test on one frame first). No AI.
Usage: py make_hoodie.py 0        -> hoodie_00.png + hoodie_preview_00.png
"""
import os, sys, colorsys
from PIL import Image

H = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(H, '..', 'hairlayer')

OUTLINE = (0, 0, 0, 255)
RAMP = [(78, 90, 128), (54, 62, 96), (38, 44, 72), (26, 30, 52), (16, 18, 34)]   # light -> dark hoodie
CY_BRIGHT, CY_MID, CY_DARK = (95, 245, 255, 255), (25, 190, 185, 255), (12, 90, 110, 255)

def lum(p):
    return (0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]) / 255.0

def is_skin(p):
    h, s, v = colorsys.rgb_to_hsv(p[0] / 255.0, p[1] / 255.0, p[2] / 255.0)
    return p[3] > 0 and 0.02 <= h <= 0.11 and 0.25 <= s <= 0.8 and v >= 0.55

def hoodie_colour(p):
    l = lum(p)
    t = min(1.0, max(0.0, (l - 0.05) / 0.45))
    idx = (1.0 - t) * (len(RAMP) - 1)
    lo = int(idx); hi = min(lo + 1, len(RAMP) - 1); f = idx - lo
    return tuple(int(round(RAMP[lo][k] + (RAMP[hi][k] - RAMP[lo][k]) * f)) for k in range(3)) + (255,)

def make(i):
    bald = Image.open(os.path.join(B, 'bald_%02d.png' % i)).convert('RGBA')
    px = bald.load()
    w, h = bald.size
    # torso box (frame 00 coordinates; later frames need their own boxes)
    x0, x1, y0, y1 = 69, 85, 62, 84
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            p = px[x, y]
            if p[3] == 0 or is_skin(p) or lum(p) < 0.04:
                continue
            if x >= 80 and y >= 77:       # front arm / glove stays as drawn
                continue
            px[x, y] = hoodie_colour(p)
    # hood bunched behind the neck (covers the leftover white hair bits there)
    hood = [(72, 62), (73, 62), (74, 62), (75, 62), (76, 62),
            (71, 63), (72, 63), (73, 63), (74, 63), (75, 63), (76, 63), (77, 63),
            (70, 64), (71, 64), (72, 64), (73, 64), (74, 64), (75, 64), (76, 64), (77, 64),
            (70, 65), (71, 65), (72, 65), (73, 65), (74, 65), (75, 65), (76, 65), (77, 65), (78, 65),
            (70, 66), (71, 66), (72, 66), (73, 66), (74, 66), (75, 66), (76, 66), (77, 66), (78, 66),
            (71, 67), (72, 67), (73, 67), (74, 67), (75, 67), (76, 67), (77, 67), (78, 67),
            (72, 68), (73, 68), (74, 68), (75, 68), (76, 68), (77, 68)]
    shade = {0: 1, 1: 1, 2: 2, 3: 2}
    for (x, y) in hood:
        k = min(len(RAMP) - 1, 1 + (y - 62) // 2 + (1 if x < 73 else 0))
        px[x, y] = RAMP[k] + (255,)
    for (x, y) in hood:                    # hood outline on the free sides + cyan trim on top edge
        for dx, dy in ((-1, 0), (0, -1), (-1, -1), (1, -1)):
            q = (x + dx, y + dy)
            if q not in hood and 0 <= q[0] < w and 0 <= q[1] < h and px[q][3] == 0:
                px[q] = OUTLINE
    for (x, y) in hood:
        if (x, y - 1) not in hood and (x, y) in hood and y <= 63:
            px[x, y] = CY_MID
    # hem: cyan trim along the bottom of the hoodie, drawstrings, pocket line
    for x in range(71, 80):
        if px[x, 84][3] > 0 and not is_skin(px[x, 84]):
            px[x, 84] = CY_MID if x % 2 else CY_DARK
    for y in (66, 67, 68, 69):
        if px[79, y][3] > 0:
            px[79, y] = CY_BRIGHT if y in (68, 69) else CY_MID
    for x in range(73, 79):
        if px[x, 80][3] > 0 and not is_skin(px[x, 80]):
            px[x, 80] = CY_DARK
    return bald

if __name__ == '__main__':
    i = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    out = make(i)
    out.save(os.path.join(H, 'hoodie_%02d.png' % i))
    hair = Image.open(os.path.join(B, 'hair_%02d.png' % i)).convert('RGBA')
    full = out.copy(); full.alpha_composite(hair)
    box = (50, 40, 100, 124); S = 10
    sheet = Image.new('RGBA', ((box[2] - box[0]) * S * 2, (box[3] - box[1]) * S), (24, 24, 36, 255))
    for c, im in enumerate((out, full)):
        sheet.alpha_composite(im.crop(box).resize(((box[2] - box[0]) * S, (box[3] - box[1]) * S), Image.NEAREST), (c * (box[2] - box[0]) * S, 0))
    sheet.convert('RGB').save(os.path.join(H, 'hoodie_preview_%02d.png' % i))
