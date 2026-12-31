"""Pose-conditioned edge-preserving projected-gradient skin study.
Independent numerical test based on actual clip transforms and source mesh;
not a full bounded-biharmonic solver or production-ready rig."""
import sys,json,numpy as np,subprocess
from pathlib import Path
from scipy.sparse import coo_matrix,diags
root,seed,glb,rig=map(Path,sys.argv[1:5]);here=Path(__file__).resolve().parent
args=sys.argv[:];sys.argv=[str(here/'audit_saqr_v87e_skin.py'),str(glb),str(root/'ignored.json')]
exec((here/'audit_saqr_v87e_skin.py').read_text().split('rest=evaluate(None,0)')[0],globals())
sys.argv=args
raw=np.load(seed);fullW=raw['weights'].astype(float);U=np.unique(raw['faces']);W0=fullW[U].copy();W0/=W0.sum(1)[:,None]
assert len(U)==len(P) and np.allclose(P,raw['positions'][U][:,[0,2,1]]*[1,1,-1],atol=1e-6)
a0,b0=ed.T;N0=len(P);K=W0.shape[1]
# Geodesic-only weight smoothing, same anchored source ownership preserved.
e2=np.concatenate([ed,ed[:,::-1]],0);a2,b2=e2.T
L=np.linalg.norm(P[a2]-P[b2],axis=1);weight=1/np.maximum(L,.0025)
adj=coo_matrix((weight,(a2,b2)),shape=(N0,N0)).tocsr();adj=diags(1/np.maximum(np.asarray(adj.sum(1)).ravel(),1e-12))@adj
near=W0.max(1)<.97
for _ in range(5):near|=(adj@near.astype(float)>0)
w=W0.copy()
for _ in range(40):
 w[near]=(.50*w+.45*(adj@w)+.05*W0)[near];w/=w.sum(1)[:,None]
# Preserve nearest owner/bone support; include only top six local native influences.
support=np.zeros_like(w,dtype=bool);np.put_along_axis(support,np.argsort(w,axis=1)[:,-6:],True,axis=1)
# For moving joints, target the average rigid transport of rest edges. Optimize
# actual sampled positions against this geometric target, not merely weight similarity.
trans=[];tgt=[]
length=np.maximum(base,.0025)
rest_edge=P[a0]-P[b0]
for clip in d['animations']:
 tmax=max(float(accessor(d,b,s['input']).max())for s in clip['samplers'])
 for t in np.linspace(0,tmax,3):
  M=matr(clip,float(t));T=np.einsum('kij,nj->nki',M,h)[:,:,:3].astype(np.float32)
  trans.append(T)
  wavg=(w[a0]+w[b0])*.5
  rot=np.einsum('ek,kij->eij',wavg,M[:,:3,:3])
  tgt.append(np.einsum('eij,ej->ei',rot,rest_edge).astype(np.float32))
T=np.array(trans);target=np.array(tgt)
# Normalize derivative to avoid sensitivity to actual metres and extremely short edges.
# Incidence matrix carries weighted edge differences; robust Huber residual.
scale=1/length;E=coo_matrix((np.r_[scale,-scale],(np.tile(np.arange(len(ed)),2),np.r_[a0,b0])),shape=(len(ed),N0)).tocsr()
target*=scale[None,:,None]
def project(q):
 q=np.where(support,q,-1e4)
 # standard simplex projection for each vertex
 u=np.sort(q,axis=1)[:,::-1];css=np.cumsum(u,axis=1)-1
 rho=np.maximum(0,(u-css/(np.arange(K)+1)>0).sum(1)-1)
 theta=css[np.arange(len(q)),rho]/(rho+1);z=np.maximum(q-theta[:,None],0);z[~support]=0;z/=z.sum(1,keepdims=True);z[~near]=W0[~near];return z
# Actual pose loss computed in batches. Remove common translation from coefficient
# derivative (simplex tangent), so global character motion cannot dominate.
D=T-np.einsum('snki,nk->sni',T,w)[:,:,None,:]
def calc(q,grad=False):
 total=0.;g=np.zeros_like(q)
 for s in range(len(T)):
  posed=np.einsum('nki,nk->ni',T[s],q)
  res=E@posed-target[s];norm=np.linalg.norm(res,axis=1);total+=float(np.mean(np.where(norm<=.2,.5*norm**2,.2*(norm-.10))))
  if grad:
   r=res*np.minimum(1,.2/np.maximum(norm,1e-9))[:,None]
   g+=np.einsum('nki,ni->nk',D[s],E.T@r)/len(T)
 # Weak anchor to initial diffusion, to avoid moving entire skin to wrong bones.
 diff=q-w
 return total/len(T)+.0003*np.mean(diff**2),g+.015*diff
def save(n,q):
 a=fullW.copy();a[U]=q
 path=root/f'{n}.npz';np.savez_compressed(path,positions=raw['positions'],normals=raw['normals'],faces=raw['faces'],weights=a.astype(np.float32),names=raw['names'],root=raw['root'])
 out=root/f'{n}.glb';report=root/f'{n}-audit.json'
 subprocess.run([sys.executable,str(here/'create_saqr_v87e_underlay.py'),str(rig),str(path),str(out)],check=True,stdout=subprocess.DEVNULL)
 subprocess.run([sys.executable,str(here/'audit_saqr_v87e_skin.py'),str(out),str(report)],check=True,stdout=subprocess.DEVNULL)
 r=json.loads(report.read_text());return {k:r[k]for k in ['sampled_actual_poses','worst_p99_ratio','worst_p999_ratio','worst_max_edge_ratio','rest_error_m']}
res={'diffusion40':save('diffusion40',w)}
q=w.copy();old,_=calc(q);history=[old]
for step in range(24):
 loss,g=calc(q,True);g-=g.mean(1)[:,None]
 step_size=.002
 for ls in range(9):
  test=project(q-step_size*g);val,_=calc(test)
  if val<=loss+1e-10:q=test;history.append(val);break
  step_size*=.5
 else:break
 if step%4==0:print('step',step,'loss',history[-1],flush=True)
res['pose_optimized']=save('pose_optimized',q);res['loss_history']=history;res['optimization_frames']=len(T);res['native_transition_vertices']=int(near.sum());res['scope']='actual native clips and independent weight fit; not engine/visual signoff'
(root/'v88-weight-trials.json').write_text(json.dumps(res,indent=2));print(json.dumps(res))
