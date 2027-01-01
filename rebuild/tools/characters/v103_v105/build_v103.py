import bpy,bmesh,numpy as np,json,math,hashlib,sys
from pathlib import Path
from mathutils import Vector
P=Path(__file__).resolve().parent
S=P.parent/'scrap-v97';bpy.ops.wm.open_mainfile(filepath=str(S/'saqr-v102-native-motion.blend'))
s=bpy.context.scene;s.frame_set(0)
o=bpy.data.objects['Saqr V100 original identity over licensed base'];arm=bpy.data.objects['V102 native body study rig'];m=o.data
V=np.array([v.co[:] for v in m.vertices]);E=np.array([e.vertices[:] for e in m.edges]);N=np.array([v.normal[:] for v in m.vertices]);names=[b.name for b in arm.data.bones];index={n:i for i,n in enumerate(names)}
def smooth(a,b,v):
 t=np.clip((v-a)/(b-a),0,1);return t*t*(3-2*t)
def weights(p):
 x,y,z=p;ax=abs(x);sd='L' if x<0 else 'R';w=np.zeros(len(names))
 def put(n,val):w[index[n]]+=val
 # True source cross-section separation: measured 94mm–194mm empty gap below z1.25.
 lim=np.interp(z,[.65,.75,.85,.95,1.05,1.15,1.25,1.35,1.48],[.33,.32,.30,.29,.25,.205,.218,.223,.235])
 ash=smooth(lim-.018,lim+.018,ax)*(1-smooth(1.46,1.53,z))
 if z>1.50:
  h=smooth(1.50,1.58,z);put('head',h);put('neck',1-h)
 else:
  # Skin bends only in compact joint lanes; wrists retain every actual finger vertex.
  e=1-smooth(1.08,1.19,z);wr=1-smooth(.865,.94,z);sh=smooth(1.32,1.45,z)*(1-smooth(.23,.29,ax))
  put('chest',ash*sh);put('upper_arm.'+sd,ash*(1-sh)*(1-e));put('forearm.'+sd,ash*(1-sh)*e*(1-wr));put('hand.'+sd,ash*(1-sh)*e*wr)
  bs=1-ash;leg=1-smooth(.82,.96,z);k=1-smooth(.40,.52,z);f=1-smooth(.075,.145,z)
  put('thigh.'+sd,bs*leg*(1-k));put('shin.'+sd,bs*leg*k*(1-f));put('foot.'+sd,bs*leg*k*f)
  tr=bs*(1-leg);p=1-smooth(.96,1.07,z);c=smooth(1.11,1.27,z);n=smooth(1.43,1.51,z)
  put('pelvis',tr*p);put('spine',tr*(1-p)*(1-c));put('chest',tr*(1-p)*c*(1-n));put('neck',tr*(1-p)*c*n)
 return w
W=np.array([weights(v)for v in V]);unique,inv=np.unique(np.round(V,6),axis=0,return_inverse=True);U=np.zeros((len(unique),len(names)));np.add.at(U,inv,W);U/=np.bincount(inv)[:,None]
edges=np.unique(np.sort(inv[E],axis=1),axis=0);edges=edges[edges[:,0]!=edges[:,1]];cnt=np.bincount(edges.ravel(),minlength=len(U));base=U.copy()
for _ in range(6):
 sums=np.zeros_like(U);np.add.at(sums,edges[:,0],U[edges[:,1]]);np.add.at(sums,edges[:,1],U[edges[:,0]]);mix=np.minimum(.5,(1-base.max(1))*.85)[:,None];U=base*(1-mix)+sums/np.maximum(cnt[:,None],1)*mix
W=U[inv];W/=W.sum(1)[:,None]
img=bpy.data.images['diffuse'];pix=np.empty(img.size[0]*img.size[1]*4,dtype=np.float32);img.pixels.foreach_get(pix);pix=pix.reshape(img.size[1],img.size[0],4)
uv=m.uv_layers.active.data
groups={};face_lum=[]
for f in m.polygons:
 q=np.array([uv[l].uv[:] for l in f.loop_indices]);xy=(q%1*np.array(img.size)).astype(int);lum=float(np.mean(pix[xy[:,1],xy[:,0],:3]));face_lum.append(lum)
 c=V[list(f.vertices)].mean(0);x,y,z=c;sd='L' if x<0 else 'R';w=weights(c);owner=names[int(w.argmax())]
 # Armor only, keep black articulations and actual fingers on continuous skin. 
 if lum<.28 or owner in ['neck','hand.L','hand.R']:continue
 # Leave actual articulation windows free of hard faces.
 if owner.startswith(('forearm','upper_arm')) and (1.09<z<1.16 or .865<z<.93):continue
 if owner.startswith(('thigh','shin')) and .415<z<.49:continue
 if owner=='pelvis' and .88<z<.99:continue
 groups.setdefault(owner,[]).append(f.index)
