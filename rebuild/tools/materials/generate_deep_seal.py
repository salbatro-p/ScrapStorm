"""Original opaque pressure vessel panel finish. No fetched assets."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
OUT=Path(sys.argv[1]); OUT.mkdir(parents=True,exist_ok=True)
W,H=512,608
rng=np.random.default_rng(8063)
noise=rng.normal(0,1,(H,W))
# Coherent paint variation from a tiny generated noise field, finely layered.
coarse=Image.fromarray(np.uint8(np.clip(rng.normal(128,35,(20,16)),0,255))).resize((W,H),Image.Resampling.BICUBIC)
coarse=np.asarray(coarse,dtype=np.float32)-128
Y,X=np.indices((H,W))
streak=np.sin(X*.034+coarse*.06)*2.6+np.sin(X*.103)*1.5
base=np.stack((40+coarse*.23+noise*1.8+streak,65+coarse*.34+noise*2.0+streak,63+coarse*.33+noise*2.0+streak),axis=-1)
im=Image.fromarray(np.uint8(np.clip(base,0,255)),'RGB')
d=ImageDraw.Draw(im)
height=Image.new('L',(W,H),128);h=ImageDraw.Draw(height)
def seam(line,weight=2):
    d.line(line,fill=(17,32,35),width=weight)
    h.line(line,fill=84,width=weight)
def frame(box):
    d.rounded_rectangle(box,6,outline=(16,30,32),width=4)
    d.rounded_rectangle((box[0]+5,box[1]+5,box[2]-5,box[3]-5),5,outline=(84,111,104),width=2)
    h.rounded_rectangle(box,6,outline=88,width=4)
    h.rounded_rectangle((box[0]+5,box[1]+5,box[2]-5,box[3]-5),5,outline=158,width=2)
for x in (24,276):
  for y in (22,220,418):
    frame((x,y,x+210,y+165))
    for rx in (x+14,x+196):
      for ry in (y+14,y+151):
        d.ellipse((rx-4,ry-4,rx+4,ry+4),fill=(16,28,29))
        d.ellipse((rx-2,ry-3,rx+2,ry+1),fill=(123,135,118))
        h.ellipse((rx-4,ry-4,rx+4,ry+4),fill=165)
    # small stamped serial line, designed as abstract bar rather than noisy text.
    for j in range(11):
      v=3+(j%4);d.rectangle((x+22+j*8,y+27,x+22+j*8+v,y+33),fill=(82,103,96))
    for j in range(6):
      yy=y+99+j*7
      d.line((x+30,yy,x+95,yy),fill=(32,51,51),width=1)
# aged copper edge, deterministic sparse chips (no high-frequency noisy overlay)
for i in range(110):
    x=int(rng.integers(6,W-6));y=int(rng.integers(5,H-5))
    if rng.random()<.65 and 32<x<W-32:continue
    r=int(rng.integers(1,4));d.ellipse((x-r,y-r,x+r,y+r),fill=(78,63,47));h.ellipse((x-r,y-r,x+r,y+r),fill=112)
im.save(OUT/'deep_seal_albedo.png',optimize=True)
im.resize((256,304),Image.Resampling.LANCZOS).save(OUT/'deep_seal_mobile.png',optimize=True)
Hmap=np.asarray(height.filter(ImageFilter.GaussianBlur(.85)),dtype=float)/255
gy,gx=np.gradient(Hmap);nz=np.ones_like(gx);n=np.stack((-gx*4,-gy*4,nz),axis=-1);n/=np.linalg.norm(n,axis=-1,keepdims=True)
Image.fromarray(np.uint8(np.clip((n*.5+.5)*255,0,255)),'RGB').save(OUT/'deep_seal_normal.png',optimize=True)
rough=np.uint8(np.clip(183+coarse*.35+noise*3,100,240));Image.fromarray(rough,'L').save(OUT/'deep_seal_rough.png',optimize=True)
