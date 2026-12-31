"""Actual exported GLB rigid boundary motion audit. Not a visual or complete
collision gate: only rest matched close points on neighboring mesh owners."""
import sys,json,math
from pathlib import Path
import numpy as np
from mathutils import Matrix,Vector,Quaternion
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
HERE=Path(__file__).resolve().parent;sys.path.insert(0,str(HERE))
from pack_gauntlet_mobile import read_glb,accessor
src,out=map(Path,sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3])
d,b=read_glb(src);nodes=d['nodes'];parent={c:i for i,n in enumerate(nodes)for c in n.get('children',[])}
def qq(x):return Quaternion((x[3],x[0],x[1],x[2])).normalized()
def sampler(s,t,path):
 ts=accessor(d,b,s['input']).ravel();vs=accessor(d,b,s['output'])
 if len(ts)==1:return vs[0]
 i=int(np.clip(np.searchsorted(ts,t)-1,0,len(ts)-2));u=float(np.clip((t-ts[i])/max(ts[i+1]-ts[i],1e-10),0,1))
 if path=='rotation':
  z=qq(vs[i]).slerp(qq(vs[i+1]),u);return [z.x,z.y,z.z,z.w]
 return vs[i]*(1-u)+vs[i+1]*u
def mats(clip=None,t=0):
 tr=[{k:n.get(k,v)for k,v in [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])]}for n in nodes]
 if clip:
  for c in clip['channels']:
   trg=c['target'];p=trg['path'];tr[trg['node']][p]=sampler(clip['samplers'][c['sampler']],t,p)
 out={}
 def get(i):
  if i in out:return out[i]
  n=nodes[i];r=tr[i];m=Matrix(n['matrix']).transposed()if 'matrix'in n else Matrix.LocRotScale(Vector(r['translation']),qq(r['rotation']),Vector(r['scale']))
  out[i]=get(parent[i])@m if i in parent else m;return out[i]
 for i in range(len(nodes)):get(i)
 return out
rest=mats();groups={}
for i,n in enumerate(nodes):
 if 'mesh' not in n:continue
 q=np.concatenate([accessor(d,b,p['attributes']['POSITION']).astype(float)for p in d['meshes'][n['mesh']]['primitives']])
 # unique local points avoid material duplicate bias
 q=np.unique(q.round(6),axis=0);groups[nodes[parent[i]]['name']]=(i,q,np.array([rest[i]@Vector(v)for v in q]))
edges=[]
for side in ['L','R']:
 edges.extend([('Torso','Arm.'+side),('Arm.'+side,'Forearm.'+side),('Forearm.'+side,'Hand.'+side),('heroRig','Leg.'+side),('Leg.'+side,'Shin.'+side),('Shin.'+side,'Foot.'+side)])
edges.extend([('heroRig','Torso'),('Torso','Head')])
pairs={}
for a,c in edges:
 i,p,pw=groups[a];j,q,qw=groups[c];tree=KDTree(len(qw))
 for k,v in enumerate(qw):tree.insert(Vector(v),k)
 tree.balance()
 pp=[]
 for k,v in enumerate(pw):
  _,j0,dd=tree.find(Vector(v))
  if dd<=.00055:pp.append((k,j0,dd))
 pairs[a+'/'+c]={'a':a,'b':c,'indices':pp}
rows=[]
for clip in d['animations']:
 maxt=max(float(accessor(d,b,s['input']).max())for s in clip['samplers'])
 for t in np.linspace(0,maxt,9):
  M=mats(clip,float(t));dist={}
  for k,row in pairs.items():
   pp=row['indices']
   if not pp:continue
   i,p,_=groups[row['a']];j,q,_=groups[row['b']]
   gap=np.array([(M[i]@Vector(p[a])-M[j]@Vector(q[c])).length for a,c,_ in pp])
   dist[k]={'samples':len(gap),'p95_mm':float(np.quantile(gap,.95)*1000),'max_mm':float(gap.max()*1000)}
  rows.append({'clip':clip['name'],'time':float(t),'matched_boundary_displacement':dist})
rep={'source':src.name,'neighbor_pairs':{k:len(v['indices']) for k,v in pairs.items()},'sampled_poses':len(rows),'worst_matched_pair_mm':max((d['max_mm']for r in rows for d in r['matched_boundary_displacement'].values()),default=0),'rows':rows,'scope':'actual GLB native animation interpolation, neutral close matched seam points only. A gap is distance between matched points, not actual visible air-gap width. No full collision/skin/art acceptance.'}
out.write_text(json.dumps(rep,indent=2));print({k:v for k,v in rep.items() if k!='rows'})
