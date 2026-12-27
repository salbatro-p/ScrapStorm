"""Original title key art built from the actual gameplay hero GLB.
No borrowed image or model. This is a cinematic render, not a gameplay capture."""
import math, random, bpy
from pathlib import Path
from mathutils import Vector, Quaternion
R=Path(__file__).resolve().parents[2]
random.seed(912)
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene
def mat(name,color,metal=0,rough=.5,emission=None,energy=1):
    m=bpy.data.materials.new(name);m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF");p.inputs["Base Color"].default_value=(*color,1)
    p.inputs["Metallic"].default_value=metal;p.inputs["Roughness"].default_value=rough
    if emission:p.inputs["Emission Color"].default_value=(*emission,1);p.inputs["Emission Strength"].default_value=energy
    return m
dark=mat("Asterion • blue-black brushed hull",(.052,.085,.115),.72,.48)
steel=mat("Pressure plates",(.13,.18,.20),.67,.43)
rust=mat("Oxidized red copper",(.28,.115,.068),.68,.53)
rubber=mat("Dark gasket",(.012,.019,.022),.05,.85)
amber=mat("Emergency signal",(.61,.24,.032),.16,.45,(1,.37,.045),5.0)
teal=mat("Diagnostic light",(.03,.28,.29),.12,.4,(.045,.81,.89),3.0)
# Procedural metal micrograin: controlled, no external photos.
for m in (dark,steel,rust):
    n=m.node_tree.nodes;l=m.node_tree.links
    tex=n.new("ShaderNodeTexNoise");tex.inputs["Scale"].default_value=43;tex.inputs["Detail"].default_value=2
    bump=n.new("ShaderNodeBump");bump.inputs["Strength"].default_value=.18;bump.inputs["Distance"].default_value=.045
    l.new(tex.outputs["Fac"],bump.inputs["Height"]);l.new(bump.outputs["Normal"],n.get("Principled BSDF").inputs["Normal"])
def box(name,loc,size,material,bevel=.03,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.rotation_euler=rot
    o.data.materials.append(material)
    if bevel:
        mod=o.modifiers.new("Machined edge","BEVEL");mod.width=bevel;mod.segments=2
        mod=o.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
    return o
def torus(name,loc,major,minor,material,rot=(math.pi/2,0,0)):
    bpy.ops.mesh.primitive_torus_add(location=loc,rotation=rot,major_radius=major,minor_radius=minor,major_segments=64,minor_segments=10)
    o=bpy.context.object;o.name=name;o.data.materials.append(material);return o
def light(name,kind,loc,power,color,size=3,target=(0,0,1)):
    d=bpy.data.lights.new(name,kind);d.energy=power;d.color=color
    if kind=="AREA":d.shape="DISK";d.size=size
    if kind=="POINT":d.shadow_soft_size=size
    o=bpy.data.objects.new(name,d);S.collection.objects.link(o);o.location=loc
    o.rotation_euler=(Vector(target)-o.location).to_track_quat("-Z","Y").to_euler();return o

# Real model; preserve original file.
bpy.ops.import_scene.gltf(filepath=str(R/"game/assets/characters/hero.glb"))
roots=[o for o in S.objects if o.parent is None]
for o in S.objects:
    if o.animation_data:o.animation_data_clear()
for o in roots:
    o.location.x-=1.18;o.location.y-=.02;o.rotation_mode="QUATERNION";o.rotation_quaternion=Quaternion((0,0,1),math.radians(-22))@o.rotation_quaternion
bpy.context.view_layer.update()
# Asymmetric pose in this render only, not runtime animation.
for o in S.objects:
    key=o.name.lower().replace("_",".")
    if key.startswith("head"):
        o.rotation_mode="QUATERNION";o.rotation_quaternion=o.rotation_quaternion@Quaternion((0,0,1),math.radians(-10))
    if "arm.r" in key and o.type=="EMPTY":
        o.rotation_mode="QUATERNION";o.rotation_quaternion=o.rotation_quaternion@Quaternion((1,0,0),math.radians(-41))
    if "arm.l" in key and o.type=="EMPTY":
        o.rotation_mode="QUATERNION";o.rotation_quaternion=o.rotation_quaternion@Quaternion((1,0,0),math.radians(11))

    if key.startswith("forearm.r"):
        o.rotation_mode="QUATERNION";o.rotation_quaternion=o.rotation_quaternion@Quaternion((1,0,0),math.radians(-26))
    if key.startswith("torso"):
        o.rotation_mode="QUATERNION";o.rotation_quaternion=o.rotation_quaternion@Quaternion((0,0,1),math.radians(-7))
bpy.context.view_layer.update()
hand=bpy.data.objects.get("Hand.R")
if hand:
    tip=hand.matrix_world.translation
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,radius=.029,location=tip+Vector((0,.09,0)))
    bpy.context.object.name="Contained last spark";bpy.context.object.data.materials.append(amber)
    light("Spark light","POINT",tip+Vector((0,.11,0)),11,(1,.55,.18),.08)
