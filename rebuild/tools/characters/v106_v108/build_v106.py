"""Isolated V106 continuous forged body panels anchored to the preserved V102 native surface and V105 rig.
No game or mobile release, no weapon design. CC0 source is the exact prior licensed robot.
"""
import bpy,bmesh,numpy as np,math,json,hashlib
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
P=Path(__file__).resolve().parent
src_path=P/'replay/scrap-v97/saqr-v102-native-motion.blend'
old_path=P/'replay/scrap-v103/v105-native-fitted-shell.blend'
bpy.ops.wm.open_mainfile(filepath=str(src_path))
src=bpy.data.objects['Saqr V100 original identity over licensed base']
V=np.array([v.co[:] for v in src.data.vertices]); F=[tuple(p.vertices) for p in src.data.polygons]
bvh=BVHTree.FromPolygons([Vector(v) for v in V],F)
bpy.ops.wm.open_mainfile(filepath=str(old_path));s=bpy.context.scene;s.frame_set(0);bpy.context.view_layer.update()
arm=bpy.data.objects['V102 native body study rig']
new=[];stats={};hidden=[]
def mat(name,color,metal,rough,coating=0,emit=0):
 m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;p=n.get('Principled BSDF')
 p.inputs['Base Color'].default_value=(*color,1);p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
 if 'Coat Weight' in p.inputs:p.inputs['Coat Weight'].default_value=coating;p.inputs['Coat Roughness'].default_value=.29
 if emit:p.inputs['Emission Color'].default_value=(*color,1);p.inputs['Emission Strength'].default_value=emit
 # Two different noise scales: broad age variation, shallow microtextured alloy, no faux uniform gloss.
 tex=n.new('ShaderNodeTexNoise');tex.inputs['Scale'].default_value=8;tex.inputs['Detail'].default_value=3
 r=n.new('ShaderNodeValToRGB');r.color_ramp.elements[0].position=.15;r.color_ramp.elements[0].color=(*(v*.68 for v in color),1);r.color_ramp.elements[1].position=.85;r.color_ramp.elements[1].color=(*(min(v*1.14,1) for v in color),1);l.new(tex.outputs['Fac'],r.inputs[0]);l.new(r.outputs[0],p.inputs['Base Color'])
 micro=n.new('ShaderNodeTexNoise');micro.inputs['Scale'].default_value=145;micro.inputs['Detail'].default_value=2;bn=n.new('ShaderNodeBump');bn.inputs['Strength'].default_value=.15;bn.inputs['Distance'].default_value=.0007;l.new(micro.outputs['Fac'],bn.inputs['Height']);l.new(bn.outputs[0],p.inputs['Normal'])
 return m
teal=mat('V106 deep petrol ceramic enamel',(.024,.112,.126),.55,.39,.32)
ceramic=mat('V106 warm ivory composite',(.39,.41,.34),.17,.52,.08)
nickel=mat('V106 exposed rubbed nickel',(.24,.27,.255),.93,.32)
graphite=mat('V106 forged graphite',(.038,.053,.059),.79,.43)
amber=mat('V106 rescue orange enamel',(.56,.14,.028),.30,.43,.3)
cyan=mat('V106 cyan status diffuser',(.018,.25,.31),.31,.30,.18,.35)
mats=[teal,ceramic,nickel,graphite,amber,cyan]
def attach(o,bone):
 world=o.matrix_world.copy();o.parent=arm;o.parent_type='BONE';o.parent_bone=bone;o.matrix_world=world
def hide(name):
 o=bpy.data.objects.get(name)
 if o:o.hide_render=True;o.hide_viewport=True;hidden.append(name)
def create(name,owner,verts,faces,midx,thick=.0032,bevel=.0013):
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
 o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o)
 for m in mats:me.materials.append(m)
 for p,k in zip(me.polygons,midx):p.use_smooth=True;p.material_index=k
 attach(o,owner)
 md=o.modifiers.new('Actual shell wall','SOLIDIFY');md.thickness=thick;md.offset=-1
 md=o.modifiers.new('Machined softened edge','BEVEL');md.width=bevel;md.segments=2
 new.append(o);return o
