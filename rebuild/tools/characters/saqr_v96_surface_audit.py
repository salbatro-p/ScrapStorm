"""Independent diagnostic on serialized art fixtures. Evaluate the visible
front cap triangles over underlying earlier physical surfaces, ray cast actual
mesh. This is not an exhaustive closed-volume intersection or gameplay test."""
import sys,json,numpy as np
from pathlib import Path
from pack_gauntlet_mobile import read_glb,accessor
p=Path(sys.argv[1]);d,b=read_glb(p);metadata=json.loads(p.with_suffix('.json').read_text())
records=[]
for owner,rec in metadata['rebuilt'].items():
 n=next(q for q in d['nodes']if q['name']==owner+' · authored shell')
 pr=d['meshes'][n['mesh']]['primitives'];v=accessor(d,b,pr[0]['attributes']['POSITION']).astype(float);f=np.concatenate([accessor(d,b,x['indices']).reshape(-1,3)for x in pr])
 off=0
 for piece in rec['pieces']:
  name=piece['name'];count=piece['verts']
  if off==0:off+=count;continue
  k=(count-2)//4
  assert k*4+2==count
  prev=f[np.max(f,axis=1)<off];F=f[(f.min(axis=1)>=off)&(f.max(axis=1)<off+count)]
  # Select cap and final bevel ring. Origin along the selected actual surface
  # direction; classify only outward-facing faces, excluding internal skirt.
  F=F[(F.min(axis=1)>=off+2*k)&~np.any(F==off+4*k,axis=1)]
  assert len(F)==3*k,(owner,name,len(F),k)
  axis=np.array([0.,0.,1. if name.startswith(('vertical rear','rear sealed')) else -1.])
  if 'swept temple' in name:axis=np.array([float(name.split()[-1]),0,.10])
  if 'cut cheek' in name:axis=np.array([float(name.split()[-1])*.12,0,-.99])
  axis/=np.linalg.norm(axis)
  A=v[prev[:,0]];B=v[prev[:,1]];C=v[prev[:,2]];E1=B-A;E2=C-A;H=np.cross(np.broadcast_to(axis,E2.shape),E2)
  det=np.einsum('ij,ij->i',E1,H);valid=np.abs(det)>1e-10;inv=np.divide(1,det,out=np.zeros_like(det),where=valid)
  gaps=[]
  for face in F:
   tri=v[face]
   for bary in [(1/3,1/3,1/3),(.6,.2,.2),(.2,.6,.2),(.2,.2,.6)]:
    point=np.array(bary)@tri;origin=point-axis*.5;S=origin-A
    u=inv*np.einsum('ij,ij->i',S,H);Q=np.cross(S,E1);w=inv*(Q@axis);t=inv*np.einsum('ij,ij->i',E2,Q)
    good=valid&(u>=-1e-8)&(w>=-1e-8)&(u+w<=1+1e-8)&(t>=0)&(t<1)
    if good.any():gaps.append(float(.5-t[good].max()))
  records.append({'owner':owner,'plate':name,'probes':len(F)*4,'supported':len(gaps),'below_support_gt_1mm':sum(x<-.001 for x in gaps),'worst_signed_clearance_m':min(gaps) if gaps else None})
  off+=count
report={'scope':'true ray support cap and final bevel 4 samples/triangle, not an exhaustive mesh penetration test','parts':records,'total_probes':sum(x['probes']for x in records),'supported':sum(x['supported']for x in records),'below_support_gt_1mm':sum(x['below_support_gt_1mm']for x in records),'worst_signed_clearance_m':min(x['worst_signed_clearance_m']for x in records if x['worst_signed_clearance_m'] is not None)}
print(json.dumps({k:v for k,v in report.items()if k!='parts'}))
Path(sys.argv[2]).write_text(json.dumps(report,indent=2))
