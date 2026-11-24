import os, sys
from PIL import Image, ImageDraw
H = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(H, '..', 'hairlayer')
i = int(sys.argv[1]) if len(sys.argv) > 1 else 0
bald = Image.open(os.path.join(B, 'bald_%02d.png' % i)).convert('RGBA')
hair = Image.open(os.path.join(B, 'hair_%02d.png' % i)).convert('RGBA')
box = (50, 40, 100, 124)
S = 12
def crop(im):
    return im.crop(box).resize(((box[2]-box[0])*S, (box[3]-box[1])*S), Image.NEAREST)
sheet = Image.new('RGBA', ((box[2]-box[0])*S*2+20, (box[3]-box[1])*S), (24, 24, 36, 255))
a = crop(bald)
c = bald.copy(); c.alpha_composite(hair)
sheet.alpha_composite(a, (0, 0)); sheet.alpha_composite(crop(c), ((box[2]-box[0])*S+20, 0))
d = ImageDraw.Draw(sheet)
for x in range(box[0], box[2], 5):
    d.line([((x-box[0])*S, 0), ((x-box[0])*S, 6)], fill=(255,255,0,255))
    d.text(((x-box[0])*S+2, 6), str(x), fill=(255,255,0,255))
for y in range(box[1], box[3], 5):
    d.line([(0, (y-box[1])*S), (6, (y-box[1])*S)], fill=(255,255,0,255))
    d.text((8, (y-box[1])*S-4), str(y), fill=(255,255,0,255))
sheet.convert('RGB').save(os.path.join(H, 'zoom_%02d.png' % i))
