import bpy, math,sys
from mathutils import Vector
from pathlib import Path
P=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(P/'humanoid-robot-in-t-pose.glb'))
o=[x for x in bpy.context.scene.objects if x.type=='MESH'][0];o.location.z=.952
s=bpy.context.scene
world=bpy.data.worlds.new('Studio');s.world=world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.08,.09,.12,1);world.node_tree.nodes['Background'].inputs[1].default_value=.55
def aim(o,at):o.rotation_euler=(Vector(at)-o.location).to_track_quat('-Z','Y').to_euler()
for title,loc,power,color,size in [('Warm key',(2,3.5,3.6),380,(1,.83,.69),3.0),('Cool fill',(-3,1,2),180,(.58,.78,1),2.6),('Rear rim',(-1.2,-3,3.1),470,(.80,.88,1),2.4)]:
 d=bpy.data.lights.new(title,'AREA');d.energy=power;d.color=color;d.shape='DISK';d.size=size;l=bpy.data.objects.new(title,d);s.collection.objects.link(l);l.location=loc;aim(l,(0,0,.95))
d=bpy.data.cameras.new('Fixed portrait');d.type='ORTHO';d.ortho_scale=2.1;c=bpy.data.objects.new(d.name,d);s.collection.objects.link(c);s.camera=c
s.render.engine='CYCLES';s.cycles.samples=24;s.cycles.use_denoising=False;s.render.resolution_x=540;s.render.resolution_y=700;s.render.resolution_percentage=100;s.view_settings.view_transform='AgX'
for label,loc,at,scale in [('source-positive',(0,5,1.4),(0,0,.95),2.1),('source-negative',(0,-5,1.4),(0,0,.95),2.1),('source-close',(1.5,4,2.05),(0,0,1.71),.55)]:
 c.location=loc;aim(c,at);d.ortho_scale=scale;s.render.filepath=str(P/(label+'.png'));bpy.ops.render.render(write_still=True)
