"""Saqr V94 layered industrial silhouette refinement on actual rigid actor rig.
Rebuilds actual helmet, thorax, pelvic chassis and both five-digit TPP hands.
Preserve production rigid owner transforms, node identities, six exact clips,
collision and gameplay. No real weapon components. Isolated quality render."""
import sys,json,struct,hashlib,copy,numpy as np,math
from pathlib import Path
from math import sin,cos,pi,exp
from pack_gauntlet_mobile import read_glb,accessor
src,right,left,out=map(Path,sys.argv[1:5]);d,b=read_glb(src);d=copy.deepcopy(d);binary=bytearray(b)
def add(a,kind,component,target=None,ext=False):
 a=np.ascontiguousarray(a);binary.extend(b'\0'*((-len(binary))%4));i=len(d['bufferViews']);r={'buffer':0,'byteOffset':len(binary),'byteLength':a.nbytes}
 if target:r['target']=target
 d['bufferViews'].append(r);binary.extend(a.tobytes());j=len(d['accessors']);q={'bufferView':i,'componentType':component,'type':kind,'count':len(a)}
 if ext:q.update({'min':a.min(0).tolist(),'max':a.max(0).tolist()})
 d['accessors'].append(q);return j
def material(name,col,metal,rough,em=None):
 m={'name':name,'pbrMetallicRoughness':{'baseColorFactor':[*col,1],'metallicFactor':metal,'roughnessFactor':rough}}
 if em:m['emissiveFactor']=em
 d['materials'].append(m);return len(d['materials'])-1
P=material('V94 glazed petrol enamel',(.055,.134,.160),.12,.48)
I=material('V94 pale ceramic',(.28,.33,.33),.03,.42)
M=material('V94 machined titanium',(.10,.15,.19),.82,.37)
G=material('V94 graphite flexible seals',(.020,.034,.041),.03,.72)
V=material('V94 smoked optical glass',(.008,.019,.028),.18,.22)
C=material('V94 cyan diagnostics',(.018,.28,.36),0,.43,[.014,.20,.24])
A=material('V94 amber diagnostics',(.40,.16,.020),0,.46,[.38,.14,.012])
def norm(v,f):
 n=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]);q=np.zeros_like(v)
 for k in range(3):np.add.at(q,f[:,k],n)
 return q/np.maximum(np.linalg.norm(q,axis=1)[:,None],1e-12)
def prims(v,f,labels,uv):
 v=np.asarray(v,float);f=np.asarray(f,int);labels=np.asarray(labels,int)
 n=norm(v,f)
 at={'POSITION':add(v.astype('<f4'),'VEC3',5126,34962,True),'NORMAL':add(n.astype('<f4'),'VEC3',5126,34962),'TEXCOORD_0':add(np.asarray(uv,dtype='<f4'),'VEC2',5126,34962)}
 return [{'attributes':at.copy(),'indices':add(f[labels==m].ravel().astype('<u2' if len(v)<65536 else '<u4'),'SCALAR',5123 if len(v)<65536 else 5125,34963),'material':int(m),'mode':4}for m in np.unique(labels)]
def mesh(owner,pr):
 n=next(q for q in d['nodes']if q['name']==owner+' · authored shell');d['meshes'][n['mesh']]['primitives']=pr
def scos(a,p):return math.copysign(abs(cos(a))**p,cos(a))
def ssin(a,p):return math.copysign(abs(sin(a))**p,sin(a))
def sp(x,c,w,p=2):return exp(-abs((x-c)/w)**p)
def loft(profile,geom,label,nr=74,na=120):
 # Closed, single connected surface, real continuous geometry with
 # sculpted panel line subdivisions rather than overlapping shells.
 p=np.array(profile);V0=[];U=[];F=[];MI=[]
 for i in range(nr+1):
  y=p[0,0]+(p[-1,0]-p[0,0])*i/nr
  rx,rz,zc=[np.interp(y,p[:,0],p[:,k])for k in (1,2,3)]
  for j in range(na):
   a=2*pi*j/na;V0.append(geom(y,a,rx,rz,zc));U.append((j/na,i/nr))
 for i in range(nr):
  y=p[0,0]+(p[-1,0]-p[0,0])*(i+.5)/nr
  for j in range(na):
   a=2*pi*(j+.5)/na;k=i*na+j;z=i*na+(j+1)%na
   F.extend([(k,z,z+na),(k,z+na,k+na)]);MI.extend([label(y,a)]*2)
 for i in [0,nr]:
  y=p[0,0]if i==0 else p[-1,0];idx=len(V0);V0.append((0,y,float(p[0 if i==0 else -1,3])));U.append((.5,.5))
  for j in range(na):
   a=i*na+j;z=i*na+(j+1)%na;F.append((a,z,idx)if i==0 else(idx,z,a));MI.append(G)
 V0=np.array(V0);F=np.array(F);N=norm(V0,F);rad=V0.copy();rad[:,1]=0
 if np.einsum('ij,ij->',N[:(nr+1)*na],rad[:(nr+1)*na])<0:F=F[:,::-1]
 e=np.sort(np.concatenate((F[:,[0,1]],F[:,[1,2]],F[:,[0,2]])),axis=1);_,count=np.unique(e,axis=0,return_counts=True);assert (count==2).all()
 return V0,F,np.array(MI),np.array(U),{'tris':len(F),'vertices':len(V0),'boundary':int((count==1).sum()),'nonmanifold':int((count>2).sum())}
