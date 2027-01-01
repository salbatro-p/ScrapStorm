"""Saqr V109: shape-led rescue helmet + actual native-aware thigh surfaces.
Independent studio art study; previous V106 and action untouched.
"""
import bpy,bmesh,math,numpy as np,json,hashlib
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
P=Path(__file__).resolve().parent;parent=P.parent/'scrap-v106/v106-rescue-panels.blend'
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
# Native semantic owner mask; explicitly compare historical unrestricted lateral projection rays.
for sg,sd in [(-1,'L'),(1,'R')]:
 own='thigh.'+sd
 # Combine actual native owner and spatial leg lane: no hands can pass this
 # even if a low-weight face accidentally inherited a nearby thigh component.
 bad=[groups[k] for k in ('forearm.L','forearm.R','hand.L','hand.R','upper_arm.L','upper_arm.R')]
 ids=[i for i,f in enumerate(F) if W[list(f),groups[own]].max()>.12 and W[list(f)][:,bad].max()<.28 and (V[list(f),0]*sg).min()>.015 and (V[list(f),0]*sg).max()<.29 and V[list(f),2].min()>.47 and V[list(f),2].max()<.88]
 tb=BVHTree.FromPolygons([Vector(v) for v in V],[F[i]for i in ids])
 accepted_faces=[F[i] for i in ids]
 wrong=0;oldmiss=0;newmiss=0;dist=[];new_abs=[]
 for i,t in enumerate(np.linspace(0,1,32)):
  w=float(np.interp(t,np.linspace(0,1,5),[.037,.050,.055,.055,.039]))
  for u in np.linspace(-1,1,51):
   y=.005+u*w;z=.542+(.790-.542)*t+.010*math.sin(math.pi*t)*(1-u*u)
   x=Vector((.75*sg,y,z));d=Vector((-sg,0,0));h,n,ix,_=unrestricted.ray_cast(x,d,.65);h2,n2,ix2,_=tb.ray_cast(x,d,.65)
   if h is None:oldmiss+=1
   else:
    if W[list(F[ix]),groups[own]].mean()<.55:wrong+=1
   if h2 is None:newmiss+=1
   else:
    new_abs.append(abs(h2.x))
    if h is not None:dist.append(abs(h.x-h2.x)*1000)
 # New lateral body plate, adapt actual contiguous source-supported section width.
 # Keep old V106 front/rear distinct, and explicitly test neighboring plate overlaps.
 nr,na=32,61;coords=[];raw=[];faces=[];mi=[];width_stats=[];sample_probes=0
 for i,t in enumerate(np.linspace(0,1,nr)):
  z=.542+.248*t;desired=float(np.interp(t,[0,.2,.8,1],[.038,.053,.054,.039]))
  yc=-.006
  # Find contiguous ray-supported y interval nearest center; narrow if native anatomical
  # ownership cannot support requested dimensions, rather than using forearm/hand geometry.
  ys=np.linspace(yc-desired,yc+desired,121);good=[]
  for y in ys:
   h,n,ix,ds=tb.ray_cast(Vector((.55*sg,y,z)),Vector((-sg,0,0)),.47);sample_probes+=1
   good.append(h is not None and h.x*sg>.08)
  runs=[];start=None
  for j,ok in enumerate(good+[False]):
   if ok and start is None:start=j
   if not ok and start is not None:runs.append((start,j-1));start=None
  if not runs:raise RuntimeError(('no supported lateral section',sd,i,z))
  l,r=max(runs,key=lambda pair:(pair[1]-pair[0],-abs((pair[1]+pair[0])/2-60)))
  loa=ys[l]+.0006;hia=ys[r]-.0006
  if hia-loa<.008:raise RuntimeError(('narrow contiguous support',sd,i,z,hia-loa))
  width_stats.append((hia-loa)*1000)
  for j,u in enumerate(np.linspace(-1,1,na)):
   y=(loa+hia)/2+u*(hia-loa)/2
   h,n,ix,ds=tb.ray_cast(Vector((.55*sg,y,z)),Vector((-sg,0,0)),.47)
   if h is None:raise RuntimeError(('semantic section cast',sd,i,j,z,y))
   r=float(h.x*sg);raw.append(r)
   off=.006+.010*math.sin(math.pi*t)**.8*(max(0,1-u*u)**.65)
   off+=.005*math.sin(math.pi*t)*math.exp(-((u-.48)/.23)**2)
   coords.append((sg*(r+off),y,z))
 for i in range(nr-1):
  t=(i+.5)/(nr-1)
  for j in range(na-1):
   u=-1+2*(j+.5)/(na-1);a=i*na+j;f=(a,a+1,a+1+na,a+na)
   if sg<0:f=f[::-1]
   faces.append(f)
   if abs(u)>.95 or t<.03 or t>.97:k=2
   elif abs(u)>.88 or t<.07 or t>.93:k=3
   elif .25<u<.48 and .15<t<.78:k=1
   elif sd=='R' and .48<u<.66 and .72<t<.86:k=4
   else:k=0
   mi.append(k)
 name='V109 semantic thigh shell '+sd;o=create(name,own,coords,faces,mi,.0032,.0012)
 selected[name]=['V106 thigh '+sd+' front','V106 thigh '+sd+' back','V106 pelvic shell front','V106 pelvic shell rear','V105 shin.'+sd]
 meta[name]={'semantic_source_faces':len(ids),'historical_unrestricted_rays':1632,'historical_wrong_owner_hits':wrong,'historical_unrestricted_misses':oldmiss,'semantic_historical_hits':1632-newmiss,'semantic_historical_misses':newmiss,'max_wrong_target_axial_difference_mm':float(max(dist)), 'maximum_semantic_x_m':float(max(new_abs)), 'new_true_ray_hits':len(coords),'new_misses':0,'new_faces':len(faces),'section_scan_probes':sample_probes,'section_width_mm_minmax':[float(min(width_stats)),float(max(width_stats))],'native_owner':own}
