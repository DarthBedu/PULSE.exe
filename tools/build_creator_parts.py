# Builds the character creator's "Base" parts from IRIS's pixel model (2026-11-18, 0.9.6).
# Input:  iris_px_south.png (= office/art/incoming/iris-pixel-idle/Idle/rotations/south.png, the boss's PixelLab export,
#         128 x 128, template "mannequin", view "low top-down", front).
# Output: art/creator/body_base.png, outfit_base.png, face_base.png, hair_base.png (128 x 128, transparent, same canvas
#         and feet line as south.png). Stacked in the order body, outfit, face, hair they give south.png back exactly
#         (checked at the end). The sprite has only 20 colours and hair and jacket share the same navy and teal shades,
#         so the split is by colour AND by place (rules below), not by colour alone.
# Usage:  python tools/build_creator_parts.py   (from C:\Work\pulse). parts.json is written by hand, not by this script.
from PIL import Image
import os, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'iris_px_south.png')
OUT = os.path.join(ROOT, 'art', 'creator')
OUTLINE = {(7, 6, 8), (0, 0, 0)}
SKIN = {(245, 197, 173), (216, 139, 124), (160, 78, 81)}
HAIRISH = {(48, 45, 73), (32, 28, 57), (62, 66, 93), (22, 16, 35), (94, 97, 115), (56, 170, 171), (49, 125, 137)}
TIGHTS = {(130, 87, 89), (99, 62, 72), (70, 36, 54)}
EYES = [(52, 36, 5, 3), (62, 36, 4, 3)]          # eye boxes (x, y, w, h): always the face
FACE_X = (50, 67)                                 # the face's columns in the head zone
def in_eyes(x, y): return any(ex <= x < ex + ew and ey <= y < ey + eh for ex, ey, ew, eh in EYES)
def hand(x, y): return (x <= 46 and 72 <= y <= 82) or (x >= 63 and 59 <= y <= 67)
def region(x, y, c):
    if in_eyes(x, y): return 'face'
    if y <= 45:                                   # the head
        if c in HAIRISH: return 'hair'
        return 'face' if FACE_X[0] <= x <= FACE_X[1] else 'hair'
    if y == 46 and c in HAIRISH and not (54 <= x <= 62): return 'hair'     # hair ends beside the collar
    if c in SKIN and y == 67 and 54 <= x <= 62: return 'outfit'          # the belt buckle reuses two skin shades
    if c in SKIN: return 'face' if y <= 47 and 54 <= x <= 62 else 'body'  # neck with the face, hands with the body
    if c in TIGHTS and hand(x, y): return 'body'  # shading of the hands
    return 'outfit'                               # jacket, blouse, skirt, tights, boots
def main():
    im = Image.open(SRC).convert('RGBA'); W, H = im.size; px = im.load()
    assert (W, H) == (128, 128), 'south.png must be 128 x 128'
    lay = {}
    for y in range(H):
        for x in range(W):
            p = px[x, y]
            if p[3] == 0: continue
            if p[3] != 255: sys.exit('half-transparent pixel at %d,%d' % (x, y))
            if p[:3] not in OUTLINE: lay[(x, y)] = region(x, y, p[:3])
    # outline pixels go with the part they border (4 neighbours first, then 8); ties: the upper layer wins
    rank = {'hair': 3, 'face': 2, 'outfit': 1, 'body': 0}
    for y in range(H):
        for x in range(W):
            p = px[x, y]
            if p[3] == 0 or p[:3] not in OUTLINE: continue
            got = None
            for nb in ([(1, 0), (-1, 0), (0, 1), (0, -1)], [(1, 1), (1, -1), (-1, 1), (-1, -1)]):
                cnt = {}
                for dx, dy in nb:
                    q = (x + dx, y + dy)
                    if q in lay and px[q][:3] not in OUTLINE: cnt[lay[q]] = cnt.get(lay[q], 0) + 1
                if cnt: got = max(cnt, key=lambda k: (cnt[k], rank[k])); break
            lay[(x, y)] = got or ('hair' if y <= 46 else 'outfit')   # a lone outline pixel
    os.makedirs(OUT, exist_ok=True)
    parts = {k: Image.new('RGBA', (W, H), (0, 0, 0, 0)) for k in rank}
    for (x, y), k in lay.items(): parts[k].putpixel((x, y), px[x, y])
    for k, p in parts.items(): p.save(os.path.join(OUT, k + '_base.png'))
    # check: stacked in order they give the original back, pixel for pixel
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    for k in ['body', 'outfit', 'face', 'hair']: out.alpha_composite(parts[k])
    same = out.tobytes() == im.tobytes()
    print('parts:', {k: sum(1 for v in lay.values() if v == k) for k in rank}, 'rebuilds south.png exactly:', same)
    if not same: sys.exit(1)
main()
