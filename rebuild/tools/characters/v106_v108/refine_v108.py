"""Alternate V108: local pelvis shape trim and true fitted clavicle shell. V107 motion regression rejected."""
import bpy,numpy as np,math,json,hashlib
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
P=Path(__file__).parent
bpy.ops.wm.open_mainfile(filepath=str(P/'replay/scrap-v97/saqr-v102-native-motion.blend'))
src=bpy.data.objects['Saqr V100 original identity over licensed base'];V=np.array([v.co[:]for v in src.data.vertices]);F=[tuple(p.vertices)for p in src.data.polygons]
bvh=BVHTree.FromPolygons([Vector(v)for v in V],F)
# V107 was not accepted. Restore V106 as independent parent.
bpy.ops.wm.open_mainfile(filepath=str(P/'v106-rescue-panels.blend'));s=bpy.context.scene;s.frame_set(0);bpy.context.view_layer.update()
arm=bpy.data.objects['V102 native body study rig'];skin=bpy.data.objects['Saqr V100 original identity over licensed base']
mats=[bpy.data.materials[n]for n in ['V106 deep petrol ceramic enamel','V106 warm ivory composite','V106 exposed rubbed nickel','V106 forged graphite','V106 rescue orange enamel','V106 cyan status diffuser']]
new=[];parts={}
def tree(ob,dep):
 ev=ob.evaluated_get(dep);m=ev.to_mesh();vs=[ev.matrix_world@v.co for v in m.vertices];fs=[tuple(p.vertices)for p in m.polygons];b=BVHTree.FromPolygons(vs,fs);ev.to_mesh_clear();return b
def patch(name,owner,z0,z1,mode,side,widths,center=None,nr=27,na=61):
 vs=[];fs=[];mi=[];raw=[]
 for i,t in enumerate(np.linspace(0,1,nr)):
  w=float(np.interp(t,np.linspace(0,1,len(widths)),widths))
  for j,u in enumerate(np.linspace(-1,1,na)):
   z=z0+(z1-z0)*t
   if mode=='collar':
    x=u*w;z+=.008*abs(u)*(1-t)-.010*(1-u*u)*t
    h,n,ix,d=bvh.ray_cast(Vector((x,.8*side,z)),Vector((0,-side,0)),1.0)
    if not h:raise RuntimeError((name,'unsupported',i,j))
    pos=(x,h.y,z);ax=1;off=.0045+.006*math.sin(math.pi*t)*(1-u*u)
   else:
    y=center+u*w;z+=.010*math.sin(math.pi*t)*(1-u*u)
    h,n,ix,d=bvh.ray_cast(Vector((.75*side,y,z)),Vector((-side,0,0)),.65)
    if h is None or h.x*side<.08:raise RuntimeError((name,'unsupported thigh',i,j,y,z))
    pos=(h.x,y,z);ax=0;off=.005+.009*math.sin(math.pi*t)*(1-u*u)**.7
   q=list(pos);q[ax]+=off*side;vs.append(q);raw.append(pos[ax]*side)
 # Smooth axial relief only; stay conservative against true support.
 a=np.array(vs).reshape(nr,na,3);r=np.array(raw).reshape(nr,na);q=a[:,:,ax]*side
 for _ in range(4):q[1:-1,1:-1]=(4*q[1:-1,1:-1]+q[:-2,1:-1]+q[2:,1:-1]+q[1:-1,:-2]+q[1:-1,2:])/8
 a[:,:,ax]=side*np.maximum(q,r+.0035);vs=a.reshape(-1,3).tolist()
 for i in range(nr-1):
  t=(i+.5)/(nr-1)
  for j in range(na-1):
   u=-1+2*(j+.5)/(na-1);a0=i*na+j;f=(a0,a0+1,a0+1+na,a0+na)
   if (mode=='collar' and side>0) or (mode=='flank' and side<0):f=f[::-1]
   fs.append(f)
   if abs(u)>.955 or t<.04 or t>.96:k=2
   elif abs(u)>.90 or t<.08 or t>.92:k=3
   elif mode=='collar' and side>0 and abs(u)>.62:k=1
   elif mode=='flank' and t>.22 and t<.65 and abs(u)<.22:k=1
   else:k=0
   mi.append(k)
 me=bpy.data.meshes.new(name);me.from_pydata(vs,[],fs);me.update();ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob)
 for m in mats:me.materials.append(m)
 for p,k in zip(me.polygons,mi):p.use_smooth=True;p.material_index=k
 w=ob.matrix_world.copy();ob.parent=arm;ob.parent_type='BONE';ob.parent_bone=owner;ob.matrix_world=w
 md=ob.modifiers.new('Actual forged shell thickness','SOLIDIFY');md.thickness=.0032;md.offset=-1;md=ob.modifiers.new('Machined radiused rim','BEVEL');md.width=.001;md.segments=2
 new.append(ob);parts[name]={'rays':len(vs),'misses':0,'faces':len(fs)}
 return ob
