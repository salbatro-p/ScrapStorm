"""Saqr V87 independent anatomical monocoque concept. Uses CC0 MakeHuman
technical source only, not ISFET art or any protected character. Rigid exact
legacy joints; analytic armored shape language and closed segmented casings.
No modification to runtime assets. Research art gate, not release."""
import bpy,os,math,sys,json,hashlib,importlib.util,numpy as np
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi
HERE=Path(__file__).resolve().parent
source=Path(os.environ['SAQR_CC0_SOURCE'])
out=Path(os.environ['SCRAP_CHARACTER_OUT'])
assert out!=HERE.parents[2]/'game/assets/characters'
os.environ['SCRAP_ACTORS']='__SAQR_V87_AUTHOR_ONLY__'
spec=importlib.util.spec_from_file_location('author',HERE/'build_characters.py')
A=importlib.util.module_from_spec(spec);spec.loader.exec_module(A)
# Native licensed topology, original male athletic morph weights specific to Saqr.
V=[];UV=[];faces=[];fuv=[];g=''
for l in (source/'hm08-base.obj').open():
 if l.startswith('v '):V.append(tuple(map(float,l.split()[1:4])))
 elif l.startswith('vt '):UV.append(tuple(map(float,l.split()[1:3])))
 elif l.startswith('g '):g=l.split()[1]
 elif l.startswith('f ') and g=='body':
  qs=[s.split('/') for s in l.split()[1:]];faces.append([int(x[0])-1 for x in qs]);fuv.append([int(x[1])-1 for x in qs])
V=np.array(V);UV=np.array(UV);ids=np.unique(sum(faces,[]));M={x:i for i,x in enumerate(ids)}
morphs={'universal-male-young-maxmuscle-averageweight.target':.92,'universal-male-young-averagemuscle-averageweight.target':.08}
for name,w in morphs.items():
 for line in (source/name).open():
  if line.startswith('#') or not line.strip():continue
  s=line.split();V[int(s[0])]+=np.array(list(map(float,s[1:4])))*w
floor=V[ids,1].min();top=V[ids,1].max();V[:,1]-=floor;V*=1.78/(top-floor)
# +Y front, preserve L/R naming with reflected source x.
P=np.column_stack((-V[:,0],V[:,2],V[:,1]));P[:,1]-=.013
rig=json.loads((source/'default.mhskel').read_text());weights=json.loads((source/'default_weights.mhw').read_text())['weights']
B=rig['bones'];J=rig['joints']
def center(name,end='head'):return P[J[B[name][end]]].mean(0)
A.start('hero');R=A.ROOT
torso=A.jt('Torso',(0,0,.93));head=A.jt('Head',(0,0,1.545))
nodes={'Root':R,'Torso':torso,'Head':head};targets={'Root':np.array([0.,0.,.90]),'Torso':np.array([0.,0.,.93]),'Head':np.array([0.,0.,1.545])}
for sig,side in [(-1,'L'),(1,'R')]:
 for n,p,par in [('Arm',(sig*.249,0,1.38),'Torso'),('Forearm',(sig*.31,.006,1.145),'Arm.'+side),('Hand',(sig*.344,.015,.91),'Forearm.'+side),('Leg',(sig*.108,0,.86),'Root'),('Shin',(sig*.125,.006,.50),'Leg.'+side),('Foot',(sig*.133,0,.125),'Shin.'+side)]:
  k=n+'.'+side;nodes[k]=A.jt(k,p,nodes[par]);targets[k]=np.array(p)
# Fit anatomical intervals to exact target joint pivots; independently
# scale muscular transverse dimensions, not entire body uniformly.
def affine(a,b,c,d,scale):
 a,b,c,d=map(np.asarray,(a,b,c,d));u=(b-a);v=(d-c);L=np.linalg.norm(u);Q=np.linalg.norm(v);u/=L;v/=Q
 rot=np.array(Vector(u).rotation_difference(Vector(v)).to_matrix())
 # anisotropic axial fit + lateral shape envelope
 mat=rot@(np.eye(3)*scale+(Q/L-scale)*np.outer(u,u))
 return mat,c-mat@a
