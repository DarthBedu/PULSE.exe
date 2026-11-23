# Builds pulse_portrait.png (16 pictures, 4 x 4) so every picture has EXACTLY the same skin, hair, ears and jacket.
# How: every picture starts from the original calm picture. Only the face (or only the eyes) is taken from the
# expression picture, its skin tone shifted to match the original, and blended in with soft edges.
# Run:  python build_portrait5.py   (needs Pillow and numpy; source pictures are in SRC)
import json, os
from PIL import Image, ImageFilter
import numpy as np
from build_portrait3 import cutout as cutout_framed, CROP

SRC = 'C:/Users/haika/.claude/uploads/39224751-318d-445f-a918-487277ada3b4/'
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'pulse_portrait.png')
TMP = os.path.join(os.environ.get('TEMP', '.'), 'pulse_portrait_tmp')
BOX_W, BOX_H, GAP = 440, 786, 40
COLS, ROWS = 4, 4
W, H = COLS * (BOX_W + GAP) + GAP, ROWS * (BOX_H + GAP) + GAP
KEY = (255, 0, 255)

# name, source picture, which part to take: 'face' (eyebrows to chin), 'eyes' (eyes and brows only), None (original)
FRAMES = [
    ('neutral0', '32236604', None), ('neutral1', 'b795af46', 'face'), ('happy0', '28b173a6', 'face'), ('happy1', '9077261b', 'face'),
    ('angry0', 'e657510d', 'face'), ('angry1', 'c6742d2a', 'face'), ('blink', '5c808c2b', 'eyes'), ('half', '8b060c9d', 'eyes'),
    ('sad0', '992a1d3d', 'face'), ('sad1', 'c59ab790', 'face'), ('surprised', 'f0193e61', 'face'), ('think', '2bcaf88a', 'eyes'),
    ('smirk', '96951a65', 'face'), ('glance', 'd76d2854', 'face'), ('yawn', '96a04d73', 'face'), ('shy', '424b28aa', 'face'),
]

load = lambda n: np.array(Image.open(SRC + n + '-image.jpg').convert('RGB')).astype(float)
base = load('32236604')
h, w = base.shape[:2]


def soft(mask, blur):
    return np.array(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(blur))) / 255.0


yy, xx = np.mgrid[0:h, 0:w]
FACE = soft(((xx - 290) / 128.0) ** 2 + ((yy - 422) / 128.0) ** 2 <= 1, 10)     # eyebrows to chin
EYES = soft((xx >= 155) & (xx <= 425) & (yy >= 296) & (yy <= 412), 9)           # eyebrows and eyes


def skin_tone(a):
    """Typical skin colour on the nose and chin (never blushed, never covered by hair)."""
    reg = a[380:530, 262:318].reshape(-1, 3)
    return np.median(reg[(reg[:, 0] > 170) & (reg[:, 1] > 130)], axis=0)


def build(src, part):
    if part is None:
        return base
    a = load(src)
    a = np.clip(a + (skin_tone(base) - skin_tone(a)), 0, 255)       # same skin tone as the original
    m = (FACE if part == 'face' else EYES)[..., None]
    return base * (1 - m) + a * m


os.makedirs(TMP, exist_ok=True)
sheet = Image.new('RGB', (W, H), KEY)
boxes = {}
for i, (name, src, part) in enumerate(FRAMES):
    p = os.path.join(TMP, name + '.png')
    Image.fromarray(build(src, part).astype(np.uint8)).save(p)
    cell = cutout_framed(p)                       # removes magenta and the original's silver frame
    col, row = i % COLS, i // COLS
    bx, by = GAP + col * (BOX_W + GAP), GAP + row * (BOX_H + GAP)
    ch = round(cell.height * BOX_W / cell.width)
    cell = cell.convert('RGBa').resize((BOX_W, ch), Image.LANCZOS).convert('RGBA')
    rr, gg, bb, aa = cell.split()
    aa = aa.point(lambda v: 255 if v >= 128 else 0)
    sheet.paste(Image.merge('RGB', (rr, gg, bb)), (bx, by + BOX_H - ch), mask=aa)
    boxes[name] = [round(bx / W, 5), round(by / H, 5), round(BOX_W / W, 5), round(BOX_H / H, 5)]
sheet.save(OUT)
print('saved', os.path.abspath(OUT), sheet.size)
print(json.dumps(boxes))
