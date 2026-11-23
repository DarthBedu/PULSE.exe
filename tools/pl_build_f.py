import sys, json
sys.path.insert(0,'tools')
from pl_snap import *
import numpy as np
from PIL import Image
S='C:/Users/haika/.gemini/antigravity/brain/38174ddc-e0e7-48cf-ac9e-77398c9e155d/.system_generated/steps/'
ACCENT=['#38aaab','#317d89']
EYE='#32a079'
headIn=load('office/art/incoming/pl/body_f_head_crop.png').astype(int)
headOut=load(S+'2988/media_0.png').astype(int)
outIn=load('office/art/incoming/pl/body_f_outfit_crop.png').astype(int)
outOut=load(S+'2989/media_0.png').astype(int)
def place(mask, src, off, snapfn):
    a=np.zeros((128,128,4),np.uint8)
    for y,x in zip(*np.where(mask)):
        a[y+off[1],x+off[0]]=snapfn(src[y,x])
    return a
pal=np.array([rgb(h) for h in SKIN+OUTFIT+[OUTLINE]],float)
def snapc(p):
    d=((pal-p[:3])**2).sum(1); c=pal[d.argmin()].astype(np.uint8); return [c[0],c[1],c[2],255]
def isgreen(p): return p[1]>p[0]+15 and p[1]>p[2]+5
# ---- head split (same rules as the approved test) ----
ch=(np.abs(headIn-headOut).sum(2)>0)
H,W=ch.shape
isHair=np.zeros((H,W),bool)
for y in range(H):
  for x in range(W):
    R,G,B,A=headOut[y,x]; isHair[y,x]=A>0 and B>=R and R<110 and not isgreen(headOut[y,x])
inbox=np.zeros((H,W),bool)
for (x0,x1) in [(23,31),(33,40)]: inbox[30:36,x0:x1+1]=True
region=np.zeros((H,W),bool); region[30:41,24:41]=True
face=ch&(inbox|(region&~isHair)); hair=ch&~face
# main iris green -> eye ramp colour so eye-colour choice works
from collections import Counter
greens=Counter(tuple(headOut[y,x,:3]) for y,x in zip(*np.where(face)) if isgreen(headOut[y,x]))
main=greens.most_common(1)[0][0]; print('main iris',main,greens.most_common(3))
def facefn(p):
    if isgreen(p):
        if tuple(p[:3])==main: c=rgb(EYE); return [c[0],c[1],c[2],255]
        return [p[0],p[1],p[2],255]
    return snapc(p)
Image.fromarray(place(face,headOut,(26,4),facefn)).save('art/creator/pl_face_f_calm.png')
Image.fromarray(place(hair,headOut,(26,4),snapc)).save('art/creator/pl_hair_f_bob.png')
# eye boxes (green + lash rows) in 128 coords
gm=np.array([[isgreen(headOut[y,x]) and face[y,x] for x in range(W)] for y in range(H)])
eyes=[]
for x0,x1 in [(23,31),(33,40)]:
    ys,xs=np.where(gm[:,x0:x1+1]); 
    eyes.append([int(xs.min()+x0+26),int(ys.min()+4-1),int(xs.max()-xs.min()+1),int(ys.max()-ys.min()+2)])
print('eyes',eyes)
json.dump({'eyes':eyes,'lashRow':eyes[0][1]+1},open('office/art/incoming/pl/face_f_meta.json','w'))
# ---- outfit ----
och=(np.abs(outIn-outOut).sum(2)>0)
# fill 1-2px skin gaps fully enclosed by outfit pixels
from collections import Counter as _C
for _ in range(2):
    add=[]
    for y in range(24,95):
        for x in range(1,95):
            if och[y,x]: continue
            nb=[(y+dy,x+dx) for dy in(-1,0,1) for dx in(-1,0,1) if (dy or dx)]
            n=[q for q in nb if och[q]]
            if len(n)>=5 and outIn[y,x,3]>0:
                c=_C(tuple(outOut[q][:3]) for q in n).most_common(1)[0][0]
                add.append((y,x,c))
    for y,x,c in add:
        och[y,x]=True; outOut[y,x,:3]=c; outOut[y,x,3]=255
pal2=np.array([rgb(h) for h in OUTFIT+ACCENT+[OUTLINE]],float)
def snapo(p):
    d=((pal2-p[:3])**2).sum(1); c=pal2[d.argmin()].astype(np.uint8); return [c[0],c[1],c[2],255]
Image.fromarray(place(och,outOut,(16,22),snapo)).save('art/creator/pl_outfit_f_combat.png')
Image.fromarray(load('office/art/incoming/pl/body_f.png')).save('art/creator/pl_body_f.png')
print('face',face.sum(),'hair',hair.sum(),'outfit',och.sum())