T={}
T['Root']=(np.diag([1.16,1.12,.92]),np.array([0,0,.895])-np.diag([1.16,1.12,.92])@center('root'))
# shoulder-to-neck source fit and larger mechanical pectoral/back width.
a=center('spine05');b=center('neck01');c=np.array([0,0,.94]);d=np.array([0,0,1.47]);T['Torso']=affine(a,b,c,d,1.26)
T['Head']=(np.diag([1.02,1.02,1.02]),np.array([0,0,1.57])-np.diag([1.02,1.02,1.02])@center('head'))
for s in ['L','R']:
 for region,n1,n2,t1,t2,scale in [
 ('Arm','upperarm01','lowerarm01','Arm','Forearm',1.20),('Forearm','lowerarm01','wrist','Forearm','Hand',1.22),
 ('Leg','upperleg01','lowerleg01','Leg','Shin',1.10),('Shin','lowerleg01','foot','Shin','Foot',1.13)]:
  T[region+'.'+s]=affine(center(n1+'.'+s),center(n2+'.'+s),targets[t1+'.'+s],targets[t2+'.'+s],scale)
 # hand rotates with mapped anatomical forearm direction, use the same fitted rotation independently of axial compression.
 source_a=center('lowerarm01.'+s);source_b=center('wrist.'+s);target_a=targets['Forearm.'+s];target_b=targets['Hand.'+s]
 rot=np.array(Vector(source_b-source_a).rotation_difference(Vector(target_b-target_a)).to_matrix())*1.06
 T['Hand.'+s]=(rot,target_b-rot@source_b)
 # leave sole facing +Y rather than inheriting lowerleg bend
 a=center('foot.'+s);mat=np.diag([1.09,1.16,1.15]);c=targets['Foot.'+s].copy();c[2]=.096
 T['Foot.'+s]=(mat,c-mat@a)
def zone(b):
 s=b[-1] if b.endswith(('.L','.R')) else ''
 if b.startswith(('upperarm',)):return 'Arm.'+s
 if b.startswith(('lowerarm',)):return 'Forearm.'+s
 if b.startswith(('wrist','finger','metacarpal')):return 'Hand.'+s
 if b.startswith(('upperleg',)):return 'Leg.'+s
 if b.startswith(('lowerleg',)):return 'Shin.'+s
 if b.startswith(('foot','toe')):return 'Foot.'+s
 if b.startswith(('root','pelvis')):return 'Root'
 if b.startswith(('neck','spine','clavicle','shoulder','breast','levator')):return 'Torso'
 return 'Head'
names=list(nodes);W=np.zeros((len(ids),len(names)))
for bone,items in weights.items():
 region=zone(bone)
 if region not in nodes:continue
 k=names.index(region)
 for index,val in items:
  if index in M and val>0:W[M[index],k]+=val
total=W.sum(1);assert np.all(total>1e-9);W/=total[:,None]
Q=np.zeros((len(ids),3))
for k,name in enumerate(names):
 mat,tr=T[name];Q+=(P[ids]@mat.T+tr)*W[:,k,None]
