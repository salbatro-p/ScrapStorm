"""Original tiled ash-steel finish for Cinder Gyre (no third-party assets)."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter
import numpy as np,sys
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
n=512;rng=np.random.default_rng(9263)
yy,xx=np.indices((n,n));coarse=np.asarray(Image.fromarray(np.uint8(np.clip(rng.normal(124,22,(24,24)),0,255))).resize((n,n),Image.Resampling.BICUBIC),dtype=float)-124
noise=rng.normal(0,2.5,(n,n));brush=3*np.sin(xx*.17+coarse*.09)+1.5*np.sin(yy*.38)
v=147+coarse*.65+noise+brush
al=np.stack((v*1.03,v*.94,v*.86),axis=-1)
im=Image.fromarray(np.uint8(np.clip(al,0,255)));d=ImageDraw.Draw(im)
height=Image.new("L",(n,n),128);h=ImageDraw.Draw(height)
# repeated plated segments, seams and rivets
for y in range(0,n,128):
 for x in range(0,n,256):
  d.rectangle((x+2,y+2,x+253,y+125),outline=(73,65,62),width=3)
  d.line((x+7,y+8,x+249,y+8),fill=(171,155,137),width=2)
  h.rectangle((x+2,y+2,x+253,y+125),outline=82,width=3)
  h.line((x+7,y+8,x+249,y+8),fill=171,width=2)
  for px in (x+13,x+242):
   for py in (y+16,y+111):
    d.ellipse((px-3,py-3,px+3,py+3),fill=(94,84,75));h.ellipse((px-3,py-3,px+3,py+3),fill=160)
im.save(out/'cinder_gyre_albedo.png',optimize=True)
# Separate mobile finish: keep low frequencies and legible plate joints,
# not tiny brushed-metal grain that shimmers at a grazing viewing angle.
m=256
field=np.asarray(Image.fromarray(np.uint8(np.clip(147+coarse*.36,0,255))).resize((m,m),Image.Resampling.LANCZOS),dtype=float)
mobile=Image.fromarray(np.uint8(np.clip(np.stack((field*1.03,field*.94,field*.86),axis=-1),0,255)))
md=ImageDraw.Draw(mobile)
for y in range(0,m,64):
 for x in range(0,m,128):
  md.rectangle((x+1,y+1,x+126,y+62),outline=(104,93,83),width=2)
  md.line((x+4,y+4,x+123,y+4),fill=(159,145,128),width=2)
  for px in (x+7,x+120):
   for py in (y+8,y+55):
    md.ellipse((px-2,py-2,px+2,py+2),fill=(119,105,93))
mobile.save(out/'cinder_gyre_mobile.png',optimize=True)
a=np.asarray(height.filter(ImageFilter.GaussianBlur(.65)),dtype=float)/255;gy,gx=np.gradient(a)
normal=np.stack((-gx*3,-gy*3,np.ones_like(gx)),axis=-1);normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
Image.fromarray(np.uint8(np.clip((normal*.5+.5)*255,0,255))).save(out/'cinder_gyre_normal.png',optimize=True)
Image.fromarray(np.uint8(np.clip(184+coarse*.5+noise,120,235))).save(out/'cinder_gyre_rough.png',optimize=True)
