"""Compress pose correctives from actual V89 E data; verify held-out poses and original channels.
Signed coefficient study only; engine acceptance requires independent import gate."""
import sys,json,struct,copy,hashlib,numpy as np
from pathlib import Path
from pack_gauntlet_mobile import read_glb,accessor
root,base_glb,corrected=map(Path,sys.argv[1:4]);here=Path(__file__).resolve().parent
args=sys.argv[:];sys.argv=[str(here/'audit_saqr_v87e_skin.py'),str(base_glb),str(root/'unused.json')]
exec((here/'audit_saqr_v87e_skin.py').read_text().split('rest=evaluate(None,0)')[0],globals());sys.argv=args
g,bb=read_glb(corrected);cnode=next(i for i,n in enumerate(g['nodes'])if 'skin'in n);p=g['meshes'][g['nodes'][cnode]['mesh']]['primitives'][0]
offs=np.array([accessor(g,bb,t['POSITION'])for t in p['targets']],dtype=np.float64)
norms=np.array([accessor(g,bb,t['NORMAL'])for t in p['targets']],dtype=np.float64)
flat=offs.reshape(len(offs),-1);u,s,_=np.linalg.svd(flat@flat.T,full_matrices=False);sing=np.sqrt(np.maximum(s,0))
def rat(q):return np.linalg.norm(q[ed[:,0]]-q[ed[:,1]],axis=1)/base
def resid(q): 
 r=rat(q);return {'max':float(r.max()),'p99':float(np.quantile(r,.99)),'p999':float(np.quantile(r,.999)),'edges_over_2':int((r>2).sum())}
def pose(clip,t,off):
 M=matr(clip,t);B=(M[J]*W[:,:,None,None]).sum(1)
 return np.einsum('nij,nj->ni',B[:,:3,:3],P+off)+B[:,:3,3]
# exact morph weights from serialized source clip, not the prior in-memory solver.
tracks=[]
for a in g['animations']:
 c=next(c for c in a['channels']if c['target']['path']=='weights');sam=a['samplers'][c['sampler']]
 tracks.append((accessor(g,bb,sam['input']).ravel(),accessor(g,bb,sam['output']).reshape(-1,len(offs))))
def interp_w(ts,w,t):
 k=int(np.clip(np.searchsorted(ts,t)-1,0,len(ts)-2));q=float(np.clip((t-ts[k])/max(ts[k+1]-ts[k],1e-10),0,1));return w[k]*(1-q)+w[k+1]*q
# Original baseline worst actual edge witness: identify rest length and precise joints.
rows=[]
for clip,(ts,w) in zip(d['animations'],tracks):
 for t in np.linspace(ts[0],ts[-1],25):
  q=pose(clip,float(t),np.zeros_like(P));r=rat(q);ix=int(r.argmax());ids=ed[ix];ww=interp_w(ts,w,t);q2=pose(clip,float(t),np.einsum('k,kij->ij',ww,offs))
  rows.append({'clip':clip['name'],'time':float(t),'ratio':float(r[ix]),'corrected_ratio_same_edge':float(rat(q2)[ix]),'rest_length_mm':float(base[ix]*1000),'posed_length_mm':float(np.linalg.norm(q[ids[0]]-q[ids[1]])*1000),'corrected_length_mm':float(np.linalg.norm(q2[ids[0]]-q2[ids[1]])*1000),'vertices':ids.tolist(),'rest_midpoint':P[ids].mean(0).tolist(),'posed_midpoint':q[ids].mean(0).tolist(),'dominant_joints':[nodes[skin['joints'][J[v,W[v].argmax()]]]['name']for v in ids]})
