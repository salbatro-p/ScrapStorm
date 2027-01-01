import bpy,json,hashlib,struct,math
from pathlib import Path
P=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(P/'saqr-v102-native-motion.blend'))
o=bpy.data.objects['Saqr V100 original identity over licensed base'];arm=bpy.data.objects['V102 native body study rig'];m=o.data
uv=hashlib.sha256(b''.join(struct.pack('<2f',*q.uv)for q in m.uv_layers.active.data)).hexdigest()
w=[sum(g.weight for g in v.groups)for v in m.vertices]
d={'vertices':len(m.vertices),'faces':len(m.polygons),'uv_loop_sha256':uv,'uv_loops':len(m.uv_layers.active.data),'bones':len(arm.data.bones),'all_vertices_weighted':all(x>.999 for x in w),'max_weight_sum_error':max(abs(x-1)for x in w),'armature_modifier':any(x.type=='ARMATURE' and x.object==arm for x in o.modifiers),'action_name':arm.animation_data.action.name,'frame_range':list(arm.animation_data.action.frame_range),'rigged_diagnostic_not_game':True}
(P/'v102-reopen.json').write_text(json.dumps(d,indent=2));print(d)
