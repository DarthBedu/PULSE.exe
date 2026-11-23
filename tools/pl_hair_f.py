import sys
sys.path.insert(0, 'tools')
from pl_snap import *
import numpy as np
from PIL import Image
S = 'C:/Users/haika/.gemini/antigravity/brain/38174ddc-e0e7-48cf-ac9e-77398c9e155d/.system_generated/steps/'
step = sys.argv[1]; outname = sys.argv[2]
inp = load('office/art/incoming/pl/body_f_face_crop.png').astype(int)
out = load(S + step + '/media_0.png').astype(int)
ch = (np.abs(inp - out).sum(2) > 0)
pal = np.array([rgb(h) for h in OUTFIT + [OUTLINE]], float)   # hair ramp + outline
a = np.zeros((128, 128, 4), np.uint8)
for y, x in zip(*np.where(ch)):
    p = out[y, x]
    if p[3] == 0: continue
    d = ((pal - p[:3]) ** 2).sum(1); c = pal[d.argmin()].astype(np.uint8)
    a[y + 4, x + 26] = [c[0], c[1], c[2], 255]
Image.fromarray(a).save(outname)
b = Image.open('art/creator/pl_body_f.png').convert('RGBA'); f = Image.open('art/creator/pl_face_f_calm.png').convert('RGBA'); h = Image.open(outname).convert('RGBA')
c = b.copy(); c.alpha_composite(f); c.alpha_composite(h)
x = c.crop((38, 12, 82, 56)).resize((330, 330), Image.NEAREST)
x.save(outname.replace('.png', '_preview.png'))
print(ch.sum())
