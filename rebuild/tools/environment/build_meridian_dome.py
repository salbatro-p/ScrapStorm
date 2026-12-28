"""Original panoramic archive-dome projection, a fictional celestial chart.
No external imagery. Low contrast, seamless longitude; one texture fetch.
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import json,hashlib,sys
W,H=2048,1024
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
y,x=np.mgrid[0:H,0:W]
u=x/W;v=y/H;theta=u*2*np.pi;phi=(.5-v)*np.pi
t=np.clip(np.sin(phi),0,1)
horizon=np.array([62,56,81],dtype=np.float64);zenith=np.array([20,27,46],dtype=np.float64)
rgb=horizon[None,None,:]*(1-t[...,None]**.68)+zenith[None,None,:]*t[...,None]**.68
# Broad optical fog bands, not a conspicuous nebula or artificial glare.
phase=phi+.095*np.sin(theta*2.0)+.045*np.sin(theta*5.0+.7)
fog=np.exp(-((phase-.28)/.20)**2)*(.55+.45*np.cos(theta-.8)**2)
rgb += fog[...,None]*np.array([6,7,14])
# Below horizon remains the original muted bottom of the artificial dome.
lower=phi<0
rgb[lower]=np.array([34,38,51])+(np.clip(1+phi[lower]/(.5*np.pi),0,1)[:,None])*np.array([28,18,30])
base=Image.fromarray(np.uint8(np.clip(rgb,0,255)),'RGB')
layer=Image.new('L',(W,H));d=ImageDraw.Draw(layer)
rng=np.random.default_rng(0x4D5658)
stars=[]
for i in range(460):
 az=float(rng.uniform(0,1));el=float(rng.uniform(.07,1.12))
 px=int(az*W);py=int((.5-el/np.pi)*H)
 size=float(rng.choice([1.0,1.4,1.8,2.4,3.0],p=[.20,.35,.30,.12,.03]))
 value=int(rng.integers(20,84))
 d.ellipse((px-size,py-size,px+size,py+size),fill=value)
 stars.append((px,py))
# Six hand-authored chart constellations, each spanning its own projected
# hemisphere sector, faint dotted geometry and a few primary archive nodes.
motifs=[[(0,.24),(.017,.31),(.033,.22),(.047,.38)],[(0,.36),(.014,.19),(.032,.25),(.045,.42)],[(0,.21),(.021,.34),(.03,.46),(.047,.36)],[(0,.28),(.018,.45),(.038,.31),(.052,.41)],[(0,.32),(.019,.24),(.034,.39),(.044,.27)],[(0,.25),(.015,.39),(.033,.30),(.054,.47)]]
for k,motif in enumerate(motifs):
 origin=.024+k/6
 pts=[((origin+dx)%1*W,(.5-el/np.pi)*H) for dx,el in motif]
 for a,b in zip(pts,pts[1:]):
  for j in range(0,12,3):
   f=j/12;g=(j+1)/12
   d.line((a[0]+(b[0]-a[0])*f,a[1]+(b[1]-a[1])*f,a[0]+(b[0]-a[0])*g,a[1]+(b[1]-a[1])*g),fill=48,width=3)
 for px,py in pts:
  d.ellipse((px-3.0,py-3.0,px+3.0,py+3.0),fill=135)
  d.ellipse((px-1.3,py-1.3,px+1.3,py+1.3),fill=180)
# Two restrained projected latitude trajectories, width broad enough
# not to produce a one-pixel shimmer in the textured sky.
for j,el in enumerate([.44,.68]):
 pts=[]
 for i in range(W+1):
  az=i/W*2*np.pi
  elev=el+.07*np.sin(az*(2+j)+j*.8)
  pts.append((i,(.5-elev/np.pi)*H))
 d.line(pts,fill=20 if j==0 else 12,width=4)
# Glow only as a pre-baked diffuse gradient, no runtime effects.
blur=np.asarray(layer.filter(ImageFilter.GaussianBlur(3.5)),dtype=float)/255
point=np.asarray(layer,dtype=float)/255
rgb=np.asarray(base,dtype=float)+point[...,None]*np.array([62,72,98])+blur[...,None]*np.array([21,28,38])
master=Image.fromarray(np.uint8(np.clip(rgb,0,255)))
records={}
for name,size in [("meridian_dome_projection.png",(1024,512)),("meridian_dome_projection_quality.png",(2048,1024))]:
 sky=master.resize(size,Image.Resampling.LANCZOS) if size!=master.size else master
 p=out/name;sky.save(p,optimize=True)
 records[name]={"bytes":p.stat().st_size,"pixels":list(size),"sha256":hashlib.sha256(p.read_bytes()).hexdigest()}
(out/'meridian_dome_manifest.json').write_text(json.dumps(records,indent=2)+'\n');print(json.dumps(records))
