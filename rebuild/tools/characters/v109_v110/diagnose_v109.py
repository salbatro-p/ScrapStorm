import bpy,json,numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
P=Path(__file__).parent;bpy.ops.wm.open_mainfile(filepath=str(P/'v109-semantic-rescue-helmet.blend'))
s=bpy.context.scene;s.frame_set(0);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get()
def tree(o):
 ev=o.evaluated_get(dep);me=ev.to_mesh();V=np.array([ev.matrix_world@v.co for v in me.vertices]);F=[tuple(p.vertices)for p in me.polygons];t=BVHTree.FromPolygons([Vector(v)for v in V],F);ev.to_mesh_clear();return t,V,F
skin=bpy.data.objects['Saqr V100 original identity over licensed base'];T,VS,FS=tree(skin)
out={}
for n in ['V109 forged rescue helmet crown and face','V109 semantic thigh shell L','V109 semantic thigh shell R']:
 t,V,F=tree(bpy.data.objects[n]);pairs=t.overlap(T)
 p=np.array([V[list(F[i])].mean(axis=0)for i,j in pairs]);q=np.array([VS[list(FS[j])].mean(axis=0)for i,j in pairs])
 if len(p):
  out[n]={'count':len(p),'shell_min':p.min(0).tolist(),'shell_max':p.max(0).tolist(),'skin_min':q.min(0).tolist(),'skin_max':q.max(0).tolist(),'shell_q':np.quantile(p,[.05,.5,.95],axis=0).tolist()}
print(json.dumps(out,indent=2));(P/'v109-overlap-locality.json').write_text(json.dumps(out,indent=2))