# Original rescue helmet: complete closed inner shell, bold brow, technical side cheeks.
headtree,hids=mask('head',.40,('forearm.L','forearm.R','hand.L','hand.R','upper_arm.L','upper_arm.R','thigh.L','thigh.R'))
zs=np.array([1.550,1.566,1.585,1.620,1.649,1.662,1.676,1.700,1.715,1.740,1.763,1.783,1.797,1.808])
widths=np.array([.084,.104,.119,.132,.138,.143,.145,.143,.143,.138,.126,.101,.056,.012])
front=np.array([.089,.116,.138,.144,.144,.146,.147,.146,.142,.136,.123,.098,.056,.014])
back=np.array([.080,.098,.113,.126,.133,.136,.139,.14,.139,.134,.121,.094,.05,.012])
N=96;vs=[];fs=[];mi=[];hit=0;miss=0;native_offset=[]
# Front direction +Y, angle zero forward. Author a curved wedge cross-section with
# a broad structural brow and a narrower faceted chin; not a generic sphere.
for i,z in enumerate(zs):
 for j in range(N):
  a=-math.pi+2*math.pi*j/N;dx=math.sin(a);dy=math.cos(a);wy=front[i] if dy>=0 else back[i];power=2.7 if i<10 else 2.25
  r=(abs(dx/widths[i])**power+abs(dy/wy)**power)**(-1/power)
  # brow is stepped to visually separate optical panel; central lower keel.
  r+=.009*max(0,dy)**7*math.exp(-((z-1.602)/.022)**2)
  dir=Vector((dx,dy,0));c=Vector((0,-.006,z));h,n,ix,ds=headtree.ray_cast(c+dir*.40,-dir,.43)
  if h is not None:
   actual=(h-c).dot(dir); r=max(r,actual+.008);hit+=1;native_offset.append((r-actual)*1000)
  else:miss+=1
  zz=z
  if 5<=i<=8:zz+=.014*(abs(dx)**1.35)*max(0,dy)
  vs.append((r*dx,-.006+r*dy,zz))
