"""Actual geometry and skeleton mirror, not a negative scale node. Mirror
positions, normals, triangle winding, rig transforms, inverse binds and clip
curves coherently. Same fictional animations and native hand topology."""
import sys,json,copy,struct,hashlib,numpy as np
from pathlib import Path
from pack_gauntlet_mobile import read_glb,accessor
src,out=map(Path,sys.argv[1:3]);d,b=read_glb(src);binary=bytearray(b);d=copy.deepcopy(d)
def add(a,kind,component,target=None,ext=False):
 a=np.ascontiguousarray(a);binary.extend(b'\0'*((-len(binary))%4));i=len(d['bufferViews']);v={'buffer':0,'byteOffset':len(binary),'byteLength':a.nbytes}
 if target:v['target']=target
 d['bufferViews'].append(v);binary.extend(a.tobytes());j=len(d['accessors']);q={'bufferView':i,'componentType':component,'type':kind,'count':len(a)}
 if ext:q.update({'min':a.min(0).tolist(),'max':a.max(0).tolist()})
 d['accessors'].append(q);return j
converted={};counts={}
def xform(i,semantic):
 key=(i,semantic)
 if key in converted:return converted[key]
 a=accessor(d,b,i);orig=d['accessors'][i]
 if semantic in ('POSITION','NORMAL','translation'):a[:,0]*=-1
 elif semantic=='TANGENT':a[:,0]*=-1;a[:,3]*=-1
 elif semantic=='rotation':a[:,1:3]*=-1
 elif semantic=='INDICES':a=a.reshape(-1,3)[:,[0,2,1]].reshape(-1,1)
 else:raise ValueError(semantic)
 j=add(a,orig['type'],orig['componentType'],34963 if semantic=='INDICES' else (34962 if semantic in ('POSITION','NORMAL','TANGENT') else None),semantic=='POSITION')
 counts[semantic]=counts.get(semantic,0)+len(a);converted[key]=j;return j
used={n['mesh']for n in d['nodes']if 'mesh'in n}
for i in used:
 for p in d['meshes'][i]['primitives']:
  for key in ('POSITION','NORMAL','TANGENT'):
   if key in p['attributes']:p['attributes'][key]=xform(p['attributes'][key],key)
  if 'indices'in p:p['indices']=xform(p['indices'],'INDICES')
for n in d['nodes']:
 if 'translation'in n:n['translation'][0]*=-1
 if 'rotation'in n:n['rotation'][1]*=-1;n['rotation'][2]*=-1
 if 'matrix'in n:
  a=np.array(n['matrix']).reshape(4,4);sg=np.array([-1,1,1,1]);n['matrix']=(a*sg[None,:]*sg[:,None]).ravel().tolist()
 if 'hero_gauntletRig'in n.get('name',''):n['name']=n['name'].replace('hero_gauntletRig','hero_support_handRig')
for skin in d['skins']:
 i=skin['inverseBindMatrices'];a=d['accessors'][i];v=d['bufferViews'][a['bufferView']]
 z=np.frombuffer(b,dtype='<f4',count=a['count']*16,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,4,4).copy()
 sg=np.array([-1,1,1,1],np.float32);z*=sg[None,:,None]*sg[None,None,:];skin['inverseBindMatrices']=add(z.reshape(-1,16),'MAT4',5126);skin['name']='V91 left continuous native skin'
for a in d['animations']:
 # Different channels may share a sampler for identical data; clone by semantic.
 cache={}
 for c in a['channels']:
  sem=c['target']['path'];i=c['sampler']
  if sem not in ('translation','rotation'):continue
  k=(i,sem)
  if k not in cache:
   s=copy.deepcopy(a['samplers'][i]);assert s['interpolation']=='LINEAR';s['output']=xform(s['output'],sem);cache[k]=len(a['samplers']);a['samplers'].append(s)
  c['sampler']=cache[k]
 # Compact sampler table, preserving channel data.
 ids=sorted(set(c['sampler']for c in a['channels']));mp={i:j for j,i in enumerate(ids)};a['samplers']=[a['samplers'][i]for i in ids]
 for c in a['channels']:c['sampler']=mp[c['sampler']]
binary.extend(b'\0'*((-len(binary))%4));d['buffers'][0]['byteLength']=len(binary);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
r={'mirrored_accessors':counts,'skin_joints':len(d['skins'][0]['joints']),'animations':[a['name']for a in d['animations']],'output_sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'scope':'exact reflected geometry/rig/clips, no negative node scale, visual-only support asset'}
out.with_suffix('.json').write_text(json.dumps(r,indent=2));print(r)
