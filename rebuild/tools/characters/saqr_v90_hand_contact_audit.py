"""Actual native skin + rigid dorsal plate pose audit. BVH overlap candidates,
not signed physical penetration or gameplay frame-rate evidence."""
import sys,json,numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
here=Path(__file__).resolve().parent
args=sys.argv[sys.argv.index('--')+1:];src,out=map(Path,args[:2])
sys.path.insert(0,str(here));sys.argv=[str(here/'audit_saqr_v87e_skin.py'),str(src),str(out)]
exec((here/'audit_saqr_v87e_skin.py').read_text().split('rest=evaluate(None,0)')[0],globals())
# reconstruct actual armor owner transform via inverse-bind restore.
Jnode={node:k for k,node in enumerate(skin['joints'])}
parts=[]
for i,n in enumerate(nodes):
 if n['name'].startswith('V90 dorsal shield') and 'mesh'in n:
  p=d['meshes'][n['mesh']]['primitives'][0];v=accessor(d,b,p['attributes']['POSITION']).astype(float);f=accessor(d,b,p['indices']).reshape(-1,3)
  parts.append((n['name'],Jnode[parent[i]],v,f))
def tree(v,faces):return BVHTree.FromPolygons([Vector(x)for x in v],faces.tolist(),all_triangles=True)
def run(clip,t):
 skinned=evaluate(clip,t);B=tree(skinned,F);mat=matr(clip,t)@np.linalg.inv(inv)
 selfpairs=[(a,c)for a,c in B.overlap(B)if a<c and not set(F[a]).intersection(F[c])]
 issues={};trees=[]
 for n,j,v,f in parts:
  q=(mat[j]@np.column_stack([v,np.ones(len(v))]).T).T[:,:3];C=tree(q,f);issues[n]=len(C.overlap(B));trees.append((n,C))
 armor_pairs={}
 for i,(n,x) in enumerate(trees):
  for m,y in trees[i+1:]:
   k=len(x.overlap(y))
   if k:armor_pairs[n+' | '+m]=k
 edge=np.linalg.norm(skinned[ed[:,0]]-skinned[ed[:,1]],axis=1)/base
 return {'clip':clip['name']if clip else 'rest','t':t,'self_nonadjacent_pairs':len(selfpairs),'armor_skin_pairs':issues,'armor_armor_pairs':armor_pairs,'max_edge':float(edge.max()),'p99_edge':float(np.quantile(edge,.99))}
rows=[run(None,0.)]
for clip in d['animations']:
 end=max(float(accessor(d,b,s['input']).max())for s in clip['samplers'])
 for t in np.linspace(0,end,11):rows.append(run(clip,float(t)))
result={'poses':len(rows),'skin_self_zero':sum(r['self_nonadjacent_pairs']==0 for r in rows),'skin_armor_zero':sum(sum(r['armor_skin_pairs'].values())==0 for r in rows),'armor_armor_zero':sum(not r['armor_armor_pairs']for r in rows),'max_self_pairs':max(r['self_nonadjacent_pairs']for r in rows),'max_armor_skin_pairs':max(sum(r['armor_skin_pairs'].values())for r in rows),'max_armor_armor_pairs':max(sum(r['armor_armor_pairs'].values())for r in rows),'rows':rows,'scope':'actual serialized poses, overlap candidates; no runtime acceptance'}
out.write_text(json.dumps(result,indent=2));print({k:v for k,v in result.items()if k!='rows'})