metrics={}
# Falcon-inspired optical helmet, not a bird's literal head. Sharp continuous
# swept brow, sloped cheek planes and a tight recessed slit inside the shell.
headprof=[(1.535,.061,.067,.005),(1.559,.094,.086,.004),(1.590,.115,.116,.005),(1.63,.137,.139,.005),(1.682,.146,.155,.004),(1.720,.142,.147,.009),(1.76,.108,.126,.016),(1.799,.045,.060,.018),(1.808,.005,.006,.018)]
def headgeo(y,a,rx,rz,zc):
 f=max(0,cos(a));x=rx*ssin(a,.52);z=zc-rz*scos(a,.54)
 # tapered front keel, recessed visor strip and carved lateral cheek channel.
 visor_y=1.670+.021*(abs(sin(a))**1.7)
 z+=.017*sp(y,visor_y,.018,6)*f**2
 z-=.019*sp(y,visor_y+.024,.010,4)*f**1.2
 z-=.032*sp(y,1.604,.033,4)*sp(x,0,.045,4)*f
 z-=.010*sp(y,1.611,.039,4)*sp(abs(x),.091,.032,4)*f
 z+=.005*sp(abs(sin(a)),.85,.04,4)*sp(y,1.637,.071,6)*f
 # genuine shallow dorsal/side seam; brief raised occipital ridge.
 z+=.006*sp(y,1.747,.004)*max(0,-cos(a))
 z-=.004*sp(y,1.745,.005)*f
 return x,y,z
def headmat(y,a):
 f=cos(a);vy=1.670+.021*abs(sin(a))**1.7
 if f>.38 and abs(y-vy)<.018:
  if f>.53 and abs(y-vy)<.003 and abs(sin(a))>.17:return C
  return V
 if f>.38 and abs(y-(vy+.024))<.007:return I
 if y<1.573:return G
 if f>.60 and abs(sin(a))<.14 and y>1.728:return I
 if .70<abs(sin(a))<.92 and 1.585<y<1.727:return I
 if f>.4 and y<1.647 and abs(sin(a))<.32:return G
 return P if y>1.652 or f>.50 else M
v,f,mi,uv,k=loft(headprof,headgeo,headmat,90,144);mesh('Head',prims(v,f,mi,uv));metrics['Head']=k
# Heroic chest frame with integrated keel, actual rear spine housing and inset
# surface accents. Preserve pivot, waist interface and original world-space scale.
torprof=[(.927,.125,.096,.014),(.956,.146,.111,.012),(1.015,.155,.126,.018),(1.08,.171,.135,.021),(1.15,.185,.147,.018),(1.23,.211,.162,.017),(1.30,.236,.166,.014),(1.37,.242,.151,.016),(1.43,.201,.139,.018),(1.49,.150,.106,.013),(1.539,.074,.066,.008)]
def torgeo(y,a,rx,rz,zc):
 x=rx*ssin(a,.58);z=zc-rz*scos(a,.60);front=max(0,cos(a));back=max(0,-cos(a))
 # broad chest shield with pectoral raised plates, tapered inward angular lapels.
 z-=.024*sp(y,1.299,.082,4)*sp(abs(x),.106,.075,4)*front**1.2
 z-=.017*sp(y,1.20,.12,4)*sp(x,0,.034,6)*front
 z+=.014*sp(abs(x),.044+.10*(y-1.1),.008,4)*sp(y,1.257,.14,6)*front
 # Real layered abdomen, crisp routed channels and bevels.
 if .985<y<1.18:
  phase=(y-.985)/.046;z+=.009*sp(phase-round(phase),0.,.14,4)*front**.7
  z-=.006*sp(phase-math.floor(phase),.50,.25,4)*front
 z+=.010*sp(y,1.275+.13*abs(sin(a)),.007,4)*front**1.5
 z+=.007*sp(y,1.402-.045*abs(sin(a)),.006,4)*front
 z+=.007*sp(y,1.136+.115*abs(sin(a)),.008,4)*front**1.6
 # Rear monocoque tapers into waist, with real shallow rib channels and keel.
 z+=.090*sp(y,1.275,.17,4)*sp(x,0,.105,4)*back**1.8
 z-=.006*sp(abs(x),.078,.008,4)*sp(y,1.28,.13,4)*back
 if 1.19<y<1.38:
  phase=(y-1.19)/.035;z-=.004*sp(phase-round(phase),0,.15,4)*sp(abs(x),.066,.034,4)*back
 return x,y,z
