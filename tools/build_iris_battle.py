# Builds iris_battle.png: the Battle Net fighter as IRIS, in DOUBLE pixel detail (144 x 116 per frame,
# drawn at scale 1, so she is the same size on screen as before but has 4x the pixels).
#  - Body: the PULSE-X poses (same 19 frames, same layout and timing) repainted as her black jacket,
#    dark gloves and boots, with a little teal trim. Buster and sword light is kept.
#  - Head: made from her REAL portrait (pulse_portrait.png), shrunk to pixel art with a dark outline,
#    so the hair, fringe, eyes and mole match. Each move gets a fitting face (calm, smirk, focused, wince).
# The PULSE-X sheet itself is not changed; it is read from battlenet.html.
# Run:  python build_iris_battle.py
import base64, io, json, os
from PIL import Image, ImageFilter
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', 'tensorgrid.html')
PORTRAIT = os.path.join(HERE, '..', 'pulse_portrait.png')
OUT = os.path.join(HERE, '..', 'iris_battle.png')
K = 2                      # detail factor (2 = double)

line = open(GAME, encoding='utf-8').read().split('\n')
A = json.loads(next(l for l in line if l.startswith('const A = {'))[len('const A = '):].rstrip(';'))
sheet = np.array(Image.open(io.BytesIO(base64.b64decode(A['sheet']))).convert('RGBA')).astype(int)
FW, FH, N = A['fw'], A['fh'], sheet.shape[1] // A['fw']
OUTLINE = (12, 13, 30)

# ---------- heads from the portrait ----------
SHEET_W, SHEET_H = 1960, 3344
PIC = {'glance': (0.26531, 0.75299), 'think': (0.7551, 0.50598), 'sad1': (0.26531, 0.50598)}
# She fights toward the right, so her head is turned that way: these pictures have her eyes looking right,
# and turn() shifts her face a little to the right inside her hair (a three-quarter turn).
TURN = {'glance': True, 'think': True, 'sad1': False}      # the hurt flinch can face front
TURN_SHIFT = 0.13                                          # how far the face moves, as a share of head width


def turn(img):
    a = np.array(img)
    h, w = a.shape[:2]
    x = np.arange(w)
    src = np.clip(np.round(x - TURN_SHIFT * w * np.sin(np.pi * x / w)), 0, w - 1).astype(int)
    return Image.fromarray(a[:, src], 'RGBA')
CROP = (40, 112, 400, 560)        # inside one portrait picture: hair top to where the hair ends at the shoulders
CHIN_IN_CROP = 368                # her chin, measured from the top of the crop
HEAD_W = 31                       # head width in (double-detail) pixels


def pixel_head(face):
    port = Image.open(PORTRAIT).convert('RGBA')
    fx, fy = PIC[face]
    ox, oy = round(fx * SHEET_W), round(fy * SHEET_H)
    crop = port.crop((ox + CROP[0], oy + CROP[1], ox + CROP[2], oy + CROP[3]))
    if TURN.get(face):
        crop = turn(crop)
    w = HEAD_W
    h = round(crop.height * w / crop.width)
    small = crop.convert('RGBa').resize((w, h), Image.LANCZOS).convert('RGBA')
    a = np.array(small).astype(int)
    solid = a[..., 3] >= 110
    rgb = a[..., :3].astype(float)
    # punchier pixel-art colours: a little more contrast and saturation
    L = rgb.mean(-1, keepdims=True)
    rgb = np.clip((rgb - L) * 1.25 + (L - 128) * 1.1 + 128, 0, 255)
    q = Image.fromarray(rgb.astype(np.uint8)).quantize(24, method=Image.Quantize.MEDIANCUT).convert('RGB')
    rgb = np.array(q).astype(int)
    out = np.zeros((h + 2, w + 2, 4), int)
    out[1:-1, 1:-1, :3] = rgb
    out[1:-1, 1:-1, 3] = np.where(solid, 255, 0)
    # 1-pixel dark outline around the head
    s = out[..., 3] > 0
    ring = np.zeros_like(s)
    ring[1:, :] |= s[:-1, :]; ring[:-1, :] |= s[1:, :]; ring[:, 1:] |= s[:, :-1]; ring[:, :-1] |= s[:, 1:]
    ring &= ~s
    out[ring, :3] = OUTLINE; out[ring, 3] = 255
    chin = 1 + round(CHIN_IN_CROP * h / crop.height)
    return out, chin


