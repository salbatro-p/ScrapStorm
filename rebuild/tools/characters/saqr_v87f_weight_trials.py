"""Independent local surface-weight diffusion trials. Inspired by shape-aware
localized skinning research, not a bounded-biharmonic volumetric implementation.
Preserve exact rest geometry and original animation: compare actual GLB pose strain."""
import numpy as np,json,sys,subprocess
from pathlib import Path
root=Path(sys.argv[1]);seed=Path(sys.argv[2]);rig=Path(sys.argv[3]);root.mkdir(parents=True,exist_ok=True);here=Path(__file__).resolve().parent
d=np.load(seed);P=d['positions'];F=d['faces'];W=d['weights'].astype(float)
tri=F[:,[0,1,2,0,2,3]].reshape(-1,3)
e=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[0,2]]]),axis=1),axis=0)
edges=np.concatenate([e,e[:,::-1]],axis=0);a,b=edges.T
# Topological distance only, avoids transferring across nearby nonconnected fingers.
length=np.linalg.norm(P[a]-P[b],axis=1);invd=1/np.maximum(length,.0025)
denom=np.zeros(len(W));np.add.at(denom,a,invd)
denom=np.maximum(denom,1e-12)
# Keep native rigid domains sufficiently distant from a transition anchored.
transition=(np.max(W,axis=1)<.97)
near=transition.copy()
for _ in range(3):
 ar=np.zeros(len(W),int);np.add.at(ar,a,near[b].astype(int));near|=(ar>0)
# Test 2, 5, 10, 20 iterations; retain original support geometry and partition.
results=[]
for it in [0,2,5,10,20]:
 w=W.copy()
 for _ in range(it):
  acc=np.zeros_like(w);np.add.at(acc,a,w[b]*invd[:,None]);avg=acc/denom[:,None]
  w[near]=.50*w[near]+.45*avg[near]+.05*W[near]
  w/=np.maximum(w.sum(1,keepdims=True),1e-12)
 f=root/f'trial-{it}.npz';np.savez_compressed(f,positions=P,normals=d['normals'],faces=F,weights=w.astype(np.float32),names=d['names'],root=d['root'])
 glb=root/f'trial-{it}.glb';audit=root/f'trial-{it}-audit.json'
 subprocess.run([sys.executable,str(here/'create_saqr_v87e_underlay.py'),str(rig),str(f),str(glb)],check=True,stdout=subprocess.DEVNULL)
 subprocess.run([sys.executable,str(here/'audit_saqr_v87e_skin.py'),str(glb),str(audit)],check=True,stdout=subprocess.DEVNULL)
 qa=json.loads(audit.read_text());meta=json.loads(glb.with_suffix('.json').read_text())
 results.append({'iterations':it,'changed_vertex_weight_rows_gt_1e-5':int(np.count_nonzero(np.linalg.norm(w-W,axis=1)>1e-5)),'max_weight_diff':float(np.max(abs(w-W))),'sum_error':float(np.max(abs(w.sum(1)-1))),'p99':qa['worst_p99_ratio'],'p999':qa['worst_p999_ratio'],'max':qa['worst_max_edge_ratio'],'top4_discard_max':meta['top4_discard_weight_max'],'poses':qa['sampled_actual_poses']})
print(json.dumps(results,indent=2));(root/'weight-trials.json').write_text(json.dumps(results,indent=2))