def tormat(y,a):
 f=cos(a);x=abs(sin(a))
 if y<1.02:return G
 if f>.30 and abs(y-(1.136+.115*x))<.006:return M
 if f>.80 and x<.053 and 1.218<y<1.278:return A
 if .985<y<1.18 and abs((y-.985)/.046-round((y-.985)/.046))<.12:return G
 if f>.40 and abs(y-(1.275+.13*x))<.008:return G
 if f>.40 and abs(y-(1.402-.045*x))<.008:return M
 if f>.27 and abs(x-.48)<.027 and 1.19<y<1.35:return C
 if f>.5 and .20<x<.74 and (1.24+.10*x)<y<(1.415-.035*x):return I
 if f<-.45 and x<.135 and 1.15<y<1.41:return M
 if f<-.55 and .23<x<.29 and 1.18<y<1.38:return C
 if f<-.38 and x<.62 and 1.12<y<1.43:return P
 return P if y>1.08 else M
v,f,mi,uv,k=loft(torprof,torgeo,tormat,110,144);mesh('Torso',prims(v,f,mi,uv));metrics['Torso']=k
hipprof=[(.786,.12,.095,.006),(.821,.182,.114,.009),(.86,.216,.138,.017),(.91,.196,.134,.015),(.963,.147,.111,.012),(.985,.127,.093,.012)]
def hipgeo(y,a,rx,rz,zc):
 x=rx*ssin(a,.65);z=zc-rz*scos(a,.65);z+=.008*sp(y,.91,.005)*max(0,cos(a));z-=.012*sp(y,.862,.029)*sp(x,0,.058)*max(0,cos(a));return x,y,z
def hipmat(y,a):
 if y>.943 or y<.82:return G
 if cos(a)>.75 and abs(sin(a))<.18:return M
 if abs(sin(a))>.72:return I
 return P
v,f,mi,uv,k=loft(hipprof,hipgeo,hipmat,58,108);mesh('heroRig',prims(v,f,mi,uv));metrics['heroRig']=k

# Continuous shin guards and sleeve shells, rather than old rounded toy-like
# cylinders. Local mesh coordinate spaces are preserved exactly. Actual ridges,
# edge rebates and status inlays are integrated into each single closed surface.
for sd,sg in [('L',-1),('R',1)]:
 for kind in ['Shin','Forearm']:
  if kind=='Shin':
   prof=[(-.373,.058,.066,.008),(-.344,.070,.077,.006),(-.29,.080,.085,.002),(-.235,.091,.091,.004),(-.16,.096,.100,.002),(-.09,.088,.093,.000),(-.02,.093,.099,.004),(.032,.095,.095,.004),(.072,.075,.070,.004)]
  else:
   prof=[(-.217,.052,.049,-.008),(-.193,.063,.061,-.009),(-.14,.079,.075,-.010),(-.08,.087,.086,-.011),(-.02,.089,.092,-.012),(.025,.081,.080,-.009),(.057,.063,.065,-.005)]
  ymin,ymax=prof[0][0],prof[-1][0]
  def geom(y,a,rx,rz,zc):
   u=(y-ymin)/(ymax-ymin);front=max(0,cos(a));x=rx*ssin(a,.52);z=zc-rz*scos(a,.53)
   z-=.010*sp(abs(x),.012,.017,4)*sp(u,.53,.39,4)*front**1.7
   z+=.006*sp(u,.15,.025,4)*front+.006*sp(u,.84,.025,4)*front
   z+=.005*sp(abs(sin(a)),.63,.055,4)*sp(u,.53,.39,6)*front
   return x,y,z
  def lbl(y,a):
   u=(y-ymin)/(ymax-ymin);f=cos(a);x=abs(sin(a))
   if u<.10 or u>.90:return G
   if abs(u-.15)<.035 or abs(u-.84)<.025:return M
   if f>.6 and x<.055 and .32<u<.68:return C if sd=='L'else A
   if f>.45 and .24<x<.55 and .21<u<.78:return I
   return P if f>.05 else M
  v,f,mi,uv,k=loft(prof,geom,lbl,62,108);mesh(kind+'.'+sd,prims(v,f,mi,uv));metrics[kind+'.'+sd]=k