(root/'v89-worst-edge-witness.json').write_text(json.dumps(sorted(rows,key=lambda x:-x['ratio'])[:20],indent=2))
def encode(rank,write=False):
 # Linear subspace of the actual pose corrections. Use same basis for normals.
 U=u[:,:rank];coeff=U*sing[:rank];basis=(U.T@flat)/np.maximum(sing[:rank,None],1e-12)
 nb=(U.T@norms.reshape(len(offs),-1))/np.maximum(sing[:rank,None],1e-12)
 scale=np.maximum(abs(coeff).max(0),1e-12);basis*=scale[:,None];nb*=scale[:,None];co=coeff/scale
 bpos=basis.reshape(rank,*P.shape);bnorm=nb.reshape(rank,*P.shape)
 # Positive-only split to avoid renderer-dependent negative morph weights, no shape lost.
 bp=np.concatenate([bpos,-bpos],0);bn=np.concatenate([bnorm,-bnorm],0)
 # Per-clip actual weights encoded into same basis; interpolate signed coefficients
 validation=[];max_error=0.
 for clip,(ts,w) in zip(d['animations'],tracks):
  for t in np.linspace(ts[0],ts[-1],25):
   ww=interp_w(ts,w,t);z=ww@co
   approx=np.einsum('k,kij->ij',z,bpos);true=np.einsum('k,kij->ij',ww,offs)
   q=pose(clip,float(t),approx);qtrue=pose(clip,float(t),true)
   err=float(np.linalg.norm(q-qtrue,axis=1).max());max_error=max(max_error,err)
   validation.append({'clip':clip['name'],'time':float(t),'baseline':resid(pose(clip,float(t),np.zeros_like(P))),'full':resid(qtrue),'compressed':resid(q),'max_pose_error_m':err})
 def stats(key):return {k:max(x[key][k]for x in validation)for k in ('max','p99','p999','edges_over_2')}
 result={'rank':rank,'positive_morphs':2*rank,'full_morphs':len(offs),'validation_poses':len(validation),'full':stats('full'),'compressed':stats('compressed'),'max_pose_error_m':max_error,'energy_fraction':float((sing[:rank]**2).sum()/(sing**2).sum())}
 if write:
  # Start from original V88 data, preserve exact original channels and all rig transforms.
  out=copy.deepcopy(d);binary=bytearray(b)
  def add(x,kind,target=None):
   x=np.ascontiguousarray(x,dtype='<f4');binary.extend(b'\0'*((-len(binary))%4));view={'buffer':0,'byteOffset':len(binary),'byteLength':x.nbytes}
   if target:view['target']=target
   idx=len(out['bufferViews']);out['bufferViews'].append(view);binary.extend(x.tobytes());j=len(out['accessors']);a={'bufferView':idx,'componentType':5126,'type':kind,'count':len(x)}
   if kind=='VEC3':a.update({'min':x.min(0).tolist(),'max':x.max(0).tolist()})
   elif kind=='SCALAR':a.update({'min':[float(x.min())],'max':[float(x.max())]})
   out['accessors'].append(a);return j
  node=next(i for i,n in enumerate(out['nodes'])if 'skin'in n);m=out['meshes'][out['nodes'][node]['mesh']];pr=m['primitives'][0]
  pr['targets']=[{'POSITION':add(x,'VEC3',34962),'NORMAL':add(y,'VEC3',34962)}for x,y in zip(bp,bn)]
  m['weights']=[0.]*len(bp);m.setdefault('extras',{})['targetNames']=[f'V89 basis {i:02}'for i in range(len(bp))]
  # split signed coefficients at *zero crossings* so linearly interpolated positive channels
  # exactly reconstruct the piecewise-linear signed coefficient trajectories.
  for clip,(ts,w) in zip(out['animations'],tracks):
   z=w@co;ts2=[];zs=[]
   for i in range(len(ts)-1):
    ts2.append(float(ts[i]));zs.append(z[i])
    crossings=[]
    for j in range(rank):
     if z[i,j]*z[i+1,j]<0:crossings.append(float(-z[i,j]/(z[i+1,j]-z[i,j])))
    for alpha in sorted(set(crossings)):
     t=float(ts[i]+(ts[i+1]-ts[i])*alpha)
     if t-ts2[-1]>1e-7 and float(ts[i+1])-t>1e-7:ts2.append(t);zs.append(z[i]*(1-alpha)+z[i+1]*alpha)
   ts2.append(float(ts[-1]));zs.append(z[-1]);zz=np.array(zs)
   q=np.concatenate([np.maximum(zz,0),np.maximum(-zz,0)],axis=1)
   j=len(clip['samplers']);clip['samplers'].append({'input':add(np.array(ts2),'SCALAR'),'output':add(q.ravel(),'SCALAR'),'interpolation':'LINEAR'});clip['channels'].append({'sampler':j,'target':{'node':node,'path':'weights'}})
  assert all(a['channels']==z['channels'][:-1] and a['samplers']==z['samplers'][:-1]for a,z in zip(d['animations'],out['animations']))
  binary.extend(b'\0'*((-len(binary))%4));out['buffers'][0]['byteLength']=len(binary)
  j=json.dumps(out,separators=(',',':')).encode();j+=b' '*((-len(j))%4);p=root/f'corrective-basis-{rank}.glb'
  p.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
  result['export_sha']=hashlib.sha256(p.read_bytes()).hexdigest();result['export_bytes']=p.stat().st_size
 return result
res=[encode(r)for r in [4,8,12,16,20,24,30,39]]
print(json.dumps(res,indent=2),flush=True)
passing=[r for r in res if r['compressed']['edges_over_2']==0 and r['max_pose_error_m']<.004]
if passing:
 best=min(passing,key=lambda r:r['rank']);best=encode(best['rank'],True)
else:best=None
(root/'v89-basis-trials.json').write_text(json.dumps({'trials':res,'selected':best},indent=2))
