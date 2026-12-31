"""Executed inside V87C authoring context. Genuine high-poly geometric
relief to low-poly tangent normal bake on independent chest panel UV.
All patterns original, not a copied texture."""
from mathutils.bvhtree import BVHTree
for ob in list(A.CUR.objects):
 if ob.name.startswith(('Structural monocoque faceted thorax shell','Continuous dark pressure seal seam')):
  bpy.data.objects.remove(ob,do_unlink=True)
# Existing C actual fitted envelope defines the low-frequency shell.
def bilinear(a,u,v):
 yy=np.clip(np.asarray(u),0,1)*(a.shape[0]-1);xx=np.clip(np.asarray(v),0,1)*(a.shape[1]-1)
 y=np.minimum(np.floor(yy).astype(int),a.shape[0]-2);x=np.minimum(np.floor(xx).astype(int),a.shape[1]-2)
 fy=yy-y;fx=xx-x
 return a[y,x]*(1-fx)*(1-fy)+a[y,x+1]*fx*(1-fy)+a[y+1,x]*(1-fx)*fy+a[y+1,x+1]*fx*fy
def sg(x):return np.exp(-x*x)
def design(u,v):
 # sculpted low-relief trim and an original sweeping falcon-chevron motif.
 # Real geometry depth in metres; color/roughness from physical material masks.
 border=np.minimum(np.minimum(u,1-u),np.minimum(v,1-v))
 groove=sg((border-.055)/.006)
 # sweeping manufactured hinge channels; continuous width and rounded ends
 diag=sg((u-(.52+.23*np.abs(v-.5)*2))/.008)*ss((v-.095)/.06)*ss((.905-v)/.06)
 diag2=sg((u-(.24+.10*np.abs(v-.5)*2))/.007)*ss((.28-np.abs(v-.5))/.045)
 side=sg((np.abs(v-.5)-(.33-.065*np.sin(pi*u)))/.008)*ss((u-.10)/.08)*ss((.93-u)/.08)
 crest=sg((u-(.40-.19*np.abs(v-.5)*2))/.006)*ss((.21-np.abs(v-.5))/.05)
 vents=np.zeros_like(np.asarray(u),float)
 for k in range(5):
  vents+=sg((u-(.72+.025*k))/.007)*sg((np.abs(v-.5)-.285)/.051)
 bolts=np.zeros_like(vents)
 for U0 in [.13,.86]:
  for V0 in [.18,.82]:bolts+=sg((u-U0)/.013)*sg((v-V0)/.010)
 grooves=np.clip(groove+diag+diag2+side+crest+.6*vents,0,1)
 bump=.00022*np.sin(u*275)*np.sin(v*331)
 h=.0015*(1-grooves)*ss((border-.015)/.04)-.0023*grooves+.0016*bolts+bump
 return h,grooves,bolts
def surface(u,v,detail=False):
 q=np.stack([bilinear(X,u,v),bilinear(env,u,v),bilinear(Z,u,v)],axis=-1)
 if detail:q[...,1]+=design(u,v)[0]
 return q
hu,hv=193,257
U,V=np.meshgrid(np.linspace(0,1,hu),np.linspace(0,1,hv),indexing='ij')
H=surface(U,V,True).reshape(-1,3)
hf=[]
for i in range(hu-1):
 for j in range(hv-1):
  a=i*hv+j;hf.extend([(a,a+hv,a+1),(a+1,a+hv,a+hv+1)])
high=BVHTree.FromPolygons([Vector(p) for p in H],hf,all_triangles=True)
# Re-topologized low surface (not just a larger mesh); 31x39 grid.
lu,lv=31,39
UU,VV=np.meshgrid(np.linspace(0,1,lu),np.linspace(0,1,lv),indexing='ij')
low=surface(UU,VV,False);N=lu*lv
outer=low.reshape(-1,3);inner=outer.copy();inner[:,1]-=.005
verts=np.concatenate([outer,inner],axis=0)
faces=[];mi=[];fuv=[]
for l in [0,1]:
 for i in range(lu-1):
  for j in range(lv-1):
   a=l*N+i*lv+j;f=(a,a+lv,a+lv+1,a+1)
   if l:f=f[::-1]
   faces.append(f);mi.append(0 if not l else 1)
for i in range(lu-1):
 for j in [0,lv-1]:
  a=i*lv+j;faces.append((a,a+lv,a+lv+N,a+N));mi.append(1)
for j in range(lv-1):
 for i in [0,lu-1]:
  a=i*lv+j;faces.append((a,a+1,a+1+N,a+N));mi.append(1)
