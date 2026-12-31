"""Genuine per-digit contextual relaxed neutral and smooth entry/recovery.
Preserve original clip timing and peak action, change only visual fingers.
All actual serialized pose evidence must be rerun after retargeting."""
import sys,json,struct,hashlib,copy,numpy as np
from pathlib import Path
from scipy.spatial.transform import Rotation
from pack_gauntlet_mobile import read_glb,accessor
src,out=map(Path,sys.argv[1:3]);side=sys.argv[3];factor=float(sys.argv[4])if len(sys.argv)>4 else 1.;d,b=read_glb(src);d=copy.deepcopy(d);binary=bytearray(b)
joints={n['name']:i for i,n in enumerate(d['nodes'])if 'mesh'not in n}
# Phalangeal flexion graded index→little finger, distinct support and primary.
offsets={}
for i,g in enumerate([.75,.91,1.03,1.14],1):
 for label,deg in [('Base',10.),('Tip',14.),('Distal',7.)]:offsets[f'Finger.{i}.{label}']=-deg*g*factor*(.90 if side=='left'else 1)
offsets['Thumb.Base']=-5.0*factor;offsets['Thumb.Tip']=-3.0*factor
def add(a,kind):
 a=np.asarray(a,dtype='<f4');binary.extend(b'\0'*((-len(binary))%4));i=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':len(binary),'byteLength':a.nbytes});binary.extend(a.tobytes());j=len(d['accessors']);o={'bufferView':i,'componentType':5126,'type':kind,'count':len(a)}
 if kind=='SCALAR':o.update({'min':[float(a.min())],'max':[float(a.max())]})
 d['accessors'].append(o);return j
changed=0;added=0;peak_unchanged=0;rows={}
for clip in d['animations']:
 length=max(float(accessor(d,b,s['input']).max())for s in clip['samplers']);existing=set();rows[clip['name']]={}
 for c in clip['channels']:
  name=d['nodes'][c['target']['node']]['name']
  if c['target']['path']!='rotation'or name not in offsets:continue
  existing.add(name);s=clip['samplers'][c['sampler']];q=accessor(d,b,s['output']);t=accessor(d,b,s['input']).ravel()
  # Keep peak pose original, neutral offset present at entry and recovery.
  if clip['name']=='Idle':u=np.ones_like(t)
  else:
   z=np.clip(np.minimum(t/length,1-t/length)/.28,0,1);u=1-z*z*(3-2*z)
  ang=offsets[name]*u
  rot=Rotation.from_quat(q)*Rotation.from_rotvec(np.column_stack((np.deg2rad(ang),np.zeros(len(ang)),np.zeros(len(ang)))))
  v=rot.as_quat().astype('<f4'); # quaternion hemisphere continuity
  for i in range(1,len(v)):
   if np.dot(v[i],v[i-1])<0:v[i]*=-1
  ss=copy.deepcopy(s);ss['output']=add(v,'VEC4');c['sampler']=len(clip['samplers']);clip['samplers'].append(ss);changed+=1
  peak_unchanged+=int(np.max(np.linalg.norm(v[u<1e-6]-q[u<1e-6],axis=1),initial=0)<1e-5) if clip['name']!='Idle'else 0
  rows[clip['name']][name]={'offset_degrees':offsets[name],'samples':len(v),'first_offset':float(ang[0]),'last_offset':float(ang[-1])}
 for name in offsets:
  if name in existing:continue
  # Missing channels previously stayed in open rest or inherited another clip.
  t=np.linspace(0,length,max(2,int(length*30)+1),dtype='<f4')
  if clip['name']=='Idle':u=np.ones_like(t)
  else:z=np.clip(np.minimum(t/length,1-t/length)/.28,0,1);u=1-z*z*(3-2*z)
  q=Rotation.from_rotvec(np.column_stack((np.deg2rad(offsets[name]*u),np.zeros(len(u)),np.zeros(len(u))))).as_quat().astype('<f4')
  s={'input':add(t.reshape(-1,1),'SCALAR'),'interpolation':'LINEAR','output':add(q,'VEC4')};clip['channels'].append({'sampler':len(clip['samplers']),'target':{'node':joints[name],'path':'rotation'}});clip['samplers'].append(s);added+=1
 ids=sorted({c['sampler']for c in clip['channels']});mp={i:j for j,i in enumerate(ids)};clip['samplers']=[clip['samplers'][i]for i in ids]
 for c in clip['channels']:c['sampler']=mp[c['sampler']]
binary.extend(b'\0'*((-len(binary))%4));d['buffers'][0]['byteLength']=len(binary);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
r={'side':side,'factor':factor,'changed_channels':changed,'added_formerly_missing_channels':added,'peak_unchanged_channel_checks':peak_unchanged,'offsets_degrees':offsets,'rows':rows,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'scope':'visual fingers only, original action timing and other transforms unchanged; no gameplay latency changes'}
out.with_suffix('.json').write_text(json.dumps(r,indent=2));print({k:v for k,v in r.items()if k!='rows'})
