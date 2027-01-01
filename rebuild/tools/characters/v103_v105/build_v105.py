"""V105 anatomically fitted, smooth continuous rigid shells, isolated Blender experiment."""
import bpy,bmesh,numpy as np,math,json,hashlib
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
P=Path(__file__).resolve().parent
# Read exact V102 native rest source geometry to construct physical shell support.
bpy.ops.wm.open_mainfile(filepath=str(P.parent/'scrap-v97/saqr-v102-native-motion.blend'))
src=bpy.data.objects['Saqr V100 original identity over licensed base'];V=np.array([v.co[:]for v in src.data.vertices]);F=[tuple(p.vertices)for p in src.data.polygons];bv=BVHTree.FromPolygons([Vector(v)for v in V],F)
bpy.ops.wm.open_mainfile(filepath=str(P/'v104-native-rigid.blend'))
s=bpy.context.scene;s.frame_set(0);bpy.context.view_layer.update();arm=bpy.data.objects['V102 native body study rig']
def material(name,c,metal,rough):
 m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;b=n.get('Principled BSDF');b.inputs['Base Color'].default_value=(*c,1);b.inputs['Metallic'].default_value=metal;b.inputs['Roughness'].default_value=rough
 noise=n.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=105;noise.inputs['Detail'].default_value=3.0;br=n.new('ShaderNodeBump');br.inputs['Strength'].default_value=.18;br.inputs['Distance'].default_value=.00085;l.new(noise.outputs['Fac'],br.inputs['Height']);l.new(br.outputs['Normal'],b.inputs['Normal']);return m
teal=material('Saqr original petrol enamel',(.028,.135,.155),.65,.34);pale=material('Saqr weathered ceramic',(.43,.47,.42),.28,.46);amber=material('Saqr amber rescue pigment',(.54,.15,.025),.45,.36);dark=material('Saqr dark cobalt alloy rims',(.045,.062,.07),.87,.39);light=material('Saqr warm exposed brushed nickel',(.22,.25,.24),.93,.29)
stats={};new=[]
# Selected true limb silhouette lane. Exclude torso via measured native x gaps.
def lane(z,side,region):
 q=V[(abs(V[:,2]-z)<.024)&((V[:,0]*side)>0)]
 if region in ('forearm','upper_arm'):
  threshold=np.interp(z,[.86,.95,1.05,1.15,1.25,1.35],[.30,.29,.25,.205,.218,.219]);q=q[q[:,0]*side>threshold]
 return q
