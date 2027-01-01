"""V97: continuous double-curved original Saqr head/neck exploration study.
Input V96 actual regenerated GLB; replace only Head scene owner and add closed
collar shells to Torso. All original nodes, clip samplers, hand/foot meshes and
non-head/non-torso mesh definitions remain exact. No gameplay or weapon changes.
"""
import copy,sys,struct,json,math,hashlib,io
from pathlib import Path
import numpy as np
from scipy.interpolate import PchipInterpolator
from PIL import Image
from pack_gauntlet_mobile import read_glb,accessor
src,out=map(Path,sys.argv[1:]);d,b=read_glb(src);orig=copy.deepcopy(d);bb=bytearray(b)
def view(raw,target=None):
 bb.extend(b'\0'*((-len(bb))%4));i=len(d['bufferViews']);v=dict(buffer=0,byteOffset=len(bb),byteLength=len(raw))
 if target:v['target']=target
 d['bufferViews'].append(v);bb.extend(raw);return i
def add(a,kind,component,target,ext=False):
 a=np.ascontiguousarray(a);j=len(d['accessors']);v=dict(bufferView=view(a.tobytes(),target),componentType=component,type=kind,count=len(a))
 if ext:v.update(min=a.min(0).tolist(),max=a.max(0).tolist())
 d['accessors'].append(v);return j
def imgtex(rgb,name):
 f=io.BytesIO();Image.fromarray(rgb,'RGB').save(f,format='PNG',compress_level=7);d.setdefault('images',[]).append(dict(name=name,bufferView=view(f.getvalue()),mimeType='image/png'))
 d.setdefault('textures',[]).append(dict(source=len(d['images'])-1,sampler=0));return len(d['textures'])-1
# Reproducible, subtle material variation (not a high-to-low bake). Native UV.
rng=np.random.default_rng(97);N=1024
Y,X=np.mgrid[0:N,0:N];u=X/N;v=Y/N
fine=rng.normal(0,1,(N,N));brush=np.sin(2*np.pi*(u*215+v*.35))*.5+rng.normal(0,.12,(N,N))
micro=.8*fine+.5*brush+.85*np.sin(2*np.pi*(v*3+u*2))
color=np.clip(235+micro*4,0,255).astype('uint8')
tex=imgtex(np.stack([color]*3,-1),'V97 subtle brushed color variation')
rough=np.clip(112+micro*8,30,220).astype('uint8');orm=imgtex(np.stack([np.full_like(rough,255),rough,np.full_like(rough,255)],-1),'V97 roughness variation')
height=(brush*.002+fine*.00045);dx=np.roll(height,-1,axis=1)-np.roll(height,1,axis=1);dy=np.roll(height,-1,axis=0)-np.roll(height,1,axis=0)
normal=np.stack([-dx*5,-dy*5,np.ones_like(dx)],-1);normal/=np.linalg.norm(normal,axis=-1,keepdims=True);normaltex=imgtex(np.round((normal*.5+.5)*255).astype('uint8'),'V97 shallow machining normal')
def material(name,c,m,r,em=None,texture=False):
 p=dict(baseColorFactor=[*c,1],metallicFactor=m,roughnessFactor=r)
 if texture:p['baseColorTexture']=dict(index=tex);p['metallicRoughnessTexture']=dict(index=orm);p['roughnessFactor']=min(1,r*2)
 q=dict(name=name,pbrMetallicRoughness=p)
 if texture:q['normalTexture']=dict(index=normaltex,scale=.6)
 if em:q['emissiveFactor']=em
 d['materials'].append(q);return len(d['materials'])-1
