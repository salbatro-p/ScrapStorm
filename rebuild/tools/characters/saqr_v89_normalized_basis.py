"""Use convex blend-shape weights for Godot's actual normalized importer.
Source rank-24 positive basis can sum >1; scale shape basis and add explicit
zero-offset target so every serialized frame sums to one. No artist claim."""
import sys,struct,json,numpy as np,hashlib
from pathlib import Path
from pack_gauntlet_mobile import read_glb,accessor
src,out=map(Path,sys.argv[1:3]);d,b=read_glb(src);binary=bytearray(b)
node=next(i for i,n in enumerate(d['nodes'])if 'skin'in n);m=d['meshes'][d['nodes'][node]['mesh']];p=m['primitives'][0];old=p['targets'];N=len(old)
tracks=[]
for clip in d['animations']:
 c=next(c for c in clip['channels']if c['target']['path']=='weights');sam=clip['samplers'][c['sampler']]
 ts=accessor(d,b,sam['input']).ravel();w=accessor(d,b,sam['output']).reshape(-1,N);tracks.append((sam,ts,w))
scale=max(1.,max(float(w.sum(1).max())for _,_,w in tracks))*1.00001
def add(a,kind,target=None):
 a=np.ascontiguousarray(a,dtype='<f4');binary.extend(b'\0'*((-len(binary))%4));v={'buffer':0,'byteOffset':len(binary),'byteLength':a.nbytes}
 if target:v['target']=target
 i=len(d['bufferViews']);d['bufferViews'].append(v);binary.extend(a.tobytes());j=len(d['accessors']);x={'bufferView':i,'componentType':5126,'type':kind,'count':len(a)}
 if kind=='VEC3':x.update({'min':a.min(0).tolist(),'max':a.max(0).tolist()})
 else:x.update({'min':[float(a.min())],'max':[float(a.max())]})
 d['accessors'].append(x);return j
# replace data via new accessors, preserve old underlying buffer and indices
for target in old:
 for k,idx in target.items():
  ac=d['accessors'][idx];view=d['bufferViews'][ac['bufferView']];a=np.ascontiguousarray(accessor(d,b,idx)*scale,dtype='<f4')
  pos=view.get('byteOffset',0)+ac.get('byteOffset',0)
  assert view.get('byteStride',12)==12 and view['byteLength']==a.nbytes
  binary[pos:pos+a.nbytes]=a.tobytes();ac['min']=a.min(0).tolist();ac['max']=a.max(0).tolist()
p['targets']=list(old)
p['targets'].append({k:add(np.zeros_like(accessor(d,b,v)),'VEC3',34962)for k,v in old[0].items()})
m['weights']=[0.]*N+[1.];m['extras']['targetNames'].append('V89 basis neutral complement')
max_err=0
for sam,ts,w in tracks:
 q=w/scale;z=np.concatenate([q,1-q.sum(1)[:,None]],axis=1)
 assert z.min()>=0 and np.max(abs(z.sum(1)-1))<1e-6
 sam['output']=add(z.ravel(),'SCALAR')
 max_err=max(max_err,float(np.max(abs(w-z[:,:N]*scale))))
# Corrective arrays overwritten exactly; old shorter weight accessors remain unreferenced for audit.
binary.extend(b'\0'*((-len(binary))%4));d['buffers'][0]['byteLength']=len(binary);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
print(json.dumps({'source_morphs':N,'normalized_morphs':N+1,'scale':scale,'coefficient_identity_max_error':max_err,'output_sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'bytes':out.stat().st_size,'scope':'serialized mathematical identity; native engine sample error and rendering still required'}))
