import os
from collections import Counter
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__))
src = Image.open(os.path.join(H, '..', 'base', 'base_strip.png')).convert('RGBA')
game = Image.open(os.path.join(H, '..', '..', 'battle', 'base_f_combat_long.png')).convert('RGBA')
print(src.size, game.size)
sp, gp = src.load(), game.load()
add, chg = Counter(), Counter()
na = nc = 0
for y in range(src.size[1]):
    for x in range(src.size[0]):
        a, b = sp[x, y], gp[x, y]
        if a == b:
            continue
        if a[3] == 0 and b[3] > 0:
            add[b] += 1; na += 1
        elif a[3] > 0:
            chg[(a[:3], b[:3])] += 1; nc += 1
print('added opaque px', na, add.most_common(6))
print('changed px', nc, chg.most_common(6))