PALE=material('V97 warm pale ceramic',(.40,.38,.32),0,.49,texture=True)
PETROL=material('V97 weathered deep blue green enamel',(.026,.095,.100),0,.43,texture=True)
ALLOY=material('V97 brushed alloy',(.26,.30,.31),1,.43,texture=True)
BLACK=material('V97 sealed dark elastomer',(.011,.018,.022),0,.73)
LENS=material('V97 smoked graphite optical ceramic',(.009,.023,.028),.45,.24,texture=True)
AMBER=material('V97 restrained amber status light',(.55,.19,.014),0,.28,[.45,.12,.012])
CYAN=material('V97 dim secondary status',(.025,.16,.18),0,.3,[.018,.19,.22])
def normals(V,F):
 n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]);a=np.zeros_like(V)
 for i in range(3):np.add.at(a,F[:,i],n)
 return a/np.maximum(np.linalg.norm(a,axis=1,keepdims=True),1e-12)
def closed_shape(owner,profiles,height_samples,angular_samples,deflect,material_at):
 ys=np.linspace(profiles[0][0],profiles[-1][0],height_samples);p=np.array(profiles)
 interp=PchipInterpolator(p[:,0],p[:,1:],axis=0)(ys)
 V=[];UV=[];F=[];M=[];S=angular_samples
 for j,(y,rr) in enumerate(zip(ys,interp)):
  rx,rz,cz=rr
  for i in range(S):
   t=2*math.pi*i/S;c=math.cos(t);q=math.sin(t);x=rx*np.sign(q)*abs(q)**.77;z=cz-rz*np.sign(c)*abs(c)**.79
   x,z=deflect(y,t,x,z,rx,rz)
   V.append((x,y,z));UV.append((i/S,j/(height_samples-1)))
 for j in range(height_samples-1):
  for i in range(S):
   a=j*S+i;bn=j*S+(i+1)%S
   F.extend([(a,bn,bn+S),(a,bn+S,a+S)]);m=material_at((ys[j]+ys[j+1])*.5,2*math.pi*(i+.5)/S);M.extend([m,m])
 for j in [0,height_samples-1]:
  rx,rz,cz=interp[j];c=len(V);V.append((0,ys[j],cz));UV.append((.5,j/(height_samples-1)))
  for i in range(S):
   a=j*S+i;bn=j*S+(i+1)%S;F.append((a,bn,c)if j==0 else(c,bn,a));M.append(BLACK if j==0 else PALE)
 V=np.array(V);F=np.array(F);M=np.array(M);UV=np.array(UV)
 if np.sum(np.einsum('ij,ij->i',V[F[:,0]],np.cross(V[F[:,1]],V[F[:,2]])))<0:F=F[:,::-1]
 E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),axis=1);assert np.all(np.unique(E,axis=0,return_counts=True)[1]==2)
 # split UV seam per triangle for material bake; normals remain continuous.
 normal=normals(V,F);v2=[];n2=[];uv2=[];idx={}
 for tri in F:
  for i in tri:
   pass
 def emit_material(material):
  faces=F[M==material];idx={};pos=[];nn=[];uv=[];inds=[]
  for f in faces:
   seam=np.ptp(UV[f,0])>.5
   for i in f:
    u,w=UV[i];u=u+1 if seam and u<.5 else u;key=(int(i),float(u))
    if key not in idx:idx[key]=len(pos);pos.append(V[i]);nn.append(normal[i]);uv.append((u,w))
    inds.append(idx[key])
  return dict(attributes={'POSITION':add(np.asarray(pos,dtype='<f4'),'VEC3',5126,34962,True),'NORMAL':add(np.asarray(nn,dtype='<f4'),'VEC3',5126,34962),'TEXCOORD_0':add(np.asarray(uv,dtype='<f4'),'VEC2',5126,34962)},indices=add(np.asarray(inds,dtype='<u4'),'SCALAR',5125,34963),material=int(material),mode=4)
 prim=[emit_material(m)for m in np.unique(M)]
 return prim,dict(owner=owner,vertices=len(V),triangles=len(F),closed=True,materials=len(prim),bounds=[V.min(0).tolist(),V.max(0).tolist()])
