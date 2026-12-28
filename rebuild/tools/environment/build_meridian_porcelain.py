"""Original seamless archival porcelain set. Deterministic height-derived maps.
Target: 512-square mobile texture footprint, stronger mid-scale crafted features
rather than increasing geometry or drawing another layer. No external artwork.
"""
import numpy as np
from PIL import Image,ImageDraw
from pathlib import Path
import hashlib,json,sys
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
N=1024; yy,xx=np.mgrid[0:N,0:N].astype(np.float32)/N
rng=np.random.default_rng(1913)
n=np.zeros((N,N),dtype=np.float32)
for f,amp in [(1,.32),(2,.23),(4,.17),(8,.10),(17,.065),(31,.035),(67,.025)]:
 phase=float(rng.uniform(0,2*np.pi));n+=amp*np.sin((xx*(f+1)+yy*f)*2*np.pi+phase)
 phase=float(rng.uniform(0,2*np.pi));n+=amp*.62*np.cos((xx*f-yy*(f+1))*2*np.pi+phase)
n/=max(1e-4,float(abs(n).max()))
# Four 2 m slabs across the existing four-meter repeat. Their staggered
# chamfered corners leave a readable diagonal join, not a navigational arrow.
lx=(xx*2)%1;ly=(yy*2)%1;quad=(np.floor(xx*2)+np.floor(yy*2))%2
edge=np.minimum.reduce([lx,ly,1-lx,1-ly])
chamfer=np.minimum.reduce([lx+ly,1-lx+ly,lx+1-ly,2-lx-ly])*.707
distance=np.minimum(edge,chamfer-.023)
inner=np.clip((distance-.009)/.027,0,1)
bevel=np.exp(-((distance-.027)/.014)**2)
# Recessed narrow seam, softer porcelain edges, layered mineral glaze.
slab=np.stack([178+7*quad+13*n,184+6*quad+14*n,194+5*quad+15*n],axis=2)
joint=np.stack([159+9*n,164+10*n,175+11*n],axis=2)
rgb=joint*(1-inner[...,None])+slab*inner[...,None]
rgb+=bevel[...,None]*np.array([5,5,4],dtype=np.float32)
# Two shallow geometric score lines along the slab's cut corners. Deliberately
# low contrast, not a colored traversal guide. Pattern orientation alternates.
diag=np.where(quad>0,lx+ly,1-lx+ly)
score=(np.exp(-((diag-.20)/.008)**2)+np.exp(-((diag-1.80)/.008)**2))*inner
rgb-=score[...,None]*np.array([8,7,6],dtype=np.float32)
# Narrow inset metal bands on the slab boundary, age variegation.
metal=np.exp(-((distance-.066)/.008)**2)*inner*.13
rgb=rgb*(1-metal[...,None])+np.array([146,132,113],dtype=np.float32)*metal[...,None]
# Paired maker dimples close to selected corners; small enough to be read from
# nearby, but disappear in the mip at distance, no bright game markers.
stud=np.zeros_like(lx)
for x0,y0 in [(.095,.075),(.075,.095),(.905,.925),(.925,.905)]:
 stud+=np.exp(-(((lx-x0)**2+(ly-y0)**2)/.0035**2))
rgb-=stud[...,None]*np.array([36,30,23],dtype=np.float32)
# Consistent normal derivative and roughness, same 512 dimensions as predecessor.
height=.015*inner+.002*bevel-.002*score-.0015*metal-.003*stud+.0025*n
dx=(np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*N/2
dy=(np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*N/2
normal=np.stack([-dx*.09,-dy*.09,np.ones_like(dx)],axis=2)
normal/=np.maximum(np.linalg.norm(normal,axis=2,keepdims=True),1e-6)
rough=np.clip(.83-.14*inner-.13*metal+.03*n,0,1)
maps={"meridian_archival_albedo.png":np.clip(rgb,0,255),"meridian_archival_normal.png":np.clip((normal*.5+.5)*255,0,255),"meridian_archival_rough.png":np.clip(rough*255,0,255)}
manifest={}
for name,data in maps.items():
 im=Image.fromarray(np.rint(data).astype(np.uint8));im=im.resize((512,512),Image.Resampling.LANCZOS);p=out/name;im.save(p,optimize=True)
 manifest[name]={"sha256":hashlib.sha256(p.read_bytes()).hexdigest(),"pixels":[512,512],"bytes":p.stat().st_size}
(out/'meridian_archival_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print(json.dumps(manifest,indent=2))
