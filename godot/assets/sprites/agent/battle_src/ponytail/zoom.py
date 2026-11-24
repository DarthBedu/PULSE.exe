import os, sys
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(H, '..', '..', 'battle')
FW, FH = 149, 133
frames = [int(a) for a in sys.argv[1:]]
bald = Image.open(os.path.join(OUT, 'base_f_combat_bald.png')).convert('RGBA')
hair = Image.open(os.path.join(OUT, 'hair_ponytail_f_combat.png')).convert('RGBA')
S, W, Hh = 6, 70, 60
sheet = Image.new('RGBA', (W * S * 4, Hh * S * ((len(frames) + 3) // 4)), (24, 24, 36, 255))
for n, i in enumerate(frames):
    f = bald.crop((i * FW, 0, (i + 1) * FW, FH)); f.alpha_composite(hair.crop((i * FW, 0, (i + 1) * FW, FH)))
    bb = f.getbbox()
    c = f.crop((max(0, bb[0] - 2), max(0, bb[1] - 2), max(0, bb[0] - 2) + W, max(0, bb[1] - 2) + Hh)).resize((W * S, Hh * S), Image.NEAREST)
    sheet.alpha_composite(c, ((n % 4) * W * S, (n // 4) * Hh * S))
sheet.convert('RGB').save(os.path.join(H, 'zoom.png'))
