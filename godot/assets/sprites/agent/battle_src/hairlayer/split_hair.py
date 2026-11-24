"""Split finished base frames (battle_src/base/NN.png) into a HAIR layer and a BALD body. No AI.
v2: white hair highlights only count when near mid-silver hair (so white FX glow is not taken),
face-detail pixels (eyes) are kept, scalp is filled only where hair was, stray specks are cleaned.
Outputs: hair_NN.png, bald_NN.png, preview.png
"""
import os, sys, colorsys
from collections import Counter
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.join(HERE, '..', 'base')
N = 26
WHITE = (237, 244, 241)
N8 = [(dx, dy) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dx or dy]

def hsv(p):
    return colorsys.rgb_to_hsv(p[0] / 255.0, p[1] / 255.0, p[2] / 255.0)

def is_skin(p):
    h, s, v = hsv(p)
    return p[3] > 0 and 0.02 <= h <= 0.11 and 0.25 <= s <= 0.75 and v >= 0.6

def silver_kind(p):
    """'mid' = silver shades, 'white' = highlight/FX white, None otherwise"""
    if p[3] == 0:
        return None
    if p[:3] == WHITE:
        return 'white'
    h, s, v = hsv(p)
    if v > 0.93 and s < 0.12:
        return 'white'
    if s < 0.28 and v > 0.5:
        return 'mid'
    return None

def process(i):
    im = Image.open(os.path.join(BASE, '%02d.png' % i)).convert('RGBA')
    w, h = im.size
    px = im.load()
    skin = [(x, y) for y in range(h) for x in range(w) if is_skin(px[x, y])]
    top_y = min(y for _, y in skin)
    face = [(x, y) for x, y in skin if y <= top_y + 16]
    cx = sum(x for x, _ in face) / len(face)
    cy = sum(y for _, y in face) / len(face)
    x0, x1 = int(cx - 30), int(cx + 30)
    y0, y1 = int(cy - 16), int(cy + 30)
    inwin = lambda x, y: x0 <= x < x1 and y0 <= y < y1 and 0 <= x < w and 0 <= y < h
    mid, white = set(), set()
    for y in range(max(0, y0), min(h, y1)):
        for x in range(max(0, x0), min(w, x1)):
            k = silver_kind(px[x, y])
            if k == 'mid':
                mid.add((x, y))
            elif k == 'white':
                white.add((x, y))
    # white counts as hair only within 2 px of mid-silver hair
    def enclosed(q):
        # white is hair highlight only if mid-silver hair lies on >=3 of 4 sides within 5 px
        c = 0
        for ddx, ddy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            for k in range(1, 6):
                if (q[0] + ddx * k, q[1] + ddy * k) in mid:
                    c += 1
                    break
        return c >= 3
    def white_mass(q):
        # inside a big flat white blob (FX glow), not a thin hair highlight
        n = sum(1 for dx in range(-2, 3) for dy in range(-2, 3) if (q[0] + dx, q[1] + dy) in white)
        return n >= 18
    mask = set(mid) | {q for q in white if enclosed(q) and not white_mass(q)}
    # keep only the connected component(s) that touch the face area (8-neighbour, gap 1)
    seeds = [q for q in mask if abs(q[0] - cx) < 10 and abs(q[1] - cy) < 14]
    keep, stack = set(), list(seeds)
    while stack:
        q = stack.pop()
        if q in keep:
            continue
        keep.add(q)
        for dx in range(-2, 3):
            for dy in range(-2, 3):
                r = (q[0] + dx, q[1] + dy)
                if r in mask and r not in keep:
                    stack.append(r)
    mask = keep
    # dark outline pixels belonging to hair: >=3 silver in 5x5, <=1 skin in 3x3
    extra = set()
    for y in range(max(0, y0), min(h, y1)):
        for x in range(max(0, x0), min(w, x1)):
            p = px[x, y]
            if p[3] == 0 or (x, y) in mask or hsv(p)[2] >= 0.4 or is_skin(p):
                continue
            ns = sum(1 for dy in range(-2, 3) for dx in range(-2, 3) if (x + dx, y + dy) in mask)
            nk = sum(1 for dx, dy in N8 if inwin(x + dx, y + dy) and is_skin(px[x + dx, y + dy]))
            if ns >= 7 and nk <= 1:
                extra.add((x, y))
    mask |= extra
    hair = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    bald = im.copy()
    hp, bp = hair.load(), bald.load()
    for (x, y) in mask:
        hp[x, y] = px[x, y]
        bp[x, y] = (0, 0, 0, 0)
    # scalp fill only where hair was and inside head ellipse
    sc = Counter(px[x, y] for x, y in face).most_common(1)[0][0]
    ex, ey, rx, ry = cx - 1.0, cy - 2.0, 7.5, 9.0
    for (x, y) in mask:
        if ((x - ex) / rx) ** 2 + ((y - ey) / ry) ** 2 <= 1.0:
            bp[x, y] = sc
    # clean specks: opaque pixels in window with <=1 opaque neighbour in bald -> move into hair layer
    for y in range(max(0, y0), min(h, y1)):
        for x in range(max(0, x0), min(w, x1)):
            if bp[x, y][3] == 0:
                continue
            n = sum(1 for dx, dy in N8 if 0 <= x + dx < w and 0 <= y + dy < h and bp[x + dx, y + dy][3] > 0)
            if n <= 2 and not is_skin(bp[x, y]):
                hp[x, y] = bp[x, y]
                bp[x, y] = (0, 0, 0, 0)
    # drop tiny disconnected bits (<=12 px) that lie inside the head window and are not skin: leftover outline specks
    seen = set()
    for y in range(max(0, y0), min(h, y1)):
        for x in range(max(0, x0), min(w, x1)):
            if (x, y) in seen or bp[x, y][3] == 0:
                continue
            comp, st = [], [(x, y)]
            seen.add((x, y))
            while st and len(comp) <= 40:
                qx, qy = st.pop()
                comp.append((qx, qy))
                for dx, dy in N8:
                    rx_, ry_ = qx + dx, qy + dy
                    if 0 <= rx_ < w and 0 <= ry_ < h and (rx_, ry_) not in seen and bp[rx_, ry_][3] > 0:
                        seen.add((rx_, ry_))
                        st.append((rx_, ry_))
            if len(comp) <= 12 and all(inwin(a, b) for a, b in comp):
                for a, b in comp:
                    bp[a, b] = (0, 0, 0, 0)
    hair.save(os.path.join(HERE, 'hair_%02d.png' % i))
    bald.save(os.path.join(HERE, 'bald_%02d.png' % i))
    return im, hair, bald, len(mask), (cx, cy)