# The top of V106 exposed a dark unarticulated triangular bib; this separate chest-owned
# collar shell corrects the visual connection without repeating V107 moving-cap conflicts.
for sg,face in [(1,'front'),(-1,'back')]:
 patch('V108 contoured clavicle '+face,'chest',1.433,1.515,'collar',sg,[.126,.139,.128,.104,.076])
# Outer thigh plate supplements the narrow old front panels; no gap to inner thigh,
# wrapped around lateral surface with a narrower upper edge and native supports.
for sg,sd in [(-1,'L'),(1,'R')]:
 patch('V108 lateral thigh '+sd,'thigh.'+sd,.542,.790,'flank',sg,[.037,.050,.055,.055,.039],center=.005,nr=32,na=51)
pel=bpy.data.objects['V106 pelvic shell front'];coords=np.array([v.co[:]for v in pel.data.vertices]);old=coords.copy()
# Trim the genuine collision loci found in V106: lower medial left edge during gait
# and a very small left lateral edge cluster at rest. Re-fit to actual source ray.
moves=0;hits=0
for i,v in enumerate(pel.data.vertices):
 x,y,z=coords[i];t=max(0,min(1,(.942-z)/.065));dz=.040*t*t*math.exp(-((x+.022)/.072)**2)
 dx=.009*math.exp(-((z-.991)/.023)**2)*math.exp(-((x+.17)/.025)**2)
 if max(dz,dx)<.00015:continue
 xx=x+dx;zz=z+dz
 h,n,ix,d=bvh.ray_cast(Vector((xx,.9,zz)),Vector((0,-1,0)),1.1)
 if h is None:raise RuntimeError(('trim miss',i))
 # Preserve prior lateral-shell convexity above actual support, with minimal extra joint allowance.
 v.co=(xx,max(y,h.y+.007),zz);moves+=1;hits+=1
pel.data.update();new.append(pel)
# Actual neutral and motion candidate pairs, independent selected checks; no clearance guarantee.
rest={}
for ob in new:
 v=np.array([x.co[:]for x in ob.data.vertices]);e=np.array([x.vertices[:]for x in ob.data.edges]);rest[ob.name]=(v,e,np.linalg.norm(v[e[:,1]]-v[e[:,0]],axis=1))
rows=[]
for frame in range(0,49,3):
 s.frame_set(frame);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get();mx=0;counts={}
 if frame%12==0:sb=tree(skin,dep)
 for o in new:
  v,e,d=rest[o.name];w=np.asarray(o.matrix_world);q=v@w[:3,:3].T+w[:3,3];D=np.linalg.norm(q[e[:,1]]-q[e[:,0]],axis=1);mx=max(mx,float(np.abs(D-d).max()))
  if frame%12==0:counts[o.name]=len(tree(o,dep).overlap(sb))
 rows.append({'frame':frame,'rigid_edge_delta_m':mx,'body_overlap_triangle_candidates':counts})
s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(P/'v108-fitted-collar-thighs.blend'))
rep={'source_v106_sha256':hashlib.sha256((P/'v106-rescue-panels.blend').read_bytes()).hexdigest(),'parts':parts,'pelvic_support_hits':hits,'pelvic_vertices_moved':moves,'pelvic_max_displacement_mm':float(np.max(np.linalg.norm(np.array([v.co[:]for v in pel.data.vertices])-old,axis=1))*1000),'pose_samples':rows,'max_edge_delta_m':max(r['rigid_edge_delta_m']for r in rows),'art_accepted':False,'runtime_changed':False,'v107_not_used':True}
(P/'v108-metrics.json').write_text(json.dumps(rep,indent=2));print('V108',parts, 'pelvis',hits)
