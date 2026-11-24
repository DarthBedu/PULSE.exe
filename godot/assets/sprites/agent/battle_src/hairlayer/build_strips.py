"""Join bald_NN.png / hair_NN.png into two 26-frame strips (3874x133) in the game folder, with the 1 px rim
(215,242,255) baked the same way as base_f_combat_long.png:
  bald strip  = bald + rim around the bald silhouette
  hair strip  = hair + rim around the hair, only where the bald body is transparent (so the rim never draws over the body)
"""
import os
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'battle')
FW, FH, N = 149, 133, 26
RIM = (215, 242, 255, 255)

def rim_offsets(mode):
    if mode == 4:
        return [(1, 0), (-1, 0), (0, 1), (0, -1)]
    return [(dx, dy) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dx or dy]

# pick neighbourhood that reproduces the original game strip from the original base strip
src = Image.open(os.path.join(HERE, '..', 'base', 'base_strip.png')).convert('RGBA')
game = Image.open(os.path.join(OUT, 'base_f_combat_long.png')).convert('RGBA')

def add_rim(img, offs, blockers=None):
    w, h = img.size
    px = img.load()
    out = img.copy()
    op = out.load()
    bp = blockers.load() if blockers is not None else None
    for y in range(h):
        for x in range(w):
            if px[x, y][3] > 0:
                continue
            if bp is not None and bp[x, y][3] > 0:
                continue
            for dx, dy in offs:
                xx, yy = x + dx, y + dy
                # stay inside the same 149 px frame
                if 0 <= yy < h and 0 <= xx < w and xx // FW == x // FW and px[xx, yy][3] > 0:
                    op[x, y] = RIM
                    break
    return out

best = None
for mode in (4, 8):
    t = add_rim(src, rim_offsets(mode))
    d = sum(1 for a, b in zip(t.getdata(), game.getdata()) if a != b)
    print('rim mode', mode, 'mismatch vs original game strip:', d)
    if best is None or d < best[1]:
        best = (mode, d)
offs = rim_offsets(best[0])
print('using', best[0], '-neighbour rim')

bald = Image.new('RGBA', (FW * N, FH), (0, 0, 0, 0))
hair = Image.new('RGBA', (FW * N, FH), (0, 0, 0, 0))
for i in range(N):
    bald.paste(Image.open(os.path.join(HERE, 'bald_%02d.png' % i)).convert('RGBA'), (i * FW, 0))
    hair.paste(Image.open(os.path.join(HERE, 'hair_%02d.png' % i)).convert('RGBA'), (i * FW, 0))
bald_r = add_rim(bald, offs)
hair_r = add_rim(hair, offs, blockers=bald_r)
bald_r.save(os.path.join(OUT, 'base_f_combat_bald.png'))
hair_r.save(os.path.join(OUT, 'hair_long_f_combat.png'))
chk = bald_r.copy()
chk.alpha_composite(hair_r)
d = sum(1 for a, b in zip(chk.getdata(), game.getdata()) if a != b)
print('recombined vs original game strip, differing pixels (scalp fill + removed specks expected):', d, 'of', FW * FH * N)
chk.save(os.path.join(HERE, 'recombined_check.png'))
