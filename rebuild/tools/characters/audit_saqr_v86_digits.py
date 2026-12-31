"""Actual exported GLB animation sampling and inter-digit intersection tests.
Checks selected contacts, not skin or full Godot runtime acceptance."""
import sys,json,math
from pathlib import Path
import numpy as np
from mathutils import Matrix,Vector,Quaternion
from mathutils.bvhtree import BVHTree
HERE=Path(__file__).resolve().parent;sys.path.insert(0,str(HERE))
from pack_gauntlet_mobile import read_glb,accessor
src,output=map(Path,sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3])
d,b=read_glb(src);nodes=d['nodes'];parent={c:i for i,n in enumerate(nodes) for c in n.get('children',[])}
def group(i):
 while True:
  n=nodes[i]['name']
  if n.startswith('Finger.'):return 'finger'+n.split('.')[1]
  if n.startswith('Thumb.'):return 'thumb'
  if n=='Palm':return 'palm'
  if i not in parent:return None
  i=parent[i]
groups={}
for i,n in enumerate(nodes):
 g=group(i)
 if 'mesh' in n and g:
  M=d['meshes'][n['mesh']]
  for p in M['primitives']:
   v=accessor(d,b,p['attributes']['POSITION']).astype(float);f=accessor(d,b,p['indices']).astype(int).reshape(-1,3)
   groups.setdefault(g,[]).append((i,v,f))
def q(x):return Quaternion((x[3],x[0],x[1],x[2])).normalized()
def sample(s,t,path):
 ts=accessor(d,b,s['input']).ravel();vs=accessor(d,b,s['output'])
 i=int(np.clip(np.searchsorted(ts,t)-1,0,len(ts)-2));u=float(np.clip((t-ts[i])/max(ts[i+1]-ts[i],1e-10),0,1))
 if path=='rotation':
  z=q(vs[i]).slerp(q(vs[i+1]),u);return [z.x,z.y,z.z,z.w]
 return vs[i]*(1-u)+vs[i+1]*u
def mats(clip,t):
 trs=[{k:n.get(k,default) for k,default in [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])]}for n in nodes]
 for c in clip['channels']:
  trg=c['target'];p=trg['path'];trs[trg['node']][p]=sample(clip['samplers'][c['sampler']],t,p)
 out={}
 def go(i):
  if i in out:return out[i]
  n=nodes[i];r=trs[i];m=Matrix(n['matrix']).transposed()if 'matrix' in n else Matrix.LocRotScale(Vector(r['translation']),q(r['rotation']),Vector(r['scale']))
  out[i]=go(parent[i])@m if i in parent else m;return out[i]
 for i in range(len(nodes)):go(i)
 return out
def bt(parts,M):
 v=[];f=[]
 for i,P,F in parts:
  k=len(v);v.extend([M[i]@Vector(x) for x in P]);f.extend([(int(x)+k,int(y)+k,int(z)+k)for x,y,z in F])
 return BVHTree.FromPolygons(v,f,all_triangles=True)
rows=[]
for a in d['animations']:
 maxt=max(float(accessor(d,b,s['input']).max()) for s in a['samplers'])
 for t in np.linspace(0,maxt,11):
  M=mats(a,float(t));trees={k:bt(p,M)for k,p in groups.items() if k!='palm'};ks=sorted(trees);pair={}
  for i,k in enumerate(ks):
   for kk in ks[i+1:]:pair[k+'/'+kk]=len(trees[k].overlap(trees[kk]))
  rows.append({'clip':a['name'],'time':float(t),'pairs':pair,'total':sum(pair.values())})
rep={'source':src.name,'node_count':len(nodes),'digit_groups':sorted(g for g in groups if g!='palm'),'sampled_poses':len(rows),'zero_interdigit_poses':sum(r['total']==0 for r in rows),'total_sampled_pairs':sum(r['total']for r in rows),'max_pose_pairs':max(r['total']for r in rows),'rows':rows,'scope':'actual exported GLB pose interpolation and selected distinct digit triangle pairs; same-digit articulated joins excluded'}
output.write_text(json.dumps(rep,indent=2));print({k:v for k,v in rep.items() if k!='rows'})
