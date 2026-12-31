"""V89 pose-corrective morph research: actual GLB data and clip transforms.
Morphs are local corrective offsets preceding skinning, with original channels unchanged.
No production integration or mobile art acceptance."""
import sys,os,json,copy,struct,hashlib,numpy as np
from pathlib import Path
from scipy.sparse import coo_matrix,diags
root,glb=map(Path,sys.argv[1:3]);root.mkdir(exist_ok=True,parents=True)
here=Path(__file__).resolve().parent
args=sys.argv[:];sys.argv=[str(here/'audit_saqr_v87e_skin.py'),str(glb),str(root/'unused.json')]
exec((here/'audit_saqr_v87e_skin.py').read_text().split('rest=evaluate(None,0)')[0],globals())
sys.argv=args
N=len(P);A0,B0=ed.T;K=len(ed)
edgeweight=(.010/np.maximum(base,.00015))**1.15
edgeweight=np.clip(edgeweight,.20,24.)
degree=np.bincount(np.r_[A0,B0],weights=np.r_[edgeweight,edgeweight],minlength=N)
def addat(i,z):
 return np.stack([np.bincount(i,weights=z[:,k],minlength=N)for k in range(3)],axis=1)
def posed_affine(clip,t):
 M=matr(clip,t)
 B=(M[J]*W[:,:,None,None]).sum(1)
 return B[:,:3,:3],B[:,:3,3]
def metrics(q):
 rat=np.linalg.norm(q[A0]-q[B0],axis=1)/base
 return {'p99':float(np.quantile(rat,.99)),'p999':float(np.quantile(rat,.999)),'max':float(rat.max()),'min':float(rat.min()),'edges_over_2':int((rat>2).sum())}
# Smooth region around actual overstretched edges, not across unrelated body components.
r=np.r_[A0,B0];c=np.r_[B0,A0]
adj=coo_matrix((np.ones(len(c)),(r,c)),shape=(N,N)).tocsr();adj=diags(1/np.maximum(np.asarray(adj.sum(1)).ravel(),1))@adj
def relax(q0,iterations=48,limit=.035,target_max=1.25):
 q=q0.copy()
 ratio=np.linalg.norm(q0[A0]-q0[B0],axis=1)/base
 active=np.zeros(N);np.maximum.at(active,A0,np.clip((ratio-1.12)/.7,0,1));np.maximum.at(active,B0,np.clip((ratio-1.12)/.7,0,1))
 # diffusion of mobility only over actual indexed topology; inactive bone-owned mesh remains unchanged
 for i in range(4):active=np.maximum(active,.75*(adj@active))
 w=active
 # actual edge constraints, anchor positions to original skin and limit corrections in world-space
 for k in range(iterations):
  e=q[A0]-q[B0];length=np.linalg.norm(e,axis=1);maxlen=base*target_max;minlen=base*.62
  violation=length-np.clip(length,minlen,maxlen)
  move=e*(violation/np.maximum(length,1e-12)*edgeweight)[:,None]
  denom=np.maximum(w[A0]+w[B0],1e-10)
  dx=addat(A0,-move*(w[A0]/denom)[:,None])+addat(B0,move*(w[B0]/denom)[:,None])
  d=dx/np.maximum(degree,1)[:,None]
  q+=.92*d-.002*(q-q0)*w[:,None]
  delta=q-q0
  # avoid huge anatomical displacement at a weakly constrained joint
  q=q0+delta*np.minimum(1,limit/np.maximum(np.linalg.norm(delta,axis=1),1e-12))[:,None]
 return q,q-q0,w
def correction(clip,t,limit,targetmax,iterations):
 M,off=posed_affine(clip,t);q=np.einsum('nij,nj->ni',M,P)+off
 target,delta,mobility=relax(q,iterations,limit,targetmax)
 # invert actual blended affine via SVD, reject strong amplification from near-singular matrices
 U,S,Vt=np.linalg.svd(M);invM=np.einsum('nji,nj,nkj->nik',Vt,1/np.maximum(S,.15),U)
 local=np.einsum('nij,nj->ni',invM,delta)
 # cap local amplitude as well; preserve original rest geometry
 mag=np.linalg.norm(local,axis=1);local*=np.minimum(1,.075/np.maximum(mag,1e-12))[:,None]
 exact=np.einsum('nij,nj->ni',M,P+local)+off
 return local,metrics(q),metrics(exact),float(np.linalg.norm(exact-q,axis=1).max()),int((mobility>0).sum())