# Extract copied native UV faces to independent rigid owners; thickness real by Solidify.
plates=[];covered=set()
for owner,ids in groups.items():
 if len(ids)<12:continue
 b=bmesh.new();b.from_mesh(m);b.faces.ensure_lookup_table()
 wanted=set(ids);bmesh.ops.delete(b,geom=[f for f in b.faces if f.index not in wanted],context='FACES')
 loose=[v for v in b.verts if not v.link_faces];bmesh.ops.delete(b,geom=loose,context='VERTS')
 me=m.copy();b.to_mesh(me);b.free();me.update()
 p=bpy.data.objects.new('V103 rigid '+owner,me);bpy.context.collection.objects.link(p);p.parent=arm
 g=p.vertex_groups.new(name=owner);g.add(list(range(len(me.vertices))),1,'REPLACE')
 md=p.modifiers.new('Rigid owner','ARMATURE');md.object=arm
 md=p.modifiers.new('Plate thickness','SOLIDIFY');md.thickness=.003;md.offset=-1
 plates.append(p);covered.update(v for f in ids for v in m.polygons[f].vertices)
# Continuous lining: shrink actual surface away from shell; retain native fingers,
# dark rubber shader with subtle real procedural microtexture.
o.vertex_groups.clear()
for n in names:o.vertex_groups.new(name=n)
for i,row in enumerate(W):
 for j in np.flatnonzero(row>1e-7):o.vertex_groups[j].add([i],float(row[j]),'REPLACE')
for i,v in enumerate(m.vertices):
 x,y,z=V[i];owner=names[int(W[i].argmax())];d=.009 if i in covered else .004
 if owner.startswith('hand'):d=.0015
 v.co=Vector(V[i]-N[i]*d)
mat=bpy.data.materials.new('V103 graphite elastomer lining');mat.use_nodes=True;nodes=mat.node_tree.nodes;pr=nodes.get('Principled BSDF');pr.inputs['Base Color'].default_value=(.018,.026,.028,1);pr.inputs['Roughness'].default_value=.64
noise=nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=115;bump=nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.16;bump.inputs['Distance'].default_value=.001;mat.node_tree.links.new(noise.outputs['Fac'],bump.inputs['Height']);mat.node_tree.links.new(bump.outputs['Normal'],pr.inputs['Normal'])
m.materials.clear();m.materials.append(mat);m.update()
V0=np.array([v.co[:] for v in m.vertices]);d0=np.linalg.norm(V0[E[:,1]]-V0[E[:,0]],axis=1);rows=[]
rest={}
for p in plates:
 # Check actual plate evaluated distances after rigid transforms, not weight assertions.
 q=p.evaluated_get(bpy.context.evaluated_depsgraph_get());me=q.to_mesh();vv=np.array([v.co[:]for v in me.vertices]);ee=np.array([e.vertices[:]for e in me.edges]);rest[p.name]=(ee,np.linalg.norm(vv[ee[:,1]]-vv[ee[:,0]],axis=1));q.to_mesh_clear()
for frame in range(0,49,3):
 s.frame_set(frame);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get();q=o.evaluated_get(dep);me=q.to_mesh();a=np.array([v.co[:]for v in me.vertices]);q.to_mesh_clear();d=np.linalg.norm(a[E[:,1]]-a[E[:,0]],axis=1);ratio=d[d0>.00015]/d0[d0>.00015]
 worst=0
 for p in plates:
  q=p.evaluated_get(dep);me=q.to_mesh();vv=np.array([v.co[:]for v in me.vertices]);ee,dd=rest[p.name];d=np.linalg.norm(vv[ee[:,1]]-vv[ee[:,0]],axis=1);worst=max(worst,float(np.max(np.abs(d-dd))));q.to_mesh_clear()
 rows.append({'frame':frame,'skin_p99':float(np.percentile(ratio,99)),'skin_max':float(ratio.max()),'skin_over2':int((ratio>2).sum()),'rigid_edge_delta_m':worst})
cam=s.camera;cam.location=(2.5,4.4,1.45);cam.rotation_euler=(Vector((0,0,.89))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=2.1
s.cycles.samples=20
for frame in [0,12,24,36]:
 s.frame_set(frame);s.render.filepath=str(P/f'v103-pose-{frame}.png');bpy.ops.render.render(write_still=True)
s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(P/'v103-native-rigid.blend'))
report={'source_sha256':hashlib.sha256((S/'saqr-v102-native-motion.blend').read_bytes()).hexdigest(),'plates':{p.name:len(p.data.polygons)for p in plates},'skin_vertices':len(V),'weight_max_error':float(np.abs(W.sum(1)-1).max()),'luma_percentiles':np.percentile(face_lum,[10,25,50,75,90]).tolist(),'pose_samples':rows,'worst_skin_p99':max(r['skin_p99']for r in rows),'worst_skin_ratio':max(r['skin_max']for r in rows),'worst_skin_over2':max(r['skin_over2']for r in rows),'max_rigid_edge_delta_m':max(r['rigid_edge_delta_m']for r in rows),'art_accepted':False}
(P/'v103-metrics.json').write_text(json.dumps(report,indent=2));print(report)
