"""Clean-ups on bald_NN.png after split_hair.py (run it after split_hair.py):
 - stray hair-coloured pixels sitting inside the skin of the head (e.g. the grey forehead pixel) take the skin colour around them.
Run order: split_hair.py -> fix_bald.py -> build_strips.py (+ hoodie_code / ponytail scripts).
"""
import os, colorsys
from collections import Counter
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__))
N8 = [(dx, dy) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dx or dy]

def is_skin(p):
    h, s, v = colorsys.rgb_to_hsv(p[0] / 255.0, p[1] / 255.0, p[2] / 255.0)
    return p[3] > 0 and 0.02 <= h <= 0.11 and 0.25 <= s <= 0.8 and v >= 0.55

total = 0
for i in range(26):
    if i == 10:      # dive: the head is not the topmost skin, leave the frame as split
        continue
    path = os.path.join(H, 'bald_%02d.png' % i)
    im = Image.open(path).convert('RGBA')
    px = im.load(); w, h = im.size
    fixes = []
    top_skin = min(y for y in range(h) for x in range(w) if is_skin(px[x, y]))
    for y in range(top_skin, min(h, top_skin + 14)):      # head area only (legs have grey socks/pads)
        for x in range(w):
            p = px[x, y]
            if p[3] == 0 or is_skin(p):
                continue
            # only stray hair-coloured pixels (bright, grey): eyes, brows and lips are left alone
            r, g, b = p[0] / 255.0, p[1] / 255.0, p[2] / 255.0
            _, s_, v_ = colorsys.rgb_to_hsv(r, g, b)
            if not (v_ > 0.45 and s_ < 0.35):
                continue
            sk = [px[x + dx, y + dy] for dx, dy in N8
                  if 0 <= x + dx < w and 0 <= y + dy < h and is_skin(px[x + dx, y + dy])]
            if len(sk) >= 5:
                fixes.append((x, y, Counter(sk).most_common(1)[0][0]))
    for x, y, c in fixes:
        px[x, y] = c
    total += len(fixes)
    im.save(path)
    if fixes:
        print('frame %02d: fixed %d px %s' % (i, len(fixes), [(x, y) for x, y, _ in fixes][:6]))
print('total fixed', total)
