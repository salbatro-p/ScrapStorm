# Actual GLB render cards for geometry/material/scale review. Blender 4.3.
import bpy,sys,os,math
from mathutils import Vector
from pathlib import Path
ASSETS=Path(os.environ.get("SCRAP_CHARACTER_OUT",Path(__file__).resolve().parents[2]/"game/assets/characters"))
OUT=Path(os.environ.get("SCRAP_RENDER_OUT",Path(__file__).resolve().parents[2]/"docs/character-render"))
OUT.mkdir(parents=True,exist_ok=True)
def aim(o,at):o.rotation_euler=(Vector(at)-o.location).to_track_quat('-Z','Y').to_euler()
def area(name,loc,energy,color,size,at):
    d=bpy.data.lights.new(name,'AREA');d.energy=energy;d.color=color;d.shape='DISK';d.size=size
    o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o);o.location=loc;aim(o,at)
    return o
def render(asset):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=str(asset))
    objs=[o for o in sc.objects if o.type=='MESH']
    # neutral rest, then freeze; animation validation handled separately
    for o in sc.objects:
        if o.animation_data:
            o.animation_data_clear()
    bpy.context.view_layer.update()
    vs=[o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    minx,maxx=min(v.x for v in vs),max(v.x for v in vs)
    miny,maxy=min(v.y for v in vs),max(v.y for v in vs)
    minz,maxz=min(v.z for v in vs),max(v.z for v in vs)
    print('RENDER_BOUNDS',asset.stem,minx,maxx,miny,maxy,minz,maxz,flush=True)
    width=maxx-minx;depth=maxy-miny;height=maxz-minz
    scale=1.8/max(height,width*1.12,depth*.9)
    roots=[o for o in sc.objects if o.parent is None]
    for o in roots:
        o.scale*=scale;o.location.z-=minz*scale
    bpy.context.view_layer.update()
    # stage with neutral studio grey material for true visual assessment
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.01))
    floor=bpy.context.object;mat=bpy.data.materials.new('Matte stage');mat.use_nodes=True
    h=mat.node_tree.nodes.get('Principled BSDF');h.inputs['Base Color'].default_value=(.045,.058,.071,1);h.inputs['Roughness'].default_value=.92;floor.data.materials.append(mat)
    sc.world=bpy.data.worlds.new('Studio');sc.world.use_nodes=True
    sc.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.075,.085,.11,1)
    sc.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.45
    target=(0,0,max(.34,height*scale*.52))
    area('Warm high key',(2.6,3.5,4.8),420,(1,.87,.71),4.0,target)
    area('Soft icy fill',(-3,1.5,2.6),230,(.61,.79,1),3.0,target)
    area('Dorsal edge',(-1.3,-3.1,4),530,(.69,.81,1),2.5,target)
    camera=bpy.data.cameras.new('Orthographic studio');camera.type='ORTHO';camera.ortho_scale=2.34
    o=bpy.data.objects.new('Camera',camera);sc.collection.objects.link(o);sc.camera=o
    # mostly frontal view, slight horizon above eye; uniform framing and shadows
    o.location=(-2.85,5.5,target[2]+1.2);aim(o,target)
    sc.render.engine='CYCLES';sc.cycles.samples=96;sc.cycles.use_denoising=False;sc.cycles.device='CPU'
    sc.render.resolution_x=420;sc.render.resolution_y=500;sc.render.resolution_percentage=100
    sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
    sc.render.image_settings.file_format='PNG';sc.render.filepath=str(OUT/(asset.stem+'.png'))
    bpy.ops.render.render(write_still=True)
    print('CARD_READY',asset.stem,flush=True)
    if os.environ.get("SCRAP_CLOSEUPS")=="1":
        # Chest/head close-ups: enough pixels to evaluate each individual design.
        # Normalize actor height but preserve natural silhouette/rig positions.
        h=height*scale
        if asset.stem in ("zez","patrol","beast"): close=(0,0,h*.57); camera.ortho_scale=max(.75,h*1.05,max(width,depth)*scale*.97)
        else: close=(0,0,h*.785);camera.ortho_scale=max(.88,h*.61)
        o.location=(-1.90,5.8,close[2]+.40);aim(o,close)
        sc.render.resolution_x=640;sc.render.resolution_y=640
        sc.cycles.samples=112
        sc.render.filepath=str(OUT/(asset.stem+"-close.png"));bpy.ops.render.render(write_still=True)
        print('CLOSEUP_READY',asset.stem,flush=True)
for name in os.environ.get('SCRAP_RENDER_ACTORS','hero,nora,zez,patrol,erased,beast,rust,silence,zero,captain').split(','):
    render(ASSETS/(name+'.glb'))
