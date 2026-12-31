"""Audit actual local glTF clip interpolation and blended pose sequence across
entry/recovery and interrupted actions. Not a claim that Godot uses identical
blend weights; actual native/visual tests remain separate."""
import sys,json,numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
here=Path(__file__).resolve().parent
args=sys.argv[sys.argv.index('--')+1:];src,out=map(Path,args[:2]);sys.path.insert(0,str(here));sys.argv=[str(here/'audit_saqr_v87e_skin.py'),str(src),str(out)]
exec((here/'audit_saqr_v87e_skin.py').read_text().split('rest=evaluate(None,0)')[0],globals())
clips={a['name']:a for a in d['animations']}
length={n:max(float(accessor(d,b,s['input']).max())for s in a['samplers'])for n,a in clips.items()}
Jnode={node:k for k,node in enumerate(skin['joints'])};real=np.linalg.inv(inv)
parts=[]
for i,n in enumerate(nodes):
 if n['name'].startswith('V90 dorsal shield')and 'mesh'in n:
  p=d['meshes'][n['mesh']]['primitives'][0];parts.append((n['name'],Jnode[parent[i]],accessor(d,b,p['attributes']['POSITION']).astype(float),accessor(d,b,p['indices']).reshape(-1,3)))
def trs(clip,t):
 r=[{k:np.array(n.get(k,x),float)for k,x in [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])]}for n in nodes]
 for c in clips[clip]['channels']:
  target=c['target'];r[target['node']][target['path']]=interp(clips[clip]['samplers'][c['sampler']],t,target['path'])
 return r
def slerp(a,z,u):
 c=float(a@z)
 if c<0:z=-z;c=-c
 c=min(c,1)
 if c>.9995:r=a*(1-u)+z*u;return r/np.linalg.norm(r)
 t=np.arccos(c);return (np.sin((1-u)*t)*a+np.sin(u*t)*z)/np.sin(t)
def blended(a,z,u):
 tr=[{p:(slerp(x[p],y[p],u)if p=='rotation'else x[p]*(1-u)+y[p]*u)for p in x}for x,y in zip(a,z)]
 world={}
 def go(i):
  if i in world:return world[i]
  n=nodes[i];r=tr[i];m=np.eye(4)
  if 'matrix'in n:m=np.array(n['matrix']).reshape(4,4).T
  else:m[:3,:3]=qrot(r['rotation'])@np.diag(r['scale']);m[:3,3]=r['translation']
  world[i]=go(parent[i])@m if i in parent else m;return world[i]
 mat=np.array([go(i)for i in skin['joints']]);q=np.zeros_like(h);m=mat@inv
 for i in range(4):q+=np.einsum('nij,nj->ni',m[J[:,i]],h)*W[:,i,None]
 return q[:,:3],mat
def tree(v,faces):return BVHTree.FromPolygons([Vector(x)for x in v],faces.tolist(),all_triangles=True)
def audit(p,mat):
 B=tree(p,F);sp=sum(a<c and not set(F[a]).intersection(F[c]) for a,c in B.overlap(B));skin_n=0;armor_n=0;trees=[]
 for name,j,v,f in parts:
  q=(mat[j]@np.column_stack([v,np.ones(len(v))]).T).T[:,:3];C=tree(q,f);skin_n+=len(C.overlap(B));trees.append(C)
 for i,x in enumerate(trees):
  for y in trees[i+1:]:armor_n+=len(x.overlap(y))
 return [int(sp),int(skin_n),int(armor_n)]
cases=[];powers=[n for n in clips if n!='Idle']
for n in powers:cases.extend([('Idle',.4,n,0.,'entry'),(n,length[n],'Idle',0.,'recovery')])
for n in powers:
 for m in powers:
  if n!=m:cases.append((n,length[n]*.50,m,.06,'interrupted'))
rows=[]
for n,t,m,s,kind in cases:
 a=trs(n,t);z=trs(m,s);P0,_=blended(a,z,0.);P1,_=blended(a,z,1.);samples=[]
 for u in np.linspace(0,1,9):
  p,mat=blended(a,z,float(u));issues=audit(p,mat)
  samples.append({'u':float(u),'self':issues[0],'skin_armor':issues[1],'armor_armor':issues[2]})
 rows.append({'from':n,'time':t,'to':m,'to_time':s,'kind':kind,'endpoint_max_skin_motion_m':float(np.linalg.norm(P1-P0,axis=1).max()),'samples':samples,'all_zero':all(not any(s[k]for k in ['self','skin_armor','armor_armor'])for s in samples)})
report={'cases':len(rows),'all_zero_cases':sum(x['all_zero']for x in rows),'total_samples':sum(len(x['samples'])for x in rows),'zero_samples':sum(not any(s[k]for k in ['self','skin_armor','armor_armor'])for x in rows for s in x['samples']),'endpoint_max_by_kind_m':{k:max(x['endpoint_max_skin_motion_m']for x in rows if x['kind']==k)for k in ['entry','recovery','interrupted']},'rows':rows,'scope':'actual serialized clip-local TRS quaternion cross blend and linear translation, no runtime claim'}
out.write_text(json.dumps(report,indent=2));print({k:x for k,x in report.items()if k!='rows'})
