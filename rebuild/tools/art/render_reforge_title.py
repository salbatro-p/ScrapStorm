"""Original game-specific key art, actual ScrapStorm hero from its own GLB.
The title is a cinematic illustration, explicitly not a gameplay capture.
Editable Blender source and raw render saved outside shipping assets until review.
"""
import bpy,math,random,sys
from pathlib import Path
from mathutils import Vector,Quaternion
root=Path(__file__).resolve().parents[2];out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True);rng=random.Random(72541)
bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene

def mat(name,col,metal=0.,rough=.6,em=None,energy=1.):
 m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;p=n['Principled BSDF'];p.inputs['Base Color'].default_value=(*col,1);p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
 if em:p.inputs['Emission Color'].default_value=(*em,1);p.inputs['Emission Strength'].default_value=energy
 if not em:
  tex=n.new('ShaderNodeTexNoise');tex.inputs['Scale'].default_value=31;tex.inputs['Detail'].default_value=3.;b=n.new('ShaderNodeBump');b.inputs['Strength'].default_value=.25;b.inputs['Distance'].default_value=.035;l.new(tex.outputs['Fac'],b.inputs['Height']);l.new(b.outputs['Normal'],p.inputs['Normal'])
 return m
steel=mat('Pressure hull | brushed graphite',(.044,.059,.071),.72,.52);rim=mat('Unpainted pressure alloy',(.14,.18,.20),.73,.37);copper=mat('Oxidized machinery',(.22,.097,.047),.66,.55);black=mat('Worn seal rubber',(.013,.017,.021),.02,.78);amber=mat('Emergency filaments',(.65,.27,.018),em=(1.,.37,.06),energy=4.0);cyan=mat('Working telemetry',(.04,.36,.5),em=(.09,.69,1.),energy=3.0)
def box(name,pos,size,m,bev=0.,rot=(0,0,0)):
 bpy.ops.mesh.primitive_cube_add(size=1,location=pos);o=bpy.context.object;o.name=name;o.dimensions=size;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.rotation_euler=rot;o.data.materials.append(m)
 if bev:
  v=o.modifiers.new('Real machined bevel','BEVEL');v.width=bev;v.segments=2;v.affect='EDGES';o.modifiers.new('Normal weighting','WEIGHTED_NORMAL')
 return o
def tube(name,coords,r,m):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.resolution_u=6;c.bevel_depth=r;c.bevel_resolution=3;s=c.splines.new('POLY');s.points.add(len(coords)-1)
 for p,co in zip(s.points,coords):p.co=(*co,1)
 o=bpy.data.objects.new(name,c);S.collection.objects.link(o);o.data.materials.append(m);return o
def ring(name,pos,r,minor,m):
 bpy.ops.mesh.primitive_torus_add(location=pos,rotation=(math.pi/2,0,0),major_radius=r,minor_radius=minor,major_segments=80,minor_segments=10);o=bpy.context.object;o.name=name;o.data.materials.append(m);return o
def light(name,pos,target,power,color,size):
 d=bpy.data.lights.new(name,'AREA');d.energy=power;d.color=color;d.shape='DISK';d.size=size;o=bpy.data.objects.new(name,d);S.collection.objects.link(o);o.location=pos;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler();return o
# Actual Saqr geometry, not substitute stock imagery. Close camera emphasizes
# its engineering wear. Shader micro detail is exclusive to title key art.
bpy.ops.import_scene.gltf(filepath=str(root/'game/assets/characters/hero.glb'))
hero_objs=list(S.objects);roots=[o for o in hero_objs if o.parent is None]
for o in hero_objs:
 if o.animation_data:o.animation_data_clear()
for o in roots:
 o.location.x-=.72;o.location.y+=.15;o.rotation_mode='QUATERNION';o.rotation_quaternion=Quaternion((0,0,1),math.radians(155))@o.rotation_quaternion
