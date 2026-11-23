# Builds pulse_portrait.png (16 pictures, 4 x 4) so her face keeps EXACTLY the same size, shape and skin in every picture.
# The 10 newer expression pictures were drawn with a slightly bigger face and different shading, so from those we take
# ONLY the eyes (with eyebrows) and the mouth. Each piece is lined up with the original's eye/mouth position, its skin
# tone and contrast are matched, and it is blended into the original face with soft edges. A blush is painted on.
# Run:  python build_portrait6.py   (needs Pillow and numpy)
import json, os
from PIL import Image, ImageFilter
import numpy as np
from build_portrait3 import cutout as cutout_framed

SRC = 'C:/Users/haika/.claude/uploads/39224751-318d-445f-a918-487277ada3b4/'
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'pulse_portrait.png')
TMP = os.path.join(os.environ.get('TEMP', '.'), 'pulse_portrait_tmp')
BOX_W, BOX_H, GAP = 440, 786, 40
COLS, ROWS = 4, 4
W, H = COLS * (BOX_W + GAP) + GAP, ROWS * (BOX_H + GAP) + GAP
KEY = (255, 0, 255)

# Face parts in the 572 x 1024 source pictures: centre x, centre y, half-width, half-height
LEFT_EYE = (220, 350, 58, 40)
RIGHT_EYE = (360, 350, 54, 40)
MOUTH = (290, 480, 44, 28)

# name, source picture, what to take from it.
#  'whole' = whole face (only for the original set, drawn the same way as the calm picture)
#  'eyes', 'mouth' = just those parts;  'blush' = paint a blush on the cheeks;  None = the original as it is
FRAMES = [
    ('neutral0', '32236604', ()), ('neutral1', 'b795af46', ('whole',)), ('happy0', '28b173a6', ('whole',)),
    ('happy1', '9077261b', ('whole',)), ('angry0', 'e657510d', ('whole',)), ('angry1', 'c6742d2a', ('whole',)),
    ('blink', '0c8bec47', ('eyes',)), ('half', '8b060c9d', ('eyes',)),
    ('sad0', '992a1d3d', ('eyes', 'mouth')), ('sad1', 'c59ab790', ('eyes', 'mouth')),
    ('surprised', 'f0193e61', ('eyes', 'mouth')), ('think', '2bcaf88a', ('eyes',)),
    ('smirk', '96951a65', ('mouth',)),                 # calm original eyes + the smirk's mouth (the full smirk looked creepy)
    ('glance', 'd76d2854', ('eyes', 'mouth')), ('yawn', '96a04d73', ('eyes', 'mouth')),
    ('shy', '424b28aa', ('eyes', 'mouth', 'blush')),
]

load = lambda n: np.array(Image.open(SRC + n + '-image.jpg').convert('RGB')).astype(float)
base = load('32236604')
h, w = base.shape[:2]
yy, xx = np.mgrid[0:h, 0:w]


def blur(m, r):
    return np.array(Image.fromarray(np.clip(m * 255, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))) / 255.0