def evaluate_variant(name,limit,cap,iters,frames):
 cor=[];met=[];test=[];tracks=[]
 for clip in d['animations']:
  tmax=max(float(accessor(d,b,s['input']).max())for s in clip['samplers'])
  ts=np.linspace(0,tmax,frames);start=len(cor)
  for t in ts:
   off,old,new,shift,active=correction(clip,float(t),limit,cap,iters)
   cor.append(off.astype(np.float32));met.append({'clip':clip['name'],'time':float(t),'old':old,'new':new,'max_shift_m':shift,'active_vertices':active})
  tracks.append((clip['name'],ts,start,len(cor)))
  # 17 samples per animation, including between authored corrective poses
  for t in np.linspace(0,tmax,17):
   i=int(np.clip(np.searchsorted(ts,t)-1,0,len(ts)-2))
   u=float(np.clip((t-ts[i])/max(ts[i+1]-ts[i],1e-10),0,1))
   off=cor[start+i]*(1-u)+cor[start+i+1]*u
   M,shift=posed_affine(clip,float(t));q=np.einsum('nij,nj->ni',M,P)+shift
   new=np.einsum('nij,nj->ni',M,P+off)+shift
   test.append({'clip':clip['name'],'time':float(t),'authored_sample':bool(np.min(abs(ts-t))<1e-8),'old':metrics(q),'new':metrics(new),'max_shift_m':float(np.linalg.norm(new-q,axis=1).max())})
 def stats(rows,field):
  return {k:max(x[field][k]for x in rows)for k in ['p99','p999','max','edges_over_2']}
 hold=[x for x in test if not x['authored_sample']]
 result={'name':name,'authored_samples':len(met),'validation_samples':len(test),'holdout_samples':len(hold),'old':stats(test,'old'),'new':stats(test,'new'),'holdout_old':stats(hold,'old'),'holdout_new':stats(hold,'new'),'max_world_shift_m':max(x['max_shift_m']for x in test),'training':met,'validation':test}
 print(name,result['old'],result['new'],result['holdout_new'],flush=True)
 return result,np.array(cor),tracks
def write_morphs(path,cor,tracks):
 g=copy.deepcopy(d);binary=bytearray(b)
 def add(arr,kind,target=None):
  arr=np.ascontiguousarray(arr,dtype='<f4');binary.extend(b'\0'*((-len(binary))%4));idx=len(g['bufferViews']);view={'buffer':0,'byteOffset':len(binary),'byteLength':arr.nbytes}
  if target:view['target']=target
  g['bufferViews'].append(view);binary.extend(arr.tobytes());a={'bufferView':idx,'componentType':5126,'type':kind,'count':len(arr)}
  if kind=='SCALAR':a.update({'min':[float(arr.min())],'max':[float(arr.max())]})
  if kind=='VEC3':a.update({'min':arr.min(0).tolist(),'max':arr.max(0).tolist()})
  i=len(g['accessors']);g['accessors'].append(a);return i
 node=next(i for i,n in enumerate(g['nodes'])if 'skin'in n);me=g['meshes'][g['nodes'][node]['mesh']];pr=me['primitives'][0];pr['targets']=[]
 # Correct morph normals in pre-skin mesh space, from actual triangles.
 def normal(x):
  n=np.cross(x[F[:,1]]-x[F[:,0]],x[F[:,2]]-x[F[:,0]])
  ans=addat(F[:,0],n)+addat(F[:,1],n)+addat(F[:,2],n);return ans/np.maximum(np.linalg.norm(ans,axis=1)[:,None],1e-12)
 n0=normal(P)
 for offset in cor:
  pr['targets'].append({'POSITION':add(offset,'VEC3',34962),'NORMAL':add(normal(P+offset)-n0,'VEC3',34962)})
 me['weights']=[0.]*len(cor);me.setdefault('extras',{})['targetNames']=[f'V89 corrective {i:03}'for i in range(len(cor))]
 for clip,(_,ts,start,end) in zip(g['animations'],tracks):
  assert len(ts)==end-start
  weights=np.zeros((len(ts),len(cor)),np.float32);weights[np.arange(len(ts)),start+np.arange(len(ts))]=1.
  si=len(clip['samplers']);clip['samplers'].append({'input':add(ts,'SCALAR'),'output':add(weights.ravel(),'SCALAR'),'interpolation':'LINEAR'})
  clip['channels'].append({'sampler':si,'target':{'node':node,'path':'weights'}})
 # verify all old clip data unchanged; only append morph animation
 for old,new in zip(d['animations'],g['animations']):
  assert old['channels']==new['channels'][:-1] and old['samplers']==new['samplers'][:-1]
 binary.extend(b'\0'*((-len(binary))%4));g['buffers'][0]['byteLength']=len(binary)
 j=json.dumps(g,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
 path.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
 return {'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'morphs':len(cor),'original_channels':sum(len(a['channels'])for a in d['animations']),'added_morph_channels':len(tracks),'bytes':path.stat().st_size}
results=[]
for name,limit,cap,iters,frames in [('D',.043,1.16,150,9),('E',.043,1.16,150,13)]:
 res,cor,tracks=evaluate_variant(name,limit,cap,iters,frames);results.append(res)
 res['export']=write_morphs(root/f'corrective-{name}.glb',cor,tracks)
 (root/f'v89-{name}-measurements.json').write_text(json.dumps(res,indent=2))
(root/'v89-weighted-comparison.json').write_text(json.dumps([{k:v for k,v in row.items()if k not in ('training','validation')}for row in results],indent=2))
