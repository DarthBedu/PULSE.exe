import os, sys
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(H, '..', '..', 'battle')
FW, FH, S = 149, 133, 5
fr = [int(a) for a in sys.argv[1:]] or [0, 9, 12, 17]
b = Image.open(os.path.join(OUT, 'base_f_coat_bald.png')).convert('RGBA')
h = Image.open(os.path.join(OUT, 'hair_ponytail_f_coat.png')).convert('RGBA')
sheet = Image.new('RGBA', (len(fr) * 90 * S, 110 * S), (18, 18, 28, 255))
for n, i in enumerate(fr):
    f = b.crop((i * FW, 0, (i + 1) * FW, FH)); f.alpha_composite(h.crop((i * FW, 0, (i + 1) * FW, FH)))
    f = f.crop((30, 20, 120, 130)).resize((90 * S, 110 * S), Image.NEAREST)
    sheet.alpha_composite(f, (n * 90 * S, 0))
sheet.convert('RGB').save(os.path.join(H, 'zoom.png'))