for i in range(len(zs)-1):
 for j in range(N):
  a=-math.pi+2*math.pi*(j+.5)/N;ay=math.cos(a);ax=abs(math.sin(a));p=i*N+j;q=i*N+(j+1)%N
  fs.append((p,p+N,q+N,q))
  # Front optical band from distinct black ceramic, white brows, and dark jaw.
  if i in (0,1):k=3
  elif i in (5,6,7) and ay>.54:k=6
  elif i==8 and ay>.53:k=8
  elif i<5 and ay>.48:
   k=8 if ax<.45 else 0
  elif i>=9 and ax<.53:k=1
  elif i>=10:k=8
  elif i in (4,8) and ay<0:k=3
  else:k=0
  mi.append(k)
fs.append(tuple(range(N-1,-1,-1)));mi.append(3)
fs.append(tuple((len(zs)-1)*N+j for j in range(N)));mi.append(8)
helmet=create('V109 forged rescue helmet crown and face','head',vs,fs,mi,0,.002)
hide('V104 rigid head')
meta[helmet.name]={'original_head_owner_faces':len(hids),'actual_ray_hits':hit,'authored_profile_no_hit':miss,'min_actual_support_clearance_mm':float(min(native_offset)),'native_head_not_deleted':True,'vertices':len(vs),'faces':len(fs)}
# Narrow distinct lens strips that follow the actual authored helmet face; avoid giant glowing full visor.
helmet_bvh=BVHTree.FromPolygons([Vector(v)for v in vs],fs)
for sign,side in [(-1,'L'),(1,'R')]:
 # Optical lens contour points: front brow swept outwards. Surface sampled from actual new shell.
 verts=[];faces=[];midx=[]
 for i,t in enumerate(np.linspace(0,1,6)):
  for j,u in enumerate(np.linspace(0,1,30)):
   x=sign*(.012+.093*u);z=1.679+.014*u+.012*t-.004*(u-.5)**2
   h,n,ix,d=helmet_bvh.ray_cast(Vector((x,.40,z)),Vector((0,-1,0)),.65)
   if h is None:raise RuntimeError(('lens ray',side,t,u))
   verts.append((h.x,h.y+.0025,h.z))
 for i in range(5):
  for j in range(29):
   a=i*30+j;f=(a,a+1,a+31,a+30)
   if sign>0:f=f[::-1]
   faces.append(f);midx.append(7 if i in (2,3) else 6)
 o=create('V109 optical inset '+side,'head',verts,faces,midx,.0015,.0004)
 meta[o.name]={'actual_shell_ray_hits':len(verts),'misses':0}
# Actual front thermal vent geometry (nonfunctional visual grilles) following surface.
for sign,side in [(-1,'L'),(1,'R')]:
 for i in range(3):
  # Slanted small inset lines on lower face flank.
  pts=[];faces=[]
  for rr in range(2):
   for cc,u in enumerate(np.linspace(0,1,12)):
    x=sign*(.073+.037*u);z=1.604+i*.012+u*.009+rr*.0042
    h,n,ix,d=helmet_bvh.ray_cast(Vector((x,.40,z)),Vector((0,-1,0)),.65)
    if h is None:raise RuntimeError(('vent ray',side,i,rr,cc))
    pts.append((h.x,h.y+.0016,h.z))
  for j in range(11):faces.append((j,j+1,j+13,j+12))
  o=create('V109 vent inset '+side+str(i),'head',pts,faces,[3]*len(faces),.001,.0003)
  meta[o.name]={'actual_shell_ray_hits':24,'misses':0}
rows=comparepose([o for o in new if 'inset' not in o.name])
s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(P/'v109-semantic-rescue-helmet.blend'))
rep={'source_sha256':hashlib.sha256(parent.read_bytes()).hexdigest(),'parts':meta,'hidden_not_deleted':hidden,'motion_samples':rows,'max_rigid_edge_delta_m':max(r['rigid_base_edge_delta_m']for r in rows),'art_accepted':False,'runtime_changed':False}
(P/'v109-metrics.json').write_text(json.dumps(rep,indent=2));print('V109',json.dumps(meta,indent=2))
