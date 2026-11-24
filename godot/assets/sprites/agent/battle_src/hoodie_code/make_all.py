"""Code-drawn Cyber Hoodie for all 26 bald frames. Positions come from the head centre of each frame
(same face detection as split_hair.py), plus per-frame overrides for odd poses.
Outputs hoodie_NN.png (bald body + hoodie, no hair) and contact_hoodie.png
"""
import os, sys, colorsys
from collections import Counter
from PIL import Image

H = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(H, '..', 'hairlayer')
BASE = os.path.join(H, '..', 'base')
N = 26
OUTLINE = (0, 0, 0, 255)
RAMP = [(78, 90, 128), (54, 62, 96), (38, 44, 72), (26, 30, 52), (16, 18, 34)]
CY_BRIGHT, CY_MID, CY_DARK = (95, 245, 255, 255), (25, 190, 185, 255), (12, 90, 110, 255)
# frame 00 geometry relative to head centre (81.7, 59.6)
HOOD = [(-10, 2), (-9, 2), (-8, 2), (-7, 2), (-6, 2),
        (-11, 3), (-10, 3), (-9, 3), (-8, 3), (-7, 3), (-6, 3), (-5, 3),
        (-12, 4), (-11, 4), (-10, 4), (-9, 4), (-8, 4), (-7, 4), (-6, 4), (-5, 4),
        (-12, 5), (-11, 5), (-10, 5), (-9, 5), (-8, 5), (-7, 5), (-6, 5), (-5, 5), (-4, 5),
        (-12, 6), (-11, 6), (-10, 6), (-9, 6), (-8, 6), (-7, 6), (-6, 6), (-5, 6), (-4, 6),
        (-11, 7), (-10, 7), (-9, 7), (-8, 7), (-7, 7), (-6, 7), (-5, 7), (-4, 7),
        (-10, 8), (-9, 8), (-8, 8), (-7, 8), (-6, 8), (-5, 8)]
# per-frame head-centre-relative torso boxes (dx0, dy0, dx1, dy1) and arm keep area start (dx, dy)
DEFAULT = {"box": (-13, 2, 3, 25), "arm": (-2, 17), "hood": True, "dx": 0, "dy": 0}
# frame 10 (dive): head detection lands on the legs, so keep the original jacket there
OVERRIDE = {10: {"hood": False, "trim": False, "box": (0, 0, -1, -1)}}

def lum(p):
    return (0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]) / 255.0

def is_skin(p):
    h, s, v = colorsys.rgb_to_hsv(p[0] / 255.0, p[1] / 255.0, p[2] / 255.0)
    return p[3] > 0 and 0.02 <= h <= 0.11 and 0.25 <= s <= 0.8 and v >= 0.55

def hoodie_colour(p):
    t = min(1.0, max(0.0, (lum(p) - 0.05) / 0.45))
    idx = (1.0 - t) * (len(RAMP) - 1)
    lo = int(idx); hi = min(lo + 1, len(RAMP) - 1); f = idx - lo
    return tuple(int(round(RAMP[lo][k] + (RAMP[hi][k] - RAMP[lo][k]) * f)) for k in range(3)) + (255,)

def head_centre(i):
    im = Image.open(os.path.join(BASE, '%02d.png' % i)).convert('RGBA')
    px = im.load(); w, h = im.size
    skin = [(x, y) for y in range(h) for x in range(w) if is_skin(px[x, y])]
    ty = min(y for _, y in skin)
    face = [(x, y) for x, y in skin if y <= ty + 16]
    return sum(x for x, _ in face) / len(face), sum(y for _, y in face) / len(face)

def make(i):
    cfg = dict(DEFAULT); cfg.update(OVERRIDE.get(i, {}))
    bald = Image.open(os.path.join(B, 'bald_%02d.png' % i)).convert('RGBA')
    px = bald.load(); w, h = bald.size
    cx, cy = head_centre(i)
    ox, oy = int(round(cx)) + cfg["dx"], int(round(cy)) + cfg["dy"]
    bx0, by0, bx1, by1 = cfg["box"]
    ax, ay = cfg["arm"]
    for y in range(oy + by0, oy + by1 + 1):
        for x in range(ox + bx0, ox + bx1 + 1):
            if not (0 <= x < w and 0 <= y < h):
                continue
            p = px[x, y]
            if p[3] == 0 or is_skin(p) or lum(p) < 0.04:
                continue
            if x >= ox + ax and y >= oy + ay:
                continue
            if p[2] - p[0] > 70 and lum(p) > 0.3:      # cyan/blue glow pixels (charge frames) stay as drawn
                continue
            px[x, y] = hoodie_colour(p)
    if cfg["hood"]:
        hood = {(ox + a, oy + b) for a, b in HOOD}
        for (x, y) in hood:
            if 0 <= x < w and 0 <= y < h:
                k = min(len(RAMP) - 1, 1 + (y - (oy + 2)) // 2 + (1 if x < ox - 8 else 0))
                px[x, y] = RAMP[k] + (255,)
        for (x, y) in hood:
            for dx, dy in ((-1, 0), (0, -1), (-1, -1), (1, -1)):
                q = (x + dx, y + dy)
                if q not in hood and 0 <= q[0] < w and 0 <= q[1] < h and px[q][3] == 0:
                    px[q] = OUTLINE
        for (x, y) in hood:
            if (x, y - 1) not in hood and 0 <= x < w and 0 <= y < h and y <= oy + 3:
                px[x, y] = CY_MID
    if cfg.get("trim", True) is False:
        return bald
    # hem, drawstring, pocket line
    hy = oy + by1 - 1
    for x in range(ox + bx0 + 2, ox - 2):
        if 0 <= x < w and 0 <= hy < h and px[x, hy][3] > 0 and not is_skin(px[x, hy]):
            px[x, hy] = CY_MID if x % 2 else CY_DARK
    for dy in (7, 8, 9, 10):
        x, y = ox - 3, oy + dy
        if 0 <= x < w and 0 <= y < h and px[x, y][3] > 0:
            px[x, y] = CY_BRIGHT if dy >= 9 else CY_MID
    py = oy + 20
    for x in range(ox - 9, ox - 3):
        if 0 <= x < w and 0 <= py < h and px[x, py][3] > 0 and not is_skin(px[x, py]):
            px[x, py] = CY_DARK
    return bald

def main():
    frames = [int(a) for a in sys.argv[1:]] or list(range(N))
    outs = {}
    for i in frames:
        o = make(i)
        o.save(os.path.join(H, 'hoodie_%02d.png' % i))
        outs[i] = o
    S = 3
    FW, FH = 149, 133
    cols = 7
    rows = (len(frames) + cols - 1) // cols
    sheet = Image.new('RGBA', (FW * S * cols, FH * S * rows), (18, 18, 28, 255))
    for n, i in enumerate(frames):
        f = outs[i].copy()
        f.alpha_composite(Image.open(os.path.join(B, 'hair_%02d.png' % i)).convert('RGBA'))
        sheet.alpha_composite(f.resize((FW * S, FH * S), Image.NEAREST), ((n % cols) * FW * S, (n // cols) * FH * S))
    sheet.convert('RGB').save(os.path.join(H, 'contact_hoodie.png'))

main()
