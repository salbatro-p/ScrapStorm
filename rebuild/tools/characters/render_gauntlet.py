"""Render actual imported FPP model in studio and a matched near-camera framing."""
import bpy,os, math
from mathutils import Vector, Quaternion
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
ASSET=Path(os.environ.get("SCRAP_GAUNTLET_OUT",ROOT/"game/assets/characters"))/"hero_gauntlet.glb"
OUT=Path(os.environ.get("SCRAP_GAUNTLET_RENDER_OUT",ROOT/"docs/character-gauntlet-render"));OUT.mkdir(parents=True,exist_ok=True)
def aim(o,at):o.rotation_euler=(Vector(at)-o.location).to_track_quat('-Z','Y').to_euler()
def area(sc,name,loc,energy,color,size,at):
 d=bpy.data.lights.new(name,"AREA");d.energy=energy;d.color=color;d.shape="DISK";d.size=size;o=bpy.data.objects.new(name,d);sc.collection.objects.link(o);o.location=loc;aim(o,at)
def run():
 bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene
 bpy.ops.import_scene.gltf(filepath=str(ASSET))
 for o in sc.objects:
  if o.animation_data:o.animation_data_clear()
 bpy.context.view_layer.update()
 meshes=[o for o in sc.objects if o.type=="MESH"]
 vs=[o.matrix_world@Vector(c) for o in meshes for c in o.bound_box];lo=tuple(min(v[i] for v in vs) for i in range(3));hi=tuple(max(v[i] for v in vs) for i in range(3))
 print("GAUNTLET_SOURCE_BOUNDS_XYZ",lo,hi,flush=True)
 sc.world=bpy.data.worlds.new("Industrial neutral studio");sc.world.use_nodes=True
 bg=sc.world.node_tree.nodes.get("Background");bg.inputs["Color"].default_value=(.065,.086,.115,1);bg.inputs["Strength"].default_value=.55
 target=(0,.31,.015)
 area(sc,"Warm high key",(.55,-.35,.90),30,(1,.87,.72),.65,target)
 area(sc,"Cool side key",(-.6,.30,.75),22,(.64,.83,1),.7,target)
 area(sc,"Metal rim",(0,.9,.75),29,(.67,.81,1),.55,target)
 # stage floor sits below actual gauntlet; close portrait.
 bpy.ops.mesh.primitive_plane_add(size=30,location=(0,0,-.145));floor=bpy.context.object
 mat=bpy.data.materials.new("Matte charcoal surface");mat.use_nodes=True;p=mat.node_tree.nodes.get("Principled BSDF");p.inputs["Base Color"].default_value=(.028,.043,.055,1);p.inputs["Roughness"].default_value=.86;floor.data.materials.append(mat)
 cam=bpy.data.cameras.new("Studio camera");obj=bpy.data.objects.new("Camera",cam);sc.collection.objects.link(obj);sc.camera=obj
 sc.render.engine='CYCLES';sc.cycles.samples=96;sc.cycles.use_denoising=False;sc.cycles.device="CPU"
 sc.view_settings.view_transform="AgX";sc.view_settings.look="AgX - Medium High Contrast";sc.render.image_settings.file_format='PNG'
 cam.type="ORTHO";cam.ortho_scale=.84;obj.location=(-.78,-.43,.91);aim(obj,target)
 sc.render.resolution_x=850;sc.render.resolution_y=850;sc.render.resolution_percentage=100
 sc.render.filepath=str(OUT/"gauntlet-studio.png");bpy.ops.render.render(write_still=True)
 # Top/side close perspective to inspect the hand, lens, plating contour and back cuff.
 cam.type="ORTHO";cam.ortho_scale=.75;obj.location=(.67,.73,.65);aim(obj,(0,.33,.025))
 sc.render.filepath=str(OUT/"gauntlet-hand.png");bpy.ops.render.render(write_still=True)
 # Simulated camera local frame; equivalent camera gear offset in Godot: 
 # x=.29 y=-.28 z=-.43. Rear of arm at the origin, hand extends forward.
 # Rotate complete gauntlet inward by ~0.14rad around Y-up in Godot
 # (around Z-up in Blender); no nonlinear camera postprocess.
 roots=[o for o in sc.objects if o.parent is None and o.name.startswith("hero_gauntlet")]
 for o in roots:o.rotation_euler.z=.14
 floor.location.z=-.26
 cam.type='PERSP';cam.lens=27.;cam.sensor_width=36.;obj.location=(-.29,-.43,.28);aim(obj,(-.29,5,.28))
 sc.render.resolution_x=1280;sc.render.resolution_y=720
 sc.render.filepath=str(OUT/"gauntlet-camera-frame.png");bpy.ops.render.render(write_still=True)
 print("GAUNTLET_RENDER_COMPLETE",OUT,flush=True)
run()
