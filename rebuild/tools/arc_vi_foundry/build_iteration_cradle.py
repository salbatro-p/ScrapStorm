"""Original ScrapStorm Iteration Cradle, authored model; no external assets.
Blender 4.3, Z-up metric, GLB Y-up output. Mobile variant keeps silhouette.
"""
import bpy, math, os, random
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi
out=Path(os.environ['CRADLE_OUT']);low=os.environ.get('CRADLE_MOBILE')=='1';out.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene;scene.unit_settings.system='METRIC';rng=random.Random(12018)
PALETTE={'ink':('#172731',.25,.72),'steel':('#334a55',.58,.46),'ceramic':('#aeb7a8',.13,.42),'bronze':('#98704b',.7,.42),'oxide':('#753b2b',.3,.63),'teal':('#38beb1',.02,.32),'amber':('#d18b43',.03,.33)}
materials={};parts=[]
def rgb(v):return tuple(int(v[i:i+2],16)/255 for i in (1,3,5))
def mat(k):
 if k in materials:return materials[k]
 h,metal,rough=PALETTE[k];r,g,b=rgb(h);m=bpy.data.materials.new('Cradle_'+k);m.use_nodes=True;m.diffuse_color=(r,g,b,1);bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(r,g,b,1);bs.inputs['Metallic'].default_value=metal;bs.inputs['Roughness'].default_value=rough
 if k in ['teal','amber']:
  bs.inputs['Emission Color'].default_value=(r,g,b,1);bs.inputs['Emission Strength'].default_value=.55
 elif not low:
  # Authored small tile texture: subtle material grain, not a photographed asset.
  n=128;image=bpy.data.images.new('Cradle_'+k+'_wear',width=n,height=n,alpha=False);pixels=[]
  seed=random.Random(sum(ord(ch) for ch in k)+12018)
  for y in range(n):
   for x in range(n):
    noise=seed.uniform(-.024,.024)+(.012*sin(y*.66)+.007*sin(x*.28+y*.072))
    pixels.extend([max(0,min(1,r+noise)),max(0,min(1,g+noise)),max(0,min(1,b+noise)),1])
  image.pixels.foreach_set(pixels);image.pack();tex=m.node_tree.nodes.new('ShaderNodeTexImage');tex.image=image;m.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
 materials[k]=m;return m
def prep(ob,k,bevel=0,smooth=False):
 ob.data.materials.append(mat(k));ob.name='Cradle_'+k+'_'+str(len(parts));parts.append((ob,k));bpy.context.view_layer.objects.active=ob
 if bevel>0:
  mod=ob.modifiers.new('machined bevel','BEVEL');mod.width=bevel;mod.segments=1 if low else 3;mod.limit_method='ANGLE'
  bpy.ops.object.modifier_apply(modifier=mod.name)
 if smooth:
  for p in ob.data.polygons:p.use_smooth=True
 return ob
def box(at,dim,k,bevel=.025,rot=(0,0,0)):
 bpy.ops.mesh.primitive_cube_add(size=1,location=at,rotation=rot);ob=bpy.context.object;ob.dimensions=dim;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return prep(ob,k,bevel)
