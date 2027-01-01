"""V107 measured rigid shoulder caps + compliant pelvic front fitting. Independent source research."""
import bpy, numpy as np,math,json,hashlib
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
P=Path(__file__).parent
bpy.ops.wm.open_mainfile(filepath=str(P/'replay/scrap-v97/saqr-v102-native-motion.blend'))
o=bpy.data.objects['Saqr V100 original identity over licensed base'];V=np.array([v.co[:]for v in o.data.vertices]);F=[tuple(p.vertices)for p in o.data.polygons]
bvh=BVHTree.FromPolygons([Vector(v)for v in V],F)
bpy.ops.wm.open_mainfile(filepath=str(P/'v106-rescue-panels.blend'));s=bpy.context.scene;s.frame_set(0);bpy.context.view_layer.update()
arm=bpy.data.objects['V102 native body study rig'];skin=bpy.data.objects['Saqr V100 original identity over licensed base']
mats=[bpy.data.materials[n] for n in ['V106 deep petrol ceramic enamel','V106 warm ivory composite','V106 exposed rubbed nickel','V106 forged graphite','V106 rescue orange enamel','V106 cyan status diffuser']]
def tree(ob,dep):
 ev=ob.evaluated_get(dep);m=ev.to_mesh();q=[ev.matrix_world@v.co for v in m.vertices];fs=[tuple(p.vertices)for p in m.polygons];t=BVHTree.FromPolygons(q,fs);ev.to_mesh_clear();return t
def makecap(sg,sd):
 nr,na=32,51
 # actual lateral shoulder and only source surface hits above the upper-arm shell.
 # Shape tapered lower edge, broader middle and short top line to retain neck clearance.
 vs=[];fs=[];mi=[];samples=[]
 for i,t in enumerate(np.linspace(0,1,nr)):
  w=float(np.interp(t,[0,.2,.5,.8,1],[.047,.069,.078,.063,.036]));yc=-.023+.008*t
  for j,u in enumerate(np.linspace(-1,1,na)):
   y=yc+u*w;z=1.362+(.117*t)+.012*math.sin(math.pi*t)*(1-u*u)
   h,n,ix,d=bvh.ray_cast(Vector((sg*.65,y,z)),Vector((-sg,0,0)),.50)
   if h is None or h.x*sg<.177:raise RuntimeError(('shoulder missing support',sd,i,j,y,z))
   off=.0045+.011*math.sin(math.pi*t)**.7*(1-u*u)**.65
   vs.append((h.x+sg*off,y,z));samples.append(h.x*sg)
 # Smooth the source-following cap's x only; do not go below measured support.
 shape=np.array(vs).reshape(nr,na,3);x=shape[:,:,0]*sg;sup=np.array(samples).reshape(nr,na)
 for _ in range(4):x[1:-1,1:-1]=(4*x[1:-1,1:-1]+x[:-2,1:-1]+x[2:,1:-1]+x[1:-1,:-2]+x[1:-1,2:])/8
 shape[:,:,0]=sg*np.maximum(x,sup+.004)
 vs=shape.reshape(-1,3).tolist()
 for i in range(nr-1):
  t=(i+.5)/(nr-1)
  for j in range(na-1):
   u=-1+2*(j+.5)/(na-1);a=i*na+j;f=(a,a+1,a+1+na,a+na)
   if sg<0:f=f[::-1]
   fs.append(f)
   if abs(u)>.94 or t<.035 or t>.965:k=2
   elif abs(u)>.89 or t<.075 or t>.93:k=3
   elif sd=='R' and .14<t<.24 and -.35<u<.48:k=4
   elif sd=='L' and t>.55 and u>.12:k=1
   else:k=0
   mi.append(k)
 name='V107 forged shoulder cap '+sd;me=bpy.data.meshes.new(name);me.from_pydata(vs,[],fs);me.update();ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob)
 for m in mats:me.materials.append(m)
 for p,k in zip(me.polygons,mi):p.use_smooth=True;p.material_index=k
 w=ob.matrix_world.copy();ob.parent=arm;ob.parent_type='BONE';ob.parent_bone='upper_arm.'+sd;ob.matrix_world=w
 mod=ob.modifiers.new('3.5mm physical cap','SOLIDIFY');mod.thickness=.0035;mod.offset=-1;mod=ob.modifiers.new('Soft metal edges','BEVEL');mod.width=.0012;mod.segments=2
 return ob,{'actual_rays':len(vs),'misses':0,'vertices':len(vs),'faces':len(fs),'minimum_axial_offset_mm':float(np.min(np.array(vs)[:,0]*sg-sup.ravel())*1000)}
