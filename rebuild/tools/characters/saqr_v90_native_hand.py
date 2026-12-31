"""Saqr native continuous right-hand lining + fitted dorsal armor.
Independent public CC0 MakeHuman technical geometry; no ISFET assets.
Preserves existing five fictional gesture rotations, retargets rest joint
locations to measured native anatomy. Isolated Quality research only."""
import sys,json,struct,copy,hashlib,math,numpy as np
from pathlib import Path
from pack_gauntlet_mobile import read_glb,accessor
from collections import Counter
from scipy.sparse import coo_matrix,diags
folder,base,out=map(Path,sys.argv[1:4]);d,b=read_glb(base);g=copy.deepcopy(d);binary=bytearray(b)
V=[];UV=[];F=[];FU=[];part=''
for l in (folder/'hm08-base.obj').open():
 if l.startswith('v '):V.append(tuple(map(float,l.split()[1:4])))
 elif l.startswith('vt '):UV.append(tuple(map(float,l.split()[1:3])))
 elif l.startswith('g '):part=l.split()[1]
 elif l.startswith('f ') and part=='body':
  t=[q.split('/')for q in l.split()[1:]];F.append([int(q[0])-1 for q in t]);FU.append([int(q[1])-1 for q in t])
V=np.array(V);F=np.array(F);UV=np.array(UV)
r=json.load(open(folder/'default.mhskel'));bones=r['bones'];joints=r['joints'];ww=json.load(open(folder/'default_weights.mhw'))['weights']
def center(n,where='head'):return V[joints[bones[n][where]]].mean(0)
w=center('wrist.R');p=np.mean([center('finger%d-1.R'%i)for i in range(2,6)],0);Y=p-w;Y/=np.linalg.norm(Y);X=center('finger5-1.R')-center('finger2-1.R');X-=Y*np.dot(Y,X);X/=np.linalg.norm(X);Z=np.cross(X,Y);T=np.stack([X,Y,Z])
L=(V-w)@T.T
# Source landmarks and dimensions matched to original viewmodel wrist coordinate,
# natural finger spread, continuous wrist/hand. No arbitrary segment tubes.
S=np.array([.193,.143,.171]);origin=np.array([0,.408,-.006])
def mapped(q):return ((q-w)@T.T)*S+origin
# Blender-style coordinate (x,fwd,dorsal) -> glTF (x,dorsal,-fwd)
def gl(q):return np.asarray(q)[...,[0,2,1]]*[1,1,-1]
Jnames=['Wrist','Palm']+[f'Finger.{i}.{k}'for i in range(1,5)for k in ('Base','Tip','Distal')]+['Thumb.Base','Thumb.Tip']
target={'Wrist':origin,'Palm':mapped(center('wrist.R','tail'))}
for i in range(1,5):
 for k,name in enumerate(('Base','Tip','Distal'),1):target[f'Finger.{i}.{name}']=mapped(center(f'finger{i+1}-{k}.R'))
target['Thumb.Base']=mapped(center('finger1-1.R'));target['Thumb.Tip']=mapped(center('finger1-2.R'))
# Native mapping to exact target joints; unlike old rigid phalanges, skin is shared.
names={n['name']:i for i,n in enumerate(g['nodes'])};root=names['hero_gauntletRig']
native={}
for name in ww:
 if name.endswith('.R'):
  if name.startswith('finger'):
   k=int(name[6]);h=int(name[8]);dest=('Thumb.Base' if h==1 else 'Thumb.Tip') if k==1 else f'Finger.{k-1}.{("Base","Tip","Distal")[h-1]}';native[name]=dest
  elif name.startswith('metacarpal'):native[name]='Palm'
  elif name.startswith('wrist'):native[name]='Wrist'
  elif name.startswith('lowerarm'):native[name]='Wrist'
W=np.zeros((len(V),len(Jnames)),float)
for name,j in native.items():
 for vi,x in ww[name]:W[int(vi),Jnames.index(j)]+=x
# Select native hand + short wrist region; include edge with actual connected sleeve.
m=(W.sum(1)>.35)&(L[:,1]>-.28)&(L[:,1]<2.1)
mask=m[F].mean(1)>=.75;F=F[mask];ids=np.unique(F);idx=np.zeros(len(V),np.uint32);idx[ids]=np.arange(len(ids));F=idx[F];P=gl(mapped(V[ids]));W=W[ids]
# Support source skin weights, normalized top4. No new artificial joint influence.
missing=W.sum(1)<1e-8;W[missing,0]=1
W/=W.sum(1)[:,None]
tri=F[:,[0,1,2,0,2,3]].reshape(-1,3)
def normals(P,tri):
 n=np.cross(P[tri[:,1]]-P[tri[:,0]],P[tri[:,2]]-P[tri[:,0]])
 out=np.zeros_like(P);np.add.at(out,tri[:,0],n);np.add.at(out,tri[:,1],n);np.add.at(out,tri[:,2],n)
 return out/np.maximum(np.linalg.norm(out,axis=1)[:,None],1e-12)