# Profile offsets of chest and pelvis are evaluated on the actual original native surface,
# with side-specific BVHs for thighs. Avoid side torso/arm ambiguity by limiting x to
# measured medial torso lane and accepting only actual directional hits.
def directional_patch(name,owner,z0,z1,center,widths,side,kind,bulge=.012,bv=None,nr=36,na=57):
 tree=bv or bvh;hitgrid=np.zeros((nr,na));X=np.zeros((nr,na));Z=np.zeros((nr,na));count=0
 for i,t in enumerate(np.linspace(0,1,nr)):
  w=float(np.interp(t,np.linspace(0,1,len(widths)),widths));cx=float(center(t))
  for j,u in enumerate(np.linspace(-1,1,na)):
   # shoulder-line notch and lower edge taper in world space, soft curved plate
   z=z0+(z1-z0)*t
   if kind=='chest':z+=.014*(abs(u)**1.5)*math.sin(math.pi*t)-.012*(1-u*u)*t*t
   if kind=='pelvis':z+=.021*abs(u)*(1-t)
   if kind=='thigh':z+=.018*(1-abs(u))*(1-t)
   x=cx+u*w;X[i,j]=x;Z[i,j]=z
   h,n,ix,d=tree.ray_cast(Vector((x,side*.9,z)),Vector((0,-side,0)),1.1)
   if h is None or h.y*side<-.025:raise RuntimeError((name,'missing native surface',i,j,x,z))
   hitgrid[i,j]=h.y*side;count+=1
 # Remove source triangulation chatter but keep conservative shell above all measured rays.
 y=hitgrid.copy()
 for _ in range(5):
  y[1:-1,1:-1]=(4*y[1:-1,1:-1]+y[:-2,1:-1]+y[2:,1:-1]+y[1:-1,:-2]+y[1:-1,2:])/8
 y=np.maximum(y,hitgrid-.0015);verts=[];faces=[];mi=[]
 for i,t in enumerate(np.linspace(0,1,nr)):
  for j,u in enumerate(np.linspace(-1,1,na)):
   # broad forged anatomical shape rather than a single balloon. Recessed centerline and raised facets.
   silhouette=math.sin(math.pi*t)**.8*max(0,1-u*u)**.7
   ridge=bulge*silhouette
   if kind=='chest':ridge+=.007*math.sin(math.pi*t)*math.exp(-((abs(u)-.46)/.23)**2)-.003*math.sin(math.pi*t)*math.exp(-(u/.14)**2)
   edge=.0045
   verts.append((X[i,j],side*(y[i,j]+edge+ridge),Z[i,j]))
 for i in range(nr-1):
  t=(i+.5)/(nr-1)
  for j in range(na-1):
   u=-1+2*(j+.5)/(na-1);a=i*na+j;f=(a,a+1,a+1+na,a+na)
   # y-positive front requires negative face winding in x-z plane.
   if side>0:f=f[::-1]
   faces.append(f)
   if t<.032 or t>.968 or abs(u)>.955:k=2
   elif t<.071 or t>.93 or abs(u)>.90:k=3
   elif kind=='chest' and side>0 and u<-.22 and t>.56:k=1
   elif kind=='thigh' and side>0 and abs(u)<.28:k=1
   elif kind=='pelvis' and abs(u)<.24:k=3
   elif kind=='waist':k=3
   else:k=0
   mi.append(k)
 o=create(name,owner,verts,faces,mi)
 stats[name]={'actual_ray_supports':count,'misses':0,'verts':len(verts),'faces':len(faces),'min_axial_offset_mm':float(np.min(np.array(verts)[:,1]*side-hitgrid.ravel())*1000),'max_axial_offset_mm':float(np.max(np.array(verts)[:,1]*side-hitgrid.ravel())*1000)}
 return o
def cb(t):return 0.0
chest_front=directional_patch('V106 anterior sculpted thorax','chest',1.220,1.438,cb,[.128,.161,.180,.184,.165,.125],1,'chest',.013)
chest_back=directional_patch('V106 posterior service thorax','chest',1.225,1.448,cb,[.13,.158,.176,.188,.17,.115],-1,'chest',.010)
# Three independent compressed bands leave spine motion clearance; one bone per shell.
for tag,a,b,w in [('lower',1.060,1.105,.124),('middle',1.112,1.152,.130),('upper',1.160,1.202,.135)]:
 for side,face in [(1,'front'),(-1,'rear')]:
  directional_patch('V106 waist '+tag+' '+face,'spine',a,b,cb,[w*.95,w,w*.95],side,'waist',.005,nr=16,na=49)
for side,face in [(1,'front'),(-1,'rear')]:
 directional_patch('V106 pelvic shell '+face,'pelvis',.876,1.035,cb,[.105,.151,.175,.175,.145],side,'pelvis',.008)
for sg,sd in [(-1,'L'),(1,'R')]:
 # Use actual selected same-side thigh surface (never other leg). Source UV seam
 # duplicate vertices remain, no nearest-owner guesses for this fit.
 ids=[]
 for f in F:
  a=V[list(f)];c=a.mean(0)
  if c[0]*sg>.025 and c[0]*sg<.27 and .44<c[2]<.86 and max(abs(a[:,0]))<.30:ids.append(f)
 tb=BVHTree.FromPolygons([Vector(v) for v in V],ids)
 def center(t):return sg*float(np.interp(t,[0,.5,1],[.145,.141,.138]))
 for side,face in [(1,'front'),(-1,'back')]:
  directional_patch('V106 thigh '+sd+' '+face,'thigh.'+sd,.527,.810,center,[.044,.055,.059,.060,.055,.044],side,'thigh',.009,tb,32,45)
