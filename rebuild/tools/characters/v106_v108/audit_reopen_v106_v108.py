"""Reopen actual native candidates and check unchanged V105 continuous lining and action."""
import bpy,numpy as np,json,hashlib
from pathlib import Path
P=Path(__file__).parent
rows=[]
def arrhash(a):return hashlib.sha256(np.asarray(a).tobytes()).hexdigest()
for tag,path in [('v105',P/'replay/scrap-v103/v105-native-fitted-shell.blend'),('v106',P/'v106-rescue-panels.blend'),('v107',P/'v107-shoulders-pelvis.blend'),('v108',P/'v108-fitted-collar-thighs.blend')]:
 bpy.ops.wm.open_mainfile(filepath=str(path));s=bpy.context.scene;s.frame_set(0)
 arm=bpy.data.objects['V102 native body study rig'];o=bpy.data.objects['Saqr V100 original identity over licensed base']
 v=np.array([x.co[:]for x in o.data.vertices],dtype=np.float64);e=np.array([x.vertices[:]for x in o.data.edges],dtype=np.int32);w=np.zeros((len(v),len(o.vertex_groups)))
 for i,vert in enumerate(o.data.vertices):
  for g in vert.groups:w[i,g.group]=g.weight
 action=arm.animation_data.action;keys=[]
 for f in action.fcurves:
  keys.extend([f.data_path,f.array_index,[(k.co[:],k.handle_left[:],k.handle_right[:],k.interpolation)for k in f.keyframe_points]])
 world=[]
 for frame in (0,12,24,36,48):
  s.frame_set(frame);bpy.context.view_layer.update();world.append(np.array([b.matrix[:] for b in arm.pose.bones],dtype=np.float64))
 # Hash actual world-pose matrices, original body coordinates, edge connectivity, weights and animation.
 rows.append({'variant':tag,'file_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'skin_vertices':len(v),'skin_edges':len(e),'native_bones':len(arm.data.bones),'skin_coordinates_sha256':arrhash(v),'skin_edges_sha256':arrhash(e),'native_weights_sha256':arrhash(w),'weight_sum_max_error':float(np.abs(w.sum(1)-1).max()),'native_action_sha256':hashlib.sha256(json.dumps(keys,separators=(',',':')).encode()).hexdigest(),'pose_matrices_sha256':arrhash(world),'native_action_curves':len(action.fcurves),'native_action_keys':sum(len(f.keyframe_points)for f in action.fcurves)})
keys=['skin_coordinates_sha256','skin_edges_sha256','native_weights_sha256','native_action_sha256','pose_matrices_sha256']
matches={r['variant']:{k:r[k]==rows[0][k]for k in keys}for r in rows[1:]}
(P/'reopened-evidence.json').write_text(json.dumps({'variants':rows,'exact_compared_to_v105':matches},indent=2));print(matches)