def shell(owner,z0,z1,side,region):
 # support centers from native section bounds; use dense sampling, then smooth center field
 nr,na=32,80;zs=np.linspace(z0,z1,nr);cent=[]
 for z in zs:
  q=lane(z,side,region)
  if len(q)<5:raise RuntimeError((owner,z,len(q)))
  cent.append((q[:,:2].min(0)+q[:,:2].max(0))*.5)
 cent=np.array(cent);raw=cent.copy()
 for _ in range(5):cent[1:-1]=(cent[:-2]+cent[1:-1]*2+cent[2:])/4
 radii=np.zeros((nr,na));h=0;missing=0
 # The source silhouette is physically ray-sampled in each radial plane.
 for i,z in enumerate(zs):
  c=Vector((cent[i,0],cent[i,1],z))
  section=lane(z,side,region);limit=min(.17,float(max(np.linalg.norm(section[:,:2]-cent[i],axis=1)))+.025)
  for j in range(na):
   th=2*math.pi*j/na;d=Vector((math.cos(th),math.sin(th),0));start=c+d*limit
   hit,n,idx,dist=bv.ray_cast(start,-d,limit)
   if hit is not None and .001<dist<limit and (hit-c).dot(d)>0:
    # discard rays hitting adjacent structures well beyond this limb's section
    q=lane(z,side,region);rr=(hit-c).dot(d)
    ext=max(np.linalg.norm(q[:,:2]-cent[i],axis=1))
    if rr<ext+.012:radii[i,j]=rr;h+=1;continue
   missing+=1
 # Interpolate only missing samples from same section; never pretend they were hits.
 for i,r in enumerate(radii):
  good=np.flatnonzero(r>0)
  if len(good)<na*.6:raise RuntimeError((owner,i,len(good)))
  bad=np.flatnonzero(r<=0)
  r[bad]=np.interp(bad,good,r[good],period=na)
 # smooth actual cross-section field but keep it conservative, to conceal old underlying cuts.
 original=radii.copy()
 for _ in range(5):
  radii=(np.roll(radii,1,1)+2*radii+np.roll(radii,-1,1))/4
  radii[1:-1]=(radii[:-2]+2*radii[1:-1]+radii[2:])/4
 radii=np.maximum(radii,original-.001)
 vs=[];faces=[];mi=[]
 for i,z in enumerate(zs):
  t=i/(nr-1)
  for j in range(na):
   th=2*math.pi*j/na;front=max(0,math.sin(th))
   # Broad asymmetric sculpted ridge with shaped panel, not glued thin trim.
   rise=.004+.005*math.sin(math.pi*t)**.8+.004*(front**4)*math.sin(math.pi*t)
   r=radii[i,j]+rise
   vs.append((cent[i,0]+r*math.cos(th),cent[i,1]+r*math.sin(th),z))
 for i in range(nr-1):
  t=(i+.5)/(nr-1)
  for j in range(na):
   a=i*na+j;b=i*na+(j+1)%na;faces.append((a,b,b+na,a+na))
   th=2*math.pi*(j+.5)/na;front=math.sin(th)
   if t<.08 or t>.92:k=3
   elif .08<t<.12 or .88<t<.92:k=4
   elif owner=='forearm.R' and front>.23:k=2
   elif owner=='forearm.L' and front>.78:k=1
   elif region in ('shin','thigh') and front>.70:k=1
   elif region=='upper_arm' and ((side<0 and front>.26)or (side>0 and front>.80)):k=1
   else:k=0
   mi.append(k)
 me=bpy.data.meshes.new('V105 native-fitted '+owner);me.from_pydata(vs,[],faces);me.update();p=bpy.data.objects.new('V105 ' + owner,me);bpy.context.collection.objects.link(p)
 for m in [teal,pale,amber,dark,light]:me.materials.append(m)
 for poly,k in zip(me.polygons,mi):poly.use_smooth=True;poly.material_index=k
 # Preserve world pose at exact rest; armor is mechanically attached by bone.
 world=p.matrix_world.copy();p.parent=arm;p.parent_type='BONE';p.parent_bone=owner;p.matrix_world=world
 md=p.modifiers.new('Real 3mm shell walls','SOLIDIFY');md.thickness=.003;md.offset=-1
 md=p.modifiers.new('Machined rim radius','BEVEL');md.width=.001;md.segments=2
 old=bpy.data.objects.get('V104 rigid '+owner)
 if old:old.hide_render=True;old.hide_viewport=True
 stats[owner]={'actual_rays':h,'interpolated_samples':missing,'verts':len(vs),'faces':len(faces),'support_z':[z0,z1],'center_smoothing_max_m':float(np.linalg.norm(cent-raw,axis=1).max())};new.append(p)
for side,sd in [(-1,'L'),(1,'R')]:
 for region,a,b in [('forearm',.906,1.105),('upper_arm',1.177,1.365),('shin',.161,.405)]:
  shell(region+'.'+sd,a,b,side,region)
# Actual hard shell rigid edge invariance across 17 source action samples.
rest={}
for p in new:
 v=np.array([x.co[:]for x in p.data.vertices]);e=np.array([x.vertices[:]for x in p.data.edges]);rest[p.name]=(v,e,np.linalg.norm(v[e[:,1]]-v[e[:,0]],axis=1))
rows=[]
for f in range(0,49,3):
 s.frame_set(f);bpy.context.view_layer.update();maxd=0
 for p in new:
  v,e,d=rest[p.name];w=np.asarray(p.matrix_world);q=v@w[:3,:3].T+w[:3,3];D=np.linalg.norm(q[e[:,1]]-q[e[:,0]],axis=1);maxd=max(maxd,float(np.max(abs(D-d))))
 rows.append({'frame':f,'rigid_edge_max_delta_m':maxd})
for f in [0,12,24,36]:
 s.frame_set(f);s.render.filepath=str(P/f'v105-pose-{f}.png');bpy.ops.render.render(write_still=True)
s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(P/'v105-native-fitted-shell.blend'))
(P/'v105-metrics.json').write_text(json.dumps({'source_v104_sha256':hashlib.sha256((P/'v104-native-rigid.blend').read_bytes()).hexdigest(),'parts':stats,'pose_samples':rows,'max_edge_delta_m':max(r['rigid_edge_max_delta_m']for r in rows),'art_accepted':False,'runtime_changed':False},indent=2))