def main():
    frames = [int(a) for a in sys.argv[1:]] or list(range(N))
    res = {}
    for i in frames:
        im, hair, bald, n, c = process(i)
        print(i, 'hair px', n, 'head %.1f,%.1f' % c)
        res[i] = (im, bald, hair)
    S = 3
    show = [k for k in (0, 9, 13, 17, 21, 25) if k in res] or list(res)[:6]
    # crop to head area to look closely
    sheet = Image.new('RGBA', (60 * 6 * 4, 60 * 6 * len(show)), (18, 18, 28, 255))
    S = 6
    for r, k in enumerate(show):
        im, bald, hair = res[k]
        recomb = bald.copy()
        recomb.alpha_composite(hair)
        px = im.load()
        sk = [(x, y) for y in range(im.size[1]) for x in range(im.size[0]) if is_skin(px[x, y])]
        ty = min(y for _, y in sk)
        fc = [(x, y) for x, y in sk if y <= ty + 16]
        ccx = int(sum(x for x, _ in fc) / len(fc))
        ccy = int(sum(y for _, y in fc) / len(fc))
        box = (ccx - 35, ccy - 25, ccx + 25, ccy + 35)
        for c, img in enumerate((im, bald, hair, recomb)):
            crop = img.crop(box).resize((60 * S, 60 * S), Image.NEAREST)
            sheet.alpha_composite(crop, (c * 60 * S, r * 60 * S))
    sheet.convert('RGB').save(os.path.join(HERE, 'preview.png'))

main()
