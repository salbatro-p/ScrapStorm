"""Validate actual FPP asset vertices, rear origin, optical materials and animated finger pivots."""
import os,json,struct,hashlib
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
path=Path(os.environ.get('SCRAP_GAUNTLET_OUT',ROOT/'game/assets/characters'))/'hero_gauntlet.glb'
b=path.read_bytes()
magic,ver,l=struct.unpack_from('<4sII',b);jl=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+jl]);data=b[28+jl:]
assert magic==b'glTF' and ver==2 and l==len(b)
def acc(i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];d=np.dtype({5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]);n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.ndarray((a['count'],n),dtype=d,buffer=data,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',d.itemsize*n),d.itemsize))
def rot(v):
 x,y,z,w=v;return np.array([[1-2*y*y-2*z*z,2*x*y-2*z*w,2*x*z+2*y*w],[2*x*y+2*z*w,1-2*x*x-2*z*z,2*y*z-2*x*w],[2*x*z-2*y*w,2*y*z+2*x*w,1-2*x*x-2*y*y]])
V=[];tris=0;surfaces=0;joints={}
def walk(i,parent):
 global tris,surfaces
 node=j['nodes'][i];m=np.eye(4);m[:3,:3]=rot(node.get('rotation',[0,0,0,1]))@np.diag(node.get('scale',[1,1,1]));m[:3,3]=node.get('translation',[0,0,0]);w=parent@m
 if 'mesh' in node:
  for p in j['meshes'][node['mesh']]['primitives']:
   assert {'POSITION','NORMAL','TEXCOORD_0','COLOR_0'}<=set(p['attributes']);pos=acc(p['attributes']['POSITION']);norm=acc(p['attributes']['NORMAL']);idx=acc(p['indices'])
   assert np.isfinite(pos).all() and np.max(np.abs(np.linalg.norm(norm,axis=1)-1))<.02 and idx.min()>=0 and idx.max()<len(pos)
   V.append((w@np.c_[pos,np.ones(len(pos))].T).T[:,:3]);tris+=len(idx)//3;surfaces+=1
 else:joints[node['name']]=w[:3,3].tolist()
 for child in node.get('children',[]):walk(child,w)
for i in j['scenes'][0]['nodes']:walk(i,np.eye(4))
a=np.concatenate(V);lo=a.min(axis=0);hi=a.max(axis=0);dim=hi-lo
assert .24<dim[0]<.36 and .20<dim[1]<.33 and .57<dim[2]<.70,(lo,hi,dim)
assert hi[2]<.03 and lo[2]<-.57
assert len(joints)==11 and 'Wrist' in joints and 'Palm' in joints and 'Thumb.Base' in joints and 'Thumb.Tip' in joints
clips={an['name']:len(an['channels']) for an in j['animations']}
assert set(clips)=={'Idle','Strike','Magnet','Pulse','Shield'}
assert all(v>2 for v in clips.values()) and tris<24000
em=[m for m in j['materials'] if any(float(x)>0 for x in m.get('emissiveFactor',[]))]
assert em and any(m.get('name','').startswith('Amber') for m in em)
report=dict(file=path.name,sha256=hashlib.sha256(b).hexdigest(),bytes=len(b),triangles=tris,mesh_nodes=sum('mesh' in n for n in j['nodes']),surfaces=surfaces,minimum_xyz_m=lo.tolist(),maximum_xyz_m=hi.tolist(),dimensions_xyz_m=dim.tolist(),orientation='Godot Y-up, -Z forward, near/rear origin z approximately 0. No avatar or collider.',joint_positions=joints,animation_channels=clips,emissive_materials=[m['name'] for m in em])
out=Path(os.environ.get('SCRAP_GAUNTLET_METRICS',ROOT/'docs/character-gauntlet-metrics.json'))
out.write_text(json.dumps(report,indent=2)+"\n")
print(json.dumps(report,indent=2))
