"""Original asymmetric companion-arm casing for Saqr, isolated visual
replacement of forearm root mesh. Existing anatomical fingers/animations and
all gameplay emitter, damage, physics and collision values are unchanged."""
import sys,json,struct,hashlib,math,numpy as np
from pathlib import Path
from pack_gauntlet_mobile import read_glb,accessor
from PIL import Image
from scipy.ndimage import gaussian_filter
src,out=map(Path,sys.argv[1:3]);d,b=read_glb(src);binary=bytearray(b)
def add(a,component,kind,t=None):
 a=np.ascontiguousarray(a);binary.extend(b'\0'*((-len(binary))%4));v={'buffer':0,'byteOffset':len(binary),'byteLength':a.nbytes}
 if t:v['target']=t
 vi=len(d['bufferViews']);d['bufferViews'].append(v);binary.extend(a.tobytes());j=len(d['accessors']);q={'bufferView':vi,'componentType':component,'type':kind,'count':len(a)}
 if kind=='VEC3':q.update({'min':a.min(0).tolist(),'max':a.max(0).tolist()})
 d['accessors'].append(q);return j
def png(a,name,mi):
 import io
 buf=io.BytesIO();Image.fromarray(a).save(buf,format='PNG');raw=buf.getvalue();binary.extend(b'\0'*((-len(binary))%4));i=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':len(binary),'byteLength':len(raw)});binary.extend(raw)
 j=len(d['images']);d['images'].append({'bufferView':i,'mimeType':'image/png','name':name});k=len(d['textures']);d['textures'].append({'sampler':0,'source':j});return k
# Actual procedural surface micro-relief texture, no directionally baked lighting.
# Use small deterministic periodic noise plus narrow machined line texture.
rng=np.random.default_rng(90);n=512;y,x=np.mgrid[0:n,0:n];noise=gaussian_filter(rng.normal(0,1,(n,n)),1.1,mode='wrap')
fine=gaussian_filter(rng.normal(0,1,(n,n)),.45,mode='wrap')
height=.014*noise+.003*np.sin(2*np.pi*y/7)+.0018*fine
gy=(np.roll(height,-1,0)-np.roll(height,1,0))*.5;gx=(np.roll(height,-1,1)-np.roll(height,1,1))*.5;nn=np.stack([-gx*14,-gy*14,np.ones_like(gx)],axis=2);nn/=np.linalg.norm(nn,axis=2,keepdims=True)
normal=png(np.clip(np.rint((nn*.5+.5)*255),0,255).astype(np.uint8),'V90 actual periodic machined normal',0)
rough=np.clip(.48+.10*noise+.02*np.sin(2*np.pi*y/13),.28,.68)
orm=png(np.stack([np.ones_like(rough)*255,rough*255,np.ones_like(rough)*66],2).astype(np.uint8),'V90 ceramic ORM',0)
def mat(n,col,metal,rough,em=None,tex=True):
 m={'name':n,'pbrMetallicRoughness':{'baseColorFactor':[*col,1],'metallicFactor':metal,'roughnessFactor':rough}}
 if tex:m['normalTexture']={'index':normal,'scale':.32};m['pbrMetallicRoughness']['metallicRoughnessTexture']={'index':orm}
 if em:m['emissiveFactor']=em
 j=len(d['materials']);d['materials'].append(m);return j
ceramic=mat('V91 support ceramic deep petrol',(.041,.110,.135),.32,1.)
ivory=mat('V91 support mineral ceramic enamel',(.22,.27,.28),.18,1.)
dark=mat('V90 pressure seal graphite',(.025,.041,.048),.07,.76,None,False)
metal=mat('V91 support brushed titanium',(.075,.12,.15),.86,.43)
amber=mat('V91 cyan support sensor',(.025,.34,.44),.08,.45,[.018,.18,.25],False)
# Smooth normal in actual local GLTF coordinate space.
def norm(v,f):
 n=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]);q=np.zeros_like(v)
 for k in range(3):np.add.at(q,f[:,k],n)
 return q/np.maximum(np.linalg.norm(q,axis=1)[:,None],1e-9)
def prim(v,f,uv,material):
 v=np.array(v);f=np.array(f,dtype=int);uv=np.array(uv)
 return {'attributes':{'POSITION':add(v.astype('<f4'),5126,'VEC3',34962),'NORMAL':add(norm(v,f).astype('<f4'),5126,'VEC3',34962),'TEXCOORD_0':add(uv.astype('<f4'),5126,'VEC2',34962)},'indices':add(f.ravel().astype('<u2'),5123,'SCALAR',34963),'material':material,'mode':4}
# Outer shell, actual continuous cross-section sculpt. Axes: +Y dorsal, -Z forward.
rings=np.array([[0.010,.100,.079],[.030,.117,.085],[.058,.121,.089],[.094,.124,.093],[.160,.129,.097],[.245,.113,.087],[.315,.097,.076],[.366,.079,.069],[.402,.067,.064]])
def contour(t,a,offset=0):
 rx=np.interp(t,rings[:,0],rings[:,1]);ry=np.interp(t,rings[:,0],rings[:,2]);shape=.94+.06*math.exp(-((t-.02)/.035)**2)+.06*math.exp(-((t-.397)/.033)**2);rx*=min(1.0,shape);ry*=min(1.0,shape);x=(rx+offset)*math.copysign(abs(math.cos(a))**.52,math.cos(a));y=(ry+offset)*math.copysign(abs(math.sin(a))**.57,math.sin(a))-.008
 # recessed narrow dorsal longitudinal seam and tapered shoulders. This is cosmetic casing only.
 front=max(0,math.sin(a));recess=.006*math.exp(-(x/.032)**4)*math.exp(-((t-.21)/.115)**6)*front
 y-=recess
 # offset sculpting, slender asymmetrical casing with smooth wrist transition
 x+=.009*math.exp(-((t-.21)/.10)**4)
 y+=.007*math.exp(-((a-.86)/.35)**4)*math.exp(-((t-.21)/.10)**4)
 return (x,y,-t)
