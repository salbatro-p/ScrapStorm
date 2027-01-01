"""Saqr V110: pose envelope–fitted shoulder caps and coherent clavicle armor.
Independent studio art study; previous V106 and action untouched.
"""
import bpy,bmesh,math,numpy as np,json,hashlib
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
P=Path(__file__).resolve().parent;parent=P/'v109-semantic-rescue-helmet.blend'
bpy.ops.wm.open_mainfile(filepath=str(parent));s=bpy.context.scene;s.frame_set(0);bpy.context.view_layer.update()
arm=bpy.data.objects['V102 native body study rig'];skin=bpy.data.objects['Saqr V100 original identity over licensed base']
V=np.array([v.co[:] for v in skin.data.vertices]); F=[tuple(p.vertices) for p in skin.data.polygons]
groups={g.name:g.index for g in skin.vertex_groups};W=np.zeros((len(V),len(groups)))
for v in skin.data.vertices:
 for g in v.groups:W[v.index,g.group]=g.weight
unrestricted=BVHTree.FromPolygons([Vector(v) for v in V],F)
mats=[bpy.data.materials[n] for n in ['V106 deep petrol ceramic enamel','V106 warm ivory composite','V106 exposed rubbed nickel','V106 forged graphite','V106 rescue orange enamel','V106 cyan status diffuser']]
def mat(name,col,metal,rough,em=0):
 m=bpy.data.materials.new(name);m.use_nodes=True;p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*col,1);p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
 if em:p.inputs['Emission Color'].default_value=(*col,1);p.inputs['Emission Strength'].default_value=em
 return m
mats += [mat('V109 smoked optical ceramic',(.008,.028,.037),.73,.23),mat('V109 white optical lane',(.06,.70,.76),.15,.26,1.1),mat('V109 muted crown titanium',(.16,.21,.225),.65,.40)]
new=[];hidden=[];meta={};selected={}
def hide(name):
 o=bpy.data.objects.get(name)
 if o:o.hide_render=True;o.hide_viewport=True;hidden.append(name)
def create(name,owner,vs,fs,mi,thick=.003,bevel=.001):
 me=bpy.data.meshes.new(name);me.from_pydata(vs,[],fs);me.update()
 o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o)
 for m in mats:me.materials.append(m)
 for p,k in zip(me.polygons,mi):p.use_smooth=True;p.material_index=k
 # Recalculate mesh normals for all surfaces including open shell.
 bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
 w=o.matrix_world.copy();o.parent=arm;o.parent_type='BONE';o.parent_bone=owner;o.matrix_world=w
 if thick:
  m=o.modifiers.new('Physical shell thickness','SOLIDIFY');m.thickness=thick;m.offset=-1
 if bevel:
  m=o.modifiers.new('Soft machined edges','BEVEL');m.width=bevel;m.segments=2
 new.append(o);return o
def mask(owner,lo=.55,forbid=()):
 idx=groups[owner];bad=[groups[k] for k in forbid];ids=[]
 for i,f in enumerate(F):
  w=W[list(f)]
  if w[:,idx].mean()>=lo and (not bad or w[:,bad].max()<=.07):ids.append(i)
 return BVHTree.FromPolygons([Vector(v) for v in V],[F[i] for i in ids]),ids
def evaltree(obj,dep):
 ev=obj.evaluated_get(dep);m=ev.to_mesh();tree=BVHTree.FromPolygons([ev.matrix_world@v.co for v in m.vertices],[tuple(p.vertices) for p in m.polygons]);ev.to_mesh_clear();return tree
def comparepose(obs):
 rows=[]
 rest={}
 for o in obs:
  v=np.array([x.co[:] for x in o.data.vertices]);e=np.array([x.vertices[:] for x in o.data.edges]);rest[o.name]=(v,e,np.linalg.norm(v[e[:,1]]-v[e[:,0]],axis=1))
 for fr in range(0,49,3):
  s.frame_set(fr);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get();error=0; overlaps={}
  if fr%12==0:sb=evaltree(skin,dep)
  for o in obs:
   V0,E,D=rest[o.name];M=np.asarray(o.matrix_world);q=V0@M[:3,:3].T+M[:3,3];dd=np.linalg.norm(q[E[:,1]]-q[E[:,0]],axis=1);error=max(error,float(np.max(abs(dd-D))))
   if fr%12==0:
    tb=evaltree(o,dep);overlaps[o.name]={'lining':len(tb.overlap(sb))}
    if o.name in selected:
     for other in selected[o.name]:
      overlaps[o.name][other]=len(tb.overlap(evaltree(bpy.data.objects[other],dep)))
  rows.append({'frame':fr,'rigid_base_edge_delta_m':error,'selected_overlap_triangle_candidates':overlaps})
 s.frame_set(0);bpy.context.view_layer.update();return rows
