"""Apply existing verified V84 animation samplers to V85 visual mesh.
No retiming, changed gameplay or lost StrideRun. Exact track bytes verified."""
import copy,json,struct,sys,hashlib
from pathlib import Path
import numpy as np
from pack_gauntlet_mobile import read_glb,accessor
from pack_actor_mobile import pack,validate
src,model,out,mobile=map(Path,sys.argv[1:5])
old,ob=read_glb(src);new,nb=read_glb(model)
O={n['name']:i for i,n in enumerate(old['nodes'])};N={n['name']:i for i,n in enumerate(new['nodes'])}
assert O.keys()==N.keys()
for k in O:
 a=old['nodes'][O[k]];b=new['nodes'][N[k]]
 if 'authored shell' in k:continue
 for t,default in [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])]:assert np.allclose(a.get(t,default),b.get(t,default),atol=1e-6),(k,t)
 assert {old['nodes'][i]['name']for i in a.get('children',[]) if 'authored shell' not in old['nodes'][i]['name']}=={new['nodes'][i]['name']for i in b.get('children',[]) if 'authored shell' not in new['nodes'][i]['name']}
binary=bytearray(nb)
# Only reference old views/accessors required by exact motion samplers. All their
# original bytes are copied, never converted or interpolated.
amap={};vmap={}
def acc(i):
 if i in amap:return amap[i]
 a=copy.deepcopy(old['accessors'][i]);bv=a['bufferView']
 if bv not in vmap:
  v=copy.deepcopy(old['bufferViews'][bv]);start=v.get('byteOffset',0);binary.extend(b'\0'*((-len(binary))%4));v['byteOffset']=len(binary);binary.extend(ob[start:start+v['byteLength']]);vmap[bv]=len(new['bufferViews']);new['bufferViews'].append(v)
 a['bufferView']=vmap[bv];amap[i]=len(new['accessors']);new['accessors'].append(a);return amap[i]
an=copy.deepcopy(old['animations'])
for clip in an:
 for t in clip['samplers']:
  for k in ('input','output'):t[k]=acc(t[k])
 for c in clip['channels']:c['target']['node']=N[old['nodes'][c['target']['node']]['name']]
new['animations']=an;new['buffers'][0]['byteLength']=len(binary)
j=json.dumps(new,separators=(',',':'),ensure_ascii=False).encode();j+=b' '*((-len(j))%4);binary.extend(b'\0'*((-len(binary))%4))
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
v,vb=read_glb(out);count=0
for a,b in zip(old['animations'],v['animations']):
 assert a['name']==b['name'] and len(a['channels'])==len(b['channels'])
 for c,d in zip(a['channels'],b['channels']):
  assert old['nodes'][c['target']['node']]['name']==v['nodes'][d['target']['node']]['name'] and c['target']['path']==d['target']['path']
  sa=a['samplers'][c['sampler']];sb=b['samplers'][d['sampler']]
  assert sa.get('interpolation','LINEAR')==sb.get('interpolation','LINEAR')
  for key in ('input','output'):assert np.array_equal(accessor(old,ob,sa[key]),accessor(v,vb,sb[key]))
  count+=1
info=pack(out,mobile);val=validate(out,mobile);assert not val['failed']
def geo(d):return {'surfaces':sum(len(m['primitives'])for m in d['meshes']),'triangles':sum(d['accessors'][p['indices']]['count']//3 for m in d['meshes']for p in m['primitives'])}
print(json.dumps({'joint_nodes':len(N),'animation_clips':len(an),'exact_channels':count,'base':geo(old),'new':geo(v),'mobile':info,'mobile_validation':val,'scope':'local candidate only; no phone performance or art acceptance'},indent=2))
