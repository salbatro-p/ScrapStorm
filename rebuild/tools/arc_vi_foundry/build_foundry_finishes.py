"""Original procedural tile PBR textures for Iteration Foundry.
Authored using fixed seeds; no external textures or logos."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import os
out=Path(os.environ["FOUNDRY_FINISH_OUT"]);out.mkdir(parents=True,exist_ok=True)
N=1024;rng=np.random.default_rng(70128)
Y,X=np.mgrid[0:N,0:N].astype(np.float32)
# Four plates with discontinuous machining grooves, diagonal insert and
# restrained color. Albedo is illumination-free.
grain=rng.normal(0,2.15,(N,N)).astype(np.float32)
brush=1.8*np.sin(Y*.36)+1.3*np.sin(Y*1.21)+.65*np.sin((X+Y)*.095)
base=np.array([83,105,111],np.float32)
albedo=np.clip(base+ (grain+brush)[:,:,None],0,255).astype(np.uint8)
al=Image.fromarray(albedo,'RGB');ad=ImageDraw.Draw(al,'RGB')
height=Image.new('L',(N,N),128);hd=ImageDraw.Draw(height)
rough=Image.new('L',(N,N),174);rd=ImageDraw.Draw(rough)
for y in [0,512]:
 for x in [0,512]:
  # Dark physical expansion joint with a narrow silver bevel and inward inset.
  ad.rectangle((x,y,x+511,y+511),outline=(27,42,48),width=14)
  ad.rectangle((x+15,y+15,x+496,y+496),outline=(101,120,122),width=3)
  ad.rectangle((x+19,y+19,x+492,y+492),outline=(62,80,87),width=2)
  hd.rectangle((x,y,x+511,y+511),outline=84,width=13)
  hd.rectangle((x+15,y+15,x+496,y+496),outline=147,width=4)
  rd.rectangle((x,y,x+511,y+511),outline=215,width=14)
  # Six recessed fasteners per plate. No simulated highlights in albedo.
  for bx,by in [(32,32),(256,32),(480,32),(32,480),(256,480),(480,480)]:
   bx+=x;by+=y
   ad.ellipse((bx-9,by-9,bx+9,by+9),fill=(47,62,67))
   ad.ellipse((bx-6,by-6,bx+6,by+6),fill=(96,117,121))
   ad.line((bx-4,by,bx+4,by),fill=(42,56,62),width=2)
   hd.ellipse((bx-9,by-9,bx+9,by+9),fill=107);hd.ellipse((bx-4,by-4,bx+4,by+4),fill=139)
   rd.ellipse((bx-9,by-9,bx+9,by+9),fill=156)
  # Two narrow graphite inspection grooves, asymmetric layout.
  for k in range(3):
   yy=y+122+k*27 if (x+y)==512 else y+360+k*27
   ad.rounded_rectangle((x+92,yy,x+420,yy+8),radius=4,fill=(50,69,75))
   hd.rounded_rectangle((x+92,yy,x+420,yy+8),radius=4,fill=112)
   rd.rounded_rectangle((x+92,yy,x+420,yy+8),radius=4,fill=192)
# Tiny visible abrasion scratches, seeded. Avoid high-contrast fake grime.
for k in range(1800):
 x=int(rng.integers(25,N-25));y=int(rng.integers(25,N-25));length=int(rng.integers(2,20));delta=int(rng.integers(3,12))
 if (x%512)<22 or (y%512)<22:continue
 c=al.getpixel((x,y));c=tuple(min(255,int(v)+delta) for v in c);ad.line((x,y,x+length,y+int(rng.integers(-2,3))),fill=c,width=1)
al.save(out/'iteration_foundry_albedo.png',optimize=True)
al.resize((512,512),Image.Resampling.LANCZOS).save(out/'iteration_foundry_mobile.png',optimize=True)
rough=rough.filter(ImageFilter.GaussianBlur(.9));rough.save(out/'iteration_foundry_rough.png',optimize=True)
h=np.asarray(height.filter(ImageFilter.GaussianBlur(1.2)),dtype=np.float32)/255.0
dx=(np.roll(h,-1,axis=1)-np.roll(h,1,axis=1))*2.8;dy=(np.roll(h,-1,axis=0)-np.roll(h,1,axis=0))*2.8
n=np.stack([-dx,dy,np.ones_like(dx)],2);n/=np.linalg.norm(n,axis=2,keepdims=True)
Image.fromarray(np.uint8(np.clip(n*.5+.5,0,1)*255),'RGB').save(out/'iteration_foundry_normal.png',optimize=True)
print('Foundry texture set',[(p.name,p.stat().st_size) for p in sorted(out.glob('iteration_foundry*.png'))])
