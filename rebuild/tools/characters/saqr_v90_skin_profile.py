"""Quality/Performance compatible native skinned hand profiles.
Mobile retains every actual geometry, bone bind and gesture value; only removes
normal/ORM maps, specularity and unused buffers. No device FPS claim."""
import sys,json,copy,struct,hashlib,numpy as np
from pathlib import Path
from pack_gauntlet_mobile import read_glb,accessor
src,out=map(Path,sys.argv[1:3]);orig,b=read_glb(src);d=copy.deepcopy(orig)
# Drop unused historical geometry but preserve exact scene nodes, including joints.
usedmesh=sorted({n['mesh']for n in d['nodes']if 'mesh'in n});mmap={old:i for i,old in enumerate(usedmesh)}
d['meshes']=[d['meshes'][i]for i in usedmesh]
for n in d['nodes']:
 if 'mesh'in n:n['mesh']=mmap[n['mesh']]
usedmat=sorted({p['material']for m in d['meshes']for p in m['primitives']});matmap={old:i for i,old in enumerate(usedmat)}
d['materials']=[d['materials'][i]for i in usedmat]
for m in d['meshes']:
 for p in m['primitives']:p['material']=matmap[p['material']]
for m in d['materials']:
 m.pop('normalTexture',None);m.pop('occlusionTexture',None)
 p=m['pbrMetallicRoughness'];p.pop('metallicRoughnessTexture',None);p['metallicFactor']=0.;p['roughnessFactor']=.68
usedtex=set()
for m in d['materials']:
 for slot in ['baseColorTexture']:
  if slot in m['pbrMetallicRoughness']:usedtex.add(m['pbrMetallicRoughness'][slot]['index'])
 if 'emissiveTexture'in m:usedtex.add(m['emissiveTexture']['index'])
usedtex=sorted(usedtex);tmap={old:i for i,old in enumerate(usedtex)};d['textures']=[d['textures'][i]for i in usedtex]
for m in d['materials']:
 if 'baseColorTexture'in m['pbrMetallicRoughness']:v=m['pbrMetallicRoughness']['baseColorTexture'];v['index']=tmap[v['index']]
 if 'emissiveTexture'in m:m['emissiveTexture']['index']=tmap[m['emissiveTexture']['index']]
imused=sorted({t['source']for t in d['textures']});imap={old:i for i,old in enumerate(imused)}
d['images']=[d['images'][i]for i in imused]
for t in d['textures']:t['source']=imap[t['source']]
# Accessors actually read by meshes, animation and skin. Copy exact bytes.
used=set()
for m in d['meshes']:
 for p in m['primitives']:
  used.update(p['attributes'].values());used.add(p['indices'])
  for t in p.get('targets',[]):used.update(t.values())
for a in d['animations']:
 for s in a['samplers']:used.update([s['input'],s['output']])
for s in d['skins']:used.add(s['inverseBindMatrices'])
amap={old:i for i,old in enumerate(sorted(used))}
acc=[copy.deepcopy(d['accessors'][i])for i in sorted(used)]
views=sorted({a['bufferView']for a in acc}|{i['bufferView']for i in d['images']});vmap={old:i for i,old in enumerate(views)}
binary=bytearray();newviews=[]
for old in views:
 v=copy.deepcopy(d['bufferViews'][old]);start=v.get('byteOffset',0);binary.extend(b'\0'*((-len(binary))%4));v['byteOffset']=len(binary);binary.extend(b[start:start+v['byteLength']]);newviews.append(v)
for a in acc:a['bufferView']=vmap[a['bufferView']]
for i in d['images']:i['bufferView']=vmap[i['bufferView']]
for m in d['meshes']:
 for p in m['primitives']:
  p['attributes']={k:amap[i]for k,i in p['attributes'].items()};p['indices']=amap[p['indices']]
  for i,t in enumerate(p.get('targets',[])):p['targets'][i]={k:amap[v]for k,v in t.items()}
for a in d['animations']:
 for s in a['samplers']:s['input']=amap[s['input']];s['output']=amap[s['output']]
for s in d['skins']:s['inverseBindMatrices']=amap[s['inverseBindMatrices']]
d['accessors']=acc;d['bufferViews']=newviews
binary.extend(b'\0'*((-len(binary))%4));d['buffers']=[{'byteLength':len(binary)}];j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
# Independent serialized readback verifies all original referenced geometry and motion values.
g,bb=read_glb(out);checks=0
for i,no in enumerate(orig['nodes']):
 n=g['nodes'][i];p=copy.deepcopy(no);q=copy.deepcopy(n);p.pop('mesh',None);q.pop('mesh',None);assert p==q;checks+=1
 if 'mesh'in no:
  for a,c in zip(orig['meshes'][no['mesh']]['primitives'],g['meshes'][n['mesh']]['primitives']):
   assert set(a['attributes'])==set(c['attributes'])
   for k in a['attributes']:assert np.array_equal(accessor(orig,b,a['attributes'][k]),accessor(g,bb,c['attributes'][k]));checks+=1
   assert np.array_equal(accessor(orig,b,a['indices']),accessor(g,bb,c['indices']));checks+=1
for a,c in zip(orig['animations'],g['animations']):
 assert a['channels']==c['channels'];checks+=1
 for x,y in zip(a['samplers'],c['samplers']):
  for k in ('input','output'):assert np.array_equal(accessor(orig,b,x[k]),accessor(g,bb,y[k]));checks+=1
def raw(g,b,i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];return b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
for a,c in zip(orig['skins'],g['skins']):
 assert a['joints']==c['joints'] and a['skeleton']==c['skeleton'];checks+=1
 assert raw(orig,b,a['inverseBindMatrices'])==raw(g,bb,c['inverseBindMatrices']);checks+=1
r={'exact_serialized_checks':checks,'full_bytes':src.stat().st_size,'compact_mobile_bytes':out.stat().st_size,'original_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'mobile_sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'mesh_count':len(g['meshes']),'skin_joint_count':len(g['skins'][0]['joints']),'texture_count':len(g['textures']),'scope':'actual unchanged native skin/geometry and clip data; no mobile frame rate or art acceptance'}
out.with_suffix('.json').write_text(json.dumps(r,indent=2));print(r)