for o in hero_objs:
 if o.type=='MESH':
  # Preserve the live character silhouette, but introduce real small bevels
  # at tight manufactured edges in the cinematic-only model.
  if len(o.data.polygons)>8:
   mod=o.modifiers.new('Title micro edge','BEVEL');mod.width=.004;mod.segments=2;mod.affect='EDGES'
  for m in o.data.materials:
   if not m or not m.use_nodes or m.get('title_detail'):continue
   m['title_detail']=True;n=m.node_tree.nodes;l=m.node_tree.links;p=next((x for x in n if x.type=='BSDF_PRINCIPLED'),None)
   if not p:continue
   noise=n.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=55.;noise.inputs['Detail'].default_value=3.3
   bump=n.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.22;bump.inputs['Distance'].default_value=.006;l.new(noise.outputs['Fac'],bump.inputs['Height']);l.new(bump.outputs['Normal'],p.inputs['Normal'])
 key=o.name.lower().replace('_','.')
 if key.startswith('head'):
  o.rotation_mode='QUATERNION';o.rotation_quaternion=o.rotation_quaternion@Quaternion((0,0,1),math.radians(12))
 if 'arm.r' in key and o.type=='EMPTY':
  o.rotation_mode='QUATERNION';o.rotation_quaternion=o.rotation_quaternion@Quaternion((1,0,0),math.radians(-22))
 if 'forearm.r' in key:
  o.rotation_mode='QUATERNION';o.rotation_quaternion=o.rotation_quaternion@Quaternion((1,0,0),math.radians(-16))
bpy.context.view_layer.update()
# Giant pressure aperture behind Saqr. Layered walls and free space create
# a real depth gradient; screen left stays mostly dark and calm for the menu.
box('Dark working deck',(0,0,-.10),(16,22,.20),steel,.04)
for i in range(-3,4):
 for j in range(-5,4):box('Worn service deck tile',(i*1.8,j*1.6,.015),(1.76,1.56,.03),rim if (i+j)%7==0 else steel,.012)
for x in [-3.1,2.8]:box('Industrial channel',(x,-1,.045),(.065,14,.035),amber,.005)
center=(-1.8,-6.7,2.95)
ring('Forged pressure ring outer',center,3.62,.22,rim);ring('Black gasket under ring',(center[0],center[1]+.14,center[2]),3.35,.13,black);ring('Damaged amber warning rim',(center[0],center[1]+.19,center[2]),3.38,.045,amber)
for i in range(18):
 a=i*math.tau/18
 o=box('Segmented seal clasp',(center[0]+3.70*math.cos(a),center[1]+.17,center[2]+3.70*math.sin(a)),(.40,.38,.25),copper,.025);o.rotation_euler.y=-a
 if i%4==0:box('Latch status',(o.location.x,o.location.y+.21,o.location.z),(.12,.045,.065),cyan,.007)
for x in [-5.4,2.8]:
 box('Industrial pressure column',(x,-4.5,2.45),(1.3,1.22,4.9),steel,.09);box('Pillar cladding',(x,-3.83,2.35),(.18,.12,3.35),copper,.025)
 for i in range(3):box('Surveillance slit',(x-.37,-3.72,1.1+i*.76),(.45,.06,.045),cyan,.003)
# Black left wall with relief and deliberately restrained warm indications.
box('Dark side hull',(3.8,-1.9,2.12),(2.6,.80,4.4),steel,.075)
for i in range(5):box('Ribbed hull joint',(3.4+i*.31,-1.47,1.9),(.044,.09,3.55),black,.004)
for i in range(5):
 z=3.7-i*.15;tube('Overhead bent utility conduit',[(2.1,-2.8,z),(.4,-4.7,z),(0,-6,z-.3),(-3.8,-7,z-.3)],.045,rim)
for i in range(5):tube('Hanging braided cable',[(2.5,-3.5,4.7),(2.2,-3.55,4.0),(2.1,-3.7,3.35-.2*i),(2.6,-4.1,3.2-.2*i)],.034,black)
for x,y,z in [(2.45,1.0,.58),(3.1,-.8,.9),(-2.6,-.9,.40)]:
 box('Service module',(x,y,z),(.65,.76,z*1.5),steel,.045);box('Service latch',(x,y+.39,z),(.43,.065,.12),copper,.015)
