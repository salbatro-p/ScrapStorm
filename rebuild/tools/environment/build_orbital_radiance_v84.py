"""Original scene-linear orbital radiance witness, Blender 4.3/Cycles.
No downloaded imagery. Output proof and editable source outside runtime tree.
"""
import bpy, math, random, pathlib, numpy as np, sys, os
from mathutils import Vector
sys.path.insert(0,str(pathlib.Path(__file__).parent))
from build_reforge_hdri import hdr_save
base=pathlib.Path(__file__).resolve().parents[2]
out=pathlib.Path(os.environ.get("ORBITAL_RADIANCE_OUTPUT","/tmp/ssqa/orbital-radiance"))
out.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene
w=bpy.data.worlds.new("Orbital night, clouded galactic disk and sun");scene.world=w;w.use_nodes=True
n=w.node_tree.nodes;l=w.node_tree.links;n.clear()
def mathnode(op,a,b=None):
 x=n.new('ShaderNodeMath');x.operation=op
 for idx,v in enumerate([a,b]):
  if v is None:continue
  if hasattr(v,'node'):l.new(v,x.inputs[idx])
  else:x.inputs[idx].default_value=v
 return x.outputs[0]
def scale_color(c,fac):
 m=n.new('ShaderNodeVectorMath');m.operation='SCALE';m.inputs[0].default_value=c;l.new(fac,m.inputs['Scale']);return m.outputs[0]
def add(a,b):
 m=n.new('ShaderNodeVectorMath');m.operation='ADD';l.new(a,m.inputs[0]);l.new(b,m.inputs[1]);return m.outputs[0]
def dot(v,c):
 m=n.new('ShaderNodeVectorMath');m.operation='DOT_PRODUCT';l.new(v,m.inputs[0]);m.inputs[1].default_value=c;return m.outputs['Value']
def remap(a,lo,hi,o0,o1):
 m=n.new('ShaderNodeMapRange');m.clamp=True;m.interpolation_type='SMOOTHSTEP';l.new(a,m.inputs['Value'])
 for k,v in [('From Min',lo),('From Max',hi),('To Min',o0),('To Max',o1)]:m.inputs[k].default_value=v
 return m.outputs[0]
v=n.new('ShaderNodeTexCoord').outputs['Normal']
noise=n.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=4.3;noise.inputs['Detail'].default_value=5.;noise.inputs['Roughness'].default_value=.68;l.new(v,noise.inputs['Vector'])
band=mathnode('ABSOLUTE',dot(v,(.45,.32,.834)))
cloud=mathnode('MULTIPLY',remap(band,.03,.40,1,0),remap(noise.outputs['Fac'],.43,.76,.12,1))
dust=scale_color((.075,.12,.20),mathnode('MULTIPLY',cloud,.78))
warm=scale_color((.12,.075,.048),mathnode('MULTIPLY',cloud,remap(noise.outputs['Fac'],.56,.78,0,.32)))
sky=add(dust,warm)
for s,threshold,brightness,tint in [(48,.054,.72,(.75,.86,1.)),(97,.042,.88,(1.,.83,.65)),(17,.026,2.8,(.94,.96,1.))]:
 star=n.new('ShaderNodeTexVoronoi');star.distance='EUCLIDEAN';star.feature='F1';star.inputs['Scale'].default_value=s;l.new(v,star.inputs['Vector'])
 amount=remap(star.outputs['Distance'],threshold*.25,threshold,brightness,0)
 sky=add(sky,scale_color(tint,amount))
sun_dir=Vector((-0.72,-.48,.50)).normalized()
d=dot(v,sun_dir)
core=remap(d,.99975,.99994,0,24.)
halo=remap(d,.983,.99985,0,.65)
sky=add(sky,scale_color((1.,.73,.48),mathnode('ADD',core,halo)))
bg=n.new('ShaderNodeBackground');l.new(sky,bg.inputs['Color']);bg.inputs['Strength'].default_value=1.
output=n.new('ShaderNodeOutputWorld');l.new(bg.outputs['Background'],output.inputs['Surface'])
# Far, small rock moon: one actual solid object outside play area,
# lit with a directional source. Its surface is original procedural geology.
m=bpy.data.materials.new('Dust moon');m.use_nodes=True;p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.93
nn=m.node_tree.nodes;ll=m.node_tree.links;no=nn.new('ShaderNodeTexNoise');no.inputs['Scale'].default_value=8;no.inputs['Detail'].default_value=6
r=nn.new('ShaderNodeValToRGB');r.color_ramp.elements[0].color=(.033,.046,.052,1);r.color_ramp.elements[1].color=(.23,.30,.32,1);ll.new(no.outputs['Fac'],r.inputs[0]);ll.new(r.outputs['Color'],p.inputs['Base Color'])
bu=nn.new('ShaderNodeBump');bu.inputs['Strength'].default_value=.32;bu.inputs['Distance'].default_value=1.4;ll.new(no.outputs['Fac'],bu.inputs['Height']);ll.new(bu.outputs[0],p.inputs['Normal'])
bpy.ops.mesh.primitive_uv_sphere_add(segments=64,ring_count=32,radius=16,location=(-170,200,72));o=bpy.context.object;o.name='Distant uninhabited moon';o.data.materials.append(m)
for f in o.data.polygons:f.use_smooth=True
light=bpy.data.lights.new('Solar directional witness','SUN');light.energy=3.2;light.angle=.009;light.color=(1.,.80,.60);ob=bpy.data.objects.new('Solar directional witness',light);scene.collection.objects.link(ob);ob.rotation_euler=((-sun_dir).to_track_quat('-Z','Y')).to_euler()
camd=bpy.data.cameras.new('Radiance probe');camd.type='PANO';camd.panorama_type='EQUIRECTANGULAR';camd.clip_end=1000
cam=bpy.data.objects.new('Radiance probe',camd);scene.collection.objects.link(cam);cam.location=(0,0,2.2);cam.rotation_euler=(math.pi/2,0,0);scene.camera=cam
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.cycles.max_bounces=2
scene.render.resolution_x=1536;scene.render.resolution_y=768;scene.render.resolution_percentage=100;scene.render.threads_mode='FIXED';scene.render.threads=6
scene.render.image_settings.file_format='OPEN_EXR';scene.render.image_settings.color_depth='16';scene.render.filepath=str(out/'orbit.exr')
bpy.ops.wm.save_as_mainfile(filepath=str(out/'orbit.blend'));bpy.ops.render.render(write_still=True)
img=bpy.data.images.load(scene.render.filepath,check_existing=False);width,height=img.size
a=np.array(img.pixels[:],np.float32).reshape(height,width,4)[::-1,:,:3].copy();a=np.roll(a,width//2,axis=1)
def down(a,n,axis):
 a=np.moveaxis(a,axis,0);r=a.shape[0]/n;z=np.zeros((n,*a.shape[1:]),np.float32)
 for i in range(n):
  left=i*r;right=(i+1)*r
  for j in range(int(left),min(a.shape[0],math.ceil(right))):z[i]+=a[j]*(max(0,min(right,j+1)-max(left,j))/r)
 return np.moveaxis(z,0,axis)
hdr_save(a,out/'edge_of_ship.hdr');hdr_save(down(down(a,1024,1),512,0),out/'edge_of_ship_performance.hdr')
print('ORBIT_RADIANCE',{'max':float(a.max()),'above_one':float((a.max(2)>1).mean()),'shape':a.shape},flush=True)
