"""Original tileable micro-surface relief for Reforge architecture.
Only 512² grayscale-modulated albedo and genuine tangent-space height-derived normals.
No external photos, each procedural pattern belongs to its sector's material language.
"""
from pathlib import Path
from PIL import Image
import numpy as np
from math import pi
R=Path(__file__).resolve().parents[2]/'game/assets/environment/reforge_surfaces';R.mkdir(exist_ok=True)
N=512; yy,xx=np.mgrid[:N,:N];x=xx/N;y=yy/N
names=['iron_city','rust_desert','frost_garden','pressure_deep','edge_of_ship','echolight','folded_harbor','meridian_vault','cinder_gyre','iteration_foundry','orison_array']
def periodic_noise(rng,n):
 field=np.zeros((N,N))
 for k in range(n):
  u,v=rng.integers(1,21,2)
  field+=np.sin(2*pi*(u*x+v*y)+rng.uniform(0,2*pi))/(u*u+v*v)**.32
 return field/max(abs(field).max(),.01)
def line(a,frequency,width):
 d=abs((a*frequency)%1-.5);return np.exp(-d*d/width**2)
for i,name in enumerate(names):
 rng=np.random.default_rng(7+311*i);m=periodic_noise(rng,52);n=periodic_noise(rng,33)
 fine=rng.normal(0,.09,(N,N));p=x+.008*m;q=y+.008*n
 if i==0: # brushed alloy + rail assembly seam, tiny cross-grain marks
  h=.30*m+.15*line(p,82,.027)-.30*line(q,5,.035)+.16*np.sin(2*pi*43*p)
 elif i==1: # tilted sediment and rough sandstone
  h=.52*m+.31*np.sin(2*pi*(5*q+.44*np.sin(2*pi*2*p)))+.15*np.sin(2*pi*(22*q+2*p))
 elif i==2: # fractured frost with faceted relief and long ice striations
  h=.35*m-.43*np.maximum(line(p+q,5,.018),line(p-2*q,4,.02))+.16*line(p,56,.032)
 elif i==3: # pressure vessel dark hammered plates and reinforced seam
  h=.32*m+.12*n-.44*np.maximum(line(p,4,.04),line(q+((x*4)%1>.5)*.12,3,.035))
 elif i==4: # woven orbital radiator foil
  h=.22*m+.31*np.sin(2*pi*18*p)*np.sin(2*pi*18*q)+.12*line(p-q,9,.04)
 elif i==5: # hard crystal veins
  h=.28*m+.28*np.sin(2*pi*(7*p+3*q+m*.16))-.32*np.maximum(line(p+2*q,5,.022),line(p-q,6,.024))
 elif i==6: # ship hull streaks + oxidation scars
  h=.42*m+.21*np.sin(2*pi*(22*p+.8*n))-.31*line(q,4,.023)
 elif i==7: # precision porcelain micro-relief, very shallow joints
  h=.13*m-.24*np.maximum(line(p,3,.018),line(q,3,.018))+.10*np.sin(2*pi*17*(p-q))
 elif i==8: # sintered furnace fins and scale pits
  h=.39*m+.23*n-.24*line(p,13,.045)+.19*np.sin(2*pi*17*q)
 elif i==9: # machine cut tool-path chevrons/drilled wear
  h=.25*m+.26*np.sin(2*pi*18*(p+np.abs((q*2)%1-.5)*.3))-.24*line(q,6,.023)
 else: # acoustic ceramic micro-perforations
  dx=abs((p*15)%1-.5);dy=abs((q*15)%1-.5)
  h=.16*m-.34*np.exp(-(dx*dx+dy*dy)/.025)+.08*n
 h+=fine*.22
 # darken recessed areas using local height, not colour replacement.
 shade=np.clip(.85+.25*h+.08*m,.50,1.)
 pix=(np.repeat(shade[:,:,None],3,axis=2)*255).astype('uint8')
 Image.fromarray(pix,'RGB').save(R/(name+'.png'))
 dx=(np.roll(h,-1,axis=1)-np.roll(h,1,axis=1))*.7
 dy=(np.roll(h,1,axis=0)-np.roll(h,-1,axis=0))*.7
 v=np.stack([-dx,-dy,np.ones_like(dx)],axis=2);v/=np.linalg.norm(v,axis=2,keepdims=True)
 Image.fromarray(np.clip((v*.5+.5)*255,0,255).astype('uint8'),'RGB').save(R/(name+'_normal.png'))
