"""Ponytail hair layer cut down from the long hair layer (code, no AI).
Keeps the head cap, then thins and shortens the part that hangs behind the head into a tail, with a cyan tie.
Outputs ponytail_NN.png, contact_ponytail.png, and rimmed game strips for both outfits.
"""
import os, sys, colorsys
from PIL import Image

H = os.path.dirname(os.path.abspath(__file__))
HL = os.path.join(H, '..', 'hairlayer')
BASE = os.path.join(H, '..', 'base')
OUT = os.path.join(H, '..', '..', 'battle')
FW, FH, N = 149, 133, 26
TIE = (25, 190, 185, 255)
RIM = (215, 242, 255, 255)

def is_skin(p):
    h, s, v = colorsys.rgb_to_hsv(p[0] / 255.0, p[1] / 255.0, p[2] / 255.0)
    return p[3] > 0 and 0.02 <= h <= 0.11 and 0.25 <= s <= 0.8 and v >= 0.55

def head_centre(i):
    im = Image.open(os.path.join(BASE, '%02d.png' % i)).convert('RGBA')
    px = im.load(); w, h = im.size
    skin = [(x, y) for y in range(h) for x in range(w) if is_skin(px[x, y])]
    ty = min(y for _, y in skin)
    face = [(x, y) for x, y in skin if y <= ty + 16]
    return sum(x for x, _ in face) / len(face), sum(y for _, y in face) / len(face)

def is_cap(x, y, cx, cy):
    return (y <= cy + 1 and x >= cx - 8) or (y <= cy - 1 and x >= cx - 10)

_TEMPLATE = {}

def tail_template():
    """Ponytail drawn in the original hurt frame 25, as offsets from the head centre."""
    if not _TEMPLATE:
        im = Image.open(os.path.join(HL, 'hair_25.png')).convert('RGBA')
        px = im.load(); w, h = im.size
        cx, cy = head_centre(25)
        for y in range(h):
            for x in range(w):
                if px[x, y][3] > 0 and not is_cap(x, y, cx, cy) and x < cx - 3:
                    _TEMPLATE[(x - int(round(cx)), y - int(round(cy)))] = px[x, y]
    return _TEMPLATE

def make(i):
    if i == 10:        # dive: head detection is unreliable, use the trimmed long hair
        return make_trimmed(i)
    if i == 22:        # sword mid-swing: head is bent and turned, keep the long hair as drawn so it matches the head
        return Image.open(os.path.join(HL, 'hair_22.png')).convert('RGBA')
    # The hurt frames (24, 25) already have a real ponytail. Use frame 25's hair as a rigid sprite and
    # move it to each frame's head position.
    src = Image.open(os.path.join(HL, 'hair_25.png')).convert('RGBA')
    w, h = src.size
    cx, cy = head_centre(i)
    c25x, c25y = head_centre(25)
    sx, sy = int(round(cx - c25x)), int(round(cy - c25y))
    out = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    out.paste(src, (sx, sy))
    # keep the fringe off the face: drop hair pixels that lie on the face skin of this frame (below the brow)
    bald = Image.open(os.path.join(HL, 'bald_%02d.png' % i)).convert('RGBA')
    bp, op = bald.load(), out.load()
    for y in range(h):
        for x in range(w):
            if op[x, y][3] > 0 and y >= int(round(cy)) - 2 and bp[x, y][3] > 0 and is_skin(bp[x, y]) and x >= int(cx) - 1:
                op[x, y] = (0, 0, 0, 0)
    return out

def make_trimmed(i, tail_len=15, half_w=3):
    hair = Image.open(os.path.join(HL, 'hair_%02d.png' % i)).convert('RGBA')
    px = hair.load(); w, h = hair.size
    cx, cy = head_centre(i)
    out = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    op = out.load()
    pts = [(x, y) for y in range(h) for x in range(w) if px[x, y][3] > 0]
    cap_back = cx - 8
    tail_top = int(round(cy)) + 1
    keep = set()
    for (x, y) in pts:
        if y <= tail_top and x >= cap_back:
            keep.add((x, y))
    rows = {}
    for (x, y) in pts:
        if (x, y) not in keep and x < cx - 2 and y > cy - 6:
            rows.setdefault(y, []).append(x)
    tie_y = None
    for y in sorted(rows):
        if y > tail_top + tail_len:
            break
        xs = sorted(rows[y])
        c = sum(xs) / len(xs)
        taper = max(1, half_w - (y - tail_top) // 6)
        for x in xs:
            if abs(x - c) <= taper + 1:
                keep.add((x, y))
        if tie_y is None and y >= int(cy) - 3:
            tie_y = y
    for (x, y) in keep:
        op[x, y] = px[x, y]
    if tie_y is not None:
        for x in range(int(cx) - 14, int(cx) - 6):
            if 0 <= x < w and op[x, tie_y][3] > 0 and op[x, tie_y][:3] != (0, 0, 0):
                op[x, tie_y] = TIE
                break
    return out

def add_rim(img, blockers=None):
    w, h = img.size
    px = img.load(); o = img.copy(); op = o.load()
    bp = blockers.load() if blockers is not None else None
    for y in range(h):
        for x in range(w):
            if px[x, y][3] > 0 or (bp is not None and bp[x, y][3] > 0):
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w and 0 <= yy < h and xx // FW == x // FW and px[xx, yy][3] > 0:
                    op[x, y] = RIM
                    break
    return o

def main():
    strip = Image.new('RGBA', (FW * N, FH), (0, 0, 0, 0))
    for i in range(N):
        f = make(i)
        f.save(os.path.join(H, 'ponytail_%02d.png' % i))
        strip.paste(f, (i * FW, 0))
    for outfit in ('f_combat', 'f_hoodie', 'f_coat'):
        bald = Image.open(os.path.join(OUT, 'base_%s_bald.png' % outfit)).convert('RGBA')
        add_rim(strip, blockers=bald).save(os.path.join(OUT, 'hair_ponytail_%s.png' % outfit))
        print('wrote hair_ponytail_%s.png' % outfit)
    S = 3; cols = 7
    bald = Image.open(os.path.join(OUT, 'base_f_combat_bald.png')).convert('RGBA')
    hair = Image.open(os.path.join(OUT, 'hair_ponytail_f_combat.png')).convert('RGBA')
    rows = (N + cols - 1) // cols
    sheet = Image.new('RGBA', (FW * S * cols, FH * S * rows), (18, 18, 28, 255))
    for i in range(N):
        f = bald.crop((i * FW, 0, (i + 1) * FW, FH)); f.alpha_composite(hair.crop((i * FW, 0, (i + 1) * FW, FH)))
        sheet.alpha_composite(f.resize((FW * S, FH * S), Image.NEAREST), ((i % cols) * FW * S, (i // cols) * FH * S))
    sheet.convert('RGB').save(os.path.join(H, 'contact_ponytail.png'))

main()
