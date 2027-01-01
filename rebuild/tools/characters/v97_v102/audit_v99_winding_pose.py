"""Actual serialized rigid TPP body part pair intersection diagnostics over
original actor animation samples. Internal mechanical seams may overlap;
counts depend on triangulation and are not equivalent to penetration depth."""
import sys,json,numpy as np
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
from mathutils.bvhtree import BVHTree
here=Path(__file__).resolve().parent;sys.path.insert(0,str(here))
from pack_gauntlet_mobile import read_glb,accessor
src,out=map(Path,sys.argv[sys.argv.index('--')+1:])
d,b=read_glb(src);nodes=d['nodes'];parent={c:i for i,n in enumerate(nodes)for c in n.get('children',[])}
def qq(q):return Quaternion((q[3],q[0],q[1],q[2])).normalized()
def sample(s,t,p):
 ts=accessor(d,b,s['input']).ravel();vs=accessor(d,b,s['output']);i=int(np.clip(np.searchsorted(ts,t)-1,0,len(ts)-2))if len(ts)>1 else 0
 if len(ts)==1:return vs[0]
 u=float(np.clip((t-ts[i])/max(ts[i+1]-ts[i],1e-10),0,1))
 if p=='rotation':
  q=qq(vs[i]).slerp(qq(vs[i+1]),u);return (q.x,q.y,q.z,q.w)
 return (1-u)*vs[i]+u*vs[i+1]
def mats(clip,t):
 tr=[{p:n.get(p,z)for p,z in [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])]}for n in nodes]
 if clip:
  for c in clip['channels']:
   g=c['target'];tr[g['node']][g['path']]=sample(clip['samplers'][c['sampler']],t,g['path'])
 world={}
 def go(i):
  if i in world:return world[i]
  n=nodes[i];r=tr[i];m=Matrix(n['matrix']).transposed()if 'matrix'in n else Matrix.LocRotScale(Vector(r['translation']),qq(r['rotation']),Vector(r['scale']));world[i]=go(parent[i])@m if i in parent else m;return world[i]
 for i in range(len(nodes)):go(i)
 return world
parts={}
for i,n in enumerate(nodes):
 if 'mesh'not in n:continue
 vs=[];fs=[];cache={};N=0
 for p in d['meshes'][n['mesh']]['primitives']:
  a=p['attributes']['POSITION']
  if a not in cache:
   q=accessor(d,b,a);vs.append(q);cache[a]=N;N+=len(q)
  fs.append(accessor(d,b,p['indices']).reshape(-1,3)+cache[a])
 parts[nodes[parent[i]]['name']]=(i,np.concatenate(vs),np.concatenate(fs))
pairs=[('Head','Torso'),('Torso','heroRig'),('Torso','Arm.L'),('Torso','Arm.R'),('Hand.L','Torso'),('Hand.R','Torso')]
rows=[]
# Sample deterministic equal-area surface points, rather than comparing raw
# triangle overlap counts at entirely different polygon counts.
rng=np.random.default_rng(99);samples={}
for a,c in pairs:
 for n in [a,c]:
  if n in samples:continue
  _,v,f=parts[n];tri=v[f];areas=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1);sel=rng.choice(len(f),384,p=areas/areas.sum());uv=rng.random((384,2));bad=uv.sum(1)>1;uv[bad]=1-uv[bad];T=tri[sel];samples[n]=T[:,0]+(T[:,1]-T[:,0])*uv[:,0,None]+(T[:,2]-T[:,0])*uv[:,1,None]

def run(clip,t):
 W=mats(clip,t);need=set(sum(([a,c]for a,c in pairs),[]));bv={};part_bounds={}
 for n in need:
  i,v,f=parts[n];p=[W[i]@Vector(q)for q in v];bv[n]=BVHTree.FromPolygons(p,f.tolist(),all_triangles=True);q=np.array(p);part_bounds[n]={'min':q.min(0).tolist(),'max':q.max(0).tolist()}
 r={}
 for a,c in pairs:
  vals=[]
  for n,k in [(a,c),(c,a)]:
   points=[W[parts[n][0]]@Vector(q) for q in samples[n]]
   inside=[];disagree=0
   for pt in points:
    loc,normal,index,dist=bv[k].find_nearest(pt)
    if loc is None or dist<=.001:continue
    votes=[]
    for direction in [Vector((.713,.421,.561)).normalized(),Vector((-.331,.842,.426)).normalized(),Vector((.224,-.727,.649)).normalized()]:
     origin=pt.copy();winding=0
     for j in range(64):
      h,nrm,idx,dd=bv[k].ray_cast(origin,direction,5)
      if h is None:break
      dp=nrm.dot(direction)
      if abs(dp)>1e-6:winding+=1 if dp>0 else -1
      origin=h+direction*0.00001
     votes.append(winding!=0)
    if len(set(votes))>1:disagree+=1
    if all(votes):inside.append(dist*1000)
   vals.append({'surface':n,'target':k,'samples':len(points),'consensus_inside_beyond_1mm':len(inside),'max_nearest_depth_mm':max(inside,default=0),'disagreement':disagree})
  r[a+'/'+c]=vals
 return {'clip':clip['name']if clip else'rest','time':t,'pairs':r}
rows.append(run(None,0))
for clip in d['animations']:
 end=max(float(accessor(d,b,c['input']).max())for c in clip['samplers'])
 for t in np.linspace(0,end,3):rows.append(run(clip,float(t)))
report={'poses':len(rows),'pairs':len(pairs),'points_per_direction':384,'max_consensus_inside_beyond_1mm':{a+'/'+c:[max(r['pairs'][a+'/'+c][i]['consensus_inside_beyond_1mm'] for r in rows)for i in [0,1]]for a,c in pairs},'max_nearest_depth_mm':{a+'/'+c:[max(r['pairs'][a+'/'+c][i]['max_nearest_depth_mm'] for r in rows)for i in [0,1]]for a,c in pairs},'rows':rows,'scope':'Equal-area samples, three oriented-ray winding votes, unanimous inside and >1mm nearest surface. Imported composite parts can overlap, have seam duplicates or inconsistent orientation; this remains a bounded diagnostic with vote disagreement, not exhaustive collision proof.'}
out.write_text(json.dumps(report,indent=2));print({k:v for k,v in report.items()if k!='rows'})