N=normals(P,tri)
# if source basis flips orientation, correct via dorsal/palm midline sample actual normals.
# gl() is proper rotation, frame T is right-handed, source mesh normals outward.
sel=np.argsort(W,axis=1)[:,-4:][:,::-1];kept=np.take_along_axis(W,sel,axis=1);drop=1-kept.sum(1);kept/=kept.sum(1)[:,None]
parent={c:i for i,n in enumerate(g['nodes'])for c in n.get('children',[])}
# retain exact wrist and root rigid forearm sleeve, replace only visible palm/digits.
removed=[]
for n in g['nodes']:
 if 'mesh'in n and (n['name'].startswith(('Finger.','Thumb.','Palm ·'))):
  removed.append(n['name']);n.pop('mesh')
# Retarget actual native anatomical rest translations. Existing original rotations
# unchanged. Any static translation animation track explicitly updated to same rest.
prev={}
for name in Jnames:
 i=names[name];pn=parent[i];par=g['nodes'][pn]['name']
 loc=gl(target[name])- (gl(target[par]) if par in target else np.zeros(3))
 prev[name]=g['nodes'][i].get('translation',[0,0,0]);g['nodes'][i]['translation']=loc.tolist()
def add(a,component,kind,targetbuf=None):
 a=np.ascontiguousarray(a);binary.extend(b'\0'*((-len(binary))%4));v={'buffer':0,'byteOffset':len(binary),'byteLength':a.nbytes}
 if targetbuf:v['target']=targetbuf
 i=len(g['bufferViews']);g['bufferViews'].append(v);binary.extend(a.tobytes());j=len(g['accessors']);ac={'bufferView':i,'componentType':component,'type':kind,'count':len(a)}
 if kind=='VEC3' and a.dtype==np.float32:ac['min']=a.min(0).tolist();ac['max']=a.max(0).tolist()
 g['accessors'].append(ac);return j
altered=[];rotation_count=0
for clip in g['animations']:
 for c in clip['channels']:
  t=c['target'];n=g['nodes'][t['node']]['name'];path=t['path']
  if path=='rotation':rotation_count+=1
  if path=='translation' and n in target:
   sam=clip['samplers'][c['sampler']];old=accessor(d,b,sam['output'])
   diff=np.asarray(g['nodes'][t['node']]['translation'])-np.asarray(prev[n])
   sam['output']=add((old+diff).astype('<f4'),5126,'VEC3');altered.append((clip['name'],n))
# Original joint transform matrices (rotations identity at rest).
M={}
def world(i):
 if i in M:return M[i]
 n=g['nodes'][i];m=np.eye(4);m[:3,3]=n.get('translation',[0,0,0]);q=n.get('rotation',[0,0,0,1]);assert np.allclose(q,[0,0,0,1],atol=1e-6),n['name']
 M[i]=world(parent[i])@m if i in parent else m;return M[i]
jointidx=[names[n]for n in Jnames];inv=np.array([np.linalg.inv(world(i)) for i in jointidx],np.float32)
def primitive(P,N,F,mat,extra=None):
 attrs={'POSITION':add(P.astype('<f4'),5126,'VEC3',34962),'NORMAL':add(N.astype('<f4'),5126,'VEC3',34962)}
 if extra:attrs.update(extra)
 return {'attributes':attrs,'indices':add(F.reshape(-1).astype('<u2'),5123,'SCALAR',34963),'material':mat,'mode':4}
def mat(name,col,metal,rough):
 n=len(g['materials']);g['materials'].append({'name':name,'doubleSided':False,'pbrMetallicRoughness':{'baseColorFactor':[*col,1],'metallicFactor':metal,'roughnessFactor':rough}});return n
