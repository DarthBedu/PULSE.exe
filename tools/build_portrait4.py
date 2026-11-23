# Builds pulse_portrait.png with 16 frames: the 6 original ones plus 10 new expressions.
# New frames: same jacket as the original calm frame (no flicker, no blocky jacket), glitchy ears patched
# from a clean frame, colours matched to the original. Layout: 4 columns x 4 rows of 440 x 786 boxes.
import json
from PIL import Image, ImageFilter
import numpy as np
from build_portrait3 import cutout as cutout_framed, grow, CROP

SRC = 'C:/Users/haika/.claude/uploads/39224751-318d-445f-a918-487277ada3b4/'
OUT = 'C:/Work/pulse/pulse_portrait.png'
BOX_W, BOX_H, GAP = 440, 786, 40
COLS, ROWS = 4, 4
W, H = COLS * (BOX_W + GAP) + GAP, ROWS * (BOX_H + GAP) + GAP
KEY = (255, 0, 255)
JACKET_Y = 650            # from this row down (in the 572 x 1024 source) every frame uses the original jacket
EAR = (392, 322, 478, 478)  # ear box in the source (x0, y0, x1, y1)

OLD = [('neutral0', '32236604'), ('neutral1', 'b795af46'), ('happy0', '28b173a6'), ('happy1', '9077261b'),
       ('angry0', 'e657510d'), ('angry1', 'c6742d2a')]
NEW = [('blink', '5c808c2b'), ('half', '8b060c9d'), ('sad0', '992a1d3d'), ('sad1', 'c59ab790'),
       ('surprised', 'f0193e61'), ('think', '2bcaf88a'), ('smirk', '96951a65'), ('glance', 'd76d2854'),
       ('yawn', '96a04d73'), ('shy', '424b28aa')]
BAD_EARS = {'glance', 'yawn', 'shy', 'smirk'}
EAR_DONOR = '5c808c2b'

load = lambda n: np.array(Image.open(SRC + n + '-image.jpg').convert('RGB')).astype(float)
base = load('32236604')          # original calm frame: colour and jacket reference
donor = load(EAR_DONOR)


def is_bg(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    return (g < 0.5 * np.minimum(r, b)) & (r > 60)


def feather(h, w, y0, y1, x0, x1, soft):
    m = np.zeros((h, w)); m[y0:y1, x0:x1] = 1
    return np.array(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(soft))) / 255.0


def colour_match(a):
    """Match each colour channel's average and spread to the original, using hair/forehead and neck only
    (parts that do not change with the expression)."""
    ref_rows = np.r_[100:280, 520:640]
    ra, rb = a[ref_rows], base[ref_rows]
    ma, mb = ~is_bg(ra), ~is_bg(rb)
    out = a.copy()
    for c in range(3):
        sa, sb = ra[..., c][ma], rb[..., c][mb]
        out[..., c] = (a[..., c] - sa.mean()) * (sb.std() / max(sa.std(), 1)) + sb.mean()
    return np.clip(out, 0, 255)


EYES = (150, 300, 430, 415)      # eye band in the source (x0, y0, x1, y1)


def eyes_only(n):
    """Blink frames: the original calm face with only the eyes taken from the new picture,
    so blinking never changes her skin tone or hair."""
    a = load(n)
    h, w = a.shape[:2]
    x0, y0, x1, y1 = EYES
    reg_a, reg_b = a[y0:y1, x0:x1], base[y0:y1, x0:x1]
    skin_a = reg_a[(reg_a.sum(-1) > 450)]; skin_b = reg_b[(reg_b.sum(-1) > 450)]
    a = np.clip(a - skin_a.mean(0) + skin_b.mean(0), 0, 255)       # same skin brightness as the original
    m = feather(h, w, y0, y1, x0, x1, 9)[..., None]
    return base * (1 - m) + a * m


def prepare(name, n):
    if name in ('blink', 'half'):
        return eyes_only(n)
    a = load(n)
    a = colour_match(a)
    bgmask = is_bg(a)
    h, w = a.shape[:2]
    if name in BAD_EARS:                       # clean ear from a good frame, blended in softly
        m = feather(h, w, EAR[1], EAR[3], EAR[0], EAR[2], 6)[..., None]
        src = colour_match(donor)
        a = a * (1 - m) + src * m
    # same jacket as the original: blend over 24 rows so there is no seam
    m = feather(h, w, JACKET_Y, h, 0, w, 10)[..., None]
    m[:JACKET_Y - 30] = 0
    a = a * (1 - m) + base * m
    a[bgmask & (m[..., 0] < 0.5)] = KEY        # keep background magenta where it was
    return a


def cutout_plain(a):
    im = Image.fromarray(a.astype(np.uint8)).crop(CROP)
    a = np.array(im).astype(int)
    h, w = a.shape[:2]
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    dist = np.sqrt(((a - np.array([234, 14, 208])) ** 2).sum(axis=2))
    bg = (dist < 75) | ((g < 0.5 * np.minimum(r, b)) & (r > 60))
    solid = ~bg
    seed = np.zeros((h, w), bool); seed[int(h * 0.8), w // 2] = True
    solid = grow(seed, solid)
    edge = np.zeros((h, w), bool); edge[0, :] = edge[-1, :] = edge[:, 0] = edge[:, -1] = True
    outside = grow(edge & ~solid, ~solid)
    solid |= ~solid & ~outside                  # fill small see-through holes
    rgb = np.array(im)
    return Image.fromarray(np.dstack([rgb, np.where(solid, 255, 0).astype(np.uint8)]), 'RGBA')


def save_tmp(nm, a):
    p = 'tmp_' + nm + '.png'                   # blink frames sit on the original (framed) picture:
    Image.fromarray(a.astype(np.uint8)).save(p)  # use the original's frame-removal step
    return p


sheet = Image.new('RGB', (W, H), KEY)
boxes = {}
frames = [(nm, cutout_framed(SRC + n + '-image.jpg')) for nm, n in OLD] + \
         [(nm, cutout_framed(save_tmp(nm, prepare(nm, n))) if nm in ('blink', 'half') else cutout_plain(prepare(nm, n))) for nm, n in NEW]
for i, (nm, cell) in enumerate(frames):
    col, row = i % COLS, i // COLS
    bx, by = GAP + col * (BOX_W + GAP), GAP + row * (BOX_H + GAP)
    ch = round(cell.height * BOX_W / cell.width)
    cell = cell.convert('RGBa').resize((BOX_W, ch), Image.LANCZOS).convert('RGBA')
    rr, gg, bb, aa = cell.split()
    aa = aa.point(lambda v: 255 if v >= 128 else 0)
    sheet.paste(Image.merge('RGB', (rr, gg, bb)), (bx, by + BOX_H - ch), mask=aa)
    boxes[nm] = [round(bx / W, 5), round(by / H, 5), round(BOX_W / W, 5), round(BOX_H / H, 5)]
sheet.save(OUT)
json.dump(boxes, open('boxes.json', 'w'), indent=0)
print('saved', OUT, sheet.size)
for k, v in boxes.items(): print(k, v)