F=np.array([[M[x] for x in f] for f in faces]);assert F.shape[1]==4
# Calculate a consistent outward normal for the reflected/native body.
# Coordinate reflection and axis permutation preserve determinant orientation.
tmp=bpy.data.meshes.new('anatomical reference mapped');tmp.from_pydata(Q.tolist(),[],F.tolist());tmp.update()
N=np.array([tuple(v.normal) for v in tmp.vertices])
# Build one shared exoframe shape, derived from native body rather than tubes.
def smooth(x):return np.clip(x,0,1)**2*(3-2*np.clip(x,0,1))
own=W.argmax(1);confidence=W.max(1)
rel=np.zeros(len(Q));mode=np.zeros(len(Q),dtype=int);axial=np.zeros(len(Q))
# material hierarchy by body region + continuous surface relief, exact mesh topology.
for k,name in enumerate(names):
 use=own==k;p=Q[use];n=N[use];x,y,z=p.T
 if name=='Head':continue
 if name=='Torso':
  # large plate forms across pectorals/back integrated into surface, flexible abdominals.
  upper=smooth((z-1.065)/.19)*smooth((1.48-z)/.065)
  central=np.exp(-((x/.055)**2));front=smooth((n[:,1]-.05)/.45)
  seam=np.exp(-((abs(x)-(.045+.065*smooth((z-1.16)/.19)))/.010)**2)
  rel[use]=.009+.034*upper+.018*front*upper*(1-central)-.009*seam*upper
  mode[use]=np.where((front>.45)&(upper>.35)&(central<.55),1,np.where(upper>.35,2,0))
 elif name=='Root':
  rel[use]=.018;mode[use]=np.where(abs(x)>.10,2,0)
 elif name.startswith(('Arm.','Forearm.','Leg.','Shin.')):
  # Use native segment-relative axial coordinates: flex area ends clear.
  a=targets[name]
  nextn=('Forearm.'+name[-1] if name.startswith('Arm.') else 'Hand.'+name[-1] if name.startswith('Forearm.') else 'Shin.'+name[-1] if name.startswith('Leg.') else 'Foot.'+name[-1])
  d=targets[nextn]-a;t=(p-a)@d/(d@d);axial[use]=t
  shell=smooth((t+.07)/.15)*smooth((.99-t)/.18)
  front=smooth((n[:,1]+.12)/.75);outside=smooth((np.sign(a[0])*n[:,0]+.05)/.7)
  rel[use]=.008+shell*(.021+.016*front+.010*outside)
  if name.startswith('Arm.'):rel[use]+=.018*shell*outside
  mode[use]=np.where(shell>.35,np.where(front>.48,1 if name.startswith(('Arm.','Leg.')) else 2,2),0)
 elif name.startswith('Hand.'):
  rel[use]=.004+.005*smooth((n[:,1]+.2)/.8);mode[use]=np.where(n[:,1]>.35,2,0)
 elif name.startswith('Foot.'):
  rel[use]=.013+.012*smooth((z-.025)/.10);mode[use]=np.where(z>.05,2,0)
# Fade relief at native skin-weight transitions; no abrupt disconnected silhouette.
rel*=np.clip((confidence-.25)/.55,.30,1)
Q2=Q+N*rel[:,None]
# Enforce ground contact for actual boots; avoid toes penetrating plane.
Q2[:,2]=np.maximum(.004,Q2[:,2]);qmin=float(Q2[:,2].min())
# Generate separate material patches for each rigid segment. Mesh boundaries exactly
# match at neutral because every patch shares source vertices and relief. Flexible
# casing seams get subtle physical thickness via inward solidification.
for n,c,m,r in [('V87 flex elastomer','243D47',.05,.83),('V87 rescue ivory ceramic','D7CDAD',.18,.43),('V87 petrol enamel','417C82',.22,.40),('V87 brushed titanium','72949A',.55,.41),('V87 orange safety insert','B8652C',.18,.49)]:
 A.paint(n,c,m,r,grain=True)
mats=['V87 flex elastomer','V87 rescue ivory ceramic','V87 petrol enamel']
face_zone=np.argmax(W[F].mean(1),axis=1)
face_color=np.argmax(np.stack([(mode[F]==k).sum(1) for k in range(3)],1),axis=1)
made=0;covered=0;patches=[]
for k,name in enumerate(names):
 if name=='Head':continue
 for m,mat in enumerate(mats):
  take=np.where((face_zone==k)&(face_color==m))[0]
  if not len(take):continue
  f=F[take];inds=np.unique(f);idx={v:i for i,v in enumerate(inds)}
  o=A.mesh('Anatomical monocoque '+name+' '+str(m),Q2[inds].tolist(),[[idx[v] for v in row] for row in f],mat,nodes[name],True)
  # Exact native UV topology preserved for every authored face.
  uv=o.data.uv_layers.active
  for poly,fi in zip(o.data.polygons,take):
   for li,ui in zip(poly.loop_indices,fuv[int(fi)]):uv.data[li].uv=UV[ui]
  # No duplicate visible layer: closed narrow inward section on each casing patch.
  mod=o.modifiers.new('Inward casing thickness','SOLIDIFY');mod.thickness=.004;mod.offset=-1
  made+=1;covered+=len(f);patches.append({'joint':name,'material':mat,'faces':len(f),'vertices':len(inds)})