def angle(t):return abs((t+math.pi)%(2*math.pi)-math.pi)
def logistic(x):return 1/(1+math.exp(-max(-40,min(40,x))))
def window(x,a,b,w):return logistic((x-a)/w)*logistic((b-x)/w)
# Sculpt: uninterrupted scimitar-like cranial silhouette and recessed tapered
# optical band across upper face. Cranial profile curves are co-authored.
def visor_bounds(t):
 a=angle(t);return (1.677+.015*(a/.95)**1.5,1.719+.007*(a/.95)**1.4)
def skull_deform(y,t,x,z,rx,rz):
 a=angle(t);lo,hi=visor_bounds(t);w=window(y,lo,hi,.003)*logistic((1.14-a)/.035)
 # subtle recess sunk into actual shell; recessed continuous cheek seam
 seam=math.exp(-((y-(1.639+.013*math.sin(a*1.6)))**2)/(.0032**2))*logistic((1.33-a)/.05)
 jaw=window(y,1.568,1.652,.012)*logistic((.75-a)/.06)
 r=math.hypot(x,z-.007);factor=1-(.011*w+.0035*seam)/max(r,.04)
 z=.007+(z-.007)*factor-.008*jaw
 # temple and rear cowl are actual shaped continuous geometry.
 x=x*factor*(1+.032*window(y,1.654,1.73,.012)*math.exp(-((a-1.48)/.35)**2))
 return x,z
def skull_mat(y,t):
 a=angle(t);lo,hi=visor_bounds(t)
 if a<1.14 and lo<y<hi:
  if 1.683<y<1.687 and .1<a<.84:return AMBER
  return LENS
 if a<1.16 and (abs(y-lo)<.006 or abs(y-hi)<.006):return ALLOY
 if 1.567<y<1.634 and a<1.08:return PALE
 if 1.633<y<1.648 and a<1.22:return ALLOY
 if a>2.2 and 1.62<y<1.73:return PETROL
 if a<.8 and y>1.744:return PALE
 if 1.55<y<1.57:return BLACK
 return PETROL
profile=[(1.549,.048,.055,.012),(1.562,.078,.079,.011),(1.592,.101,.116,.004),(1.623,.114,.137,.006),(1.665,.125,.149,.005),(1.703,.129,.145,.006),(1.746,.113,.127,.011),(1.778,.083,.092,.021),(1.797,.041,.048,.026),(1.804,.003,.005,.026)]
head,hm=closed_shape('head',profile,128,192,skull_deform,skull_mat)
# Low articulation neck gasket and separate two collars (body-side only),
# intentionally constrained to previous neck envelope in height.
def collar_deform(y,t,x,z,rx,rz):return x,z
def collar_mat(y,t):return ALLOY if 1.485<y<1.495 or 1.521<y<1.529 else BLACK
collar,cm=closed_shape('collar',[(1.461,.078,.066,.006),(1.475,.089,.075,.006),(1.492,.081,.064,.006),(1.505,.071,.056,.006),(1.522,.070,.057,.006),(1.536,.055,.049,.006)],38,128,collar_deform,collar_mat)
headnode=next(n for n in d['nodes'] if n['name']=='Head · authored shell');torsonode=next(n for n in d['nodes'] if n['name']=='Torso · authored shell')
d['meshes'][headnode['mesh']]['primitives']=head
# Preserve complete old torso mesh; attach collar to same rigid torso owner.
d['meshes'][torsonode['mesh']]['primitives']+=collar
assert d['nodes']==orig['nodes'] and d['animations']==orig['animations']
other=[i for i in range(len(orig['meshes'])) if i not in [headnode['mesh'],torsonode['mesh']]]
assert all(d['meshes'][i]==orig['meshes'][i] for i in other)
bb.extend(b'\0'*((-len(bb))%4));d['buffers'][0]['byteLength']=len(bb);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(bb))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(bb),b'BIN\0')+bb)
res={'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'output_sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'head':hm,'collar':cm,'unmodified_mesh_definitions':len(other),'node_transforms_exact':True,'original_animation_channels_exact':sum(len(a['channels'])for a in d['animations']),'maps_resolution':N,'art_accepted':False,'runtime_changed':False};out.with_suffix('.json').write_text(json.dumps(res,indent=2));print(res)
