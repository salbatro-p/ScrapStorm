"""Keep wider tested plates from E only where actual pose evidence passed;
retain B2's two narrower base plates. Preserve exact native skin/animation."""
import sys,json,struct,hashlib,numpy as np
from pathlib import Path
from pack_gauntlet_mobile import read_glb,accessor
bpath,epath,audit,out=map(Path,sys.argv[1:5]);d,b=read_glb(bpath);e,eb=read_glb(epath);binary=bytearray(b)
r=json.load(open(audit));reject={n for row in r['rows']for n,v in row['armor_skin_pairs'].items()if v}
assert all(not x['armor_armor_pairs']for x in r['rows'])
assert d['animations']==e['animations'] and d['skins']==e['skins']
emap={n['name']:n for n in e['nodes']}
def add(x,kind,component,target):
 x=np.ascontiguousarray(x);binary.extend(b'\0'*((-len(binary))%4));i=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':len(binary),'byteLength':x.nbytes,'target':target});binary.extend(x.tobytes());j=len(d['accessors']);a={'bufferView':i,'componentType':component,'type':kind,'count':len(x)}
 if kind=='VEC3':a.update({'min':x.min(0).tolist(),'max':x.max(0).tolist()})
 d['accessors'].append(a);return j
adopt=[]
for n in d['nodes']:
 if not n['name'].startswith('V90 dorsal shield')or n['name']in reject:continue
 p=e['meshes'][emap[n['name']]['mesh']]['primitives'][0];a={k:add(accessor(e,eb,v).astype('<f4'),'VEC3',5126,34962)for k,v in p['attributes'].items()}
 ix=add(accessor(e,eb,p['indices']).reshape(-1).astype('<u2'),'SCALAR',5123,34963)
 d['meshes'][n['mesh']]['primitives']=[{'attributes':a,'indices':ix,'material':p['material'],'mode':4}]
 adopt.append(n['name'])
binary.extend(b'\0'*((-len(binary))%4));d['buffers'][0]['byteLength']=len(binary);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
r={'selected_wider_plates':adopt,'retained_narrower_plates':sorted(reject),'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'scope':'requires fresh hybrid contacts'}
out.with_suffix('.json').write_text(json.dumps(r,indent=2));print(r)
