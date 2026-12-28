"""Compare six final GLBs against frozen original: all changes must be RGB color bytes."""
import argparse,hashlib,json,struct
from pathlib import Path
import numpy as np
p=argparse.ArgumentParser();p.add_argument('before',type=Path);p.add_argument('after',type=Path);p.add_argument('--output',type=Path,required=True);a=p.parse_args()
rows=[]
for role in ('erased','beast'):
 for tier in ('','mobile','lod1'):
  rel=Path(tier)/(role+'.glb')
  old,new=(a.before/rel).read_bytes(),(a.after/rel).read_bytes()
  n=struct.unpack_from('<I',old,12)[0];off=28+n;assert len(old)==len(new) and old[:off]==new[:off],rel
  j=json.loads(old[20:20+n]); allowed=np.zeros(len(old)-off,dtype=bool); protected=np.zeros_like(allowed)
  color=set()
  for m in j['meshes']:
   for pr in m['primitives']:
    if 'COLOR_0' in pr['attributes']:color.add(pr['attributes']['COLOR_0'])
  for i,ac in enumerate(j['accessors']):
   if 'bufferView' not in ac:continue
   v=j['bufferViews'][ac['bufferView']];dt={5120:1,5121:1,5122:2,5123:2,5125:4,5126:4}[ac['componentType']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT2':4,'MAT3':9,'MAT4':16}[ac['type']]
   start=v.get('byteOffset',0)+ac.get('byteOffset',0);stride=v.get('byteStride',k*dt);count=ac['count'];mask=allowed if i in color else protected
   assert 'sparse' not in ac
   channels=3 if i in color else k
   for channel in range(channels*dt):mask[start+channel:start+channel+stride*count:stride]=True
   if i in color and k==4:
    for channel in range(3*dt,4*dt):protected[start+channel:start+channel+stride*count:stride]=True
  # Images, animation data, geometry, and alpha remain unchanged. Color accessor bytes cannot overlap protected accessors.
  diff=np.frombuffer(old[off:],dtype=np.uint8)!=np.frombuffer(new[off:],dtype=np.uint8)
  assert diff.any() and not np.any(diff&~allowed) and not np.any(diff&protected),rel
  for image in j.get('images',[]):
   if 'bufferView' in image:
    v=j['bufferViews'][image['bufferView']];start=v.get('byteOffset',0);assert not np.any(diff[start:start+v['byteLength']])
  rows.append({'file':rel.as_posix(),'bytes':len(old),'rgb_bytes_changed':int(diff.sum()),'exact_json':True,'non_rgb_bytes_changed':0,'unchanged_geometry_animation_textures_indices_alpha':True,'before_sha256':hashlib.sha256(old).hexdigest(),'after_sha256':hashlib.sha256(new).hexdigest()})
a.output.write_text(json.dumps({'passed':len(rows),'rows':rows},indent=2)+'\n')
print('Asset byte isolation:',len(rows),'/',len(rows))
