"""Offline selective dark-metal contrast lift, preserving GLB structure and emission accents."""
import argparse,json,struct,hashlib
from pathlib import Path
import numpy as np
def sha(b):return hashlib.sha256(b).hexdigest()
def smooth(x):
 x=np.clip(x,0,1);return x*x*(3-2*x)
def patch(source:Path,target:Path):
 b=source.read_bytes();magic,version,total,jlen,jtype=struct.unpack_from('<5I',b,0)
 assert magic==0x46546c67 and version==2 and total==len(b) and jtype==0x4e4f534a
 j=json.loads(b[20:20+jlen]); blen,btype=struct.unpack_from('<2I',b,20+jlen); off=28+jlen
 assert btype==0x004e4942 and off+blen==len(b)
 data=bytearray(b[off:]); allowed={'Factory metal','Factory paint','Mobile baked base palette','LOD1 shared vertex tint and emissive palette'}
 mappings={}
 for mesh in j['meshes']:
  for prim in mesh['primitives']:
   i=prim['attributes'].get('COLOR_0')
   if i is None:continue
   mat=j['materials'][prim['material']]['name']
   mappings.setdefault(i,set()).add(mat)
 stats=[]
 for i,mats in mappings.items():
  if not mats.issubset(allowed): continue
  # Only edit color accessors; binary position, normal, UV, animation and index bytes remain unchanged.
  a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]
  dt=np.dtype({5126:'<f4',5123:'<u2',5121:'u1'}[a['componentType']]); k={'VEC3':3,'VEC4':4}[a['type']]
  scale=1.0 if a['componentType']==5126 else (65535. if a['componentType']==5123 else 255.)
  if scale!=1:assert a.get('normalized',False)
  arr=np.ndarray((a['count'],k),dtype=dt,buffer=data,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize)); rgb=arr[:,:3].astype(np.float64)/scale
  peak=rgb.max(axis=1)
  # Cerulean-black coating only: identify blue-rich dark metal/paint, not red accents or neutral fabric.
  dark=smooth((rgb[:,2]/np.maximum(rgb[:,0],1e-6)-1.55)/.65)*smooth((rgb[:,1]/np.maximum(rgb[:,0],1e-6)-1.15)/.45)
  if source.stem == 'erased':
   factor=1+3.15*dark*smooth((peak-.014)/.012)*(1-smooth((peak-.045)/.045))
  elif source.stem == 'beast':
   factor=1+1.1*smooth((peak-.022)/.043)*(1-smooth((peak-.16)/.26))
  else:raise ValueError('No authored palette policy for '+source.stem)
  # Only mid-dark tones; preserve black cavity and saturated bright accents. No new material.
  new=np.clip(rgb*factor[:,None],0,1)*scale
  if scale!=1:new=np.rint(new)
  new=new.astype(dt)
  changed=np.any(arr[:,:3]!=new,axis=1)
  if changed.any():
   assert np.all(factor[changed]>1)
   arr[:,:3]=new
   stats.append({'accessor':i,'vertices':int(changed.sum()),'peak_before':float(peak[changed].mean()),'peak_after':float((new[changed]/scale).max(axis=1).mean())})
  # Accessor min/max on color is optional. In this source absent; explicit fail if not.
  assert not ('min' in a or 'max' in a),f'{source}: color bounds would need updating'
 out=b[:off]+bytes(data)
 assert len(out)==len(b)
 target.write_bytes(out)
 return {'path':str(target),'before_sha':sha(b),'after_sha':sha(out),'bytes':len(out),'vertices_changed':sum(s['vertices'] for s in stats),'accessors':stats}
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('source',type=Path);p.add_argument('target',type=Path);p.add_argument('--roles',nargs='+',default=['erased','beast']);p.add_argument('--report',type=Path,required=True);a=p.parse_args()
 rows=[]
 for role in a.roles:
  for tier in ('','mobile','lod1'):
   f=Path(tier)/(role+'.glb');rows.append(patch(a.source/f,a.target/f))
 a.report.write_text(json.dumps(rows,indent=2));print([(Path(r['path']).name,r['vertices_changed']) for r in rows])
