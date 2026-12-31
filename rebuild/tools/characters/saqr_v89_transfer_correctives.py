"""Transfer exact tested pose correctives to an independently authored casing,
only when underlying geometry, bindings and clip data are byte-equivalent."""
import sys,json,struct,copy,hashlib,numpy as np
from pathlib import Path
from pack_gauntlet_mobile import read_glb,accessor
old,new,out=map(Path,sys.argv[1:4]);s,sb=read_glb(old);d,b=read_glb(new);binary=bytearray(b)
def skin_info(g): 
 node=next(i for i,n in enumerate(g['nodes'])if 'skin'in n);me=g['meshes'][g['nodes'][node]['mesh']];return node,me,me['primitives'][0]
sn,sm,sp=skin_info(s);dn,dm,dp=skin_info(d)
for k in sp['attributes']:
 assert np.array_equal(accessor(s,sb,sp['attributes'][k]),accessor(d,b,dp['attributes'][k])),k
assert np.array_equal(accessor(s,sb,sp['indices']),accessor(d,b,dp['indices']))
assert [s['nodes'][i]['name'] for i in s['skins'][0]['joints']]==[d['nodes'][i]['name'] for i in d['skins'][0]['joints']]
# inverse binds accessor MAT4 handled as raw buffer bytes
def raw(g,buf,idx):
 a=g['accessors'][idx];v=g['bufferViews'][a['bufferView']];return bytes(buf[v.get('byteOffset',0)+a.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']])
assert raw(s,sb,s['skins'][0]['inverseBindMatrices'])==raw(d,b,d['skins'][0]['inverseBindMatrices'])
def add(a,kind,target=None):
 a=np.ascontiguousarray(a,dtype='<f4');binary.extend(b'\0'*((-len(binary))%4));v={'buffer':0,'byteOffset':len(binary),'byteLength':a.nbytes}
 if target:v['target']=target
 i=len(d['bufferViews']);d['bufferViews'].append(v);binary.extend(a.tobytes());j=len(d['accessors']);x={'bufferView':i,'componentType':5126,'type':kind,'count':len(a)}
 if kind=='VEC3':x.update({'min':a.min(0).tolist(),'max':a.max(0).tolist()})
 elif kind=='SCALAR':x.update({'min':[float(a.min())],'max':[float(a.max())]})
 d['accessors'].append(x);return j
dp['targets']=[{k:add(accessor(s,sb,v),'VEC3',34962)for k,v in t.items()}for t in sp['targets']]
dm['weights']=sm['weights'];dm['extras']=sm['extras']
for x,y in zip(s['animations'],d['animations']):
 assert x['name']==y['name']
 for a,c in zip(x['channels'][:-1],y['channels']):
  assert a['target']['path']==c['target']['path'] and s['nodes'][a['target']['node']]['name']==d['nodes'][c['target']['node']]['name']
  for k in ('input','output'):assert np.array_equal(accessor(s,sb,x['samplers'][a['sampler']][k]),accessor(d,b,y['samplers'][c['sampler']][k]))
 c=x['channels'][-1];assert c['target']['path']=='weights';sam=x['samplers'][c['sampler']];j=len(y['samplers'])
 y['samplers'].append({'input':add(accessor(s,sb,sam['input']).ravel(),'SCALAR'),'output':add(accessor(s,sb,sam['output']).ravel(),'SCALAR'),'interpolation':'LINEAR'})
 y['channels'].append({'sampler':j,'target':{'node':dn,'path':'weights'}})
binary.extend(b'\0'*((-len(binary))%4));d['buffers'][0]['byteLength']=len(binary);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
print(json.dumps({'exact_underlay_attributes':len(sp['attributes']),'correctives':len(dp['targets']),'exact_skeleton_binds':True,'exact_original_animation_channels':sum(len(a['channels'])-1 for a in d['animations']),'output_sha256':hashlib.sha256(out.read_bytes()).hexdigest()}))
