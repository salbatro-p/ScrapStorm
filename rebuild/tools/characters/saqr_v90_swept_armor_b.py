"""Fit smooth manufactured dorsal armor to actual pose-swept anatomical hand.
Uses real native clip transforms and BVH ray sections. No runtime changes."""
import sys,json,struct,math,hashlib,numpy as np
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi
from mathutils.bvhtree import BVHTree
here=Path(__file__).resolve().parent
args=sys.argv[sys.argv.index('--')+1:];src,out=map(Path,args[:2])
sys.path.insert(0,str(here));sys.argv=[str(here/'audit_saqr_v87e_skin.py'),str(src),str(out)]
exec((here/'audit_saqr_v87e_skin.py').read_text().split('rest=evaluate(None,0)')[0],globals())
joint_names=[nodes[x]['name']for x in skin['joints']];K=len(joint_names);real=np.linalg.inv(inv)
full=np.zeros((len(P),K));np.put_along_axis(full,J,W,axis=1)
# Actual pose transforms, not proxy rotations.
clips=[(None,0.)]
for clip in d['animations']:
 end=max(float(accessor(d,b,s['input']).max())for s in clip['samplers'])
 clips.extend((clip,float(t))for t in np.linspace(0,end,11))
poses=[]
for clip,t in clips:
 poses.append((evaluate(clip,t),matr(clip,t)@real))
binary=bytearray(b)
def add(a,component,kind,target=None):
 a=np.ascontiguousarray(a);binary.extend(b'\0'*((-len(binary))%4));vi=len(d['bufferViews']);v={'buffer':0,'byteOffset':len(binary),'byteLength':a.nbytes}
 if target:v['target']=target
 d['bufferViews'].append(v);binary.extend(a.tobytes());i=len(d['accessors']);q={'bufferView':vi,'componentType':component,'type':kind,'count':len(a)}
 if kind=='VEC3':q.update({'min':a.min(0).tolist(),'max':a.max(0).tolist()})
 d['accessors'].append(q);return i
def nrm(P,F):
 n=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]);a=np.zeros_like(P)
 for i in range(3):np.add.at(a,F[:,i],n)
 return a/np.maximum(np.linalg.norm(a,axis=1)[:,None],1e-12)
def matsel(name):
 if name=='Palm':return len(d['materials'])-3
 if name.endswith('Tip'):return len(d['materials'])-1
 return len(d['materials'])-2
def group(n):return n.split('.')[0]+'.'+n.split('.')[1] if n.startswith('Finger.') else 'Thumb' if n.startswith('Thumb') else n
def basis(axis):
 y=np.array([0.,1.,0.]);y-=axis*(axis@y);y/=np.linalg.norm(y);x=np.cross(axis,y);return x,y
def make_closed(points,inner,i,j,reverse=False):
 v=np.concatenate([points.reshape(-1,3),inner.reshape(-1,3)]);N=(i+1)*(j+1);f=[]
 for r in range(i):
  for c in range(j):
   k=r*(j+1)+c
   f.extend([(k,k+1,k+j+2),(k,k+j+2,k+j+1)])
 ff=np.array(f,dtype=int);f=list(map(tuple,ff));f.extend(map(tuple,ff[:,::-1]+N))
 boundary=[]
 for c in range(j):boundary.extend([(c,c+1),(i*(j+1)+c,i*(j+1)+c+1)])
 for r in range(i):boundary.extend([(r*(j+1),(r+1)*(j+1)),(r*(j+1)+j,(r+1)*(j+1)+j)])
 for a,c in boundary:f.extend([(a,c,c+N),(a,c+N,a+N)])
 F=np.array(f,dtype=int)
 # winding orient by normals and outer geometric directional vector (positive dorsal)
 if nrm(v,F)[:N,1].mean()<0:F=F[:,::-1]
 return v,F
