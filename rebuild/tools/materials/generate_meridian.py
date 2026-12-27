"""Original seamless porcelain/obsidian material family for Meridian Vault."""
from pathlib import Path
import numpy as np
from PIL import Image
import hashlib,json
ROOT=Path(__file__).resolve().parents[2]/"game/assets/environment/finishes"
N=512
q=np.arange(N)/N
x,y=np.meshgrid(q,q)
rng=np.random.default_rng(810417)
# Periodic multi-scale mineral grain; avoid visible tiled random seams.
noise=np.zeros((N,N))
for f in [3,7,13,31,61,109]:
 for _ in range(6):
  a,b=rng.integers(-f,f+1,2)
  if a==b==0: a=1
  noise+=np.sin(2*np.pi*(a*x+b*y)+rng.uniform(0,2*np.pi))/(f**.65*6)
noise/=np.std(noise)
grain=np.clip(.025*noise,-.07,.07)
# Offset octagonal seams and fine oblique etchings, rest of field smooth.
u=np.mod(x+np.floor(y*2)*.25,.5)
v=np.mod(y,.5)
edge=np.minimum(np.minimum(u,.5-u),np.minimum(v,.5-v))
diagonal=np.minimum(np.abs(u+v-.075),np.abs((.5-u)+(.5-v)-.075))
seams=np.exp(-((edge/.007)**2))*.14+np.exp(-((diagonal/.005)**2))*.08
engrave=np.exp(-((np.abs(np.mod(x+y*.5,.125)-.0625)/.0025)**2))*.045
h=.78+grain*.5-seams-engrave
# Smoky mineral variation, darker ceramic panels, subtle bronze engraving.
panel=np.where((np.floor(y*2)+np.floor((x+np.floor(y*2)*.25)*2))%2==0,.045,-.028)
base=.73+grain*1.08+panel-seams*.62-engrave*.30
bronze=np.clip(engrave/.045,0,1)*.05
rgb=np.stack([base*.96+bronze,base*.965+bronze*.45,base*1.02-bronze*.28],axis=-1)
dy=(np.roll(h,-1,axis=0)-np.roll(h,1,axis=0))*2.4
dx=(np.roll(h,-1,axis=1)-np.roll(h,1,axis=1))*2.4
normal=np.stack([-dx,-dy,np.ones_like(h)],axis=-1);normal/=np.linalg.norm(normal,axis=2,keepdims=True)
rough=np.clip(.76+grain*1.4+seams*.22,0,1)
outputs={}
for name,arr in [("albedo",rgb),("normal",normal*.5+.5),("rough",rough)]:
 p=ROOT/("meridian_vault_"+name+".png")
 Image.fromarray(np.rint(np.clip(arr,0,1)*255).astype("uint8")).save(p,optimize=True)
 outputs[p.name]={"sha256":hashlib.sha256(p.read_bytes()).hexdigest(),"pixels":[N,N],"bytes":p.stat().st_size}
(ROOT/"meridian_material_manifest.json").write_text(json.dumps(outputs,indent=2)+"\n")
print(json.dumps(outputs,indent=2))