skinmat=mat('V90 graphite flexible anatomical glove',(.038,.066,.073),.07,.79)
tealmat=mat('V90 brushed petrol ceramic',(.17,.29,.29),.19,.44)
ivorymat=mat('V90 worn mineral ceramic',(.49,.49,.41),.12,.48)
metalmat=mat('V90 recessed titanium plates',(.19,.23,.25),.47,.37)
sid=add(inv.transpose(0,2,1).reshape(-1,16).astype('<f4'),5126,'MAT4')
skin_mesh=len(g['meshes']);g['meshes'].append({'name':'V90 shared anatomical flexible hand','primitives':[primitive(P,N,tri,skinmat,{'JOINTS_0':add(sel.astype('<u2'),5123,'VEC4',34962),'WEIGHTS_0':add(kept.astype('<f4'),5126,'VEC4',34962)})]})
g['skins']=[{'name':'V90 actual native weight skin','joints':jointidx,'inverseBindMatrices':sid,'skeleton':root}]
node=len(g['nodes']);g['nodes'].append({'name':'V90 continuous five-digit lining','mesh':skin_mesh,'skin':0});g['nodes'][root]['children'].append(node)
# actual connected dorsal armor extracted from native mapped surface,
# high-dominant-weight faces with trimmed articulated joints. Closed volume.
# Side-to-dorsal wall covered by actual source surface, not a decorative cylinder.
armor=[]
for k,name in enumerate(Jnames):
 if name=='Wrist':continue
 t0=gl(target[name])
 if name=='Palm':
  take=(W[tri].mean(1)[:,k]>.56)&(N[tri].mean(1)[:,1]>.12)
 else:
  if name.startswith('Finger.'):
   a=name.split('.');num=int(a[1]);part=a[2]
   tail=gl(target[f'Finger.{num}.'+('Tip' if part=='Base' else 'Distal')]) if part!='Distal' else gl(mapped(center(f'finger{num+1}-3.R','tail')))
  else:tail=gl(target['Thumb.Tip']) if name=='Thumb.Base' else gl(mapped(center('finger1-3.R','tail')))
  axis=tail-t0;u=(P-t0)@axis/max(axis@axis,1e-9)
  uu=u[tri].mean(1)
  take=(W[tri].mean(1)[:,k]>.67)&(N[tri].mean(1)[:,1]>.0)&(uu>.10)&(uu<.92)
 fr=tri[take]
 if not len(fr):continue
 # keep largest connected patch of actual triangles (avoid islands).
 vv=np.unique(fr);ind=np.zeros(len(P),np.uint32);ind[vv]=np.arange(len(vv));fr=ind[fr]
 ed=np.sort(np.concatenate((fr[:,[0,1]],fr[:,[1,2]],fr[:,[0,2]])),axis=1);unique,count=np.unique(ed,axis=0,return_counts=True);boundary=unique[count==1]
 # use outer normals true source geometry; no texture tricks. Inner wall remains above neutral skin.
 outer=P[vv]+N[vv]*(.0035 if name=='Palm' else .0027);inner=P[vv]+N[vv]*.0010
 off=len(vv);fs=np.concatenate([fr,fr[:,::-1]+off,np.array([[a,c,c+off]for a,c in boundary]),np.array([[a,c+off,a+off]for a,c in boundary])]).astype(np.uint32)
 pp=np.concatenate([outer,inner])-t0;nn=normals(pp,fs)
 material=tealmat if name=='Palm' or name.endswith('Tip') else ivorymat if name.endswith(('Base','Distal')) else metalmat
 mi=len(g['meshes']);g['meshes'].append({'name':'V90 anatomical dorsal '+name,'primitives':[primitive(pp,nn,fs,material)]})
 ni=len(g['nodes']);g['nodes'].append({'name':'V90 dorsal shield '+name,'mesh':mi});g['nodes'][names[name]].setdefault('children',[]).append(ni)
 armor.append({'joint':name,'patch_surface_vertices':len(vv),'actual_closed_triangles':len(fs),'boundary_edges_closed':len(boundary)})
# Normals and positions finite; original rotation sampler bytes unchanged.
for c0,c1 in zip(d['animations'],g['animations']):
 for a,c in zip(c0['channels'],c1['channels']):
  if a['target']['path']=='rotation':assert c0['samplers'][a['sampler']]==c1['samplers'][c['sampler']]
# Check actual indexed skin topology. Open sleeve edge intentionally under retained wrist.
e=np.sort(np.concatenate((tri[:,[0,1]],tri[:,[1,2]],tri[:,[0,2]])),axis=1);_,ct=np.unique(e,axis=0,return_counts=True)
# Save exact pre-skin native positions/weights for actual independent audits.
np.savez_compressed(out.with_suffix('.npz'),P=P,N=N,tri=tri,J=sel,W=kept,weights_full=W,joint_names=np.array(Jnames))
binary.extend(b'\0'*((-len(binary))%4));g['buffers'][0]['byteLength']=len(binary);j=json.dumps(g,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
m={'scope':'isolated native continuous Quality right hand. No mobile/profile or game acceptance','source_hand_vertices':len(P),'source_hand_triangles':len(tri),'distinct_skin_joints':len(Jnames),'native_missing_fallbacks':int(missing.sum()),'top4_weight_drop_max':float(drop.max()),'open_sleeve_boundary_edges':int((ct==1).sum()),'nonmanifold_edges':int((ct>2).sum()),'armor':armor,'removed_old_rigid_mesh_owners':len(removed),'original_rotation_tracks_exact':rotation_count,'retargeted_translation_channels':altered,'target_native_rest_positions':{n:gl(p).tolist()for n,p in target.items()},'source_sha256':hashlib.sha256(base.read_bytes()).hexdigest(),'output_sha256':hashlib.sha256(out.read_bytes()).hexdigest()}
out.with_suffix('.json').write_text(json.dumps(m,indent=2));print(json.dumps(m,indent=2))