stats=[]
for n in nodes:
 if not n['name'].startswith('V90 dorsal shield'):continue
 name=n['name'].removeprefix('V90 dorsal shield ');k=joint_names.index(name);grp=group(name)
 # native face semantics are used to avoid another finger mistakenly becoming the envelope.
 groupids=[i for i,n in enumerate(joint_names)if group(n)==grp]
 if name=='Palm':groupids=[joint_names.index('Palm'),joint_names.index('Wrist')]
 keep=full[F].mean(1)[:,groupids].sum(1)>.54;faces=F[keep]
 trees=[]
 for v,m in poses:
  Mi=np.linalg.inv(m[k]);local=(Mi@np.column_stack([v,np.ones(len(v))]).T).T[:,:3]
  trees.append(BVHTree.FromPolygons([Vector(x)for x in local],faces.tolist(),all_triangles=True))
 # real geometric target sections, widths and shape endpoints. Thumb uses native last bone direction.
 if name=='Palm':
  nr,nc=32,42;centers=np.zeros((nr+1,nc+1,3));dirs=np.zeros_like(centers);radius=np.zeros((nr+1,nc+1))
  for i in range(nr+1):
   t=i/nr;z=-.030-.046*t;wid=np.interp(t,[0,.10,.32,.70,.89,1],[.012,.024,.030,.033,.026,.012])
   for j in range(nc+1):
    u=2*j/nc-1;centers[i,j]=(.010+wid*u,0,z);dirs[i,j]=(0,1,0)
 else:
  a=real[k][:3,3]
  if name.startswith('Finger.') and not name.endswith('Distal'):
   num=name.split('.')[1];nextname=f'Finger.{num}.'+('Tip' if name.endswith('Base') else 'Distal');tail=real[joint_names.index(nextname)][:3,3]
  elif name=='Thumb.Base':tail=real[joint_names.index('Thumb.Tip')][:3,3]
  else:
   use=np.where(full[:,k]>.8)[0];axis0=a-real[joint_names.index(name.replace('Distal','Tip') if name.endswith('Distal') else 'Thumb.Base')][:3,3];axis0/=np.linalg.norm(axis0);L=float(np.max((P[use]-a)@axis0));tail=a+axis0*max(.018,L)
  axis=tail-a;L=np.linalg.norm(axis);axis/=L;x,y=basis(axis);nr,nc=22,23;centers=np.zeros((nr+1,nc+1,3));dirs=np.zeros_like(centers);radius=np.zeros((nr+1,nc+1))
  for i in range(nr+1):
   t=.18+.63*i/nr
   for j in range(nc+1):
    u=2*j/nc-1;ang=u*(.72+.23*sin(pi*i/nr))
    centers[i,j]=axis*(L*t);dirs[i,j]=y*cos(ang)+x*sin(ang)
 # Fit swept local outer envelope, true pose-specific actual source surface.
 hit=miss=0;unsupported=0;rest_r=np.zeros_like(radius)
 for i in range(nr+1):
  for j in range(nc+1):
   c=Vector(centers[i,j]);v=Vector(dirs[i,j]);rr=[]
   for index,B in enumerate(trees):
    q,normal,fi,dist=B.ray_cast(c+v*.115,-v,.15)
    if q is not None:
     r=float((q-c).dot(v))
     if r>0 and r<(.080 if name=='Palm' else .045) and (name!='Palm' or normal.dot(v)>.05):
      rr.append(r);hit+=1
      if index==0:rest_r[i,j]=r
     else:miss+=1
    else:miss+=1
   if rr:radius[i,j]=max(rr)+.0020
   else:unsupported+=1;radius[i,j]=0
 # A patch without a continuous native surface is not accepted: fill unsupported
 # samples from actual nearest valid neighborhood, report exact count.
 for i,j in zip(*np.where(radius==0)):
  v=np.argwhere(radius>0)
  if not len(v):raise ValueError(name)
  z=v[np.argmin(((v-[i,j])**2).sum(1))];radius[i,j]=radius[tuple(z)]
 need=radius.copy()
 for _ in range(10):
  q=radius.copy();q[1:-1,1:-1]=(radius[1:-1,1:-1]*4+radius[:-2,1:-1]+radius[2:,1:-1]+radius[1:-1,:-2]+radius[1:-1,2:])/8
  radius=np.maximum(need,q)
 # bevelled independent physical shell, smooth outer face with integrated dorsal ridge.
 outer=np.empty_like(centers);inner=np.empty_like(centers)
 for i in range(nr+1):
  t=i/nr
  for j in range(nc+1):
   u=j/nc;ridge=.0011*sin(pi*t)*sin(pi*u);bevel=.0024*min(1,min(t,1-t,u,1-u)*7)
   outer[i,j]=centers[i,j]+dirs[i,j]*(radius[i,j]+.0015+bevel+ridge)
   inner[i,j]=centers[i,j]+dirs[i,j]*radius[i,j]
 v,f=make_closed(outer,inner,nr,nc);nor=nrm(v,f)
 p={'attributes':{'POSITION':add(v.astype('<f4'),5126,'VEC3',34962),'NORMAL':add(nor.astype('<f4'),5126,'VEC3',34962)},'indices':add(f.reshape(-1).astype('<u2'),5123,'SCALAR',34963),'material':matsel(name),'mode':4}
 d['meshes'][n['mesh']]['primitives']=[p]
 stats.append({'joint':name,'actual_ray_hits':hit,'ray_misses':miss,'unsupported_all_pose_points':unsupported,'measured_samples':int(radius.size),'max_neutral_gap_m':float(np.max(np.maximum(0,radius-rest_r)[rest_r>0])) if (rest_r>0).any() else None,'triangles':len(f)})
binary.extend(b'\0'*((-len(binary))%4));d['buffers'][0]['byteLength']=len(binary);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
res={'sampled_actual_poses':len(poses),'armor':stats,'total_hits':sum(x['actual_ray_hits']for x in stats),'total_misses':sum(x['ray_misses']for x in stats),'unsupported_all_pose_points':sum(x['unsupported_all_pose_points']for x in stats),'output_sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'scope':'pose-swept surface fitting; not yet contact or art accepted'}
out.with_suffix('.json').write_text(json.dumps(res,indent=2));print(json.dumps(res,indent=2))
