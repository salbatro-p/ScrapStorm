"""Original Orison listening monument: faceted concave ceramic petals around
a signal cavity. Original topology and material groups. Meter-scale Y-up GLB."""
import bpy, os, math
from mathutils import Vector
from math import pi,sin,cos
from pathlib import Path
out=Path(os.environ["ORISON_ARRAY_OUT"])
low=os.environ.get("ORISON_ARRAY_LOW")=="1"
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene;sc.unit_settings.system='METRIC'
rows={'ink':('202C3D',.35,.64),'steel':('596C79',.5,.49),'porcelain':('A8B7C4',.23,.47),'bronze':('957047',.67,.39),'cyan':('65D5CE',.0,.32),'amber':('D9AC72',.0,.37)}
mats={};parts=[]
def mat(k):
 if k in mats:return mats[k]
 s,met,rough=rows[k];rgb=tuple(int(s[i:i+2],16)/255 for i in (0,2,4));m=bpy.data.materials.new('Orison_'+k);m.use_nodes=True;m.diffuse_color=(*rgb,1);bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*rgb,1);bs.inputs['Metallic'].default_value=met;bs.inputs['Roughness'].default_value=rough
 if k in ('cyan','amber'):bs.inputs['Emission Color'].default_value=(*rgb,1);bs.inputs['Emission Strength'].default_value=.6
 mats[k]=m;return m
def prep(o,k,bevel=0):
 o.data.materials.append(mat(k));parts.append((o,k));bpy.context.view_layer.objects.active=o
 if bevel:
  b=o.modifiers.new('Edge bevel','BEVEL');b.width=bevel;b.segments=1 if low else 2
  try:bpy.ops.object.modifier_apply(modifier=b.name)
  except:pass
 return o
def cyl(p,r,h,k,n=24,rot=None):
 bpy.ops.mesh.primitive_cylinder_add(vertices=(max(8,n//2) if low else n),radius=r,depth=h,location=p)
 o=bpy.context.object
 if rot is not None:o.rotation_euler=rot
 return prep(o,k,.015)
def beam(a,b,r,k):
 a,b=Vector(a),Vector(b);d=b-a;o=cyl((a+b)/2,r,d.length,k,12)
 o.rotation_mode='QUATERNION';o.rotation_quaternion=Vector((0,0,1)).rotation_difference(d.normalized());return o
def box(p,size,k):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=bpy.context.object;o.dimensions=size;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return prep(o,k,.018)
def mesh_obj(name,v,f,k):
 m=bpy.data.meshes.new(name);m.from_pydata(v,[],f);m.update();o=bpy.data.objects.new(name,m);sc.collection.objects.link(o);return prep(o,k)
# Base octagon, inclined mounting saddle and rear truss.
cyl((0,0,.17),1.85,.34,'ink',16)
cyl((0,0,.43),1.68,.18,'bronze',16)
cyl((0,0,.62),1.41,.20,'steel',16)
for side in [-1,1]:
 beam((side*1.2,.45,.65),(side*.62,.42,2.48),.19,'ink')
 beam((side*1.12,-.56,.60),(side*.63,.32,2.46),.11,'bronze')
 box((side*1.26,0,.63),(.36,.54,.28),'porcelain')
# Concave array aperture lies in XZ, facing Y-negative; central radius .4.
center=(0,.42,3.22); petals=9; radius=2.15; gap=.055
def point(rad,a,skin=0):
 return (rad*cos(a),center[1]-.55*(rad/radius)**2+skin,center[2]+rad*sin(a))
for i in range(petals):
 a0=i*2*pi/petals+gap;a1=(i+1)*2*pi/petals-gap
 radial=3 if low else 8; angular=3 if low else 8
 v=[]
 for skin in [0,.11]:
  for q in range(radial+1):
   r=.42+(radius-.42)*q/radial
   for j in range(angular+1):v.append(point(r,a0+(a1-a0)*j/angular,skin))
 n=(radial+1)*(angular+1);f=[]
 for side in [0,1]:
  offset=side*n
  for q in range(radial):
   for j in range(angular):
    a=offset+q*(angular+1)+j;b=a+angular+1
    face=(a,a+1,b+1,b)
    f.append(face if side else tuple(reversed(face)))
 for j in range(angular):
  for q in [0,radial]:
   a=q*(angular+1)+j;f.append((a,a+1,a+1+n,a+n))
 for q in range(radial):
  for j in [0,angular]:
   a=q*(angular+1)+j;b=a+angular+1;f.append((a,b,b+n,a+n))
 mesh_obj('Concave petal %02d'%i,v,f,'porcelain' if i%3 else 'steel')
 for a in [a0,a1]:
  beam(point(.45,a,-.025),point(radius,a,-.025),.032,'bronze')
 # each petal gets two independent receiving contacts, no repeated logo.
 for rad in [.85,1.42]:
  a=(a0+a1)/2;x,y,z=point(rad,a,-.05);cyl((x,y,z),.065,.035,'cyan',12,rot=(pi/2,0,0))
# Rim spokes and central axial head. Separate material groups for performance.
for i in range(petals):
 a=i*2*pi/petals;pa=point(2.16,a,.06);pb=point(2.16,a+.64,.06);beam(pa,pb,.074,'bronze')
 beam((.58*cos(a),.68,3.22+.58*sin(a)),point(2.08,a,.20),.047,'ink')
cyl((0,.38,3.22),.45,.24,'ink',36,rot=(pi/2,0,0))
cyl((0,.20,3.22),.31,.13,'bronze',32,rot=(pi/2,0,0))
cyl((0,.08,3.22),.19,.12,'cyan',28,rot=(pi/2,0,0))
beam((0,.25,3.22),(0,-1.25,3.22),.085,'bronze')
cyl((0,-1.27,3.22),.16,.17,'amber',20,rot=(pi/2,0,0))
for i in range(4):
 a=i*pi/2;beam((cos(a)*.37,-1.20,3.22+sin(a)*.37),(cos(a)*1.2,-.08,3.22+sin(a)*1.2),.048,'ink')
# consolidate by material: avatar-independent static model, one mesh per group
for k in mats:
 objs=[o for o,key in parts if key==k]
 if not objs:continue
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.convert(target='MESH');bpy.ops.object.join()
 obj=bpy.context.object;obj.name='Orison_'+k;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
import bmesh
for o in sc.objects:
 if o.type!='MESH':continue
 m=bmesh.new();m.from_mesh(o.data);bmesh.ops.recalc_face_normals(m,faces=list(m.faces));m.to_mesh(o.data);m.free()
 o.data.calc_loop_triangles()
print('ORISON_ARRAY',sum(len(o.data.loop_triangles) for o in sc.objects if o.type=='MESH'),len([o for o in sc.objects if o.type=='MESH']))
out.parent.mkdir(parents=True,exist_ok=True);bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_animations=False,export_yup=True)
