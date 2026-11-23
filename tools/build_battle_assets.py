# Builds the Battle Net art from the four generated sheets:
#   bn_assets.png + bn_assets.js  - one picture with every sprite, and where each sprite is in it
#   bn_arena.jpg                  - the arena backdrop (600 x 400, the game's canvas size)
# Viruses (normal + attack pose), floor panels, spike trap, heal pad, chip cards.
# Cleaning: removes the magenta background, grid lines and the text labels; keeps the art and its effects.
# Run:  python build_battle_assets.py
import json, os
from collections import deque
from PIL import Image, ImageFilter
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..')
U = 'C:/Users/haika/.claude/uploads/39224751-318d-445f-a918-487277ada3b4/'
VIRUS, ARENA, PANELS, CHIPS = U + 'a41f422d-image.jpg', U + '231773c5-image.jpg', U + '5600dfea-image.jpg', U + '39477ecf-image.jpg'

load = lambda p: np.array(Image.open(p).convert('RGB')).astype(int)


def is_bg(a):
    """The magenta background and its jpeg noise only. (Strict, so the Overlord's crimson and the blob's coral stay.)"""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    return (r > 150) & (b > 140) & (g < 70) & (np.abs(r - b) < 90)


def components(mask):
    h, w = mask.shape
    seen = np.zeros_like(mask); out = []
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


def grow(mask, r):
    return np.array(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(2 * r + 1))) > 0


def defringe(rgba):
    """Edge pixels that still carry a pink tint from the background: pull the tint out."""
    a = rgba.astype(int)
    solid = a[..., 3] > 0
    edge = solid & grow(~solid, 1)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    tint = edge & (np.minimum(r, b) - g > 60)
    a[tint, 0] = np.minimum(r, g + 40)[tint]; a[tint, 2] = np.minimum(b, g + 40)[tint]
    return a.astype(np.uint8)


def fill_holes(keep):
    """'Background' pixels enclosed by the art are really bright pink shading (the Overlord): put them back."""
    h, w = keep.shape
    out = np.zeros_like(keep)
    q = deque()
    for y in range(h):
        for x in (0, w - 1):
            if not keep[y, x] and not out[y, x]: out[y, x] = True; q.append((y, x))
    for x in range(w):
        for y in (0, h - 1):
            if not keep[y, x] and not out[y, x]: out[y, x] = True; q.append((y, x))
    while q:                                   # everything reachable from the border without crossing the art
        y, x = q.popleft()
        for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= ny < h and 0 <= nx < w and not keep[ny, nx] and not out[ny, nx]:
                out[ny, nx] = True; q.append((ny, nx))
    holes = ~keep & ~out
    fill = np.zeros_like(keep)
    for ys, xs in components(holes):
        if len(ys) <= 40:                      # small specks only; real gaps (inside the claw ring) stay clear
            fill[ys, xs] = True
    return keep | fill


def to_image(cell, keep):
    keep = fill_holes(keep)
    rgba = np.dstack([cell, np.where(keep, 255, 0)]).astype(np.uint8)
    return defringe(rgba)


def scale(im, s):
    w, h = max(1, round(im.width * s)), max(1, round(im.height * s))
    out = im.convert('RGBa').resize((w, h), Image.LANCZOS).convert('RGBA')
    a = np.array(out); a[..., 3] = np.where(a[..., 3] >= 110, 255, 0)
    return Image.fromarray(a, 'RGBA')


def bbox(mask):
    ys, xs = np.nonzero(mask)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


sprites = {}       # name -> (PIL image, extra info)

# ---------------- viruses ----------------
v = load(VIRUS)
VCOLS = [0, 205, 409, 615, 819, 1024]
VROWS = [0, 206, 411]
ORDER = ['blob', 'spike', 'tank', 'drone', 'overlord']
# the size each virus had in the game (width, height) - new art is scaled to fit the same box
BOX = {'blob': (74, 64), 'spike': (80, 64), 'tank': (90, 70), 'drone': (82, 64), 'overlord': (140, 134)}
cutouts = {}
for col, name in enumerate(ORDER):
    for row, pose in enumerate(('', '_atk')):
        x0, x1, y0, y1 = VCOLS[col] + 4, VCOLS[col + 1] - 4, VROWS[row] + 4, VROWS[row + 1] - 4
        cell = v[y0:y1, x0:x1]
        solid = ~is_bg(cell)
        # text labels: white letters with a dark outline, in a band at the top and bottom of the cell
        L = cell.mean(-1); sat = cell.max(-1) - cell.min(-1)
        white = (L > 190) & (sat < 60)
        band = np.zeros_like(white); band[:30] = True; band[-30:] = True
        letters = grow(white & band, 3) & band
        solid &= ~letters
        comps = sorted(components(solid), key=lambda c: -len(c[0]))
        keep = np.zeros_like(solid)
        main = comps[0]; keep[main] = True
        mx0, my0, mx1, my1 = main[1].min(), main[0].min(), main[1].max() + 1, main[0].max() + 1
        for ys, xs in comps[1:]:
            touches_edge = xs.min() < 2 or ys.min() < 2 or xs.max() > cell.shape[1] - 3 or ys.max() > cell.shape[0] - 3
            if len(ys) >= 6 and not touches_edge:
                keep[ys, xs] = True                       # effects: rotor blur, smoke, laser, fist glow
        cutouts[name + pose] = (cell, keep, (mx0, my0, mx1, my1))

