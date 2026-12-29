"""Prototype original contact-aware running cycle for rigid humanoid rigs.
No copied assets, no gameplay movement changes. Independent StrideRun animation channels,
plus neutral root/foot reset tracks for the existing remaining clips.
"""
import json,struct,pathlib,numpy as np,sys,math,copy
from scipy.spatial.transform import Rotation as R
STEPS=60
STANCE=.46
AMP=.38
LIFT=.145
DROP=.145
T=1.
def norm(v):return v/np.linalg.norm(v)
def align(a,b):
 a=norm(a);b=norm(b);c=np.cross(a,b);d=float(np.clip(a@b,-1,1))
 if np.linalg.norm(c)<1e-9:
  if d>0:return R.identity()
  axis=norm(np.cross(a,[1,0,0] if abs(a[0])<.8 else [0,1,0]));return R.from_rotvec(axis*np.pi)
 return R.from_rotvec(norm(c)*np.arccos(d))
def path(t):
 if t<STANCE:return -AMP+2*AMP*t/STANCE,0.,0.
 u=(t-STANCE)/(1-STANCE);m=(2*AMP/STANCE)*(1-STANCE)
 z=(2*u**3-3*u**2+1)*AMP+(u**3-2*u**2+u)*m+(-2*u**3+3*u**2)*(-AMP)+(u**3-u**2)*m
 return z,LIFT*math.sin(math.pi*u)**2,.16*math.sin(2*math.pi*u)
def read(p):
 b=p.read_bytes();n=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+n]);raw=bytearray(b[28+n:]);return j,raw
def save(j,raw,p):
 while len(raw)%4:raw.append(0)
 j['buffers'][0]['byteLength']=len(raw)
 s=json.dumps(j,ensure_ascii=False,separators=(',',':')).encode();s+=b' '*((-len(s))%4)
 out=struct.pack('<4sII',b'glTF',2,12+8+len(s)+8+len(raw))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(raw),b'BIN\0')+raw;p.write_bytes(out)
