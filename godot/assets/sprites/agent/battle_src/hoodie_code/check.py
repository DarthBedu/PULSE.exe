import os, sys
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(H, '..', 'hairlayer')
frames = [int(a) for a in sys.argv[1:]]
S = 5
W, Hh = 70, 80
sheet = Image.new('RGBA', (W * S * 2 * 4, Hh * S * ((len(frames) + 3) // 4)), (24, 24, 36, 255))
sys.path.insert(0, H)
for n, i in enumerate(frames):
    ho = Image.open(os.path.join(H, 'hoodie_%02d.png' % i)).convert('RGBA')
    hair = Image.open(os.path.join(B, 'hair_%02d.png' % i)).convert('RGBA')
    bb = ho.getbbox()
    # crop around the head: use topmost skin-ish area = bbox top-left region
    x0 = max(0, bb[0] - 2); y0 = max(0, bb[1] - 2)
    full = ho.copy(); full.alpha_composite(hair)
    fb = full.getbbox()
    x0 = max(0, fb[0] - 2); y0 = max(0, fb[1] - 2)
    for k, im in enumerate((ho, full)):
        c = im.crop((x0, y0, x0 + W, y0 + Hh)).resize((W * S, Hh * S), Image.NEAREST)
        sheet.alpha_composite(c, (((n % 4) * 2 + k) * W * S, (n // 4) * Hh * S))
sheet.convert('RGB').save(os.path.join(H, 'check.png'))