for name in ORDER:
    cell, keep, (bx0, by0, bx1, by1) = cutouts[name]
    s = min(BOX[name][0] / (bx1 - bx0), BOX[name][1] / (by1 - by0))
    # both poses share the scale and the body's bottom-centre point, so the virus never jumps between them
    parts = {}
    for pose in ('', '_atk'):
        c2, k2, (cx0, cy0, cx1, cy1) = cutouts[name + pose]
        im = to_image(c2, k2)
        fx, fy = (cx0 + cx1) / 2, cy1                      # body bottom-centre
        x0, y0, x1, y1 = bbox(k2)
        im = Image.fromarray(im).crop((x0, y0, x1, y1))
        small = scale(im, s)
        if x0 <= 1:
            # the art was cut by the cell's left edge (the Overlord's fist glow crosses the grid line):
            # fade that side out instead of ending in a hard straight edge
            a = np.array(small).astype(float)
            n = min(14, a.shape[1])
            a[:, :n, 3] *= (np.arange(n) / n)[None, :] ** 1.5
            small = Image.fromarray(a.astype(np.uint8), 'RGBA')
        parts[pose] = (small, (fx - x0) * s, (fy - y0) * s)
    half = max(max(fx, p.width - fx) for p, fx, _ in parts.values())
    up = max(fy for _, _, fy in parts.values()); down = max(p.height - fy for p, _, fy in parts.values())
    W, H = int(np.ceil(2 * half)) + 2, int(np.ceil(up + down)) + 2
    for pose, (p, fx, fy) in parts.items():
        canvas = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        canvas.alpha_composite(p, (round(W / 2 - fx), round(up - fy) + 1))
        sprites['v_' + name + pose] = canvas
    print('virus %-8s scale %.2f  sprite %d x %d' % (name, s, W, H))

# ---------------- panels, spike trap, heal pad ----------------
p = load(PANELS)
CW, CH = 256, 253
def cell_art(src, col, row):
    c = src[row * CH:(row + 1) * CH, col * CW:(col + 1) * CW]
    keep = ~is_bg(c)
    comps = [cc for cc in components(keep) if len(cc[0]) >= 12]
    keep = np.zeros_like(keep)
    for ys, xs in comps:
        keep[ys, xs] = True
    x0, y0, x1, y1 = bbox(keep)
    return Image.fromarray(to_image(c, keep)).crop((x0, y0, x1, y1))

PW, PH_ALL = 96, 56                                 # the game's panel size (top 46 + front edge 10)
sprites['panel_blue'] = cell_art(p, 0, 0).resize((PW, PH_ALL), Image.LANCZOS)
sprites['panel_red'] = cell_art(p, 1, 0).resize((PW, PH_ALL), Image.LANCZOS)
sp = cell_art(p, 0, 1); sprites['trap_spike'] = scale(sp, 82 / sp.width)
hp = cell_art(p, 1, 1); sprites['trap_heal'] = scale(hp, 30 / hp.width)

# ---------------- chip cards ----------------
c = load(CHIPS)
NAMES = ['Cannon', 'Spread', 'Heal', 'Jump', 'Barrier', 'Bomb', 'Sword', 'back']
for i, n in enumerate(NAMES):
    art = cell_art(c, i % 4, i // 4)
    sprites['chip_' + n] = scale(art, 96 / art.width)       # shown at 48 px (sharp on phones)

# ---------------- pack into one picture ----------------
pad = 2
x = y = rowh = 0; WMAX = 1024; coords = {}
items = sorted(sprites.items(), key=lambda kv: -kv[1].height)
for name, im in items:
    if x + im.width + pad > WMAX:
        x = 0; y += rowh + pad; rowh = 0
    coords[name] = [x, y, im.width, im.height]
    x += im.width + pad; rowh = max(rowh, im.height)
atlas = Image.new('RGBA', (WMAX, y + rowh), (0, 0, 0, 0))
for name, im in items:
    atlas.alpha_composite(im, tuple(coords[name][:2]))
atlas.save(os.path.join(ROOT, 'bn_assets.png'))
with open(os.path.join(ROOT, 'bn_assets.js'), 'w', encoding='utf-8') as f:
    f.write('// Battle Net art: where each sprite sits in bn_assets.png [x, y, width, height].\n'
            '// Made by tools/build_battle_assets.py - do not edit by hand.\n')
    f.write('window.BN_ATLAS = ' + json.dumps(coords) + ';\n')

# ---------------- arena backdrop ----------------
arena = Image.open(ARENA).convert('RGB')
s = 600 / arena.width
arena = arena.resize((600, round(arena.height * s)), Image.LANCZOS).crop((0, 0, 600, 400))
arena.save(os.path.join(ROOT, 'bn_arena.jpg'), quality=88)
print('atlas', atlas.size, 'sprites', len(coords), '| arena 600 x 400')