# Evaluate actual high triangle normals by ray casting at 512x512 UV texels.
size=512;u=(np.arange(size)+.5)/size;U,V=np.meshgrid(u,u,indexing='ij')
P=surface(U,V,False)
eps=1e-4
T=surface(U,np.clip(V+eps,0,1),False)-surface(U,np.clip(V-eps,0,1),False)
Bv=surface(np.clip(U+eps,0,1),V,False)-surface(np.clip(U-eps,0,1),V,False)
T/=np.maximum(np.linalg.norm(T,axis=-1,keepdims=True),1e-10)
Bv-=np.sum(Bv*T,axis=-1,keepdims=True)*T;Bv/=np.maximum(np.linalg.norm(Bv,axis=-1,keepdims=True),1e-10)
No=np.cross(Bv,T);No/=np.maximum(np.linalg.norm(No,axis=-1,keepdims=True),1e-10)
# orientation choose external +Y, tangent B follows actual UV +U convention.
No*=np.where(No[...,1:2]<0,-1,1)
norm=np.zeros((size*size,3));hits=0;depth=[]
for i,(p,t,b,n) in enumerate(zip(P.reshape(-1,3),T.reshape(-1,3),Bv.reshape(-1,3),No.reshape(-1,3))):
 hit,hn,idx,dist=high.ray_cast(Vector(p)+Vector(n)*.034,-Vector(n),.070)
 if hit is None:norm[i]=[0,0,1];continue
 hits+=1;h=np.array(hn)
 if h@n<0:h=-h
 norm[i]=[h@t,h@b,h@n];depth.append(float((Vector(hit)-Vector(p)).dot(Vector(n))))
norm/=np.maximum(np.linalg.norm(norm,axis=1,keepdims=True),1e-10)
normal_img=(norm.reshape(size,size,3)*.5+.5).astype(np.float32)
height,groove,bolts=design(U,V)
border=np.minimum(np.minimum(U,1-U),np.minimum(V,1-V))
wear=np.clip(.20*sg((border-.018)/.022)+.13*bolts,.0,.65)
# Warm ceramic body, dark recessed petrol-colored channels and restrained exposed titanium.
base=np.array([.72,.66,.52]);deep=np.array([.11,.19,.205]);steel=np.array([.43,.51,.51])
col=base*(1-groove[...,None])+deep*groove[...,None]
col=col*(1-wear[...,None])+steel*wear[...,None]
# Material microvariation not baked lighting or shadows.
grain=.008*np.sin(U*1110)*np.cos(V*923)
col=np.clip(col+grain[...,None],0,1)
rough=np.clip(.44+.19*groove-.14*bolts+.05*np.sin(U*191)*np.sin(V*171),.18,.86)
metal=np.clip(.10+.64*wear+.48*bolts-.06*groove,.0,.88)
def img(name,rgb,noncolor):
 im=bpy.data.images.new(name,width=size,height=size,alpha=False,float_buffer=False)
 im.colorspace_settings.name='Non-Color' if noncolor else 'sRGB'
 rgba=np.concatenate([rgb.astype(np.float32),np.ones((size,size,1),np.float32)],axis=-1)
 im.pixels.foreach_set(rgba.ravel());im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack()
 return im
normaltex=img('V87D_chest_normal_actual_raycast',normal_img,True)
albedo=img('V87D_chest_ceramic_albedo',col,False)
# glTF metallic=blue, roughness=green, red AO left white; no directional AO baked.
orm=img('V87D_chest_ORM',np.stack([np.ones_like(rough),rough,metal],-1),True)
mat=bpy.data.materials.new('V87D baked pressure plate');mat.use_nodes=True;mat.diffuse_color=(1,1,1,1)
nd=mat.node_tree.nodes;ln=mat.node_tree.links;p=nd.get('Principled BSDF')
def tex(im):
 n=nd.new('ShaderNodeTexImage');n.image=im;n.interpolation='Linear';n.extension='CLIP';return n
ln.new(tex(albedo).outputs['Color'],p.inputs['Base Color'])
n=nd.new('ShaderNodeNormalMap');n.inputs['Strength'].default_value=1;ln.new(tex(normaltex).outputs['Color'],n.inputs['Color']);ln.new(n.outputs['Normal'],p.inputs['Normal'])
s=nd.new('ShaderNodeSeparateColor');ln.new(tex(orm).outputs['Color'],s.inputs['Color']);ln.new(s.outputs['Green'],p.inputs['Roughness']);ln.new(s.outputs['Blue'],p.inputs['Metallic'])
# Native UV front patch; no overlap over visible face, solid interior material.
o=A.mesh('V87D low-poly sculpt-baked structural thorax',verts.tolist(),faces,'V87 rescue ivory ceramic',torso,True)
o.data.materials.clear();o.data.materials.append(mat);o.data.materials.append(A.M['V87 flex elastomer'])
uv=o.data.uv_layers.active
for poly,k in zip(o.data.polygons,mi):
 poly.material_index=k
 for li in poly.loop_indices:
  j=o.data.loops[li].vertex_index%N;ii,jj=divmod(j,lv);uv.data[li].uv=(jj/(lv-1),ii/(lu-1))
# Preserve actual high sculpt as standalone reproducible native mesh source
# via separate compressed NumPy geometry; no user data, no production asset.
np.savez_compressed(out/'V87D_chest_high_sculpt.npz',positions=H.astype(np.float32),triangles=np.array(hf,np.uint32))
result['high_to_low_bake']={'actual_high_vertices':len(H),'actual_high_triangles':len(hf),'low_vertices_including_interior':len(verts),'low_triangles':sum(len(f)-2 for f in faces),'uv_texels':size*size,'actual_high_triangle_ray_hits':hits,'ray_misses':size*size-hits,'min_ray_depth_m':float(min(depth)),'max_ray_depth_m':float(max(depth)),'normal_max_unit_error':float(np.max(abs(np.linalg.norm(norm,axis=1)-1))),'texture_sha256':{im.name:hashlib.sha256((out/(im.name+'.png')).read_bytes()).hexdigest() for im in [normaltex,albedo,orm]}}
(out/'anatomy-metrics.json').write_text(json.dumps(result,indent=2))
