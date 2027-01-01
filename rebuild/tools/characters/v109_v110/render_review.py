import bpy,sys
from pathlib import Path
from mathutils import Vector
a=sys.argv[sys.argv.index('--')+1:];p=Path(a[0]);prefix=Path(a[1]);bpy.ops.wm.open_mainfile(filepath=str(p.resolve()))
s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=14;s.cycles.use_denoising=False;s.render.resolution_x=480;s.render.resolution_y=640;s.render.resolution_percentage=100;cam=s.camera
views=[('front',0,(0,5,1.40),(0,0,.89),2.07),('quarter',0,(2.5,4.4,1.45),(0,0,.89),2.07),('head',0,(.95,4.5,1.75),(0,0,1.66),.45),('rear',0,(1.5,-5,1.45),(0,0,.89),2.07),('pose24',24,(2.5,4.4,1.45),(0,0,.89),2.07),('pose36',36,(2.5,4.4,1.45),(0,0,.89),2.07)]
if len(a)>2:views=[v for v in views if v[0] in a[2].split(',')]
for name,frame,loc,at,scale in views:
 s.frame_set(frame);cam.location=loc;cam.rotation_euler=(Vector(at)-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=scale;s.render.filepath=str(prefix.resolve())+'-'+name+'.png';bpy.context.view_layer.update();bpy.ops.render.render(write_still=True)
