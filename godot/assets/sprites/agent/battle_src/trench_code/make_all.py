"""Code-drawn Net Trench coat for all 26 bald frames: grey-teal long coat, standing collar, hem that
falls over the upper thighs, cyan net trim down the front. Outputs trench_NN.png and contact_trench.png
"""
import os, sys, colorsys
from PIL import Image

H = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(H, '..', 'hairlayer')
BASE = os.path.join(H, '..', 'base')
N = 26
OUTLINE = (0, 0, 0, 255)
RAMP = [(128, 146, 156), (92, 110, 122), (64, 78, 92), (42, 52, 66), (26, 32, 44)]
CY_BRIGHT, CY_MID, CY_DARK = (95, 245, 255, 255), (25, 190, 185, 255), (12, 90, 110, 255)
# collar: standing, behind and beside the neck (offsets from head centre)
COLLAR = [(-8, 9), (-7, 9), (-6, 9), (-5, 9), (-4, 9),
          (-9, 10), (-8, 10), (-7, 10), (-6, 10), (-5, 10), (-4, 10),
          (-9, 11), (-8, 11), (-7, 11), (-6, 11), (-5, 11)]
DEFAULT = {"box": (-13, 2, 3, 25), "arm": (-2, 17), "collar": True, "trim": True, "tail": True}
OVERRIDE = {10: {"collar": False, "trim": False, "tail": False, "box": (0, 0, -1, -1)}}
TAIL_Y0, TAIL_Y1 = 26, 36      # coat tail rows below the head centre
TAIL_X0, TAIL_X1 = -13, -2      # back part only, so the front leg stays visible

def lum(p):
    return (0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]) / 255.0

def is_skin(p):
    h, s, v = colorsys.rgb_to_hsv(p[0] / 255.0, p[1] / 255.0, p[2] / 255.0)
    return p[3] > 0 and 0.02 <= h <= 0.11 and 0.25 <= s <= 0.8 and v >= 0.55

def coat_colour(p):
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
    ox, oy = int(round(cx)), int(round(cy))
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
            if p[2] - p[0] > 70 and lum(p) > 0.3:      # glow pixels (charge frames) stay as drawn
                continue
            px[x, y] = coat_colour(p)
    if cfg["tail"]:
        # long hem: paint over the back leg area (existing opaque pixels only, boots/feet left alone)
        for y in range(oy + TAIL_Y0, oy + TAIL_Y1 + 1):
            k = min(len(RAMP) - 1, 1 + (y - (oy + TAIL_Y0)) // 4)
            for x in range(ox + TAIL_X0, ox + TAIL_X1 + 1):
                if 0 <= x < w and 0 <= y < h and px[x, y][3] > 0 and lum(px[x, y]) > 0.04:
                    if p_is_glow(px[x, y]):
                        continue
                    px[x, y] = RAMP[k] + (255,)
        hy = oy + TAIL_Y1
        for x in range(ox + TAIL_X0, ox + TAIL_X1 + 1):
            if 0 <= x < w and 0 <= hy < h and px[x, hy][3] > 0 and px[x, hy][:3] in [r for r in RAMP]:
                px[x, hy] = CY_MID if x % 2 else CY_DARK
    if cfg["collar"]:
        col = {(ox + a, oy + b) for a, b in COLLAR}
        for (x, y) in col:
            if 0 <= x < w and 0 <= y < h and not is_skin(px[x, y]):
                px[x, y] = RAMP[1 if y == oy + 9 else 2] + (255,)
        for (x, y) in col:
            for dx, dy in ((-1, 0), (0, -1), (-1, -1)):
                q = (x + dx, y + dy)
                if q not in col and 0 <= q[0] < w and 0 <= q[1] < h and px[q][3] == 0:
                    px[q] = OUTLINE
        for (x, y) in col:
            if (x, y - 1) not in col and 0 <= x < w and 0 <= y < h and px[x, y][3] > 0 and not is_skin(px[x, y]):
                px[x, y] = CY_MID
    if not cfg["trim"]:
        return bald
    # net trim: front seam and belt line
    for dy in range(8, 26):
        x, y = ox - 3, oy + dy
        if 0 <= x < w and 0 <= y < h and px[x, y][3] > 0 and not is_skin(px[x, y]):
            px[x, y] = CY_BRIGHT if dy % 4 == 0 else CY_MID
    py = oy + 17
    for x in range(ox - 12, ox - 3):
        if 0 <= x < w and 0 <= py < h and px[x, py][3] > 0 and not is_skin(px[x, py]):
            px[x, py] = CY_DARK
    return bald

def p_is_glow(p):
    return p[2] - p[0] > 70 and lum(p) > 0.3

def main():
    frames = [int(a) for a in sys.argv[1:]] or list(range(N))
    outs = {}
    for i in frames:
        o = make(i)
        o.save(os.path.join(H, 'trench_%02d.png' % i))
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
    sheet.convert('RGB').save(os.path.join(H, 'contact_trench.png'))

main()
