"""Compare actual referenced geometry, native rig/skin and sampled clip
accessors after casing-only revisions. File byte identity is not assumed."""
import sys,json,hashlib,numpy as np
from pathlib import Path
from pack_gauntlet_mobile import read_glb,accessor
a,b,out=map(Path,sys.argv[1:4]);d,raw=read_glb(a);q,rr=read_glb(b);checks=0
def check(v,n):
 global checks
 assert v,n;checks+=1
np1={n['name']:n for n in d['nodes']};np2={n['name']:n for n in q['nodes']};check(np1.keys()==np2.keys(),'node names')
for name,n in np1.items():
 m=np2[name];check({k:v for k,v in n.items()if k!='mesh'}=={k:v for k,v in m.items()if k!='mesh'},name+' transform')
 if 'mesh'not in n or 'Rig · authored shell'in name:continue
 p=d['meshes'][n['mesh']]['primitives'];z=q['meshes'][m['mesh']]['primitives'];check(len(p)==len(z),name+' primitive count')
 for x,y in zip(p,z):
  check(x['attributes'].keys()==y['attributes'].keys(),name+' attrs keys')
  for k in x['attributes']:check(np.array_equal(accessor(d,raw,x['attributes'][k]),accessor(q,rr,y['attributes'][k])),name+k)
  check(np.array_equal(accessor(d,raw,x['indices']),accessor(q,rr,y['indices'])),name+'indices')
for i,(s,t) in enumerate(zip(d['skins'],q['skins'])):
 check(s['joints']==t['joints'],'joint names')
 def mat(doc,blob,skin):
  a=doc['accessors'][skin['inverseBindMatrices']];v=doc['bufferViews'][a['bufferView']];return np.frombuffer(blob,dtype='<f4',count=a['count']*16,offset=v.get('byteOffset',0)+a.get('byteOffset',0))
 check(np.array_equal(mat(d,raw,s),mat(q,rr,t)),'inverse binds')
for x,y in zip(d['animations'],q['animations']):
 check(x['name']==y['name']and len(x['channels'])==len(y['channels']),'clip name count')
 for c,e in zip(x['channels'],y['channels']):
  check(c['target']==e['target'],'target')
  r=x['samplers'][c['sampler']];z=y['samplers'][e['sampler']]
  for k in ('input','output'):check(np.array_equal(accessor(d,raw,r[k]),accessor(q,rr,z[k])),'gesture data')
r={'exact_checks':checks,'sha_a':hashlib.sha256(a.read_bytes()).hexdigest(),'sha_b':hashlib.sha256(b.read_bytes()).hexdigest(),'scope':'original non-casing mesh geometry, binds, all authored clip data preserved exactly'}
out.write_text(json.dumps(r,indent=2));print(r)