HEADS = {f: pixel_head(f) for f in PIC}
# which face each frame shows (frames: idle 0-3, move 4-6, shoot 7-9, charge 10-12, sword 13-16, hurt 17-18)
FACE_OF = {}
for k, faces in (('idle', 'glance'), ('move', 'glance'), ('shoot', 'glance'), ('charge', 'think'),
                 ('sword', 'think'), ('hurt', 'sad1')):
    for i in A['anims'][k]:
        FACE_OF[i] = faces

HELMET_H = 17          # crest top to chin, in original pixels (the same in every frame)


def find_head(f):
    """Head centre x and chin y in original pixels, from the helmet's top row and the middle of its upper part."""
    rgb, a = f[..., :3], f[..., 3]
    effect = (rgb[..., 1] > 180) & (rgb[..., 2] > 190)
    body = (a > 0) & ~effect
    rows = np.nonzero(body.any(1))[0]
    if not len(rows):
        return None
    top = rows[0]
    ys, xs = np.nonzero(body[top:top + 11])
    return int(round(np.median(xs))), int(top + HELMET_H)


def recolour_body(f):
    rgb = f[..., :3].astype(float)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    L = rgb.mean(-1)
    sat = rgb.max(-1) - rgb.min(-1)
    out = rgb.copy()
    on = f[..., 3] > 0
    effect = (g > 180) & (b > 190)                        # bright buster / sword light: keep
    blue = on & (b > r + 20) & ~effect
    trim = blue & (b > 160) & (g > 110)                    # only the brightest armour edges -> teal trim
    jacket = blue & ~trim                                  # armour -> black jacket (cool charcoal)
    metal = on & ~effect & ~blue & (sat < 40) & (L > 60)   # grey gloves, boot plates -> dark leather
    t = np.clip((L - 100) / 80, 0, 1)[..., None]
    out[trim] = (np.array([22, 150, 140]) * (1 - t) + np.array([95, 220, 205]) * t)[trim]
    j = L[..., None] * np.array([0.62, 0.64, 0.78]) + np.array([16, 18, 28])
    out[jacket] = j[jacket]
    m = L[..., None] * np.array([0.55, 0.55, 0.62]) + np.array([14, 14, 20])
    out[metal] = m[metal]
    f[..., :3] = np.clip(out, 0, 255).astype(int)
    return f


frames = []
for i in range(N):
    f = sheet[:, i * FW:(i + 1) * FW].copy()
    found = find_head(f)
    f = recolour_body(f)
    if found:
        cx, chin = found
        for y in range(0, chin + 1):                       # remove the helmet (keep buster/sword light)
            for x in range(max(0, cx - 8), min(FW, cx + 9)):
                if not (f[y, x, 1] > 180 and f[y, x, 2] > 190):
                    f[y, x, 3] = 0
    big = np.repeat(np.repeat(f, K, axis=0), K, axis=1)    # double detail: every pixel becomes 2 x 2
    if found:
        head, hchin = HEADS[FACE_OF.get(i, 'glance')]
        hh, hw = head.shape[:2]
        x0 = cx * K + K // 2 - hw // 2
        y0 = (chin + 1) * K - hchin
        for yy in range(hh):
            for xx in range(hw):
                if head[yy, xx, 3] and 0 <= y0 + yy < FH * K and 0 <= x0 + xx < FW * K:
                    big[y0 + yy, x0 + xx] = head[yy, xx]
    frames.append(big)
    print('frame %2d head %s face %s' % (i, found, FACE_OF.get(i)))

out = np.concatenate(frames, axis=1).astype(np.uint8)
Image.fromarray(out, 'RGBA').save(OUT)
print('saved', os.path.abspath(OUT), out.shape[1], 'x', out.shape[0], '(frames %d x %d)' % (FW * K, FH * K))