# Map actual detailed FPP five-digit hands to rigid TPP hand owners in a relaxed
# real sampled Idle pose. Used only as visual hand mesh, not claiming TPP has
# individual finger animations. Preserve original Hand.L/R owner motion.
def hand_parts(path):
 hdoc,hbin=read_glb(path);hnode=hdoc['nodes'];pa={c:i for i,n in enumerate(hnode)for c in n.get('children',[])};sk=hdoc['skins'][0];jidx={n:i for i,n in enumerate(sk['joints'])};m=hdoc['meshes'][next(n['mesh']for n in hnode if 'skin'in n)]['primitives'][0]
 a=m['attributes'];P0=accessor(hdoc,hbin,a['POSITION']).astype(float);J=accessor(hdoc,hbin,a['JOINTS_0']).astype(int);W=accessor(hdoc,hbin,a['WEIGHTS_0']).astype(float)
 F0=accessor(hdoc,hbin,m['indices']).reshape(-1,3);uv0=accessor(hdoc,hbin,a['TEXCOORD_0'])if 'TEXCOORD_0'in a else np.zeros((len(P0),2));h=np.column_stack([P0,np.ones(len(P0))])
 r=[{k:np.array(n.get(k,x),float)for k,x in [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])]}for n in hnode]
 from scipy.spatial.transform import Rotation,Slerp
 idl=next(n for n in hdoc['animations']if n['name']=='Idle')
 for c in idl['channels']:
  s=idl['samplers'][c['sampler']];p=c['target']['path'];t=accessor(hdoc,hbin,s['input']).ravel();v=accessor(hdoc,hbin,s['output']);t0=np.clip(.5,t[0],t[-1])
  r[c['target']['node']][p]=Slerp(t,Rotation.from_quat(v))([t0]).as_quat()[0] if p=='rotation'and len(t)>1 else np.array([np.interp(t0,t,v[:,k])for k in range(v.shape[1])])
 worlds={}
 def go(i):
  if i in worlds:return worlds[i]
  q=r[i];n=hnode[i];m=np.eye(4)
  if 'matrix'in n:m=np.array(n['matrix']).reshape(4,4).T
  else:m[:3,:3]=Rotation.from_quat(q['rotation']).as_matrix()@np.diag(q['scale']);m[:3,3]=q['translation']
  worlds[i]=go(pa[i])@m if i in pa else m;return worlds[i]
 mat=np.array([go(i)for i in sk['joints']]);ac=hdoc['accessors'][sk['inverseBindMatrices']];vi=hdoc['bufferViews'][ac['bufferView']]
 inv=np.frombuffer(hbin,dtype='<f4',count=ac['count']*16,offset=vi.get('byteOffset',0)+ac.get('byteOffset',0)).reshape(-1,4,4).transpose(0,2,1);mat2=mat@inv
 sky=np.zeros_like(h)
 for i in range(4):sky+=np.einsum('nij,nj->ni',mat2[J[:,i]],h)*W[:,i,None]
 parts=[(sky[:,:3],F0,uv0,G)]
 for i,n in enumerate(hnode):
  if n.get('name','').startswith('V90 dorsal shield')and 'mesh'in n:
   p=hdoc['meshes'][n['mesh']]['primitives'][0];v=accessor(hdoc,hbin,p['attributes']['POSITION']).astype(float);f=accessor(hdoc,hbin,p['indices']).reshape(-1,3);uv=np.zeros((len(v),2));q=(go(i)@np.column_stack([v,np.ones(len(v))]).T).T[:,:3];parts.append((q,f,uv,I if 'Base'in n['name']else(P if 'Tip'in n['name']else M)))
 wrist=mat[next(i for i,n in enumerate(sk['joints'])if hnode[n]['name']=='Wrist')][:3,3]
 return parts,wrist
for sd,path,sg in [('R',right,1),('L',left,-1)]:
 parts,wrist=hand_parts(path);q=[];f=[];mi=[];uv=[];n=0
 rot=np.array([[1,0,0],[0,0,1],[0,-1,0]],float);dest=np.array([sg*.344,.910,-.015])
 for p,ff,u,m in parts:q.extend(((p-wrist)@rot.T*.67+dest).tolist());f.extend((ff+n).tolist());uv.extend(u.tolist());mi.extend([m]*len(ff));n+=len(p)
 mesh('Hand.'+sd,prims(q,f,mi,uv));metrics['Hand.'+sd]={'actual_pose_parts':len(parts),'vertices':n,'tris':len(f),'scope':'five-digit baked relaxed native geometry, original TPP rigid joint'}
binary.extend(b'\0'*((-len(binary))%4));d['buffers'][0]['byteLength']=len(binary);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
source,_=read_glb(src);assert source['nodes']==d['nodes']and source['animations']==d['animations']
report={'parts_rebuilt':metrics,'original_nodes_exact':True,'original_animation_channels_exact':sum(len(a['channels'])for a in d['animations']),'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'scope':'isolated TPP visual art, rigid original joints preserved; no game/phone acceptance'}
out.with_suffix('.json').write_text(json.dumps(report,indent=2));print(report)