# Replace only targeted old shell groups; other source and V105 limb armor preserved.
for n in ['chest','spine','pelvis','thigh.L','thigh.R']:hide('V104 rigid '+n)
hide('chest telemetry');hide('left shoulder telemetry')
# Refine chest status panel with real surface projection on the new front shield.
bpy.context.view_layer.update()
vb=BVHTree.FromPolygons([v.co.copy() for v in chest_front.data.vertices],[tuple(p.vertices) for p in chest_front.data.polygons])
def badge(name,profile,matindex,lift=.002):
 cx=sum(x for x,z in profile)/len(profile);cz=sum(z for x,z in profile)/len(profile);verts=[];faces=[];N=len(profile)
 for factor in (.02,.7,1.0):
  for x,z in profile:
   xx=cx+(x-cx)*factor;zz=cz+(z-cz)*factor
   h,n,i,d=vb.ray_cast(Vector((xx,.9,zz)),Vector((0,-1,0)),1)
   if h is None:raise RuntimeError((name,xx,zz))
   verts.append((h.x,h.y+lift,h.z))
 faces.append(tuple(range(N-1,-1,-1)))
 for i in range(2):
  for j in range(N):
   a=i*N+j;b=i*N+(j+1)%N;faces.append((a,a+N,b+N,b))
 ob=create(name,'chest',verts,faces,[matindex]*len(faces),.002,.0006);stats[name]={'actual_ray_supports':len(verts),'misses':0,'verts':len(verts),'faces':len(faces)}
 return ob
badge('V106 shield status housing',[(-.025,1.376),(.025,1.376),(.031,1.344),(.017,1.319),(0,1.312),(-.017,1.319),(-.031,1.344)],3,.002)
badge('V106 amber rescue status inlay',[(-.017,1.368),(.017,1.368),(.020,1.346),(.012,1.331),(0,1.324),(-.012,1.331),(-.020,1.346)],4,.0041)
badge('V106 cyan status bar',[(-.009,1.355),(.009,1.355),(.009,1.341),(-.009,1.341)],5,.0061)
# Mechanical edge invariance and actual selected new shell–underlining triangle candidates.
# Candidate triangles are not a signed penetration claim.
skin=bpy.data.objects['Saqr V100 original identity over licensed base']
rest={}
for ob in new:
 v=np.array([x.co[:] for x in ob.data.vertices]);e=np.array([x.vertices[:] for x in ob.data.edges]);rest[ob.name]=(v,e,np.linalg.norm(v[e[:,1]]-v[e[:,0]],axis=1))
def evalb(obj,dep):
 ev=obj.evaluated_get(dep);me=ev.to_mesh();bm=[ev.matrix_world@v.co for v in me.vertices];fs=[tuple(p.vertices) for p in me.polygons]; tree=BVHTree.FromPolygons(bm,fs);ev.to_mesh_clear();return tree
rows=[]
for f in range(0,49,3):
 s.frame_set(f);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get();worst=0;over={}
 sb=evalb(skin,dep)
 for ob in new:
  v,e,d=rest[ob.name];w=np.asarray(ob.matrix_world);q=v@w[:3,:3].T+w[:3,3];length=np.linalg.norm(q[e[:,1]]-q[e[:,0]],axis=1);worst=max(worst,float(np.max(abs(length-d))))
  if f%12==0 and 'status' not in ob.name:over[ob.name]=len(evalb(ob,dep).overlap(sb))
 rows.append({'frame':f,'max_rigid_base_edge_change_m':worst,'selected_candidate_triangle_pairs_vs_lining':over})
s.frame_set(0);bpy.context.view_layer.update();bpy.ops.wm.save_as_mainfile(filepath=str(P/'v106-rescue-panels.blend'))
report={'replayed_source_sha256':hashlib.sha256(src_path.read_bytes()).hexdigest(),'replayed_v105_sha256':hashlib.sha256(old_path.read_bytes()).hexdigest(),'native_source_vertices':len(V),'native_source_faces':len(F),'rig_bones':len(arm.data.bones),'parts':stats,'old_hidden_not_deleted':hidden,'motion_samples':rows,'total_actual_ray_supports':sum(x['actual_ray_supports'] for x in stats.values()),'max_rigid_base_edge_change_m':max(r['max_rigid_base_edge_change_m'] for r in rows),'gameplay_changed':False,'art_accepted':False}
(P/'v106-metrics.json').write_text(json.dumps(report,indent=2))
print('V106',report['total_actual_ray_supports'],report['max_rigid_base_edge_change_m'])