def oval(cx, cy, rx, ry, soft):
    return blur((((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1).astype(float), soft)


def edges(a):
    g = Image.fromarray(a.mean(-1).astype(np.uint8)).filter(ImageFilter.FIND_EDGES).filter(ImageFilter.GaussianBlur(1.5))
    return np.array(g).astype(float)


BASE_E = edges(base)


def warp(a, s, dx, dy, cx, cy):
    """Scale picture a by s around (cx, cy) and move it by (dx, dy)."""
    img = Image.fromarray(a.astype(np.uint8))
    # output pixel (x, y) takes input pixel ((x - cx - dx) / s + cx, (y - cy - dy) / s + cy)
    coeffs = (1 / s, 0, cx - (cx + dx) / s, 0, 1 / s, cy - (cy + dy) / s)
    return np.array(img.transform(img.size, Image.AFFINE, coeffs, Image.BICUBIC)).astype(float)


def align(a, part):
    """Find the size and position that best lines this part up with the original (edges compared)."""
    cx, cy, rx, ry = part
    y0, y1, x0, x1 = cy - ry - 10, cy + ry + 10, cx - rx - 10, cx + rx + 10
    target = BASE_E[y0:y1, x0:x1]
    best = None
    for s in (0.92, 0.94, 0.96, 0.98, 1.0, 1.02):
        ws = warp(a, s, 0, 0, cx, cy)
        e = edges(ws)
        for dy in range(-12, 13, 2):
            for dx in range(-10, 11, 2):
                d = np.abs(e[y0 - dy:y1 - dy, x0 - dx:x1 - dx] - target).mean()
                if best is None or d < best[0]:
                    best = (d, s, dx, dy)
    _, s, dx, dy = best
    return warp(a, s, dx, dy, cx, cy), (s, dx, dy)


def match_tone(piece, part):
    """Shift the piece so its skin has the original's colour in this area (a plain shift: stretching the
    contrast tinted the eyelashes and hair yellow)."""
    cx, cy, rx, ry = part
    reg = (slice(cy - ry, cy + ry), slice(cx - rx, cx + rx))
    pa, pb = piece[reg].reshape(-1, 3), base[reg].reshape(-1, 3)
    sa = pa[(pa[:, 0] > 170) & (pa[:, 1] > 120)]
    sb = pb[(pb[:, 0] > 170) & (pb[:, 1] > 120)]
    if len(sa) < 50 or len(sb) < 50:
        return piece
    shift = sb.mean(0) - sa.mean(0)
    # apply the shift fully on skin, and only lightly on dark parts (eyes, lashes, hair) so they keep their colour
    light = np.clip((piece.mean(-1, keepdims=True) - 90) / 100, 0.15, 1)
    out = piece + shift * light
    # The newer pictures shade the eyelids orange. Her original skin is pink-beige (green only ~15 above blue):
    # on light skin pixels, lift blue so the orange tint goes back to her normal skin colour.
    r, g, b = out[..., 0], out[..., 1], out[..., 2]
    excess = np.clip((g - b) - 10, 0, None) * (r > 140)
    out[..., 2] = b + excess
    return np.clip(out, 0, 255)


def is_hair(a):
    """Dark navy hair pixels (blue clearly above red, low green). Teal eyes have high green, so they are not hair."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    return (b - r > 20) & (g < 85) & (a.mean(-1) < 100)


def connected_hair(a):
    """Hair pixels joined to the main hair above the face. Dark pupils sit alone inside the eyes, so they are left out."""
    from build_portrait3 import grow
    hair = is_hair(a)
    seed = np.zeros_like(hair); seed[200:290, :] = hair[200:290, :]
    return grow(seed, hair)


BASE_HAIR = connected_hair(base)


def skin_shift(a):
    reg = a[380:530, 262:318].reshape(-1, 3)
    return np.median(reg[(reg[:, 0] > 170) & (reg[:, 1] > 130)], axis=0)


def build(name, src, parts):
    if not parts:
        return base, ''
    a = load(src)
    if 'whole' in parts:                                 # original set: same drawing, whole face is fine
        a = np.clip(a + (skin_shift(base) - skin_shift(a)), 0, 255)
        m = oval(290, 422, 128, 128, 10)[..., None]
        return base * (1 - m) + a * m, 'whole face'
    out = base.copy()
    info = []
    pieces = []
    if 'eyes' in parts:
        pieces += [LEFT_EYE, RIGHT_EYE]
    if 'mouth' in parts:
        pieces += [MOUTH]
    for part in pieces:
        piece, how = align(a, part)
        piece = match_tone(piece, part)
        cx, cy, rx, ry = part
        m = oval(cx, cy, rx, ry, 7)
        # Her fringe always comes from the original: wherever the original has hair (dark navy, not the teal
        # eyes), keep it, so strands never look see-through. (The new picture's dark lashes are kept.)
        hair = BASE_HAIR
        m = m * (1 - blur(hair.astype(float), 1.5))
        m = m[..., None]
        out = out * (1 - m) + piece * m
        info.append('%s scale %.2f move %+d,%+d' % ({LEFT_EYE: 'L-eye', RIGHT_EYE: 'R-eye', MOUTH: 'mouth'}[part], *how))
    if 'blush' in parts:                                 # soft pink on both cheeks
        m = (oval(222, 412, 42, 17, 9) + oval(358, 412, 40, 17, 9))[..., None] * 0.38
        out = out * (1 - m) + np.array([238, 110, 125.0]) * m
        info.append('blush')
    return out, '; '.join(info)


# Beauty mark under her left eye (her left = the right side of the picture), on every face.
MOLE = (373, 397, 3.2)            # x, y, radius in the source picture


def add_mole(a):
    x, y, r = MOLE
    d = np.sqrt((xx - x) ** 2 + (yy - y) ** 2)
    m = np.clip(r + 0.8 - d, 0, 1)[..., None] * 0.85          # round dot with a soft rim
    return a * (1 - m) + np.array([92, 52, 58.0]) * m


def box_blur(x, r):
    """Average over a (2r+1) x (2r+1) square (fast, numpy only)."""
    p = np.pad(x, ((r + 1, r), (r + 1, r)) + ((0, 0),) * (x.ndim - 2), mode='edge').cumsum(0).cumsum(1)
    n = 2 * r + 1
    return (p[n:, n:] - p[:-n, n:] - p[n:, :-n] + p[:-n, :-n]) / (n * n)


def soft_edges(cell):
    """Smooth, clean outline: edge pixels get partial see-through (worked out from how much magenta is mixed in)
    and the magenta tint is taken out of their colour. Inside stays solid, outside stays clear."""
    rgba = np.array(cell).astype(float)
    C, hard = rgba[..., :3], rgba[..., 3] > 0
    mask = Image.fromarray((hard * 255).astype(np.uint8))
    inner = np.array(mask.filter(ImageFilter.MinFilter(5))) > 0      # 2 px inside the old edge
    outer = np.array(mask.filter(ImageFilter.MaxFilter(5))) > 0      # 2 px outside the old edge
    band = outer & ~inner
    band[110:158, :] = False                                         # where the old frame line was: keep as is
    K = np.median(C[~outer].reshape(-1, 3), axis=0)                  # the background magenta
    cnt = box_blur(inner.astype(float), 4)
    F = box_blur(C * inner[..., None], 4) / np.maximum(cnt, 1e-3)[..., None]   # nearby solid colour
    KF = K - F
    a = np.clip(((K - C) * KF).sum(-1) / np.maximum((KF ** 2).sum(-1), 1), 0, 1)
    a[cnt < 1e-3] = 0
    alpha = np.where(inner, 1.0, np.where(band, a, 0.0))
    alpha[~band & hard] = 1.0
    un = np.clip((C - (1 - a)[..., None] * K) / np.maximum(a, 0.05)[..., None], 0, 255)   # colour without magenta
    col = np.where((band & (a < 0.35))[..., None], F, un)
    col = np.where(band[..., None], col, C)
    # leftover purple on thin strand tips: her hair is navy (red never far above green), so on edge pixels
    # that are bluish (not skin), pull red back down to green + 15
    r, g, b = col[..., 0], col[..., 1], col[..., 2]
    fix = band & (b > g)
    col[..., 0] = np.where(fix, np.minimum(r, g + 15), r)
    return Image.fromarray(np.dstack([col, alpha * 255]).astype(np.uint8), 'RGBA')


os.makedirs(TMP, exist_ok=True)
sheet = Image.new('RGBA', (W, H), (0, 0, 0, 0))     # real transparent background (no magenta to remove)
boxes = {}
for i, (name, src, parts) in enumerate(FRAMES):
    img, info = build(name, src, parts)
    img = add_mole(img)
    print('%-10s %s' % (name, info))
    p = os.path.join(TMP, name + '.png')
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(p)
    cell = soft_edges(cutout_framed(p))           # cut out (magenta + old silver frame), then soften the outline
    col, row = i % COLS, i // COLS
    bx, by = GAP + col * (BOX_W + GAP), GAP + row * (BOX_H + GAP)
    ch = round(cell.height * BOX_W / cell.width)
    cell = cell.convert('RGBa').resize((BOX_W, ch), Image.LANCZOS).convert('RGBA')
    sheet.alpha_composite(cell, (bx, by + BOX_H - ch))
    boxes[name] = [round(bx / W, 5), round(by / H, 5), round(BOX_W / W, 5), round(BOX_H / H, 5)]
sheet.save(OUT)
print('saved', os.path.abspath(OUT), sheet.size)