# V109 locality: bottom closure crosses neck; all measured thigh/lining overlaps
# concentrate below z=.643. Preserve rejected V109, and test bounded revision only.
helmet=bpy.data.objects['V109 forged rescue helmet crown and face'];hs=[tuple(v.co)for v in helmet.data.vertices]
HF=[tuple(f.vertices)for f in helmet.data.polygons];HM=[f.material_index for f in helmet.data.polygons]
# Keep an open neck inlet rather than a hard cap bisecting the moving neck.
keep=[i for i,f in enumerate(HF) if not (all(hs[j][2]<1.567 for j in f) or min(hs[j][2] for j in f)<1.551)]
headtree,hids=mask('head',.40,('forearm.L','forearm.R','hand.L','hand.R','upper_arm.L','upper_arm.R','thigh.L','thigh.R'))
newh=[];hits=0;misses=0;changes=[]
for q in hs:
 x,y,z=q;yy=y+.006;r=math.hypot(x,yy)
 if r<1e-6:newh.append(q);continue
 d=Vector((x/r,yy/r,0));c=Vector((0,-.006,z));h,n,i,ds=headtree.ray_cast(c+d*.4,-d,.43)
 # Taper jaw more decisively and narrow the side of the upper helmet. Retain
 # 5mm of actual support at the true final z; no guess where a ray misses.
 target=r-.010*math.exp(-((z-1.605)/.034)**2)*(abs(d.x)**1.5)-.007*math.exp(-((z-1.739)/.040)**2)*(abs(d.x)**1.3)
 if h is not None:
  hits+=1;rr=max(target,(h-c).dot(d)+.005)
 else:
  misses+=1;rr=r
 newh.append((d.x*rr,-.006+d.y*rr,z));changes.append(abs(rr-r))
nm='V110 refined open-neck rescue helmet';ho=create(nm,'head',newh,[HF[i]for i in keep],[HM[i]for i in keep],0,.0015);hide(helmet.name)
meta[nm]={'actual_reprojection_hits':hits,'unsupported_profile_unchanged':misses,'max_radial_change_mm':float(max(changes)*1000),'removed_neck_faces':len(HF)-len(keep)}
ht=BVHTree.FromPolygons([Vector(v)for v in newh],[HF[i]for i in keep])
for old in [o for o in bpy.data.objects if o.name.startswith('V109 optical inset ') or o.name.startswith('V109 vent inset ')]:
 # Re-fit each existing lens/vent to the new actual helmet at same x,z.
 vv=[];old_v=[tuple(v.co)for v in old.data.vertices];fc=[tuple(p.vertices)for p in old.data.polygons];mc=[p.material_index for p in old.data.polygons]
 for x,y,z in old_v:
  h,n,ix,ds=ht.ray_cast(Vector((x,.40,z)),Vector((0,-1,0)),.65)
  if h is None:raise RuntimeError(('reprojected face insert missed',old.name,x,z))
  vv.append((x,h.y+.0025 if 'optical' in old.name else h.y+.0016,z))
 name=old.name.replace('V109','V110');create(name,'head',vv,fc,mc,.0015 if 'optical' in old.name else .001,.0004)
 hide(old.name);meta[name]={'actual_shell_ray_hits':len(vv),'misses':0}
