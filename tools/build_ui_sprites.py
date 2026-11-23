"""Build ui_sprites.png: the Tensor Grid control button sprites (0.9.7, 2026-11-19).

One sheet of 16 x 16 art-pixel cells, white on transparent. The pages use each cell as a CSS MASK and paint it with
the palette colours (var(--c-...)), so one sheet works for all three colour schemes (nav.js PTHEME). Shown at 3 device
pixels... no: at a whole number of CSS pixels per art pixel (3 for the arrows, 2 for the small icons).
Run:  python tools/build_ui_sprites.py   (writes ui_sprites.png next to the pages). Layout: office/art/UI-SPRITES.md.
No downloads, no AI: every pixel is drawn here.
"""
import os
from PIL import Image

CELL = 16
NAMES = ['up', 'down', 'left', 'right', 'up_on', 'down_on', 'left_on', 'right_on',
         'shot', 'shot_full', 'compute', 'compute_ready', 'order', 'lock', 'corner', 'dot']

ARROW = [               # 12 x 10, pointing up
    ".....##.....",
    "....####....",
    "...######...",
    "..########..",
    ".##########.",
    "############",
    "....####....",
    "....####....",
    "....####....",
    "....####....",
]


def grid(rows):
    return {(x, y) for y, r in enumerate(rows) for x, c in enumerate(r) if c == '#'}


def place(pts, w, h):    # centre a w x h shape in the cell
    ox, oy = (CELL - w) // 2, (CELL - h) // 2
    return {(x + ox, y + oy) for x, y in pts}


def rot(pts, w, h, turns):   # rotate a shape in its own w x h box, 90 degrees clockwise per turn
    for _ in range(turns):
        pts = {(h - 1 - y, x) for x, y in pts}
        w, h = h, w
    return pts, w, h


def hollow(pts):     # the outline only (a pressed arrow looks lit from inside), plus its centre column
    edge = {(x, y) for x, y in pts if any((x + dx, y + dy) not in pts for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
    return edge


def ring(r0, r1, gaps=False):
    pts = set()
    for y in range(CELL):
        for x in range(CELL):
            dx, dy = x - 7.5, y - 7.5
            d = (dx * dx + dy * dy) ** 0.5
            if r0 <= d <= r1:
                if gaps and (abs(dx) < 1 or abs(dy) < 1):
                    continue
                pts.add((x, y))
    return pts


def box(x0, y0, x1, y1):
    return {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}


def cells():
    out = {}
    base = grid(ARROW)
    for name, turns in (('up', 0), ('right', 1), ('down', 2), ('left', 3)):
        pts, w, h = rot(base, 12, 10, turns)
        out[name] = place(pts, w, h)
        out[name + '_on'] = place(hollow(pts), w, h)
    out['shot'] = ring(3.2, 5.0, gaps=True) | box(6, 6, 9, 9)
    rays = set()
    for i in range(2):
        rays |= {(7 + j, i) for j in range(2)} | {(7 + j, 15 - i) for j in range(2)}
        rays |= {(i, 7 + j) for j in range(2)} | {(15 - i, 7 + j) for j in range(2)}
    diag = {(2, 2), (3, 3), (13, 2), (12, 3), (2, 13), (3, 12), (13, 13), (12, 12)}
    out['shot_full'] = ring(3.0, 5.6) | box(6, 6, 9, 9) | rays | diag
    chip = (box(3, 3, 12, 12) - box(5, 5, 10, 10)) | box(6, 6, 9, 9)
    for k in (5, 7, 10, 12):           # four pins on each side, one art pixel wide (mirror-symmetric)
        chip |= {(k - 1, 1), (k - 1, 2), (k - 1, 13), (k - 1, 14), (1, k - 1), (2, k - 1), (13, k - 1), (14, k - 1)}
    out['compute'] = chip
    out['compute_ready'] = chip | {(0, 0), (15, 0), (0, 15), (15, 15)}
    out['order'] = box(2, 3, 3, 4) | box(5, 3, 13, 4) | box(2, 7, 3, 8) | box(5, 7, 13, 8) | box(2, 11, 3, 12) | box(5, 11, 13, 12)
    out['lock'] = (box(4, 7, 11, 13) - box(7, 9, 8, 11)) | (ring(2.6, 4.2) & box(0, 0, 15, 6))
    out['corner'] = box(0, 0, 15, 1) | box(0, 0, 1, 15)
    out['dot'] = box(6, 6, 9, 9)
    return out


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    data = cells()
    img = Image.new('RGBA', (CELL * len(NAMES), CELL), (0, 0, 0, 0))
    px = img.load()
    for i, n in enumerate(NAMES):
        for x, y in data[n]:
            if 0 <= x < CELL and 0 <= y < CELL:
                px[i * CELL + x, y] = (255, 255, 255, 255)
    path = os.path.join(root, 'ui_sprites.png')
    img.save(path, optimize=True)
    print('wrote', path, img.size, 'cells:', ', '.join(NAMES))


if __name__ == '__main__':
    main()
