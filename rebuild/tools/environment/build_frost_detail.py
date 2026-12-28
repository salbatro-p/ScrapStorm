"""Original procedural periodic ice detail mask, no external assets."""
import argparse
import numpy as np
from PIL import Image
from pathlib import Path
N=768
rng=np.random.default_rng(728114)
x,y=np.meshgrid((np.arange(N,dtype=np.float32)+.5)/N,(np.arange(N,dtype=np.float32)+.5)/N)
# Periodic value-noise layers (no hard tile boundary).
def noise(n):
 v=rng.random((n,n),dtype=np.float32);u=x*n;w=y*n
 a=np.floor(u).astype(int);b=np.floor(w).astype(int);fu=u-a;fv=w-b
 fu=fu*fu*(3-2*fu);fv=fv*fv*(3-2*fv)
 return (v[b%n,a%n]*(1-fu)+v[b%n,(a+1)%n]*fu)*(1-fv)+(v[(b+1)%n,a%n]*(1-fu)+v[(b+1)%n,(a+1)%n]*fu)*fv
# Distort periodic Voronoi field for fractured layered ice.
distortion_x=(noise(8)-.5)*.055
distortion_y=(noise(9)-.5)*.055
u=(x+distortion_x)*5;w=(y+distortion_y)*5
sites=rng.uniform(.18,.82,(5,5,2)).astype(np.float32)
cx=np.floor(u).astype(int);cy=np.floor(w).astype(int)
first=np.ones_like(u)*10;second=first.copy()
for dy in [-1,0,1]:
 for dx in [-1,0,1]:
  sx=cx+dx;sy=cy+dy
  px=sx+sites[sy%5,sx%5,0];py=sy+sites[sy%5,sx%5,1]
  d=(u-px)**2+(w-py)**2
  second=np.minimum(second,np.maximum(first,d));first=np.minimum(first,d)
border=np.maximum(0,np.sqrt(second)-np.sqrt(first))
# Crack + glint separated channels; hold just below high-contrast readability.
crack=np.clip((.026-border)/.022,0,1)
rim=np.clip(1-np.abs(border-.037)/.020,0,1)
micro=noise(191)
wear=np.clip(.17+.38*noise(5)+.25*noise(17)+.14*noise(63)+.12*micro+np.maximum(micro-.76,0)*.18,0,1)
# Fine frost arcs, subtle cloudy material, channel masks not sRGB.
mask=np.round(np.stack([wear,crack,rim],axis=2)*255).astype(np.uint8)
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--output',type=Path,default=Path(__file__).resolve().parents[2]/'game/assets/environment/frost_detail_mask.png')
out=parser.parse_args().output
out.parent.mkdir(parents=True,exist_ok=True)
Image.fromarray(mask,'RGB').save(out,optimize=True)
print(out, out.stat().st_size, mask.shape)