# A real procedural distant planet sphere behind the failing aperture.
planet=bpy.data.materials.new('Icy ocean exoplanet');planet.use_nodes=True;n=planet.node_tree.nodes;l=planet.node_tree.links;p=n['Principled BSDF'];p.inputs['Roughness'].default_value=.83;coord=n.new('ShaderNodeTexCoord');noise=n.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=3.7;noise.inputs['Detail'].default_value=6.;l.new(coord.outputs['Generated'],noise.inputs[0]);ramp=n.new('ShaderNodeValToRGB');ramp.color_ramp.elements[0].color=(.008,.024,.06,1);ramp.color_ramp.elements[1].color=(.26,.43,.56,1);ramp.color_ramp.elements.new(.48).color=(.015,.063,.10,1);l.new(noise.outputs['Fac'],ramp.inputs[0]);l.new(ramp.outputs['Color'],p.inputs['Base Color']);p.inputs['Emission Strength'].default_value=.34;l.new(ramp.outputs['Color'],p.inputs['Emission Color'])
bpy.ops.mesh.primitive_uv_sphere_add(segments=96,ring_count=48,radius=6.8,location=(-4.8,-18,5.1));obj=bpy.context.object;obj.name='Distant original ocean world';obj.data.materials.append(planet)
for poly in obj.data.polygons:poly.use_smooth=True
# Small drifting fragments beyond the aperture give tangible scale.
for i in range(20):
 x=rng.uniform(-7,4);y=rng.uniform(-14,-20);z=rng.uniform(-1,7);box('Drifting alloy fragment',(x,y,z),(rng.uniform(.07,.24),rng.uniform(.05,.4),rng.uniform(.05,.24)),rim,.01,(rng.random(),rng.random(),rng.random()))
world=bpy.data.worlds.new('Deep night beyond the ark');world.use_nodes=True;world.node_tree.nodes['Background'].inputs['Color'].default_value=(.008,.017,.038,1);world.node_tree.nodes['Background'].inputs['Strength'].default_value=.18;S.world=world
# Physically coherent face light and colder background; no arbitrary bloom.
light('Emergency grazing key',(-3.3,2.8,3.0),(-.95,.1,1.15),140,(1.,.58,.24),1.5)
light('Cold visor and shoulder fill',(1.0,3.3,2.3),(-.95,.1,1.2),65,(.30,.60,1.),2.6)
light('Danger rim',(-2.6,-1.7,2.7),(-.95,.1,1.1),330,(1.,.31,.095),1.65)
light('Atmospheric pressure window',(-4,-7,6),(-.95,.1,1.1),380,(.21,.51,1.),3.5)
light('Planet daylight',(-10,-15,10),(-4.8,-18,5.1),13000,(.54,.76,1.),7)
vol=bpy.data.materials.new('Restrained pressure fog');vol.use_nodes=True;n=vol.node_tree.nodes;n.clear();v=n.new('ShaderNodeVolumePrincipled');v.inputs['Density'].default_value=.0022;v.inputs['Color'].default_value=(.48,.57,.72,1);v.inputs['Anisotropy'].default_value=.38;m=n.new('ShaderNodeOutputMaterial');vol.node_tree.links.new(v.outputs['Volume'],m.inputs['Volume']);box('Thin cinematic pressure haze',(0,-2.5,2.1),(12,11,5.2),vol)
# Portrait close-up, strong negative space. The actual title UI is layered later.
d=bpy.data.cameras.new('Author title camera');cam=bpy.data.objects.new('Author title camera',d);S.collection.objects.link(cam);S.camera=cam;cam.location=(0,4.75,1.54);cam.rotation_euler=(Vector((.03,-.05,1.17))-cam.location).to_track_quat('-Z','Y').to_euler();d.lens=45;d.dof.use_dof=False
S.render.engine='CYCLES';S.cycles.samples=48;S.cycles.use_denoising=False;S.cycles.max_bounces=5;S.cycles.volume_bounces=1;S.render.resolution_x=1600;S.render.resolution_y=900;S.render.resolution_percentage=100;S.render.threads_mode='FIXED';S.render.threads=6
S.view_settings.view_transform='AgX';S.view_settings.exposure=-.35;S.view_settings.look='AgX - Medium High Contrast';S.render.image_settings.file_format='JPEG';S.render.image_settings.quality=94;S.render.filepath=str(out/'ScrapStorm-Reforge-Title-Candidate.jpg');bpy.ops.wm.save_as_mainfile(filepath=str(out/'ScrapStorm-Reforge-Title.blend'));bpy.ops.render.render(write_still=True);print('TITLE_REFORGE_RENDER',S.render.filepath)
