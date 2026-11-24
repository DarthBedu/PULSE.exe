"""Hoodie strips for the game: bald body + hoodie (with 1 px rim) and a hair strip whose rim respects the hoodie body."""
import os, sys
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(H, '..', 'hairlayer')
OUT = os.path.join(H, '..', '..', 'battle')
FW, FH, N = 149, 133, 26
RIM = (215, 242, 255, 255)
OFFS = [(1, 0), (-1, 0), (0, 1), (0, -1)]   # 4-neighbour, same as the original sheet

def add_rim(img, blockers=None):
    w, h = img.size
    px = img.load(); out = img.copy(); op = out.load()
    bp = blockers.load() if blockers is not None else None
    for y in range(h):
        for x in range(w):
            if px[x, y][3] > 0 or (bp is not None and bp[x, y][3] > 0):
                continue
            for dx, dy in OFFS:
                xx, yy = x + dx, y + dy
                if 0 <= xx < w and 0 <= yy < h and xx // FW == x // FW and px[xx, yy][3] > 0:
                    op[x, y] = RIM
                    break
    return out

body = Image.new('RGBA', (FW * N, FH), (0, 0, 0, 0))
hair = Image.new('RGBA', (FW * N, FH), (0, 0, 0, 0))
for i in range(N):
    body.paste(Image.open(os.path.join(H, 'hoodie_%02d.png' % i)).convert('RGBA'), (i * FW, 0))
    hair.paste(Image.open(os.path.join(B, 'hair_%02d.png' % i)).convert('RGBA'), (i * FW, 0))
body_r = add_rim(body)
hair_r = add_rim(hair, blockers=body_r)
body_r.save(os.path.join(OUT, 'base_f_hoodie_bald.png'))
hair_r.save(os.path.join(OUT, 'hair_long_f_hoodie.png'))
print('wrote base_f_hoodie_bald.png, hair_long_f_hoodie.png', body_r.size)
