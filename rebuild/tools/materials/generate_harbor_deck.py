"""Original, repeatable 4m steel-ceramic dock tile. No external images."""
from pathlib import Path
import numpy as np
from PIL import Image
import argparse
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def bake(out):
 out.mkdir(parents=True,exist_ok=True);n=512
 yy,xx=np.mgrid[:n,:n];u=xx/n;v=yy/n
 rng=np.random.default_rng(63015)
 noise=np.zeros((n,n),dtype=np.float32)
 for scale,amp in [(1,1.0),(3,.55),(7,.30),(13,.13),(27,.07)]:
  for _ in range(5):
   kx,ky=rng.integers(1,scale+2,size=2)
   noise+=amp*np.sin(2*np.pi*(kx*u+ky*v)+rng.uniform(0,2*np.pi))
 noise/=max(abs(noise.min()),abs(noise.max()))
 fine=rng.normal(0,1.8,(n,n))
 # staggered plates, horizontal service seam every 2m
 band=yy//256
 lx=np.mod(xx+(band%2)*128,256)
 ly=np.mod(yy,256)
 dx=np.minimum(lx,256-lx);dy=np.minimum(ly,256-ly)
 edge=np.minimum(dx,dy)
 seam=1-smooth(1.5,4.3,edge)
 bevel=smooth(2.5,5.5,edge)*(1-smooth(5.5,9.5,edge))
 corner_x=np.minimum(abs(lx-17),abs(lx-239))
 corner_y=np.minimum(abs(ly-17),abs(ly-239))
 d=np.hypot(corner_x,corner_y);rivet=1-smooth(3.6,6.1,d)
 rivet_edge=smooth(4.9,6.5,d)*(1-smooth(6.5,8.5,d))
 rust=(1-smooth(8,25,edge))*smooth(.02,.6,noise)*.28
 patch=.55*noise+(.15*np.sin(2*np.pi*v*17+1.6*np.sin(2*np.pi*u*5)))
 luminance=8*patch+fine-24*seam+8*bevel+10*rivet-9*rivet_edge
 rgb=np.array([68,94,92])[None,None,:]+luminance[...,None]
 rgb=rgb*(1-rust[...,None])+np.array([126,83,58])*rust[...,None]
 # original brushed machining scratches, fine enough not to fight HUD.
 scratch=(1-smooth(.0,.075,abs(np.sin(2*np.pi*(u*67+v*2)))))*smooth(.45,.74,noise)*2.0
 rgb+=scratch[...,None]
 h=.045*noise-.62*seam+.22*bevel+.27*rivet-.10*rivet_edge
 gx=(np.roll(h,-1,axis=1)-np.roll(h,1,axis=1))*.68
 gy=(np.roll(h,-1,axis=0)-np.roll(h,1,axis=0))*.68
 normal=np.stack([-gx,-gy,np.ones_like(h)],-1);normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
 rough=np.clip(183+noise*22+seam*31-rivet*32-rust*36,0,255)
 Image.fromarray(np.clip(rgb,0,255).astype('uint8')).save(out/'harbor_deck_albedo.png',optimize=True)
 Image.fromarray(np.clip((normal*.5+.5)*255,0,255).astype('uint8')).save(out/'harbor_deck_normal.png',optimize=True)
 Image.fromarray(rough.astype('uint8')).save(out/'harbor_deck_rough.png',optimize=True)
if __name__=='__main__':
 a=argparse.ArgumentParser();a.add_argument('--out',type=Path,default=Path(__file__).resolve().parents[2]/'game/assets/environment/finishes');bake(a.parse_args().out)
