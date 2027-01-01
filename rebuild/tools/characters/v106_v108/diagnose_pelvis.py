import bpy,numpy as np
from pathlib import Path
from mathutils.bvhtree import BVHTree
P=Path(__file__).parent;bpy.ops.wm.open_mainfile(filepath=str(P/'v106-rescue-panels.blend'))
s=bpy.context.scene;o=bpy.data.objects['V106 pelvic shell front'];skin=bpy.data.objects['Saqr V100 original identity over licensed base']
def tree(o,dep):
 e=o.evaluated_get(dep);m=e.to_mesh();v=[e.matrix_world@v.co for v in m.vertices];f=[tuple(p.vertices)for p in m.polygons];t=BVHTree.FromPolygons(v,f);e.to_mesh_clear();return t,v,f
for frame in [0,36]:
 s.frame_set(frame);bpy.context.view_layer.update();d=bpy.context.evaluated_depsgraph_get();b,v,f=tree(o,d);sb,_,_=tree(skin,d);pairs=b.overlap(sb);positions=[]
 for pi,qi in pairs:
  p=sum([v[j] for j in f[pi]],v[0]*0)/len(f[pi]);local=o.matrix_world.inverted()@p;positions.append(tuple(local))
 if positions:
  x=np.array(positions);print(frame,len(pairs),x.min(0),x.max(0),np.percentile(x,[10,50,90],axis=0))
