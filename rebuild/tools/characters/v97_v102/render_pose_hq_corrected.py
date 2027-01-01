"""Matched fixed-scale GLB studio comparison, actual Cycles render.
No generated-image substitution. Separate from game framebuffer tests."""
import bpy,os,sys
from mathutils import Vector
from pathlib import Path
root=Path(sys.argv[sys.argv.index('--')+1])
for name in (sys.argv[sys.argv.index('--')+2:] or ('base','new')):
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(root/name/'hero.glb'))
 s=bpy.context.scene
 for o in s.objects:
  if o.animation_data:
   o.animation_data.action=None
   for t in o.animation_data.nla_tracks:t.mute=True;t.is_solo=False
 bpy.context.view_layer.update()
 bpy.ops.mesh.primitive_plane_add(size=20,location=(0,0,-.008))
 floor=bpy.context.object;ma=bpy.data.materials.new('Slate studio ground');ma.use_nodes=True;m=ma.node_tree.nodes.get('Principled BSDF');m.inputs['Base Color'].default_value=(.029,.039,.05,1);m.inputs['Roughness'].default_value=.88;floor.data.materials.append(ma)
 s.world=bpy.data.worlds.new('Studio');s.world.use_nodes=True;bg=s.world.node_tree.nodes.get('Background');bg.inputs[0].default_value=(.08,.09,.12,1);bg.inputs[1].default_value=.55
 def aim(o,at):o.rotation_euler=(Vector(at)-o.location).to_track_quat('-Z','Y').to_euler()
 for title,loc,power,color,size in [('Warm key',(2,3.5,3.6),380,(1,.83,.69),3.0),('Cool fill',(-3,1,2),180,(.58,.78,1),2.6),('Rear rim',(-1.2,-3,3.1),470,(.80,.88,1),2.4)]:
  d=bpy.data.lights.new(title,'AREA');d.energy=power;d.color=color;d.shape='DISK';d.size=size;o=bpy.data.objects.new(title,d);s.collection.objects.link(o);o.location=loc;aim(o,(0,0,.95))
 d=bpy.data.cameras.new('Fixed metric portrait');d.type='ORTHO';d.ortho_scale=2.05;o=bpy.data.objects.new(d.name,d);s.collection.objects.link(o);s.camera=o
 s.render.engine='CYCLES';s.cycles.samples=32;s.cycles.use_denoising=False;s.render.resolution_x=540;s.render.resolution_y=700;s.render.resolution_percentage=100;s.view_settings.view_transform='AgX'
 for label,loc,at,scale in [("attack-hq",(2,5,1.5),(0,0,.89),2.15)]:
  if label=='attack-hq':
   for obj in s.objects:
    if obj.animation_data:
     obj.animation_data.action=None
     for t in obj.animation_data.nla_tracks:t.mute=t.name!='Attack';t.is_solo=t.name=='Attack'
   s.frame_set(12);bpy.context.view_layer.update();print("ACTUAL_ATTACK",name,tuple(bpy.data.objects["Arm.R"].rotation_quaternion))
  o.location=loc;aim(o,at);d.ortho_scale=scale;s.render.filepath=str(root/name/(label+'-corrected.png'));bpy.ops.render.render(write_still=True)