caps={};stats={}
for sg,sd in [(-1,'L'),(1,'R')]:
 ob,x=makecap(sg,sd);caps[sd]=ob;stats[sd]=x
# Actual measured pose-dependent deficit for rigid pelvic front; local corrections
# applied to geometry once, not animated scaling, preserving exact bone attachment.
pel=bpy.data.objects['V106 pelvic shell front'];coords=np.array([v.co[:]for v in pel.data.vertices]);max_def=np.zeros(len(coords));before={};support=0
for f in (0,12,24,36,48):
 s.frame_set(f);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get();sb=tree(skin,dep);before[f]=len(tree(pel,dep).overlap(sb))
 w=pel.matrix_world;d=(w.to_3x3()@Vector((0,1,0))).normalized()
 for i,v in enumerate(coords):
  p=w@Vector(v);h,n,ix,dist=sb.ray_cast(p+d*.055,-d,.10)
  if h is None:continue
  support+=1;delta=(h-p).dot(d)+.0052
  if delta>0:max_def[i]=max(max_def[i],delta)
# Correction bound: reject if large support deficit; smooth only actual local deficits.
if max_def.max()>.045:raise RuntimeError(('pelvic excessive deficit',max_def.max()))
g=max_def.reshape(36,57).copy()
for _ in range(5):
 t=g.copy();t[1:-1,1:-1]=(4*g[1:-1,1:-1]+g[:-2,1:-1]+g[2:,1:-1]+g[1:-1,:-2]+g[1:-1,2:])/8;g=np.maximum(g,t)
for i,v in enumerate(pel.data.vertices):v.co.y+=float(g.flat[i])
pel.data.update();after={};rows=[];src={}
# Check genuine motion pose edge invariance and selected cap against skin and adjacent shells.
sel=list(caps.values())+[pel]
for ob in sel:
 v=np.array([x.co[:]for x in ob.data.vertices]);e=np.array([x.vertices[:]for x in ob.data.edges]);src[ob.name]=(v,e,np.linalg.norm(v[e[:,1]]-v[e[:,0]],axis=1))
for f in range(0,49,3):
 s.frame_set(f);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get();delta=0;candidate={}
 for ob in sel:
  v,e,d=src[ob.name];w=np.asarray(ob.matrix_world);q=v@w[:3,:3].T+w[:3,3];D=np.linalg.norm(q[e[:,1]]-q[e[:,0]],axis=1);delta=max(delta,float(np.abs(D-d).max()))
 if f%12==0:
  sb=tree(skin,dep);after[f]=len(tree(pel,dep).overlap(sb))
  cb=tree(bpy.data.objects['V106 anterior sculpted thorax'],dep);rb=tree(bpy.data.objects['V106 posterior service thorax'],dep)
  for side,ob in caps.items():
   ct=tree(ob,dep);ub=tree(bpy.data.objects['V105 upper_arm.'+side],dep)
   candidate[side]={'cap_lining':len(ct.overlap(sb)),'cap_front_thorax':len(ct.overlap(cb)),'cap_rear_thorax':len(ct.overlap(rb)),'cap_upper_arm':len(ct.overlap(ub))}
 rows.append({'frame':f,'max_base_rigid_edge_change_m':delta,'selected_overlap_triangle_candidates':candidate})
s.frame_set(0);bpy.context.view_layer.update();bpy.ops.wm.save_as_mainfile(filepath=str(P/'v107-shoulders-pelvis.blend'))
report={'source_sha256':hashlib.sha256((P/'v106-rescue-panels.blend').read_bytes()).hexdigest(),'caps':stats,'pelvic_actual_pose_ray_hits':support,'pelvic_changed_vertices':int((g.ravel()>0).sum()),'pelvic_max_offset_mm':float(g.max()*1000),'pelvic_candidates_before':before,'pelvic_candidates_after':after,'motion_samples':rows,'max_base_rigid_edge_change_m':max(r['max_base_rigid_edge_change_m'] for r in rows),'art_accepted':False,'gameplay_changed':False}
(P/'v107-metrics.json').write_text(json.dumps(report,indent=2));print('V107',stats,'pelvic',before,after)
