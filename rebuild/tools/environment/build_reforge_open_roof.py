"""Original scene-linear Iron City's breached-roof reveal: eclipse above Asterion.
Uses shared primitive/material production utilities, not the Edge of Ship sky."""
import sys, pathlib, random, json
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
from build_reforge_hdri import *
# Stage a visual trial without mutating the production archive until accepted.
stage=os.environ.get("REFORGE_OPEN_OUTPUT","")
if stage:
 root_stage=pathlib.Path(stage)
 out=root_stage/'sources';game=root_stage/'runtime'
 out.mkdir(parents=True,exist_ok=True);game.mkdir(parents=True,exist_ok=True)
random.seed(17822)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for m in list(bpy.data.materials):bpy.data.materials.remove(m)
sky_world('04091b','141a35','040619',.20,space=True)
sun((30,100,120),'ddf2ff',4.0)
orbital=mat('weathered station dark alloy','45556f',.66,.55,grain=True)
gold=mat('titanium seam','a48667',.73,.39,grain=True)
light=mat('cold navigation signal','b7ecff',.1,.15,emit=12)
planet=mat('eclipsed remnant','263849',.12,.62,grain=True)
# The roof reveals a vast eclipse above and a ring structure cutting diagonally
# across the sky. Distinct from the blue gas giant at Edge of Ship.
sphere((0,95,172),(47,47,47),planet,64)
star=mat('eclipse corona','f7f2e4',.0,.2,emit=16)
sphere((2,125,224),(68,68,68),star,64)
for k in range(11):
 a=2*pi*k/11
 x=92*cos(a);z=119+92*sin(a);y=75+15*sin(a)
 box((x,y,z),(14,5,8),orbital,(.4,.35,-a),.65)
 tube((x,y,z),(92*cos(a+.36),75+15*sin(a+.36),119+92*sin(a+.36)),1.6,gold,.9,12)
 box((x,y-4,z),(8,.3,.4),light,(.4,.35,-a))
for k in range(140):
 a=random.uniform(0,2*pi);b=random.uniform(-.15,pi/2);r=340
 sphere((cos(a)*cos(b)*r,sin(a)*cos(b)*r,sin(b)*r),(.25,.25,.25),light,8)
for k in range(24):
 a=random.uniform(-1.2,1.2);h=random.uniform(72,155)
 box((random.uniform(-125,125),random.uniform(80,180),h),(random.uniform(2,9),random.uniform(8,18),random.uniform(.6,2.5)),orbital,(a,a*.7,a*.18),.2)
camd=bpy.data.cameras.new('equirectangular radiance probe');camd.type='PANO';camd.panorama_type='EQUIRECTANGULAR';camd.clip_end=1000
cam=bpy.data.objects.new('equirectangular radiance probe',camd);bpy.context.collection.objects.link(cam);cam.location=(0,0,2.2);cam.rotation_euler=(pi/2,0,0)
scene=bpy.context.scene;scene.camera=cam;scene.render.engine='CYCLES';scene.cycles.samples=32;scene.cycles.use_denoising=False;scene.cycles.max_bounces=4
scene.render.resolution_x=1536;scene.render.resolution_y=768;scene.render.resolution_percentage=100;scene.render.threads_mode='FIXED';scene.render.threads=4
scene.render.image_settings.file_format='OPEN_EXR';scene.render.image_settings.color_depth='16';scene.render.filepath=str(out/'iron_roof_open.exr')
bpy.ops.wm.save_as_mainfile(filepath=str(out/'iron_roof_open.blend'));bpy.ops.render.render(write_still=True)
img=bpy.data.images.load(scene.render.filepath,check_existing=False)
a=np.array(img.pixels[:],np.float32).reshape(img.size[1],img.size[0],4)[::-1,:,:3];a=np.roll(a,a.shape[1]//2,axis=1)
hdr_save(a,game/'iron_roof_open.hdr')
(out/'iron_roof_open.json').write_text(json.dumps({'name':'iron_roof_open','size':[1536,768],'samples':32,'max_radiance':float(a.max()),'fraction_pixels_above_1':float((a.max(2)>1).mean()),'objects':len(scene.objects)},indent=2))
rgb=a/(1+a);rgb=np.where(rgb<=.0031308,rgb*12.92,1.055*rgb**(1/2.4)-.055)
thumb=bpy.data.images.new('proof preview',width=a.shape[1],height=a.shape[0],alpha=True);rgba=np.concatenate((rgb,np.ones((*rgb.shape[:2],1),dtype=np.float32)),axis=2);thumb.pixels.foreach_set(rgba[::-1,:,:].ravel());thumb.filepath_raw=str(out/'iron_roof_open_proof.png');thumb.file_format='PNG';thumb.save()
print("ROOF_HDR",float(a.max()),flush=True)
