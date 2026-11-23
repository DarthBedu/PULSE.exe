# Builds pulse_portrait.png from the new design, removing the silver frame completely.
# Steps per frame: crop just inside the frame's sides and bottom; remove magenta and the frame's top line
# (which runs behind the hair); keep only the character's connected shape; fill small holes.
from PIL import Image, ImageDraw
import numpy as np

SRC = 'C:/Users/haika/.claude/uploads/39224751-318d-445f-a918-487277ada3b4/'
OUT = 'C:/Work/pulse/pulse_portrait.png'
W, H = 2048, 1992                # sheet (2x for sharpness); cells are 440 x 786 boxes (PORTRAIT_BOXES fractions)
BOX_W, BOX_H = 440, 786
CROP = (28, 0, 542, 866)         # inside the frame's left/right sides, above its bottom line
KEY = (255, 0, 255)

SLOTS = [
    (0.025, 0.095, '32236604-image.jpg'),   # neutral A: calm, mouth closed
    (0.260, 0.095, 'b795af46-image.jpg'),   # neutral B: mouth open (talking)
    (0.525, 0.095, '28b173a6-image.jpg'),   # happy A: closed-eye smile
    (0.760, 0.095, '9077261b-image.jpg'),   # happy B: laughing
    (0.260, 0.590, 'e657510d-image.jpg'),   # angry A: frown
    (0.515, 0.590, 'c6742d2a-image.jpg'),   # angry B: shouting
]


def cutout(path):
    im = Image.open(path).convert('RGB').crop(CROP)
    a = np.array(im).astype(int)
    h, w = a.shape[:2]
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    mx, mn = a.max(axis=2), a.min(axis=2)

    # 1) magenta background, plus pink blends at edges (green much lower than red and blue)
    dist = np.sqrt(((a - np.array([234, 14, 208])) ** 2).sum(axis=2))
    bg = (dist < 75) | ((g < 0.5 * np.minimum(r, b)) & (r > 60))

    # 2) the frame's top line (y 118-150) runs behind the hair: remove its silver part and its
    #    purple-black outline (green ~0). Hair is navy/cyan with clear green, so it stays.
    band = np.zeros((h, w), bool); band[116:152, :] = True
    silver = (r > 110) & (g > 100) & (b > 120) & ((mx - mn) < 60)
    outline = g < 25
    bg |= band & (silver | outline)
    # leftover pieces of the frame's top line: thin horizontal strokes with background just above and below
    for _ in range(2):
        up = np.roll(bg, 4, axis=0); down = np.roll(bg, -4, axis=0)
        bg |= band & up & down

    solid = ~bg

    # 3) keep only the character: the solid shape connected to the middle of the jacket
    seed = np.zeros((h, w), bool); seed[int(h * 0.8), w // 2] = True
    solid = grow(seed, solid)

    # 4) fill small holes inside the character (see-through spots not connected to the outside)
    edge = np.zeros((h, w), bool); edge[0, :] = edge[-1, :] = edge[:, 0] = edge[:, -1] = True
    outside = grow(edge & ~solid, ~solid)
    holes = ~solid & ~outside
    rgb = np.array(im)
    for py, px in np.argwhere(holes):
        y0, y1, x0, x1 = max(0, py - 4), min(h, py + 5), max(0, px - 4), min(w, px + 5)
        ok = solid[y0:y1, x0:x1]
        if ok.any():
            rgb[py, px] = np.median(rgb[y0:y1, x0:x1][ok], axis=0).astype(np.uint8)
    solid |= holes
    alpha = np.where(solid, 255, 0).astype(np.uint8)
    return Image.fromarray(np.dstack([rgb, alpha]), 'RGBA')


def grow(start, allowed):
    """Region growing: every allowed pixel connected (up/down/left/right) to a start pixel."""
    region = start & allowed
    while True:
        n = region.copy()
        n[1:, :] |= region[:-1, :]; n[:-1, :] |= region[1:, :]
        n[:, 1:] |= region[:, :-1]; n[:, :-1] |= region[:, 1:]
        n &= allowed
        if (n == region).all():
            return region
        region = n


if __name__ == '__main__':
    sheet = Image.new('RGB', (W, H), KEY)
    for fx, fy, name in SLOTS:
        cell = cutout(SRC + name)
        cw = BOX_W
        ch = round(cell.height * cw / cell.width)               # keep the frame's shape
        cell = cell.convert('RGBa').resize((cw, ch), Image.LANCZOS).convert('RGBA')
        rr, gg, bb, aa = cell.split()
        aa = aa.point(lambda v: 255 if v >= 128 else 0)          # hard edges, no blended fringe
        x, y = round(fx * W), round(fy * H) + (BOX_H - ch)       # bottom-aligned inside its box
        sheet.paste(Image.merge('RGB', (rr, gg, bb)), (x, y), mask=aa)
        print('placed', name, 'at', x, y, 'size', cw, ch)
    
    sheet.save(OUT)
    print('saved', OUT, sheet.size)
