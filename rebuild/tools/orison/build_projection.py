"""Original projection LOD derived exclusively from ScrapStorm's original Saqr GLB.
Preserve existing articulated rigid node names, transforms and original animation tracks.
"""
import bpy,os,math
from pathlib import Path
source=Path(os.environ['PROJECTION_SOURCE']);out=Path(os.environ['PROJECTION_OUT']);out.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source))
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH'];mat=bpy.data.materials.new('CounterpartProjection');mat.use_nodes=True;bs=mat.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(.13,.62,.65,1);bs.inputs['Metallic'].default_value=.1;bs.inputs['Roughness'].default_value=.65

def tri(o):o.data.calc_loop_triangles();return len(o.data.loop_triangles)
def bounds(o):
 coords=[v.co for v in o.data.vertices];return [[min(v[i]for v in coords)for i in range(3)],[max(v[i]for v in coords)for i in range(3)]]
old_total=sum(tri(o) for o in meshes);result=[]
for ob in meshes:
 original=tri(ob);bb=bounds(ob);bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
 if original>48:
  ratio=min(1.0,max(.19,44/original));m=ob.modifiers.new('ProjectionLOD','DECIMATE');m.decimate_type='COLLAPSE';m.ratio=ratio;m.use_collapse_triangulate=True;bpy.ops.object.modifier_apply(modifier=m.name)
 newbb=bounds(ob)
 # Preserve the original physical silhouette bounds on each rigid component
 # despite decimation. The local node pivot and animation are unchanged.
 for v in ob.data.vertices:
  for i in range(3):
   span=newbb[1][i]-newbb[0][i];target=bb[1][i]-bb[0][i]
   if span>1e-7 and target>1e-7:v.co[i]=bb[0][i]+(v.co[i]-newbb[0][i])*target/span
 ob.data.materials.clear();ob.data.materials.append(mat)
 for poly in ob.data.polygons:poly.material_index=0
 result.append((ob.name,original,tri(ob)))
new_total=sum(r[2]for r in result);assert new_total<8000 and new_total<old_total*.40
# Export all original nodes and original imported animation actions.
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_yup=True,export_materials='EXPORT',export_animations=True,export_apply=True,export_normals=True)
print('PROJECTION_BUILD',old_total,new_total,len(meshes),result)
