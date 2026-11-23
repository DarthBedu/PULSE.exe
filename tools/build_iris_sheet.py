# Builds iris_battle.png from the hand-drawn IRIS sprite sheet (6 rows x 4 columns on magenta, with grid lines
# and row labels). Steps per frame:
#   cut the cell -> remove magenta, grid lines and the text label -> keep her and her effects ->
#   line her up on the same feet point -> scale to the game's fighter size.
# Frames are written in the game's order: idle 4, move 3, shoot 3, charge 3, sword 4, hurt 2 (= 19).
# It prints the frame size and feet point to put into battlenet.html (IRIS_SKIN).
# Run:  python build_iris_sheet.py
import json, os
from collections import deque
from PIL import Image
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = 'C:/Users/haika/.claude/uploads/39224751-318d-445f-a918-487277ada3b4/0d45e6cf-image.jpg'
OUT = os.path.join(HERE, '..', 'iris_battle.png')
COLS = [0, 172, 343, 515, 686]           # grid line x positions (measured)
ROWS = [0, 169, 341, 513, 685, 856, 1024]  # grid line y positions (measured)
COUNTS = [4, 3, 3, 3, 4, 2]              # frames per row: idle, move, shoot, charge, sword, hurt
INSET = 4                                # stay clear of the grid lines
TARGET_H = 100                           # her standing height in the game, in pixels (about PULSE-X's size)

src = np.array(Image.open(SRC).convert('RGB')).astype(int)


def is_bg(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    # magenta background, darker grid lines, and pink blends along her outline
    return (np.minimum(r, b) > 80) & (g < 0.45 * np.minimum(r, b)) | (np.minimum(r, b) - g > 70)


def components(mask):
    """Label 8-connected groups of True pixels. Returns a list of (ys, xs) arrays."""
    h, w = mask.shape
    seen = np.zeros_like(mask)
    out = []
    for y0, x0 in zip(*np.nonzero(mask)):
        if seen[y0, x0]:
            continue
        q = deque([(y0, x0)]); seen[y0, x0] = True; ys, xs = [], []
        while q:
            y, x = q.popleft(); ys.append(y); xs.append(x)
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = y + dy, x + dx
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True; q.append((ny, nx))
        out.append((np.array(ys), np.array(xs)))
    return out


def cut(row, col):
    x0, x1 = COLS[col] + INSET, COLS[col + 1] - INSET
    y0, y1 = ROWS[row] + INSET, ROWS[row + 1] - INSET
    cell = src[y0:y1, x0:x1]
    solid = ~is_bg(cell)
    if col == 0:
        solid[:17, :95] = False          # the row label (measured: rows 0-16; her hair starts at row 17 or lower)
        top = cell[:24, :95]
        whiteish = (top.mean(-1) > 150) & ((top.max(-1) - top.min(-1)) < 90)
        solid[:24, :95] &= ~whiteish     # last bits of the letters just above her (hair is dark, so it stays)
    comps = sorted(components(solid), key=lambda c: -len(c[0]))
    keep = np.zeros_like(solid)
    main = comps[0]
    keep[main] = True
    for ys, xs in comps[1:]:
        if len(ys) < 4:
            continue                                     # specks
        px = cell[ys, xs]
        L, sat = px.mean(-1), px.max(-1) - px.min(-1)
        whitish = (L > 160).mean() > 0.6 and (sat < 70).mean() > 0.6
        in_label = col == 0 and ys.max() < 36 and xs.min() < 110   # the row name sits in the top-left corner
        if in_label or (whitish and ys.max() < 36 and xs.min() < 90):
            continue
        keep[ys, xs] = True                              # effects: shots, sparks, slash light
    rgba = np.dstack([cell, np.where(keep, 255, 0)]).astype(np.uint8)
    # feet point: bottom of her body; x = middle of her torso
    ys, xs = main
    top, bottom = ys.min(), ys.max()
    hgt = bottom - top
    band = (ys > top + 0.35 * hgt) & (ys < top + 0.65 * hgt)
    fx = float(np.median(xs[band]))
    return rgba, fx, float(bottom), float(hgt)


cells = []
for r, n in enumerate(COUNTS):
    for c in range(n):
        cells.append(cut(r, c))
stand_h = np.median([h for _, _, _, h in cells[:4]])      # idle height
s = TARGET_H / stand_h

# scale every frame, then find a frame size that fits all of them around the same feet point
scaled = []
for rgba, fx, fy, _ in cells:
    im = Image.fromarray(rgba, 'RGBA')
    w, h = round(im.width * s), round(im.height * s)
    small = im.convert('RGBa').resize((w, h), Image.LANCZOS).convert('RGBA')
    a = np.array(small)
    a[..., 3] = np.where(a[..., 3] >= 120, 255, 0)       # crisp edges (pixel-art look)
    scaled.append((a, fx * s, fy * s))
left = max(fx for _, fx, _ in scaled); right = max(a.shape[1] - fx for a, fx, _ in scaled)
top = max(fy for _, _, fy in scaled); below = max(a.shape[0] - fy for a, _, fy in scaled)
AX, AY = int(np.ceil(left)) + 2, int(np.ceil(top)) + 2
FW, FH = AX + int(np.ceil(right)) + 2, AY + int(np.ceil(below)) + 2
sheet = Image.new('RGBA', (FW * len(scaled), FH), (0, 0, 0, 0))
for i, (a, fx, fy) in enumerate(scaled):
    im = Image.fromarray(a, 'RGBA')
    sheet.alpha_composite(im, (i * FW + round(AX - fx), round(AY - fy)))
sheet.save(OUT)
print('scale %.3f  frame %d x %d  feet (%d, %d)  frames %d' % (s, FW, FH, AX, AY, len(scaled)))
json.dump({'fw': FW, 'fh': FH, 'ax': AX, 'ay': AY}, open(os.path.join(HERE, 'iris_battle.json'), 'w'))
print('saved', os.path.abspath(OUT))
