"""Generate independent expected engine morph weights from serialized GLB."""
import sys,json,numpy as np
from pathlib import Path
from pack_gauntlet_mobile import read_glb,accessor
src,out=map(Path,sys.argv[1:3]);d,b=read_glb(src);node=next(i for i,n in enumerate(d['nodes'])if 'skin'in n)
count=len(d['meshes'][d['nodes'][node]['mesh']]['primitives'][0]['targets']);res={'count':count,'clips':{}}
for clip in d['animations']:
 c=next(c for c in clip['channels']if c['target']['path']=='weights');s=clip['samplers'][c['sampler']]
 ts=accessor(d,b,s['input']).ravel();w=accessor(d,b,s['output']).reshape(-1,count);rows=[]
 assert np.all(np.diff(ts)>0),clip['name']
 for frac in [0.,.14,.33,.56,.81,.97]:
  t=float(ts[-1]*frac);i=int(np.clip(np.searchsorted(ts,t)-1,0,len(ts)-2));u=float(np.clip((t-ts[i])/max(ts[i+1]-ts[i],1e-10),0,1));rows.append({'time':t,'weights':(w[i]*(1-u)+w[i+1]*u).tolist()})
 res['clips'][clip['name']]=rows
out.write_text(json.dumps(res,indent=2))
