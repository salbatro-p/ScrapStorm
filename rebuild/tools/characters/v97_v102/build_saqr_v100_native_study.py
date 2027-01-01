"""V100 licensed CC0 source anatomy study, independent from gameplay.
Only candidate studio mesh; not native rig and not released. No weapon parts.
"""
import bpy, math,hashlib,json,bmesh
from pathlib import Path
from mathutils import Vector
P=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(P/'humanoid-robot-in-t-pose.glb'))
o=[x for x in bpy.context.scene.objects if x.type=='MESH'][0];o.name='Saqr V100 original identity over licensed base'
mesh=o.data
old=[v.co.copy()for v in mesh.vertices]
# Actual anatomical surface in vendor coordinates; front -Y. Rotate Z180,
# normalize feet to ground and height 1.80, artist-specific head/torso proportions.
zmin=min(p.z for p in old);zmax=max(p.z for p in old);scale=1.80/(zmax-zmin)
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
for v,p in zip(mesh.vertices,old):
 x,y,z=-p.x*scale,-p.y*scale,(p.z-zmin)*scale
 # Preserve hands/fingers as a continuous source surface (not newly rigged).
 # Widen chest and collar, elongate cranial rear slightly, dramatic taper in waist,
 # then broaden shin armor lower third; irregular source detail retained.
 arm=abs(x)>.255
 upper=smooth(1.05,1.28,z)*(1-smooth(1.4,1.49,z))
 waist=smooth(.77,.92,z)*(1-smooth(1.04,1.17,z))
 if not arm:x*=1+.11*upper-.055*waist
 if z>1.53:
  t=smooth(1.53,1.7,z);x*=1-.055*t;y*=1+.085*t
 if .14<z<.50 and abs(x)<.22:
  x+=math.copysign(.005*smooth(.14,.27,z)*(1-smooth(.41,.50,z)),x)
 v.co=(x,y,z)
mesh.update()
# Preserve embedded UV textures, derive artist-authored regional color masks
# per corner on the actual mesh, rather than uniformly tinting every surface.
attr=mesh.color_attributes.new(name='Saqr regional palette',type='FLOAT_COLOR',domain='CORNER')
for p in mesh.polygons:
 for li in p.loop_indices:
  x,y,z=mesh.vertices[mesh.loops[li].vertex_index].co
  # distinct asymmetrical chest and angular forearm profile signature.
  c=(.15,.36,.38) # deep petrol
  if z>1.53:c=(.19,.28,.29)
  if x<-.03 and y>.035 and 1.13<z<1.44 and abs(x)<.24:c=(.64,.61,.49)
  if z>.23 and z<.53 and abs(x)<.25 and y>.02:c=(.53,.51,.44)
  if .88<z<1.19 and abs(x)>.26 and x>0:c=(.66,.20,.045)
  if z>1.43 and z<1.52 and x<-.19:c=(.72,.65,.50)
  attr.data[li].color=(*c,1)
for m in mesh.materials:
 n=m.node_tree.nodes;l=m.node_tree.links;b=next(x for x in n if x.type=='BSDF_PRINCIPLED')
 base=b.inputs['Base Color'];src=base.links[0].from_socket;l.remove(base.links[0]);a=n.new('ShaderNodeVertexColor');a.layer_name=attr.name;mix=n.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1;l.new(src,mix.inputs[1]);l.new(a.outputs['Color'],mix.inputs[2]);l.new(mix.outputs[0],base)
 # weathered brushed paint, leaving native roughness, metal and normal textures.
 for node in n:
  if node.type=='NORMAL_MAP':node.inputs['Strength'].default_value=.75
# Original asymmetry and telemetry geometry: fit actual surface via ray probes.
from mathutils.bvhtree import BVHTree
bvh=BVHTree.FromObject(o,bpy.context.evaluated_depsgraph_get())
def mat(n,c,em):
 m=bpy.data.materials.new(n);m.use_nodes=True;b=m.node_tree.nodes.get('Principled BSDF');b.inputs['Base Color'].default_value=(*c,1);b.inputs['Roughness'].default_value=.37;b.inputs['Emission Color'].default_value=(*c,1);b.inputs['Emission Strength'].default_value=em;return m
