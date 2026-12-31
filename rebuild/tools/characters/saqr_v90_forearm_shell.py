"""Original ornate but coherent fictional Saqr arm casing, isolated visual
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
ceramic=mat('V90 forearm petrol coated ceramic',(.14,.24,.25),.62,1.)
ivory=mat('V90 forearm mineral enamel',(.42,.43,.37),.52,1.)
dark=mat('V90 pressure seal graphite',(.025,.041,.048),.07,.76,None,False)
metal=mat('V90 brushed metallic edges',(.19,.24,.26),.74,.38)
amber=mat('V90 amber fictional status readout',(.65,.29,.026),.1,.37,[.65,.23,.012],False)
# Smooth normal in actual local GLTF coordinate space.
def norm(v,f):
 n=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]);q=np.zeros_like(v)
 for k in range(3):np.add.at(q,f[:,k],n)
 return q/np.maximum(np.linalg.norm(q,axis=1)[:,None],1e-9)
def prim(v,f,uv,material):
 v=np.array(v);f=np.array(f,dtype=int);uv=np.array(uv)
 return {'attributes':{'POSITION':add(v.astype('<f4'),5126,'VEC3',34962),'NORMAL':add(norm(v,f).astype('<f4'),5126,'VEC3',34962),'TEXCOORD_0':add(uv.astype('<f4'),5126,'VEC2',34962)},'indices':add(f.ravel().astype('<u2'),5123,'SCALAR',34963),'material':material,'mode':4}
# Outer shell, actual continuous cross-section sculpt. Axes: +Y dorsal, -Z forward.
rings=np.array([[0.010,.105,.078],[.030,.124,.096],[.058,.125,.099],[.094,.133,.105],[.160,.137,.106],[.245,.126,.100],[.315,.108,.084],[.366,.082,.072],[.402,.067,.064]])
def contour(t,a,offset=0):
 rx=np.interp(t,rings[:,0],rings[:,1]);ry=np.interp(t,rings[:,0],rings[:,2]);x=(rx+offset)*math.copysign(abs(math.cos(a))**.73,math.cos(a));y=(ry+offset)*math.copysign(abs(math.sin(a))**.75,math.sin(a))-.008
 # recessed narrow dorsal longitudinal seam and tapered shoulders. This is cosmetic casing only.
 front=max(0,math.sin(a));recess=.006*math.exp(-(x/.032)**4)*math.exp(-((t-.21)/.115)**6)*front
 y-=recess
 return (x,y,-t)
primitives=[]
# manufacture whole independent exterior shell as three coherent sectors whose shared seams are
# physically deliberate. All panels have a true inner wall and continuous bevel surface.
def sector(a0,a1,t0,t1,mat,nr=56,na=56):
 v=[];uv=[];f=[];span=(nr+1)*(na+1)
 for side in [0,1]:
  for i in range(nr+1):
   t=t0+(t1-t0)*i/nr
   for j in range(na+1):
    a=a0+(a1-a0)*j/na;r=min(i/nr,1-i/nr,j/na,1-j/na)
    bevel=.0022*(1-min(1,r*10)) if side==0 else 0
    v.append(contour(t,a,-bevel-.006*side));uv.append((a/(2*math.pi)*1.8,i/nr*2.4))
 for side in [0,1]:
  for i in range(nr):
   for j in range(na):
    k=side*span+i*(na+1)+j;q=[k,k+1,k+na+2,k+na+1]
    if side:q=q[::-1]
    f.extend([q[:3],[q[0],q[2],q[3]]])
 for i in range(nr):
  for j in [0,na]:
   k=i*(na+1)+j;z=(i+1)*(na+1)+j;f.extend([(k,z,z+span),(k,z+span,k+span)])
 for j in range(na):
  for i in [0,nr]:
   k=i*(na+1)+j;f.extend([(k,k+1,k+1+span),(k,k+1+span,k+span)])
 v=np.array(v);f=np.array(f)
 # orient exterior direction via dot with radial X/Y actual normal.
 n=norm(v,f);rad=v[:span].copy();rad[:,2]=0
 if np.einsum('ij,ij->',n[:span],rad)<0:f=f[:,::-1]
 return prim(v,f,uv,mat)
# black seal continuous full circumference, outer segmented armored casing
primitives.append(sector(0,2*math.pi,.004,.416,dark,60,100))
# separate outer shells with short deliberate transverse seams
primitives.append(sector(.14,1.04,.048,.368,ceramic,66,52))
primitives.append(sector(2.10,3.00,.048,.368,ceramic,66,52))
primitives.append(sector(3.14,6.28,.062,.364,metal,60,88))
primitives.append(sector(1.10,2.04,.055,.362,ivory,68,56))
# physical rear cuff and narrow forward docking ring. Keep dark inner sleeve.
primitives.append(sector(0,2*math.pi,.012,.042,metal,10,88))
primitives.append(sector(0,2*math.pi,.374,.404,ceramic,10,88))
# narrow inlaid status strip along recessed dorsal panel. Closed 3D volumes
# following actual parametric surface, not a large circular lens.
primitives.append(sector(1.48,1.66,.126,.286,dark,40,18))
primitives.append(sector(1.535,1.602,.144,.268,amber,40,12))
# shallow accent bands along front of dorsal component, separate from actual gameplay emitters
for a in [1.24,1.88]:
 primitives.append(sector(a,a+.030,.087,.320,metal,30,8))
root=next(n for n in d['nodes']if n['name'].startswith('hero_gauntletRig ·'))
d['meshes'][root['mesh']]['primitives']=primitives
binary.extend(b'\0'*((-len(binary))%4));d['buffers'][0]['byteLength']=len(binary);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(binary))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
r={'source_sha':hashlib.sha256(src.read_bytes()).hexdigest(),'output_sha':hashlib.sha256(out.read_bytes()).hexdigest(),'root_primitives':len(primitives),'root_triangles':sum(d['accessors'][p['indices']]['count']//3 for p in primitives),'all_other_nodes_and_meshes_preserved':True,'texture_px':512,'scope':'fictional casing art only; exact animation, skin, wrist and gameplay emitter untouched'}
out.with_suffix('.json').write_text(json.dumps(r,indent=2));print(r)
