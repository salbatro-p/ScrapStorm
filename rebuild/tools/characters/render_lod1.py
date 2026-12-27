"""Matched perspective renders of actual V2/LOD1 glTF at fixed 12m gameplay distance."""
import bpy, os, math, json
from mathutils import Vector
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
NEAR=ROOT/'game/assets/characters'
LOD=Path(os.environ.get('SCRAP_LOD_OUT',NEAR/'lod1'))
OUT=Path(os.environ.get('SCRAP_LOD_RENDER_OUT',ROOT/'docs/character-lod1-renders'))
OUT.mkdir(parents=True,exist_ok=True)
NAMES='patrol erased beast rust silence zero captain'.split()
hdata=json.loads((ROOT/'docs/character-metrics.json').read_text())['actors']
H={a['name']:a for a in hdata}
ANGLES={'front':math.radians(25),'side':math.radians(102)}
names=os.environ.get("SCRAP_LOD_RENDER_ACTORS",','.join(NAMES)).split(',')
def aim(o,point):o.rotation_euler=(Vector(point)-o.location).to_track_quat('-Z','Y').to_euler()
def area(sc,name,loc,energy,color,size,at):
 d=bpy.data.lights.new(name,'AREA');d.energy=energy;d.color=color;d.shape='DISK';d.size=size
 o=bpy.data.objects.new(name,d);sc.collection.objects.link(o);o.location=loc;aim(o,at)
def render(name,label,directory):
 bpy.ops.wm.read_factory_settings(use_empty=True)
 sc=bpy.context.scene;bpy.ops.import_scene.gltf(filepath=str(directory/(name+'.glb')))
 for o in sc.objects:
  if o.animation_data:o.animation_data_clear()
 bpy.context.view_layer.update()
 # Camera is locked to near asset rest AABB centre for each matched pair.
 v=H[name];lo=v['minimum_xyz_m'];hi=v['maximum_xyz_m'];ctr=Vector(((lo[0]+hi[0])/2,-(lo[2]+hi[2])/2,(lo[1]+hi[1])/2))
 h=hi[1]-lo[1]
 sc.world=bpy.data.worlds.new("Neutral environment");sc.world.use_nodes=True
 bg=sc.world.node_tree.nodes.get('Background');bg.inputs['Color'].default_value=(.11,.14,.18,1);bg.inputs['Strength'].default_value=.55
 area(sc,'Key',ctr+Vector((-3,4,4)),620,(1,.87,.71),4.0,ctr)
 area(sc,'Fill',ctr+Vector((4,3,2.5)),300,(.62,.78,1),3,ctr)
 area(sc,'Rim',ctr+Vector((-1,-4,4)),470,(.72,.82,1),2.5,ctr)
 cam=bpy.data.cameras.new("Matched gameplay perspective");cam.type='PERSP';cam.lens=27.;cam.sensor_width=36.
 camera=bpy.data.objects.new("Camera",cam);sc.collection.objects.link(camera);sc.camera=camera
 sc.render.engine='CYCLES';sc.cycles.samples=32;sc.cycles.use_denoising=False;sc.cycles.device='CPU'
 sc.render.film_transparent=True;sc.render.resolution_x=960;sc.render.resolution_y=540;sc.render.resolution_percentage=100
 sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
 sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA'
 for ang_name,ang in ANGLES.items():
  # view distance 12m to the center, +Y front in Blender coordinates, yaw angle fixed.
  pitch=math.radians(7)
  camera.location=ctr+Vector((math.sin(ang)*math.cos(pitch),math.cos(ang)*math.cos(pitch),math.sin(pitch)))*12.
  aim(camera,ctr)
  sc.render.filepath=str(OUT/f"{name}-{ang_name}-{label}.png")
  bpy.ops.render.render(write_still=True)
  print('LOD_DISTANCE_RENDER',name,ang_name,label,flush=True)
for n in names:
 for label,d in [('near',NEAR),('lod1',LOD)]:render(n,label,d)
