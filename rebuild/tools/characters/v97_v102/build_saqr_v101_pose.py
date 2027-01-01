"""Native Blender articulation proof for V100 adapted licensed mesh.
Not runtime rig, not gameplay or mobile validation. No hand/finger articulation claim.
"""
import bpy,math,numpy as np,json,hashlib
from pathlib import Path
from mathutils import Vector
P=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(P/'saqr-v100-native-shape.blend'))
o=bpy.data.objects['Saqr V100 original identity over licensed base']
V=np.array([tuple(v.co) for v in o.data.vertices]);E=np.array([tuple(e.vertices)for e in o.data.edges]);d0=np.linalg.norm(V[E[:,1]]-V[E[:,0]],axis=1)
# Artist-defined joints measured from native silhouette, no inference of source skeleton.
bones={'pelvis':((0,0,.88),(0,0,1.00),None),'spine':((0,0,1.00),(0,0,1.22),'pelvis'),'chest':((0,0,1.22),(0,0,1.44),'spine'),'neck':((0,0,1.44),(0,0,1.56),'chest'),'head':((0,0,1.56),(0,0,1.75),'neck')}
for s,sd in [(-1,'L'),(1,'R')]:
 bones.update({'upper_arm.'+sd:((s*.225,0,1.405),(s*.308,0,1.11),'chest'),'forearm.'+sd:((s*.308,0,1.11),(s*.403,0,.88),'upper_arm.'+sd),'hand.'+sd:((s*.403,0,.88),(s*.428,0,.765),'forearm.'+sd),'thigh.'+sd:((s*.12,0,.89),(s*.147,0,.45),'pelvis'),'shin.'+sd:((s*.147,0,.45),(s*.146,0,.10),'thigh.'+sd),'foot.'+sd:((s*.146,0,.10),(s*.146,.12,.045),'shin.'+sd)})
bpy.ops.object.select_all(action='DESELECT')
armdata=bpy.data.armatures.new('V101 native body study rig');arm=bpy.data.objects.new('V101 native body study rig',armdata);bpy.context.collection.objects.link(arm);bpy.context.view_layer.objects.active=arm;arm.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
for n,(h,t,p)in bones.items():
 b=armdata.edit_bones.new(n);b.head=h;b.tail=t
 if p:b.parent=armdata.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
# Bind to role-specific segment chains, blending local neighboring joints via
# inverse distance; same coordinate duplicates receive exactly same weights.
groups={n:o.vertex_groups.new(name=n) for n in bones}
def dist(p,a,b):
 a=np.array(a);b=np.array(b);ab=b-a;u=np.clip((p-a)@ab/(ab@ab),0,1);return np.linalg.norm(p-(a+u*ab))
for i,p in enumerate(V):
 x,y,z=p;sd='L' if x<0 else 'R'
 if z>1.52:allowed=['head','neck','chest']
 elif abs(x)>.24 and z>.73:allowed=['upper_arm.'+sd,'forearm.'+sd,'hand.'+sd,'chest']
 elif z<.9:allowed=['pelvis','thigh.'+sd,'shin.'+sd,'foot.'+sd]
 else:allowed=['pelvis','spine','chest','neck','upper_arm.'+sd]
 ds=np.array([dist(p,bones[n][0],bones[n][1])for n in allowed]);order=np.argsort(ds)[:3];w=1/np.maximum(ds[order],.012)**4;w/=w.sum()
 for j,ww in zip(order,w):
  if ww>=1e-5:groups[allowed[j]].add([i],float(ww),'REPLACE')
o.parent=arm;mod=o.modifiers.new('V101 native body deformation','ARMATURE');mod.object=arm;mod.use_deform_preserve_volume=True
# Attach actual chest/shoulder telemetry geometry to the chest. Preserve world transform.
for obj in bpy.context.scene.objects:
 if obj.name in ['chest telemetry','left shoulder telemetry']:
  matrix=obj.matrix_world.copy();obj.parent=arm;obj.parent_type='BONE';obj.parent_bone='chest';obj.matrix_world=matrix
s=bpy.context.scene;arm.animation_data_create()
samples=[(0,{}),(12,{'upper_arm.R':(0,.05,-math.radians(35)),'forearm.R':(math.radians(42),0,0),'chest':(0,math.radians(6),0),'head':(0,math.radians(-12),0)}),(24,{'upper_arm.R':(0,.12,-math.radians(60)),'forearm.R':(math.radians(65),0,0),'upper_arm.L':(0,0,math.radians(20)),'head':(0,math.radians(17),0)}),(36,{'thigh.L':(math.radians(-20),0,0),'shin.L':(math.radians(25),0,0),'thigh.R':(math.radians(12),0,0),'shin.R':(math.radians(10),0,0),'upper_arm.R':(math.radians(-12),0,0)}),(48,{})]
for f,pose in samples:
 s.frame_set(f)
 for b in arm.pose.bones:
  b.rotation_mode='XYZ';b.rotation_euler=pose.get(b.name,(0,0,0));b.keyframe_insert(data_path='rotation_euler',frame=f)
s.frame_start=0;s.frame_end=48;s.render.fps=24;rows=[]
for f in range(0,49,3):
 s.frame_set(f);bpy.context.view_layer.update();ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=ev.to_mesh();Q=np.array([tuple(v.co)for v in mesh.vertices]);ev.to_mesh_clear();d=np.linalg.norm(Q[E[:,1]]-Q[E[:,0]],axis=1);valid=d0>.00015;ratio=d[valid]/d0[valid];rows.append({'frame':f,'finite':bool(np.isfinite(Q).all()),'p99_edge_ratio':float(np.percentile(ratio,99)),'max_edge_ratio':float(ratio.max()),'over_2':int((ratio>2).sum()),'max_vertex_displacement_m':float(np.linalg.norm(Q-V,axis=1).max())})
cam=s.camera;cam.location=(2.5,4.4,1.45);cam.rotation_euler=(Vector((0,0,.89))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=2.1
for f in [12,24,36]:
 s.frame_set(f);s.render.filepath=str(P/f'v101-pose-{f}.png');bpy.ops.render.render(write_still=True)
s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(P/'saqr-v101-native-motion.blend'))
report={'vertices':len(V),'edges':len(E),'bones':len(bones),'samples':len(rows),'rows':rows,'max_p99':max(r['p99_edge_ratio'] for r in rows),'max_ratio':max(r['max_edge_ratio'] for r in rows),'max_count_over_2':max(r['over_2']for r in rows),'native_actions':len(bpy.data.actions),'art_accepted':False,'runtime_changed':False}
(P/'v101-pose.json').write_text(json.dumps(report,indent=2))