# Restrict lateral plate to the genuinely supported upper zone; lower side shell
# was implicated by 583/740 overlap candidates, preserve it only as hidden R&D.
for sg,sd in [(-1,'L'),(1,'R')]:
 old=bpy.data.objects['V109 semantic thigh shell '+sd];vv=[tuple(v.co)for v in old.data.vertices];F0=[tuple(p.vertices)for p in old.data.polygons];M0=[p.material_index for p in old.data.polygons]
 fs=[i for i,f in enumerate(F0) if min(vv[v][2]for v in f)>=.65]
 used=sorted(set(v for i in fs for v in F0[i]));imap={v:i for i,v in enumerate(used)}
 # Retain full V106 anterior/posterior thigh shells, don't call hidden lower panel fixed.
 newn='V110 upper semantic thigh '+sd;create(newn,'thigh.'+sd,[vv[i]for i in used],[tuple(imap[v]for v in F0[i])for i in fs],[M0[i]for i in fs],.0032,.0012);hide(old.name)
 meta[newn]={'source_v109_vertices':len(vv),'retained_upper_vertices':len(used),'removed_lower_faces':len(F0)-len(fs),'trim_z_min_m':.65}
 selected[newn]=['V106 thigh '+sd+' front','V106 thigh '+sd+' back','V106 pelvic shell front','V106 pelvic shell rear','V105 shin.'+sd]
# Chest–neck raw projection has holes around the collar center. Earlier V108
# measured valid collar meshes are exact, separate from its rejected lateral fins
# and pelvis. Recover these *two meshes only* and attach them to the unchanged
# V109 chest rig; don't import an extra armature or any rejected thigh meshes.
old=P.parent/'scrap-v106/v108-fitted-collar-thighs.blend'
with bpy.data.libraries.load(str(old),link=False) as (src,dst):
 names=['V108 contoured clavicle front','V108 contoured clavicle back']
 if not all(n in src.objects for n in names):raise RuntimeError('prior collar source absent')
 dst.objects=names
for old_o,tag in zip(dst.objects,['front','rear']):
 vv=[tuple(v.co)for v in old_o.data.vertices];ff=[tuple(q.vertices)for q in old_o.data.polygons];mm=[q.material_index for q in old_o.data.polygons]
 # No geometry inflation. Re-authored narrow warm inlay on a measured surface
 # makes the collar more cohesive with the ceramic helmet and lower chest.
 nr,na=27,61
 for i in range(nr-1):
  t=(i+.5)/(nr-1)
  for j in range(na-1):
   u=-1+2*(j+.5)/(na-1);k=i*(na-1)+j
   if .14<t<.8 and .45<abs(u)<.74:mm[k]=1
   if .14<t<.8 and .15<abs(u)<.23:mm[k]=8
 nm='V110 isolated contoured collar '+tag;o=create(nm,'chest',vv,ff,mm,.0032,.001)
 meta[nm]={'actual_prior_v108_vertex_count':len(vv),'prior_actual_rays':len(vv),'new_casts':0,'v108_sha256':hashlib.sha256(old.read_bytes()).hexdigest(),'retrieved_only_collar':True}
 selected[nm]=['V106 anterior sculpted thorax','V106 posterior service thorax','V110 refined open-neck rescue helmet']
 bpy.data.objects.remove(old_o,do_unlink=True)
