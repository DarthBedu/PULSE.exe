import numpy as np
from PIL import Image
SKIN=['#f5c5ad','#d88b7c','#a04e51']
OUTFIT=['#5e6173','#3e425d','#302d49','#201c39','#161023']
OUTLINE='#070608'
def rgb(h): return tuple(int(h[i:i+2],16) for i in (1,3,5))
def snap(arr, palette, mask=None):
    pal=np.array([rgb(h) for h in palette],float)
    out=arr.copy()
    ys,xs=np.where(arr[:,:,3]>0) if mask is None else np.where(mask)
    for y,x in zip(ys,xs):
        d=((pal-arr[y,x,:3])**2).sum(1)
        out[y,x,:3]=pal[d.argmin()].astype(np.uint8); out[y,x,3]=255
    return out
def load(p): return np.array(Image.open(p).convert('RGBA'))
def save(a,p): Image.fromarray(a,'RGBA').save(p)
