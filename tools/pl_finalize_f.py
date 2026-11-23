"""Finalise the female PixelLab set: copy chosen hair, shift all layers -5px so the head centre matches the other bodies, update manifest."""
import json, shutil, sys
import numpy as np
from PIL import Image
DX = -5
shutil.copyfile('office/art/incoming/pl/hair_f_A.png', 'art/creator/pl_hair_f_bob.png')
for n in ['pl_body_f', 'pl_face_f_calm', 'pl_hair_f_bob', 'pl_outfit_f_combat']:
    p = f'art/creator/{n}.png'
    a = np.array(Image.open(p).convert('RGBA'))
    xs = np.where(a[:, :, 3].any(0))[0]
    assert xs.min() + DX >= 0 and xs.max() + DX < 128, n
    b = np.zeros_like(a)
    if DX < 0: b[:, :DX] = a[:, -DX:]
    else: b[:, DX:] = a[:, :-DX]
    Image.fromarray(b).save(p)
    print(n, 'x', xs.min(), xs.max(), '->', xs.min() + DX, xs.max() + DX)
meta = json.load(open('office/art/incoming/pl/face_f_meta.json'))
eyes = [[e[0] + DX, e[1], e[2], e[3]] for e in meta['eyes']]
m = json.load(open('art/creator/parts.json', encoding='utf-8'))
face = [f for f in m['parts']['face'] if f['id'] == 'pl_calm'][0]
face['eyes'] = eyes; face['lashRow'] = meta['lashRow']
cx = 64 + DX
face['mouths'] = [[[cx - 1, 42, 3, 1, 'skin:2'], [cx, 43, 1, 1, 'skin:1']],
                  [[cx - 2, 42, 5, 1, '#633e48'], [cx - 1, 43, 3, 1, '#4a2533']]]
json.dump(m, open('art/creator/parts.json', 'w', encoding='utf-8'), indent=2, ensure_ascii=False)
print('eyes', eyes, 'mouth centre x', cx)