# Industrial stage, large-scale hatch and layered framing from the new Iron City identity.
box("Dark floor",(0,0,-.07),(22,24,.14),dark,.02)
for i in range(-8,9):
    for j in range(-7,5):
        box("Offset floor plate",(i*1.2,j*1.05,.012),(1.172,1.018,.025),steel if (i+j)%6==0 else dark,.006)
for x in (-2.5,2.1):
    box("Warning guide",(x,0,.038),(.032,12,.016),amber,.0)
gate=(-.72,-5.1,1.68)
box("Containment wall",(0,-5.24,1.7),(17,.40,6.2),dark,.06)
torus("Hatch outer mechanical ring",gate,1.5,.14,steel)
torus("Hatch amber ring",(gate[0],gate[1]+.12,gate[2]),1.34,.035,amber)
torus("Hatch diagnostic ring",(gate[0],gate[1]+.08,gate[2]),1.13,.025,teal)
for k in range(10):
    t=k*math.tau/10
    o=box("Radial clamp",(gate[0]+1.59*math.cos(t),gate[1]+.22,gate[2]+1.59*math.sin(t)),(.29,.32,.18),rust,.025)
    o.rotation_euler.y=-t
for i,x in enumerate((-4.3,-2.8,.9,3.8,5.6)):
    box("Pressure pylon",(x,-2.9,1.65),(.49,.65,3.3),steel,.065)
    box("Side cap",(x,-2.54,1.7),(.13,.07,1.48),rust,.015)
    if i%2==0:box("Auxiliary light",(x,-2.48,1.86),(.035,.035,.82),teal,.0)
for i in range(5):
    box("Hull ceiling girder",(0,-4+i*1.5,3.80),(15,.36,.34),dark,.045)
    box("Emergency ceiling strip",(-1.0,-4+i*1.5,3.61),(3.8,.055,.035),amber,.004)
# Foreground service equipment on dark left, but keep room for text.
for x,y,w in [(2.8,-1.0,1.1),(3.9,1.7,0.9),(-3.2,-1.6,.8)]:
    box("Salvage module",(x,y,.36),(w,.75,.72),dark,.08)
    box("Latch",(x,y+.39,.43),(w*.55,.035,.10),rust,.01)
    box("Status",(x,y+.42,.5),(w*.32,.018,.035),teal,.0)

# Atmosphere, gentle haze, and rim light not arbitrary emission overload.
S.world=bpy.data.worlds.new("Night hull");S.world.use_nodes=True;S.world.node_tree.nodes.get("Background").inputs["Color"].default_value=(.022,.038,.07,1);S.world.node_tree.nodes.get("Background").inputs["Strength"].default_value=.33
light("Warm key","AREA",(-3.3,4,3.5),310,(1,.73,.45),2.3,(-1.2,0,1.15))
light("Cold shoulder fill","AREA",(1.0,2.8,2.4),185,(.31,.63,1),3.1,(-1.2,0,1))
light("Orange rim","AREA",(-2.4,-1.4,2.8),670,(1,.42,.14),2,(-1.2,0,1))
light("Hatch glow","POINT",(-1.4,-4.3,1.8),160,(1,.37,.07),.5)
light("Depth blue","AREA",(3.6,-2.4,2.6),155,(.17,.42,.85),3,(1,-2.0,1))
# Camera from positive Y (hero faces +Y after Blender GLB import).
d=bpy.data.cameras.new("Title camera");o=bpy.data.objects.new("Title camera",d);S.collection.objects.link(o);S.camera=o
o.location=(.0,6.1,1.35);o.rotation_euler=(Vector((.0,-.05,1.14))-o.location).to_track_quat("-Z","Y").to_euler();d.type="PERSP";d.lens=52
S.render.engine="CYCLES";S.cycles.device="CPU";S.cycles.samples=192;S.cycles.use_denoising=False
S.render.resolution_x=1600;S.render.resolution_y=900;S.render.resolution_percentage=100
S.view_settings.view_transform="AgX";S.view_settings.look="AgX - Medium High Contrast"
S.use_nodes=True
tree=S.node_tree;tree.nodes.clear();r=tree.nodes.new("CompositorNodeRLayers");gl=tree.nodes.new("CompositorNodeGlare");gl.glare_type="FOG_GLOW";gl.quality="HIGH";gl.threshold=1.7;gl.size=7;o=tree.nodes.new("CompositorNodeComposite");tree.links.new(r.outputs["Image"],gl.inputs["Image"]);tree.links.new(gl.outputs["Image"],o.inputs["Image"])
S.render.image_settings.file_format="JPEG";S.render.image_settings.quality=91
S.render.filepath=str(R/"game/assets/ui/title_art.jpg")
bpy.ops.render.render(write_still=True)
print("TITLE_RENDER_READY",S.render.filepath,flush=True)