# Build same-side semantic upper-arm pose trees in rest coordinate space.
# Source skin connectivity stays identical with the armature evaluated.
SAMPLES=list(range(0,49,6));nr,na=24,55
shoulder_error=None
try:
 for sg,sd in [(-1,'L'),(1,'R')]:
  own='upper_arm.'+sd;idx=groups[own]
  fi=[i for i,f in enumerate(F) if W[list(f),idx].max()>.12 and W[list(f),groups['hand.'+sd]].max()<.16 and W[list(f),groups['forearm.'+sd]].max()<.28 and (V[list(f),0]*sg).min()>.16 and V[list(f),2].max()>1.30]
  sf=[F[i]for i in fi]
  s.frame_set(0);bpy.context.view_layer.update();A0=arm.pose.bones[own].matrix.copy();pose_trees={};pose_clouds={};fallbacks={fr:0 for fr in SAMPLES}
  for fr in SAMPLES:
   s.frame_set(fr);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get();ev=skin.evaluated_get(dep);m=ev.to_mesh()
   inv=(arm.pose.bones[own].matrix@A0.inverted()).inverted()
   q=[inv@(ev.matrix_world@v.co)for v in m.vertices];ev.to_mesh_clear();pose_trees[fr]=BVHTree.FromPolygons(q,sf);pose_clouds[fr]=np.array([q[k]for k in sorted(set(v for f in sf for v in f))])
  s.frame_set(0);bpy.context.view_layer.update()
  # Fitting is not simply adding thickness: upper edge is below the extreme mixed collar
  # zone; envelope checks all nine actual poses in shoulder-parent rest coordinates.
  VV=[];sup=[];misses={fr:0 for fr in SAMPLES};max_def=0;hit_count=0;rest_misses=0
  for i,t in enumerate(np.linspace(0,1,nr)):
   w=float(np.interp(t,[0,.25,.55,.8,1],[.028,.052,.057,.047,.027]));yc=-.037+.003*t
   for j,u in enumerate(np.linspace(-1,1,na)):
    y=yc+u*w;z=1.378+.071*t+.008*math.sin(math.pi*t)*(1-u*u)
    origin=Vector((.65*sg,y,z));dir=Vector((-sg,0,0));supports=[]
    for fr,tb in pose_trees.items():
     h,n,ix,d=tb.ray_cast(origin,dir,.50)
     if h is None:
      misses[fr]+=1;cloud=pose_clouds[fr];dist=np.linalg.norm(cloud[:,1:]-np.array([y,z]),axis=1);near=dist<.018
      if near.any():
       supports.append((fr,float((cloud[near,0]*sg).max())));fallbacks[fr]+=1
      continue
     supports.append((fr,h.x*sg));hit_count+=1
    rest=[v for fr,v in supports if fr==0]
    if not rest:rest_misses+=1;raise RuntimeError(('missing neutral shoulder support',sd,i,j,z,y))
    support=max(v for fr,v in supports)
    d=support-rest[0];max_def=max(max_def,d)
    if d>.048:raise RuntimeError(('excessive pose envelope',sd,i,j,d))
    # Swept outward, capped by legitimate skin envelope. Natural taper at both ends.
    off=.0065+.011*math.sin(math.pi*t)**.65*(1-u*u)**.8
    VV.append((sg*(support+off),y,z));sup.append(support)
  FF=[];MM=[]
  for i in range(nr-1):
   t=(i+.5)/(nr-1)
   for j in range(na-1):
    u=-1+2*(j+.5)/(na-1);a=i*na+j;f=(a,a+1,a+1+na,a+na)
    if sg<0:f=f[::-1]
    FF.append(f)
    if abs(u)>.94 or t<.045 or t>.955:k=2
    elif abs(u)>.86 or t<.09 or t>.91:k=3
    elif sd=='L' and .16<u<.62 and .25<t<.72:k=1
    elif sd=='R' and -.4<u<.40 and .18<t<.35:k=4
    else:k=0
    MM.append(k)
  nm='V110 native swept shoulder cap '+sd;o=create(nm,own,VV,FF,MM,.0032,.0011)
  meta[nm]={'semantic_faces':len(fi),'actual_pose_ray_hits':hit_count,'pose_ray_misses':misses,'measured_point_cloud_envelope_fallbacks':fallbacks,'rest_uncovered_samples':rest_misses,'actual_max_pose_envelope_above_rest_mm':float(max_def*1000),'native_pose_frames':SAMPLES,'base_vertices':len(VV),'faces':len(FF)}
  selected[nm]=['V106 anterior sculpted thorax','V106 posterior service thorax','V105 upper_arm.'+sd,'V110 isolated contoured collar front','V110 isolated contoured collar rear']
except RuntimeError as e:
 shoulder_error=str(e)
 print('shoulder candidate refused:',shoulder_error)
rows=comparepose(new);s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(P/'v110-swept-shoulder-collar.blend'))
rep={'source_sha256':hashlib.sha256(parent.read_bytes()).hexdigest(),'parts':meta,'motion_samples':rows,'max_rigid_edge_delta_m':max(r['rigid_base_edge_delta_m']for r in rows),'art_accepted':False,'runtime_changed':False,'shoulder_candidate_refusal':shoulder_error}
(P/'v110-metrics.json').write_text(json.dumps(rep,indent=2));print('V110',json.dumps(meta,indent=2))
