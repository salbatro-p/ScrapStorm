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
armdata=bpy.data.armatures.new('V102 native body study rig');arm=bpy.data.objects.new('V102 native body study rig',armdata);bpy.context.collection.objects.link(arm);bpy.context.view_layer.objects.active=arm;arm.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
for n,(h,t,p)in bones.items():
 b=armdata.edit_bones.new(n);b.head=h;b.tail=t
 if p:b.parent=armdata.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
# Bind to role-specific segment chains, blending local neighboring joints via
# inverse distance; same coordinate duplicates receive exactly same weights.
groups={n:o.vertex_groups.new(name=n) for n in bones}
def dist(p,a,b):
 a=np.array(a);b=np.array(b);ab=b-a;u=np.clip((p-a)@ab/(ab@ab),0,1);return np.linalg.norm(p-(a+u*ab))
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
W=np.zeros((len(V),len(bones)));names=list(bones)
def put(row,n,w):W[row,names.index(n)]+=w
for i,p in enumerate(V):
 x,y,z=p;sd='L' if x<0 else 'R';ax=abs(x)
 # arm silhouette separation from torso and hip is critical; at waist a
 # vertex must be in the actual wrist lane, not just x>0.24 as in V101.
 arm_threshold=np.interp(z,[.73,.90,1.02,1.15,1.27,1.42],[.35,.34,.31,.27,.244,.235])
 arm_share=smooth(arm_threshold-.012,arm_threshold+.012,ax)*smooth(.70,.76,z)*(1-smooth(1.44,1.49,z))
 if z>1.48:
  h=smooth(1.50,1.585,z);put(i,'head',h);put(i,'neck',1-h)
 else:
  # arm chain: three actual articulation pivots, with compact influence falloffs.
  if arm_share>0:
   shoulder=smooth(1.34,1.43,z);elbow=(1-smooth(1.06,1.16,z));wrist=(1-smooth(.84,.93,z))
   put(i,'chest',arm_share*shoulder)
   put(i,'upper_arm.'+sd,arm_share*(1-shoulder)*(1-elbow))
   put(i,'forearm.'+sd,arm_share*(1-shoulder)*elbow*(1-wrist))
   put(i,'hand.'+sd,arm_share*(1-shoulder)*elbow*wrist)
  body=1-arm_share
  leg=1-smooth(.82,.94,z);knee=1-smooth(.40,.50,z);foot=1-smooth(.075,.145,z)
  put(i,'thigh.'+sd,body*leg*(1-knee))
  put(i,'shin.'+sd,body*leg*knee*(1-foot))
  put(i,'foot.'+sd,body*leg*knee*foot)
  torso=body*(1-leg);pelvis=1-smooth(.96,1.06,z);chest=smooth(1.12,1.28,z);neck=smooth(1.43,1.51,z)
  put(i,'pelvis',torso*pelvis);put(i,'spine',torso*(1-pelvis)*(1-chest));put(i,'chest',torso*(1-pelvis)*chest*(1-neck));put(i,'neck',torso*(1-pelvis)*chest*neck)
# Topological diffusion across actual neighboring source vertices, welding
# exact coincident UV splits analytically; four iterations only near blending.
unique,inv=np.unique(np.round(V,6),axis=0,return_inverse=True);U=np.zeros((len(unique),W.shape[1]));counts=np.bincount(inv);np.add.at(U,inv,W);U/=counts[:,None]
edges=np.unique(np.sort(inv[E],axis=1),axis=0);edges=edges[edges[:,0]!=edges[:,1]]
degree=np.bincount(edges.ravel(),minlength=len(U));base=U.copy()
for _ in range(4):
 sums=np.zeros_like(U);np.add.at(sums,edges[:,0],U[edges[:,1]]);np.add.at(sums,edges[:,1],U[edges[:,0]]);avg=sums/np.maximum(degree[:,None],1);mix=np.minimum(.30,(1-base.max(1))*.7)[:,None];U=base*(1-mix)+avg*mix
U/=np.maximum(U.sum(1,keepdims=True),1e-12);W=U[inv]
for i,row in enumerate(W):
 for j in np.flatnonzero(row>1e-7):groups[names[j]].add([i],float(row[j]),'REPLACE')
o.parent=arm;mod=o.modifiers.new('V102 native body deformation','ARMATURE');mod.object=arm;mod.use_deform_preserve_volume=True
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
 s.frame_set(f);s.render.filepath=str(P/f'v102-pose-{f}.png');bpy.ops.render.render(write_still=True)
s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(P/'saqr-v102-native-motion.blend'))
report={'vertices':len(V),'edges':len(E),'bones':len(bones),'samples':len(rows),'rows':rows,'max_p99':max(r['p99_edge_ratio'] for r in rows),'max_ratio':max(r['max_edge_ratio'] for r in rows),'max_count_over_2':max(r['over_2']for r in rows),'native_actions':len(bpy.data.actions),'art_accepted':False,'runtime_changed':False}
(P/'v102-pose.json').write_text(json.dumps(report,indent=2))