def build(src,dst):
 global STANCE,AMP,LIFT,DROP,T
 role=src.stem
 settings={
  "rust":(.60,.45,.075,.135,1.,-.065,.008),
  "captain":(.57,.49,.105,.155,1.,-.045,.009),
  "silence":(.59,.37,.065,.105,1.,-.035,.006),
  "zero":(.49,.48,.155,.175,1.,-.12,.013),
  "hero":(.50,.47,.14,.17,.48,-.085,.012)
 }
 STANCE,AMP,LIFT,DROP,T,LEAN,BOB=settings[role]
 j,raw=read(src);names={n.get('name'):i for i,n in enumerate(j['nodes'])}
 role=src.stem
 root=names[role+"Rig"];root_translation=np.array(j['nodes'][root].get('translation',[0,0,0]),float)
 def add(x,typ):
  x=np.asarray(x,dtype='<f4');raw.extend(b'\0'*((-len(raw))%4));off=len(raw);data=x.tobytes();raw.extend(data);v=len(j['bufferViews']);j['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':len(data)});idx=len(j['accessors']);d={'bufferView':v,'componentType':5126,'count':len(x),'type':typ}
  if typ=='SCALAR':d.update(min=[float(x.min())],max=[float(x.max())])
  j['accessors'].append(d);return idx
 clip=copy.deepcopy(next(a for a in j['animations'] if a['name']=='Walk'));clip['name']='StrideRun';j['animations'].append(clip)
 # Retiming inherited arm/hand/torso channels to the same contact-cycle
 # duration is required; otherwise a shorter foot track freezes at its end.
 if role=="hero":
  original_duration=max(j['accessors'][sampler['input']]['max'][0] for sampler in clip['samplers'])
  for sampler in clip['samplers']:
   acc=j['accessors'][sampler['input']];view=j['bufferViews'][acc['bufferView']]
   values=np.ndarray((acc['count'],),np.dtype('<f4'),buffer=raw,offset=view.get('byteOffset',0)+acc.get('byteOffset',0),strides=(view.get('byteStride',4),)).copy()
   sampler['input']=add(values*T/original_duration,'SCALAR')
 times=np.linspace(0,T,STEPS+1);timeacc=add(times,'SCALAR')
 def set_channel(anim,node,kind,data,inputacc):
  output=add(data,'VEC4' if kind=='rotation' else 'VEC3');si=len(anim['samplers']);anim['samplers'].append({'input':inputacc,'output':output,'interpolation':'LINEAR'})
  for c in anim['channels']:
   if c['target']['node']==node and c['target']['path']==kind:c['sampler']=si;return
  anim['channels'].append({'sampler':si,'target':{'node':node,'path':kind}})
 rootposes=[];tracks={};metrics=[]
 # A fixed deep crouch made the heavy roles look squat. Determine the highest
 # pelvis that keeps both feet reachable, with a smooth conservative maximum.
 minimum={"rust":.035,"captain":.025,"silence":.018,"zero":.050,"hero":.028}[role]
 def smoothmax(a,b,k=.012):return .5*(a+b+math.sqrt((a-b)**2+k*k))
 def root_y(tt):
  need=minimum
  for side,phase in [('L',0.),('R',.5)]:
   leg=names[f'Leg.{side}'];shin=names[f'Shin.{side}'];foot=names[f'Foot.{side}']
   hip=np.array(j['nodes'][leg]['translation'],float);a=np.array(j['nodes'][shin]['translation'],float);b=np.array(j['nodes'][foot]['translation'],float)
   z,lift,_=path((tt+phase)%1)
   if role=="zero" and side=="L":lift*=.70
   target=hip+a+b+np.array([0,lift,z]);delta=target-hip
   reach=np.linalg.norm(a)+np.linalg.norm(b)-.018
   horizontal=math.hypot(delta[0],delta[2])
   if horizontal>=reach:raise ValueError("horizontal target beyond limb reach")
   required=-delta[1]-math.sqrt(reach*reach-horizontal*horizontal)
   need=smoothmax(need,required)
  return -need-BOB*(.5+.5*math.cos(4*math.pi*tt))
 for side,phase in [('L',0.),('R',.5)]:
  leg=names[f'Leg.{side}'];shin=names[f'Shin.{side}'];foot=names[f'Foot.{side}']
  hip=np.array(j['nodes'][leg]['translation'],float);a=np.array(j['nodes'][shin]['translation'],float);b=np.array(j['nodes'][foot]['translation'],float);rest=hip+a+b
  L1=np.linalg.norm(a);L2=np.linalg.norm(b);rots=[[],[],[]];errors=[];target_rows=[]
  for tt in times:
   t=(tt/T+phase)%1;z,lift,pitch=path(t)
   if role=="zero" and side=="L":lift*=.70
   ry=root_y(tt/T)
   h=hip+np.array([0,ry,0]);f=rest+np.array([0,lift,z])
   d=f-h;length=np.linalg.norm(d)
   if not abs(L1-L2)+.001<length<L1+L2-.001:raise ValueError(f'IK reach {side} {tt} {length} / {L1+L2}')
   u=norm(d);bend=norm(np.array([0.,0.,-1.])-u*(u@np.array([0.,0.,-1.])))
   proj=(L1*L1-L2*L2+length*length)/(2*length);k=h+proj*u+math.sqrt(L1*L1-proj*proj)*bend
   legq=align(a,k-h);shinglobal=align(b,f-k);shinq=legq.inv()*shinglobal;footq=shinglobal.inv()*R.from_rotvec([pitch,0,0])
   for seq,rot in zip(rots,[legq,shinq,footq]):
    q=rot.as_quat()
    if seq and np.dot(seq[-1],q)<0:q=-q
    seq.append(q)
   solved=h+legq.apply(a)+(legq*shinq).apply(b)
   errors.append(np.linalg.norm(solved-f));target_rows.append((tt,*f))
  for node,track in zip([leg,shin,foot],rots):set_channel(clip,node,'rotation',track,timeacc)
  metrics.append({'side':side,'max_ik_error_m':float(max(errors)),'target_foot_positions':target_rows,'stance_contact_speed_mps':2*AMP/STANCE/T})
 for tt in times:rootposes.append(root_translation+np.array([0,root_y(tt/T),0]))
 set_channel(clip,root,'translation',rootposes,timeacc)
 # Original role-specific asymmetry and forward pursuit lean, in the independent run only.
 for part,offset in [('Torso',LEAN),('Head',-LEAN*.28)]:
  if part not in names:continue
  node=names[part];base=R.from_quat(j['nodes'][node].get('rotation',[0,0,0,1]));tracks=[]
  for tt in times:
   angle=offset+(.012 if role in ("rust","captain","silence") else .025)*math.sin(4*math.pi*tt/T)
   tracks.append((base*R.from_rotvec([angle,0,.02*math.sin(2*math.pi*tt/T)])).as_quat())
  set_channel(clip,node,'rotation',tracks,timeacc)
 # All other clips retain their original poses. Add constant reset channels
 # exactly at original rest values so animation blending cannot leave a root offset.
 for anim in j['animations']:
  if anim is clip:continue
  length=max((j['accessors'][s['input']].get('max') or [T])[0] for s in anim['samplers'])
  k=add([0,length],'SCALAR')
  set_channel(anim,root,'translation',[root_translation,root_translation],k)
  for side in ['L','R']:
   node=names[f'Foot.{side}'];rot=j['nodes'][node].get('rotation',[0,0,0,1])
   if not any(c['target']['node']==node and c['target']['path']=='rotation' for c in anim['channels']):set_channel(anim,node,'rotation',[rot,rot],k)
 save(j,raw,dst)
 return metrics
if __name__=='__main__':
 src=pathlib.Path(sys.argv[1]);dst=pathlib.Path(sys.argv[2]);metrics=build(src,dst);print(json.dumps({'asset':dst.name,'metrics':metrics},indent=2))