def cyl(at,r,d,k,seg=24,rot=(0,0,0),bevel=.025,r2=None):
 seg=max(8,seg//2) if low else seg
 if r2 is None:bpy.ops.mesh.primitive_cylinder_add(vertices=seg,radius=r,depth=d,location=at,rotation=rot)
 else:bpy.ops.mesh.primitive_cone_add(vertices=seg,radius1=r,radius2=r2,depth=d,location=at,rotation=rot)
 return prep(bpy.context.object,k,bevel,True)
def beam(a,b,width,k,bevel=.015,depth=None):
 a,b=Vector(a),Vector(b);delta=b-a;ob=box((a+b)*.5,(width,depth or width,delta.length),k,bevel);ob.rotation_mode='QUATERNION';ob.rotation_quaternion=Vector((0,0,1)).rotation_difference(delta.normalized());return ob
def tube(a,b,r,k,seg=16):
 a,b=Vector(a),Vector(b);o=cyl((a+b)*.5,r,(b-a).length,k,seg,bevel=min(.015,r*.18));o.rotation_mode='QUATERNION';o.rotation_quaternion=Vector((0,0,1)).rotation_difference((b-a).normalized());return o
def polygon_plate(points,depth,at,k,bevel=.035):
 # Closed extrusion in XZ plane, depth along Y. Original silhouette.
 n=len(points);verts=[(x,-depth/2,z) for x,z in points]+[(x,depth/2,z) for x,z in points]
 faces=[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
 mesh=bpy.data.meshes.new('Plate');mesh.from_pydata(verts,[],faces);mesh.update();o=bpy.data.objects.new('Plate',mesh);scene.collection.objects.link(o);o.location=at;bpy.context.view_layer.objects.active=o;o.select_set(True);prep(o,k,bevel);return o
def arc_ring(center,r,thick,a0,a1,k):
 # Segmented metallic rail in XZ plane, flat on the back, beveled main arc.
 count=max(4,int((a1-a0)/(.22 if not low else .42)));n=count+1;v=[]
 for j in range(n):
  a=a0+(a1-a0)*j/count
  for radial in [r-thick/2,r+thick/2]:
   for y in [-.14,.14]:v.append((center[0]+cos(a)*radial,center[1]+y,center[2]+sin(a)*radial))
 f=[]
 for j in range(count):
  a=4*j;b=4*(j+1)
  for e in [(0,1),(1,3),(3,2),(2,0)]:f.append((a+e[0],a+e[1],b+e[1],b+e[0]))
 f.extend([(0,2,3,1),(4*count,4*count+1,4*count+3,4*count+2)])
 mesh=bpy.data.meshes.new('ArcRail');mesh.from_pydata(v,[],f);mesh.update();o=bpy.data.objects.new('ArcRail',mesh);scene.collection.objects.link(o);bpy.context.view_layer.objects.active=o;o.select_set(True);return prep(o,k,.022 if not low else .009)
# Base: layered octagonal plinth with recessed mechanical foot and four clamps.
cyl((0,0,.17),1.58,.34,'ink',16,bevel=.05)
cyl((0,0,.39),1.47,.16,'bronze',16,bevel=.035)
cyl((0,0,.57),1.31,.21,'steel',16,bevel=.035)
for i in range(8):
 a=i*pi/4;u=Vector((cos(a),sin(a),0));p=u*1.20
 box((p.x,p.y,.65),(.30,.12,.075),'oxide',.01,(0,0,a))
 if not low or i in (1,5):box((p.x,p.y,.71),(.18,.055,.035),'amber',.006,(0,0,a))
# Two asymmetric articulated support arms and rear precision gantry.
for s in [-1,1]:
 x=s*1.05
 box((x,.64,1.05),(.28,.46,.83),'ink',.045)
 o=polygon_plate([(-.36,0),(.36,0),(.25,2.6),(.06,3.45),(-.18,3.36),(-.35,2.35)],.32,(x,.64,.69),'steel',.065);o.rotation_euler.y=s*.09
 tube((x,.43,1.0),(s*.78,.43,3.5),.085,'bronze',20)
 cyl((s*.83,.48,3.73),.23,.32,'bronze',24,(pi/2,0,0),bevel=.02)
 cyl((s*.83,.29,3.73),.115,.07,'teal',20,(pi/2,0,0),bevel=.009)
 beam((x,.62,1.15),(s*1.38,.38,2.8),.25,'oxide',.035,.20)
 # Thin articulated clamp, deliberately unequal shapes left/right.
 tube((s*.83,.3,3.73),(s*.49,.10,3.29),.105,'steel',16)
 tube((s*.49,.1,3.29),(s*.46,-.15,2.95),.065,'bronze',16)
 for z in (1.6,2.26,2.93):box((x,.39,z),(.14,.065,.18),'teal',.012)
# Archive rings partially interrupted, emphasizing deviation rather than franchise robot.
for radius,thick,k,cy,offset in [(1.36,.22,'bronze',.36,0),(1.14,.12,'ink',.12,.33)]:
 for j in range(4):
  a=offset+j*pi/2+.12;b=offset+(j+1)*pi/2-.15
  if j==2 and radius>1.3:b-=.42
  arc_ring((0,cy,2.55),radius,thick,a,b,k)
for i in range(12):
 a=2*pi*i/12
 if 6<i<9:continue
 cyl((cos(a)*1.28,-.03,2.55+sin(a)*1.28),.055,.10,'teal' if i%3==0 else 'steel',12,(pi/2,0,0),bevel=.006)
# Suspended chassis: one sealed shoulder, exposed other side, layered curved shell.
polygon_plate([(-.53,1.24),(-.78,.83),(-.73,.05),(-.43,-.92),(.03,-1.04),(.45,-.8),(.76,.06),(.62,.89),(.33,1.21)],.52,(0,-.23,2.58),'ink',.105)
polygon_plate([(-.52,1.06),(-.68,.75),(-.59,.43),(-.12,.35),(.26,.52),(.48,.89),(.23,1.07)],.24,(0,-.61,2.58),'ceramic',.095)
polygon_plate([(-.60,.20),(-.53,-.13),(-.35,-.70),(.09,-.87),(.27,-.55),(.19,-.13),(-.23,.17)],.22,(0,-.59,2.58),'ceramic',.085)
polygon_plate([(.22,.31),(.57,.57),(.62,.04),(.39,-.46),(.18,-.19)],.17,(0,-.49,2.58),'oxide',.045)
# Exposed central lens and lateral coolant conduits: physical relief, not flat mark.
cyl((.10,-.75,2.88),.25,.16,'bronze',32,(pi/2,0,0),bevel=.025)
cyl((.10,-.85,2.88),.168,.07,'ink',28,(pi/2,0,0),bevel=.012)
cyl((.10,-.90,2.88),.091,.05,'teal',24,(pi/2,0,0),bevel=.012)
for side in [-1,1]:
 for j in range(4):
  z=2.20+j*.14
  if side==1 and j==3:continue
  beam((side*.17,-.72,z),(side*.47,-.68,z-.09),.065,'bronze',.018,.06)
  if not low:box((side*.27,-.77,z-.025),(.14,.027,.024),'amber',.006)
# The unapproved revision: one protruding free-form fin and a short folded arm.
polygon_plate([(-.14,.45),(.18,.64),(.45,.34),(.43,-.50),(.14,-.67),(-.16,-.25)],.20,(.53,-.22,3.18),'steel',.07)
polygon_plate([(-.12,.25),(.20,.40),(.37,.25),(.26,-.22),(.03,-.37),(-.11,-.15)],.10,(-.63,-.42,2.76),'ceramic',.055)
tube((.61,-.19,3.1),(.92,-.38,2.74),.095,'bronze',18);tube((.92,-.38,2.74),(.64,-.56,2.32),.074,'steel',16)
for j in range(3):box((-.32,-.75,1.92+j*.09),(.113,.055,.037),'teal',.01)
# Front console at low height, legible silhouette and indicator strip.
box((0,-1.05,.89),(.76,.35,.49),'ink',.045,(-.20,0,0));box((0,-1.24,.99),(.54,.04,.17),'steel',.025,(-.20,0,0));box((0,-1.27,1.0),(.30,.018,.055),'teal',.009,(-.20,0,0))
# Merge static objects by material. In mobile, one opaque vertex-palette mesh and
# one emissive vertex-palette mesh preserve geometry and avoid 7 draw calls.
def join(objects,name):
 bpy.ops.object.select_all(action='DESELECT')
 for o in objects:o.select_set(True)
 bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join();ob=bpy.context.object;ob.name=name;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);return ob
if low:
 groups={'opaque':[],'teal':[],'amber':[]}
 for ob,k in parts:
  rgba=(*rgb(PALETTE[k][0]),1.0);attr=ob.data.color_attributes.new(name='Palette',type='BYTE_COLOR',domain='POINT')
  for value in attr.data:value.color_srgb=rgba
  groups[k if k in ['teal','amber'] else 'opaque'].append(ob)
 for family,objects in groups.items():
  if not objects:continue
  ob=join(objects,'Cradle_Mobile_'+family);ob.data.materials.clear()
  if family=='opaque':
   m=bpy.data.materials.new('CradlePaletteOpaque');m.use_nodes=True;bs=m.node_tree.nodes.get('Principled BSDF');vc=m.node_tree.nodes.new('ShaderNodeVertexColor');vc.layer_name='Palette';m.node_tree.links.new(vc.outputs['Color'],bs.inputs['Base Color']);bs.inputs['Metallic'].default_value=.18;bs.inputs['Roughness'].default_value=.62
  else:
   # glTF emissive color does not accept per-vertex color multiplication.
   # Retain the two actual authored indicator colors in independent materials.
   m=mat(family)
  ob.data.materials.append(m)
  for poly in ob.data.polygons:poly.material_index=0
else:
 for k in materials:
  selected=[o for o,key in parts if key==k]
  if selected:join(selected,'Cradle_'+k)
# Clean applied meshes; all original source textures packed.
for ob in bpy.context.scene.objects:
 if ob.type=='MESH':
  bpy.context.view_layer.objects.active=ob;bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
for ob in bpy.context.scene.objects:
 if ob.type=='MESH':ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',use_selection=True,export_yup=True,export_materials='EXPORT',export_vertex_color='ACTIVE',export_apply=True)
tris=0
for ob in bpy.context.scene.objects:
 if ob.type=='MESH':ob.data.calc_loop_triangles();tris+=len(ob.data.loop_triangles)
print('CRADLE_BUILD',out,'mobile',low,'triangles',tris,'objects',len([x for x in scene.objects if x.type=='MESH']))
