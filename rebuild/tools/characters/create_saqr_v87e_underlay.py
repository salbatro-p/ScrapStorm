"""Independent glTF skin experiment using the actual mapped CC0 anatomical
surface; original exact animated rigid nodes used as skin joint transforms.
No production integration or mobile pack claim."""
import sys,struct,json,copy,hashlib,numpy as np
from pathlib import Path
from pack_gauntlet_mobile import read_glb,accessor
src,seed,out=map(Path,sys.argv[1:4]);g,b=read_glb(src);d=copy.deepcopy(g);binary=bytearray(b)
a=np.load(seed);P=a['positions'].astype(float);n=a['normals'].astype(float);F=a['faces'];W=a['weights'].astype(float);names=a['names'].tolist()
# Blender Z-up forward +Y -> glTF Y-up forward -Z.
P=P[:,[0,2,1]];P[:,2]*=-1;n=n[:,[0,2,1]];n[:,2]*=-1
unique=np.unique(F);idx=np.zeros(len(P),np.uint32);idx[unique]=np.arange(len(unique));F=idx[F]
P=P[unique];n=n[unique];W=W[unique]
# Up to four native grouped influences, normalized. Report discarded weight.
sel=np.argsort(W,axis=1)[:,-4:][:,::-1];kept=np.take_along_axis(W,sel,axis=1);dropped=1-kept.sum(1);kept/=kept.sum(1)[:,None]
N={n['name']:i for i,n in enumerate(d['nodes'])};joints=[N['heroRig' if name=='Root' else name] for name in names]
parent={c:i for i,n in enumerate(d['nodes'])for c in n.get('children',[])}
def rot(q):
 x,y,z,w=q
 return np.array([[1-2*y*y-2*z*z,2*x*y-2*z*w,2*x*z+2*y*w],[2*x*y+2*z*w,1-2*x*x-2*z*z,2*y*z-2*x*w],[2*x*z-2*y*w,2*y*z+2*x*w,1-2*x*x-2*y*y]])
def local(n):
 if 'matrix'in n:return np.array(n['matrix']).reshape(4,4).T
 m=np.eye(4);m[:3,:3]=rot(n.get('rotation',[0,0,0,1]))@np.diag(n.get('scale',[1,1,1]));m[:3,3]=n.get('translation',[0,0,0]);return m
M={}
def go(i):
 if i not in M:M[i]=(go(parent[i])@local(d['nodes'][i])) if i in parent else local(d['nodes'][i])
 return M[i]
for i in range(len(d['nodes'])):go(i)
inv=np.array([np.linalg.inv(M[i]) for i in joints],np.float32)
root=N['heroRig'];assert np.allclose(M[root],np.eye(4),atol=1e-6)
# Skin rest identity: exact source points preserved after applying all binds.
pv=np.column_stack((P,np.ones(len(P))))
recon=np.zeros_like(pv)
for i in range(4):
 mm=np.einsum('nij,njk->nik',np.array([M[j] for j in joints])[sel[:,i]],inv[sel[:,i]])
 recon+=np.einsum('nij,nj->ni',mm,pv)*kept[:,i,None]
assert np.max(abs(recon[:,:3]-P))<1e-6
def add(arr,component,kind,target=None):
 arr=np.ascontiguousarray(arr);binary.extend(b'\0'*((-len(binary))%4));v=len(d['bufferViews']);bv={'buffer':0,'byteOffset':len(binary),'byteLength':arr.nbytes}
 if target:bv['target']=target
 d['bufferViews'].append(bv);binary.extend(arr.tobytes());i=len(d['accessors']);a={'bufferView':v,'componentType':component,'type':kind,'count':len(arr)}
 if kind=='VEC3' and target==34962 and arr.dtype==np.float32:a['min']=arr.min(0).tolist();a['max']=arr.max(0).tolist()
 d['accessors'].append(a);return i
# No triangles duplicated across seams: shared indexed vertices with actual
# geometry and original normalized grouped weights.
attrs={'POSITION':add(P.astype('<f4'),5126,'VEC3',34962),'NORMAL':add(n.astype('<f4'),5126,'VEC3',34962),'JOINTS_0':add(sel.astype('<u2'),5123,'VEC4',34962),'WEIGHTS_0':add(kept.astype('<f4'),5126,'VEC4',34962)}
ids=add(F[:,[0,1,2,0,2,3]].reshape(-1).astype('<u2'),5123,'SCALAR',34963)
mat=len(d['materials']);d['materials'].append({'name':'V87E internal flexible pressure fabric','doubleSided':True,'pbrMetallicRoughness':{'baseColorFactor':[.018,.041,.046,1],'roughnessFactor':.85,'metallicFactor':.0}})
mesh=len(d['meshes']);d['meshes'].append({'name':'Continuous skinned internal seam underlay','primitives':[{'attributes':attrs,'indices':ids,'material':mat,'mode':4}]})
ib=add(inv.transpose(0,2,1).reshape(-1,16).astype('<f4'),5126,'MAT4')
d['skins']=[{'name':'Saqr experimental shared joint skin','joints':joints,'inverseBindMatrices':ib,'skeleton':root}]
new=len(d['nodes']);d['nodes'].append({'name':'V87E continuous flexible lining','mesh':mesh,'skin':0});d['nodes'][root].setdefault('children',[]).append(new)
assert d['animations']==g['animations']
binary.extend(b'\0'*((-len(binary))%4));d['buffers'][0]['byteLength']=len(binary)
j=json.dumps(d,separators=(',',':'),ensure_ascii=False).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
# Count genuine shared edges on continuous mesh; some deliberate open
# boundary still exists at excluded head, not arbitrary detached joint seams.
tri=F[:,[0,1,2,0,2,3]].reshape(-1,3)
e=np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1);_,counts=np.unique(e,axis=0,return_counts=True)
rep={'original_exact_animation_clips':len(g['animations']),'original_exact_animation_channels':sum(len(a['channels'])for a in g['animations']),'skin_vertices':len(P),'skin_triangles':len(tri),'skin_joints':len(joints),'rest_reconstruction_max_m':float(np.max(np.linalg.norm(recon[:,:3]-P,axis=1))), 'top4_discard_weight_max':float(dropped.max()),'top4_discard_weight_p99':float(np.quantile(dropped,.99)),'shared_interior_edges':int(np.count_nonzero(counts==2)),'open_boundary_edges_head_and_native_openings':int(np.count_nonzero(counts==1)),'nonmanifold_edges':int(np.count_nonzero(counts>2)),'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'candidate_sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'scope':'isolated skinned underlay; runtime importer compatibility and visual skin behavior must be tested; rigid mobile pack unsupported'}
out.with_suffix('.json').write_text(json.dumps(rep,indent=2));print(json.dumps(rep))