# Helmet: continuous original angular protective exoshell, matched to actual
# anatomical envelope but no human face is visible. A broad sloped dark optical
# band is integral geometry, not a round floating visor.
def helmet_func(u,v):
 t=2*pi*v;z=1.496+.314*u;profile=np.interp(u,[0,.09,.23,.43,.65,.81,.94,1],[.054,.093,.125,.143,.141,.119,.073,.011])
 # broad wedge cheek and swept skull; deliberately integrated faceted falcon keel
 front=max(0,sin(t));back=max(0,-sin(t));r=profile*(1+.035*cos(4*t))
 x=r*math.copysign(abs(cos(t))**.77,cos(t))
 y=(r*1.02)*math.copysign(abs(sin(t))**.76,sin(t))-.028*u
 y+=front*(.023*np.exp(-((u-.32)/.20)**2)+.013*np.exp(-((x/.032)**2))*np.exp(-((u-.43)/.31)**2))
 # recessed optical track with actual geometric depth
 bandcenter=.60+.055*abs(x)/.14
 band=np.exp(-((u-bandcenter)/.085)**6)*smooth((front-.40)/.35)
 y-=.014*band
 return (x,y,z),band
nu=112;nv=76;hvs=[];hf=[];hm=[]
for i in range(nv):
 for j in range(nu):hvs.append(helmet_func(i/(nv-1),j/nu)[0])
for i in range(nv-1):
 for j in range(nu):
  q=(j+1)%nu;hf.append((i*nu+j,i*nu+q,(i+1)*nu+q,(i+1)*nu+j));_,band=helmet_func((i+.5)/(nv-1),(j+.5)/nu);hm.append(1 if band>.66 else 2 if i<16 else 0)
hf.extend([tuple(range(nu-1,-1,-1)),tuple((nv-1)*nu+j for j in range(nu))]);hm.extend([2,0])
for k,mat in enumerate(['V87 rescue ivory ceramic','Dark glass','V87 petrol enamel']):
 fs=[f for i,f in enumerate(hf) if hm[i]==k];inds=np.unique(sum((list(f) for f in fs),[]));idx={v:i for i,v in enumerate(inds)}
 A.mesh('Continuous sculpted helmet region '+str(k),[hvs[i] for i in inds],[[idx[v] for v in f] for f in fs],mat,head,True)
for side in [-1,1]:
 pts=[]
 # tapered glowing slit follows the recessed actual helmet radius, not an extra visor.
 for t in np.linspace(.255 if side>0 else .075,.435 if side>0 else .245,30):
  u=.61+.035*abs(cos(2*pi*t));p,_=helmet_func(u,t)
  pts.append((p[0],p[1]+.003,p[2]))
 A.tube('Saqr recessed amber scan filament',pts,.0025,'Amber spark',head,8)
# Small carefully positioned service accent on actual shoulder/chest no repeating primitive adornment.
# Add flexible compact joint seals at exact legacy motion pivots, behind segmented shell.
for side in [-1,1]:
 for name,r,mat in [('Forearm',.059,'V87 flex elastomer'),('Shin',.071,'V87 flex elastomer'),('Hand',.038,'V87 flex elastomer')]:
  s='L' if side<0 else 'R';j=nodes[name+'.'+s];p=targets[name+'.'+s]
  # internal joint fill, geometrically below outer casing and joint hinge.
  A.ell('Internal flexible joint sleeve',p,(r*2,r*1.75,r*1.8),mat,j,24,14)
# Arm and leg source shape fits tested from native joint alignment, no modified gameplay transforms.
# Record ground & anatomical continuity metrics (source exact face membership).
result={'native_source_vertices':len(ids),'native_source_faces':len(F),'covered_body_faces':covered,'excluded_head_faces':int(np.count_nonzero(face_zone==names.index('Head'))),'distinct_patches':made,'normalized_weights_max_error':float(np.max(abs(W.sum(1)-1))),'min_world_z':qmin,'joint_targets':{k:v.tolist() for k,v in targets.items()},'patches':patches,'native_source_sha256':{n:hashlib.sha256((source/n).read_bytes()).hexdigest() for n in ['hm08-base.obj','default.mhskel','default_weights.mhw']+list(morphs)},'scope':'isolated source study, rigid seam deformation, art and phone not accepted'}
assert result['covered_body_faces']+result['excluded_head_faces']==len(F)
(out/'anatomy-metrics.json').write_text(json.dumps(result,indent=2))
A.export_current('hero','hero')
