"""Add a wrist-only readable ready pose to existing original glove clips.
Preserves geometry, index/UV/material data, finger tracks and animation timing.
Run once from an immutable source directory to an isolated target directory.
"""
from pathlib import Path
import struct,json,math,sys
src=Path(sys.argv[1]); dst=Path(sys.argv[2])
def multiply(a,b):
 ax,ay,az,aw=a;bx,by,bz,bw=b
 return (aw*bx+ax*bw+ay*bz-az*by,aw*by-ax*bz+ay*bw+az*bx,aw*bz+ax*by-ay*bx+az*bw,aw*bw-ax*bx-ay*by-az*bz)
def raise_q(q,pitch):
 q2=multiply((math.sin(pitch/2),0,0,math.cos(pitch/2)),q)
 norm=math.sqrt(sum(c*c for c in q2));return tuple(c/norm for c in q2)
for name in ('hero_gauntlet.glb','hero_gauntlet_mobile.glb','hero_support_hand.glb','hero_support_hand_mobile.glb'):
 d=(src/name).read_bytes();version,length=struct.unpack_from('<II',d,4);jsize,jtype=struct.unpack_from('<II',d,12)
 j=json.loads(d[20:20+jsize]);bsize,btype=struct.unpack_from('<II',d,20+jsize);b=bytearray(d[28+jsize:28+jsize+bsize]);original=bytes(b)
 assert version==2 and len(b)==bsize
 wrist=next(i for i,n in enumerate(j['nodes']) if n.get('name')=='Wrist')
 side_left='support' in name
 idle=.22 if not side_left else .30
 j['nodes'][wrist]['rotation']=list(raise_q(j['nodes'][wrist].get('rotation',[0,0,0,1]),idle))
 modified=set()
 def acc_info(i):
  a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];assert a['componentType']==5126 and not a.get('sparse')
  return a,v.get('byteOffset',0)+a.get('byteOffset',0),v.get('byteStride',16 if a['type']=='VEC4' else 4)
 for anim in j['animations']:
  for ch in anim['channels']:
   if ch['target']!={'node':wrist,'path':'rotation'}:continue
   samp=anim['samplers'][ch['sampler']];assert samp.get('interpolation','LINEAR')=='LINEAR'
   a,off,stride=acc_info(samp['output']);ti,to,ts=acc_info(samp['input'])
   assert a['type']=='VEC4' and ti['count']==a['count']
   t0=struct.unpack_from('<f',b,to)[0];t1=struct.unpack_from('<f',b,to+(ti['count']-1)*ts)[0]
   crest={'Idle':idle,'Strike':.64 if side_left else .42,'Magnet':.82 if side_left else .48,'Pulse':.68,'Shield':.82}[anim['name']]
   for k in range(a['count']):
    t=struct.unpack_from('<f',b,to+k*ts)[0]
    u=(t-t0)/max(t1-t0,.001);pitch=idle+(crest-idle)*math.sin(math.pi*u)
    at=off+k*stride;assert not any(x in modified for x in range(at,at+16))
    q=struct.unpack_from('<4f',b,at);struct.pack_into('<4f',b,at,*raise_q(q,pitch));modified.update(range(at,at+16))
 assert all(original[i]==b[i] for i in range(len(b)) if i not in modified)
 raw=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode();raw+=b' '*((-len(raw))%4)
 out=struct.pack('<4sII',b'glTF',2,12+8+len(raw)+8+len(b))+struct.pack('<II',len(raw),jtype)+raw+struct.pack('<II',len(b),btype)+b
 (dst/name).write_bytes(out)
 print(name,'wrist-only quaternion bytes',len(modified),'geometry bytes unchanged',len(b)-len(modified))