amber=mat('Saqr orange life signal',(.64,.162,.016),.3);cyan=mat('Saqr cyan secondary signal',(.025,.26,.3),.18)
def panel(name,profile,m):
 # profile in X,Z; actual native support along positive Y, surface offset 1mm.
 vs=[];fs=[];cx=sum(x for x,z in profile)/len(profile);cz=sum(z for x,z in profile)/len(profile)
 for a,b in [(.0,1),(.75,1),(1,1)]:
  for x,z in profile:
   xx=cx+(x-cx)*a;zz=cz+(z-cz)*a;h,n,ix,dist=bvh.ray_cast(Vector((xx,1,zz)),Vector((0,-1,0)),2)
   if h is None:raise RuntimeError(name)
   vs.append(h+n*.0012)
 N=len(profile)
 for row in [0,1]:
  for i in range(N):
   a=row*N+i;b=row*N+(i+1)%N;fs.append((a,b,b+N,a+N))
 me=bpy.data.meshes.new(name);me.from_pydata(vs,[],fs);me.update();ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);ob.data.materials.append(m);return len(vs)
hits={}
hits['chest_telemetry']=panel('chest telemetry',[(-.012,1.34),(.016,1.34),(.019,1.299),(.003,1.284),(-.018,1.299)],amber)
hits['left_shoulder_telemetry']=panel('left shoulder telemetry',[(-.236,1.371),(-.208,1.383),(-.192,1.374),(-.219,1.358)],cyan)
# Source face is preserved as anatomy, not claimed as original. Distinct body
# optic hue, head taper, armor shading and region symmetry are candidate changes.
s=bpy.context.scene
world=bpy.data.worlds.new('Studio');s.world=world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.08,.09,.12,1);world.node_tree.nodes['Background'].inputs[1].default_value=.55
def aim(o,at):o.rotation_euler=(Vector(at)-o.location).to_track_quat('-Z','Y').to_euler()
for title,loc,power,color,size in [('Warm key',(2,3.5,3.6),380,(1,.83,.69),3.0),('Cool fill',(-3,1,2),180,(.58,.78,1),2.6),('Rear rim',(-1.2,-3,3.1),470,(.80,.88,1),2.4)]:
 d=bpy.data.lights.new(title,'AREA');d.energy=power;d.color=color;d.shape='DISK';d.size=size;l=bpy.data.objects.new(title,d);s.collection.objects.link(l);l.location=loc;aim(l,(0,0,.95))
d=bpy.data.cameras.new('Fixed portrait');d.type='ORTHO';c=bpy.data.objects.new(d.name,d);s.collection.objects.link(c);s.camera=c
s.render.engine='CYCLES';s.cycles.samples=32;s.cycles.use_denoising=False;s.render.resolution_x=540;s.render.resolution_y=700;s.render.resolution_percentage=100;s.view_settings.view_transform='AgX'
for label,loc,at,sc in [('front',(0,5,1.4),(0,0,.89),2.04),('quarter',(2.6,4.3,1.45),(0,0,.89),2.04),('helmet',(1.6,4,2.05),(0,0,1.61),.50)]:
 c.location=loc;aim(c,at);d.ortho_scale=sc;s.render.filepath=str(P/f'v100-{label}.png');bpy.ops.render.render(write_still=True)
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(P/'saqr-v100-native-shape.blend'))
res={'source_sha256':hashlib.sha256((P/'humanoid-robot-in-t-pose.glb').read_bytes()).hexdigest(),'mesh_vertices':len(mesh.vertices),'mesh_faces':len(mesh.polygons),'native_UV_loops':len(mesh.uv_layers.active.data),'regional_palette_corner_count':len(attr.data),'projected_telemetry_actual_hits':hits,'source_normalized_height_m':1.8,'actual_renders':3,'art_accepted':False,'rigged':False,'gameplay_changed':False};(P/'v100-metrics.json').write_text(json.dumps(res,indent=2))
