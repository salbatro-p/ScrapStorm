"""CPU evaluation of actual exported glTF skin and exact original animation
samples; quantitative edge strain, not runtime/visual acceptance."""
import sys,json,numpy as np
from pathlib import Path
from pack_gauntlet_mobile import read_glb,accessor
src,out=map(Path,sys.argv[1:3]);d,b=read_glb(src);nodes=d['nodes'];parent={c:i for i,n in enumerate(nodes)for c in n.get('children',[])}
skin=d['skins'][0];mesh=d['meshes'][next(n['mesh'] for n in nodes if 'skin'in n)]['primitives'][0];a=mesh['attributes']
P=accessor(d,b,a['POSITION']).astype(float);J=accessor(d,b,a['JOINTS_0']).astype(int);W=accessor(d,b,a['WEIGHTS_0']).astype(float)
F=accessor(d,b,mesh['indices']).reshape(-1,3);ed=np.unique(np.sort(np.concatenate((F[:,[0,1]],F[:,[1,2]],F[:,[0,2]])),axis=1),axis=0)
base=np.linalg.norm(P[ed[:,0]]-P[ed[:,1]],axis=1);mask=base>1e-6;ed=ed[mask];base=base[mask]
acc=d['accessors'][skin['inverseBindMatrices']];view=d['bufferViews'][acc['bufferView']];inv=np.frombuffer(b,dtype='<f4',count=acc['count']*16,offset=view.get('byteOffset',0)+acc.get('byteOffset',0)).reshape(-1,4,4).transpose(0,2,1)
h=np.column_stack((P,np.ones(len(P))))
def qrot(q):
 x,y,z,w=q/np.linalg.norm(q);return np.array([[1-2*y*y-2*z*z,2*x*y-2*z*w,2*x*z+2*y*w],[2*x*y+2*z*w,1-2*x*x-2*z*z,2*y*z-2*x*w],[2*x*z-2*y*w,2*y*z+2*x*w,1-2*x*x-2*y*y]])
def interp(s,t,path):
 ts=accessor(d,b,s['input']).ravel();v=accessor(d,b,s['output'])
 if len(ts)==1:return v[0]
 i=int(np.clip(np.searchsorted(ts,t)-1,0,len(ts)-2));u=float(np.clip((t-ts[i])/max(ts[i+1]-ts[i],1e-10),0,1));a=v[i];z=v[i+1]
 if path!='rotation':return a*(1-u)+z*u
 q=float(a@z)
 if q<0:z=-z;q=-q
 q=min(q,1)
 if q>.9995:r=a*(1-u)+z*u;return r/np.linalg.norm(r)
 th=np.arccos(q);return (np.sin((1-u)*th)*a+np.sin(u*th)*z)/np.sin(th)
def matr(clip,t):
 tr=[{k:n.get(k,x)for k,x in [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])]}for n in nodes]
 if clip:
  for c in clip['channels']:
   trg=c['target'];path=trg['path'];tr[trg['node']][path]=interp(clip['samplers'][c['sampler']],t,path)
 world={}
 def go(i):
  if i in world:return world[i]
  n=nodes[i];r=tr[i];m=np.eye(4)
  if 'matrix'in n:m=np.array(n['matrix']).reshape(4,4).T
  else:m[:3,:3]=qrot(np.array(r['rotation']))@np.diag(r['scale']);m[:3,3]=r['translation']
  world[i]=go(parent[i])@m if i in parent else m;return world[i]
 return np.array([go(i)for i in skin['joints']])@inv
def evaluate(clip,t):
 m=matr(clip,t);q=np.zeros_like(h)
 for i in range(4):q+=np.einsum('nij,nj->ni',m[J[:,i]],h)*W[:,i,None]
 return q[:,:3]
rest=evaluate(None,0);assert np.max(abs(rest-P))<1e-6
rows=[]
for a in d['animations']:
 tmax=max(float(accessor(d,b,s['input']).max())for s in a['samplers'])
 for t in np.linspace(0,tmax,9):
  v=evaluate(a,float(t));rat=np.linalg.norm(v[ed[:,0]]-v[ed[:,1]],axis=1)/base;assert np.isfinite(v).all()
  rows.append({'name':a['name'],'time':float(t),'p99_edge_ratio':float(np.quantile(rat,.99)),'p999_edge_ratio':float(np.quantile(rat,.999)),'max_edge_ratio':float(rat.max()),'min_edge_ratio':float(rat.min())})
res={'sampled_actual_poses':len(rows),'finite_poses':len(rows),'rest_error_m':float(np.linalg.norm(rest-P,axis=1).max()),'edges':len(ed),'worst_p99_ratio':max(r['p99_edge_ratio']for r in rows),'worst_p999_ratio':max(r['p999_edge_ratio']for r in rows),'worst_max_edge_ratio':max(r['max_edge_ratio']for r in rows),'rows':rows,'scope':'actual GLB skin weights and preserved clip sampler CPU interpolation. No split joint seams in underlay topology, but no full interpenetration/visible gap/engine art proof.'}
out.write_text(json.dumps(res,indent=2));print({k:v for k,v in res.items()if k!='rows'})