# Single continuous closed casing with shared edge topology. Integrated material/relief
# bands rather than several coplanar skins. The earlier C shell visibly z-fought.
# Only the matching original wrist-bearing mesh is separate.
nr,na=112,144
v=[];uv=[];F=[];labels=[]
for side in [0,1]:
 for i in range(nr+1):
  t=.005+.400*i/nr
  for j in range(na):
   a=2*math.pi*j/na
   # very small rounded physical panel steps, not another overlaid mesh.
   top=math.sin(a)>0
   edge=min(abs(a-.14),abs(a-1.04),abs(a-1.10),abs(a-2.04),abs(a-2.10),abs(a-3.0))
   groove=.0017*math.exp(-(edge/.025)**2) if top else 0.
   ends=.003*math.exp(-((t-.041)/.006)**2)+.002*math.exp(-((t-.374)/.006)**2)
   inset=.0041*math.exp(-((a-math.pi/2)/.37)**6)*math.exp(-((t-.207)/.083)**6)
   vent=0.0
   for c in (.55,2.48):
    if .115<t<.29:
     phase=(t-.11)/.036;groov=math.exp(-((phase-round(phase))/.14)**4);vent+=.0040*math.exp(-((a-c)/.16)**6)*groov
   # broad angled chamfer around forward enclosure
   inset+=vent+.0025*math.exp(-((t-.322-.016*math.cos(2*a))/.005)**2)
   v.append(contour(t,a,-groove-ends-inset-.007*side));uv.append((a/(2*math.pi)*2.2,i/nr*2.6))
N=(nr+1)*na
for side in [0,1]:
 for i in range(nr):
  t=.005+.400*(i+.5)/nr
  for j in range(na):
   a=2*math.pi*(j+.5)/na;k=side*N+i*na+j;q=[k,side*N+i*na+(j+1)%na,side*N+(i+1)*na+(j+1)%na,k+na]
   if side:q=q[::-1]
   F.extend([q[:3],[q[0],q[2],q[3]]])
   if side:label=dark
   elif t<.042 or t>.377:label=metal
   elif (1.18<a<1.96 and .125<t<.291):
    label=amber if (abs(a-1.37)<.038 and .15<t<.24) or (abs(a-1.57)<.038 and .15<t<.26) or (abs(a-1.77)<.038 and .15<t<.24)else dark
   elif ((1.24<a<1.28 or 1.88<a<1.92)and .087<t<.320):label=metal
   elif .115<t<.29 and (abs(a-.55)<.14 or abs(a-2.48)<.14) and abs((t-.11)/.036-round((t-.11)/.036))<.13:label=dark
   elif abs(t-.322-.016*math.cos(2*a))<.004:label=dark
   elif 1.38<a<1.82:label=ivory
   elif math.sin(a)>0:label=ceramic
   else:label=metal
   labels.extend([label,label])
for i in [0,nr]:
 for j in range(na):
  k=i*na+j;z=i*na+(j+1)%na;F.extend([(k,z,z+N),(k,z+N,k+N)]);labels.extend([dark,dark])
v=np.array(v);F=np.array(F);uv=np.array(uv);n=norm(v,F)
rad=v[:N].copy();rad[:,2]=0
if np.einsum('ij,ij->',n[:N],rad)<0:F=F[:,::-1];n=norm(v,F)
# Shared positions/normals/UV, disjoint face index sets. No coincident geometry.
attrs={'POSITION':add(v.astype('<f4'),5126,'VEC3',34962),'NORMAL':add(n.astype('<f4'),5126,'VEC3',34962),'TEXCOORD_0':add(uv.astype('<f4'),5126,'VEC2',34962)}
labels=np.array(labels);primitives=[]
for matid in np.unique(labels):
 ix=F[labels==matid];primitives.append({'attributes':attrs.copy(),'indices':add(ix.reshape(-1).astype('<u2'),5123,'SCALAR',34963),'material':int(matid),'mode':4})
# Every indexed triangle has exactly one assigned material. Check a closed manifold topology.
edd=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[0,2]]]),axis=1);_,counts=np.unique(edd,axis=0,return_counts=True)
assert (counts==2).all()
root=next(n for n in d['nodes']if n['name'].startswith('hero_gauntletRig ·'))
d['meshes'][root['mesh']]['primitives']=primitives
binary.extend(b'\0'*((-len(binary))%4));d['buffers'][0]['byteLength']=len(binary);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
r={'source_sha':hashlib.sha256(src.read_bytes()).hexdigest(),'output_sha':hashlib.sha256(out.read_bytes()).hexdigest(),'root_primitives':len(primitives),'root_triangles':sum(d['accessors'][p['indices']]['count']//3 for p in primitives),'all_other_nodes_and_meshes_preserved':True,'texture_px':512,'single_surface_topology_edges':len(counts),'boundary_edges':int((counts==1).sum()),'nonmanifold_edges':int((counts>2).sum()),'scope':'fictional casing art only; exact animation, skin, wrist and gameplay emitter untouched'}
out.with_suffix('.json').write_text(json.dumps(r,indent=2));print(r)
